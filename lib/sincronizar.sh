#!/usr/bin/env bash
# ==========================================================
# Configuración de Amatista en el equipo, con huellas (como los .pacnew de pacman)
#
#   sincronizar_configuracion instalar
#       Primera instalación (o reinstalar): respalda lo que haya
#       (.respaldo-FECHA) y copia todo.
#   sincronizar_configuracion actualizar
#       Después de traer una versión nueva:
#       · archivo que no tocaste           -> se reemplaza
#       · archivo que editaste             -> la versión nueva queda al lado (.nuevo)
#       · archivo que Amatista ya no trae  -> se borra si no lo tocaste
#
# Huellas: ~/.local/state/amatista/huellas
#   sha256 de la última versión de Amatista instalada <TAB> ruta
# Pendientes de revisar (.nuevo): ~/.local/state/amatista/pendientes
#
# Necesita REPO (carpeta del repo) y lib/hardware.sh.
# ==========================================================

ESTADO_AMATISTA="$HOME/.local/state/amatista"
HUELLAS="$ESTADO_AMATISTA/huellas"
PENDIENTES="$ESTADO_AMATISTA/pendientes"

# Carpetas que se copian completas a ~/.config
CARPETAS_CONFIG=(hypr kitty yazi nvim quickshell gtk-3.0 gtk-4.0 qt6ct xdg-desktop-portal
                 lximage-qt mpv zathura satty fastfetch)

# Archivos que el propio sistema reescribe: se copian solo si faltan y no se
# siguen (el selector de fondos guarda el fondo elegido en hyprpaper.conf;
# Neovim anota las versiones de sus plugins en nvim-pack-lock.json; qt6ct
# guarda en qt6ct.conf la posición de su ventana)
SOLO_SI_FALTA=(
  "$HOME/.config/hypr/hyprpaper.conf"
  "$HOME/.config/nvim/nvim-pack-lock.json"
  "$HOME/.config/qt6ct/qt6ct.conf"
)

declare -gA _ORIGEN=()   # destino -> archivo del repo

_agregar() { _ORIGEN["$2"]="$1"; }

# Qué archivo del repo va a qué ruta del equipo. Lo último pisa a lo anterior
# (las correcciones de hardware reemplazan archivos de la configuración base).
_mapa() {
  local c f d
  _ORIGEN=()
  for c in "${CARPETAS_CONFIG[@]}"; do
    [[ -d "$REPO/config/$c" ]] || continue
    while IFS= read -r -d '' f; do
      _agregar "$f" "$HOME/.config/${f#"$REPO/config/"}"
    done < <(find "$REPO/config/$c" -type f -print0)
  done
  _agregar "$REPO/config/zshrc" "$HOME/.zshrc"
  _agregar "$REPO/config/xdg-terminals.list" "$HOME/.config/xdg-terminals.list"
  for f in "$REPO"/config/systemd/user/*; do
    [[ -f $f ]] && _agregar "$f" "$HOME/.config/systemd/user/${f##*/}"
  done
  for f in "$REPO"/config/applications/*.desktop; do
    [[ -f $f ]] && _agregar "$f" "$HOME/.local/share/applications/${f##*/}"
  done
  for f in "$REPO"/config/bin/*; do
    [[ -f $f ]] && _agregar "$f" "$HOME/.local/bin/${f##*/}"
  done
  # Correcciones de hardware detectadas (por ejemplo, el perfil de audio)
  for c in $(hw_correcciones); do
    d="$REPO/sistema/hardware/$c/config"
    [[ -d $d ]] || continue
    while IFS= read -r -d '' f; do
      _agregar "$f" "$HOME/.config/${f#"$d/"}"
    done < <(find "$d" -type f -print0)
  done
}

# Contenido final de un archivo en este equipo (rutas que dependen del usuario)
_renderizar() {
  local origen=$1 destino=$2
  case "$destino" in
    "$HOME/.config/qt6ct/qt6ct.conf") sed "s|@HOME@|$HOME|" "$origen" ;;
    "$HOME/.config/hypr/hyprpaper.conf")
      sed "s|~/Imágenes/wallpaper|${FONDOS:-$(xdg-user-dir PICTURES)/wallpaper}|" "$origen" ;;
    *) cat "$origen" ;;
  esac
}

_hash() { sha256sum "$1" | cut -c1-64; }

_solo_si_falta() {
  local r
  for r in "${SOLO_SI_FALTA[@]}"; do [[ $1 == "$r" ]] && return 0; done
  return 1
}

# Huella de un archivo (la usa "amatista-actualizar revisar" al resolver un .nuevo)
huella_fijar() {
  local ruta=$1 hash=$2 tmp
  mkdir -p "$ESTADO_AMATISTA"
  tmp="$(mktemp)"
  [[ -f $HUELLAS ]] && awk -F'\t' -v r="$ruta" '$2 != r' "$HUELLAS" > "$tmp"
  printf '%s\t%s\n' "$hash" "$ruta" >> "$tmp"
  sort -t$'\t' -k2 "$tmp" > "$HUELLAS"
  rm -f "$tmp"
}

# Archivos .nuevo que siguen sin revisar
pendientes_listar() {
  local r
  [[ -f $PENDIENTES ]] || return 0
  while IFS= read -r r; do
    [[ -n $r && -e "$r.nuevo" ]] && echo "$r"
  done < "$PENDIENTES"
}

sincronizar_configuracion() {
  local modo=$1 fecha tmp destino origen nueva anterior actual permisos r h c
  local n_copiados=0 n_iguales=0 n_nuevos=0 n_borrados=0
  fecha="$(date +%Y%m%d-%H%M%S)"
  tmp="$(mktemp -d)"
  mkdir -p "$ESTADO_AMATISTA"

  declare -A viejas=() vistos=()
  if [[ -f $HUELLAS ]]; then
    while IFS=$'\t' read -r h r; do [[ -n $r ]] && viejas["$r"]=$h; done < "$HUELLAS"
  fi

  _mapa

  # Instalar: lo que haya se respalda completo, como siempre
  if [[ $modo == instalar ]]; then
    for c in "${CARPETAS_CONFIG[@]}"; do
      if [[ -e "$HOME/.config/$c" || -L "$HOME/.config/$c" ]]; then
        mv "$HOME/.config/$c" "$HOME/.config/$c.respaldo-$fecha"
        echo "respaldo: $HOME/.config/$c.respaldo-$fecha"
      fi
    done
    for r in "$HOME/.zshrc" "$HOME/.config/xdg-terminals.list"; do
      if [[ -e $r || -L $r ]]; then
        mv "$r" "$r.respaldo-$fecha"
        echo "respaldo: $r.respaldo-$fecha"
      fi
    done
  fi

  : > "$tmp/huellas"
  : > "$tmp/pendientes"
  for destino in "${!_ORIGEN[@]}"; do
    origen="${_ORIGEN[$destino]}"
    vistos["$destino"]=1
    permisos="$(stat -c %a "$origen")"
    [[ $destino == "$HOME/.local/bin/"* ]] && permisos=755   # scripts, aunque git no traiga el +x
    _renderizar "$origen" "$destino" > "$tmp/archivo"
    nueva="$(_hash "$tmp/archivo")"
    anterior="${viejas[$destino]:-}"
    actual=""
    [[ -f $destino ]] && actual="$(_hash "$destino")"

    if _solo_si_falta "$destino"; then
      if [[ -z $actual ]]; then
        install -Dm"$permisos" "$tmp/archivo" "$destino"
        echo "copiado: $destino"; n_copiados=$((n_copiados + 1))
      fi
      continue
    fi

    if [[ $actual == "$nueva" ]]; then
      # Ya está igual (también resuelve un .nuevo que quedó sobrando)
      chmod "$permisos" "$destino"
      rm -f "$destino.nuevo"
      printf '%s\t%s\n' "$nueva" "$destino" >> "$tmp/huellas"
      n_iguales=$((n_iguales + 1))
    elif [[ $modo == instalar ]]; then
      install -Dm"$permisos" "$tmp/archivo" "$destino"
      rm -f "$destino.nuevo"
      printf '%s\t%s\n' "$nueva" "$destino" >> "$tmp/huellas"
      echo "copiado: $destino"; n_copiados=$((n_copiados + 1))
    elif [[ -n $anterior && $anterior == "$nueva" ]]; then
      # Amatista no cambió este archivo: se respeta lo tuyo (editado o borrado)
      printf '%s\t%s\n' "$anterior" "$destino" >> "$tmp/huellas"
      [[ -e "$destino.nuevo" ]] && echo "$destino" >> "$tmp/pendientes"
      n_iguales=$((n_iguales + 1))
    elif [[ -z $actual || ( -n $anterior && $actual == "$anterior" ) ]]; then
      # Nuevo en Amatista, o no lo tocaste: se reemplaza
      install -Dm"$permisos" "$tmp/archivo" "$destino"
      rm -f "$destino.nuevo"
      printf '%s\t%s\n' "$nueva" "$destino" >> "$tmp/huellas"
      echo "actualizado: $destino"; n_copiados=$((n_copiados + 1))
    else
      # Lo editaste (o ya existía sin huella): la versión nueva queda al lado
      install -m"$permisos" "$tmp/archivo" "$destino.nuevo"
      [[ -n $anterior ]] && printf '%s\t%s\n' "$anterior" "$destino" >> "$tmp/huellas"
      echo "$destino" >> "$tmp/pendientes"
      echo "para revisar: $destino.nuevo"; n_nuevos=$((n_nuevos + 1))
    fi
  done

  # Archivos que Amatista ya no trae
  for r in "${!viejas[@]}"; do
    [[ -n ${vistos[$r]:-} ]] && continue
    if [[ -f $r && $(_hash "$r") == "${viejas[$r]}" ]]; then
      rm -f "$r" "$r.nuevo"
      echo "eliminado (ya no es parte de Amatista): $r"; n_borrados=$((n_borrados + 1))
    elif [[ -f $r ]]; then
      rm -f "$r.nuevo"
      echo "se conserva (lo editaste, ya no es parte de Amatista): $r"
    fi
  done

  sort -t$'\t' -k2 "$tmp/huellas" > "$HUELLAS"
  sort -u "$tmp/pendientes" > "$PENDIENTES"
  rm -rf "$tmp"
  echo "configuración: $n_copiados copiados, $n_iguales sin cambios, $n_nuevos para revisar, $n_borrados eliminados"
}
