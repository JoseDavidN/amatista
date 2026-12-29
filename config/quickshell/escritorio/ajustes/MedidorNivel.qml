// Nivel en vivo de un dispositivo o flujo de PipeWire (por ejemplo, el micrófono)
// Solo mide mientras se ve.
import QtQuick
import Quickshell.Services.Pipewire
import qs.Comun

Item {
    id: medidor

    property var nodo: null
    property color colorNivel: Tema.verde

    width: parent ? parent.width : 300
    height: 6

    PwNodePeakMonitor {
        id: monitor
        node: medidor.nodo
        enabled: medidor.visible && medidor.nodo !== null
    }

    // La raíz cuadrada hace que la voz normal se vea a media barra, no casi vacía
    readonly property real nivel: Math.max(0, Math.min(1, Math.sqrt(monitor.peak)))

    Rectangle {
        anchors.fill: parent
        radius: 3
        color: Tema.campo

        Rectangle {
            width: parent.width * medidor.nivel
            height: parent.height
            radius: 3
            color: medidor.nivel > 0.95 ? Tema.ambar : medidor.colorNivel

            // Microefecto: sigue el nivel en vivo, más rápido que cualquier gesto
            Behavior on width { NumberAnimation { duration: 60 } }
        }
    }
}
