// ==========================================================
// Sección de la barra que cuelga del marco de la pantalla
// lado: -1 izquierda (pegada a la esquina) · 0 centro · 1 derecha
// ==========================================================
import QtQuick
import qs.Comun

Item {
    id: capsula

    property int lado: 0
    readonly property bool esCapsula: true   // la buscan los paneles para unirse a ella
    default property alias contenido: fila.data

    readonly property int relleno: 14
    // Entero: con decimales se ve una línea en las uniones
    width: Math.ceil(fila.implicitWidth) + relleno * 2 + (lado === 0 ? 0 : Tema.grosorMarco)
    height: Tema.barraAlto
    Behavior on width { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        color: Tema.marco
        bottomLeftRadius: capsula.lado < 0 ? 0 : Tema.radioCapsula
        bottomRightRadius: capsula.lado > 0 ? 0 : Tema.radioCapsula
    }

    // Uniones con el borde de arriba
    Esquina { visible: capsula.lado >= 0; lado: 1; x: -radio; y: Tema.grosorMarco }
    Esquina { visible: capsula.lado <= 0; lado: 0; x: capsula.width; y: Tema.grosorMarco }
    // Unión con el borde lateral
    Esquina { visible: capsula.lado < 0; lado: 0; x: Tema.grosorMarco; y: capsula.height }
    Esquina { visible: capsula.lado > 0; lado: 1; x: capsula.width - Tema.grosorMarco - radio; y: capsula.height }

    Row {
        id: fila
        y: Math.round((capsula.height - height) / 2) + 1
        x: capsula.lado < 0 ? Tema.grosorMarco + capsula.relleno
         : capsula.lado > 0 ? capsula.width - Tema.grosorMarco - capsula.relleno - width
         : (capsula.width - width) / 2
        spacing: Tema.barraEspacio
    }
}
