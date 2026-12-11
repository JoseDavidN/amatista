#!/usr/bin/env bash
# Configuración de tu usuario desde /usr/share/amatista (amatista-configurar):
# ~/.config, ~/.zshrc, fondos... Lo que ya tengas se respalda (.respaldo-FECHA).
set -euo pipefail

AMATISTA_FUENTE=/usr/share/amatista /usr/bin/amatista-configurar
