# LucaX 0.1.29

Distro **Live USB/DVD** basada en Ubuntu 22.04 (Jammy) y XFCE. Se prueba en
VirtualBox y su objetivo es **instalar LucaX**.

> Hay ISO de la **0.1.28** (`lucax-0.1.28-amd64.iso`) con los cambios ya
> integrados. Las versiones 0.1.26 a 0.1.29 son actualizaciones del sistema
> instalado; quien tenga 0.1.25 instalada puede recibirlas por el canal APT
> sin cambiar de ISO.

## ISO 0.1.28

- Archivo: `lucax-0.1.28-amd64.iso`
- Tamaño: 1.722.990.592 bytes
- SHA256: `6f7693b80285426b5ce1c5513a299f5edc460a9a677ec4333cf2e679449e7264`
- Una sola entrada de arranque: **Install LucaX**.

## Cambios de 0.1.29

- **Icono del menú de aplicaciones.** El botón de aplicaciones del panel XFCE
  mostraba una "X" azul porque no tenía icono configurado. Se fija
  `/usr/share/pixmaps/lucax-logo.png` como icono del menú y el título
  "Aplicaciones" en el panel por defecto; en sistemas ya instalados un
  autostart de usuario (`lucax-fix-panel-icon`) lo aplica una sola vez.
- **"Buscar actualizaciones" en Aplicaciones > Sistema.** Añade el lanzador
  `lucax-buscar-actualizaciones.desktop` que ejecuta
  `lucax-check-updates-ui`: comprueba actualizaciones con `lucax-updater`,
  muestra un aviso mientras busca y, si hay una actualización pendiente,
  ofrece **Reiniciar ahora** o **Recuérdamelo más tarde**. Si no hay
  actualizaciones pendientes, muestra una notificación con el icono de
  verificación (`emblem-ok-symbolic`) indicando que el sistema está
  actualizado.

## Cambios de 0.1.28

- **Guest Additions retiradas.** Ya no se activan los módulos
  `vboxguest`, `vboxsf` y `vboxvideo` de VirtualBox: se bloquean en
  `/etc/modprobe.d/lucax-no-virtualbox.conf` (con `install ... /bin/false`
  para que no se carguen ni como dependencia), se descargan los que estuvieran
  cargados, se regenera el initramfs y se elimina el archivo Live que forzaba
  `vboxvideo`. Si se hubieran instalado paquetes `virtualbox-guest-*` o restos
  del CD de Guest Additions, también se purgan. Estos módulos forman parte del
  kernel oficial de Ubuntu (`linux-modules`), por lo que no se pueden borrar
  sin recompilar el kernel; el bloqueo los deja fuera de uso. Al no usarlos,
  en VirtualBox la resolución puede quedar fija y no habrá autoajuste ni
  carpetas compartidas.
- **Pendrives y discos USB detectados y montados.** La ISO no incluía el
  monitor de volúmenes de GVfs ni el agente de PolicyKit, así que el pendrive
  aparecía en `/dev` pero no en el escritorio ni se montaba. La actualización
  instala `gvfs`, `gvfs-daemons`, `thunar-volman`, `policykit-1-gnome`,
  `lsof`, `libgcr-base-3-1`, `libgck-1-0`, `usbutils` y `exfatprogs` (para
  pendrives exFAT), además de dejar activo `udisks2`. Todo se instala desde
  `.deb` incluidos en `lucax-base` mediante `lucax-usb-setup.service`, fuera
  de la transacción de `dpkg`, con reintento al arrancar si algo falla.
- **Si usas VirtualBox en el anfitrión:** para pasar el pendrive a la máquina
  virtual hace falta el *Extension Pack* de VirtualBox instalado en el HOST,
  el controlador USB activado en la configuración de la VM y conectar el
  dispositivo desde **Dispositivos → USB**. Las Guest Additions del invitado
  no son necesarias para el USB.

## Cambios de 0.1.27

- **Aviso de actualización automático y con botones.** El actualizador
  `lucax-updater` 1.0.2 muestra una notificación en el escritorio en cuanto
  descarga una actualización. La comprobación inicial pasa de 8 a **2 minutos
  tras arrancar** (después sigue cada 6 horas) y el aviso también aparece al
  iniciar sesión si quedó algo pendiente. El mensaje incluye dos acciones:
  - **Reiniciar ahora**: reinicia el equipo para que se aplique la
    actualización.
  - **Recuérdamelo más tarde**: oculta el aviso y lo vuelve a mostrar a los
    30 minutos, aunque se cierre la sesión.
- **Por qué hacía falta un avisador propio.** `notify-send` 0.7.9 (el de Ubuntu
  22.04) no permite botones. El aviso se envía directamente por D-Bus a
  `xfce4-notifyd`, que sí muestra las acciones. Si el servidor de
  notificaciones no admite acciones, se mantiene el aviso normal sin botones.
- **Sin avisos duplicados.** Se recuerda qué paquetes se mostraron y cuándo,
  para no repetir la misma notificación en cada comprobación.
- **Primera actualización:** el aviso que instala la propia 0.1.27 lo genera el
  actualizador 1.0.1 anterior, así que esa primera vez todavía puede salir sin
  botones. Al reiniciar queda activo el actualizador 1.0.2 y, a partir de la
  siguiente actualización, todos los avisos llevan **Reiniciar ahora** y
  **Recuérdamelo más tarde**.
- No hay ISO 0.1.27: llega por el canal de actualizaciones.

## Cambios de 0.1.26

- **Mezclador de audio arreglado.** Al pulsar el icono del altavoz →
  **Mezclador de audio** aparecía un error porque el plugin
  `xfce4-pulseaudio-plugin` lanza `pavucontrol` y ese programa no estaba
  instalado en la ISO. La actualización `lucax-base` 0.1.26 incluye
  `pavucontrol` 5.0 y todas sus dependencias (gtkmm, glibmm, atkmm, pangomm,
  cairomm, json-glib, sigc++, libcanberra-gtk3). Se instalan con `dpkg` desde
  un servicio `oneshot` después de la transacción del actualizador, para no
  llamar a `dpkg` dentro de otro `dpkg`; los paquetes quedan registrados
  correctamente y `apt` puede actualizarlos en el futuro. Si la instalación no
  termina, se reintenta en el siguiente arranque.
- No hay ISO 0.1.26: el arreglo llega por el canal de actualizaciones
  (`sudo lucax-updater check` y reiniciar). En la 0.1.25 el servicio de audio
  se ejecuta en el mismo arranque en que se aplica la actualización.

## Cambios de 0.1.25

- **Icono de notificaciones arreglado.** El plugin de notificaciones de XFCE
  pide `notification-symbolic` y `notification-new-symbolic`. En LucaX el tema
  `elementary-xfce-dark` solo los tenía en SVG y el sistema no incluye el
  *loader* SVG de gdk-pixbuf, así que GTK no podía pintarlos y mostraba el icono
  rojo `image-missing`. Ahora `hicolor` incluye esos cuatro iconos (normal, con
  aviso, silenciado y silenciado con aviso) en PNG de 16, 22, 24, 32, 48 y
  64 px, y la caché de `hicolor` se regenera. El arreglo no depende del tema ni
  del cargador SVG. Comprobado con el resolvedor de iconos de GTK sin loader
  SVG con los temas `elementary-xfce-dark`, `Adwaita` y `Greybird`.
- **Estado de dpkg reparado.** La ISO 0.1.24 se construyó extrayendo los `.deb`
  de VLC sin dpkg, así que varias librerías estaban en disco pero no en
  `/var/lib/dpkg/status`. Eso hacía que `apt-get` respondiera "Dependencias
  incumplidas" al intentar actualizar. La 0.1.25 registra esos paquetes, añade
  sus ficheros `.list`/`.md5sums` y retira `vlc-plugin-samba` (dependía de
  `libsmbclient`, no instalable). `apt-get check` y `dpkg --audit` quedan
  limpios. El actualizador 1.0.1 instala con `dpkg` directamente, sin resolver
  el árbol de dependencias de todo el sistema.
- **Pedrozilla ya no forma parte de LucaX.** La actualización `lucax-base`
  0.1.25 elimina `/opt/pedrozilla`, el lanzador, la entrada de menú, los iconos
  y la copia de `/etc/skel` (también en las cuentas ya creadas). La ISO 0.1.25
  se construye sin Pedrozilla.
- **Actualización publicada en el canal existente.** Las instalaciones 0.1.24
  reciben `lucax-base` 0.1.25 con el flujo habitual una vez instalado el
  actualizador 1.0.1 (ver *Si tu instalación es 0.1.24* más abajo). Las
  0.1.21–0.1.23 pueden seguir usando el bootstrap.
- Se mantiene todo lo de 0.1.24 (actualizador, aviso, política `on-reboot`) y de
  versiones anteriores (LibreOffice, VLC, Discos, GIMP, fondos).

## Cambios de 0.1.24

- **Actualizaciones sin reinstalar la ISO.** El sistema instalado ya no depende
  de grabar una ISO nueva para recibir arreglos. LucaX incluye un repositorio
  APT propio, firmado con GPG, y un actualizador que comprueba si hay paquetes
  nuevos.
- **Aviso "Hay una actualización disponible".** El servicio
  `lucax-updater-check.timer` comprueba al arrancar (unos 8 minutos después) y
  cada 6 horas. Si hay novedades, las descarga y muestra una notificación en la
  sesión del usuario. Al iniciar sesión también se muestra el aviso si quedó
  algo pendiente.
- **Política `on-reboot`:** las actualizaciones se instalan al reiniciar el
  equipo, antes de que aparezca el escritorio. Si la instalación falla, el
  estado pendiente se conserva y se reintenta en el siguiente arranque.
- **Canal para instalaciones antiguas.** Las 0.1.21, 0.1.22 y 0.1.23 pueden
  añadir el canal con un único script (`tools/bootstrap-lucax-updates.sh`), sin
  reinstalar.
- **Paquetes iniciales:** `lucax-base` 0.1.24 (metapaquete con la versión del
  sistema) y `lucax-updater` 1.0.0 (comprobador, aviso y servicio systemd).
  `libnotify-bin` se añade para que `notify-send` exista en la ISO.
- La versión visible del sistema (`/etc/os-release`, `/etc/lsb-release` y
  Calamares) pasa a 0.1.24. Se mantiene todo lo de 0.1.23 (LibreOffice, VLC,
  Pedrozilla, Discos, GIMP y fondos).

## Cambios de 0.1.23

- **LibreOffice vuelve a abrir (Writer, Calc, Impress, Draw, Math y Base).**
  El paquete `libreoffice-common` guarda sus registros `.xcd` en
  `/usr/lib/libreoffice/share/.registry`; su `postinst` los copia a
  `/etc/libreoffice/registry` y crea el enlace
  `/usr/lib/libreoffice/share/registry`. En la ISO esas dos cosas no se habían
  ejecutado: `/etc/libreoffice/registry` estaba vacío y el enlace no existía,
  así que LibreOffice abortaba al arrancar **sin mostrar ningún error y sin
  abrir ninguna ventana**. Ahora el registro se copia y el enlace se crea
  durante la construcción, y el hook `0610-lucax-023.chroot` lo garantiza en
  futuras compilaciones. Verificado arrancando `soffice` desde el árbol de la
  ISO.
- **VLC en Aplicaciones → Multimedia.** Se instala VLC 3.0.16 con sus códecs y
  plugins (FFmpeg, Qt5, salidas de vídeo, VA-API/VDPAU, DVD/Blu-ray, etc.).
  Iconos PNG en `hicolor` y caché de iconos regenerada para que se vea el icono
  en el menú. Verificado reproduciendo un WAV con la salida dummy.
- `verify.sh` comprueba ahora el registro de LibreOffice, el enlace
  `share/registry` y la presencia de VLC.

## Cambios de 0.1.22

- **Icono de Discos arreglado de verdad.** El caché de iconos ya estaba bien en
  0.1.21, pero el icono de **Discos** era solo SVG
  (`org.gnome.DiskUtility.svg`) y el sistema no tiene cargado el *loader* SVG de
  gdk-pixbuf (`libpixbufloader-svg.so`), así que GTK no podía pintarlo y dejaba
  el hueco vacío. Ahora el icono se instala rasterizado en PNG en 16, 22, 24,
  32, 48, 64, 128 y 256 px, y se retiran los SVG sueltos de **Discos** y
  **GParted** para que GTK nunca elija un SVG que no puede cargar.
  Comprobado con el mismo resolvedor de iconos de GTK que usa XFCE: a 16–64 px
  devuelve siempre un PNG existente.
- **Pedrozilla vuelve, siguiendo la guía de capturas.** Se reproduce el
  procedimiento de la carpeta `Pedrozilla` del USB:
  - `git`, `python3-venv`, `libnss3`, `libnspr4` y `libxcb-cursor0` quedan
    instalados (paquetes del `paso1`, `paso3` y `paso11`).
  - `PySide6` 6.6.3.1 (el que resuelve `requirements.txt`, `paso4`) y el código
    del repo quedan en `/opt/pedrozilla`, con `app/`, `site-packages/` y
    `lanzar.sh` (equivalente al `paso5`–`paso7`).
  - Entrada **Pedrozilla** en **Internet** (`paso9`–`paso10` y `resultado`), con
    icono PNG propio.
  - **Sin `lucaa`:** la guía usaba `/home/lucaa/pedrozilla` y
    `/home/lucaa/pedrozilla/venv`; aquí el lanzador usa `/opt/pedrozilla` y
    `$HOME`, así que funciona con el usuario que se escriba en Calamares. Además
    cada cuenta nueva recibe `~/pedrozilla/lanzar.sh` desde `/etc/skel`.
- Se mantiene todo lo de 0.1.21 (fondos 4K, etc.).

## Cambios de 0.1.21

- **Se retira Pedrozilla.** Se elimina el navegador y todo lo que traía
  (`/opt/pedrozilla`, lanzador, iconos y PySide6). El navegador preferido vuelve
  a ser Firefox ESR, como en 0.1.19.
- **Discos en Aplicaciones → Sistema, ahora con icono.**
  - **Discos** (`gnome-disk-utility`): ver discos, particiones, capacidad,
    sistema de archivos, montar/desmontar y estado SMART.
  - **GParted** (`gparted`): editor de particiones.
  - Se añade `policykit-1-gnome` (autostart) para que ambos puedan pedir
    permisos de administrador.
  - **Causa del icono ausente:** los iconos se copiaban a
    `/usr/share/icons/hicolor`, pero el `icon-theme.cache` de ese tema seguía
    siendo el antiguo. GTK lo daba por válido (los directorios no cambiaban de
    fecha) y no veía los iconos nuevos. Ahora se regenera el caché de `hicolor`
    con `gtk-update-icon-cache` al construir la ISO.
- **Tres fondos de escritorio nuevos.** `fondo_lucax_azul_4k.png`,
  `fondo_lucax_verde_4k.png` y `fondo_lucax_amarillo_4k.png` (3840×2160) se
  instalan en `/usr/share/backgrounds`, la carpeta que muestra
  **Configuración → Escritorio → Fondo**.
- Se mantiene todo lo de 0.1.19 (LibreOffice, GIMP, red, hora, GRUB, etc.).

## Cambios de 0.1.19

- **Oficina: LibreOffice completo.** Se añaden Writer, Calc, Impress, Draw,
  Math y Base, con `libreoffice-gtk3` y el estilo Colibre. Aparecen en el menú
  **Oficina** (`Categories=Office`).
- **Gráfico: GIMP.** Se añade GIMP 2.10 (con `gimp-data`, `libgimp2.0`, GEGL,
  BABL, etc.). Aparece en el menú **Gráfico** (`Categories=Graphics`).
- **Red por cable arreglada.** Ubuntu deja el cable *unmanaged* en
  `/usr/lib/NetworkManager/conf.d/10-globally-managed-devices.conf`
  (`unmanaged-devices=*,except:type:wifi,...`), por eso `nmcli` mostraba
  `enp0s3` con `CONNECTION --` y sin Internet. Se añade
  `except:type:ethernet` para que NetworkManager gestione también la Ethernet.
- **Instalación completa: corregido `bootloader.conf`.** El módulo `bootloader`
  de Calamares 3.2 fallaba al ~90 % con `KeyError: 'grubInstall'` porque la
  configuración solo tenía `efiBootLoader`/`efiBootLoaderId`. Ahora incluye
  `grubInstall`, `grubMkconfig`, `grubCfg`, `grubProbe`, `kernel`, `img`,
  `fallback`, `timeout`, `efiBootMgr`, `efiBootloaderId` e
  `installEFIFallback`.
- **Hora correcta en Live.** `live-config` (componente `tzdata`) forzaba
  `Etc/UTC` porque el arranque no llevaba `timezone=`. Se añade
  `timezone=Europe/Madrid` a la entrada `Install LucaX`, de modo que el reloj
  ya no va 1 h atrasado.
- **Hora correcta en el sistema instalado.** Se añade `/etc/adjtime` con RTC en
  `UTC`, `lucax-clean-target` garantiza `adjtime`/`localtime`/`timezone` y
  habilita `systemd-timesyncd` (NTP).
- **Menú de GRUB visible.** `/etc/default/grub` pasa a `GRUB_TIMEOUT=5` y
  `GRUB_TIMEOUT_STYLE=menu`, para que al arrancar se vea la entrada
  `Start LucaX` en lugar de arrancar en oculto.
- Se mantiene la corrección de la causa raíz del bucle gráfico: los archivos
  `root`-only (`/etc/shadow`, `/etc/gshadow`, `/etc/sudoers`, `/etc/ufw/*`,
  `/boot/vmlinuz-*`, `/boot/System.map-*`) se restauran con el archivo *pseudo*
  de `mksquashfs`; el usuario `luca` del Live tiene contraseña `lucax` solo en
  Live; sin `nomodeset` ni `xorg.conf.d` forzado.
- Se mantienen correcciones previas: `plymouth-quit*` y `snapd.seeded.service`
  deshabilitados en Live, `fstab.conf`/`mount.conf` con `mountOptions`,
  `unpackfs` apuntando al archivo real del medio, contraseña de root, greeter
  sin mostrar `luca` y limpieza del usuario Live en el sistema instalado.

## Actualizaciones de LucaX

La ISO sirve para instalar. Los arreglos posteriores llegan como paquetes `.deb`
desde el repositorio APT de LucaX, sin volver a grabar ni reinstalar.

### En una instalación 0.1.24 o posterior

Ya viene configurado. En la 0.1.24 instala antes el actualizador 1.0.1 (ver el
apartado siguiente). El flujo es:

1. `lucax-updater-check.timer` comprueba el repositorio 2 minutos después de
   arrancar (8 minutos en versiones anteriores) y luego cada 6 horas.
2. Si hay paquetes `lucax-*` nuevos, los descarga y escribe el estado en
   `/var/lib/lucax-updater/pending`.
3. Se muestra la notificación **"Hay una actualización disponible"**.
4. Al reiniciar, `lucax-updater-apply.service` instala lo pendiente antes de
   que arranque el escritorio. Si falla, se reintenta en el próximo arranque.
5. La 0.1.26 instala además el mezclador de audio (`pavucontrol`) con
   `lucax-audio-install.service`, en ese mismo arranque o en el siguiente si
   el equipo se apaga antes de terminar. El progreso queda en
   `/var/log/lucax-audio-install.log`.
6. Desde la 0.1.27 el aviso se muestra solo (2 minutos tras arrancar o al
   iniciar sesión) con los botones **Reiniciar ahora** y **Recuérdamelo más
   tarde**. No hace falta abrir una terminal.
7. En la 0.1.28 `lucax-usb-setup.service` instala el soporte de pendrives y
   `lucax-disable-guest-additions` deja fuera los módulos de VirtualBox; el
   registro queda en `/var/log/lucax-usb-install.log` y
   `/var/log/lucax-no-vbox.log`.

### En una instalación anterior (0.1.21, 0.1.22 o 0.1.23)

Solo hace falta ejecutar una vez el bootstrap:

```sh
curl -fsSLO https://raw.githubusercontent.com/LucaMac586/LucaX-OS/main/tools/bootstrap-lucax-updates.sh
sudo sh bootstrap-lucax-updates.sh
```

El script descarga la clave pública, comprueba su fingerprint, añade
`/etc/apt/sources.list.d/lucax.list`, instala `lucax-base` y `lucax-updater`
(con `libnotify-bin` si falta) y activa el timer.

### Si tu instalación es 0.1.24

La 0.1.24 trae el actualizador 1.0.0, que intenta actualizar con
`apt-get install --only-upgrade` y falla por el estado incompleto de dpkg
("Dependencias incumplidas"). La forma más sencilla es instalar la ISO 0.1.25.
Sin reinstalar, ejecuta una vez:

```sh
curl -fsSLO https://raw.githubusercontent.com/LucaMac586/LucaX-OS/main/repo/lucax-updater_1.0.1_all.deb
sudo dpkg -i lucax-updater_1.0.1_all.deb
sudo lucax-updater check
```

El primer comando instala el actualizador nuevo (solo comprueba sus propias
dependencias), `check` descarga `lucax-base` 0.1.25 y el reinicio aplica la
actualización. La ISO 0.1.25 ya incluye el estado de dpkg reparado.

### Comandos útiles

```sh
lucax-updater status                       # estado y paquetes pendientes
sudo lucax-updater check                   # comprobar ahora
sudo lucax-updater apply                   # instalar lo pendiente ahora
sudo systemctl start lucax-updater-check.timer
cat /var/lib/lucax-updater/updater.log     # registro
```

### Política

`/etc/lucax-updater/policy`:

```sh
ENABLED=1
MODE=on-reboot       # descarga al detectar y aplica al reiniciar
SCOPE=lucax          # solo paquetes lucax-*; "all" incluye Ubuntu/seguridad
```

### Publicar una actualización

1. Cambia el código o los archivos del paquete.
2. Sube la versión en `packaging/lucax-*/DEBIAN/control` (por ejemplo,
   `lucax-base` de 0.1.28 a 0.1.29).
3. Ejecuta `tools/build-lucax-repo.sh`. Regenera `repo/` y lo firma con la clave
   privada local (`.lucax-repo-gnupg`, nunca se publica).
4. Haz commit de `repo/` y súbelo a `main`. Los sistemas instalados lo verán en
   la siguiente comprobación.

El repositorio se sirve desde `https://raw.githubusercontent.com/LucaMac586/LucaX-OS/main/repo/`
y se verifica con `/usr/share/keyrings/lucax-archive-keyring.gpg`. No se usa
`[trusted=yes]`.

## ISOs

Revisión recomendada, con canal de actualizaciones:

```text
lucax-0.1.25-amd64.iso
sha256: 2c7580388d417789c598a9d67fd72b2d361bfbc4b5f1033b4942726da5a2da62
bytes:  1721303040
volumen: LUCAX_0.1.25
```

Está construida partiendo de la 0.1.24 e inyecta `lucax-base` 0.1.25 y
`lucax-updater` 1.0.1 (ver `tools/make-iso-025.sh`). Además repara el estado de
dpkg de la 0.1.24: registra las librerías de VLC que se habían extraído sin
dpkg y retira `vlc-plugin-samba` (su dependencia `libsmbclient` no está
disponible). Con eso `apt-get check` y `dpkg --audit` quedan limpios. Tras
instalarla, el sistema comprueba el repositorio, avisa con **"Hay una
actualización disponible"** y aplica lo descargado al reiniciar.

Las instalaciones 0.1.21, 0.1.22 y 0.1.23 pueden añadir el mismo canal sin
reinstalar ejecutando una vez `tools/bootstrap-lucax-updates.sh` (ver
*Actualizaciones de LucaX*). La 0.1.24 ya lo trae, pero necesita descargar a
mano `lucax-updater` 1.0.1 la primera vez (ver más abajo).

Se conservan además:

```text
lucax-0.1.24-amd64.iso
sha256: 850c94ecdfceac501a87f40c04fc4d6de0fe43ad77375847c80b32a2219d46ea
volumen: LUCAX_0.1.24

lucax-0.1.23-amd64.iso
sha256: 17e03dc90633d5462a3b235040a1ffa2dfa60cce00a4a614074b12f3026d2ad8
volumen: LUCAX_0.1.23

lucax-0.1.21-fix-amd64.iso
sha256: f5d3f65e22ebd649b888656088436c2ae80d3c106b34355c76c7085c8b6f6e0e
volumen: LUCAX_0.1.21
```

0.1.20 y la 0.1.21 original quedan descartadas; de 0.1.21 solo se conserva la
revisión con LibreOffice arreglado (ver abajo). No se conservan árboles de
trabajo de 0.1.25: la ISO se reconstruye con `tools/make-iso-025.sh` a partir
de `lucax-0.1.24-amd64.iso`.

## Revisión 0.1.21 con LibreOffice arreglado

Se conserva además `lucax-0.1.21-fix-amd64.iso`, construida **partiendo de la
ISO 0.1.21** y aplicando solo el arreglo del registro de LibreOffice (se copian
los `.xcd` a `/etc/libreoffice/registry` y se crea el enlace
`/usr/lib/libreoffice/share/registry`). El resto de 0.1.21 queda igual.

```text
lucax-0.1.21-fix-amd64.iso
sha256: f5d3f65e22ebd649b888656088436c2ae80d3c106b34355c76c7085c8b6f6e0e
volumen: LUCAX_0.1.21
```

## Requisito importante en VirtualBox

Calamares muestra **"There are no partitions to install on"** cuando la máquina
virtual no tiene ningún disco duro. El instalador no puede crear el disco por sí
solo.

Antes de arrancar la ISO:

1. Abre **Configuración → Almacenamiento** de la VM.
2. Añade un disco duro virtual (VDI) de **10 GB o más** en el controlador SATA.
3. Arranca la ISO y elige `Install LucaX`.

Si el disco ya existe pero está vacío, Calamares podrá particionarlo. Si no hay
disco, el primer paso no deja avanzar.

## Instalación y usuario

- Al elegir `Install LucaX` se abre Calamares.
- En la página **Usuarios** no aparece ninguna cuenta: se escribe el usuario,
  su contraseña y **también la contraseña de root**.
- Tras copiar el sistema, Calamares ejecuta:
  1. `unpackfs` → copia el sistema desde el archivo
     `/lib/live/mount/medium/live/filesystem.squashfs`.
  2. `removeuser` → `userdel -f -r luca`.
  3. `shellprocess` → `/usr/local/bin/lucax-clean-target`, que elimina
     `99-lucax.conf`, `lucax.desktop`, `lucax-session`,
     `lucax-iniciar-instalador`, el autostart del instalador,
     `/etc/sudoers.d/99-lucax` y las opciones `hide-users` del greeter;
     deja un `lightdm.conf` limpio con `user-session=xfce`.
  4. `users` → crea la cuenta elegida y asigna la contraseña de root.
- El sistema instalado arranca en LightDM normal, sin autologin, muestra el
  usuario creado y no conserva `luca`.

## Menú y sesión Live

- Menú de arranque: una sola entrada, `Install LucaX`.
- Sin `Live ()` ni `Live (failsafe)`.
- LightDM inicia la sesión `lucax`; su script lanza Calamares si el kernel
  arrancó con `lucax-install`.
- El greeter del Live oculta la lista de usuarios (`hide-users=true`), así que
  no se ve la cuenta `luca`.
- Log de diagnóstico dentro de la sesión Live: `/tmp/lucax-calamares.log`.

## Archivos clave

- `config/includes.binary/isolinux/install.cfg`: entrada `Install LucaX` con
  `nottyautologin lucax-install`.
- `config/includes.binary/isolinux/menu.cfg`: incluye solo `install.cfg`.
- `config/includes.chroot/etc/calamares/modules/unpackfs.conf`: ruta correcta
  al archivo `filesystem.squashfs` del medio.
- `config/includes.chroot/etc/calamares/settings.conf`: secuencia con
  `removeuser` y `shellprocess` tras `unpackfs`.
- `config/includes.chroot/etc/calamares/modules/removeuser.conf`: borra `luca`.
- `config/includes.chroot/etc/calamares/modules/shellprocess.conf`: ejecuta el
  script de limpieza en el destino.
- `config/includes.chroot/etc/calamares/modules/users.conf`: pide contraseña de
  usuario y de root, sin presets.
- `config/includes.chroot/etc/calamares/modules/displaymanager.conf`:
  `desktopFile: "xfce"`.
- `config/includes.chroot/usr/local/bin/lucax-clean-target`: limpieza del
  sistema instalado.
- `config/includes.chroot/usr/share/xsessions/lucax.desktop`: sesión Live.
- `config/includes.chroot/usr/local/bin/lucax-session`: lanza Calamares y XFCE.
- `config/includes.chroot/etc/lightdm/lightdm.conf.d/99-lucax.conf`:
  sesión `lucax` y autologin (solo Live).
- `config/includes.chroot/usr/share/applications/lucax-instalador.desktop`:
  única entrada del instalador en el menú.
- `config/package-lists/lucax.list.chroot`: lista de paquetes.
- `config/includes.chroot/usr/share/backgrounds/fondo_lucax_*_4k.png`: los tres
  fondos nuevos (azul, verde y amarillo).
- `config/includes.chroot/usr/share/applications/lucax-discos.desktop`: entrada
  **Discos** del menú Sistema.
- `config/hooks/0600-lucax-014.chroot`: elimina `calamares.desktop` y
  `xfce4-web-browser.desktop`.
- `packaging/lucax-updater/`: fuente del paquete del actualizador (script,
  política, unidades systemd, aviso y clave pública del repositorio).
- `packaging/lucax-base/`: metapaquete con `/etc/lucax-version`.
- `repo/`: repositorio APT plano (`Packages`, `Release`, `InRelease` y `.deb`).
- `tools/build-lucax-repo.sh`: construye y firma los paquetes y el repositorio.
- `tools/bootstrap-lucax-updates.sh`: añade el canal a instalaciones antiguas.
- `tools/make-iso-025.sh`: construye la ISO 0.1.25 desde la 0.1.24.
- `config/packages.chroot/lucax-*.deb`: paquetes que live-build instala en la
  ISO.
- `config/hooks/0620-lucax-updater.chroot`: verifica el actualizador en la ISO.

## Construir y verificar

Repositorio de actualizaciones (necesita la clave de firma local):

```sh
cd lucax
tools/build-lucax-repo.sh
```

ISO 0.1.25 partiendo de la 0.1.24 (sin sudo):

```sh
tools/make-iso-025.sh
./verify.sh lucax-0.1.25-amd64.iso
```

`make-iso-025.sh` usa los `.deb` ya versionados en `repo/` (así no hace falta
la clave privada para reconstruir la ISO). Necesita `lucax-0.1.24-amd64.iso` en
el directorio del proyecto. Para regenerar antes el repositorio, ejecuta
`REFRESH_REPO=1 tools/make-iso-025.sh`.

La ISO también se puede reconstruir con live-build:

```sh
./build.sh
```

## Seguridad

- **No hay contraseñas personales guardadas en archivos ni scripts.**
- La sesión Live usa `luca` sin contraseña y `sudo` sin contraseña solo en vivo.
- El sistema instalado pide las contraseñas durante la instalación: usuario,
  verificación y contraseña de root.

## Notas

- No se ha tocado `/media/luca/EPICURO/lucax-remaster`.
- Las capturas del usuario están en `/media/luca/EPICURO/capturas lucax`.
- Guest Additions se instalan manualmente desde VirtualBox dentro de la sesión
  Live; los cambios no persisten tras reiniciar.
