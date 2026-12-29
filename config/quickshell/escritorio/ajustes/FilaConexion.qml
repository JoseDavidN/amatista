// Una conexión guardada (Wi-Fi o cable). Al pulsarla se abre su editor:
// conectarse sola, conexión medida, IP automática o manual, DNS,
// autenticación 802.1X (redes empresariales) y Olvidar.
import QtQuick
import qs.Comun
import qs.paneles

Column {
    id: fila

    required property var conexion
    readonly property string clave: "conexion:" + conexion.uuid
    readonly property bool ocupada: ServicioRed.ocupado === clave
    readonly property string error: ServicioRed.errores[clave] || ""

    property bool abierta: false
    property var datos: null          // lo que tiene guardado (de nmcli)
    property bool manual: false
    property bool confirmando: false
    property bool guardado: false
    property bool conEap: false       // usa 802.1X
    readonly property bool eapFijo: datos !== null && datos.empresarial   // Wi-Fi empresarial: siempre 802.1X

    width: parent ? parent.width : 400
    spacing: 10

    function alternar() {
        abierta = !abierta;
        if (abierta) ServicioRed.leerConexion(conexion.uuid);
    }

    Connections {
        target: ServicioRed
        function onLeida(uuid, d) {
            if (uuid !== fila.conexion.uuid) return;
            fila.datos = d;
            fila.manual = d.manual;
            campoIp.text = d.ip;
            campoPuerta.text = d.puerta;
            campoDns.text = d.dns;
            fila.conEap = d.eap !== null || d.empresarial;
            formEap.cargar(d.eap);
        }
        function onTerminado(clave, bien) {
            if (clave !== fila.clave || !bien) return;
            fila.guardado = true;
            finGuardado.restart();
            ServicioRed.leerConexion(fila.conexion.uuid);
        }
    }
    Timer { id: finGuardado; interval: 2500; onTriggered: fila.guardado = false }
    Timer { id: finConfirmar; interval: 4000; onTriggered: fila.confirmando = false }

    FilaLista {
        icono: fila.conexion.tipo === "wifi" ? "󰖩" : "󰈀"
        colorIcono: fila.conexion.activa ? Tema.ambar : Tema.suave
        titulo: fila.conexion.nombre
        subtitulo: (fila.conexion.tipo === "wifi" ? "Wi-Fi" : "Cable")
                   + (fila.conexion.activa ? "  ·  En uso" : "")
        colorSubtitulo: fila.conexion.activa ? Tema.ambar : Tema.tenue
        resaltada: fila.abierta
        detalle: fila.abierta ? "󰅃" : "󰅀"
        onClic: fila.alternar()
    }

    // ---------- Editor ----------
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
                subtitulo: "Al encender el equipo o cuando la red esté cerca"
                activo: fila.datos ? fila.datos.auto : false
                onAlternado: {
                    const d = Object.assign({}, fila.datos);
                    d.auto = !d.auto;
                    fila.datos = d;
                    ServicioRed.cambiar(fila.conexion.uuid, "connection.autoconnect", d.auto ? "yes" : "no");
                }
            }

            FilaInterruptor {
                titulo: "Conexión medida"
                subtitulo: "Datos limitados (por ejemplo, el teléfono): las apps evitan descargas grandes"
                activo: fila.datos ? fila.datos.medida : false
                onAlternado: {
                    const d = Object.assign({}, fila.datos);
                    d.medida = !d.medida;
                    fila.datos = d;
                    ServicioRed.cambiar(fila.conexion.uuid, "connection.metered", d.medida ? "yes" : "no");
                }
            }

            Text {
                text: "Dirección IP (IPv4)"
                color: Tema.suave
                font.family: Tema.fuenteBarra
                font.pixelSize: 12
                font.bold: true
            }

            Row {
                spacing: 6
                Opcion {
                    icono: "󰑓"
                    texto: "Automática (DHCP)"
                    activa: !fila.manual
                    onClic: fila.manual = false
                }
                Opcion {
                    icono: "󰏫"
                    texto: "Manual"
                    activa: fila.manual
                    onClic: { fila.manual = true; campoIp.enfocar(); }
                }
            }

            Grid {
                width: parent.width
                columns: 2
                columnSpacing: 10
                rowSpacing: 4
                visible: fila.manual
                readonly property real anchoCampo: (width - columnSpacing) / 2

                Text { text: "Dirección y máscara"; color: Tema.tenue; font.family: Tema.fuenteBarra; font.pixelSize: 11 }
                Text { text: "Puerta de enlace"; color: Tema.tenue; font.family: Tema.fuenteBarra; font.pixelSize: 11 }
                Campo { id: campoIp; width: parent.anchoCampo; ayuda: "192.168.1.20/24" }
                Campo { id: campoPuerta; width: parent.anchoCampo; ayuda: "192.168.1.1" }
            }

            Column {
                width: parent.width
                spacing: 4
                Text {
                    text: fila.manual ? "Servidores DNS" : "Servidores DNS propios (opcional, en lugar de los de la red)"
                    color: Tema.tenue
                    font.family: Tema.fuenteBarra
                    font.pixelSize: 11
                }
                Campo { id: campoDns; ayuda: "1.1.1.1, 9.9.9.9" }
            }

            // ----- 802.1X -----
            FilaInterruptor {
                visible: fila.conexion.tipo === "cable"
                titulo: "Autenticación 802.1X"
                subtitulo: "Redes de empresas y universidades que piden usuario en el cable"
                activo: fila.conEap
                onAlternado: { fila.conEap = !fila.conEap; if (fila.conEap) formEap.enfocar(); }
            }
            Text {
                visible: fila.eapFijo
                text: "Red empresarial (802.1X)"
                color: Tema.suave
                font.family: Tema.fuenteBarra
                font.pixelSize: 12
                font.bold: true
            }
            FormEap {
                id: formEap
                visible: fila.conEap
                claveOpcional: fila.datos !== null && fila.datos.eap !== null
            }

            Text {
                visible: fila.error !== "" && !fila.ocupada
                width: parent.width
                text: fila.error
                color: Tema.error
                font.family: Tema.fuenteBarra
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }

            Item {
                width: parent.width
                height: 32

                BotonTexto {
                    anchors.left: parent.left
                    icono: fila.confirmando ? "󰀦" : "󰆴"
                    texto: fila.confirmando ? "¿Olvidar esta red?" : "Olvidar"
                    onClic: {
                        if (fila.confirmando) { fila.confirmando = false; ServicioRed.olvidar(fila.conexion.uuid); }
                        else { fila.confirmando = true; finConfirmar.restart(); }
                    }
                }

                Text {
                    anchors.right: guardar.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: fila.guardado ? 1 : 0
                    text: "󰄬  Guardado"
                    color: Tema.verde
                    font.family: Tema.fuenteBarra
                    font.pixelSize: 12
                    Behavior on opacity { NumberAnimation { duration: Tema.animCambio } }
                }

                BotonTexto {
                    id: guardar
                    anchors.right: parent.right
                    icono: "󰆓"
                    texto: fila.ocupada ? "Aplicando…" : "Guardar"
                    principal: true
                    onClic: {
                        if (fila.ocupada) return;
                        if (fila.manual && campoIp.text.trim() === "") { campoIp.error = true; campoIp.enfocar(); return; }
                        if (fila.conEap && !formEap.valido()) return;
                        const eap = fila.conEap ? formEap.valores()
                                  : (fila.datos.eap !== null ? "quitar" : null);
                        ServicioRed.guardar(fila.conexion, fila.manual, campoIp.text.trim(),
                                            campoPuerta.text.trim(), campoDns.text.trim(),
                                            eap, fila.conEap ? formEap.clave : "");
                    }
                }
            }
        }
    }
}
