#!/usr/bin/env bash
# Detección de hardware (la usan install.sh y las etapas). No necesita root
# ni paquetes extra: lee /proc y /sys.

# Nombre del procesador
hw_cpu() {
  sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo | head -n 1 | sed 's/(R)//g; s/(TM)//g; s/  */ /g'
}

# Fabricantes de las tarjetas de video (intel, amd, nvidia), una por línea
hw_gpus() {
  local d clase vendor
  for d in /sys/bus/pci/devices/*; do
    clase=$(cat "$d/class" 2>/dev/null) || continue
    [[ $clase == 0x03* ]] || continue
    vendor=$(cat "$d/vendor" 2>/dev/null)
    case "$vendor" in
      0x8086) echo intel ;;
      0x1002) echo amd ;;
      0x10de) echo nvidia ;;
      *)      echo otra ;;
    esac
  done | sort -u
}

hw_tiene_gpu() { hw_gpus | grep -qx "$1"; }

# Gráfica Intel con Vulkan completo: Broadwell (2014) o más nueva, con el
# controlador anv. Ivy Bridge, Bay Trail y Haswell (identificadores 0x01xx,
# 0x04xx, 0x0axx, 0x0cxx, 0x0dxx, 0x0fxx) usan hasvk, experimental e
# incompleto; las anteriores (Sandy Bridge, Ironlake, GMA) no tienen Vulkan.
# Se descartan las viejas por su identificador: las nuevas no caen en esos
# rangos (salvo Apollo Lake, 0x0a84, que sí es moderna).
hw_intel_vulkan() {
  local d id
  for d in /sys/bus/pci/devices/*; do
    [[ $(cat "$d/vendor" 2>/dev/null) == 0x8086 ]] || continue
    [[ $(cat "$d/class" 2>/dev/null) == 0x03* ]] || continue
    id=$(cat "$d/device" 2>/dev/null) || continue
    case "$id" in
      0x0a84) return 0 ;;
      0x00*|0x01*|0x04*|0x0a*|0x0c*|0x0d*|0x0f*) continue ;;
      0x11*|0x25*|0x27*|0x29*|0x2a*|0x2e*|0x33*|0x35*|0x71*|0xa0*) continue ;;
    esac
    return 0
  done
  return 1
}

# Gráfica AMD con Vulkan (RADV): solo si el kernel la maneja con amdgpu.
# Las anteriores (TeraScale y las primeras GCN con el controlador radeon)
# no tienen Vulkan.
hw_amd_vulkan() {
  local d
  for d in /sys/bus/pci/devices/*; do
    [[ $(cat "$d/vendor" 2>/dev/null) == 0x1002 ]] || continue
    [[ $(cat "$d/class" 2>/dev/null) == 0x03* ]] || continue
    [[ $(basename "$(readlink "$d/driver" 2>/dev/null)") == amdgpu ]] && return 0
  done
  return 1
}

# Fabricante del procesador: intel, amd u otro
hw_cpu_fabricante() {
  case "$(sed -n 's/^vendor_id[[:space:]]*: //p' /proc/cpuinfo | head -n 1)" in
    GenuineIntel) echo intel ;;
    AuthenticAMD) echo amd ;;
    *)            echo otro ;;
  esac
}

# NVIDIA de la serie GTX 16 / RTX 20 (Turing) o más nueva: la única que
# admite el controlador abierto (nvidia-open). Turing empieza en el
# identificador 0x1e00; las anteriores (Pascal, Maxwell...) quedan con
# nouveau, que ya viene en mesa.
hw_nvidia_moderna() {
  local d id
  for d in /sys/bus/pci/devices/*; do
    [[ $(cat "$d/vendor" 2>/dev/null) == 0x10de ]] || continue
    [[ $(cat "$d/class" 2>/dev/null) == 0x03* ]] || continue
    id=$(cat "$d/device" 2>/dev/null) || continue
    (( id >= 0x1e00 )) && return 0
  done
  return 1
}

# Audio Intel con DSP (Sound Open Firmware): la mayoría de portátiles Intel
# desde 2019. Sin su firmware no hay sonido. Se reconoce por el módulo que el
# kernel elige para la tarjeta de audio (snd_sof_*).
hw_necesita_sof() {
  local d
  for d in /sys/bus/pci/devices/*; do
    [[ $(cat "$d/class" 2>/dev/null) == 0x04* ]] || continue
    modprobe -R "$(cat "$d/modalias")" 2>/dev/null | grep -q '^snd_sof' && return 0
  done
  return 1
}

hw_tiene_touchpad() { grep -qi 'touchpad' /proc/bus/input/devices 2>/dev/null; }

hw_tiene_bateria() { compgen -G '/sys/class/power_supply/BAT*' >/dev/null; }

# Correcciones de sistema/hardware/* que este equipo necesita (nombre de carpeta)
hw_correcciones() {
  local c
  for c in "$REPO"/sistema/hardware/*/; do
    [[ -x "$c/detectar" ]] && "$c/detectar" && basename "$c"
  done
  return 0
}

# Paquetes extra según el hardware detectado: solo lo que este equipo usa
hw_paquetes() {
  # Microcódigo del procesador (correcciones de seguridad y estabilidad).
  # GRUB lo carga solo al regenerar su menú (al instalar amatista-arranque).
  case "$(hw_cpu_fabricante)" in
    intel) echo intel-ucode ;;
    amd)   echo amd-ucode ;;
  esac

  # Intel: Vulkan (solo si su controlador está completo) y video por hardware
  # (VA-API). El sistema usa el driver de video que corresponda a la
  # generación (iHD desde Broadwell, i965 en las anteriores)
  if hw_tiene_gpu intel; then
    hw_intel_vulkan && echo vulkan-intel
    echo intel-media-driver
    echo libva-intel-driver
  fi

  # AMD: Vulkan, si la tarjeta lo admite (el video por hardware ya viene en mesa)
  hw_tiene_gpu amd && hw_amd_vulkan && echo vulkan-radeon

  # NVIDIA moderna: controlador abierto, que se compila para cada kernel
  # instalado (DKMS, por eso necesita sus cabeceras) y VA-API para el video
  if hw_tiene_gpu nvidia; then
    if hw_nvidia_moderna; then
      echo nvidia-open-dkms
      echo nvidia-utils
      echo libva-nvidia-driver
      local k
      for k in linux linux-lts linux-zen linux-hardened; do
        pacman -Qq "$k" &>/dev/null && echo "$k-headers"
      done
    else
      echo "NVIDIA anterior a la serie GTX 16: se queda con nouveau (mesa)" >&2
    fi
  fi

  # Audio de portátiles Intel con DSP
  if hw_necesita_sof; then
    echo sof-firmware
    echo alsa-ucm-conf
  fi

  # Perfiles de energía (ahorro / equilibrado / rendimiento) en portátiles
  hw_tiene_bateria && echo power-profiles-daemon
  local c
  for c in $(hw_correcciones); do
    [[ -f "$REPO/sistema/hardware/$c/paquetes.txt" ]] &&
      grep -vE '^\s*(#|$)' "$REPO/sistema/hardware/$c/paquetes.txt"
  done
  return 0
}
