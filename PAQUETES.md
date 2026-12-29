# Amatista como distribución: paquetes, repo e instalador

Hoy `install.sh` instala Amatista sobre un Arch ya instalado, copiando archivos con
`sudo` y configurando todo desde la sesión del usuario. Para que Amatista sea una
distribución, todo lo que va al **sistema** pasa a **paquetes pacman** de un repo propio
(`[amatista]`), y lo que va al **usuario** se aplica con un solo comando que no necesita
una sesión gráfica. Así la ISO puede instalarlo todo desde el `chroot`, y `pacman -Syu`
actualiza Amatista igual que el resto del sistema.

Orden de trabajo: **1. paquetes → 2. repo `[amatista]` → 3. ISO → 4. instalador.**

> **Estado**: la parte 1 está hecha (`paquetes/`, compila con `makepkg`); el avance
> está en PLAN.md, en "Amatista como distribución". Diferencias con este plan:
> el archivo de apps predeterminadas es `hyprland-mimeapps.list` (el estándar solo
> lee `<escritorio>-mimeapps.list`, y el escritorio es Hyprland), y la configuración
> se aplica al iniciar sesión desde `/etc/greetd/iniciar-sesion.sh`, antes de abrir
> Hyprland, en lugar de un servicio (así un usuario nuevo nunca ve el escritorio sin
> configurar).

---

## 1. Paquetes

Fuentes en `paquetes/<nombre>/PKGBUILD`. Toman los archivos del mismo repo (versión
`AAAA.MM.DD.N`), así cada commit de `main` puede publicar una versión nueva.

| Paquete | Qué instala | Reemplaza a |
|---|---|---|
| `amatista` | Metapaquete: depende de los demás y de todo `paquetes/listas/oficiales.txt` | etapa 02 |
| `amatista-escritorio` | Plantilla de configuración en `/usr/share/amatista/` (lo que hoy va a `~/.config`), scripts en `/usr/bin/amatista-*`, `amatista-configurar`, `amatista-actualizar`, migraciones, fondos, apps predeterminadas | etapa 03 |
| `amatista-sistema` | Valores por defecto del sistema: gsettings, apps predeterminadas, terminal, servicios, git con libsecret | etapas 03 y 04 |
| `amatista-greeter` | Inicio de sesión: configuración propia de greetd (`--config`), líneas de PAM para el llavero, greeter de Quickshell | etapa 05 |
| `amatista-arranque` | Temas de GRUB y Plymouth, colores de la consola (`vtrgb` + servicio) | etapa 06 |
| `amatista-cursor` | Cursor Amatista en `/usr/share/icons/Amatista` | etapa 03 |
| `amatista-iconos` | Colloid Purple Dark ya recortado (hoy se clona de GitHub en cada instalación) | etapa 03 |
| `mitis` | Mitis compilado contra el Qt de Arch (códecs H.264/AAC); sustituyó a `mitis-bin` (AppImage), que no los trae | `instalar-mitis` |
| `tirion` | Tirion, el visor de Markdown; Yazi abre con él los `.md` | — |
| `chromium-widevine`, `yay-bin` | Los del AUR que Amatista necesita, recompilados en el repo propio para que la ISO no dependa del AUR | etapa 01 y AUR |

Los **controladores** (Vulkan, VA-API, NVIDIA, microcódigo) **no** son dependencias: los
elige el instalador con `lib/hardware.sh` según el equipo, igual que hoy.

### Reglas para no chocar con otros paquetes

Un paquete no puede ser dueño de un archivo que ya pertenece a otro (pacman se niega a
instalarlo). Por eso hay que cambiar cómo se configuran algunas cosas:

| Hoy | Problema | Con paquetes |
|---|---|---|
| `/etc/greetd/config.toml` | Es del paquete `greetd` | `/etc/greetd/amatista.toml` y un *drop-in* de systemd que arranca greetd con `--config` |
| `/etc/pam.d/greetd` y `/etc/pam.d/passwd` | Son de `greetd` y de `pambase` / `shadow` | El `.install` agrega las líneas de `pam_gnome_keyring` si faltan, marcadas con `# amatista`, y las quita al desinstalar (greetd no permite elegir otro servicio PAM) |
| `gsettings set ...` por usuario | Necesita D-Bus y una sesión | `/usr/share/glib-2.0/schemas/90_amatista.gschema.override` (el gancho de glib lo compila solo) |
| `xdg-mime default ...` por usuario | Necesita la sesión del usuario | `/usr/share/applications/hyprland-mimeapps.list` (valores por defecto del sistema) |
| `~/.local/share/applications/yazi.desktop` y `nvim.desktop` | Pisan los `.desktop` de esos paquetes | `amatista-yazi.desktop` y `amatista-nvim.desktop`, con nombre propio |
| `systemctl --user enable ...` | Necesita el administrador de usuario | *Presets* de systemd (`/usr/lib/systemd/user-preset/90-amatista.preset`) + `systemctl --global enable` en el `.install` |
| `git config --global credential.helper` | Es del usuario | `git config --system` en el `.install` |
| `/etc/default/grub` y `/etc/mkinitcpio.conf` | Son de `grub` y `mkinitcpio` | El `.install` los ajusta con `sed`, como hoy, y avisa; la ISO los escribe completos |
| Scripts en `~/.local/bin` (`color`, `captura`, `fondos`...) | Nombres genéricos que pueden chocar en `/usr/bin` | Prefijo `amatista-` (`amatista-color`, `amatista-captura`...) |

### Configuración del usuario

`amatista-configurar` (la lógica de `lib/sincronizar.sh`, con huellas y `.nuevo`) copia
`/usr/share/amatista/config` al `HOME`:

- La ISO lo ejecuta como el usuario nuevo dentro del `chroot`. No necesita D-Bus.
- Un usuario creado más tarde lo recibe en su primer inicio de sesión (si no tiene huellas).
- Después de cada actualización de `amatista-escritorio`, al iniciar sesión se aplica la
  versión nueva y, si hay `.nuevo`, la barra lo avisa.

`amatista-actualizar` queda como `yay -Syu` (o `pacman -Syu`) + `amatista-configurar` +
migraciones. La copia de git en `~/.local/share/amatista` desaparece: la fuente pasa a ser
`/usr/share/amatista`. Para los equipos que ya tienen la copia de git habrá una migración.

`install.sh` se mantiene para instalar sobre un Arch existente: agrega `[amatista]` a
`pacman.conf`, instala el metapaquete y los controladores, y corre `amatista-configurar`.

---

## 2. Repo `[amatista]` en GitHub Releases

- Un GitHub Action con el contenedor `archlinux:base-devel` compila los paquetes que
  cambiaron, los firma con tu clave GPG (guardada como *secret*) y actualiza la base de
  datos con `repo-add`.
- Se publican como archivos de una *release* fija (`repo`):
  `https://github.com/JoseDavidN/amatista/releases/download/repo` (ese es el
  `Server` de `pacman.conf`; un release no tiene subcarpetas, así que sin `/$arch`).
- La clave pública va en el paquete `amatista-keyring`, como hacen las distros, para que
  pacman confíe en el repo sin pasos manuales.

## 3. ISO (archiso)

Perfil propio basado en `releng`: consola con la paleta y el logo, `[amatista]` habilitado,
paquetes de Amatista ya incluidos en la ISO (instalación con o sin internet para lo básico)
y el instalador al iniciar sesión.

## 4. Instalador (terminal con gum)

Idioma, distribución del teclado y zona horaria → red → disco → usuario → resumen →
instalación con progreso → reiniciar.

### Particionado (fijo, sin opciones)

Se usa el **disco completo** que se elija y siempre el mismo esquema, el del equipo
de referencia (i5), con tabla GPT:

| Partición | Tamaño | Tipo | Montaje |
|---|---|---|---|
| 1 | 512 MiB | EFI System, FAT32 | `/boot/efi` |
| 2 | 2 GiB | Linux swap | swap (respaldo de zram, prioridad baja) |
| 3 | resto | Btrfs | subvolúmenes de abajo |

En un equipo que arranca por **BIOS**, la partición 1 pasa a ser una *BIOS boot* de
1 MiB (sin montar), que es lo que GRUB necesita ahí; el resto no cambia.

Subvolúmenes Btrfs, todos en el nivel superior:

| Subvolumen | Montaje | Para qué va aparte |
|---|---|---|
| `@` | `/` | Sistema; es lo que se guarda en las instantáneas |
| `@home` | `/home` | Tus archivos no retroceden al restaurar el sistema |
| `@var_log` | `/var/log` | Los registros se conservan para ver qué falló |
| `@pkg` | `/var/cache/pacman/pkg` | La caché de paquetes no infla las instantáneas |
| `@docker` | `/var/lib/docker` | Las imágenes y contenedores no entran a las instantáneas |
| `@srv` | `/srv` | Datos de servicios fuera de las instantáneas |

Opciones de montaje de todos: `rw,noatime,compress=zstd:1,ssd,discard=async,space_cache=v2`.
`/boot` queda dentro de `@`, así GRUB puede arrancar una instantánea.

- **Instantáneas**: `snapper` con la configuración `root` (crea `/.snapshots` dentro de
  `@`), `snap-pac` (una antes y otra después de cada `pacman`) y `grub-btrfs` (las
  instantáneas aparecen en el menú de GRUB).
- **Memoria de intercambio**: zram de hasta 4 GiB con zstd (`zram-generator`, prioridad
  100) más la partición de 2 GiB como respaldo.
- **Sin cifrado.**
- **Arranque**: GRUB (`--efi-directory=/boot/efi` en UEFI), `HOOKS` de mkinitcpio iguales a
  los del equipo de referencia: `base systemd plymouth autodetect microcode modconf kms
  keyboard sd-vconsole block filesystems fsck`, y `quiet splash` en la línea del kernel.

El instalador también detecta el hardware (controladores y correcciones), crea el usuario
con `sudo` y corre `amatista-configurar`.
