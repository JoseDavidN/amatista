#!/usr/bin/env bash
# Los scripts de Amatista pasan a llamarse amatista-* (así no chocan con otros
# programas cuando vayan en /usr/bin), igual que el servicio de audio y las
# apps de Neovim y Yazi en kitty. La configuración nueva ya se copió; aquí se
# cambia lo que no siguen las huellas.
set -euo pipefail

# Servicio de audio: el viejo se detiene y se activa el nuevo
systemctl --user stop audio-automatico.service 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/default.target.wants/audio-automatico.service"
systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable --now amatista-audio-automatico.service 2>/dev/null \
  || systemctl --user enable amatista-audio-automatico.service

# Apps predeterminadas: yazi.desktop y nvim.desktop (este último lo creaba el
# instalador) pasan a amatista-yazi.desktop y amatista-nvim.desktop
lista="$HOME/.config/mimeapps.list"
if [[ -f $lista ]]; then
  sed -i -E 's/(=|;)yazi\.desktop;?/\1amatista-yazi.desktop;/g; s/(=|;)nvim\.desktop;?/\1amatista-nvim.desktop;/g' "$lista"
fi
rm -f "$HOME/.local/share/applications/nvim.desktop"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

# Quickshell se reinicia para tomar el PATH nuevo (autostart.lua): la barra
# llama a los scripts por su nombre. No con la pantalla bloqueada (el
# bloqueo vive en Quickshell) ni fuera de Hyprland.
if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] && pgrep -x qs >/dev/null; then
  if [[ $(hyprctl locked 2>/dev/null) == false ]]; then
    pkill -x qs || true
    sleep 1
    hyprctl dispatch 'hl.dsp.exec_cmd("env PATH=\"$HOME/.local/bin:$PATH\" qs -c escritorio")' >/dev/null
  else
    echo "La barra tomará los cambios al volver a iniciar sesión."
  fi
fi
