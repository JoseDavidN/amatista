// ==========================================================
// Panel desplegable bajo una pildora de la barra (base de todos los paneles)
//
// Es una capa transparente de pantalla completa (igual que el lanzador):
// la tarjeta sale de la cápsula de su pildora y un clic en cualquier otro
// lugar la cierra. Escape tambien la cierra.
// ==========================================================
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Comun

PanelWindow {
    id: panel

    required property Item objetivo
    property int ancho: 380
    property bool abierto: false
    property string titulo: ""
    property string icono: ""
    property color colorIcono: Tema.acento

    // Lo que se declare dentro del panel va al cuerpo
    default property alias contenido: cuerpo.data
    // Elemento opcional a la derecha del titulo (por ejemplo, un interruptor)
    property alias accesorio: zonaAccesorio.data
    // Fondo opcional de la tarjeta, detrás del contenido
    property alias fondo: zonaFondo.data

    signal abrio()
    signal cerro()

    readonly property var ventanaBarra: objetivo.QsWindow.window

    property real posX: 0
    property real posY: 0
    // La píldora en la pantalla: de ahí sale la tarjeta y ahí vuelve
    property rect origen: Qt.rect(0, 0, 40, 40)

    // Cápsula de la barra a la que se une
    readonly property Item capsula: {
        let i = objetivo;
        while (i && i.esCapsula !== true) i = i.parent;
        return i;
    }
    readonly property real capIzq: capsula ? capsula.x : origen.x
    readonly property real capDer: capsula ? capsula.x + capsula.width : origen.x + origen.width

    function medirPildora() {
        const v = ventanaBarra;
        if (!v || !objetivo.visible) return;
        const p = objetivo.mapToItem(v.contentItem, 0, 0);
        origen = Qt.rect(Tema.barraMargenLados + p.x, Tema.barraMargenArriba + p.y, objetivo.width, objetivo.height);
    }

    // Ubica la tarjeta centrada bajo la pildora, sin salirse de la pantalla
    function calcularPosicion() {
        const v = ventanaBarra;
        if (!v) return;
        const p = objetivo.mapToItem(v.contentItem, 0, 0);
        const centro = Tema.barraMargenLados + p.x + objetivo.width / 2;
        const anchoPantalla = v.screen ? v.screen.width : 1920;
        // Cerca del borde de la pantalla se une a él
        const cerca = Tema.grosorMarco + 40;
        let x = Math.round(centro - ancho / 2);
        if (x < cerca) x = 0;
        else if (x + ancho > anchoPantalla - cerca) x = anchoPantalla - ancho;
        // Casi alineado con su cápsula: se alinea del todo
        else if (Math.abs(x - capIzq) < 36) x = Math.round(capIzq);
        else if (Math.abs(x + ancho - capDer) < 36) x = Math.round(capDer - ancho);
        posX = x;
        posY = Tema.barraAlto;
    }

    function abrir() {
        if (ventanaBarra) screen = ventanaBarra.screen;
        calcularPosicion();
        medirPildora();
        abierto = true;
        abrio();
    }

    function cerrar() {
        if (!abierto) return;
        medirPildora();
        abierto = false;
        cerro();
    }

    function alternar() {
        if (abierto) cerrar();
        else abrir();
    }

    // 0 = cerrado, 1 = abierto. La ventana sigue viva hasta que termina la salida
    property real progreso: 0

    NumberAnimation { id: entrada; target: panel; property: "progreso"; to: 1; duration: Tema.animAbrir; easing.type: Easing.OutCubic }
    NumberAnimation { id: salida; target: panel; property: "progreso"; to: 0; duration: Tema.animCerrar; easing.type: Easing.InCubic }

    // Mientras se va, los clics pasan a lo que haya debajo
    Region { id: sinClics }
    mask: abierto ? null : sinClics

    visible: abierto || progreso > 0
    color: "transparent"

    WlrLayershell.namespace: "panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: abierto ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // Se usa Connections (y no onAbiertoChanged) para que los paneles
    // que heredan de este puedan tener sus propios manejadores
    Connections {
        target: panel
        function onAbiertoChanged() {
            if (panel.abierto) {
                salida.stop();
                entrada.restart();
                Qt.callLater(() => marco.forceActiveFocus());
            } else {
                entrada.stop();
                salida.restart();
            }
        }
    }

    // Clic fuera de la tarjeta = cerrar
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: panel.cerrar()
    }

    // ---------- Uniones con la cápsula y con el borde de la pantalla ----------
    // fuera > 0: el panel sobresale de la cápsula por ese lado; < 0: queda por dentro
    readonly property real fueraIzq: capIzq - marco.x
    readonly property real fueraDer: marco.x + marco.width - capDer
    readonly property bool pegadoIzq: marco.x <= Tema.grosorMarco
    readonly property bool pegadoDer: marco.x + marco.width >= width - Tema.grosorMarco
    readonly property int base: Tema.barraAlto

    Item {
        visible: marco.height > 0.5
        // Esquinas redondas de la cápsula: se rellenan donde toca el panel
        // (dos veces, corridas un píxel: así no queda una línea en la curva)
        Esquina { lado: 3; radio: Tema.radioCapsula; x: panel.capIzq; y: panel.base - radio; visible: panel.fueraIzq > -radio }
        Esquina { lado: 3; radio: Tema.radioCapsula; x: panel.capIzq + 1; y: panel.base - radio - 1; visible: panel.fueraIzq > -radio }
        Esquina { lado: 2; radio: Tema.radioCapsula; x: panel.capDer - radio; y: panel.base - radio; visible: panel.fueraDer > -radio }
        Esquina { lado: 2; radio: Tema.radioCapsula; x: panel.capDer - radio - 1; y: panel.base - radio - 1; visible: panel.fueraDer > -radio }
        // Panel más ancho: curva entre el lado de la cápsula y el borde de arriba del panel
        Esquina { lado: 2; radio: Math.max(0, Math.min(Tema.radioUnion, panel.fueraIzq)); x: panel.capIzq - radio; y: panel.base - radio }
        Esquina { lado: 3; radio: Math.max(0, Math.min(Tema.radioUnion, panel.fueraDer)); x: panel.capDer; y: panel.base - radio }
        // Panel más angosto: curva entre el borde de abajo de la cápsula y el lado del panel
        Esquina { lado: 1; radio: Math.max(0, Math.min(Tema.radioUnion, -panel.fueraIzq - Tema.radioCapsula, marco.height)); x: marco.x - radio; y: panel.base }
        Esquina { lado: 0; radio: Math.max(0, Math.min(Tema.radioUnion, -panel.fueraDer - Tema.radioCapsula, marco.height)); x: marco.x + marco.width; y: panel.base }
        // Pegado al lado de la pantalla: curva debajo del panel
        Esquina { lado: 0; visible: panel.pegadoIzq; radio: Math.min(Tema.radioUnion, marco.height); x: Tema.grosorMarco; y: marco.y + marco.height }
        Esquina { lado: 1; visible: panel.pegadoDer; radio: Math.min(Tema.radioUnion, marco.height); x: panel.width - Tema.grosorMarco - radio; y: marco.y + marco.height }
    }

    Rectangle {
        id: marco

        // Sale de la cápsula a la altura de su píldora y crece hasta formar la
        // tarjeta; al cerrar vuelve a ella
        readonly property real t: panel.progreso
        readonly property real altoFinal: columna.implicitHeight + 32
        readonly property real curva: Math.min(16, height / 2)

        x: Tema.entre(panel.origen.x, panel.posX, t)
        y: panel.base - 1   // solapa un píxel: sin línea de unión
        width: Tema.entre(panel.origen.width, panel.ancho, t)
        height: altoFinal * t
        color: Tema.marco
        topLeftRadius: Math.max(0, Math.min(curva, panel.fueraIzq))
        topRightRadius: Math.max(0, Math.min(curva, panel.fueraDer))
        bottomLeftRadius: panel.pegadoIzq ? 0 : curva
        bottomRightRadius: panel.pegadoDer ? 0 : curva
        clip: t < 1
        focus: true

        Keys.onEscapePressed: panel.cerrar()

        // Evita que los clics dentro de la tarjeta la cierren
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Item {
            id: zonaFondo
            opacity: columna.opacity
            anchors.fill: parent
            anchors.margins: 1
        }

        Column {
            id: columna

            // Ancho final desde el principio: el contenido se descubre, no se deforma
            x: (marco.width - width) / 2
            y: 16
            width: panel.ancho - 32
            opacity: Math.max(0, Math.min(1, (marco.t - 0.4) / 0.5))
            spacing: 14

            // Encabezado
            Item {
                width: parent.width
                height: 28

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: panel.icono
                        color: panel.colorIcono
                        font.family: Tema.fuenteBarra
                        font.pixelSize: 18
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: panel.titulo
                        color: Tema.texto
                        font.family: Tema.fuenteBarra
                        font.pixelSize: 16
                        font.bold: true
                    }
                }

                Item {
                    id: zonaAccesorio
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: childrenRect.width
                    height: childrenRect.height
                }
            }

            // Si no cabe en la pantalla, el cuerpo se desplaza
            Flickable {
                id: vista
                width: parent.width
                height: Math.min(cuerpo.implicitHeight, Math.max(200,
                        panel.height - panel.posY - Tema.margenPantalla - 32 - 28 - columna.spacing))
                contentHeight: cuerpo.implicitHeight
                interactive: contentHeight > height + 1
                clip: interactive
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: cuerpo
                    width: vista.width
                    spacing: 10
                }
            }
        }
    }
}
