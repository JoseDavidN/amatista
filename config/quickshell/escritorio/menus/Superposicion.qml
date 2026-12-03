// ==========================================================
// Ventana centrada sobre la pantalla con fondo oscurecido
// (base del lanzador y del portapapeles)
// - Se abre en el monitor que tiene el foco
// - Clic fuera de la tarjeta o Escape = cerrar
// ==========================================================
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Comun

PanelWindow {
    id: sup

    property bool abierto: false
    property int ancho: 560
    property real posicionY: 0.22 // altura de la tarjeta (fraccion de la pantalla)
    default property alias contenido: cuerpo.data

    // Píldora de la que sale, en la pantalla (ancho 0 = no viene de ninguna)
    property rect origen: Qt.rect(0, 0, 0, 0)
    readonly property bool dePildora: origen.width > 0

    signal abrio()
    signal cerro()

    function pantallaEnfocada() {
        const m = Hyprland.focusedMonitor;
        const pantallas = Quickshell.screens;
        for (let i = 0; i < pantallas.length; i++) {
            if (m && pantallas[i].name === m.name) return pantallas[i];
        }
        return pantallas.length > 0 ? pantallas[0] : null;
    }

    function abrir() {
        screen = pantallaEnfocada();
        abierto = true;
        abrio();
    }

    function cerrar() {
        if (!abierto) return;
        abierto = false;
        cerro();
    }

    function alternar() {
        if (abierto) cerrar();
        else abrir();
    }

    // 0 = cerrado, 1 = abierto. La ventana sigue viva hasta que termina la salida
    property real progreso: 0

    NumberAnimation { id: entrada; target: sup; property: "progreso"; to: 1; duration: Tema.animAbrir; easing.type: sup.dePildora ? Easing.OutCubic : Easing.OutBack; easing.overshoot: 0.9 }
    NumberAnimation { id: salida; target: sup; property: "progreso"; to: 0; duration: Tema.animCerrar; easing.type: Easing.InCubic }

    // Mientras se va, los clics pasan a lo que haya debajo
    Region { id: sinClics }
    mask: abierto ? null : sinClics

    visible: abierto || progreso > 0
    onVisibleChanged: if (!visible) origen = Qt.rect(0, 0, 0, 0)
    color: "transparent"

    WlrLayershell.namespace: "superposicion"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: abierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    Connections {
        target: sup
        function onAbiertoChanged() {
            if (sup.abierto) { salida.stop(); entrada.restart(); }
            else { entrada.stop(); salida.restart(); }
        }
    }

    // Fondo oscurecido: clic = cerrar
    Rectangle {
        id: velo
        anchors.fill: parent
        color: Tema.velo
        opacity: Math.max(0, Math.min(1, sup.progreso))

        MouseArea {
            anchors.fill: parent
            onClicked: sup.cerrar()
        }
    }

    Rectangle {
        id: tarjeta

        readonly property real t: sup.progreso
        readonly property bool morfo: sup.dePildora
        // Nunca más ancha que la pantalla (24 px de margen a cada lado)
        readonly property real anchoFinal: Math.min(sup.ancho, parent.width - 48)
        readonly property real altoFinal: cuerpo.implicitHeight + 36
        readonly property real xFinal: (parent.width - anchoFinal) / 2
        readonly property real yFinal: Math.round(parent.height * sup.posicionY)

        // Desde una píldora: nace en su borde inferior y crece hasta formar la tarjeta. Con el teclado: crece en su sitio
        x: morfo ? Tema.entre(sup.origen.x, xFinal, t) : xFinal
        y: morfo ? Tema.entre(sup.origen.y + sup.origen.height, yFinal, t) : yFinal
        width: morfo ? Tema.entre(sup.origen.width, anchoFinal, t) : anchoFinal
        height: morfo ? altoFinal * t : altoFinal
        radius: 18
        color: Tema.fondoTarjeta
        opacity: morfo ? Math.min(1, t / 0.12) : Math.max(0, Math.min(1, t * 1.15))
        scale: morfo ? 1 : 0.86 + 0.14 * t
        clip: morfo && t < 1
        border.width: 1
        border.color: Tema.borde

        // Evita que los clics dentro de la tarjeta cierren la ventana
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: cuerpo
            x: (tarjeta.width - width) / 2
            y: 18
            width: tarjeta.anchoFinal - 36
            opacity: tarjeta.morfo ? Math.max(0, Math.min(1, (tarjeta.t - 0.4) / 0.5)) : 1
            spacing: 14
        }
    }
}
