// ==========================================================
// Quickshell - escritorio principal
// Ubicacion: ~/.config/quickshell/escritorio/shell.qml
// Lanzar con: qs -c escritorio   (reiniciar: qsreiniciar)
//
//   Notificaciones      reemplaza a mako
//   Barra + paneles     reemplaza a Waybar, networkmanager-dmenu y blueman
//   Lanzador            apps fijadas, categorías y sesión (reemplaza a rofi)
//   Bloqueo             reemplaza a hyprlock
//   Inactividad         reemplaza a hypridle
//   OSD y portapapeles
//   Ayuda de atajos     Super + A
//   Ajustes             Super + I (audio y discos; reemplaza a pavucontrol y udiskie)
//   Automontaje         abre las memorias USB al conectarlas
// ==========================================================
import Quickshell
import qs.notificaciones
import qs.barra
import qs.menus
import qs.bloqueo
import qs.sistema
import qs.osd
import qs.portapapeles
import qs.fondos
import qs.ayuda
import qs.ajustes

ShellRoot {
    Bloqueo { id: bloqueo }
    Inactividad { bloqueo: bloqueo }
    Automontaje {}
    Notificaciones {}
    Barra {}
    Lanzador {}
    Osd {}
    Portapapeles {}
    SelectorFondos {}
    Ayuda {}
    Ajustes {}
}
