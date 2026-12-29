// Una VPN guardada (WireGuard o la de cualquier complemento de NetworkManager):
// Conectar / Desconectar; al pulsarla, conectarse sola, usuario y
// contraseña (si su complemento los usa) y Olvidar. Si se desinstaló su
// complemento, lo dice y no deja conectar.
import QtQuick
import qs.Comun
import qs.paneles

Column {
    id: fila

    required property var vpn
    readonly property string clave: "vpn:" + vpn.uuid
    readonly property bool ocupada: ServicioRed.ocupado === clave
    readonly property string error: ServicioRed.errores[clave] || ServicioRed.errores["conexion:" + vpn.uuid] || ""

    property bool abierta: false
    property var datos: null
    property bool confirmando: false
    readonly property bool conClave: vpn.claves !== null

    width: parent ? parent.width : 400
    spacing: 10

    function alternar() {
        abierta = !abierta;
        if (abierta) ServicioRed.leerConexion(vpn.uuid);
    }
    function conectar() {
        ServicioRed.conectarVpn(vpn, abierta ? campoUsuario.text.trim() : "", abierta ? campoClave.text : "");
    }

    Connections {
        target: ServicioRed
        function onLeida(uuid, d) {
            if (uuid !== fila.vpn.uuid) return;
            fila.datos = d;
            campoUsuario.text = fila.conClave ? (d.datosVpn[fila.vpn.claves.usuario] || "") : "";
        }
        function onTerminado(clave, bien) {
            if (clave !== fila.clave) return;
            if (bien) campoClave.text = "";
            // Pidió usuario o contraseña: se abre el editor para darlos
            else if (fila.conClave && /contraseña/.test(fila.error) && !fila.abierta) fila.alternar();
        }
    }
    Timer { id: finConfirmar; interval: 4000; onTriggered: fila.confirmando = false }

    Item {
        width: parent.width
        height: 50

        FilaLista {
            anchors.left: parent.left
            anchors.right: boton.left
            anchors.rightMargin: 8
            icono: fila.vpn.tipo === "WireGuard" ? "󰖂" : "󰦝"
            colorIcono: fila.vpn.activa ? Tema.verde : Tema.suave
            titulo: fila.vpn.nombre
            subtitulo: fila.ocupada ? "Un momento…" : fila.vpn.tipo + (fila.vpn.activa ? "  ·  Conectada" : "")
            colorSubtitulo: fila.vpn.activa ? Tema.verde : Tema.tenue
            resaltada: fila.abierta
            detalle: fila.abierta ? "󰅃" : "󰅀"
            onClic: fila.alternar()
        }

        BotonTexto {
            id: boton
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: !fila.ocupada && (!fila.vpn.falta || fila.vpn.activa)
            icono: fila.vpn.activa ? "󰌙" : "󰌘"
            texto: fila.vpn.activa ? "Desconectar" : "Conectar"
            principal: !fila.vpn.activa
            onClic: fila.vpn.activa ? ServicioRed.desconectarVpn(fila.vpn) : fila.conectar()
        }
    }

    Aviso {
        visible: fila.vpn.falta
        x: 36
        width: parent.width - 36
        color: Tema.ambar
        texto: "Falta su complemento. Instálalo para usarla: sudo pacman -S networkmanager-" + fila.vpn.complemento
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

    Item {
        x: 36
        width: parent.width - 36
        height: fila.abierta && fila.datos ? editor.implicitHeight : 0
        opacity: fila.abierta && fila.datos ? 1 : 0
        visible: opacity > 0
        clip: true
        Behavior on height { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }

        Column {
            id: editor
            width: parent.width
            spacing: 12

            FilaInterruptor {
                titulo: "Conectarse sola"
                subtitulo: "Al iniciar sesión, cuando haya red"
                activo: fila.datos ? fila.datos.auto : false
                onAlternado: {
                    const d = Object.assign({}, fila.datos);
                    d.auto = !d.auto;
                    fila.datos = d;
                    ServicioRed.cambiar(fila.vpn.uuid, "connection.autoconnect", d.auto ? "yes" : "no");
                }
            }

            Grid {
                visible: fila.conClave
                width: parent.width
                columns: 2
                columnSpacing: 10
                rowSpacing: 4
                readonly property real anchoCampo: (width - columnSpacing) / 2

                Text { text: "Usuario (si la VPN lo pide)"; color: Tema.tenue; font.family: Tema.fuenteBarra; font.pixelSize: 11 }
                Text { text: "Contraseña (se guarda al conectar)"; color: Tema.tenue; font.family: Tema.fuenteBarra; font.pixelSize: 11 }
                Campo { id: campoUsuario; width: parent.anchoCampo; ayuda: "Usuario"; onAceptado: campoClave.enfocar() }
                Campo { id: campoClave; width: parent.anchoCampo; secreto: true; ayuda: "Contraseña"; onAceptado: if (!fila.ocupada) fila.conectar() }
            }

            BotonTexto {
                icono: fila.confirmando ? "󰀦" : "󰆴"
                texto: fila.confirmando ? "¿Olvidar esta VPN?" : "Olvidar"
                onClic: {
                    if (fila.confirmando) { fila.confirmando = false; ServicioRed.olvidar(fila.vpn.uuid); }
                    else { fila.confirmando = true; finConfirmar.restart(); }
                }
            }
        }
    }
}
