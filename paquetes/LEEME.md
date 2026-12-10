# Paquetes de Amatista

Cada carpeta tiene el `PKGBUILD` de un paquete del repo `[amatista]` (ver
`PAQUETES.md`). Toman los archivos de este mismo repo; la versión es
`AAAA.MM.DD.N` del último commit que tocó sus archivos (`version.sh`).

Compilar uno para probarlo, sin ensuciar el repo:

```bash
cd paquetes/amatista-escritorio
BUILDDIR=/tmp/amatista/build PKGDEST=/tmp/amatista/paquetes SRCDEST=/tmp/amatista/fuentes \
  makepkg -d -f -c
```

- `amatista-iconos` descarga Colloid de GitHub (etiqueta fija en `_etiqueta`).
- `mitis-bin` descarga el AppImage del release `v$pkgver` de Mitis; para probarlo
  sin release, copia el AppImage a `SRCDEST` con el nombre `Mitis-<versión>-x86_64.AppImage`.
- `aur.txt`: paquetes del AUR que el repo recompila (`chromium-widevine`, `yay-bin`).
- Al cambiar las apps predeterminadas: `herramientas/construir-mimeapps.sh`.
