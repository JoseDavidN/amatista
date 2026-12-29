// Un dispositivo Bluetooth: icono, nombre, estado y sus botones
// (Conectar / Desconectar / Emparejar, y Olvidar si ya está emparejado)
import QtQuick
import Quickshell.Bluetooth
import qs.Comun
import qs.paneles

Item {
    id: fila

    required property var dispositivo
    readonly property bool conocido: dispositivo.paired || dispositivo.bonded || dispositivo.connected
    readonly property bool ocupado: dispositivo.pairing || ServicioBluetooth.pendientes[dispositivo.address] !== undefined
                                    || dispositivo.state === BluetoothDeviceState.Connecting
                                    || dispositivo.state === BluetoothDeviceState.Disconnecting
    readonly property bool conError: ServicioBluetooth.errores[dispositivo.address] !== undefined
    // Olvidar pide un segundo clic
    property bool confirmando: false

    width: parent ? parent.width : 400
    implicitHeight: Math.max(40, textos.implicitHeight)

    Timer { id: finConfirmar; interval: 4000; onTriggered: fila.confirmando = false }

    Text {
        id: icono
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        horizontalAlignment: Text.AlignHCenter
        text: ServicioBluetooth.icono(fila.dispositivo)
        color: fila.dispositivo.connected ? Tema.cian : Tema.suave
        font.family: Tema.fuenteBarra
        font.pixelSize: 20
        Behavior on color { ColorAnimation { duration: Tema.animCambio } }
    }

    Column {
        id: textos
        anchors.left: icono.right
        anchors.leftMargin: 10
        anchors.right: botones.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: ServicioBluetooth.nombre(fila.dispositivo)
            color: Tema.texto
            font.family: Tema.fuenteBarra
            font.pixelSize: 13
            font.bold: fila.dispositivo.connected
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: ServicioBluetooth.estado(fila.dispositivo)
            color: fila.conError ? Tema.error : fila.dispositivo.connected ? Tema.cian : Tema.tenue
            font.family: Tema.fuenteBarra
            font.pixelSize: 11
            wrapMode: Text.WordWrap
            Behavior on color { ColorAnimation { duration: Tema.animCambio } }
        }
    }

    Row {
        id: botones
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        BotonTexto {
            visible: fila.conocido && !fila.ocupado
            icono: fila.confirmando ? "󰀦" : "󰆴"
            texto: fila.confirmando ? "¿Olvidar?" : "Olvidar"
            onClic: {
                if (fila.confirmando) { fila.confirmando = false; ServicioBluetooth.olvidar(fila.dispositivo); }
                else { fila.confirmando = true; finConfirmar.restart(); }
            }
        }
        BotonTexto {
            visible: fila.ocupado && fila.dispositivo.pairing
            icono: "󰅖"
            texto: "Cancelar"
            onClic: fila.dispositivo.cancelPair()
        }
        BotonTexto {
            visible: !fila.ocupado
            icono: fila.dispositivo.connected ? "󰂲" : fila.conocido ? "󰂱" : "󰌹"
            texto: fila.dispositivo.connected ? "Desconectar" : fila.conocido ? "Conectar" : "Emparejar"
            principal: !fila.dispositivo.connected
            onClic: {
                if (fila.dispositivo.connected) ServicioBluetooth.desconectar(fila.dispositivo);
                else if (fila.conocido) ServicioBluetooth.conectar(fila.dispositivo);
                else ServicioBluetooth.emparejar(fila.dispositivo);
            }
        }
    }
}
