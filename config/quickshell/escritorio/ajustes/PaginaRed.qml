// ==========================================================
// Ajustes > Red (reemplaza a nm-connection-editor)
// - Wi-Fi: encender, redes a la vista, conectar (con contraseña o a
//   una red oculta), desconectar.
// - Cable: estado, velocidad, IP, puerta de enlace, DNS; conectar o
//   desconectar.
// - Redes guardadas: conectarse sola, conexión medida, IP manual, DNS
//   propios, 802.1X, olvidar.
// - VPN: importar el archivo de configuración con los complementos que haya
//   instalados (Amatista no instala ninguno: cada uno elige el de su VPN),
//   conectar con usuario y contraseña, conectarse sola, olvidar. Tailscale
//   sigue en el panel de red de la barra.
// - Redes empresariales (802.1X) en Wi-Fi y en cable.
// ==========================================================
import QtQuick
import Quickshell
import qs.Comun
import qs.paneles

Column {
    id: pagina

    spacing: 22

    property bool oculta: false       // formulario de red oculta abierto

    Component.onCompleted: ServicioRed.vigilando = true
    Component.onDestruction: ServicioRed.vigilando = false

    // Copia los datos de una conexión en el formato de DatosRed
    function datosDe(d) {
        return d ? [
            { n: "Dirección IP", v: d.ip || "" },
            { n: "Puerta de enlace", v: d.puerta || "" },
            { n: "DNS", v: d.dns || "" },
            { n: "Velocidad", v: d.velocidad || "" },
            { n: "IPv6", v: d.ip6 || "" },
            { n: "Dirección física (MAC)", v: d.mac || "" }
        ] : [];
    }

    // ---------- Wi-Fi ----------
    Column {
        visible: ServicioRed.wifi !== null
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Wi-Fi"; extra: ServicioRed.wifi ? ServicioRed.wifi.dispositivo : "" }

        Grupo {
            FilaInterruptor {
                titulo: "Wi-Fi"
                subtitulo: ServicioRed.wifi && !ServicioRed.wifi.hardware
                           ? "La radio está bloqueada (modo avión o interruptor del equipo)"
                           : ServicioRed.datosWifi ? "Conectada" : "Sin conectar"
                activo: ServicioRed.wifi !== null && ServicioRed.wifi.encendido
                onAlternado: ServicioRed.radio(!ServicioRed.wifi.encendido)
            }

            DatosRed {
                visible: ServicioRed.datosWifi !== null
                datos: pagina.datosDe(ServicioRed.datosWifi)
            }
        }

        Grupo {
            visible: ServicioRed.wifi !== null && ServicioRed.wifi.encendido
            espacio: 12

            Repeater {
                model: ServicioRed.redes
                delegate: FilaWifi {
                    required property var modelData
                    redWifi: modelData
                }
            }

            Aviso {
                visible: ServicioRed.redes.length === 0
                texto: "Buscando redes…"
            }

            // Red oculta (no anuncia su nombre)
            Item {
                width: parent.width
                height: pagina.oculta ? formOculta.implicitHeight : botonOculta.height
                Behavior on height { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }
                clip: true

                BotonTexto {
                    id: botonOculta
                    visible: !pagina.oculta
                    icono: "󰖂"
                    texto: "Conectar a una red oculta"
                    onClic: { pagina.oculta = true; campoSsid.enfocar(); }
                }

                Column {
                    id: formOculta
                    visible: pagina.oculta
                    width: parent.width
                    spacing: 8

                    Campo { id: campoSsid; ayuda: "Nombre de la red" }
                    Campo { id: campoClaveOculta; secreto: true; ayuda: "Contraseña (vacía si es abierta)"; onAceptado: conectarOculta.clic() }

                    Text {
                        visible: (ServicioRed.errores["oculta"] || "") !== "" && ServicioRed.ocupado !== "oculta"
                        width: parent.width
                        text: ServicioRed.errores["oculta"] || ""
                        color: Tema.error
                        font.family: Tema.fuenteBarra
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }

                    Row {
                        spacing: 6
                        BotonTexto {
                            texto: "Cancelar"
                            onClic: { pagina.oculta = false; campoSsid.text = ""; campoClaveOculta.text = ""; }
                        }
                        BotonTexto {
                            id: conectarOculta
                            icono: "󰖩"
                            texto: ServicioRed.ocupado === "oculta" ? "Conectando…" : "Conectar"
                            principal: true
                            onClic: {
                                if (ServicioRed.ocupado === "oculta") return;
                                if (campoSsid.text.trim() === "") { campoSsid.error = true; campoSsid.enfocar(); return; }
                                ServicioRed.conectarOculta(campoSsid.text.trim(), campoClaveOculta.text);
                            }
                        }
                    }

                    Connections {
                        target: ServicioRed
                        function onTerminado(clave, bien) {
                            if (clave === "oculta" && bien) {
                                pagina.oculta = false;
                                campoSsid.text = "";
                                campoClaveOculta.text = "";
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- Cable ----------
    Column {
        visible: ServicioRed.cables.length > 0
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Cable" }

        Grupo {
            espacio: 16

            Repeater {
                model: ServicioRed.cables
                delegate: Column {
                    id: cable
                    required property var modelData
                    readonly property bool ocupado: ServicioRed.ocupado === "disp:" + modelData.dispositivo
                    width: parent.width
                    spacing: 10

                    Item {
                        width: parent.width
                        height: 36

                        Text {
                            id: iconoCable
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            width: 26
                            horizontalAlignment: Text.AlignHCenter
                            text: "󰈀"
                            color: cable.modelData.conectado ? Tema.ambar : Tema.suave
                            font.family: Tema.fuenteBarra
                            font.pixelSize: 18
                        }
                        Column {
                            anchors.left: iconoCable.right
                            anchors.leftMargin: 10
                            anchors.right: botonCable.left
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text {
                                width: parent.width
                                text: cable.modelData.conexion || "Cable (" + cable.modelData.dispositivo + ")"
                                color: Tema.texto
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 13
                                font.bold: cable.modelData.conectado
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                text: cable.ocupado ? "Un momento…"
                                    : cable.modelData.conectado ? "Conectado  ·  " + cable.modelData.dispositivo
                                    : cable.modelData.estado === "unavailable" ? "Sin cable conectado"
                                    : "Desconectado"
                                color: cable.modelData.conectado ? Tema.ambar : Tema.tenue
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 11
                            }
                        }
                        BotonTexto {
                            id: botonCable
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !cable.ocupado && cable.modelData.estado !== "unavailable"
                            icono: cable.modelData.conectado ? "󰌙" : "󰌘"
                            texto: cable.modelData.conectado ? "Desconectar" : "Conectar"
                            principal: !cable.modelData.conectado
                            onClic: cable.modelData.conectado
                                    ? ServicioRed.desconectarDispositivo(cable.modelData.dispositivo)
                                    : ServicioRed.conectarDispositivo(cable.modelData.dispositivo)
                        }
                    }

                    DatosRed {
                        visible: cable.modelData.conectado
                        datos: pagina.datosDe(cable.modelData)
                    }

                    Text {
                        readonly property string error: ServicioRed.errores["disp:" + cable.modelData.dispositivo] || ""
                        visible: error !== "" && !cable.ocupado
                        width: parent.width
                        text: error
                        color: Tema.error
                        font.family: Tema.fuenteBarra
                        font.pixelSize: 11
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    // ---------- Guardadas ----------
    Column {
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Redes guardadas"; extra: "Pulsa una para cambiar su IP o DNS" }

        Grupo {
            espacio: 8

            Repeater {
                model: ServicioRed.guardadas
                delegate: FilaConexion {
                    required property var modelData
                    conexion: modelData
                }
            }
            Aviso {
                visible: ServicioRed.guardadas.length === 0
                texto: "No hay redes guardadas."
            }
        }
    }

    // ---------- VPN ----------
    Column {
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "VPN"; extra: "Tailscale está en el panel de red de la barra" }

        Grupo {
            espacio: 8

            Repeater {
                model: ServicioRed.vpns
                delegate: FilaVpn {
                    required property var modelData
                    vpn: modelData
                }
            }
            Aviso {
                visible: ServicioRed.vpns.length === 0
                texto: "No hay VPN guardadas. Importa el archivo que te dio tu proveedor o tu empresa."
            }

            Item { width: 1; height: 6 }

            Text {
                text: "Importar un archivo de configuración"
                color: Tema.suave
                font.family: Tema.fuenteBarra
                font.pixelSize: 12
                font.bold: true
            }

            // Qué se puede importar con lo que hay instalado
            Aviso {
                texto: "Se puede: WireGuard (.conf)"
                       + ServicioRed.complementos.map(x => ", " + x.titulo
                             + (x.nombre === "openvpn" ? " (.ovpn)" : x.nombre === "vpnc" ? " (.pcf)" : "")).join("")
                       + ". Para otra VPN instala su complemento (por ejemplo, sudo pacman -S networkmanager-openvpn)"
                       + " y vuelve a abrir esta página."
            }

            Text {
                visible: ServicioRed.archivosVpn.length > 0
                text: "Encontrados en Descargas y Documentos:"
                color: Tema.tenue
                font.family: Tema.fuenteBarra
                font.pixelSize: 11
            }
            Flow {
                visible: ServicioRed.archivosVpn.length > 0
                width: parent.width
                spacing: 6
                Repeater {
                    model: ServicioRed.archivosVpn
                    delegate: Opcion {
                        required property string modelData
                        icono: "󰈔"
                        texto: modelData.split("/").pop()
                        onClic: if (ServicioRed.ocupado === "") ServicioRed.importarVpn(modelData)
                    }
                }
            }

            Item {
                width: parent.width
                height: campoRuta.height
                Campo {
                    id: campoRuta
                    anchors.left: parent.left
                    anchors.right: botonImportar.left
                    anchors.rightMargin: 8
                    width: undefined
                    ayuda: "Ruta del archivo, por ejemplo ~/Descargas/oficina.conf"
                    onAceptado: botonImportar.clic()
                }
                BotonTexto {
                    id: botonImportar
                    anchors.right: parent.right
                    anchors.verticalCenter: campoRuta.verticalCenter
                    icono: "󰋺"
                    texto: ServicioRed.ocupado === "importar" ? "Importando…" : "Importar"
                    onClic: {
                        if (ServicioRed.ocupado !== "") return;
                        const ruta = campoRuta.text.trim().replace(/^~(?=\/|$)/, Quickshell.env("HOME"));
                        if (ruta === "") { campoRuta.error = true; campoRuta.enfocar(); return; }
                        ServicioRed.importarVpn(ruta);
                    }
                }
            }

            Text {
                readonly property string error: ServicioRed.errores["importar"] || ""
                visible: error !== "" && ServicioRed.ocupado !== "importar"
                width: parent.width
                text: error
                color: Tema.error
                font.family: Tema.fuenteBarra
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }

            Connections {
                target: ServicioRed
                function onTerminado(clave, bien) {
                    if (clave === "importar" && bien) campoRuta.text = "";
                }
            }
        }
    }

    Aviso {
        visible: ServicioRed.wifi === null && ServicioRed.cables.length === 0
        texto: "No se encontraron adaptadores de red."
    }
}
