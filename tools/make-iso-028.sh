#!/bin/bash
# Construye lucax-0.1.28-amd64.iso partiendo de la ISO 0.1.25.
# Novedades respecto a 0.1.25:
#   - lucax-base 0.1.28 y lucax-updater 1.0.2 (aviso con botones)
#   - mezclador de audio (pavucontrol) y soporte de pendrives (gvfs,
#     thunar-volman, policykit, exFAT, usbutils) ya dentro del rootfs
#   - Guest Additions de VirtualBox bloqueadas y sin vboxvideo en el initrd
# No usa sudo: extrae y repackea con fakeroot; el initramfs se regenera
# dentro de un espacio de nombres aislado con bwrap.
set -euo pipefail
cd "$(dirname "$0")/.."

SRC=lucax-0.1.25-amd64.iso
OUT=lucax-0.1.28-amd64.iso
VER=0.1.28
W=work
R=$W/rootfs-028
D=$W/iso-028
SQ=$W/028.squashfs
BASE=$W/025.squashfs
ST=$W/fakeroot-028.state
DEBS=$W/debs-028

[ -f "$SRC" ] || { echo "Falta $SRC"; exit 1; }
for c in unsquashfs mksquashfs xorriso fakeroot dpkg-deb \
         gtk-update-icon-cache bwrap unshare; do
    command -v "$c" >/dev/null || { echo "Falta $c"; exit 1; }
done

echo "== Reuniendo paquetes =="
rm -rf "$DEBS"
mkdir -p "$DEBS"
cp -f repo/lucax-base_${VER}_all.deb repo/lucax-updater_1.0.2_all.deb "$DEBS"/
cp -f packaging/lucax-base/usr/lib/lucax/audio-packages/*.deb "$DEBS"/
cp -f packaging/lucax-base/usr/lib/lucax/usb-packages/*.deb "$DEBS"/
printf 'Paquetes a integrar: %s\n' "$(ls "$DEBS"/*.deb | wc -l)"
ls -lh "$DEBS" | tail -5

rm -rf "$R" "$D" "$SQ" "$BASE" "$ST"
mkdir -p "$W"

echo "== Extrayendo el squashfs de $SRC =="
xorriso -osirrox on -indev "$SRC" -extract /live/filesystem.squashfs "$BASE" >/dev/null 2>&1

echo "== Inyectando $VER y repackando =="
export R SQ BASE DEBS VER
fakeroot -s "$ST" -- bash -c '
set -e
unsquashfs -n -d "$R" "$BASE"
rm -f "$BASE"

# 1. Extraer todos los .deb respetando usrmerge y registrarlos en dpkg.
for deb in "$DEBS"/*.deb; do
    tools/extract-deb-safe.sh "$deb" "$R"
done
python3 tools/update_status.py "$R" "$DEBS"

# Los .deb anidados ya están instalados en el rootfs; se retira la carpeta
# para que los servicios oneshot no vuelvan a instalarlos en el primer arranque.
rm -rf "$R/usr/lib/lucax/audio-packages" \
       "$R/usr/lib/lucax/usb-packages"

# 2. Guest Additions: ningún archivo Live que fuerce vboxvideo y hook que
#    limpia el initramfs generado por initramfs-tools.
rm -f "$R/usr/share/live/config/xserver-xorg/vboxvideo.conf"
chmod 0755 "$R/etc/initramfs-tools/hooks/zz-lucax-no-vbox"

# 3. Versión visible del sistema.
sed -i "s/0\.1\.19/0.1.28/g" "$R/etc/issue"
for f in "$R/etc/lsb-release" "$R/etc/os-release" \
         "$R/etc/calamares/branding/lucax/branding.desc" \
         "$R/usr/share/calamares/branding/lucax/branding.desc"; do
    [ -f "$f" ] && sed -i "s/0\.1\.25/0.1.28/g" "$f"
done

# 4. Enlaces de activación de los servicios y del timer.
mkdir -p "$R/etc/systemd/system/timers.target.wants" \
         "$R/etc/systemd/system/multi-user.target.wants"
ln -sfn ../lucax-updater-check.timer \
    "$R/etc/systemd/system/timers.target.wants/lucax-updater-check.timer"
ln -sfn ../lucax-updater-apply.service \
    "$R/etc/systemd/system/multi-user.target.wants/lucax-updater-apply.service"
ln -sfn ../lucax-audio-install.service \
    "$R/etc/systemd/system/multi-user.target.wants/lucax-audio-install.service"
ln -sfn ../lucax-usb-setup.service \
    "$R/etc/systemd/system/multi-user.target.wants/lucax-usb-setup.service"

gtk-update-icon-cache -f -t "$R/usr/share/icons/hicolor" >/dev/null 2>&1 || true

# 5. Regenerar el initramfs del sistema instalado sin los módulos vbox.
#    bwrap aísla el rootfs; afterwards se normalizan propietarios con fakeroot.
env -u LD_PRELOAD -u LD_LIBRARY_PATH -u FAKEROOTKEY \
    bwrap --unshare-user --uid 0 --gid 0 \
    --bind "$R" / --dev-bind /dev /dev --proc /proc --tmpfs /run \
    --chdir / /bin/sh -c "/usr/local/sbin/lucax-disable-guest-additions"
chown -R 0:0 "$R"

# 6. Comprobaciones antes de empaquetar.
check() { if "$@"; then echo "OK: $*"; else echo "FALLO: $*"; exit 1; fi; }
check test -L "$R/lib"
check test -x "$R/usr/local/sbin/lucax-updater"
check test -x "$R/usr/local/bin/lucax-update-notify"
check test -x "$R/usr/local/sbin/lucax-install-usb"
check test -x "$R/usr/local/sbin/lucax-disable-guest-additions"
check test -f "$R/etc/apt/sources.list.d/lucax.list"
check test -f "$R/usr/share/keyrings/lucax-archive-keyring.gpg"
check test "$(cat "$R/etc/lucax-version")" = "$VER"
check test -f "$R/etc/modprobe.d/lucax-no-virtualbox.conf"
check test -x "$R/etc/initramfs-tools/hooks/zz-lucax-no-vbox"
check test ! -e "$R/usr/share/live/config/xserver-xorg/vboxvideo.conf"
check test -x "$R/usr/bin/pavucontrol"
check test -f "$R/usr/share/dbus-1/services/org.gtk.vfs.Daemon.service"
check test -x "$R/usr/bin/thunar-volman"
check test ! -e "$R/opt/pedrozilla"
check test ! -e "$R/usr/share/applications/pedrozilla.desktop"
check test ! -e "$R/var/lib/dpkg/info/vlc-plugin-samba.list"
check test -f "$R/usr/share/icons/hicolor/24x24/status/notification-symbolic.png"
if lsinitramfs "$R/boot/initrd.img-5.15.0-204-generic" | grep -qi vbox; then
    echo "FALLO: el initrd aún contiene módulos vbox"; exit 1
fi
echo "OK: initrd sin módulos vbox"

mksquashfs "$R" "$SQ" -comp xz -b 131072 -noappend -no-progress \
    -processors "$(nproc)"
'
rm -f "$ST"

echo "== Preparando el árbol de arranque =="
mkdir -p "$D/live" "$D/.disk"
xorriso -osirrox on -indev "$SRC" \
    -extract /isolinux "$D/isolinux" \
    -extract /live/vmlinuz "$D/live/vmlinuz" \
    -extract /live/initrd.img "$D/live/initrd.img" \
    -extract /live/memtest "$D/live/memtest" \
    -extract /live/filesystem.packages-remove "$D/live/filesystem.packages-remove" \
    >/dev/null 2>&1

mv -f "$SQ" "$D/live/filesystem.squashfs"
du -sb "$R" | cut -f1 > "$D/live/filesystem.size"
printf 'LucaX %s "Jammy" - Build amd64 LIVE Binary %s (sin Guest Additions)\n' \
    "$VER" "$(date +%Y%m%d-%H:%M)" > "$D/.disk/info"

echo "== Generando filesystem.packages =="
export D
python3 - <<'PY'
import os, re
src = open('work/rootfs-028/var/lib/dpkg/status', encoding='utf-8', errors='replace').read()
out = []
for para in src.split('\n\n'):
    p = re.search(r'^Package: (.+)$', para, re.M)
    v = re.search(r'^Version: (.+)$', para, re.M)
    st = re.search(r'^Status: (.+)$', para, re.M)
    if p and v and st and 'install ok installed' in st.group(1):
        out.append(f"{p.group(1)}\t{v.group(1)}")
path = os.path.join(os.environ['D'], 'live', 'filesystem.packages')
open(path, 'w', encoding='utf-8').write('\n'.join(sorted(out)) + '\n')
print('Paquetes:', len(out))
PY

echo "== Generando SHA256SUMS =="
(
    echo "This file contains the list of sha256 checksums of all files on this medium."
    echo
    echo "You can verify them automatically with the 'integrity-check' boot parameter,"
    echo "or, manually with: 'sha256sum -c SHA256SUMS'."
    echo
    cd "$D"
    find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum
) > "$D/SHA256SUMS"

echo "== Creando la ISO =="
rm -f "$OUT"
xorriso -as mkisofs \
    -V "LUCAX_${VER//./_}" \
    -A "LUCAX $VER" \
    -volset "LucaX" \
    -publisher "LUCAX" \
    -isohybrid-mbr /usr/lib/ISOLINUX/isohdpfx.bin \
    -c isolinux/boot.cat \
    -b isolinux/isolinux.bin \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -r -J -joliet-long \
    -o "$OUT" "$D"

echo "== Resultado =="
ls -lh "$OUT"
sha256sum "$OUT" | tee "$OUT.sha256"
