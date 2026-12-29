// Una app que suena o graba: su volumen y a qué dispositivo va
import QtQuick
import qs.Comun
import qs.paneles

Column {
    id: fila

    required property var nodo

    readonly property bool reproduce: nodo.isSink
    readonly property var destino: ServicioAudio.destinoDe(nodo)
    readonly property var opciones: reproduce ? ServicioAudio.salidas : ServicioAudio.entradas
    readonly property string rutaIcono: ServicioAudio.iconoApp(nodo)
    readonly property string detalle: ServicioAudio.detalleApp(nodo)

    width: parent ? parent.width : 400
    spacing: 8

    Item {
        width: parent.width
        height: 34

        Item {
            id: icono
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 26

            Image {
                id: imagen
                anchors.fill: parent
                visible: status === Image.Ready
                source: fila.rutaIcono
                sourceSize.width: 52
                sourceSize.height: 52
                asynchronous: true
            }

            Text {
                anchors.centerIn: parent
                visible: !imagen.visible
                text: fila.reproduce ? "󰎇" : "󰍬"
                color: fila.reproduce ? Tema.morado : Tema.naranja
                font.family: Tema.fuenteBarra
                font.pixelSize: 18
            }
        }

        Column {
            anchors.left: icono.right
            anchors.leftMargin: 10
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: parent.width
                text: ServicioAudio.nombreApp(fila.nodo)
                color: Tema.texto
                font.family: Tema.fuenteBarra
                font.pixelSize: 13
                font.bold: true
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: fila.detalle !== ""
                text: fila.detalle
                color: Tema.tenue
                font.family: Tema.fuenteBarra
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
    }

    ControlVolumen {
        nodo: fila.nodo
        icono: fila.reproduce ? "󰕾" : "󰍬"
        iconoSilencio: fila.reproduce ? "󰖁" : "󰍭"
        colorIcono: fila.reproduce ? Tema.morado : Tema.naranja
    }

    // A qué salida (o de qué micrófono): solo si hay más de una
    Flow {
        visible: fila.opciones.length > 1
        x: 36
        width: parent.width - 36
        spacing: 6

        Repeater {
            model: fila.opciones

            delegate: Opcion {
                required property var modelData
                icono: ServicioAudio.iconoDispositivo(modelData)
                texto: ServicioAudio.nombreCorto(modelData, fila.opciones)
                activa: modelData === fila.destino
                onClic: if (!activa) ServicioAudio.mover(fila.nodo, modelData)
            }
        }
    }
}
