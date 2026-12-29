#!/usr/bin/env bash
# ==========================================================
# Comprueba que el repo cumple DISENO.md y ARQUITECTURA.md.
# Uso: herramientas/verificar.sh   (antes de cada commit)
# Termina en 0 si todo está bien; si no, lista cada falla.
# ==========================================================
set -uo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$RAIZ" || exit 1

fallas=0
falla() { printf '  ✗ %s\n' "$1"; fallas=$((fallas + 1)); }
seccion() { printf '\n%s\n' "$1"; }

# Archivos de texto del repo (los que sigue git, sin binarios)
mapfile -t TEXTO < <(git ls-files -z | xargs -0 grep -IlE '' 2>/dev/null)

# ---------- 1. Paleta: solo colores de DISENO.md ----------
seccion "Paleta (colores fuera de DISENO.md)"
declare -A PALETA=()
while read -r c; do PALETA["$c"]=1; done < <(grep -oiE '#[0-9a-f]{6}\b' DISENO.md | tr 'A-F' 'a-f' | sort -u)
if ((${#PALETA[@]} == 0)); then
  falla "DISENO.md no tiene colores"
fi
# Arte generado (fondos, cursor, SVG) y documentos: fuera de la regla
for f in "${TEXTO[@]}"; do
  case "$f" in
    herramientas/*|assets/*|licencias/*|*.svg|*.md|LICENSE) continue ;;
  esac
  while IFS=: read -r linea color; do
    color=$(tr 'A-F' 'a-f' <<<"$color")
    hex=${color#\#}
    if ((${#hex} == 8)); then
      # #AARRGGBB (Qt) o #RRGGBBAA: vale si el color, sin la transparencia, es de la paleta
      [[ -n ${PALETA[#${hex:2:6}]:-} || -n ${PALETA[#${hex:0:6}]:-} ]] && continue
    else
      [[ -n ${PALETA[$color]:-} ]] && continue
    fi
    falla "$f:$linea usa $color"
  done < <(grep -noiE '#[0-9a-f]{6}([0-9a-f]{2})?\b' "$f" | sed -E 's/^([0-9]+):/\1:/')
done

# ---------- 2. QML: colores solo desde Tema ----------
seccion "QML (colores escritos a mano fuera de Comun/Tema.qml)"
while IFS= read -r l; do
  falla "$l"
done < <(git grep -nE '"#[0-9a-fA-F]{6,8}"' -- 'config/quickshell/escritorio/*.qml' 'sistema/greetd/greeter/*.qml' \
           ':!config/quickshell/escritorio/Comun/Tema.qml')

# ---------- 3. GTK 3 y 4: el mismo archivo ----------
seccion "GTK (gtk-3.0 y gtk-4.0 iguales)"
cmp -s config/gtk-3.0/gtk.css config/gtk-4.0/gtk.css || falla "config/gtk-3.0/gtk.css y config/gtk-4.0/gtk.css son distintos"

# ---------- 4. Módulos de Quickshell: qmldir completo ----------
seccion "Módulos de Quickshell (qmldir)"
for q in config/quickshell/escritorio/*/qmldir; do
  d=$(dirname "$q")
  modulo="qs.$(basename "$d")"
  head -n1 "$q" | grep -qx "module $modulo" || falla "$q: la primera línea debe ser \"module $modulo\""
  for f in "$d"/*.qml; do
    [[ -f $f ]] || continue
    grep -qE "[[:space:]]$(basename "$f")\$" "$q" || falla "$q: falta $(basename "$f")"
  done
  while read -r archivo; do
    [[ -f $d/$archivo ]] || falla "$q: nombra $archivo, que no existe"
  done < <(awk 'NR > 1 && NF { print $NF }' "$q")
done

# ---------- 5. Scripts ----------
seccion "Scripts (nombre, intérprete y sintaxis)"
for f in config/bin/*; do
  n=$(basename "$f")
  [[ $n == amatista-* ]] || falla "$f: los scripts del usuario se llaman amatista-*"
  head -n1 "$f" | grep -qE '^#!' || falla "$f: falta la línea #! del intérprete"
done
for f in "${TEXTO[@]}"; do
  case "$f" in
    *.sh|*.install|*/PKGBUILD) ;;
    *) head -n1 "$f" 2>/dev/null | grep -qE '^#!.*\b(ba)?sh\b' || continue ;;
  esac
  bash -n "$f" 2>/dev/null || falla "$f: error de sintaxis (bash -n)"
done

# ---------- 6. Listas de paquetes ----------
seccion "Listas de paquetes"
while read -r p; do
  grep -qx "$p" <(grep -vE '^\s*(#|$)' paquetes/listas/recompilar-aur.txt) ||
    falla "paquetes/listas/aur.txt: $p no está en recompilar-aur.txt (la ISO no lo tendría)"
done < <(grep -vE '^\s*(#|$)' paquetes/listas/aur.txt)
dup=$(grep -vhE '^\s*(#|$)' paquetes/listas/oficiales.txt paquetes/listas/aur.txt | sort | uniq -d)
[[ -z $dup ]] || falla "paquetes repetidos en las listas: $(paste -sd ' ' <<<"$dup")"

# ---------- Resultado ----------
echo
if ((fallas)); then
  printf '%d falla(s). Corrígelas o, si es una decisión nueva, actualiza DISENO.md o ARQUITECTURA.md.\n' "$fallas"
  exit 1
fi
echo "✓ Todo cumple DISENO.md y ARQUITECTURA.md"
