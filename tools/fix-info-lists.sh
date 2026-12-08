#!/bin/bash
# Completa los ficheros /var/lib/dpkg/info/<paquete>.{list,md5sums} que falten
# en un rootfs. La ISO 0.1.24 se construyó extrayendo los .deb de VLC sin dpkg,
# así que esos paquetes figuran instalados pero dpkg no sabe qué ficheros
# tienen. Sin esa lista, dpkg avisa ("se supondrá que el paquete no tiene
# ningún fichero instalado") y no puede retirar ni reemplazar sus ficheros.
#
# Uso: tools/fix-info-lists.sh ROOTFS [DIR_DESCARGAS]
# Necesita red para bajar los .deb de Ubuntu (solo lee su contenido).
set -euo pipefail

ROOTFS=${1:?Falta el rootfs}
CACHE=${2:-work/info-debs}
mkdir -p "$CACHE"

ROOTFS=$(readlink -f "$ROOTFS")
STATUS=$ROOTFS/var/lib/dpkg/status
INFO=$ROOTFS/var/lib/dpkg/info
LISTA=/tmp/lucax-nolist.$$

python3 - "$STATUS" "$INFO" > "$LISTA" <<'PY'
import os
import re
import sys

status, info = sys.argv[1], sys.argv[2]
known = set(os.listdir(info))
with open(status, encoding="utf-8", errors="replace") as fh:
    text = fh.read()
for par in text.split("\n\n"):
    m = re.search(r"^Package: (.+)$", par, re.M)
    if not m:
        continue
    name = m.group(1).strip()
    st = re.search(r"^Status: (.+)$", par, re.M)
    if not st or "install ok installed" not in st.group(1):
        continue
    arch = re.search(r"^Architecture: (.+)$", par, re.M)
    multi = re.search(r"^Multi-Arch: (.+)$", par, re.M)
    base = name
    if arch and arch.group(1) != "all" and multi and multi.group(1) == "same":
        base = "%s:%s" % (name, arch.group(1))
    falta = []
    if base + ".list" not in known:
        falta.append("list")
    if base + ".md5sums" not in known:
        falta.append("md5")
    if falta:
        print("%s\t%s" % (name, ",".join(falta)))
PY

total=$(wc -l < "$LISTA")
echo "Paquetes con ficheros de control incompletos: $total"
failed=0
while IFS=$'\t' read -r pkg que; do
    [ -n "$pkg" ] || continue
    deb=$(ls "$CACHE/${pkg}"_*.deb 2>/dev/null | head -1 || true)
    if [ -z "$deb" ]; then
        if ! ( cd "$CACHE" && apt-get download "$pkg" >/dev/null 2>&1 ); then
            echo "AVISO: no se pudo descargar $pkg"
            failed=$((failed + 1))
            continue
        fi
        deb=$(ls "$CACHE/${pkg}"_*.deb | head -1)
    fi
    python3 - "$deb" "$INFO" "$que" <<'PY'
import os
import shutil
import subprocess
import sys
import tempfile

deb, info, que = sys.argv[1], sys.argv[2], sys.argv[3].split(",")


def field(name):
    out = subprocess.check_output(["dpkg-deb", "-f", deb], text=True)
    for line in out.splitlines():
        if line.startswith(name + ": "):
            return line.split(": ", 1)[1].strip()
    return ""


pkg = field("Package")
arch = field("Architecture")
multi = field("Multi-Arch")
base = pkg
if arch and arch != "all" and multi == "same":
    base = "%s:%s" % (pkg, arch)

if "list" in que:
    out = subprocess.check_output(["dpkg-deb", "-c", deb], text=True)
    with open(os.path.join(info, base + ".list"), "w", encoding="utf-8") as fh:
        for line in out.splitlines():
            parts = line.split(None, 5)
            if len(parts) < 6:
                continue
            path = parts[5]
            if path.startswith("./"):
                path = path[2:]
            if path:
                fh.write(path + "\n")

if "md5" in que:
    tmp = tempfile.mkdtemp(prefix="lucax-deb-")
    try:
        subprocess.run(["dpkg-deb", "-e", deb, tmp], check=True)
        src = os.path.join(tmp, "md5sums")
        if os.path.isfile(src):
            shutil.copyfile(src, os.path.join(info, base + ".md5sums"))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
PY
done < "$LISTA"
rm -f "$LISTA"
echo "Avisos: $failed"
