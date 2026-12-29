// Datos de una red empresarial (802.1X): método, usuario, contraseña,
// identidad anónima y cómo comprobar el certificado del servidor.
// Lo usan FilaWifi (red nueva) y FilaConexion (red guardada, Wi-Fi o cable).
//   valores(): { metodo, interna, usuario, anonima, sistema, dominio }
import QtQuick
import qs.Comun

Column {
    id: form

    property string metodo: "peap"        // peap | ttls
    property string interna: "mschapv2"   // con TTLS: mschapv2 | pap
    property bool sistema: true           // comprobar el certificado con los del sistema
    property alias usuario: campoUsuario.text
    property alias clave: campoClave.text
    property alias anonima: campoAnonima.text
    property alias dominio: campoDominio.text
    property bool claveOpcional: false    // red guardada: vacía = no cambiarla

    signal aceptado()

    function cargar(e) {
        metodo = e && e.metodo === "ttls" ? "ttls" : "peap";
        interna = e && e.interna === "pap" ? "pap" : "mschapv2";
        sistema = e ? e.sistema : true;
        usuario = e ? e.usuario : "";
        anonima = e ? e.anonima : "";
        dominio = e ? e.dominio : "";
        clave = "";
    }
    function valores() {
        return { metodo: metodo, interna: interna, usuario: usuario.trim(), anonima: anonima.trim(),
                 sistema: sistema, dominio: dominio.trim() };
    }
    // Marca lo que falta; true si se puede enviar
    function valido() {
        if (usuario.trim() === "") { campoUsuario.error = true; campoUsuario.enfocar(); return false; }
        if (!claveOpcional && clave === "") { campoClave.error = true; campoClave.enfocar(); return false; }
        return true;
    }
    function enfocar() { campoUsuario.enfocar(); }

    width: parent ? parent.width : 400
    spacing: 8

    component Etiqueta: Text {
        color: Tema.tenue
        font.family: Tema.fuenteBarra
        font.pixelSize: 11
    }

    Etiqueta { text: "Método" }
    Flow {
        width: parent.width
        spacing: 6
        Opcion { texto: "PEAP"; activa: form.metodo === "peap"; onClic: form.metodo = "peap" }
        Opcion { texto: "TTLS"; activa: form.metodo === "ttls"; onClic: form.metodo = "ttls" }
        Item { width: 8; height: 1; visible: form.metodo === "ttls" }
        Opcion { visible: form.metodo === "ttls"; texto: "MSCHAPv2"; activa: form.interna === "mschapv2"; onClic: form.interna = "mschapv2" }
        Opcion { visible: form.metodo === "ttls"; texto: "PAP"; activa: form.interna === "pap"; onClic: form.interna = "pap" }
    }

    Grid {
        width: parent.width
        columns: 2
        columnSpacing: 10
        rowSpacing: 4
        readonly property real anchoCampo: (width - columnSpacing) / 2

        Etiqueta { text: "Usuario" }
        Etiqueta { text: form.claveOpcional ? "Contraseña (vacía para no cambiarla)" : "Contraseña" }
        Campo { id: campoUsuario; width: parent.anchoCampo; ayuda: "usuario@empresa.com"; onAceptado: campoClave.enfocar() }
        Campo { id: campoClave; width: parent.anchoCampo; secreto: true; ayuda: "Contraseña"; onAceptado: form.aceptado() }
    }

    Etiqueta { text: "Identidad anónima (opcional; la que se ve antes de cifrar)" }
    Campo { id: campoAnonima; ayuda: "anonymous@empresa.com" }

    Etiqueta { text: "Certificado del servidor" }
    Flow {
        width: parent.width
        spacing: 6
        Opcion { icono: "󰒃"; texto: "Comprobar con los del sistema"; activa: form.sistema; onClic: form.sistema = true }
        Opcion { icono: "󰒙"; texto: "No comprobar"; activa: !form.sistema; onClic: form.sistema = false }
    }
    Campo {
        id: campoDominio
        visible: form.sistema
        ayuda: "Dominio del servidor, por ejemplo radius.empresa.com (recomendado)"
    }
    Aviso {
        visible: !form.sistema
        texto: "Sin comprobar el certificado, otra red con el mismo nombre podría quedarse con tu contraseña."
        color: Tema.ambar
    }
}
