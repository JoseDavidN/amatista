#!/usr/bin/env bash
# Genera sistema/mimeapps.list: las apps predeterminadas de Amatista para
# todo el sistema (el paquete amatista-sistema lo instala como
# /usr/share/applications/hyprland-mimeapps.list). Cada app queda para los
# tipos que declara su .desktop; si dos declaran el mismo, gana la última
# (zathura también abre imágenes, por eso va antes que lximage-qt).
# Necesita esas apps instaladas: ejecutarlo en un equipo con Amatista.
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
SALIDA="$REPO/sistema/mimeapps.list"

declare -A app=()
orden=()
asignar() {
  [[ -z ${app[$2]:-} ]] && orden+=("$2")
  app[$2]=$1
}
declarados() {
  local archivo=$1
  [[ $archivo == /* ]] || archivo=/usr/share/applications/$1
  [[ -f $archivo ]] || { echo "falta $archivo" >&2; return 1; }
  sed -n 's/^MimeType=//p' "$archivo" | tr ';' '\n' | grep -v '^$'
}

# Neovim dentro de kitty: config/applications/amatista-nvim.desktop
for d in org.pwmt.zathura-pdf-mupdf.desktop lximage-qt.desktop mpv.desktop \
         "$REPO/config/applications/amatista-nvim.desktop"; do
  tipos=$(declarados "$d")
  while IFS= read -r t; do asignar "$(basename "$d")" "$t"; done <<<"$tipos"
done
# Formatos que lximage-qt abre (con kimageformats) pero no declara
for t in image/avif image/heic image/heif image/jxl; do asignar lximage-qt.desktop "$t"; done
for t in text/markdown text/x-markdown; do asignar amatista-nvim.desktop "$t"; done
asignar amatista-yazi.desktop inode/directory
for t in text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https; do
  asignar mitis.desktop "$t"
done

{
  echo "# Apps predeterminadas de Amatista (herramientas/construir-mimeapps.sh)."
  echo "# Las que elijas tú (~/.config/mimeapps.list) tienen prioridad."
  echo "[Default Applications]"
  for t in "${orden[@]}"; do echo "$t=${app[$t]};"; done
} > "$SALIDA"
echo "$SALIDA: ${#orden[@]} tipos"
