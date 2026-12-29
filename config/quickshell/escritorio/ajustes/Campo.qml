// Campo de texto de las páginas de ajustes (contraseñas, direcciones IP...)
import QtQuick
import qs.Comun

Rectangle {
    id: campo

    property alias text: entrada.text
    property string ayuda: ""           // texto tenue cuando está vacío
    property bool secreto: false        // contraseña (con botón para verla)
    property bool error: false
    property bool mostrar: false
    readonly property alias enfocado: entrada.activeFocus

    signal aceptado()

    function enfocar() { entrada.forceActiveFocus(); }

    width: parent ? parent.width : 300
    height: 36
    radius: Tema.radioPequeno
    color: zona.containsMouse && !entrada.activeFocus ? Tema.campoHover : Tema.campo
    border.width: 1
    border.color: campo.error ? Tema.error : entrada.activeFocus ? Tema.acento : Tema.borde
    Behavior on color { ColorAnimation { duration: Tema.animHover } }
    Behavior on border.color { ColorAnimation { duration: Tema.animCambio } }

    MouseArea {
        id: zona
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
        onClicked: entrada.forceActiveFocus()
    }

    Text {
        anchors.fill: entrada
        verticalAlignment: Text.AlignVCenter
        visible: entrada.text.length === 0
        text: campo.ayuda
        color: Tema.tenue
        font.family: Tema.fuenteBarra
        font.pixelSize: 13
        elide: Text.ElideRight
    }

    TextInput {
        id: entrada
        anchors.left: parent.left
        anchors.right: ojo.visible ? ojo.left : parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        echoMode: campo.secreto && !campo.mostrar ? TextInput.Password : TextInput.Normal
        color: Tema.texto
        selectionColor: Tema.borde
        font.family: Tema.fuenteBarra
        font.pixelSize: 13
        clip: true
        onAccepted: campo.aceptado()
        onTextChanged: campo.error = false
    }

    // Ver u ocultar la contraseña
    Text {
        id: ojo
        visible: campo.secreto
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: campo.mostrar ? "󰈉" : "󰈈"
        color: zonaOjo.containsMouse ? Tema.texto : Tema.tenue
        font.family: Tema.fuenteBarra
        font.pixelSize: 15
        Behavior on color { ColorAnimation { duration: Tema.animHover } }

        MouseArea {
            id: zonaOjo
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: campo.mostrar = !campo.mostrar
        }
    }
}
