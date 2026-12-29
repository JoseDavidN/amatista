# Arquitectura de Amatista

> **Regla.** Este documento describe cómo está construido Amatista y las reglas que todo
> cambio debe respetar para que el proyecto siga siendo escalable y entendible. Si un
> cambio necesita romper una regla, primero se cambia la regla aquí (en el mismo commit),
> diciendo por qué. El diseño visual está en [DISENO.md](DISENO.md).
> Antes de cada commit: `herramientas/verificar.sh`. Todo cambio entra por una rama y una
> pull request aprobada (§ 11).

## 1. Qué es Amatista

Una distribución sobre Arch Linux con Hyprland y Quickshell. Tiene **dos mitades** que
nunca se mezclan:

| Mitad | Qué es | Cómo llega al equipo | Cómo se actualiza |
|---|---|---|---|
| **Sistema** | Todo lo que vive fuera de `$HOME`: greeter, temas de arranque, cursor, iconos, scripts, servicios, valores por defecto | Paquetes pacman `amatista-*` del repo `[amatista]` | `pacman -Syu` |
| **Usuario** | La configuración de `~/.config`, `~/.zshrc`, fondos | Plantilla en `/usr/share/amatista` (paquete `amatista-escritorio`) que `amatista-configurar` copia con huellas | Al iniciar sesión, si cambió la versión |

```
repo git ──► PKGBUILD (paquetes/) ──► GitHub Actions + publicar.sh ──► release "repo" = [amatista]
                                                                              │ pacman -Syu
                                                                              ▼
                     /usr/bin, /etc, /usr/share/...  ◄──  paquetes amatista-*
                     /usr/share/amatista (plantilla) ──► amatista-configurar ──► ~/.config
```

## 2. Reglas generales

1. **Sistema = paquete.** Nada escribe fuera de `$HOME` con `sudo cp` en tiempo de uso.
   Un archivo de sistema nuevo va a un `PKGBUILD` de `paquetes/` (y su ajuste posterior
   al `.install`). Las únicas excepciones son los instaladores (`iso/`, `install.sh`,
   `etapas/`), que preparan el equipo antes de que existan los paquetes, y las
   correcciones de hardware (`sistema/hardware/*/sistema/`).
2. **No pisar archivos de otros paquetes.** Si el archivo es de otro paquete (`greetd`,
   `grub`, `mkinitcpio`, `pambase`...), se usa su mecanismo de extensión: `--config`,
   *drop-in* de systemd, `.d/`, presets, `gschema.override`, o un `sed` marcado con
   `# amatista` en el `.install` que se revierte al desinstalar. Tabla completa en
   `PAQUETES.md`.
3. **Usuario = `config/` + `amatista-configurar`.** Nunca se escribe en `~/.config`
   desde un paquete ni desde un servicio. Lo que el usuario edita se respeta (queda
   `.nuevo` al lado, `lib/sincronizar.sh`).
4. **Una vez por equipo = migración.** Renombrar servicios, mover archivos viejos, cambiar
   `xdg-mime` o `gsettings` del usuario: `migraciones/AAAAMMDDHHMM-descripcion.sh`,
   idempotente y sin `sudo` (reglas en `migraciones/LEEME.md`).
5. **Una sola fuente de verdad por dato:**

   | Dato | Fuente |
   |---|---|
   | Paleta, medidas, tiempos de animación | `Comun/Tema.qml` + `DISENO.md` |
   | Paquetes del sistema | `paquetes/listas/oficiales.txt` y `aur.txt` |
   | Paquetes del AUR que el repo compila | `paquetes/listas/recompilar-aur.txt` |
   | Paquetes para la ISO | `iso/instalador/paquetes.sh` (+ `iso/paquetes.x86_64`) |
   | Detección de hardware y controladores | `lib/hardware.sh` |
   | Versión de un paquete | `paquetes/version.sh` (fecha del último commit que tocó sus rutas) |
   | Apps predeterminadas | `sistema/mimeapps.list` (generada por `herramientas/construir-mimeapps.sh`) |
   | Programas por defecto (terminal, archivos, navegador) | `config/hypr/config/programs.lua` |

   Si un dato se necesita en otro formato (GTK, Qt, Plymouth...), se copia **y** se anota
   en el documento correspondiente dónde están todas las copias.
6. **El mismo tema para todos los equipos.** No hay configuración por máquina. Lo que
   cambia por hardware se detecta (`lib/hardware.sh`) o es una corrección en
   `sistema/hardware/<nombre>/`.
7. **Arte generado, no editado.** PNG de GRUB, Plymouth, cursor, fondos y gema se
   regeneran con su script de `herramientas/`; el script es la fuente.
8. **Documentar en el mismo cambio.** Si cambia una ruta, un flujo o una regla, se
   actualizan este archivo, `PAQUETES.md` o el `LEEME.md` de la carpeta en el mismo commit.
   El avance (qué falta, qué se probó) va en `PLAN.md`.

## 3. Mapa del repositorio

```
amatista/
├── ARQUITECTURA.md  DISENO.md       reglas (este archivo y el de diseño)
├── PLAN.md                          avance: qué está hecho, qué falta, qué se probó
├── PAQUETES.md                      diseño de la distribución (paquetes, repo, ISO)
├── install.sh                       instalar sobre un Arch ya instalado (usa etapas/)
├── etapas/                          pasos de install.sh: 01-repo … 04-configuracion
├── iso/                             ISO: construir.sh (archiso), instalador/, airootfs/
├── lib/                             bibliotecas bash compartidas (se cargan con source)
│   ├── hardware.sh                  detección de hardware
│   ├── sincronizar.sh               copia de config/ con huellas (.nuevo)
│   ├── actualizacion.sh             migraciones
│   ├── repo.sh                      clave y pacman.conf de [amatista]
│   └── ui.sh, logo.ansi             interfaz de los instaladores (gum)
├── config/                          PLANTILLA DEL USUARIO (→ ~/.config y ~/.local)
│   ├── hypr/                        Hyprland (Lua): hyprland.lua + config/*.lua
│   ├── quickshell/escritorio/       el escritorio (barra, paneles, menús, bloqueo…)
│   ├── quickshell/lock/             bloqueo de respaldo (sin el escritorio corriendo)
│   ├── bin/                         scripts amatista-* (→ /usr/bin por el paquete)
│   ├── systemd/user/                servicios de usuario (→ /usr/lib/systemd/user)
│   ├── applications/                .desktop propios
│   └── kitty, yazi, nvim, gtk-*, qt6ct, mpv, zathura, … , zshrc
├── sistema/                         ARCHIVOS DEL SISTEMA (los instalan los paquetes)
│   ├── greetd/                      inicio de sesión: Hyprland mínimo + greeter QML
│   ├── grub/, plymouth/, consola/   tema de arranque
│   ├── pam/                         PAM del usuario "greeter" (greetd-greeter)
│   ├── hardware/<corrección>/       detectar, descripcion, config/, sistema/, paquetes.txt
│   └── mimeapps.list                apps predeterminadas
├── paquetes/                        UN PKGBUILD POR PAQUETE + publicación
│   ├── amatista/                    metapaquete
│   ├── amatista-*/, mitis/, tirion/ paquetes propios
│   ├── listas/                      oficiales.txt, aur.txt, recompilar-aur.txt
│   └── version.sh, publicar.sh, migrar-a-paquetes.sh
├── migraciones/                     cambios de una sola vez por equipo
├── herramientas/                    generadores de arte y verificar.sh (no se instalan)
├── assets/                          fondos y cursor fuente
└── licencias/                       GPL-3.0 (código), CC BY-SA 4.0 (arte), terceros
```

Reglas del mapa:

- **`config/` refleja `~/.config`**: la ruta dentro de `config/` es la ruta destino. Una
  carpeta nueva de `config/` se agrega a `CARPETAS_CONFIG` en `lib/sincronizar.sh`.
- **`sistema/` refleja lo que un paquete instala**; cada subcarpeta pertenece a un único
  paquete (ver § 5).
- **`herramientas/` no se empaqueta**: solo genera o verifica.
- No se crean carpetas nuevas en la raíz sin agregarlas aquí.

## 4. Arranque y sesión

```
greetd (amatista.toml, drop-in de systemd)
 └─ sesion-greeter.sh                       usuario "greeter", XDG_* en su carpeta temporal
     └─ start-hyprland -- -c /etc/greetd/hyprland.lua
         └─ iniciar-greeter.sh → qs -p /etc/greetd/greeter   (Greetd.createSession)
             └─ al entrar: Greetd.launch(iniciar-sesion.sh)
                 ├─ amatista-configurar --si-cambio          aplica config/ y migraciones
                 └─ start-hyprland → ~/.config/hypr/hyprland.lua
                     └─ autostart.lua → qs -c escritorio (incluye el montaje automático
                                        de memorias USB), hyprpolkitagent, hyprpaper, cliphist
```

- El greeter solo existe dentro del Hyprland mínimo; si ese Hyprland no carga su
  configuración (p. ej. en modo seguro), no hay greeter. Cambios aquí se prueban también
  en una máquina virtual.
- La configuración del usuario se aplica **antes** de abrir el escritorio: un usuario
  nuevo nunca ve el escritorio sin configurar.

## 5. Paquetes

| Paquete | Rutas del repo que instala |
|---|---|
| `amatista` | Metapaquete: los demás + `paquetes/listas/oficiales.txt` + `aur.txt` |
| `amatista-escritorio` | `config/`, `lib/{hardware,sincronizar,actualizacion}.sh`, `migraciones/`, `sistema/hardware/`, `assets/amatista*.png` |
| `amatista-sistema` | gsettings, `mimeapps.list`, presets, `os-release` |
| `amatista-greeter` | `sistema/greetd/`, `sistema/pam/greetd-greeter`, `Comun/` del escritorio, `assets/amatista.png` (fondo); las líneas del llavero en `/etc/pam.d/greetd` y `passwd` las agrega su `.install` |
| `amatista-arranque` | `sistema/grub/`, `sistema/plymouth/`, `sistema/consola/` |
| `amatista-cursor` | `assets/cursor/` |
| `amatista-iconos` | Colloid (descargado, versión fija) |
| `amatista-keyring` | Clave pública del repo |
| `mitis`, `tirion` | Navegador y visor de Markdown, compilados contra el Qt de Arch |

Reglas:

1. `pkgver=$(amatista_version "$_raiz" <rutas>)` lista **exactamente** las rutas que el
   paquete instala. Si se agrega una ruta al `package()`, se agrega también a `pkgver`;
   si no, el paquete no se republica al cambiarla.
2. Una ruta del repo pertenece a **un solo** paquete (salvo `Comun/` y `assets/amatista.png`,
   que el greeter copia del escritorio).
3. Un paquete nuevo: carpeta en `paquetes/`, fila en esta tabla y en `PAQUETES.md`,
   nombre en `REPO_PAQUETES` (`lib/repo.sh`) y en las dependencias del metapaquete.
4. Una dependencia nueva del sistema: una línea en `paquetes/listas/oficiales.txt` (o
   `aur.txt` **y** `recompilar-aur.txt`), en el grupo que corresponda y con un comentario
   de para qué. Los controladores no van ahí: van en `lib/hardware.sh` e
   `iso/instalador/paquetes.sh`.
5. Para quitar un paquete que Amatista ya no usa: `conflicts`/`replaces`, no una migración.

## 6. Escritorio (Quickshell)

`config/quickshell/escritorio/shell.qml` solo **compone** módulos; no tiene lógica.

### 6.1 Módulos

Cada carpeta es un módulo QML `qs.<carpeta>` con un `qmldir` que lista **todos** sus
archivos (lo comprueba el verificador).

| Módulo | Contiene |
|---|---|
| `Comun` | `Tema` (singleton: paleta, fuentes, medidas, tiempos) y `Esquina`. **Nada más**: no tiene lógica ni estado |
| `paneles` | Controles reutilizables (`Interruptor`, `Deslizador`, `FilaLista`, `BotonTexto`, `TituloSeccion`, `DatosRed`, `FondoCaratula`) y `PanelEmergente`, la base de todo panel |
| `barra` | La barra (`Barra`, `MarcoPantalla`, `Capsula`, `Pildora`, `Tooltip`, `Workspaces`) y sus funciones: `Modulo*`, `Panel*`, `Servicio*` |
| `ajustes` | La ventana de Ajustes (`Ajustes`), una `Pagina<Tema>` por tema y sus servicios (`ServicioAudio`). Ver § 6.7 |
| `sistema` | Lo que corre siempre, sin interfaz propia: inactividad, montaje automático de memorias (`Automontaje`) y los servicios que usan varios módulos (`ServicioDiscos`, `EstadoInactividad`) |
| `notificaciones`, `clima`, `bloqueo`, `menus`, `osd`, `portapapeles`, `fondos`, `ayuda` | Una función cada uno |

### 6.2 Tipos de componente (por prefijo)

| Prefijo | Qué es | Regla |
|---|---|---|
| `Modulo*` | Una píldora de la barra | Solo muestra y reacciona; el estado lo pide a su `Servicio` |
| `Panel*` | El desplegable de una píldora | Hereda de `PanelEmergente` |
| `Servicio*` | `singleton` con el estado y los procesos (`Process`, `FileView`, `Timer`) | Sin interfaz; expone propiedades y funciones; si se controla desde fuera, tiene su `IpcHandler` |
| `Estado*` | `singleton` con estado compartido sin procesos | — |
| Sin prefijo | Control o superficie (`Pildora`, `Tarjeta`, `Lanzador`…) | — |

### 6.3 Dependencias

- Todo puede importar `qs.Comun`.
- Cualquier módulo puede importar `qs.paneles`; `qs.paneles` solo importa `qs.Comun`.
- `qs.barra` puede importar los módulos cuyas píldoras muestra (`notificaciones`, `clima`,
  `sistema`). Ningún módulo importa `qs.barra`.
- **Sin ciclos.** Si dos módulos necesitan lo mismo, ese algo sube a `paneles` (si es un
  control) o a un `Servicio` (si es estado).
- Fuera de `Comun/Tema.qml` no hay colores, fuentes ni duraciones escritos a mano
  (ver `DISENO.md`).

### 6.4 Dónde va algo nuevo

- **Panel nuevo de una píldora**: `barra/Panel<Nombre>.qml`, junto a su
  `Modulo<Nombre>` y su `Servicio<Nombre>`. `paneles/` es para lo que usan **varios**
  módulos.
- **Función grande e independiente** (con su propio atajo o ventana): un módulo nuevo,
  `escritorio/<funcion>/` con `qmldir`, y su línea en `shell.qml`.
- **Control nuevo reutilizable**: `paneles/`.

*Deuda conocida*: `PanelAudio`, `PanelBluetooth`, `PanelRed` y `PanelMultimedia` (con
`ControlVolumen`, `TraficoRed`, `Visualizador`, `SelectorFuentes`) están en `paneles/`
aunque los usa una sola píldora. Se pasan a `barra/` cuando se trabaje en ellos y se
pueda probar el escritorio completo; no se mueven a ciegas.

### 6.5 Hablar con el escritorio

- Desde Hyprland, scripts o la terminal: `qs -c escritorio ipc call <objetivo> <función>`
  (objetivos: `ajustes`, `lanzador`, `fondos`, `portapapeles`, `ayuda`, `inactividad`, `bloqueo`,
  `osd`, `notificaciones`, `luznocturna`, `grabacion`, `respaldos`, `clima`,
  `actualizaciones`). El objetivo se llama como su módulo o servicio, en minúsculas y en
  español.
- Los atajos van en `config/hypr/config/binds.lua`, con descripción `"Categoría: Texto"`.

### 6.6 Greeter y bloqueo de respaldo

- El greeter (`sistema/greetd/greeter/`) es un proyecto Quickshell aparte que **reusa**
  `Comun/` (lo copia `amatista-greeter`). No importa otros módulos del escritorio.
- `config/quickshell/lock/` es el bloqueo de respaldo de `amatista-bloquear` cuando el
  escritorio no está corriendo. Es independiente a propósito (no puede depender de
  `qs.Comun`) y sus colores deben seguir la paleta.

### 6.7 Ajustes (en lugar de las apps GTK de configuración)

La configuración que antes hacían apps GTK (pavucontrol, udiskie, blueman,
nm-connection-editor) se hace en **Ajustes**: una ventana normal de Hyprland
(`FloatingWindow`, título "Ajustes de Amatista", flotante y centrada por `rules.lua`)
con una barra lateral y una página por tema. Solo existe mientras está abierta
(`LazyLoader`). Se abre con Super + I o con
`qs -c escritorio ipc call ajustes abrir <página>`.

| Página | Archivo | Reemplaza a | Estado |
|---|---|---|---|
| Audio | `ajustes/PaginaAudio.qml` + `ajustes/ServicioAudio` | pavucontrol (eliminado) | Hecha |
| Discos | `ajustes/PaginaDiscos.qml` + `sistema/ServicioDiscos` + `sistema/Automontaje` + `amatista-discos` | udiskie (eliminado) | Hecha |
| Bluetooth | `ajustes/PaginaBluetooth.qml` + `ajustes/ServicioBluetooth` | blueman (eliminado) | Hecha |
| Red | `ajustes/PaginaRed.qml` + `ajustes/ServicioRed` | nm-connection-editor y nm-applet (eliminados) | Hecha: Wi-Fi, cable, IP/DNS, VPN (WireGuard y los complementos que se instalen) y 802.1X |

Reglas:

1. **Una página nueva**: `ajustes/Pagina<Tema>.qml`, su entrada en `paginas` y su
   `Component` en `Ajustes.qml`, su fila en esta tabla. Lo que la página consulta o
   cambia va en un `Servicio<Tema>.qml` (singleton), no en la página: en `ajustes/` si
   solo lo usa la página; en `sistema/` si también lo usa la barra o debe correr
   siempre (como `ServicioDiscos`, que alimenta el montaje automático).
2. **Paneles y Ajustes no se duplican en funciones**: el panel de la barra es para lo
   rápido (volumen, elegir dispositivo); Ajustes, para todo lo demás. El botón "Más
   ajustes" del panel y el clic derecho de la píldora abren su página por IPC (la barra
   no importa `qs.ajustes`).
3. **Se prefiere el módulo nativo de Quickshell** (PipeWire, Bluetooth, UPower...). Lo que
   no expone se hace con la herramienta de línea de comandos del servicio (`pactl`,
   `bluetoothctl`, `nmcli`, `udisksctl`), nunca con otra app gráfica. Si la acción
   necesita avisar o explicar errores, va en un script `amatista-<tema>` (como
   `amatista-discos`), que también sirve desde la terminal. Excepción conocida: el
   módulo de red de Quickshell 0.3.2 no muestra las conexiones por cable, así que la
   red se lee y se cambia con `nmcli` (barra y Ajustes) hasta que lo haga.
   **Las contraseñas nunca van como argumento** de un comando (se verían en la lista
   de procesos): se pasan por la entrada estándar (`Process.write`), como hace
   `ServicioRed` con `nmcli ... passwd-file /dev/stdin`.
6. **Lo opcional lo elige el usuario; Ajustes se adapta.** Amatista no instala
   complementos de terceros que dependen de cada caso (complementos de VPN de
   NetworkManager, por ejemplo): la página detecta lo que hay instalado en cada
   lectura (`/usr/lib/NetworkManager/VPN/*.name`), funciona con ello y, si falta algo,
   dice qué paquete instalar.
4. **PipeWire**: un `PwObjectTracker` rastrea **todos** los nodos de audio, sin filtrar
   por propiedades: una lista que depende de lo que el rastreo trae hace que Quickshell
   rastree y suelte el mismo nodo sin fin y se caiga. Los medidores de nivel
   (`stream.monitor`) no son apps ni cuentan como "micrófono en uso".
5. **Lo reemplazado se elimina en el mismo cambio**: la app sale de
   `paquetes/listas/oficiales.txt` y se quitan su arranque, sus reglas de `rules.lua` y
   todo lo que la abría (clics, botones, atajos), que pasan a abrir la página. Lo que le
   falte a la página se corrige en ella, no volviendo a la app. Si la app traía una
   dependencia que se sigue usando (udiskie traía `udisks2`), la dependencia se agrega
   a la lista explícitamente.

## 7. Hyprland

- Configuración en Lua: `hyprland.lua` solo hace `require` de `config/*.lua`, un archivo
  por tema: `monitors`, `env`, `autostart`, `appearance`, `animations`, `input`, `binds`,
  `rules`, `programs`. Algo nuevo va al archivo de su tema; no se agrega lógica a
  `hyprland.lua`.
- Nada específico de una máquina (monitores con nombre, rutas absolutas de un usuario).
- Detecciones de hardware en tiempo de sesión (p. ej. NVIDIA en `env.lua`) leen `/proc`
  o `/sys` y no fallan si el archivo no existe.

## 8. Scripts

- Scripts cortos de la sesión (`config/bin/`, `sistema/greetd/`): `#!/bin/sh` (POSIX),
  sin bashismos. Scripts con arreglos, `source` de `lib/` o lógica larga (instaladores,
  etapas, `amatista-configurar`, `amatista-actualizar`, `paquetes/`): `#!/usr/bin/env bash`
  y `set -euo pipefail`, salvo que manejen los errores a mano (como `install.sh`) y lo
  digan en el encabezado.
- Los del usuario se llaman `amatista-<verbo o tema>` y viven en `config/bin/`; el
  paquete los instala en `/usr/bin`. Sin extensión.
- Lo que comparten varios scripts va a `lib/` (se carga con `source`, sin efectos al
  cargarse; solo define funciones y variables).
- Mensajes en español (ver `DISENO.md` § 9). Registros en `~/.local/state/amatista/`.
- Sin terminal no hay `sudo`: lo que lo necesita va en un `.install` o en un instalador.

## 9. Nombres

- **Español** en carpetas, archivos propios, funciones, variables y propiedades QML
  (`Pildora`, `radioPequeno`, `hw_tiene_bateria`). Se conservan en inglés solo los
  nombres que fija otro programa (`hyprland.lua`, `shell.qml`, `qmldir`, `PKGBUILD`,
  claves de configuración) y los ya existentes en `config/hypr/config/`.
- Archivos instalados en el sistema llevan el prefijo `amatista` cuando podrían chocar
  (`amatista-*.desktop`, `90-amatista.preset`, `/etc/greetd/amatista.toml`).
- Comentarios: dicen **por qué**, en español, arriba de lo que explican. Cada archivo
  empieza con un encabezado de qué es y quién lo usa.

## 10. Verificación

- `herramientas/verificar.sh` (obligatorio antes de cada commit): paleta, colores en QML,
  GTK 3 = GTK 4, `qmldir` completos, nombres e intérprete de scripts, `bash -n`, listas
  de paquetes. Una regla nueva que se pueda comprobar sola se agrega ahí.
- Un paquete se prueba con `makepkg` (ver `paquetes/LEEME.md`).
- Cambios al arranque, al greeter o al instalador se prueban en una máquina virtual
  antes de marcarlos como hechos en `PLAN.md`.

## 11. Ramas y pull requests

Vale para todos: personas, Claude y cualquier otro agente. `main` es lo que se publica
(cada push a `main` reconstruye el repo `[amatista]` y llega a los equipos con
`pacman -Syu`), así que a `main` solo llega lo que se probó y se aprobó.

1. **Cada implementación en una rama nueva**, creada desde `main` actualizado
   (`git switch main && git pull && git switch -c <nombre>`). Nombre corto en español y
   en minúsculas con guiones, que diga qué hace (`pagina-bluetooth`, `corrige-greeter-vm`).
   Una rama por tema; nunca se trabaja directo en `main`.
2. **Se comprueba que funciona** antes de proponerla: `herramientas/verificar.sh` en 0 y
   la prueba que corresponda (el escritorio carga sin errores, la página hace lo que
   dice, `makepkg` para paquetes, máquina virtual para arranque, greeter e instalador).
   Lo que no se pudo probar se dice en la pull request.
3. **Se sube la rama y se abre una pull request contra `main`**, que dice qué cambia,
   cómo se probó y qué falta probar.
4. **La pull request la aprueba el dueño del repositorio.** Nadie la une sin esa
   aprobación; un agente nunca une su propia pull request ni hace push a `main`.
5. **Después de unirla**: se actualiza `main` local (`git switch main && git pull`) y la
   rama se borra **solo en local** (`git branch -d <nombre>`); la rama de GitHub se
   queda (o la borra GitHub al unir).
