# Diseño de Amatista

> **Regla.** Este documento describe el diseño que Amatista **tiene** y que **debe
> conservar**. Todo cambio visual lo sigue; si una decisión nueva lo contradice, primero
> se actualiza este archivo (en el mismo cambio) y después el código.
> `herramientas/verificar.sh` comprueba lo que se puede comprobar solo (paleta, colores
> en QML, GTK 3 = GTK 4). La arquitectura está en [ARQUITECTURA.md](ARQUITECTURA.md).

## 1. Identidad

- **Una gema violeta.** El nombre, el logo (gema facetada en tonos lila,
  `herramientas/plymouth-svg/logo.svg`) y la paleta salen de la amatista. El violeta es
  propio, de tono medio; no es Catppuccin ni Dracula.
- **Siempre oscuro.** No hay tema claro. Fondos violeta muy oscuro, texto lila casi blanco.
- **Una sola paleta en todo el recorrido**: GRUB → Plymouth → consola → inicio de sesión →
  escritorio → apps GTK, Qt y de terminal. Ninguna pantalla debe verse "de otro sistema".
- **Liviano y tranquilo.** Pocas capas, transparencias suaves, animaciones cortas que se
  notan pero no estorban. Nada de colores saturados ni de neón.
- **En español, claro y amable.** Ver [§ 9](#9-textos).

## 2. Paleta

La fuente de verdad del escritorio es `config/quickshell/escritorio/Comun/Tema.qml`.
Las demás superficies copian estos valores (no hay forma de compartir el archivo con GTK,
Qt, kitty, etc.), así que **un color nuevo o cambiado se cambia en todas las tablas y
archivos de abajo a la vez**.

### 2.1 Fondos y superficies

| Token (`Tema`) | Color | Uso |
|---|---|---|
| — (fondo profundo) | `#1e1530` | Lo más oscuro: GRUB, Plymouth, consola, mpv, zathura, texto sobre el acento en el instalador y Qt (`Base`, `Dark`) |
| — (vista GTK) | `#251b37` | `view_bg_color` de GTK (listas, áreas de texto) |
| — (barra de pestañas) | `#241a36` | Barra de pestañas de kitty, máscara de Yazi |
| `fondo`, `marco`, `fondoTooltip` | `#2a1f3d` | Fondo base: marco de la pantalla, cápsulas, paneles, ventanas GTK, kitty, greeter |
| — (barra lateral GTK) | `#301f45` | `sidebar_bg_color` de GTK |
| `pildora` | `#34264b` | Píldoras y botones en reposo; cabeceras, diálogos y menús GTK; `color0` de la terminal |
| `campo`, `pildoraHover` | `#40305c` | Campos de texto, interruptor apagado, píldora con el ratón encima |
| `campoHover` | `#4a3868` | Campo con el ratón encima |
| `pildoraPeligro` | `#4d2a48` | Píldoras en alerta (grabando, micrófono o pantalla en uso), acciones peligrosas del lanzador, errores en zathura |
| `borde` | `#52406f` | Bordes, separadores, selección de la terminal, borde inactivo de Hyprland |
| `bordeFuerte` | `#6b5a8a` | Bordes con énfasis; `color8` de la terminal |

Transparencias del escritorio: `fondoTarjeta` = `fondo` al 95 %, `fondoPanel` = `fondo`
al 97 %, `velo` = `rgba(18, 10, 30, 0.40)` detrás del lanzador y los menús,
`pildoraBarra` = transparente. kitty usa `background_opacity 0.96`.

### 2.2 Texto

| Token | Color | Uso |
|---|---|---|
| `texto`, `textoBarra` | `#f3eaff` | Texto principal |
| `suave` | `#d4c2f0` | Texto secundario, elementos no seleccionados |
| `tenue` | `#a08cc0` | Ayudas, marcas de tiempo, texto apagado, subtítulos |

### 2.3 Acentos y estados

| Token | Color | Uso |
|---|---|---|
| `acento` | `#b98cff` | **El color de Amatista**: selección, foco, interruptor encendido, cursor, borde activo |
| `morado` | `#d0a8ff` | Acento claro: enlaces, `accent_color` de GTK |
| `rosa` | `#ff9ad5` | Segundo acento: degradado del borde activo, enlaces visitados, modo selección |
| `cian` | `#8fd3ff` | Información, insignia de Arch, URL |
| `verde`, `exito` | `#9ee6b0` | Éxito, conectado, cargando |
| `verdeProfundo` | `#1f7a43` | Verde legible **sobre** el acento |
| `lima` | `#c8eba0` | Escalas de nivel (batería), actualizaciones, categorías del lanzador |
| `ambar` | `#ffcf85` | Avisos, búsqueda resaltada |
| `naranja` | `#ffa477` | Escalas de nivel, perfil de energía, categorías y espacios |
| `durazno` | `#e8b48a` | Modo café, hardware, categorías y espacios |
| `error` | `#ff7a9a` | Errores, peligro, batería baja |

Fondos de estado de GTK (botones de color con texto `#ffffff`): destructivo/error
`#c4466c`, éxito `#3f8f63`, aviso `#b8862e`.

### 2.4 Terminal (ANSI, `config/kitty/amatista.conf`)

| | Normal | Brillante |
|---|---|---|
| Negro | `#34264b` | `#6b5a8a` |
| Rojo | `#ff7a9a` | `#ff9ab0` |
| Verde | `#9ee6b0` | `#b8f0c6` |
| Amarillo | `#ffcf85` | `#ffe0a8` |
| Azul | `#9aa8ff` | `#b8c2ff` |
| Magenta | `#b98cff` | `#d0b0ff` |
| Cian | `#8fd3ff` | `#b0e2ff` |
| Blanco | `#d4c2f0` | `#f3eaff` |

### 2.5 Solo en Qt (`config/qt6ct/colors/amatista.conf`)

Selección de una ventana inactiva `#8a6cc0`; texto deshabilitado `#7a6a96`; enlaces
deshabilitados `#8a7aa8`; sombra `#000000`; `BrightText` `#ffffff`.

### 2.6 Reglas de color

1. **Ningún color fuera de esta sección.** El verificador falla si aparece otro en
   `config/`, `sistema/`, `lib/` o `iso/`. El arte generado (`herramientas/`, `assets/`,
   SVG) puede usar degradados propios, partiendo de estos tonos.
2. **En QML, siempre `Tema.<token>`**, nunca `"#rrggbb"`. Para otra transparencia:
   `Tema.conAlfa(Tema.cian, 0.14)`. Un color nuevo primero se agrega a `Tema.qml` y aquí.
3. Patrón de insignia: fondo `conAlfa(color, 0.14)`, con el ratón `0.30`, borde
   `conAlfa(color, 0.65)` que pasa a opaco.
4. Texto sobre el acento: `fondo` (`#2a1f3d`) o fondo profundo (`#1e1530`), nunca blanco.
5. Plymouth no acepta hexadecimal: sus colores van en decimal (`r / 255`) y deben ser los
   mismos de esta tabla.

## 3. Tipografía

| Fuente | Dónde |
|---|---|
| **JetBrainsMono Nerd Font** (`Tema.fuenteBarra`) | Barra, paneles y casi toda la interfaz de Quickshell; kitty (12 pt) |
| **JetBrains Mono** (`Tema.fuente`) | Texto de interfaz sin iconos |
| **Symbols Nerd Font** (`Tema.fuenteIconos`) | Iconos sueltos |
| **Noto Sans** | GRUB (16/20/40), Plymouth, zathura (11) y apps GTK/Qt |

Escala en Quickshell (`font.pixelSize`): **10–11** detalles y marcas de tiempo · **12–13**
cuerpo de paneles · **14 negrita** texto de las píldoras · **15–18** títulos e iconos ·
**22–26** cifras y títulos grandes (reloj, greeter). No se usan tamaños fuera de 10–26
salvo cifras gigantes (reloj del bloqueo y del greeter). Siempre con `Tema.fuente*`,
nunca el nombre de la fuente escrito a mano.

## 4. Formas y medidas

| Medida | Valor | Token |
|---|---|---|
| Radio general (tarjetas, paneles, campos) | 14 | `Tema.radio` |
| Radio pequeño (filas, chips) | 8 | `Tema.radioPequeno` |
| Píldora: alto / radio | 36 / 18 | `altoPildora`, `radioPildora` |
| Barra: alto | 54 | `barraAlto` |
| Marco de la pantalla: grosor / radio de las puntas | 14 / 24 | `grosorMarco`, `radioMarco` |
| Cápsula: radio de abajo | 20 | `radioCapsula` |
| Curva de unión cápsula–marco | 16 | `radioUnion` |
| Margen con la pantalla | 12 | `margenPantalla` |
| Ancho de una notificación | 360 | `anchoNotificacion` |
| Interruptor | 42 × 24, perilla 18 | (`paneles/Interruptor.qml`) |
| Ventanas de Hyprland: radio / borde | 10 / 2 px | `appearance.lua` |
| Huecos de Hyprland: entre ventanas / con el marco | 5 / 14 | `appearance.lua` |

- Borde activo de las ventanas: degradado `acento → rosa` a 45°; inactivo `borde`.
- Sombra corta (rango 4) y desenfoque suave (tamaño 4, una pasada) en Hyprland.
- Medidas nuevas que se repitan → token en `Tema.qml`. Las de un solo componente pueden
  quedar en él.

## 5. Composición del escritorio

- **Marco**: un borde de `grosorMarco` rodea toda la pantalla, color `marco`, puntas
  redondeadas. Reserva su espacio (`MarcoPantalla.qml`); las ventanas viven dentro.
- **Tres cápsulas cuelgan del lado de arriba**, unidas al marco por curvas cóncavas
  (`Comun/Esquina.qml`):
  - Izquierda: insignia de Arch · espacios de trabajo · multimedia.
  - Centro: reloj. Muestra la hora; un clic cambia a la fecha (`martes 29 dic 2026`) y
    otro vuelve a la hora (el ancho se anima con `animCambio`). La fecha completa va en
    el tooltip.
  - Derecha: bandeja · privacidad · café · actualizaciones · respaldos · memorias USB ·
    grabación · luz nocturna · perfil de energía · batería · Bluetooth · volumen · red ·
    CPU/RAM · notificaciones. Los indicadores de estado **solo aparecen cuando hay algo** que
    mostrar (grabando, actualizaciones pendientes, portátil...).
- **Los paneles salen de su cápsula** como una prolongación de ella (`PanelEmergente`),
  no como ventanas sueltas. Un clic fuera o `Esc` los cierra.
- **Lanzador y menús** a pantalla completa sobre el `velo`.
- **Ajustes** (Super + I): ventana flotante centrada (860 × 660), fondo `fondo`, barra
  lateral `pildora` de 220 px con una fila por página. Cada página: título 22 negrita y
  descripción `tenue`, y secciones (`TituloSeccion`) con su contenido en tarjetas
  `Grupo` (`pildora`, borde `borde`, radio `Tema.radio`), contenido de 720 px como
  máximo. Al cambiar de página, la nueva entra con un desvanecido (`animCambio`).
- **Pantallas angostas** (< 1366 px): barra compacta; la información secundaria pasa al
  tooltip y ningún menú supera el ancho de la pantalla.
- **Bloqueo y greeter** comparten estilo: fondo de pantalla, icono de usuario en un
  círculo con borde `acento`, campo de contraseña de radio `Tema.radio`, mismo `Tema`.

## 6. Movimiento

El movimiento explica **de dónde sale y adónde vuelve** cada cosa. Es corto, suave y
siempre el mismo para el mismo gesto.

### 6.1 Duraciones (`Tema.anim*`)

| Token | ms | Cuándo |
|---|---|---|
| `animClic` | 220 | Respuesta a pulsar |
| `animHover` | 320 | Pasar el ratón: color, brillo, tamaño del icono, tooltip |
| `animCambio` | 450 | Cambio de estado: interruptores, anchos, pestañas, OSD |
| `animAbrir` | 620 | Abrir paneles, lanzador, menús, ventanas |
| `animCerrar` | 400 | Cerrarlos |

Reglas:

1. **Toda duración sale de `Tema.anim*`.** Cambiar un token cambia toda la interfaz;
   por eso no se copian sus valores a mano.
2. **Cerrar es más rápido que abrir** (400 contra 620): lo que se va no hace esperar.
3. Se permite una duración literal solo para **microefectos de un componente** que no
   corresponden a ningún gesto de la tabla: sacudida de error (50–70 ms por tramo),
   color de filas del lanzador al recorrerlas con el teclado (100 ms), barras que se
   llenan (≤ 900 ms), visualizador de audio. Cada literal lleva un comentario de por qué.
4. Nada dura más de **620 ms**, salvo barras de progreso y efectos continuos.

### 6.2 Curvas

| Curva | Para qué |
|---|---|
| `Easing.OutCubic` | **La predeterminada**: entrar, abrir, mover, cambiar tamaño o ancho |
| `Easing.InCubic` | Salir y cerrar (acelera al irse) |
| `Easing.OutBack` | Gestos táctiles: pulsar, icono que crece, tooltip, empuje de una tarjeta. `overshoot` 2 (iconos) o 3 (hundimiento al pulsar); nunca más de 3 |
| `Easing.InOutSine` | Solo efectos que laten o se repiten (grabando, batería baja; 800–900 ms por medio ciclo) |
| Lineal | Solo cuentas regresivas (tiempo restante de una notificación) |

No se usan `Bounce`, `Elastic` ni rebotes en cosas grandes: un panel o el lanzador
abren con `OutCubic`. El único rebote grande permitido es el lanzador abierto con
el atajo (sin píldora de origen): `OutBack` con `overshoot` 0.9.

### 6.3 Patrones (cómo se anima cada cosa)

- **Panel de la barra** (`PanelEmergente`): una propiedad `progreso` de 0 a 1 con
  `animAbrir`/`OutCubic` al abrir y `animCerrar`/`InCubic` al cerrar. La tarjeta **nace
  de la píldora** y se transforma en el panel; el contenido aparece cuando ya va a la
  mitad (opacidad entre `t` 0,4 y 0,9), así no se ve apretado. Al cerrar vuelve a la
  píldora. Mientras se cierra no recibe clics. Todo panel nuevo hereda de
  `PanelEmergente`: no inventa su propia entrada.
- **Lanzador y menús** (`Superposicion`): mismo `progreso`; el `velo` sigue la opacidad;
  si no sale de una píldora, la tarjeta crece de 0,86 a 1 de escala.
- **Píldora**: el icono crece a **1,22×** con el ratón encima o con su panel abierto; al
  pulsar se hunde **6 px** (no un porcentaje, para que las anchas no exageren) y la zona
  de clic se agranda para no perder el clic del borde. El ancho se anima con `animCambio`
  cuando cambia el texto.
- **Tooltip**: espera **500 ms** con el ratón encima y aparece de 0,85 a 1 de escala
  con opacidad, `animHover`/`OutBack`. No aparece si el panel de esa píldora está abierto.
- **Espacios de trabajo**: el punto activo crece a 1,1×, con el ratón 1,25× y al pulsar
  0,8×; los vacíos quedan al 35 % de opacidad.
- **Notificaciones**: entran desde el borde del marco; con el ratón encima sobresalen 8 px
  y su cuenta regresiva se **pausa**.
- **OSD** (volumen, brillo): aparece de 0,82 a 1 de escala con opacidad (`animCambio`) y
  se va solo a los 1,5–2 s.
- **Bloqueo y greeter**: el contenido entra de 0,97 a 1 de escala con opacidad (450 ms).
  Contraseña incorrecta: el campo **tiembla** (−14, 14, −8, 0 px) y se vacía. No hay otra
  animación de error.
- **Color**: todo cambio de color o de borde se anima (`Behavior on color`,
  `ColorAnimation`), con `animHover` si es por el ratón y `animCambio` si es de estado.
- **Aparecer o desaparecer** un elemento dentro de un panel: opacidad (y si cambia el
  espacio que ocupa, el ancho o el alto con `OutCubic`), nunca un salto.

### 6.4 Hyprland (`config/hypr/config/animations.lua`)

- Ventanas: **nacen de su propio centro y se recogen en él** (`popin 0%`, curvas `nacer`
  y `cerrarse`); el movimiento entre posiciones usa el resorte `easy`.
- Capas (barra, paneles) y espacios de trabajo: **desvanecido**, sin deslizar.
- Bordes: el degradado activo cambia con `easeOutQuint`.
- El Hyprland del greeter **no tiene animaciones** (arranca rápido y no compite con el
  greeter, que ya anima su entrada).
- Curvas nuevas solo si ninguna de las existentes sirve, con nombre en español que diga
  qué hacen.

### 6.5 Lo que no se hace

- Animar algo que el usuario no causó y que no informa nada (adornos que se mueven solos).
  Las excepciones son estados vivos: grabando, visualizador de música, puntos de carga.
- Encadenar animaciones que hagan esperar antes de poder usar algo: un panel se puede
  usar en cuanto aparece; el teclado funciona desde el primer instante.
- Animar con `Timer` lo que una `NumberAnimation` o un `Behavior` puede hacer.
- Detener una animación a medias con un salto: al revertir (abrir ↔ cerrar), se para la
  contraria y se parte del valor actual, como hace `PanelEmergente`.

## 7. Iconos, cursor y fondos

- **Iconos de la interfaz**: glifos de Nerd Font. **Iconos de apps**: Colloid Purple Dark
  (paquete `amatista-iconos`).
- **Cursor** Amatista (Bibata Modern recoloreado, `herramientas/construir-cursor.py`),
  tamaño 24, el mismo en el greeter, el escritorio y las apps.
- **Fondos** propios en 3840 × 2160 (`assets/amatista*.png`), generados por
  `herramientas/construir-fondos.py` con semilla fija (siempre el mismo resultado). El
  predeterminado es `amatista.png`; se eligen con Super + W.
- La **gema** es el logo en todas partes: Plymouth, fastfetch, instalador.

## 8. Fuera del escritorio

| Superficie | Cómo se ve | Archivos |
|---|---|---|
| GRUB | Fondo propio, título "Amatista", menú centrado en panel translúcido, barra de tiempo | `sistema/grub/amatista/`, `herramientas/construir-grub.py` |
| Plymouth | Fondo `#1e1530`, gema centrada, tres puntos que laten en `acento`, diálogo de contraseña | `sistema/plymouth/amatista/`, `herramientas/construir-plymouth.sh` |
| Consola (TTY) | La paleta en los 16 colores (`vtrgb`) | `sistema/consola/` |
| Greeter | Mismo estilo que el bloqueo | `sistema/greetd/greeter/` (reusa `Comun/`) |
| Instalador | Cajas y preguntas de `gum` con la paleta; en TTY, ASCII y 16 colores | `lib/ui.sh`, `iso/instalador/` |

## 9. Textos

- **Español**, de tú, frases cortas. Sin jerga cuando hay una palabra común ("pantalla de
  inicio de sesión", no "display manager").
- Un mensaje de error dice **qué pasó y qué hacer** ("No hay conexión a internet.").
- Atajos: descripción `"Categoría: Texto"` (`binds.lua`); el panel de ayuda (Super + A)
  agrupa por la categoría.
- Interfaz con tildes y eñes correctas.

## 10. Apps

| App | Cómo toma el tema |
|---|---|
| GTK 3/4 | `adw-gtk3-dark` + `gtk-3.0/gtk.css` = `gtk-4.0/gtk.css` (**idénticos**) |
| Qt | `qt6ct`: estilo Fusion + `colors/amatista.conf` + iconos Colloid |
| kitty | `kitty.conf` (fuente, aspecto) + `amatista.conf` (**todos** los colores) |
| Yazi, zathura, mpv, satty, fastfetch, lximage-qt | Su archivo en `config/`, con colores de § 2 |
| Neovim | **Excepción conocida**: Catppuccin Mocha (`nvim/lua/theme.lua`). Pendiente decidir si pasa a la paleta Amatista |

## 11. Al cambiar el diseño

1. Cambia el valor en `Tema.qml` **y** en este documento.
2. Cambia las copias: `gtk-3.0` y `gtk-4.0`, `qt6ct`, `kitty/amatista.conf`, `yazi`,
   `zathura`, `mpv`, `satty`, `fastfetch`, `lib/ui.sh`, `sistema/consola/vtrgb`,
   GRUB (`theme.txt` y `construir-grub.py`), Plymouth (`amatista.script`, en decimal).
   `git grep -i '#rrggbb'` con el valor viejo encuentra todas.
3. Si cambia arte (gema, fondos, GRUB, Plymouth, cursor): regenéralo con su script de
   `herramientas/`; no edites los PNG a mano.
4. Corre `herramientas/verificar.sh`.
