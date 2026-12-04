# Instalar Pedrozilla en LucaX

Pedrozilla es un navegador escrito en Python sobre Qt WebEngine (Chromium).
LucaX 0.1.21 **no lo incluye**; estos son los pasos para instalarlo a mano en el
sistema ya instalado, tal como se probaron.

> Donde antes aparecía el usuario de pruebas (`lucaa`), aquí se usa
> `/home/<usuario>`: sustituye `<usuario>` por el nombre de cuenta que elegiste
> en Calamares.

## 1. Preparar el sistema

```sh
sudo apt --fix-broken install
sudo apt install git
sudo apt install python3-venv
sudo apt install libxcb-cursor0
```

## 2. Descargar el código y las dependencias

```sh
cd ~
git clone https://github.com/ravesh1t/pedrozilla.git
cd pedrozilla
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

## 3. Crear el lanzador

```sh
nano ~/pedrozilla/lanzar.sh
```

Contenido (con tu ruta personal):

```sh
#!/bin/bash
cd /home/<usuario>/pedrozilla
source venv/bin/activate
python3 -m pedrozilla
```

Hazlo ejecutable:

```sh
chmod +x ~/pedrozilla/lanzar.sh
```

## 4. Añadirlo al menú

```sh
mkdir -p ~/.local/share/applications
nano ~/.local/share/applications/pedrozilla.desktop
```

```ini
[Desktop Entry]
Name=Pedrozilla
Comment=Pedrozilla
Exec=/home/<usuario>/pedrozilla/lanzar.sh
Icon=/home/<usuario>/pedrozilla/pedrozilla/pedrozilla.ico
Terminal=false
Type=Application
Categories=Network;
```

Guarda y cierra. Aparecerá en **Aplicaciones → Internet → Pedrozilla**.

## Capturas del proceso

| Paso | Captura |
|---|---|
| Dependencias y `git` | ![](paso1.png) |
| Clonar el repositorio | ![](paso2.png) |
| `python3-venv` | ![](paso3.png) |
| `pip install -r requirements.txt` | ![](paso4.png) |
| Crear `lanzar.sh` | ![](paso5.png) ![](paso6.png) |
| Dar permiso de ejecución | ![](paso7.png) |
| Carpeta de aplicaciones | ![](paso8.png) ![](paso9.png) |
| Entrada `.desktop` | ![](paso10.png) |
| `libxcb-cursor0` | ![](paso11.png) |
| Resultado en el menú | ![](resultado.png) |

## Nota sobre la versión siguiente

En la compilación siguiente de LucaX, Pedrozilla ya viene preinstalado en
`/opt/pedrozilla` con su entrada en el menú, sin depender del nombre de usuario.
