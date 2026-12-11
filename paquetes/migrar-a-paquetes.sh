#!/usr/bin/env bash
# ==========================================================
# Pasa un equipo con Amatista instalado desde git (install.sh y la copia
# local ~/.local/share/amatista) a los paquetes del repo [amatista].
#
#   bash paquetes/migrar-a-paquetes.sh
#
# Se ejecuta como tu usuario (pide sudo para lo del sistema) y se puede
# repetir: cada paso comprueba si ya está hecho. Lo que hace:
#   1. Clave del repo en pacman y [amatista] en /etc/pacman.conf
#      (respaldo: /etc/pacman.conf.antes-de-amatista)
#   2. Instala el metapaquete "amatista". Los archivos que antes copió el
#      instalador (cursor, temas de GRUB y Plymouth, greeter, consola) no son
#      de ningún paquete: se reemplazan con --overwrite solo en esas rutas
#   3. Quita las copias viejas que tapan a las del paquete (servicio de la
#      consola en /etc, enlace del servicio de audio)
#   4. Aplica la configuración desde /usr/share/amatista (amatista-configurar):
#      los scripts de ~/.local/bin se borran (ahora están en /usr/bin)
#   5. Borra lo que ya trae el sistema: la copia local del repo, el AppImage
#      de Mitis (tus datos en ~/.local/share/Mitis no se tocan) y los iconos
#      de ~/.local/share/icons
# La pantalla de inicio de sesión toma su configuración nueva al reiniciar.
# ==========================================================
set -euo pipefail

SERVIDOR="https://github.com/JoseDavidN/amatista/releases/download/repo"
HUELLA=8E4180E2AB676D3FB92F87E814C5DA047241BFD5
CLAVE_URL="https://raw.githubusercontent.com/JoseDavidN/amatista/main/paquetes/amatista-keyring/amatista.asc"

morado() { printf '\033[38;2;185;140;255m%s\033[0m\n' "$*"; }
error()  { printf '\033[38;2;255;122;154m%s\033[0m\n' "$*" >&2; }
paso()   { echo; morado "==> $*"; }

[[ $EUID -ne 0 ]] || { error "Ejecútalo como tu usuario, no como root."; exit 1; }

# Antes de tocar nada: el repo debe tener todo lo que pide el metapaquete
paso "Comprobando el repo [amatista]"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$SERVIDOR/amatista.db" -o "$tmp/amatista.db"
for p in amatista amatista-keyring amatista-escritorio amatista-sistema amatista-greeter \
         amatista-arranque amatista-cursor amatista-iconos mitis-bin; do
  if ! tar -tzf "$tmp/amatista.db" | grep -qE "^$p-[0-9][^/]*/$"; then
    error "Falta $p en el repo; no se tocó nada."
    exit 1
  fi
done
echo "Repo completo."

# ---------- 1. Repo y clave ----------
paso "Clave del repo"
if sudo pacman-key --list-keys "$HUELLA" >/dev/null 2>&1; then
  echo "Ya está en pacman."
else
  curl -fsSL "$CLAVE_URL" -o "$tmp/amatista.asc"
  # Solo se acepta si es exactamente la clave esperada
  if ! gpg --show-keys --with-colons "$tmp/amatista.asc" | grep -q "^fpr:::::::::$HUELLA:"; then
    error "La clave descargada no es la de Amatista; no se tocó nada."
    exit 1
  fi
  sudo pacman-key --add "$tmp/amatista.asc"
  sudo pacman-key --lsign-key "$HUELLA"
fi

paso "Repo [amatista] en /etc/pacman.conf"
if grep -q '^\[amatista\]' /etc/pacman.conf; then
  echo "Ya está."
else
  sudo cp -n /etc/pacman.conf /etc/pacman.conf.antes-de-amatista
  printf '\n# Amatista (paquetes firmados, https://github.com/JoseDavidN/amatista)\n[amatista]\nSigLevel = Required DatabaseRequired\nServer = %s\n' "$SERVIDOR" \
    | sudo tee -a /etc/pacman.conf >/dev/null
  echo "Agregado (respaldo en /etc/pacman.conf.antes-de-amatista)."
fi

# ---------- 2. Paquetes ----------
paso "Instalando Amatista"
# Con -u: instalar desde una base recién sincronizada sin actualizar el
# resto deja el sistema a medias (actualización parcial)
sudo pacman -Syu --needed amatista \
  --overwrite '/usr/share/icons/Amatista/*' \
  --overwrite '/usr/share/grub/themes/amatista/*' \
  --overwrite '/usr/share/plymouth/themes/amatista/*' \
  --overwrite '/etc/greetd/*' \
  --overwrite '/etc/pam.d/greetd-greeter' \
  --overwrite '/etc/amatista/*'

# ---------- 3. Copias viejas del sistema ----------
paso "Servicios"
if [[ -f /etc/systemd/system/consola-amatista.service ]]; then
  # La copia del instalador en /etc tapa a la del paquete
  sudo systemctl disable consola-amatista.service >/dev/null 2>&1 || true
  sudo rm -f /etc/systemd/system/consola-amatista.service
  sudo systemctl daemon-reload
  sudo systemctl enable consola-amatista.service
fi
# El servicio de audio ahora es del paquete (activado para todos los usuarios)
rm -f "$HOME/.config/systemd/user/default.target.wants/amatista-audio-automatico.service"

# ---------- 4. Configuración ----------
paso "Configuración"
/usr/bin/amatista-configurar | { grep -vE '^(copiado|actualizado):' || true; }
systemctl --user daemon-reload
systemctl --user restart amatista-audio-automatico.service || true

# ---------- 5. Lo que ya trae el sistema ----------
paso "Limpieza"
if [[ -d $HOME/.local/share/amatista/.git ]]; then
  rm -rf "$HOME/.local/share/amatista"
  echo "Copia local del repo borrada."
fi
# Mitis: ahora en /opt/mitis (paquete mitis-bin). Solo el AppImage y sus
# accesos; el perfil (~/.local/share/Mitis, ~/.config/Mitis) se queda
if [[ -f $HOME/.local/share/mitis/Mitis.AppImage ]]; then
  rm -f "$HOME/.local/share/mitis/Mitis.AppImage"
  rmdir "$HOME/.local/share/mitis" 2>/dev/null || true
  echo "AppImage de Mitis borrado (tu perfil se conserva)."
fi
[[ -L $HOME/.local/bin/mitis ]] && rm -f "$HOME/.local/bin/mitis"
if grep -q 'Mitis.AppImage' "$HOME/.local/share/applications/mitis.desktop" 2>/dev/null; then
  rm -f "$HOME/.local/share/applications/mitis.desktop"
fi
rm -f "$HOME/.local/share/icons/hicolor/scalable/apps/mitis.svg"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
if [[ -d $HOME/.local/share/icons/Colloid-Purple-Dark ]]; then
  rm -rf "$HOME/.local/share/icons/Colloid-Purple-Dark"
  echo "Iconos de ~/.local/share/icons borrados (ahora son del sistema)."
fi

echo
morado "Amatista ya se instala y actualiza con paquetes."
echo "Actualizar: amatista-actualizar (o yay -Syu). La pantalla de inicio usa su"
echo "configuración nueva desde el próximo reinicio."
