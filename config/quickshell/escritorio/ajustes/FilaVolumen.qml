// Un volumen (partición) de un disco: nombre, espacio usado y botones
// Abrir / Montar / Desmontar
import QtQuick
import qs.Comun
import qs.paneles
import qs.sistema

Column {
    id: fila

    required property var volumen
    property bool conAcciones: true

    readonly property bool abierto: volumen.montajes.length > 0
    readonly property real total: volumen.usado + volumen.libre
    readonly property real uso: total > 0 ? volumen.usado / total : 0
    readonly property color colorUso: uso >= 0.9 ? Tema.error : uso >= 0.75 ? Tema.ambar : Tema.verde

    width: parent ? parent.width : 400
    spacing: 6

    Item {
        width: parent.width
        height: 30

        Column {
            anchors.left: parent.left
            anchors.right: botones.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: parent.width
                text: fila.volumen.nombre
                color: fila.abierto ? Tema.texto : Tema.suave
                font.family: Tema.fuenteBarra
                font.pixelSize: 13
                font.bold: fila.abierto
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: [fila.volumen.tipo === "crypto_LUKS" ? "Cifrado" : fila.volumen.tipo,
                       ServicioDiscos.tamano(fila.volumen.tamano),
                       fila.abierto ? fila.volumen.montajes[0] : "Sin abrir"].filter(x => x).join("  ·  ")
                color: Tema.tenue
                font.family: Tema.fuenteBarra
                font.pixelSize: 11
                elide: Text.ElideMiddle
            }
        }

        Row {
            id: botones
            visible: fila.conAcciones
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            BotonTexto {
                visible: fila.abierto
                icono: "󰉋"
                texto: "Abrir"
                onClic: ServicioDiscos.abrir(fila.volumen)
            }
            BotonTexto {
                visible: !fila.abierto && !fila.volumen.cifrado
                icono: "󰁯"
                texto: "Montar"
                onClic: ServicioDiscos.montar(fila.volumen, false)
            }
            BotonTexto {
                // Los volúmenes del sistema (/, /home...) no se desmontan desde aquí
                visible: fila.abierto && !fila.volumen.sistema
                icono: "󰅖"
                texto: "Desmontar"
                onClic: ServicioDiscos.desmontar(fila.volumen)
            }
        }
    }

    // Espacio usado (solo si está abierto)
    Row {
        visible: fila.abierto && fila.total > 0
        width: parent.width
        spacing: 10

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - textoUso.width - 10
            height: 6
            radius: 3
            color: Tema.campo

            Rectangle {
                width: Math.max(height, parent.width * fila.uso)
                height: parent.height
                radius: 3
                color: fila.colorUso
                Behavior on width { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }
            }
        }

        Text {
            id: textoUso
            anchors.verticalCenter: parent.verticalCenter
            text: ServicioDiscos.tamano(fila.volumen.libre) + " libres"
            color: Tema.suave
            font.family: Tema.fuenteBarra
            font.pixelSize: 11
        }
    }
}
