// Un dispositivo de audio (parlantes, audífonos, micrófono...):
// nombre, predeterminado o botón "Usar", volumen y, si se pide, su nivel en vivo
import QtQuick
import qs.Comun
import qs.paneles

Column {
    id: fila

    required property var nodo
    property bool conMedidor: false
    property color colorIcono: nodo && nodo.isSink ? Tema.verde : Tema.acento

    readonly property bool predeterminado: ServicioAudio.esPredeterminado(nodo)

    width: parent ? parent.width : 400
    spacing: 6

    Item {
        width: parent.width
        height: 28

        Text {
            id: nombre
            anchors.left: parent.left
            anchors.right: accion.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: ServicioAudio.nombreNodo(fila.nodo)
            color: fila.predeterminado ? Tema.texto : Tema.suave
            font.family: Tema.fuenteBarra
            font.pixelSize: 13
            font.bold: fila.predeterminado
            elide: Text.ElideRight
        }

        Item {
            id: accion
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: fila.predeterminado ? insignia.width : usar.implicitWidth
            height: 28

            // Insignia: el dispositivo que usan las apps
            Rectangle {
                id: insignia
                visible: fila.predeterminado
                anchors.verticalCenter: parent.verticalCenter
                width: textoInsignia.implicitWidth + 20
                height: 24
                radius: 12
                color: Tema.conAlfa(fila.colorIcono, 0.14)
                border.width: 1
                border.color: Tema.conAlfa(fila.colorIcono, 0.65)

                Text {
                    id: textoInsignia
                    anchors.centerIn: parent
                    text: "󰄬  Predeterminado"
                    color: fila.colorIcono
                    font.family: Tema.fuenteBarra
                    font.pixelSize: 11
                    font.bold: true
                }
            }

            BotonTexto {
                id: usar
                visible: !fila.predeterminado
                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: 28
                texto: "Usar"
                onClic: ServicioAudio.predeterminar(fila.nodo)
            }
        }
    }

    ControlVolumen {
        nodo: fila.nodo
        icono: ServicioAudio.iconoDispositivo(fila.nodo)
        iconoSilencio: fila.nodo && fila.nodo.isSink ? "󰖁" : "󰍭"
        colorIcono: fila.colorIcono
    }

    // Alineado con el deslizador de ControlVolumen (icono 26 + 10, porcentaje 40 + 10)
    Item {
        visible: fila.conMedidor
        width: parent.width
        height: 6

        MedidorNivel {
            x: 36
            width: parent.width - 36 - 50
            nodo: fila.nodo
            colorNivel: fila.colorIcono
        }
    }
}
