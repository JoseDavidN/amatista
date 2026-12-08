# Migraciones

Cambios que una actualización debe hacer **una sola vez** en los equipos que ya
tienen Amatista, y que no son copiar configuración ni instalar paquetes nuevos.
`amatista-actualizar` ya resuelve por su cuenta:

- **Paquetes nuevos** en `packages/*.txt`: se instalan con `--needed`.
- **Configuración** (`config/`): se copia con huellas; lo que editaste queda como `.nuevo`.
- **Etapas 04, 05 y 06** del instalador: se repiten si cambió lo suyo
  (`etapas/0X-*`, `sistema/...`, `Comun/`), igual que el cursor (`assets/cursor/`).

Usa una migración para todo lo demás, por ejemplo:

- Quitar un paquete que Amatista ya no usa.
- Activar, desactivar o renombrar un servicio.
- Cambiar una app predeterminada (`xdg-mime`) o un ajuste de `gsettings`.
- Mover o borrar archivos viejos fuera de lo que siguen las huellas.

## Formato

- Nombre: `AAAAMMDDHHMM-descripcion.sh` (fecha y hora de creación; el orden es el de ejecución).
- Se ejecuta con `bash`, como tu usuario, con `REPO` apuntando a la copia local.
- Debe poder repetirse sin romper nada: si falla, se vuelve a intentar en la
  próxima actualización y las siguientes esperan.
- Una instalación nueva marca como hechas todas las migraciones que ya existen.

```bash
#!/usr/bin/env bash
# Ejemplo: 202612081200-quitar-imv.sh
set -euo pipefail

if pacman -Qq imv &>/dev/null; then
  sudo pacman -Rns --noconfirm imv
fi
rm -rf "$HOME/.config/imv"
```

Las ya aplicadas se anotan en `~/.local/state/amatista/migraciones/`.
