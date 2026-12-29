# Migraciones

Cambios que una actualización debe hacer **una sola vez** en los equipos que ya
tienen Amatista, y que no son copiar configuración ni instalar paquetes nuevos.
Lo demás ya se resuelve solo:

- **Paquetes nuevos** en `paquetes/listas/oficiales.txt` y `aur.txt`: son dependencias del metapaquete
  `amatista`, así que llegan con `pacman -Syu`.
- **Archivos del sistema** (greeter, tema de arranque, cursor, servicios...): son
  de los paquetes `amatista-*` y se actualizan con ellos (sus `.install` hacen el resto).
- **Configuración del usuario** (`config/`): `amatista-configurar` la copia con
  huellas; lo que editaste queda como `.nuevo`.

Usa una migración para todo lo demás, por ejemplo:

- Activar, desactivar o renombrar un servicio de usuario.
- Cambiar una app predeterminada que eligió el usuario (`xdg-mime`) o un ajuste de `gsettings`.
- Mover o borrar archivos viejos de la carpeta personal fuera de lo que siguen las huellas.

Para quitar un paquete que Amatista ya no usa, mejor que una migración:
`conflicts`/`replaces` en el PKGBUILD que lo reemplaza.

## Formato

- Nombre: `AAAAMMDDHHMM-descripcion.sh` (fecha y hora de creación; el orden es el de ejecución).
- La ejecuta `amatista-configurar` con `bash`, como el usuario, con `REPO=/usr/share/amatista`:
  al iniciar sesión (sin terminal) y en `amatista-actualizar`.
- Debe poder repetirse sin romper nada: si falla, se vuelve a intentar la próxima
  vez y las siguientes esperan.
- Sin terminal no hay `sudo`: lo que necesite permisos de administrador va en el
  `.install` de un paquete, no en una migración.
- Una configuración nueva (usuario sin huellas) marca como hechas todas las que ya existen.

```bash
#!/usr/bin/env bash
# Ejemplo: 202612081200-renombrar-servicio.sh
set -euo pipefail

systemctl --user disable --now viejo.service 2>/dev/null || true
rm -f "$HOME/.config/viejo.conf"
```

Las ya aplicadas se anotan en `~/.local/state/amatista/migraciones/`.
