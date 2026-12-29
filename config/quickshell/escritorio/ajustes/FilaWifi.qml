// Una red Wi-Fi a la vista: señal, nombre, seguridad y Conectar /
// Desconectar. Si pide contraseña, el campo se abre debajo de la fila; si
// es empresarial (802.1X), el formulario de usuario y certificado.
import QtQuick
import qs.Comun
import qs.paneles

Column {
    id: fila

    required property var redWifi
    readonly property string clave: "wifi:" + redWifi.ssid
    readonly property bool ocupada: ServicioRed.ocupado === clave
    readonly property string error: ServicioRed.errores[clave] || ""
    // Se pide la contraseña: red protegida nueva, o guardada cuya contraseña ya no sirve
    property bool pidiendo: false

    width: parent ? parent.width : 400
    spacing: 10

    readonly property bool nuevaEmpresarial: redWifi.empresarial && !redWifi.guardada

    function conectar() {
        if (nuevaEmpresarial) {
            if (!pidiendo) { pidiendo = true; formEap.enfocar(); return; }
            if (formEap.valido()) ServicioRed.conectarEmpresarial(redWifi.ssid, formEap.valores(), formEap.clave);
            return;
        }
        if (redWifi.segura && !redWifi.guardada && !pidiendo) { pidiendo = true; campoClave.enfocar(); return; }
        ServicioRed.conectarWifi(redWifi, pidiendo ? campoClave.text : "");
    }

    Connections {
        target: ServicioRed
        function onTerminado(clave, bien) {
            if (clave !== fila.clave) return;
            if (bien) { fila.pidiendo = false; campoClave.text = ""; formEap.clave = ""; }
            else if (!fila.redWifi.empresarial && fila.redWifi.segura && /contraseña/.test(fila.error)) { fila.pidiendo = true; campoClave.error = true; }
        }
    }

    Item {
        width: parent.width
        height: 36

        Text {
            id: senal
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            horizontalAlignment: Text.AlignHCenter
            text: ServicioRed.iconoSenal(fila.redWifi.senal)
            color: fila.redWifi.conectada ? Tema.ambar : Tema.suave
            font.family: Tema.fuenteBarra
            font.pixelSize: 18
        }

        Column {
            anchors.left: senal.right
            anchors.leftMargin: 10
            anchors.right: botones.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                text: fila.redWifi.ssid
                color: Tema.texto
                font.family: Tema.fuenteBarra
                font.pixelSize: 13
                font.bold: fila.redWifi.conectada
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: fila.ocupada ? "Conectando…"
                    : [fila.redWifi.conectada ? "Conectada" : fila.redWifi.guardada ? "Guardada" : "",
                       fila.redWifi.segura ? "󰌾 " + fila.redWifi.seguridad : "Abierta",
                       fila.redWifi.senal + " %"].filter(x => x).join("  ·  ")
                color: fila.redWifi.conectada ? Tema.ambar : Tema.tenue
                font.family: Tema.fuenteBarra
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }

        Row {
            id: botones
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            BotonTexto {
                visible: fila.redWifi.conectada && !fila.ocupada
                icono: "󰖪"
                texto: "Desconectar"
                onClic: ServicioRed.desconectarDispositivo(ServicioRed.wifi.dispositivo)
            }
            BotonTexto {
                visible: !fila.redWifi.conectada && !fila.ocupada && !fila.pidiendo
                icono: "󰖩"
                texto: "Conectar"
                principal: true
                onClic: fila.conectar()
            }
        }
    }

    // Red empresarial nueva: usuario, contraseña y certificado
    Item {
        x: 36
        width: parent.width - 36
        height: fila.pidiendo && fila.nuevaEmpresarial ? columnaEap.implicitHeight : 0
        opacity: fila.pidiendo && fila.nuevaEmpresarial ? 1 : 0
        visible: opacity > 0
        clip: true
        Behavior on height { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }

        Column {
            id: columnaEap
            width: parent.width
            spacing: 10

            FormEap {
                id: formEap
                onAceptado: if (!fila.ocupada) fila.conectar()
            }
            Row {
                anchors.right: parent.right
                spacing: 6
                BotonTexto {
                    texto: "Cancelar"
                    onClic: { fila.pidiendo = false; formEap.cargar(null); }
                }
                BotonTexto {
                    icono: "󰖩"
                    texto: fila.ocupada ? "Conectando…" : "Conectar"
                    principal: true
                    onClic: if (!fila.ocupada) fila.conectar()
                }
            }
        }
    }

    // Contraseña
    Item {
        x: 36
        width: parent.width - 36
        height: fila.pidiendo && !fila.nuevaEmpresarial ? campoClave.height : 0
        opacity: fila.pidiendo && !fila.nuevaEmpresarial ? 1 : 0
        visible: opacity > 0
        clip: true
        Behavior on height { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }

        Campo {
            id: campoClave
            anchors.left: parent.left
            anchors.right: accionesClave.left
            anchors.rightMargin: 8
            width: undefined
            secreto: true
            ayuda: "Contraseña de " + fila.redWifi.ssid
            onAceptado: fila.conectar()
        }
        Row {
            id: accionesClave
            anchors.right: parent.right
            anchors.verticalCenter: campoClave.verticalCenter
            spacing: 6
            BotonTexto {
                texto: "Cancelar"
                onClic: { fila.pidiendo = false; campoClave.text = ""; }
            }
            BotonTexto {
                icono: "󰖩"
                texto: fila.ocupada ? "Conectando…" : "Conectar"
                principal: true
                onClic: if (!fila.ocupada) fila.conectar()
            }
        }
    }

    Text {
        visible: fila.error !== "" && !fila.ocupada
        x: 36
        width: parent.width - 36
        text: fila.error
        color: Tema.error
        font.family: Tema.fuenteBarra
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }
}
