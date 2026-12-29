// ==========================================================
// Memorias USB y discos externos: solo se ve si hay alguno abierto
// Clic: Ajustes > Discos (abrir, expulsar, espacio libre)
// ==========================================================
import QtQuick
import Quickshell
import qs.Comun
import qs.sistema

Pildora {
    readonly property var abiertos: ServicioDiscos.abiertos

    visible: abiertos.length > 0
    icono: "󰕓"
    colorIcono: Tema.cian
    texto: abiertos.length > 1 ? String(abiertos.length) : ""
    tooltip: abiertos.map(v => v.nombre + "  ·  " + ServicioDiscos.tamano(v.libre) + " libres").join("\n")

    onClicIzquierdo: Quickshell.execDetached(["qs", "-c", "escritorio", "ipc", "call", "ajustes", "abrir", "discos"])
}
