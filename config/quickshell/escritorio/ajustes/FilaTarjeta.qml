// Una tarjeta de sonido y su perfil (qué salidas y entradas tiene activas).
// Clic: despliega los perfiles disponibles para elegir otro.
import QtQuick
import qs.Comun
import qs.paneles

Column {
    id: fila

    required property var tarjeta
    property bool desplegada: false

    readonly property var activo: tarjeta.perfiles.find(p => p.clave === tarjeta.activo) || null

    width: parent ? parent.width : 400
    spacing: 4

    FilaLista {
        icono: fila.tarjeta.bluetooth ? "󰂯" : "󰓃"
        colorIcono: fila.tarjeta.bluetooth ? Tema.cian : Tema.verde
        titulo: fila.tarjeta.descripcion
        subtitulo: fila.activo ? fila.activo.descripcion : "Sin perfil"
        detalle: fila.desplegada ? "󰅃" : "󰅀"
        onClic: fila.desplegada = !fila.desplegada
    }

    // Perfiles: se despliegan animando el alto, sin saltos
    Item {
        width: parent.width
        height: fila.desplegada ? perfiles.implicitHeight : 0
        opacity: fila.desplegada ? 1 : 0
        clip: true
        visible: height > 0

        Behavior on height { NumberAnimation { duration: Tema.animCambio; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Tema.animCambio } }

        Column {
            id: perfiles
            x: 22
            width: parent.width - 22
            spacing: 2

            Repeater {
                model: fila.tarjeta.perfiles

                delegate: FilaLista {
                    required property var modelData
                    icono: modelData.clave === "off" ? "󰖁" : ""
                    titulo: modelData.descripcion
                    resaltada: modelData.clave === fila.tarjeta.activo
                    detalle: resaltada ? "󰄬" : ""
                    colorDetalle: Tema.acento
                    onClic: if (!resaltada) ServicioAudio.usarPerfil(fila.tarjeta.nombre, modelData.clave)
                }
            }
        }
    }
}
