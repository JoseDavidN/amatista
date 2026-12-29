// ==========================================================
// Ajustes de Amatista: una ventana con una página por tema
// (reemplaza a las apps GTK de configuración, con el diseño de Amatista)
//
//   Audio    PaginaAudio.qml (en lugar de pavucontrol)
//   Discos   PaginaDiscos.qml (en lugar de udiskie)
//   Bluetooth PaginaBluetooth.qml (en lugar de blueman)
//   Red      PaginaRed.qml (en lugar de nm-connection-editor)
//
// Es una ventana normal de Hyprland (se mueve, se cierra con Super + C);
// solo existe mientras está abierta. Escape también la cierra.
//
//   qs -c escritorio ipc call ajustes abrir audio
//   qs -c escritorio ipc call ajustes alternar audio
//   qs -c escritorio ipc call ajustes alternar ultima   (la última página usada)
//   qs -c escritorio ipc call ajustes cerrar
// ==========================================================
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Comun
import qs.paneles

Scope {
    id: ajustes

    property bool abierto: false
    property string pagina: "audio"

    // Páginas, en el orden de la barra lateral. Una página nueva: su archivo
    // Pagina<Nombre>.qml, una entrada aquí y su Component abajo
    readonly property var paginas: [
        { id: "audio", titulo: "Audio", icono: "󰕾", color: Tema.verde, descripcion: "Salidas, micrófonos y el volumen de cada aplicación" },
        { id: "discos", titulo: "Discos", icono: "󰋊", color: Tema.cian, descripcion: "Memorias USB, discos externos y espacio libre" },
        { id: "bluetooth", titulo: "Bluetooth", icono: "󰂯", color: Tema.cian, descripcion: "Emparejar y conectar audífonos, teclados, ratones y teléfonos" },
        { id: "red", titulo: "Red", icono: "󰖩", color: Tema.ambar, descripcion: "Wi-Fi, cable, redes guardadas, IP y DNS" }
    ]
    readonly property var actual: paginas.find(p => p.id === pagina) || paginas[0]

    function abrir(p) {
        if (p && paginas.some(x => x.id === p)) pagina = p;
        abierto = true;
    }
    function cerrar() { abierto = false; }
    // Una página que no existe ("ultima") abre o cierra la que estaba
    function alternar(p) {
        if (abierto && (p === pagina || !paginas.some(x => x.id === p))) cerrar();
        else abrir(p);
    }

    IpcHandler {
        target: "ajustes"
        function abrir(pagina: string): void { ajustes.abrir(pagina); }
        function alternar(pagina: string): void { ajustes.alternar(pagina); }
        function cerrar(): void { ajustes.cerrar(); }
    }

    Component { id: paginaAudio; PaginaAudio {} }
    Component { id: paginaDiscos; PaginaDiscos {} }
    Component { id: paginaBluetooth; PaginaBluetooth {} }
    Component { id: paginaRed; PaginaRed {} }
    readonly property var componentes: ({ audio: paginaAudio, discos: paginaDiscos, bluetooth: paginaBluetooth, red: paginaRed })

    LazyLoader {
        active: ajustes.abierto

        FloatingWindow {
            id: ventana

            title: "Ajustes de Amatista"
            implicitWidth: 860
            implicitHeight: 660
            minimumSize: Qt.size(600, 420)
            color: Tema.fondo
            visible: true

            // Cerrada por Hyprland (Super + C): queda cerrada
            onVisibleChanged: if (!visible) ajustes.cerrar()

            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: ajustes.cerrar()

                // ---------- Barra lateral ----------
                Rectangle {
                    id: lateral
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    width: 220
                    color: Tema.pildora

                    Column {
                        x: 14
                        y: 20
                        width: parent.width - 28
                        spacing: 4

                        Row {
                            spacing: 10
                            leftPadding: 6
                            bottomPadding: 14

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰒓"
                                color: Tema.acento
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 22
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Ajustes"
                                color: Tema.texto
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 18
                                font.bold: true
                            }
                        }

                        Repeater {
                            model: ajustes.paginas

                            delegate: FilaLista {
                                required property var modelData
                                icono: modelData.icono
                                colorIcono: modelData.color
                                titulo: modelData.titulo
                                resaltada: modelData.id === ajustes.pagina
                                onClic: ajustes.pagina = modelData.id
                            }
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        width: 1
                        height: parent.height
                        color: Tema.borde
                    }
                }

                // ---------- Página ----------
                Flickable {
                    id: desplazable
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: lateral.right
                    anchors.right: parent.right
                    contentHeight: contenido.implicitHeight + 56
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: contenido
                        x: 28
                        y: 28
                        width: Math.min(desplazable.width - 56, 720)
                        spacing: 24

                        Column {
                            width: parent.width
                            spacing: 4

                            Text {
                                text: ajustes.actual.titulo
                                color: Tema.texto
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 22
                                font.bold: true
                            }
                            Text {
                                width: parent.width
                                text: ajustes.actual.descripcion
                                color: Tema.tenue
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }
                        }

                        Loader {
                            id: cargador
                            width: parent.width
                            sourceComponent: ajustes.componentes[ajustes.actual.id]
                            // Al cambiar de página, la nueva entra con un desvanecido
                            onLoaded: { opacity = 0; entrada.restart(); }
                            NumberAnimation { id: entrada; target: cargador; property: "opacity"; to: 1; duration: Tema.animCambio; easing.type: Easing.OutCubic }
                        }
                    }
                }

                // Indicador de desplazamiento (solo si la página no cabe)
                Rectangle {
                    visible: desplazable.contentHeight > desplazable.height
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    y: desplazable.visibleArea.yPosition * desplazable.height
                    width: 4
                    height: desplazable.visibleArea.heightRatio * desplazable.height
                    radius: 2
                    color: Tema.conAlfa(Tema.tenue, desplazable.moving ? 0.7 : 0.35)
                    Behavior on color { ColorAnimation { duration: Tema.animHover } }
                }
            }
        }
    }
}
