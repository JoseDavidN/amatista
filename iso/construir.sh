#!/usr/bin/env bash
# ==========================================================
# Construye la ISO de Amatista (archiso, perfil releng + iso/)
#
#   sudo iso/construir.sh [carpeta de salida]     (por defecto: iso/salida)
#
# La ISO arranca en el instalador de Amatista (iso/instalador) y trae
# dentro todos los paquetes para instalar sin internet: las bases de datos
# de core, extra y [amatista] del momento de construirla y sus paquetes
# (/opt/amatista). Pacman verifica las firmas igual que en línea. Con
# internet, el instalador usa los servidores (versiones más nuevas).
#
# Necesita archiso y la clave de [amatista] en el pacman de este equipo.
# Reutiliza la caché de pacman del equipo para no descargar de nuevo.
# ==========================================================
set -euo pipefail

[[ $EUID -eq 0 ]] || { echo "Ejecútalo con sudo (mkarchiso necesita root)." >&2; exit 1; }

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
SALIDA="$(readlink -f "${1:-$REPO/iso/salida}")"
TRABAJO="${TRABAJO:-/var/tmp/amatista-iso}"
RELENG=/usr/share/archiso/configs/releng
PERFIL="$TRABAJO/perfil"
OPT="$PERFIL/airootfs/opt/amatista"

paso() { printf '\n\033[38;2;185;140;255m==> %s\033[0m\n' "$*"; }

[[ -d $RELENG ]] || { echo "Falta archiso (pacman -S archiso)." >&2; exit 1; }

paso "Perfil: releng + Amatista"
rm -rf "$TRABAJO"
mkdir -p "$TRABAJO" "$SALIDA"
cp -r "$RELENG" "$PERFIL"
cp -r "$REPO/iso/airootfs/." "$PERFIL/airootfs/"

# Nombre, etiqueta y permisos de los archivos propios
sed -i -E \
  -e 's/^iso_name=.*/iso_name="amatista"/' \
  -e 's/^iso_label=.*/iso_label="AMATISTA_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"/' \
  -e 's|^iso_publisher=.*|iso_publisher="Amatista <https://github.com/JoseDavidN/amatista>"|' \
  -e 's/^iso_application=.*/iso_application="Amatista: instalador"/' \
  "$PERFIL/profiledef.sh"
sed -i 's|^)$|  ["/usr/local/bin/amatista-instalador"]="0:0:755"\n)|' "$PERFIL/profiledef.sh"

# Menús de arranque con el nombre de Amatista
grep -rlZ 'Arch Linux' "$PERFIL/syslinux" "$PERFIL/efiboot" "$PERFIL/grub" \
  | xargs -0 sed -i 's/Arch Linux install medium/Amatista (instalador)/g; s/MENU TITLE Arch Linux/MENU TITLE Amatista/'

# Paquetes del sistema en vivo y repo [amatista] (para amatista-keyring y gum)
grep -vhE '^\s*(#|$)' "$REPO/iso/paquetes.x86_64" >> "$PERFIL/packages.x86_64"
cat >> "$PERFIL/pacman.conf" <<EOF

[amatista]
SigLevel = Required DatabaseRequired
Server = https://github.com/JoseDavidN/amatista/releases/download/repo
EOF

# Instalador y lo que usa del repo
install -Dm755 "$REPO/iso/instalador/amatista-instalador" "$PERFIL/airootfs/usr/local/bin/amatista-instalador"
install -d "$OPT/lib" "$OPT/sistema"
install -m644 "$REPO"/lib/{ui.sh,hardware.sh,logo.ansi} "$REPO/iso/instalador/paquetes.sh" "$OPT/lib/"
# Detección de hardware (lib/hardware.sh) y sus correcciones
cp -r "$REPO/sistema/hardware" "$OPT/sistema/hardware"
# El instalador arranca solo en la primera consola
cat >> "$PERFIL/airootfs/root/.zlogin" <<'EOF'

# Instalador de Amatista (en la primera consola; para salir a la terminal: Ctrl+C)
if [[ $(tty) == /dev/tty1 ]]; then
  amatista-instalador
fi
EOF

# Colores de Amatista en la consola (como el paquete amatista-arranque)
install -Dm644 "$REPO/sistema/consola/vtrgb" "$PERFIL/airootfs/etc/amatista/vtrgb"
install -Dm644 "$REPO/sistema/consola/consola-amatista.service" \
  "$PERFIL/airootfs/etc/systemd/system/consola-amatista.service"
install -d "$PERFIL/airootfs/etc/systemd/system/sysinit.target.wants"
ln -sf /etc/systemd/system/consola-amatista.service \
  "$PERFIL/airootfs/etc/systemd/system/sysinit.target.wants/consola-amatista.service"

# ---------- Paquetes para instalar sin internet ----------
paso "Paquetes para instalar sin internet"
# shellcheck source=../iso/instalador/paquetes.sh
source "$REPO/iso/instalador/paquetes.sh"
DB="$TRABAJO/db"
mkdir -p "$DB" "$OPT/sync" "$OPT/paquetes"
CONF="$TRABAJO/pacman-descarga.conf"
sed "s|^#\?CacheDir.*|CacheDir = $OPT/paquetes|" "$PERFIL/pacman.conf" > "$CONF"
grep -q '^CacheDir' "$CONF" || sed -i "s|^\[options\]|[options]\nCacheDir = $OPT/paquetes|" "$CONF"

pacman --config "$CONF" --dbpath "$DB" -Sy >/dev/null
mapfile -t TODOS < <(paquetes_base; paquetes_hardware_todos; echo amatista)
# Los que ya están en la caché de este equipo se copian (con su firma)
while IFS= read -r archivo; do
  for f in "/var/cache/pacman/pkg/$archivo" "/var/cache/pacman/pkg/$archivo.sig"; do
    [[ -f $f ]] && cp -n "$f" "$OPT/paquetes/"
  done
done < <(pacman --config "$CONF" --dbpath "$DB" -Sp --print-format '%f' "${TODOS[@]}")
pacman --config "$CONF" --dbpath "$DB" -Sw --noconfirm "${TODOS[@]}"
cp "$DB"/sync/*.db "$OPT/sync/"
cp "$DB"/sync/*.db.sig "$OPT/sync/" 2>/dev/null || true
echo "sin internet: $(find "$OPT/paquetes" -name '*.pkg.tar.zst' | wc -l) paquetes, $(du -sh "$OPT/paquetes" | cut -f1)"

# ---------- ISO ----------
paso "Construyendo la ISO (mkarchiso)"
mkarchiso -v -r -w "$TRABAJO/work" -o "$SALIDA" "$PERFIL"
chown -R "${SUDO_UID:-0}:${SUDO_GID:-0}" "$SALIDA"
rm -rf "$TRABAJO"
paso "Lista: $(ls -1 "$SALIDA"/amatista-*.iso | tail -n 1)"
