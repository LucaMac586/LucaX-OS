#!/bin/bash
# Construye lucax-0.1.25-amd64.iso partiendo de la ISO 0.1.24.
# Novedades: iconos PNG de notificación y retirada de Pedrozilla.
# No usa sudo: extrae y repackea con fakeroot.
set -euo pipefail
cd "$(dirname "$0")/.."

SRC=lucax-0.1.24-amd64.iso
OUT=lucax-0.1.25-amd64.iso
W=work
R=$W/rootfs-025
D=$W/iso-025
SQ=$W/025.squashfs
BASE=$W/024.squashfs
ST=$W/fakeroot-025.state
DEBS=$W/debs-025

[ -f "$SRC" ] || { echo "Falta $SRC"; exit 1; }
for c in unsquashfs mksquashfs xorriso fakeroot dpkg-deb gtk-update-icon-cache; do
    command -v "$c" >/dev/null || { echo "Falta $c"; exit 1; }
done

echo "== Asegurando paquetes =="
rm -rf "$DEBS"
mkdir -p "$DEBS"
# repo/ ya está versionado en el repositorio. Para regenerarlo y firmarlo hace
# falta la clave privada: ejecuta antes tools/build-lucax-repo.sh (o usa
# REFRESH_REPO=1).
if [ "${REFRESH_REPO:-0}" = "1" ]; then
    ./tools/build-lucax-repo.sh
fi
cp -f repo/*.deb "$DEBS"/
ls -lh "$DEBS"

rm -rf "$R" "$D" "$SQ" "$BASE" "$ST"
mkdir -p "$W"

echo "== Extrayendo el squashfs de $SRC =="
xorriso -osirrox on -indev "$SRC" -extract /live/filesystem.squashfs "$BASE" >/dev/null 2>&1

echo "== Inyectando 0.1.25 y repackando =="
export R SQ BASE DEBS
fakeroot -s "$ST" -- bash -c '
set -e
unsquashfs -n -d "$R" "$BASE"
rm -f "$BASE"

for deb in "$DEBS"/*.deb; do
    dpkg-deb -x "$deb" "$R"
done
python3 tools/update_status.py "$R" "$DEBS"

# Retirar Pedrozilla de la ISO: aplicación, lanzador, menú e iconos.
rm -rf "$R/opt/pedrozilla" \
       "$R/usr/local/bin/pedrozilla" \
       "$R/usr/share/applications/pedrozilla.desktop" \
       "$R/etc/skel/pedrozilla"
for size in 16x16 22x22 24x24 32x32 48x48 64x64 128x128 256x256; do
    rm -f "$R/usr/share/icons/hicolor/$size/apps/pedrozilla.png"
done

# Actualizar la versión visible del sistema.
for f in "$R/etc/issue" "$R/etc/lsb-release" "$R/etc/os-release" \
         "$R/etc/calamares/branding/lucax/branding.desc" \
         "$R/usr/share/calamares/branding/lucax/branding.desc"; do
    [ -f "$f" ] && sed -i "s/0\.1\.24/0.1.25/g" "$f"
done

# El paquete ya trae los enlaces, pero nos aseguramos de que existan.
mkdir -p "$R/etc/systemd/system/timers.target.wants" \
         "$R/etc/systemd/system/multi-user.target.wants"
ln -sfn ../lucax-updater-check.timer \
    "$R/etc/systemd/system/timers.target.wants/lucax-updater-check.timer"
ln -sfn ../lucax-updater-apply.service \
    "$R/etc/systemd/system/multi-user.target.wants/lucax-updater-apply.service"

# Los iconos de notificación son PNG (no hay cargador SVG en LucaX).
gtk-update-icon-cache -f -t "$R/usr/share/icons/hicolor" >/dev/null 2>&1 || true

test -x "$R/usr/local/sbin/lucax-updater"
test -x "$R/usr/local/bin/lucax-update-notify"
test -x "$R/usr/bin/notify-send"
test -f "$R/etc/apt/sources.list.d/lucax.list"
test -f "$R/usr/share/keyrings/lucax-archive-keyring.gpg"
test -f "$R/etc/lucax-version"
test "$(cat "$R/etc/lucax-version")" = "0.1.25"
test -f "$R/usr/share/icons/hicolor/24x24/status/notification-symbolic.png"
test ! -e "$R/opt/pedrozilla"
test ! -e "$R/usr/share/applications/pedrozilla.desktop"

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
printf 'LucaX 0.1.25 "Jammy" - Build amd64 LIVE Binary %s (sin Pedrozilla)\n' \
    "$(date +%Y%m%d-%H:%M)" > "$D/.disk/info"

echo "== Generando filesystem.packages =="
export D
python3 - <<'PY'
import os, re
src = open('work/rootfs-025/var/lib/dpkg/status', encoding='utf-8', errors='replace').read()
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
    -V LUCAX_0.1.25 \
    -A "LUCAX 0.1.25" \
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
