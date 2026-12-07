#!/bin/sh
# Comprobaciones básicas de la ISO generada (sin contraseñas guardadas).
set -e
cd "$(dirname "$0")"
ISO="${1:-lucax-0.1.24-amd64.iso}"
D=/tmp/opencode/lucax-0121-verify
rm -rf "$D"
mkdir -p "$D/live"

[ -f "$ISO" ] || { echo "No existe $ISO"; exit 1; }

echo "== Archivo =="
file "$ISO"
ls -lh "$ISO"
sha256sum "$ISO"

echo "== Volumen =="
xorriso -indev "$ISO" -pvd_info 2>/dev/null | grep -E 'Volume Id|Volume Set Id|Publisher'

echo "== Menú de arranque =="
xorriso -osirrox on -indev "$ISO" -extract /isolinux/install.cfg "$D/install.cfg" 2>/dev/null
xorriso -osirrox on -indev "$ISO" -extract /isolinux/menu.cfg "$D/menu.cfg" 2>/dev/null
grep -q 'Install LucaX' "$D/install.cfg" && echo "OK: entrada Install LucaX"
grep -q 'lucax-install' "$D/install.cfg" && echo "OK: arranque pide instalación automática"
grep -q 'nottyautologin' "$D/install.cfg" && echo "OK: sin autologin de consola"
if xorriso -indev "$ISO" -find /isolinux -type f 2>/dev/null | grep -q 'live.cfg'; then
    echo "AVISO: live.cfg presente"
else
    echo "OK: sin entrada Live"
fi

echo "== Verificación de sumas internas =="
xorriso -osirrox on -indev "$ISO" -extract /SHA256SUMS "$D/SHA256SUMS" 2>/dev/null
grep -E '^[0-9a-f]{64}  ' "$D/SHA256SUMS" > "$D/checksums"
echo "Sumas registradas: $(wc -l < "$D/checksums")"

echo "== Extraer filesystem.squashfs =="
xorriso -osirrox on -indev "$ISO" -extract /live/filesystem.squashfs "$D/live/filesystem.squashfs" 2>/dev/null
SQ="$D/live/filesystem.squashfs"
grep 'live/filesystem.squashfs' "$D/SHA256SUMS" | ( cd "$D" && sha256sum -c - )

echo "== Paquetes solicitados =="
for p in \
    usr/sbin/fdisk usr/sbin/parted usr/bin/lsblk usr/bin/gawk usr/bin/killall \
    usr/bin/man usr/bin/snap usr/bin/curl usr/bin/wget usr/sbin/ufw usr/bin/nano \
    usr/bin/udisksctl usr/sbin/cryptsetup usr/sbin/lvm usr/sbin/mdadm usr/bin/ssh
do
    if unsquashfs -ll "$SQ" 2>/dev/null | grep -q "squashfs-root/$p\($\| \)"; then
        echo "OK: $p"
    else
        echo "FALTA: $p"
    fi
done

echo "== Integridad de archivos críticos =="
check_nonempty() {
    path="$1"; min="$2"
    size=$(unsquashfs -ll "$SQ" 2>/dev/null | awk -v p="squashfs-root/$path" '$NF==p {print $3; exit}')
    if [ -z "$size" ]; then
        echo "FALTA: $path"; exit 1
    elif [ "$size" -lt "$min" ]; then
        echo "ERROR: $path vacío/truncado ($size bytes)"; exit 1
    else
        echo "OK: $path ($size bytes)"
    fi
}
check_nonempty etc/shadow 200
check_nonempty etc/gshadow 200
check_nonempty etc/sudoers 500
check_nonempty etc/sudoers.d/99-lucax 10
check_nonempty boot/vmlinuz-5.15.0-204-generic 1000000
check_nonempty boot/System.map-5.15.0-204-generic 100000
unsquashfs -cat "$SQ" etc/shadow 2>/dev/null | grep -q '^root:' && echo "OK: cuenta root en shadow" || { echo "ERROR: falta root en shadow"; exit 1; }
unsquashfs -cat "$SQ" etc/shadow 2>/dev/null | grep -q '^luca:' && echo "OK: cuenta luca en shadow" || { echo "ERROR: falta luca en shadow"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/var/lib/lightdm$' && echo "OK: /var/lib/lightdm" || { echo "ERROR: falta /var/lib/lightdm"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/root/.bashrc$' && echo "OK: /root/.bashrc" || { echo "ERROR: falta /root/.bashrc"; exit 1; }

echo "== Bootloader, reloj y GRUB =="
BL=$(unsquashfs -cat "$SQ" etc/calamares/modules/bootloader.conf 2>/dev/null)
for k in grubInstall grubMkconfig grubCfg grubProbe kernel img efiBootLoader; do
    printf '%s\n' "$BL" | grep -qE "^$k:" && echo "OK: bootloader $k" || { echo "ERROR: falta $k en bootloader.conf"; exit 1; }
done
grep -q 'timezone=Europe/Madrid' "$D/install.cfg" && echo "OK: timezone=Europe/Madrid en el arranque" || { echo "ERROR: falta timezone=Europe/Madrid"; exit 1; }
unsquashfs -cat "$SQ" etc/adjtime 2>/dev/null | grep -q '^UTC$' && echo "OK: /etc/adjtime en UTC" || { echo "ERROR: /etc/adjtime incorrecto"; exit 1; }
unsquashfs -cat "$SQ" etc/default/grub 2>/dev/null | grep -q 'GRUB_DISTRIBUTOR="Start LucaX"' && echo "OK: GRUB_DISTRIBUTOR Start LucaX" || { echo "ERROR: GRUB_DISTRIBUTOR"; exit 1; }
unsquashfs -cat "$SQ" etc/default/grub 2>/dev/null | grep -q 'GRUB_TIMEOUT_STYLE=menu' && echo "OK: menú GRUB visible" || { echo "ERROR: menú GRUB oculto"; exit 1; }
unsquashfs -cat "$SQ" usr/local/bin/lucax-clean-target 2>/dev/null | grep -q 'systemd-timesyncd' && echo "OK: NTP en el sistema instalado" || { echo "ERROR: falta NTP"; exit 1; }
unsquashfs -cat "$SQ" usr/lib/NetworkManager/conf.d/10-globally-managed-devices.conf 2>/dev/null | grep -q 'except:type:ethernet' && echo "OK: ethernet gestionado por NetworkManager" || { echo "ERROR: ethernet no gestionado (sin red por cable)"; exit 1; }

echo "== Oficina y gráficos =="
for d in libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-draw libreoffice-math libreoffice-base; do
    unsquashfs -cat "$SQ" "usr/share/applications/$d.desktop" 2>/dev/null | grep -q '^Categories=Office' && echo "OK: $d (Oficina)" || { echo "ERROR: falta $d"; exit 1; }
done
unsquashfs -cat "$SQ" usr/share/applications/gimp.desktop 2>/dev/null | grep -q '^Categories=Graphics' && echo "OK: gimp (Gráfico)" || { echo "ERROR: falta gimp"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/usr/bin/gimp-2.10$' && echo "OK: binario gimp" || { echo "ERROR: falta binario gimp"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/usr/lib/libreoffice/program/soffice.bin$' && echo "OK: binario libreoffice" || { echo "ERROR: falta binario libreoffice"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/etc/libreoffice/registry/main.xcd$' && echo "OK: registro de LibreOffice en /etc" || { echo "ERROR: falta el registro de LibreOffice (LibreOffice no arrancaría)"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/usr/lib/libreoffice/share/registry -> /etc/libreoffice/registry$' && echo "OK: enlace share/registry de LibreOffice" || { echo "ERROR: falta enlace share/registry"; exit 1; }
unsquashfs -cat "$SQ" usr/share/applications/vlc.desktop 2>/dev/null | grep -q '^Categories=.*AudioVideo' && echo "OK: vlc (Multimedia)" || { echo "ERROR: falta vlc"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/usr/bin/vlc$' && echo "OK: binario vlc" || { echo "ERROR: falta binario vlc"; exit 1; }

echo "== Discos (Sistema) =="
unsquashfs -cat "$SQ" usr/share/applications/lucax-discos.desktop 2>/dev/null | grep -q '^Categories=System' && echo "OK: Discos en Sistema" || { echo "ERROR: falta Discos"; exit 1; }
unsquashfs -cat "$SQ" usr/share/applications/gparted.desktop 2>/dev/null | grep -q '^Categories=.*System' && echo "OK: GParted en Sistema" || { echo "ERROR: falta GParted"; exit 1; }
for p in usr/bin/gnome-disks usr/sbin/gparted usr/libexec/gpartedbin usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 etc/xdg/autostart/polkit-gnome-authentication-agent-1.desktop usr/share/polkit-1/actions/org.gnome.gparted.policy; do
    unsquashfs -ll "$SQ" 2>/dev/null | grep -q "squashfs-root/$p" && echo "OK: $p" || { echo "ERROR: falta $p"; exit 1; }
done
unsquashfs -cat "$SQ" usr/share/glib-2.0/schemas/gschemas.compiled 2>/dev/null | grep -aq 'org.gnome.Disks' && echo "OK: esquema GSettings de Discos" || { echo "ERROR: esquema de Discos no compilado"; exit 1; }
for i in usr/share/icons/hicolor/48x48/apps/gparted.png usr/share/icons/hicolor/48x48/apps/org.gnome.DiskUtility.png usr/share/icons/hicolor/16x16/apps/org.gnome.DiskUtility.png; do
    unsquashfs -ll "$SQ" 2>/dev/null | grep -q "squashfs-root/$i$" && echo "OK: icono $i" || { echo "ERROR: falta icono $i"; exit 1; }
done
IC=$(unsquashfs -cat "$SQ" usr/share/icons/hicolor/icon-theme.cache 2>/dev/null | strings)
printf '%s\n' "$IC" | grep -q 'gparted' && printf '%s\n' "$IC" | grep -q 'org.gnome.DiskUtility' \
    && echo "OK: caché de iconos de hicolor incluye Discos y GParted" \
    || { echo "ERROR: caché de iconos sin las entradas nuevas"; exit 1; }
for s in 16 22 24 32 48; do
    unsquashfs -ll "$SQ" 2>/dev/null | grep -q "squashfs-root/usr/share/icons/hicolor/${s}x${s}/apps/org.gnome.DiskUtility.png$" \
        || { echo "ERROR: falta icono PNG ${s}x${s} de Discos"; exit 1; }
done
echo "OK: iconos PNG de Discos completos (sin depender de SVG)"
echo "== Pedrozilla =="
for p in opt/pedrozilla/lanzar.sh opt/pedrozilla/app/pedrozilla/__init__.py usr/local/bin/pedrozilla usr/share/applications/pedrozilla.desktop etc/skel/pedrozilla/lanzar.sh usr/lib/x86_64-linux-gnu/libnss3.so usr/lib/x86_64-linux-gnu/libnspr4.so usr/lib/x86_64-linux-gnu/libxcb-cursor.so.0; do
    unsquashfs -ll "$SQ" 2>/dev/null | grep -q "squashfs-root/$p" && echo "OK: $p" || { echo "ERROR: falta $p"; exit 1; }
done
unsquashfs -cat "$SQ" usr/share/applications/pedrozilla.desktop 2>/dev/null | grep -q '^Exec=/opt/pedrozilla/lanzar.sh' && echo "OK: lanzador de Pedrozilla" || { echo "ERROR: Exec de Pedrozilla"; exit 1; }
unsquashfs -cat "$SQ" usr/share/applications/pedrozilla.desktop 2>/dev/null | grep -q '^Categories=Network;WebBrowser;' && echo "OK: Pedrozilla en Internet" || { echo "ERROR: categorias de Pedrozilla"; exit 1; }
unsquashfs -cat "$SQ" usr/share/applications/pedrozilla.desktop 2>/dev/null | grep -q '^Icon=pedrozilla$' && echo "OK: icono de Pedrozilla por nombre" || { echo "ERROR: Icon de Pedrozilla"; exit 1; }
for s in 16 22 24 32 48; do
    unsquashfs -ll "$SQ" 2>/dev/null | grep -q "squashfs-root/usr/share/icons/hicolor/${s}x${s}/apps/pedrozilla.png$" \
        || { echo "ERROR: falta icono PNG ${s}x${s} de Pedrozilla"; exit 1; }
done
printf '%s\n' "$IC" | grep -q 'pedrozilla' && echo "OK: caché de iconos incluye Pedrozilla" || { echo "ERROR: caché sin Pedrozilla"; exit 1; }
if unsquashfs -cat "$SQ" usr/share/applications/pedrozilla.desktop etc/skel/pedrozilla/lanzar.sh opt/pedrozilla/lanzar.sh 2>/dev/null | grep -q 'lucaa'; then
    echo "ERROR: Pedrozilla tiene una ruta de usuario fija"; exit 1
else
    echo "OK: Pedrozilla sin rutas de usuario fijas"
fi
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/opt/pedrozilla/site-packages/PySide6/Qt/libexec/QtWebEngineProcess$' && echo "OK: motor Qt WebEngine" || { echo "ERROR: falta QtWebEngineProcess"; exit 1; }

echo "== Fondos de escritorio =="
for f in fondo_lucax_azul_4k.png fondo_lucax_verde_4k.png fondo_lucax_amarillo_4k.png; do
    check_nonempty "usr/share/backgrounds/$f" 1000000
done

echo "== Instalador: usuario y limpieza del Live =="
unsquashfs -cat "$SQ" etc/calamares/settings.conf 2>/dev/null | grep -E 'removeuser|shellprocess'
echo "-- removeuser --"
unsquashfs -cat "$SQ" etc/calamares/modules/removeuser.conf 2>/dev/null
echo "-- shellprocess --"
unsquashfs -cat "$SQ" etc/calamares/modules/shellprocess.conf 2>/dev/null | grep -E 'dontChroot|script|lucax-clean-target'
echo "-- origen del squashfs --"
UNPACKSRC=$(unsquashfs -cat "$SQ" etc/calamares/modules/unpackfs.conf 2>/dev/null | grep -E '^\s+- source:')
echo "$UNPACKSRC"
case "$UNPACKSRC" in
    *"/medium/live/filesystem.squashfs"*) echo "OK: unpackfs usa el archivo del medio" ;;
    *) echo "ERROR: unpackfs no apunta al archivo del medio"; exit 1 ;;
esac
echo "-- fstab/mount --"
unsquashfs -cat "$SQ" etc/calamares/modules/fstab.conf >/dev/null 2>&1 && echo "OK: fstab.conf" || { echo "ERROR: falta fstab.conf"; exit 1; }
unsquashfs -cat "$SQ" etc/calamares/modules/mount.conf >/dev/null 2>&1 && echo "OK: mount.conf" || { echo "ERROR: falta mount.conf"; exit 1; }
unsquashfs -cat "$SQ" etc/calamares/modules/fstab.conf 2>/dev/null | grep -q 'mountOptions' && echo "OK: mountOptions" || { echo "ERROR: falta mountOptions"; exit 1; }
echo "-- contraseña de root --"
unsquashfs -cat "$SQ" etc/calamares/modules/users.conf 2>/dev/null | grep -E 'setRootPassword|doReusePassword'
echo "-- sesión del sistema instalado --"
unsquashfs -cat "$SQ" etc/calamares/modules/displaymanager.conf 2>/dev/null | grep desktopFile
echo "-- script de limpieza --"
unsquashfs -cat "$SQ" usr/local/bin/lucax-clean-target 2>/dev/null | grep -E 'userdel|sudoers|lightdm.conf.d|autologin|user-session|hide-users'
echo "-- greeter del Live --"
unsquashfs -cat "$SQ" etc/lightdm/lightdm-gtk-greeter.conf 2>/dev/null | grep -E 'hide-users|show-manual-login'

echo "== Sesión y autologin del Live =="
unsquashfs -ll "$SQ" 2>/dev/null | grep -E 'usr/share/xsessions/lucax.desktop|usr/local/bin/lucax-session|etc/lightdm/lightdm.conf.d/99-lucax.conf|usr/local/bin/lucax-iniciar-instalador|etc/xdg/autostart/lucax-instalador-autostart.desktop|usr/bin/calamares' | head -20
echo "-- user-session --"
unsquashfs -cat "$SQ" etc/lightdm/lightdm.conf.d/99-lucax.conf 2>/dev/null | grep user-session
echo "-- script de sesión --"
unsquashfs -cat "$SQ" usr/local/bin/lucax-session 2>/dev/null | grep -E 'calamares|startxfce4'

echo "== Branding y versión =="
unsquashfs -cat "$SQ" etc/calamares/branding/lucax/branding.desc 2>/dev/null | grep -E 'version:|slideshow'
unsquashfs -cat "$SQ" etc/os-release 2>/dev/null | grep PRETTY_NAME

echo "== Aplicaciones problemáticas =="
if unsquashfs -ll "$SQ" 2>/dev/null | grep -E 'usr/share/applications/(calamares|xfce4-web-browser)\.desktop'; then
    echo "AVISO: quedan entradas duplicadas o rotas"
else
    echo "OK: sin Install System ni Web Browser"
fi

echo "== Fondo, logo y escritorio =="
unsquashfs -ll "$SQ" 2>/dev/null | grep -E 'lucax-wallpaper.png|lucax-logo.png|xfce4-desktop.xml' | head -10
if unsquashfs -ll "$SQ" 2>/dev/null | grep -E 'Desktop/lucax-instalador.desktop'; then
    echo "AVISO: icono del instalador en el escritorio"
else
    echo "OK: sin icono del instalador"
fi

echo "== Actualizaciones de LucaX =="
check_nonempty etc/apt/sources.list.d/lucax.list 20
check_nonempty usr/share/keyrings/lucax-archive-keyring.gpg 100
check_nonempty etc/lucax-updater/policy 20
check_nonempty usr/local/sbin/lucax-updater 1000
check_nonempty usr/local/bin/lucax-update-notify 200
check_nonempty usr/bin/notify-send 1000
check_nonempty etc/lucax-version 5
unsquashfs -cat "$SQ" etc/lucax-updater/policy 2>/dev/null | grep -q '^MODE=on-reboot' && echo "OK: política on-reboot" || { echo "ERROR: política incorrecta"; exit 1; }
unsquashfs -cat "$SQ" etc/lucax-updater/policy 2>/dev/null | grep -q '^SCOPE=lucax' && echo "OK: ámbito lucax" || { echo "ERROR: ámbito incorrecto"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/etc/systemd/system/timers.target.wants/lucax-updater-check.timer -> ../lucax-updater-check.timer$' && echo "OK: timer activado" || { echo "ERROR: timer no activado"; exit 1; }
unsquashfs -ll "$SQ" 2>/dev/null | grep -q 'squashfs-root/etc/systemd/system/multi-user.target.wants/lucax-updater-apply.service -> ../lucax-updater-apply.service$' && echo "OK: apply activado" || { echo "ERROR: apply no activado"; exit 1; }
unsquashfs -cat "$SQ" var/lib/dpkg/status 2>/dev/null | grep -q '^Package: lucax-base$' && echo "OK: lucax-base instalado" || { echo "ERROR: falta lucax-base"; exit 1; }
unsquashfs -cat "$SQ" var/lib/dpkg/status 2>/dev/null | grep -q '^Package: lucax-updater$' && echo "OK: lucax-updater instalado" || { echo "ERROR: falta lucax-updater"; exit 1; }
unsquashfs -cat "$SQ" etc/os-release 2>/dev/null | grep -q '0.1.24' && echo "OK: versión 0.1.24" || { echo "ERROR: versión visible incorrecta"; exit 1; }
