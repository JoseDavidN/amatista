#!/usr/bin/env bash
# Amatista completo (metapaquete) y lo que pide este equipo: controladores de
# video, microcódigo, energía... (lib/hardware.sh). Los paquetes de Amatista
# configuran el sistema al instalarse: servicios, inicio de sesión (greetd),
# tema de arranque (GRUB, Plymouth y consola), apps predeterminadas y tema GTK.
set -euo pipefail
source "$REPO/lib/hardware.sh"

# Reintenta hasta 3 veces: un servidor lento o un corte de red a mitad de la
# descarga no debe detener la instalación (lo ya descargado queda en caché)
reintentar() {
  local intento
  for intento in 1 2 3; do
    "$@" && return 0
    echo "Falló el intento $intento de 3; reintentando en 10 s..."
    sleep 10
  done
  return 1
}

mapfile -t PAQUETES < <(hw_paquetes)
PAQUETES=(amatista base-devel "${PAQUETES[@]}")
# yay (paquetes del AUR): ya compilado en el repo [amatista]
command -v yay >/dev/null || PAQUETES+=(yay-bin)

echo "Paquetes: ${PAQUETES[*]}"
reintentar sudo pacman -Syu --needed --noconfirm "${PAQUETES[@]}"
