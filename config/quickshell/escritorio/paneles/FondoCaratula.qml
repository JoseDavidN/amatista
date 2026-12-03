// ==========================================================
// Carátula como fondo: difuminada, translúcida y desvanecida
// hacia el color de la superficie para que el texto se lea.
// La imagen no cambia entre fotogramas, así que el desenfoque
// solo se calcula al cambiar de canción.
// ==========================================================
import QtQuick
import QtQuick.Effects
import qs.Comun

Item {
    id: fondo

    property string caratula: ""
    property real radio: 16
    property color tono: Tema.fondo       // color hacia el que se desvanece
    property real intensidad: 0.6         // opacidad de la imagen
    property real desenfoque: 0.4
    property real veloArriba: 0.2         // velo del tono, arriba y abajo
    property real veloMedio: (veloArriba + veloAbajo) / 2
    property real veloAbajo: 0.75

    readonly property bool lista: imagen.status === Image.Ready && caratula !== ""

    opacity: lista ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    Image {
        id: imagen
        anchors.fill: parent
        source: fondo.caratula
        sourceSize.width: 480
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
        visible: false
    }

    Rectangle {
        id: mascara
        anchors.fill: parent
        radius: fondo.radio
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: parent
        source: imagen
        opacity: fondo.intensidad
        autoPaddingEnabled: false
        blurEnabled: true
        blur: fondo.desenfoque
        blurMax: 32
        maskEnabled: true
        maskSource: mascara
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }

    Rectangle {
        anchors.fill: parent
        radius: fondo.radio
        gradient: Gradient {
            GradientStop { position: 0; color: Tema.conAlfa(fondo.tono, fondo.veloArriba) }
            GradientStop { position: 0.35; color: Tema.conAlfa(fondo.tono, fondo.veloMedio) }
            GradientStop { position: 1; color: Tema.conAlfa(fondo.tono, fondo.veloAbajo) }
        }
    }
}
