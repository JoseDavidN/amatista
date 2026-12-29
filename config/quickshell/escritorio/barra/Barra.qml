// ==========================================================
// Barra superior (reemplaza a Waybar)
// Un marco rodea la pantalla y de su lado superior cuelgan tres cápsulas.
// Los paneles salen de su cápsula como una prolongación de ella.
//
//   Izquierda: Arch · workspaces · multimedia
//   Centro:    reloj
//   Derecha:   bandeja · privacidad (microfono / pantalla en uso) · cafe ·
//              actualizaciones · respaldos · memorias USB (los seis solo si hay algo) · grabacion (solo al grabar) · luz nocturna · perfil de energia
//              (solo portatil) · bateria · bluetooth · volumen · red · CPU/RAM ·
//              notificaciones
// ==========================================================
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Comun

Scope {
    id: raiz

    readonly property string home: Quickshell.env("HOME")

    // Una barra por monitor
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: ventana

            required property var modelData
            screen: modelData

            color: "transparent"
            WlrLayershell.namespace: "barra"
            WlrLayershell.layer: WlrLayer.Top

            anchors {
                top: true
                left: true
                right: true
            }

            // Deja sitio bajo la barra para las curvas que unen las cápsulas con los lados
            implicitHeight: Tema.barraAlto + Tema.radioUnion

            // Solo las cápsulas reciben clics
            mask: Region {
                Region { item: izquierda }
                Region { item: centro }
                Region { item: derecha }
            }

            // Pantallas angostas (portátiles pequeños): las píldoras muestran
            // menos texto para que izquierda, reloj y derecha no se monten
            readonly property bool compacta: width < 1366
            exclusionMode: ExclusionMode.Ignore   // el espacio lo reserva MarcoPantalla

            MarcoPantalla { pantalla: ventana.modelData }

            // Borde de arriba, del que cuelgan las cápsulas
            Rectangle { width: parent.width; height: Tema.grosorMarco; color: Tema.marco }

            // ---------- Izquierda ----------
            Capsula {
                id: izquierda
                lado: -1
                anchors.left: parent.left

                Pildora {
                    icono: "󰣇"
                    colorIcono: Tema.cian
                    tamanoIcono: 18
                    // Insignia redonda, para que no se confunda con los workspaces
                    implicitWidth: Tema.altoPildora
                    colorFondo: Tema.conAlfa(Tema.cian, 0.14)
                    colorHover: Tema.conAlfa(Tema.cian, 0.30)
                    border.width: 2
                    border.color: Tema.conAlfa(Tema.cian, encima ? 1 : 0.65)
                    Behavior on border.color { ColorAnimation { duration: Tema.animHover } }
                    onClicIzquierdo: {
                        const p = mapToItem(ventana.contentItem, 0, 0);
                        Quickshell.execDetached(["qs", "-c", "escritorio", "ipc", "call", "lanzador", "desdePildora",
                            Tema.barraMargenLados + p.x, Tema.barraMargenArriba + p.y, width, height].map(v => typeof v === "number" ? String(Math.round(v)) : v));
                    }
                }

                Item { width: 4; height: 1 }
                Workspaces {}
                ModuloMultimedia { compacta: ventana.compacta }
            }

            // ---------- Centro ----------
            Capsula {
                id: centro
                anchors.horizontalCenter: parent.horizontalCenter

                ModuloReloj { compacta: ventana.compacta }
            }

            // ---------- Derecha ----------
            Capsula {
                id: derecha
                lado: 1
                anchors.right: parent.right

                ModuloBandeja {}
                ModuloPrivacidad {}
                ModuloCafe {}
                ModuloActualizaciones {}
                ModuloRespaldos {}
                ModuloDiscos {}
                ModuloGrabacion {}
                ModuloLuzNocturna {}
                ModuloPerfilEnergia {}
                ModuloBateria {}
                ModuloBluetooth {}
                ModuloAudio {}
                ModuloRed { compacta: ventana.compacta }
                ModuloHardware {}
                ModuloNotificaciones {}
            }
        }
    }
}
