# LucaX 0.1.21

Distribución **Live USB/DVD** basada en Ubuntu 22.04 (Jammy) y XFCE, pensada
para probarse en una máquina virtual e **instalarse** en el equipo con
Calamares. Al arrancar muestra una única entrada, `Install LucaX`, y abre el
instalador directamente.

![Escritorio de LucaX](docs/imagenes/escritorio-lucax.png)

## Descarga

La imagen de esta versión está publicada en **Releases**:

```text
lucax-0.1.21-amd64.iso
sha256: e3088365db6cddd9c6cf43d4ef137b970fa0eef619886bb2e69ca1c3dbf303a0
volumen: LUCAX_0.1.21
tamaño: 1,6 GB
```

Es una ISO **solo BIOS** (isolinux), arrancable desde USB con Rufus, balenaEtcher
o `dd`. No arranca en modo EFI.

## Qué incluye

- **Instalador Calamares** en español: disco, usuario, contraseña de usuario y
  contraseña de **root**. No reutiliza la contraseña de usuario para root.
- **GRUB** en el sistema instalado con la entrada `Start LucaX`.
- **Escritorio XFCE** con panel, Thunar, terminal y los ajustes ya aplicados.
- **Hora correcta** (`Europe/Madrid`, RTC en UTC y `systemd-timesyncd`).
- **Red por cable** gestionada por NetworkManager (Ubuntu la deja *unmanaged*
  por defecto; aquí se corrige).
- **LibreOffice completo** en el menú *Oficina*: Writer, Calc, Impress, Draw,
  Math y Base.
- **GIMP 2.10** en el menú *Gráfico*.
- **Discos** (gnome-disk-utility) y **GParted** en *Aplicaciones → Sistema* para
  ver discos, particiones, sistemas de archivos y estado SMART.
- **Firefox ESR** en español como navegador.
- **Tres fondos 4K** adicionales (azul, verde y amarillo) en
  *Configuración → Escritorio → Fondo*.
- El usuario del Live (`luca` / `lucax`) **se elimina al instalar**, junto con
  su autologin y sus permisos temporales de sudo.

## Probarla en VirtualBox

| Ajuste | Valor |
|---|---|
| Tipo / Versión | Linux → Ubuntu (64-bit) |
| RAM | 4096 MB (mínimo 3072) |
| CPUs | 2 |
| Disco duro | VDI dinámico de 25–30 GB, en SATA |
| EFI | **Desactivada** (la ISO es solo BIOS) |
| Vídeo | VBoxSVGA, 128 MB, 3D desactivado |
| Red | NAT |

En VirtualBox 7 hay que elegir **«Skip Unattended Installation»** al crear la
máquina; si no, VirtualBox intenta instalar Ubuntu por su cuenta.

> Calamares muestra *«There are no partitions to install on»* si la máquina
> virtual no tiene ningún disco duro añadido.

## Instalar

1. Arranca la ISO y elige `Install LucaX`.
2. En el Live, la contraseña de administrador es `lucax` (solo para la sesión
   Live; no se copia al sistema instalado).
3. Elige disco, teclado, zona horaria (`Europe/Madrid`), usuario, contraseña y
   contraseña de **root**.
4. Al terminar, **expulsa la ISO** o pon el disco duro primero en el orden de
   arranque. Si no, volverás a entrar en el Live.
5. Arranca el sistema instalado: en GRUB verás `Start LucaX`.

## Estructura del repositorio

```text
build.sh                 compilación de la ISO con live-build
verify.sh                comprobaciones automáticas de la ISO generada
bin/wget                 envoltorio de descarga usado durante la compilación
config/                  configuración de live-build
├── binary               nombre y volumen de la ISO
├── hooks                personalizaciones (branding, Firefox, limpieza…)
├── includes.chroot      archivos que se copian al sistema
│   ├── etc/calamares    instalador y marca
│   ├── etc/default/grub GRUB_DISTRIBUTOR="Start LucaX"
│   └── usr/share/...    fondos, iconos, lanzadores
├── includes.binary      isolinux y menú de arranque
└── package-lists        paquetes incluidos
docs/                    guía de uso, documento de proceso e imágenes
```

La ISO se genera con:

```sh
sudo ./build.sh          # live-build; pide la contraseña del usuario
./verify.sh lucax-0.1.21-amd64.iso
```

`verify.sh` monta la ISO, extrae el `filesystem.squashfs` y comprueba el menú de
arranque, los paquetes, los archivos críticos, el bootloader de Calamares, el
reloj, la red, LibreOffice, GIMP, los discos y los fondos.

> El archivo `config/includes.chroot/usr/share/lucax/firefox-esr-es-ES.tar.xz`
> (Firefox ESR en español, ~89 MB) no se guarda en el repositorio. Si quieres
> reconstruir la ISO, colócalo en esa ruta antes de compilar.

## Documentación

- [`docs/GUIA_LUCAX.pdf`](docs/GUIA_LUCAX.pdf): guía de uso paso a paso.
- [`docs/proceso.odt`](docs/proceso.odt): documento de proceso (editable).
- [`docs/imagenes/`](docs/imagenes): capturas, logotipo y fondos.
- [`docs/pedrozilla/`](docs/pedrozilla): cómo instalar el navegador Pedrozilla.

## Estado conocido de 0.1.21

- El icono de **Discos** no se ve en el menú: el tema solo tenía el icono en
  SVG y la ISO no incluye el cargador SVG de gdk-pixbuf. Corregido en la
  siguiente compilación con iconos PNG.
- **Pedrozilla** no está incluido en esta versión. La guía de instalación del
  navegador está en [`docs/pedrozilla/`](docs/pedrozilla).

## Créditos

LucaX se apoya en Ubuntu, Debian live-build, XFCE, Calamares, LibreOffice,
GIMP, Firefox y las herramientas de GNOME y GParted. Cada componente mantiene su
propia licencia.
