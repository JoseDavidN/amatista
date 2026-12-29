// Fila con un texto (y su explicación) y un interruptor a la derecha
import QtQuick
import qs.Comun
import qs.paneles

Item {
    id: fila

    property string titulo: ""
    property string subtitulo: ""
    property bool activo: false
    signal alternado()

    width: parent ? parent.width : 400
    implicitHeight: Math.max(36, textos.implicitHeight)

    Column {
        id: textos
        anchors.left: parent.left
        anchors.right: interruptor.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: fila.titulo
            color: Tema.texto
            font.family: Tema.fuenteBarra
            font.pixelSize: 13
            elide: Text.ElideRight
        }
        Text {
            visible: fila.subtitulo !== ""
            width: parent.width
            text: fila.subtitulo
            color: Tema.tenue
            font.family: Tema.fuenteBarra
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }
    }

    Interruptor {
        id: interruptor
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        activo: fila.activo
        onAlternado: fila.alternado()
    }
}
