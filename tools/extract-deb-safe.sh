#!/bin/bash
# Extrae un .deb dentro de un rootfs respetando usrmerge (/lib -> usr/lib,
# /bin -> usr/bin, ...). `dpkg-deb -x` sobre el rootfs directamente sustituye
# esos enlaces por directorios reales y deja el sistema sin cargador ELF.
#
# Uso: tools/extract-deb-safe.sh PAQUETE.deb ROOTFS
set -euo pipefail
deb=${1:?Falta el .deb}
root=${2:?Falta el rootfs}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
dpkg-deb -x "$deb" "$tmp"

while IFS= read -r -d '' ent; do
    rel=${ent#./}
    [ -n "$rel" ] || continue
    name=$rel
    src=$tmp/$rel
    if [ -d "$src" ] && [ ! -L "$src" ]; then
        if [ -d "$root/$name" ] || [ -L "$root/$name" ]; then
            # Con un enlace usrmerge, cp escribe a través de él.
            cp -a "$src/." "$root/$name/"
        else
            cp -a "$src" "$root/"
        fi
    else
        cp -a "$src" "$root/"
    fi
done < <(cd "$tmp" && find . -mindepth 1 -maxdepth 1 -print0)
