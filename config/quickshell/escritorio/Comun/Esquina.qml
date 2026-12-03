// Curva cóncava de unión: rellena una esquina del cuadro y deja el hueco
// redondo en la opuesta.  lado: 0 arriba-izq · 1 arriba-der · 2 abajo-der · 3 abajo-izq
import QtQuick
import QtQuick.Shapes

Item {
    id: esquina
    property int lado: 0
    property real radio: Tema.radioUnion
    property color tono: Tema.marco

    width: radio
    height: radio
    visible: radio > 0.5

    Shape {
        anchors.fill: parent
        rotation: esquina.lado * 90
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: esquina.tono
            strokeWidth: -1
            startX: 0; startY: 0
            PathLine { x: esquina.radio; y: 0 }
            PathArc {
                x: 0; y: esquina.radio
                radiusX: esquina.radio; radiusY: esquina.radio
                direction: PathArc.Counterclockwise
            }
            PathLine { x: 0; y: 0 }
        }
    }
}
