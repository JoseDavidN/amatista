// Tarjeta que agrupa filas dentro de una página de ajustes
import QtQuick
import qs.Comun

Rectangle {
    id: grupo

    default property alias contenido: columna.data
    property int espacio: 14

    width: parent ? parent.width : 400
    implicitHeight: columna.implicitHeight + 28
    radius: Tema.radio
    color: Tema.pildora
    border.width: 1
    border.color: Tema.borde

    Column {
        id: columna
        x: 14
        y: 14
        width: grupo.width - 28
        spacing: grupo.espacio
    }
}
