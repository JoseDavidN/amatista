#!/usr/bin/env bash
# ==========================================================
# Copia local del repo y migraciones (las usan el instalador y amatista-actualizar)
#
# Copia local: ~/.local/share/amatista (git, rama main). amatista-actualizar
# trae ahí los cambios y desde ahí aplica la configuración.
#
# Migraciones: migraciones/AAAAMMDDHHMM-descripcion.sh, se ejecutan una sola vez
# por equipo, en orden. Las ya hechas se anotan en
# ~/.local/state/amatista/migraciones/ (un archivo vacío por migración).
# ==========================================================

COPIA_AMATISTA="$HOME/.local/share/amatista"
URL_AMATISTA="https://github.com/JoseDavidN/amatista.git"
MIGRACIONES_HECHAS="$HOME/.local/state/amatista/migraciones"

# Deja la copia local lista para actualizarse (la instalación sigue aunque falle)
preparar_copia_local() {
  local url
  if [[ -d "$COPIA_AMATISTA/.git" ]]; then
    echo "copia local: ya existe ($COPIA_AMATISTA)"
    return 0
  fi
  url="$(git -C "$REPO" remote get-url origin 2>/dev/null || echo "$URL_AMATISTA")"
  rm -rf "$COPIA_AMATISTA.tmp"
  mkdir -p "$(dirname "$COPIA_AMATISTA")"
  if git clone -q --branch main "$url" "$COPIA_AMATISTA.tmp"; then
    rm -rf "$COPIA_AMATISTA"
    mv "$COPIA_AMATISTA.tmp" "$COPIA_AMATISTA"
    echo "copia local: $COPIA_AMATISTA ($(git -C "$COPIA_AMATISTA" rev-parse --short HEAD))"
  else
    rm -rf "$COPIA_AMATISTA.tmp"
    echo "aviso: no se pudo preparar la copia local; amatista-actualizar la descargará"
  fi
}

migraciones_pendientes() {
  local m
  for m in "$REPO"/migraciones/*.sh; do
    [[ -f $m ]] || continue
    [[ -e "$MIGRACIONES_HECHAS/$(basename "$m")" ]] || echo "$m"
  done
}

# Una instalación nueva ya incluye lo que hacen las migraciones de su versión
migraciones_marcar_todas() {
  local m
  mkdir -p "$MIGRACIONES_HECHAS"
  for m in "$REPO"/migraciones/*.sh; do
    [[ -f $m ]] && touch "$MIGRACIONES_HECHAS/$(basename "$m")"
  done
  return 0
}

# Ejecuta las pendientes en orden; se detiene en la primera que falle
migraciones_ejecutar() {
  local m n=0
  mkdir -p "$MIGRACIONES_HECHAS"
  while IFS= read -r m; do
    echo "migración: $(basename "$m" .sh)"
    if REPO="$REPO" bash "$m"; then
      touch "$MIGRACIONES_HECHAS/$(basename "$m")"
      n=$((n + 1))
    else
      echo "error: falló la migración $(basename "$m"); se repetirá en la próxima actualización"
      return 1
    fi
  done < <(migraciones_pendientes)
  echo "migraciones: $n aplicadas"
}
