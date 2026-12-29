// Texto tenue para una sección vacía ("Ninguna aplicación está sonando.")
import QtQuick
import qs.Comun

Text {
    property string texto: ""

    width: parent ? parent.width : 300
    text: texto
    color: Tema.tenue
    font.family: Tema.fuenteBarra
    font.pixelSize: 12
    wrapMode: Text.WordWrap
}
