// ==========================================================
// Ajustes > Bluetooth (reemplaza a blueman)
// - Este equipo: encender, hacerlo visible para otros.
// - Mis dispositivos: conectar, desconectar, olvidar; batería.
// - Cercanos: se buscan mientras la página está abierta; emparejar.
// ==========================================================
import QtQuick
import qs.Comun
import qs.paneles

Column {
    id: pagina

    spacing: 22

    Component.onCompleted: ServicioBluetooth.vigilando = true
    Component.onDestruction: ServicioBluetooth.vigilando = false

    Column {
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Este equipo" }

        Grupo {
            Aviso {
                visible: ServicioBluetooth.adaptador === null
                texto: "No se encontró un adaptador Bluetooth. Si el equipo tiene uno, revisa que el servicio esté activo: systemctl enable --now bluetooth"
            }

            FilaInterruptor {
                visible: ServicioBluetooth.adaptador !== null
                titulo: "Bluetooth"
                subtitulo: ServicioBluetooth.bloqueado ? "La radio está bloqueada (modo avión o interruptor del equipo)"
                         : ServicioBluetooth.adaptador ? "Nombre del equipo: " + ServicioBluetooth.adaptador.name : ""
                activo: ServicioBluetooth.encendido
                onAlternado: ServicioBluetooth.energia(!ServicioBluetooth.encendido)
            }

            FilaInterruptor {
                visible: ServicioBluetooth.encendido
                titulo: "Visible para otros dispositivos"
                subtitulo: "Para emparejar desde un teléfono. Se apaga al cerrar Ajustes."
                activo: ServicioBluetooth.adaptador !== null && ServicioBluetooth.adaptador.discoverable
                onAlternado: ServicioBluetooth.hacerVisible(!ServicioBluetooth.adaptador.discoverable)
            }
        }
    }

    Column {
        visible: ServicioBluetooth.encendido
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Mis dispositivos" }

        Grupo {
            Repeater {
                model: ServicioBluetooth.conocidos
                delegate: FilaBluetooth {
                    required property var modelData
                    dispositivo: modelData
                }
            }
            Aviso {
                visible: ServicioBluetooth.conocidos.length === 0
                texto: "Todavía no has emparejado ningún dispositivo."
            }
        }
    }

    Column {
        visible: ServicioBluetooth.encendido
        width: parent.width
        spacing: 8

        TituloSeccion {
            texto: "Dispositivos cercanos"
            extra: ServicioBluetooth.buscando ? "Buscando…" : ""
        }

        Grupo {
            Repeater {
                model: ServicioBluetooth.cercanos
                delegate: FilaBluetooth {
                    required property var modelData
                    dispositivo: modelData
                }
            }
            Aviso {
                visible: ServicioBluetooth.cercanos.length === 0
                texto: ServicioBluetooth.buscando
                       ? "Buscando… Pon el dispositivo en modo de emparejamiento."
                       : "No hay dispositivos nuevos cerca."
            }
            BotonTexto {
                visible: !ServicioBluetooth.buscando
                icono: "󰑐"
                texto: "Buscar de nuevo"
                onClic: ServicioBluetooth.buscar(true)
            }
        }
    }
}
