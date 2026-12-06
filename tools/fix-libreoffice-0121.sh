#!/bin/bash
# Reconstruye una ISO a partir de la 0.1.21 aplicando SOLO el arreglo de
# LibreOffice: copia los .xcd a /etc/libreoffice/registry y crea el enlace
# /usr/lib/libreoffice/share/registry.
#
# Uso:
#   tools/fix-libreoffice-0121.sh [iso-entrada] [iso-salida]
#
# Necesita: squashfs-tools, xorriso, fakeroot y la ISO 0.1.21 original
# (por ejemplo el asset del release v0.1.21). No usa sudo.
set -euo pipefail
cd "$(dirname "$0")/.."

SRC=${1:-lucax-0.1.21-amd64.iso}
OUT=${2:-lucax-0.1.21-fix-amd64.iso}
W=work
R=$W/rootfs-0121
D=$W/iso-0121
SQ=$W/0121-fixed.squashfs
BASE=$W/0121.squashfs
ST=$W/fakeroot-0121.state

[ -f "$SRC" ] || { echo "Falta $SRC"; exit 1; }
for c in unsquashfs mksquashfs xorriso fakeroot; do
    command -v "$c" >/dev/null || { echo "Falta $c"; exit 1; }
done

rm -rf "$R" "$D" "$SQ" "$BASE" "$ST"
mkdir -p "$W"

echo "== Extrayendo el squashfs de $SRC =="
xorriso -osirrox on -indev "$SRC" -extract /live/filesystem.squashfs "$BASE" >/dev/null 2>&1

echo "== Aplicando el arreglo y repackando =="
export R SQ BASE
fakeroot -s "$ST" -- bash -c '
set -e
unsquashfs -n -d "$R" "$BASE"
install -d -m 0755 "$R/etc/libreoffice/registry"
cp -a "$R/usr/lib/libreoffice/share/.registry/." "$R/etc/libreoffice/registry/"
ln -sfn /etc/libreoffice/registry "$R/usr/lib/libreoffice/share/registry"
chown -h 0:0 "$R/usr/lib/libreoffice/share/registry"
chown -R 0:0 "$R/etc/libreoffice/registry"
test -s "$R/etc/libreoffice/registry/main.xcd"
[ "$(readlink "$R/usr/lib/libreoffice/share/registry")" = /etc/libreoffice/registry ]
mksquashfs "$R" "$SQ" -comp xz -b 131072 -noappend -no-progress -processors "$(nproc)"
'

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
printf 'LucaX 0.1.21 "Jammy" - Build amd64 LIVE Binary %s (LibreOffice fix)\n' \
    "$(date +%Y%m%d-%H:%M)" > "$D/.disk/info"

echo "== Generando filesystem.packages =="
export D
python3 - <<'PY'
import os, re
src = open('work/rootfs-0121/var/lib/dpkg/status', encoding='utf-8', errors='replace').read()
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
    -V LUCAX_0.1.21 \
    -A "LUCAX 0.1.21" \
    -volset "LucaX" \
    -publisher "LUCAX" \
    -isohybrid-mbr /usr/lib/ISOLINUX/isohdpfx.bin \
    -c isolinux/boot.cat \
    -b isolinux/isolinux.bin \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -r -J -joliet-long \
    -o "$OUT" "$D"

sha256sum "$OUT" | tee "$OUT.sha256"
ls -lh "$OUT"
