// Opción que se elige entre varias (a qué salida va una app, por ejemplo)
import QtQuick
import qs.Comun

Rectangle {
    id: opcion

    property string icono: ""
    property string texto: ""
    property bool activa: false

    signal clic()

    implicitWidth: Math.min(fila.implicitWidth + 22, 260)
    implicitHeight: 28
    radius: Tema.radioPequeno
    color: activa ? Tema.conAlfa(Tema.acento, 0.22) : zona.containsMouse ? Tema.campoHover : Tema.campo
    border.width: 1
    border.color: activa ? Tema.conAlfa(Tema.acento, 0.65) : Tema.borde

    Behavior on color { ColorAnimation { duration: Tema.animHover } }
    Behavior on border.color { ColorAnimation { duration: Tema.animHover } }

    scale: zona.pressed ? 1 - 6 / Math.max(width, 40) : 1
    Behavior on scale { NumberAnimation { duration: Tema.animClic; easing.type: Easing.OutBack; easing.overshoot: 3 } }

    Row {
        id: fila
        anchors.centerIn: parent
        width: Math.min(implicitWidth, opcion.width - 22)
        spacing: 6

        Text {
            visible: opcion.icono !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: opcion.icono
            color: opcion.activa ? Tema.acento : Tema.suave
            font.family: Tema.fuenteBarra
            font.pixelSize: 13
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 220)
            text: opcion.texto
            color: opcion.activa ? Tema.texto : Tema.suave
            font.family: Tema.fuenteBarra
            font.pixelSize: 12
            font.bold: opcion.activa
            elide: Text.ElideRight
        }
    }

    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        anchors.margins: pressed ? -6 : 0
        onClicked: opcion.clic()
    }
}
