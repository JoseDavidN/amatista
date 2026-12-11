#!/usr/bin/env bash
# Repo pacman [amatista] (paquetes firmados) y su clave
set -euo pipefail
source "$REPO/lib/repo.sh"

repo_completo
repo_clave
repo_pacman_conf
