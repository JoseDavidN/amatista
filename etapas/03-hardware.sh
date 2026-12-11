#!/usr/bin/env bash
# Correcciones de hardware detectadas: la parte del sistema (firmware,
# módulos...). La parte del usuario la aplica amatista-configurar.
set -euo pipefail
source "$REPO/lib/hardware.sh"

ORIGEN=/usr/share/amatista/sistema/hardware
hubo=0
for c in $(hw_correcciones); do
  if [[ -d $ORIGEN/$c/sistema ]]; then
    sudo cp -r --no-preserve=ownership "$ORIGEN/$c/sistema/." /
    echo "corrección de hardware: $c"
    hubo=1
  fi
done

# NVIDIA (controlador propio): sin el gancho "kms" la imagen de arranque no
# carga nouveau antes que nvidia (recomendación de la wiki de Arch)
if pacman -Qq nvidia-open-dkms &>/dev/null && grep -qE '^HOOKS=\(.*\bkms\b' /etc/mkinitcpio.conf; then
  sudo sed -i -E '/^HOOKS=/ s/ kms\b//' /etc/mkinitcpio.conf
  hubo=1
fi
if ((hubo)); then sudo mkinitcpio -P; fi
echo "hardware: listo"
