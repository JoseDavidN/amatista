// ==========================================================
// Ajustes > Audio (reemplaza a pavucontrol)
// - Salidas y micrófonos: elegir el predeterminado, volumen, silencio,
//   nivel en vivo del micrófono
// - Apps que suenan o graban: volumen y a qué dispositivo van
// - Tarjetas de sonido: perfil (analógico, HDMI, Bluetooth de alta calidad...)
// ==========================================================
import QtQuick
import qs.Comun
import qs.paneles

Column {
    id: pagina

    readonly property var a: ServicioAudio

    spacing: 22

    Component.onCompleted: {
        ServicioAudio.vigilando = true;
        ServicioAudio.leerTarjetas();
    }
    Component.onDestruction: ServicioAudio.vigilando = false

    // ---------- Salida ----------
    Column {
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Salida"; extra: pagina.a.salidas.length > 1 ? "Elige dónde suena todo" : "" }

        Grupo {
            Repeater {
                model: pagina.a.salidas
                delegate: FilaDispositivo {
                    required property var modelData
                    nodo: modelData
                }
            }

            Aviso {
                visible: pagina.a.salidas.length === 0
                texto: "No hay ninguna salida de audio."
            }
        }
    }

    // ---------- Entrada ----------
    Column {
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Micrófono"; extra: "Habla para ver el nivel" }

        Grupo {
            Repeater {
                model: pagina.a.entradas
                delegate: FilaDispositivo {
                    required property var modelData
                    nodo: modelData
                    conMedidor: true
                }
            }

            Aviso {
                visible: pagina.a.entradas.length === 0
                texto: "No hay ningún micrófono conectado."
            }
        }
    }

    // ---------- Apps ----------
    Column {
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Aplicaciones que suenan" }

        Grupo {
            espacio: 18

            Repeater {
                model: pagina.a.reproduccion
                delegate: FilaApp {
                    required property var modelData
                    nodo: modelData
                }
            }

            Aviso {
                visible: pagina.a.reproduccion.length === 0
                texto: "Ninguna aplicación está sonando."
            }
        }
    }

    Column {
        visible: pagina.a.grabacion.length > 0
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Aplicaciones que usan el micrófono" }

        Grupo {
            espacio: 18

            Repeater {
                model: pagina.a.grabacion
                delegate: FilaApp {
                    required property var modelData
                    nodo: modelData
                }
            }
        }
    }

    // ---------- Tarjetas ----------
    Column {
        visible: pagina.a.tarjetas.length > 0
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Tarjetas de sonido"; extra: "Qué salidas y entradas se activan" }

        Grupo {
            espacio: 6

            Repeater {
                model: pagina.a.tarjetas
                delegate: FilaTarjeta {
                    required property var modelData
                    tarjeta: modelData
                }
            }
        }
    }
}
