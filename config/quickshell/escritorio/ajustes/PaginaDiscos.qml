// ==========================================================
// Ajustes > Discos (reemplaza a udiskie)
// - Memorias USB, tarjetas y discos externos: abrir, montar, desmontar,
//   expulsar y espacio libre. Se abren solos al conectarlos
//   (sistema/Automontaje.qml).
// - Discos del equipo: espacio libre y dónde están montados.
// ==========================================================
import QtQuick
import qs.Comun
import qs.paneles
import qs.sistema

Column {
    id: pagina

    spacing: 22

    Component.onCompleted: ServicioDiscos.leer()

    Column {
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Memorias y discos externos"; extra: "Se abren solos al conectarlos" }

        Grupo {
            espacio: 18

            Repeater {
                model: ServicioDiscos.externas
                delegate: FilaUnidad {
                    required property var modelData
                    unidad: modelData
                }
            }

            Aviso {
                visible: ServicioDiscos.externas.length === 0
                texto: "No hay memorias ni discos externos conectados."
            }
        }
    }

    Column {
        visible: ServicioDiscos.internas.length > 0
        width: parent.width
        spacing: 8

        TituloSeccion { texto: "Discos del equipo" }

        Grupo {
            espacio: 18

            Repeater {
                model: ServicioDiscos.internas
                delegate: FilaUnidad {
                    required property var modelData
                    unidad: modelData
                }
            }
        }
    }
}
