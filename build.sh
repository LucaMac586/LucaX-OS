#!/bin/sh
# Compila LucaX 0.1.24. sudo pedirá tu contraseña de usuario.
# No hay contraseñas guardadas en este proyecto.
set -e
cd "$(dirname "$0")"

# El wget del sistema falla al descargar .deb en este entorno; bin/wget
# redirige esas descargas a curl.
sudo env PATH="$PWD/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" lb build

# live-build deja la ISO dentro de chroot/; la copiamos y la hacemos híbrida.
if [ -f chroot/binary.hybrid.iso ]; then
    cp -f chroot/binary.hybrid.iso lucax-0.1.24-amd64.iso
fi
if [ -f lucax-0.1.24-amd64.iso ]; then
    isohybrid lucax-0.1.24-amd64.iso 2>/dev/null || true
    ls -lh lucax-0.1.24-amd64.iso
fi
