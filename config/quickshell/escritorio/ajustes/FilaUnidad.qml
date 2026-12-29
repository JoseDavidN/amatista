// Un disco o una memoria: nombre, tamaño, botón Expulsar (si es externa)
// y sus volúmenes
import QtQuick
import qs.Comun
import qs.paneles
import qs.sistema

Column {
    id: fila

    required property var unidad

    width: parent ? parent.width : 400
    spacing: 12

    Item {
        width: parent.width
        height: 34

        Text {
            id: icono
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            horizontalAlignment: Text.AlignHCenter
            text: ServicioDiscos.iconoUnidad(fila.unidad)
            color: fila.unidad.externa ? Tema.cian : Tema.durazno
            font.family: Tema.fuenteBarra
            font.pixelSize: 20
        }

        Column {
            anchors.left: icono.right
            anchors.leftMargin: 10
            anchors.right: expulsar.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: parent.width
                text: fila.unidad.nombre
                color: Tema.texto
                font.family: Tema.fuenteBarra
                font.pixelSize: 14
                font.bold: true
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: [ServicioDiscos.tamano(fila.unidad.tamano), ServicioDiscos.nombreBus(fila.unidad.bus),
                       fila.unidad.dispositivo].filter(x => x).join("  ·  ")
                color: Tema.tenue
                font.family: Tema.fuenteBarra
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        BotonTexto {
            id: expulsar
            visible: fila.unidad.expulsable
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: visible ? implicitWidth : 0
            icono: "󰕔"
            texto: "Expulsar"
            principal: true
            onClic: ServicioDiscos.expulsar(fila.unidad)
        }
    }

    Column {
        x: 36
        width: parent.width - 36
        spacing: 12

        Repeater {
            model: fila.unidad.volumenes
            delegate: FilaVolumen {
                required property var modelData
                volumen: modelData
            }
        }
    }
}
