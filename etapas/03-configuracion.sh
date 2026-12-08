#!/usr/bin/env bash
set -euo pipefail

# Copia la configuración (sin enlaces): al terminar la instalación
# la carpeta del repo se puede borrar sin romper nada. Cada archivo queda con
# su huella para que amatista-actualizar sepa cuáles editaste
# (lib/sincronizar.sh): ~/.config, ~/.zshrc, scripts de ~/.local/bin,
# apps de ~/.local/share/applications y servicios de usuario.

source "$REPO/lib/hardware.sh"
source "$REPO/lib/sincronizar.sh"
source "$REPO/lib/actualizacion.sh"

# Carpetas de usuario con su nombre en el idioma del sistema (Imágenes,
# Vídeos, Descargas...), antes de copiar: hyprpaper.conf apunta a los fondos
xdg-user-dirs-update
FONDOS="$(xdg-user-dir PICTURES)/wallpaper"
export FONDOS

sincronizar_configuracion instalar


# Apps predeterminadas: cada una se asigna a los tipos de archivo que
# declara en su .desktop (xdg-mime acepta un solo tipo por llamada). Si dos
# apps declaran el mismo tipo, gana la última: zathura también abre imágenes,
# por eso va antes que lximage-qt.
predeterminada() {
  local archivo tipo
  archivo="$HOME/.local/share/applications/$1"
  [[ -f "$archivo" ]] || archivo="/usr/share/applications/$1"
  [[ -f "$archivo" ]] || { echo "falta $1"; return 0; }
  for tipo in $(sed -n 's/^MimeType=//p' "$archivo" | tr ';' ' '); do
    xdg-mime default "$1" "$tipo"
  done
}
# Neovim se abre dentro de kitty (el .desktop original pide "una terminal")
mkdir -p "$HOME/.local/share/applications"
sed -e 's/^Exec=nvim/Exec=kitty -e nvim/' -e 's/^Terminal=true/Terminal=false/' \
  /usr/share/applications/nvim.desktop > "$HOME/.local/share/applications/nvim.desktop"

predeterminada org.pwmt.zathura-pdf-mupdf.desktop  # PDF
predeterminada lximage-qt.desktop                  # imágenes (con las demás de la carpeta)
predeterminada mpv.desktop                         # video y audio
predeterminada nvim.desktop                        # texto y scripts
# Formatos que lximage-qt abre (con kimageformats) pero no declara: fotos
# de celular (HEIC, AVIF) y JPEG XL
for tipo in image/avif image/heic image/heif image/jxl; do
  xdg-mime default lximage-qt.desktop "$tipo"
done
# Markdown en Neovim, con vista previa (render-markdown.nvim)
for tipo in text/markdown text/x-markdown; do
  xdg-mime default nvim.desktop "$tipo"
done

# Carpetas: se abren con Yazi dentro de kitty (config/applications/yazi.desktop)
xdg-mime default yazi.desktop inode/directory

# Mitis, el navegador predeterminado (AppImage que se actualiza solo).
# Si ya está instalado no se descarga otra vez: se actualiza desde Mitis.
if [[ -x "$HOME/.local/share/mitis/Mitis.AppImage" ]]; then
  echo "Mitis ya instalado"
else
  # Sin conexión o sin servidor no se detiene la instalación: se puede
  # repetir después con "instalar-mitis"
  "$HOME/.local/bin/instalar-mitis" || echo "aviso: no se pudo instalar Mitis; ejecuta instalar-mitis más tarde"
fi

# Tema GTK: sin esto gtk.css (paleta Amatista) no se aplica, porque sus
# colores solo los usan adw-gtk3-dark (GTK3) y libadwaita en modo oscuro (GTK4)
gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'

# Iconos: Colloid violeta oscuro (carpetas redondeadas, combinan con Amatista).
# Solo la variante violeta, para el usuario: el paquete del AUR compila e
# instala todas las variantes (Dracula, Gruvbox, Nord, ...) y todos los colores.
COLLOID="$(mktemp -d)"
git clone -q --depth 1 https://github.com/vinceliuice/Colloid-icon-theme.git "$COLLOID"
"$COLLOID/install.sh" -s default -t purple -d "$HOME/.local/share/icons"
rm -rf "$COLLOID"
# El script instala tres variantes (normal, clara y oscura) y la oscura enlaza
# archivos de la clara: se copian esos archivos y se borran las que sobran
ICONOS="$HOME/.local/share/icons"
OSCURO="$ICONOS/Colloid-Purple-Dark"
while IFS= read -r enlace; do
  destino="$(readlink -f "$enlace")" || continue
  case "$destino" in "$OSCURO"/*) continue ;; esac
  [[ -e "$destino" ]] || continue          # enlaces rotos que trae el tema
  rm "$enlace"
  cp -rL "$destino" "$enlace" 2>/dev/null || true   # dentro puede haber enlaces rotos
done < <(find "$OSCURO" -type l)
rm -rf "$ICONOS/Colloid-Purple" "$ICONOS/Colloid-Purple-Light"
gsettings set org.gnome.desktop.interface icon-theme 'Colloid-Purple-Dark'

# Cursor Amatista: Bibata Modern recoloreado (lila con borde oscuro), con
# todas sus formas (texto, mano, espera, ...). Ya viene construido en
# assets/cursor; para regenerarlo: herramientas/construir-cursor.py.
# En /usr/share/icons para que también lo use la pantalla de inicio de sesión.
sudo rm -rf /usr/share/icons/Amatista
sudo cp -r "$REPO/assets/cursor/Amatista" /usr/share/icons/Amatista
sudo chmod -R a+rX /usr/share/icons/Amatista
gsettings set org.gnome.desktop.interface cursor-theme 'Amatista'
gsettings set org.gnome.desktop.interface cursor-size 24
# Apps que no leen XCURSOR_THEME ni gsettings (X11/XWayland)
mkdir -p "$HOME/.icons/default"
printf '[Icon Theme]\nInherits=Amatista\n' > "$HOME/.icons/default/index.theme"

# Fondos de pantalla (los lee el selector, Super + W)
install -Dm644 "$REPO/assets/amatista.png" "$FONDOS/amatista.png"
# Fondos propios de Amatista (herramientas/construir-fondos.py): geoda,
# valle de cristal y facetas
for fondo in geoda valle facetas; do
  install -Dm644 "$REPO/assets/amatista-$fondo.png" "$FONDOS/amatista-$fondo.png"
done
# Fondos incluidos en Hyprland y en Arch (archlinux-wallpaper): se copian,
# no se mueven, porque pertenecen a sus paquetes
for f in /usr/share/hypr/wall*.png; do
  if [ -e "$f" ]; then
    cp -n "$f" "$FONDOS/hyprland-$(basename "$f" .png | sed 's/^wall//').png"
  fi
done
find /usr/share/backgrounds/archlinux -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' \) \
  -exec cp -n -t "$FONDOS" {} + 2>/dev/null || true

# Copia local del repo para amatista-actualizar (~/.local/share/amatista).
# Esta instalación ya incluye lo que hacen las migraciones actuales.
preparar_copia_local
migraciones_marcar_todas
