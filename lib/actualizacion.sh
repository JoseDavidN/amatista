#!/usr/bin/env bash
# ==========================================================
# Migraciones (las usa amatista-configurar)
#
# Migraciones: migraciones/AAAAMMDDHHMM-descripcion.sh, se ejecutan una sola vez
# por equipo, en orden. Las ya hechas se anotan en
# ~/.local/state/amatista/migraciones/ (un archivo vacío por migración).
# ==========================================================

MIGRACIONES_HECHAS="$HOME/.local/state/amatista/migraciones"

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
