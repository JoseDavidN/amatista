// ==========================================================
// Reloj de la cápsula del centro:  14:28
// Clic: cambia a la fecha (mar 29 dic) y otro clic vuelve a la hora.
// El ancho se anima solo (Pildora). Tooltip: la fecha completa.
// ==========================================================
import QtQuick
import Quickshell
import qs.Comun

Pildora {
    id: mod

    // La barra la pasa en pantallas angostas; el reloj ya ocupa poco en ambos modos
    property bool compacta: false
    property bool fecha: false

    SystemClock {
        id: reloj
        precision: SystemClock.Minutes
    }

    readonly property var es: Qt.locale("es_CO")

    // Calendario (nf-oct-calendar) con la fecha, reloj (nf-oct-clock) con la hora
    icono: String.fromCodePoint(fecha ? 0xf455 : 0xf43a)
    colorIcono: fecha ? Tema.acento : Tema.rosa
    // "ddd dd MMM" -> "mar 29 dic" (sin los puntos que agrega Qt en español)
    texto: fecha ? reloj.date.toLocaleString(es, "ddd dd MMM").replace(/\./g, "")
                 : Qt.formatDateTime(reloj.date, "HH:mm")
    tooltip: reloj.date.toLocaleString(es, "dddd d 'de' MMMM 'de' yyyy")

    relleno: 14

    onClicIzquierdo: fecha = !fecha
}
