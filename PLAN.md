# Plan de implementación — tema Amatista

Lista de lo que falta para completar el tema. Marcar con `[x]` al terminar.

## 1. Fallas actuales

- [x] **Apps Qt con el tema** (Mitis, etc.): paquete `qt6ct` + `config/qt6ct`
      (paleta Amatista, iconos Colloid-Purple-Dark, diálogos del portal).
- [x] **Teclas multimedia**: paquete `playerctl` (siguiente / anterior / pausa).
- [x] **Atajos duplicados**: volumen y brillo estaban dos veces en `binds.lua`
      (el volumen subía 10 % en vez de 5 %, el brillo no mostraba el OSD).
- [x] **Capturas de pantalla**: `grim` + `slurp` + script `captura`
      (Imprimir: área · Shift+Imprimir: pantalla · Alt+Imprimir: ventana),
      guarda en `~/Imágenes/Capturas`, copia al portapapeles y notifica.
- [x] **Restos de pruebas**: `wayvnc` en `autostart.lua`,
      `bloqueo/SuperficieBloqueo.qml.copy`.
      (`quickshell/lock` se conserva: es el respaldo de `bloquear` si el
      escritorio de Quickshell no está corriendo.)
- [x] Instalar paquetes nuevos y verificar en el equipo.

## 2. Huecos para un tema completo

- [x] **Apps predeterminadas** livianas, con la paleta, y asignadas por `xdg-mime`:
  - [x] Imágenes: lximage-qt · Video y audio: mpv (controles con la paleta)
  - [x] PDF: zathura (Ctrl+R aplica los colores del tema al documento)
  - [x] Texto: Neovim dentro de kitty
  - [x] Verificar en el equipo tras instalar (`apps-livianas.sh`).
- [x] **Llavero**: `gnome-keyring` + PAM en greetd (`sistema/pam/`), sockets de
      usuario, agente SSH de gcr y git con libsecret.
  - [x] Verificar tras reiniciar sesión: greetd desbloquea el llavero, secret-tool y agente SSH funcionan.
- [x] **Fuentes**: `noto-fonts-emoji`. (`noto-fonts-cjk` opcional, sin instalar.)
- [x] **Arranque con el tema** (`etapas/06-tema-arranque.sh`):
  - [x] Plymouth Amatista (gema + puntos, contraseña de disco).
  - [x] GRUB Amatista.
  - [x] GRUB verificado; corregido el texto del temporizador tapado por la barra.
  - [x] Plymouth verificado (el error eran colores en hexadecimal, no admitidos).
- [x] **Consola TTY** con la paleta (`consola-amatista.service`).

## 3. Mejoras de identidad

- [x] **Capturas**: notificación con botones Abrir / Editar (`satty`, paleta Amatista) / Abrir carpeta.
- [x] **Selector de color**: `hyprpicker` + script `color` (Super+Alt+C), copia y notifica con muestra.
- [x] **Luz nocturna**: `hyprsunset` + píldora en la barra (Super+Alt+N), recuerda el estado.
- [x] **Grabación de pantalla**: `gpu-screen-recorder` (VA-API, `libva-intel-driver` en i5) + script
      `grabar` (Super+Alt+R pantalla, Super+Alt+Shift+R área) + indicador en la barra.
- [x] **Ayuda de atajos**: panel de Quickshell (Super+A), lee `hyprctl binds -j`.
      Convención: todo `hl.bind` lleva `{ description = "Categoría: Texto" }`.
- [x] **Prompt de zsh** con la paleta, git en un solo proceso; `fzf`, `zoxide`, `eza` con colores.
- [x] **fastfetch** con logo de gema (alias `ff`).
- [x] **Equipos con batería**: `power-profiles-daemon` + píldora que solo aparece con batería.
- [x] Paquetes instalados. Verificado en vivo: grabación (H.264 por VA-API + audio), luz
      nocturna, fzf/zoxide/eza, fastfetch con la gema en imagen (kitty).
- [x] Corregido: Editar captura (satty flotante al 90 %) y detener la grabación con clic en
      la barra (ruta completa de `grabar`).
- [x] Selector de color probado (tenía una opción inválida de hyprpicker).
- [x] Prompt: gema del tema (U+F0B8A), doble flecha  (U+F101) lila/roja en la línea
      de escritura, ruta en cian.
- [x] Carpetas de usuario: solo las de xdg-user-dirs (Imágenes, Vídeos, Descargas...);
      los scripts usan `xdg-user-dir` y el instalador las crea antes de copiar fondos.

## 4. Instalador

- [x] Tema universal: sin elegir máquina. `lib/hardware.sh` detecta touchpad, batería,
      GPU y correcciones (`sistema/hardware/*/detectar`, p. ej. audio ASUS VT1708S).
- [x] Touchpad y gestos en `input.lua` para todos (sin `hardware.lua`).
- [x] Etapas sin preguntas (`--noconfirm`); etapa 01 instala yay si falta.
- [x] Interfaz con gum: gema en pixel art, resumen del hardware, confirmación,
      etapas en vivo con registro, Reintentar / Omitir / Salir si algo falla,
      reinicio al final. Registro en `~/.local/state/amatista/`.
- [x] Modo `./install.sh --demo` (etapas simuladas, no instala nada).
- [x] Demo vista y aprobada.
- [x] Instalación real probada en máquina virtual (Arch limpio, UEFI): las 6 etapas OK;
      GRUB, Plymouth, inicio de sesión, escritorio, lanzador, atajos, terminal y
      detección de hardware verificados. Correcciones salidas de la prueba:
      reintentos de descarga, `splash` en GRUB, código de salida del instalador,
      Colloid solo en su variante oscura, modo `--automatico`.
- [x] Pantallas pequeñas: barra compacta por debajo de 1366 px (reproductor, fecha e IP
      pasan al tooltip), menús nunca más anchos que la pantalla, panel de atajos con
      3, 2 o 1 columna según el espacio.
- [x] Subido a GitHub.

## Pendientes de verificación

- [x] Auriculares del panel frontal del chasis (i5) tras reiniciar
      (firmware `hda-jack-retask.fw`).
- [x] Cambio automático de audio al conectar y desconectar los auriculares traseros (probado).

## Añadidos

- ~~**Clima**~~: quitado por decisión del usuario (2026-12-29). La cápsula del centro es
      solo el reloj: hora, y con un clic la fecha (migración `202612292000-quitar-clima`).
  - [ ] Verificar en la barra: el clic cambia hora ↔ fecha y el ancho se anima.
- [x] **Lanzador por secciones**: Aplicaciones (por categoría), Fondos y Sesión en una lista
      con iconos. El menú de apagado se integró aquí (`MenuApagado.qml`, su IPC y el botón de la
      barra eliminados).
- [x] **Panel de red por pestañas**: Ethernet, Wi-Fi y VPN (Tailscale y similares); solo las
      que el equipo tiene. Datos copiables, tráfico en vivo y equipos de Tailscale. Los
      paneles que no caben en la pantalla se desplazan.
- [x] **Panel de luz nocturna**: encender / apagar y horario automático (clic en la píldora;
      clic derecho alterna directo).

- [x] **Lanzador centrado**: apps fijadas (Ctrl+P o clic derecho), categorías en 3 columnas,
      búsqueda en apps y sesión, botones de sesión abajo. Sin fondos (tienen su selector, Super+W).
      Estado en `~/.local/state/amatista/lanzador.json`.
- [x] **Yazi en lugar de Nautilus**: tema Amatista, vistas previas en kitty, carpetas por
      `xdg-mime`, USB con udiskie. Fuera Nautilus, file-roller, ffmpegthumbnailer y el
      bloqueo de `localsearch`.
  - [x] Verificado en el equipo: vistas previas, abrir carpeta desde Captura y Fondos, USB.

### Sistema normalizado (antes de empaquetar)

- [x] **Navegador**: Mitis como AppImage desde su servidor (`amatista-instalar-mitis`), en
      `~/.local/share/mitis` para que se actualice solo; predeterminado para enlaces y HTML.
- [x] **Controladores por detección** (`lib/hardware.sh`): microcódigo Intel/AMD, Vulkan
      solo con controlador completo (Intel desde Broadwell, AMD con `amdgpu`), NVIDIA Turing o más nueva con `nvidia-open-dkms` (+ cabeceras de cada
      kernel, VA-API y sin el gancho `kms`), `sof-firmware` en portátiles Intel con DSP.
- [x] **Terminal predeterminada**: `xdg-terminal-exec` con kitty.
- [x] **Imágenes**: lximage-qt (Qt, tema de qt6ct) en lugar de imv, con HEIC, AVIF y JPEG XL.
      Video: se queda mpv.
- [x] **Markdown**: vista previa en Neovim (render-markdown.nvim, `<leader>mp`).
- [x] **EDITOR=nvim** en Hyprland y zsh; `~/.local/bin` en el PATH de Hyprland.
- [ ] Verificar en el equipo (y en la máquina virtual para la instalación limpia).
- [x] Portal de archivos (`xdg-desktop-portal-gtk`).
- [x] USB con FAT, exFAT y NTFS (`dosfstools`, `exfatprogs`, `ntfs-3g`).
- [x] Hora automática (`timedatectl set-ntp true`).
- [x] Fuentes: `ttf-liberation` (compatibles en medidas con las de Microsoft).
- ~~Oficina e impresoras~~ (descartado por decisión del usuario).
- Comprimidos desde el navegador: se resuelve en Mitis.

### Actualizaciones de Amatista

- [x] **Copia local** del repo en `~/.local/share/amatista` (rama main); el instalador la deja lista.
- [x] **`amatista-actualizar`**: trae los cambios, actualiza Arch y el AUR con los paquetes
      nuevos de las listas, aplica la configuración y repite las etapas 04, 05 y 06 solo si
      cambió lo suyo.
- [x] **Configuración estilo .pacnew** (`lib/sincronizar.sh`): huella de cada archivo
      instalado; lo que no tocaste se reemplaza, lo que editaste recibe un `.nuevo`.
      `hyprpaper.conf`, `nvim-pack-lock.json` y `qt6ct.conf` se copian solo si faltan.
- [x] **`amatista-actualizar revisar`**: comparar en Neovim, usar la versión nueva o conservar la tuya.
- [x] **Migraciones** (`migraciones/`, ver su LEEME): se ejecutan una vez por equipo.
- [x] **Barra**: Amatista aparece en el panel de actualizaciones junto a Arch y AUR;
      aviso y botón "Revisar" si hay archivos `.nuevo`.
- [x] Verificar en el equipo: primera ejecución (adopta la configuración actual: 138
      huellas, nada por revisar; respeta el fondo elegido y qt6ct.conf).
- [ ] Verificar en el equipo: una actualización real con un archivo editado.
- [x] Verificar en la máquina virtual: instalación limpia (ISO, con y sin internet).
- [ ] Verificar en la máquina virtual: actualización posterior (`amatista-actualizar`). *Pospuesto: pruebas rigurosas más adelante.*

### Amatista como distribución (ver PAQUETES.md)

- [x] **1. Paquetes** (`paquetes/<nombre>/PKGBUILD`): `amatista` (metapaquete),
      `amatista-escritorio`, `amatista-sistema`, `amatista-greeter`, `amatista-arranque`,
      `amatista-cursor`, `amatista-iconos` y `mitis` (antes `mitis-bin`, el AppImage). Versión `AAAA.MM.DD.N` del último
      commit que tocó cada paquete (`paquetes/version.sh`). Compilados y revisados con makepkg.
- [x] Scripts con prefijo `amatista-` (`amatista-captura`, `amatista-grabar`...), llamados por
      su nombre; Quickshell arranca con `~/.local/bin` en el PATH. Migración
      `202612101830-scripts-amatista` (servicio de audio, apps predeterminadas, reinicio de la barra).
- [x] **`amatista-configurar`**: aplica la configuración al usuario sin sesión gráfica; al
      iniciar sesión se aplica sola si el paquete cambió (`iniciar-sesion.sh`).
- [x] `amatista-actualizar` con paquetes: `yay -Syu` + `amatista-configurar`.
- [x] Apps predeterminadas del sistema en `sistema/mimeapps.list`
      (`herramientas/construir-mimeapps.sh`); Neovim y Yazi en kitty con `amatista-*.desktop`.
- [x] Probado en el equipo: instalar los paquetes desde el repo `[amatista]`.
- [x] Probado en la VM: instalación limpia con los paquetes (ISO).
- [x] Licencia: GPL-3.0 para el código (`LICENSE`) y CC BY-SA 4.0 para el arte; terceros
      (Bibata, Colloid, fuentes OFL de GRUB) en `licencias/LEEME.md`. Mitis ya era GPL-3.0.
- [x] **2. Repo `[amatista]`**: `.github/workflows/repo.yml` + `paquetes/publicar.sh`
      compilan lo que cambió (y `chromium-widevine` y `yay-bin` del AUR), firman con la
      clave `8E4180E2…41BFD5` (secretos `GPG_PRIVATE_KEY` y `GPG_PASSPHRASE`) y publican en
      el release `repo`. `amatista-keyring` lleva la clave pública. Probado en local con
      una clave de prueba (primera publicación, publicación de un solo paquete, borrado
      de la versión vieja, nombres con época).
- [x] Primera ejecución real del workflow en GitHub (10 paquetes publicados y firmados;
      firmas verificadas con la clave pública).
- [x] Mitis compilado contra el Qt de Arch (`paquetes/mitis`): el AppImage no trae los
      códecs H.264/AAC. Versión con la de Qt (`0.28.0_qt6.12.1`), workflow diario para
      recompilarlo cuando Arch sube Qt; sustituye y retira `mitis-bin`. Toma sola la última
      etiqueta `v*` de Mitis (`MITIS_VERSION` la fija). Códecs verificados en el equipo.
- [x] **Tirion** (`paquetes/tirion`), el visor de Markdown: Yazi abre los `.md` con él y `T`
      abre la carpeta. Toma sola la última etiqueta `v*` de su repositorio.
- [x] Migración de la copia de git a paquetes (`paquetes/migrar-a-paquetes.sh`, probada en el
      equipo i5 el 2026-12-10: 9 paquetes firmados, sin archivos alterados ni `.nuevo`): agregar `[amatista]`, instalar `amatista`
      con `--overwrite` sobre lo que copiaba el instalador (`/usr/share/icons/Amatista`,
      temas de GRUB y Plymouth, `/etc/greetd`, `/etc/amatista`, consola), quitar la copia
      local y el Mitis de `~/.local/share/mitis`.
- [x] `install.sh` sobre un Arch existente: etapas 01 repo y clave (`lib/repo.sh`), 02
      metapaquete + controladores + `yay-bin`, 03 correcciones de hardware, 04
      `amatista-configurar`. Una instalación desde git se pasa a paquetes.
- [x] Sin modo git: fuera `amatista-instalar-mitis`, la copia local en `amatista-configurar`
      y `amatista-actualizar` (queda solo el paso a paquetes para un equipo instalado desde git).
- [ ] Probar `install.sh` en la VM sobre un Arch recién instalado. *Pospuesto.*
- [x] **3. ISO** (`iso/construir.sh`): perfil `releng` + `iso/`, instalador al iniciar en tty1,
      paleta en la consola y los paquetes del sistema completo dentro (bases de datos y
      paquetes del momento de construirla) para instalar sin internet (~3,5 GB).
- [x] **4. Instalador** (`iso/instalador/amatista-instalador`): idioma, teclado, zona, red
      (wifi con iwctl o sin internet), disco completo con GPT + EFI/BIOS boot + swap 2 GiB +
      Btrfs (@, @home, @var_log, @pkg, @docker, @srv), pacstrap, zram, GRUB, snapper,
      snap-pac, grub-btrfs, usuario con sudo y `amatista-configurar`. Sin preguntas con
      `AMATISTA_RESPUESTAS` (pruebas).
- [x] Probado en la VM (UEFI, con internet): instala y arranca en la pantalla de inicio.
- [x] Probado en la VM: flujo con preguntas (lo hizo el usuario) e instalación sin internet
      (corregido: el llavero de pacman de la ISO esperaba a sincronizar el reloj por internet).
- [ ] Probar en la VM: arranque por BIOS (sin UEFI). *Pospuesto.*
- [x] `/etc/os-release` de Amatista (`ID=amatista`, `ID_LIKE=arch`) desde `amatista-sistema`.

### Ajustes propios (en lugar de las apps GTK)

- [x] Ventana de Ajustes (`escritorio/ajustes/`, Super + I) con la página **Audio**:
      salidas y micrófonos (predeterminado, volumen, nivel en vivo), volumen y salida
      de cada app, perfiles de las tarjetas. pavucontrol eliminado.
- [x] Página **Discos**: memorias y discos externos (abrir, montar, desmontar, expulsar,
      espacio libre) y discos del equipo; montaje automático al conectar
      (`sistema/Automontaje.qml`, `amatista-discos`) y píldora en la barra. udiskie eliminado.
  - [ ] Verificar con una memoria USB real: se abre sola, avisa, Abrir, Desmontar, Expulsar.
- [x] Página **Bluetooth**: encender, visible para otros, mis dispositivos (conectar,
      desconectar, olvidar, batería), buscar y emparejar cercanos. blueman eliminado.
  - [ ] Verificar en un equipo con Bluetooth (aquí no hay adaptador).
  - [ ] Emparejar con código (teclados, teléfonos que piden confirmar): no hay agente
        de BlueZ propio; hoy solo empareja lo que no pide código.
- [x] Página **Red**: Wi-Fi (encender, conectar con contraseña o a red oculta), cable
      (estado, IP, DNS, conectar/desconectar) y redes guardadas (conectarse sola,
      conexión medida, IP manual, DNS propios, olvidar). nm-connection-editor y
      network-manager-applet eliminados.
  - [ ] Verificar la Wi-Fi en un portátil (aquí solo hay cable).
- [x] **VPN** en Ajustes > Red: importar con los complementos que el usuario instale
      (WireGuard viene incluido; `.ovpn` con networkmanager-openvpn, `.pcf` con -vpnc, el
      resto probando cada complemento), con los archivos de Descargas y Documentos a un
      clic; conectar con usuario y contraseña según el complemento (se guardan),
      conectarse sola, olvidar; aviso si falta el complemento de una VPN guardada.
      Amatista no instala complementos de VPN.
  - [ ] Verificar con VPN reales: WireGuard, OpenVPN con usuario, y una de otro complemento.
  - [ ] OpenConnect y otros que piden sus datos en una ventana propia: hoy se conectan
        sin campos; falta ver si su ventana de acceso funciona sin nm-applet.
- [x] **Redes empresariales (802.1X)**: Wi-Fi nueva (PEAP o TTLS, usuario, contraseña,
      identidad anónima, certificado del sistema con dominio o sin comprobar) y cable
      con 802.1X en el editor de la conexión guardada.
  - [ ] Verificar en una red 802.1X real (eduroam o la de una empresa).
  - [ ] Falta EAP-TLS (con certificado de usuario) y elegir un certificado de CA propio.

### Barra completa

- [x] 1. Bandeja del sistema (menús con el tema y submenús; solo si hay apps)
- [x] 2. Centro de notificaciones (campana, historial, no molestar)
- [x] 3. Indicador de modo café
- [x] 4. Privacidad: micrófono y captura de pantalla
- [x] 5. Panel de hardware con temperaturas; la píldora muestra la CPU (sin alertas, por decisión del usuario)
- ~~6. Clima visible en la barra y calendario mensual~~ (descartado por decisión del usuario)
- [x] 7. Indicador de actualizaciones de Arch y AUR (script `amatista-actualizaciones`, necesita `pacman-contrib`)
- [x] 8. Aviso de respaldos: píldora solo si hay un problema o uno en marcha, panel con historial
- ~~9. Título de la ventana activa~~ (descartado por decisión del usuario)
- [x] 10. Red: indicador de VPN activa y velocidad en vivo en la píldora (la IP va en el tooltip)
- ~~11. Bluetooth: batería de los dispositivos~~ (descartado por decisión del usuario)
- ~~12. Workspaces: vista previa de ventanas~~ (descartado por decisión del usuario)

### Mantenimiento del equipo i5 (no forma parte del tema)

- [x] **SATA en modo AHCI** (23 nov 2026): controlador `ahci`, NCQ 32, SSD a 6 Gb/s y disco de
      respaldos a 3 Gb/s (puerto SATA 2). Comprobado tras reiniciar.
- [x] **`/etc/fstab` corregido** (23 nov 2026): sin duplicados, `/home` en `@home` y `/var/log`
      en `@var_log`, comprobado tras reiniciar. Copia anterior: `/etc/fstab.respaldo`. Se perdió
      el `pacman.log` de la instalación inicial (28 KB) al copiar los registros.
  - [x] Retirados los registros viejos que quedaron en `/home`.
