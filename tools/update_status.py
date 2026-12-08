#!/usr/bin/env python3
"""Añade o actualiza en el /var/lib/dpkg/status de un rootfs los paquetes .deb
indicados. Si el paquete ya figura instalado, su párrafo se reemplaza por el
del .deb (con Status: install ok installed); si no, se añade al final."""
import glob
import os
import re
import subprocess
import sys

rootfs, debdir = sys.argv[1], sys.argv[2]
status_path = os.path.join(rootfs, "var/lib/dpkg/status")

with open(status_path, "r", encoding="utf-8", errors="replace") as fh:
    text = fh.read()

paras = [p for p in text.split("\n\n") if p.strip()]

added = []
replaced = 0
for deb in sorted(glob.glob(os.path.join(debdir, "*.deb"))):
    ctrl = subprocess.check_output(["dpkg-deb", "-f", deb], text=True)
    m = re.search(r"^Package: (.+)$", ctrl, re.M)
    if not m:
        continue
    name = m.group(1).strip()
    lines = ctrl.rstrip("\n").splitlines()
    out = []
    for line in lines:
        out.append(line)
        if line.startswith("Package:"):
            out.append("Status: install ok installed")
    newpar = "\n".join(out)

    idx = None
    for i, par in enumerate(paras):
        if re.search(r"^Package: %s$" % re.escape(name), par, re.M):
            idx = i
            break
    if idx is None:
        paras.append(newpar)
        added.append(name)
    else:
        paras[idx] = newpar
        replaced += 1

with open(status_path, "w", encoding="utf-8") as fh:
    fh.write("\n\n".join(paras))
    fh.write("\n\n")

print("Paquetes añadidos al status:", len(added))
print("Paquetes actualizados en el status:", replaced)
