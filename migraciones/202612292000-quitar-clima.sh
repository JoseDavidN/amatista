#!/usr/bin/env bash
# El módulo de clima se quitó del escritorio (la cápsula del centro ahora es
# hora / fecha): se borra la ubicación que recordaba.
set -euo pipefail
rm -f "$HOME/.local/state/amatista/clima.json"
