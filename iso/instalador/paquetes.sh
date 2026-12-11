#!/usr/bin/env bash
# Paquetes que instala el instalador de Amatista (lo usan el instalador y
# iso/construir.sh, que los mete en la ISO para instalar sin internet)

# Sistema base: Btrfs con instantáneas (snapper, snap-pac, grub-btrfs), zram,
# GRUB, red, sudo y herramientas para compilar (AUR). Amatista va aparte.
paquetes_base() {
  printf '%s\n' base linux linux-firmware grub efibootmgr btrfs-progs \
    snapper snap-pac grub-btrfs inotify-tools zram-generator \
    networkmanager sudo base-devel zsh yay-bin
}

# Todo lo que lib/hardware.sh puede pedir, para cualquier equipo
# (el instalador solo instala lo que detecta)
paquetes_hardware_todos() {
  printf '%s\n' intel-ucode amd-ucode vulkan-intel intel-media-driver libva-intel-driver \
    vulkan-radeon nvidia-open-dkms nvidia-utils libva-nvidia-driver linux-headers \
    sof-firmware alsa-ucm-conf power-profiles-daemon
  local f
  for f in "$REPO"/sistema/hardware/*/paquetes.txt; do
    [[ -f $f ]] && grep -vE '^\s*(#|$)' "$f"
  done
  return 0
}
