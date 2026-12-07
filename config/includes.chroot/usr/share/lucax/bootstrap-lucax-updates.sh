#!/bin/sh
# Instala el canal de actualizaciones de LucaX en un sistema ya instalado
# (0.1.21, 0.1.22, 0.1.23...). Solo hay que ejecutarlo una vez.
#
# Uso:
#   curl -fsSLO https://raw.githubusercontent.com/LucaMac586/LucaX-OS/main/tools/bootstrap-lucax-updates.sh
#   sudo sh bootstrap-lucax-updates.sh
#
# No contiene contraseñas ni tokens.
set -eu

BASE=https://raw.githubusercontent.com/LucaMac586/LucaX-OS/main
KEY=/usr/share/keyrings/lucax-archive-keyring.gpg
SOURCES=/etc/apt/sources.list.d/lucax.list
FPR=8805C4D93F696467795F8679B8C6DB06EE0D262D
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

if [ "$(id -u)" -ne 0 ]; then
    echo "Ejecuta el script como root: sudo sh $0" >&2
    exit 1
fi

for c in curl gpg apt-get; do
    command -v "$c" >/dev/null 2>&1 || { echo "Falta $c" >&2; exit 1; }
done

echo "== Descargando la clave pública del repositorio =="
curl -fsSL "$BASE/repo/lucax-archive-keyring.gpg" -o "$TMP/key.gpg"
got=$(gpg --batch --show-keys --with-colons "$TMP/key.gpg" 2>/dev/null \
      | awk -F: '/^fpr:/{print $10; exit}')
if [ "$got" != "$FPR" ]; then
    echo "Fingerprint inesperada: ${got:-ninguna}" >&2
    echo "Se esperaba: $FPR" >&2
    exit 1
fi
install -D -m 0644 "$TMP/key.gpg" "$KEY"

echo "== Configurando el repositorio APT de LucaX =="
cat > "$SOURCES" <<EOF
deb [signed-by=$KEY] $BASE/repo/ ./
EOF
chmod 0644 "$SOURCES"

echo "== Actualizando índices =="
DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get update

echo "== Instalando lucax-base y lucax-updater =="
DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none \
    apt-get install -y lucax-base

echo "== Activando el actualizador =="
systemctl daemon-reload >/dev/null 2>&1 || true
systemctl enable lucax-updater-apply.service >/dev/null 2>&1 || true
systemctl enable --now lucax-updater-check.timer >/dev/null 2>&1 || true

echo "== Primera comprobación =="
systemctl start lucax-updater-check.service >/dev/null 2>&1 || true

echo "== Estado =="
/usr/local/sbin/lucax-updater status || true
echo
echo "Listo. A partir de ahora LucaX avisará cuando haya actualizaciones"
echo "y las instalará al reiniciar el equipo."
