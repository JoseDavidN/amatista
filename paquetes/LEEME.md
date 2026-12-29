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
- `mitis` compila Mitis (etiqueta `v$_mitis`) contra el Qt de Arch, que trae los códecs
  H.264 y AAC (el AppImage no). Su versión lleva la de Qt (`0.28.0_qt6.12.1`): el workflow,
  que corre cada día, lo recompila cuando Arch sube Qt. Necesita Qt instalado: se compila
  con `makepkg -s` (o en un contenedor `archlinux:base-devel`). Sustituye a `mitis-bin`
  (`replaces=`), que `publicar.sh` retiró del repo (`RETIRADOS`).
- `tirion` compila la última etiqueta `v*` de Tirion, el visor de Markdown. Como Mitis, se
  compila con `makepkg -s`; no usa partes privadas de Qt, así que no depende de su versión.
- `listas/`: `oficiales.txt` y `aur.txt` son las dependencias del metapaquete `amatista`;
  `recompilar-aur.txt`, los paquetes del AUR que el repo compila (`chromium-widevine`, `yay-bin`).
- Al cambiar las apps predeterminadas: `herramientas/construir-mimeapps.sh`.
