#!/bin/bash
# Construye los paquetes de LucaX, el repositorio APT plano y lo firma.
#
# Requiere la clave de firma en $GNUPGHOME (por defecto .lucax-repo-gnupg).
# No hay contraseñas ni tokens en este script.
set -euo pipefail
cd "$(dirname "$0")/.."

UPDATER_VERSION=$(sed -n 's/^Version: //p' packaging/lucax-updater/DEBIAN/control)
BASE_VERSION=$(cat packaging/lucax-base/etc/lucax-version)
REPO=repo
export GNUPGHOME="${GNUPGHOME:-$PWD/.lucax-repo-gnupg}"
umask 022

for c in dpkg-deb apt-ftparchive gpg gzip; do
    command -v "$c" >/dev/null 2>&1 || { echo "Falta $c"; exit 1; }
done
[ -d "$GNUPGHOME" ] || { echo "Falta $GNUPGHOME (clave de firma)"; exit 1; }
KEYID=$(gpg --batch --list-secret-keys --with-colons 2>/dev/null | awk -F: '/^fpr:/{print $10; exit}')
[ -n "$KEYID" ] || { echo "No hay clave secreta en $GNUPGHOME"; exit 1; }

# dpkg-deb no genera md5sums por sí solo. Sin ese fichero `dpkg --audit`
# pide reinstalar el paquete, así que se calcula a partir de los ficheros.
add_md5sums() {
    ( cd "$1" && find . -path ./DEBIAN -prune -o -type f -print0 |
        sort -z | xargs -0 md5sum | sed 's|  \./|  |' > DEBIAN/md5sums )
}

echo "== Limpiando =="
rm -rf work/pkg "$REPO"
mkdir -p work/pkg "$REPO"

echo "== Construyendo lucax-updater $UPDATER_VERSION =="
cp -a packaging/lucax-updater work/pkg/lucax-updater
add_md5sums work/pkg/lucax-updater
dpkg-deb --build --root-owner-group work/pkg/lucax-updater \
    "$REPO/lucax-updater_${UPDATER_VERSION}_all.deb"

echo "== Construyendo lucax-base $BASE_VERSION =="
cp -a packaging/lucax-base work/pkg/lucax-base
add_md5sums work/pkg/lucax-base
dpkg-deb --build --root-owner-group work/pkg/lucax-base \
    "$REPO/lucax-base_${BASE_VERSION}_all.deb"

echo "== Publicando la clave pública =="
cp -f packaging/lucax-updater/usr/share/keyrings/lucax-archive-keyring.gpg "$REPO/"

echo "== Índices del repositorio =="
(
    cd "$REPO"
    apt-ftparchive packages . | sed 's|^Filename: \./|Filename: |' > Packages
    gzip -9c Packages > Packages.gz
    # Generar Release fuera del directorio evita que se incluya a sí mismo
    # en la lista de checksums.
    TMP_RELEASE=$(mktemp)
    apt-ftparchive \
        -o APT::FTPArchive::Release::Origin=LucaX \
        -o APT::FTPArchive::Release::Label=LucaX \
        -o APT::FTPArchive::Release::Suite=jammy \
        -o APT::FTPArchive::Release::Codename=jammy \
        -o APT::FTPArchive::Release::Architectures=amd64 \
        -o APT::FTPArchive::Release::Components=main \
        -o APT::FTPArchive::Release::Description="LucaX updates" \
        release . > "$TMP_RELEASE"
    mv -f "$TMP_RELEASE" Release
    chmod 0644 Release

    echo "== Firmando =="
    gpg --batch --yes --pinentry-mode loopback --passphrase '' \
        --local-user "$KEYID" --clearsign -o InRelease Release
    gpg --batch --yes --pinentry-mode loopback --passphrase '' \
        --local-user "$KEYID" --armor --detach-sign -o Release.gpg Release
)

echo "== Copiando paquetes a config/packages.chroot (live-build) =="
mkdir -p config/packages.chroot
rm -f config/packages.chroot/lucax-*.deb
cp -f "$REPO"/*.deb config/packages.chroot/

echo "== Verificación =="
gpg --batch --verify "$REPO/InRelease" >/dev/null
gpg --batch --verify "$REPO/Release.gpg" "$REPO/Release" >/dev/null
test -s "$REPO/Packages"
test -s "$REPO/Packages.gz"
test -s "$REPO/Release"
test -s "$REPO/InRelease"
test -s "$REPO/Release.gpg"
sha256sum "$REPO"/*.deb
ls -lh "$REPO"
echo "REPO OK"
