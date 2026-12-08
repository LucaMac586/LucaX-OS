#!/usr/bin/env python3
"""Añade o actualiza en el /var/lib/dpkg/status de un rootfs los paquetes .deb
indicados. Si el paquete ya figura instalado, su párrafo se reemplaza por el
del .deb (con Status: install ok installed); si no, se añade al final.
También escribe el .list de cada paquete para que dpkg sepa qué ficheros
pertenecen a cada uno."""
import glob
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile


def control(deb):
    return subprocess.check_output(["dpkg-deb", "-f", deb], text=True)


def field(ctrl, name):
    m = re.search(r"^%s: (.+)$" % re.escape(name), ctrl, re.M)
    return m.group(1).strip() if m else ""


def info_name(name, ctrl):
    arch = field(ctrl, "Architecture")
    multi = field(ctrl, "Multi-Arch")
    # dpkg cualifica con la arquitectura solo los paquetes Multi-Arch: same.
    if arch and arch != "all" and multi == "same":
        return "%s:%s" % (name, arch)
    return name


def list_files(deb):
    out = subprocess.check_output(["dpkg-deb", "-c", deb], text=True)
    files = []
    for line in out.splitlines():
        parts = line.split(None, 5)
        if len(parts) < 6:
            continue
        path = parts[5]
        if path.startswith("./"):
            path = path[2:]
        if path:
            files.append(path)
    return files


def write_md5sums(deb, info_dir, base, rootfs):
    tmp = tempfile.mkdtemp(prefix="lucax-deb-")
    try:
        subprocess.run(["dpkg-deb", "-e", deb, tmp], check=True)
        src = os.path.join(tmp, "md5sums")
        if os.path.isfile(src):
            shutil.copyfile(src, os.path.join(info_dir, base + ".md5sums"))
            return
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    # El .deb no trae md5sums (los paquetes propios se construían sin él).
    # Se calculan sobre los ficheros ya extraídos en el rootfs: dpkg solo
    # incluye ficheros regulares, no enlaces ni directorios.
    lines = []
    for path in sorted(list_files(deb)):
        full = os.path.join(rootfs, path)
        if os.path.islink(full) or not os.path.isfile(full):
            continue
        digest = hashlib.md5()
        with open(full, "rb") as fh:
            for chunk in iter(lambda: fh.read(1024 * 1024), b""):
                digest.update(chunk)
        lines.append("%s  %s\n" % (digest.hexdigest(), path))
    with open(os.path.join(info_dir, base + ".md5sums"), "w", encoding="utf-8") as fh:
        fh.writelines(lines)


rootfs, debdir = sys.argv[1], sys.argv[2]
status_path = os.path.join(rootfs, "var/lib/dpkg/status")
info_dir = os.path.join(rootfs, "var/lib/dpkg/info")
os.makedirs(info_dir, exist_ok=True)

with open(status_path, "r", encoding="utf-8", errors="replace") as fh:
    text = fh.read()

paras = [p for p in text.split("\n\n") if p.strip()]

added = []
replaced = 0
for deb in sorted(glob.glob(os.path.join(debdir, "*.deb"))):
    ctrl = control(deb)
    name = field(ctrl, "Package")
    if not name:
        continue
    out = []
    for line in ctrl.rstrip("\n").splitlines():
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

    # dpkg localiza los ficheros de un paquete en info/<nombre>.list. Sin este
    # fichero avisa de que el paquete "no tiene ningún fichero instalado" y no
    # puede reemplazar ni retirar sus ficheros en una actualización.
    base = info_name(name, ctrl)
    with open(os.path.join(info_dir, base + ".list"), "w", encoding="utf-8") as fh:
        for path in list_files(deb):
            fh.write(path + "\n")
    write_md5sums(deb, info_dir, base, rootfs)

with open(status_path, "w", encoding="utf-8") as fh:
    fh.write("\n\n".join(paras))
    fh.write("\n\n")

print("Paquetes añadidos al status:", len(added))
print("Paquetes actualizados en el status:", replaced)
