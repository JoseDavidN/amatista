// ==========================================================
// Marco alrededor de la pantalla (el lado de arriba lo dibuja la barra)
// Tres franjas delgadas en vez de una capa de pantalla completa, para no
// mezclar toda la pantalla en cada cuadro. No reciben clics.
// Las ventanas invisibles solo reservan el espacio.
// ==========================================================
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Comun

Scope {
    id: marco
    required property var pantalla

    component Franja: PanelWindow {
        screen: marco.pantalla
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "marco"
        WlrLayershell.layer: WlrLayer.Top
        mask: Region {}
    }
    component Reserva: PanelWindow {
        screen: marco.pantalla
        color: "transparent"
        implicitWidth: 1
        implicitHeight: 1
        WlrLayershell.namespace: "marco-reserva"
        WlrLayershell.layer: WlrLayer.Background
        mask: Region {}
    }

    Franja {
        anchors { left: true; top: true; bottom: true }
        implicitWidth: Tema.grosorMarco
        Rectangle { anchors.fill: parent; color: Tema.marco }
    }
    Franja {
        anchors { right: true; top: true; bottom: true }
        implicitWidth: Tema.grosorMarco
        Rectangle { anchors.fill: parent; color: Tema.marco }
    }
    Franja {
        anchors { left: true; right: true; bottom: true }
        implicitHeight: Tema.grosorMarco + Tema.radioMarco
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Tema.grosorMarco; color: Tema.marco }
        Esquina { lado: 3; radio: Tema.radioMarco; x: Tema.grosorMarco }
        Esquina { lado: 2; radio: Tema.radioMarco; x: parent.width - Tema.grosorMarco - radio }
    }

    Reserva { anchors.top: true; exclusiveZone: Tema.barraAlto }
    Reserva { anchors.bottom: true; exclusiveZone: Tema.grosorMarco }
    Reserva { anchors.left: true; exclusiveZone: Tema.grosorMarco }
    Reserva { anchors.right: true; exclusiveZone: Tema.grosorMarco }
}
