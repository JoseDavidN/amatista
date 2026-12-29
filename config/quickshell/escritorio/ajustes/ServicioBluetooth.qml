// ==========================================================
// Bluetooth para Ajustes > Bluetooth (reemplaza a blueman)
//
// Todo con el módulo nativo de Quickshell (BlueZ por D-Bus): encender,
// hacer visible el equipo, buscar, emparejar, conectar y olvidar.
// Solo rfkill (desbloquear la radio) va por línea de comandos.
// Mientras la página está abierta (vigilando) el adaptador busca
// dispositivos cercanos.
// ==========================================================
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: bt

    property bool vigilando: false

    readonly property var adaptador: Bluetooth.defaultAdapter
    readonly property bool bloqueado: adaptador !== null && adaptador.state === BluetoothAdapterState.Blocked
    readonly property bool encendido: adaptador !== null && adaptador.enabled
    readonly property bool buscando: encendido && adaptador.discovering

    // Lo que se pidió y aún no termina, por dirección: "conectando", "emparejando"...
    property var pendientes: ({})
    property var errores: ({})

    readonly property var dispositivos: {
        const r = [];
        for (const d of Bluetooth.devices.values) r.push(d);
        r.sort((a, b) => (b.connected - a.connected) || nombre(a).localeCompare(nombre(b)));
        return r;
    }
    readonly property var conocidos: dispositivos.filter(d => d.paired || d.bonded || d.connected)
    readonly property var cercanos: dispositivos.filter(d => !(d.paired || d.bonded || d.connected) && tieneNombre(d))

    function nombre(d) {
        return String(d.name || d.deviceName || d.address);
    }

    // Los que solo anuncian su dirección no se muestran entre los cercanos
    function tieneNombre(d) {
        const n = String(d.name || d.deviceName || "");
        return n !== "" && !/^([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}$/.test(n);
    }

    function icono(d) {
        const i = String(d.icon || "");
        if (/headset|headphone|audio/.test(i)) return "󰋋";
        if (i.includes("mouse")) return "󰍽";
        if (i.includes("keyboard")) return "󰌌";
        if (/gaming|joystick/.test(i)) return "󰊗";
        if (i.includes("phone")) return "󰄜";
        if (i.includes("computer")) return "󰌢";
        if (i.includes("watch")) return "󰖉";
        return "󰂯";
    }

    function estado(d) {
        const p = pendientes[d.address];
        if (errores[d.address]) return errores[d.address];
        if (d.pairing || p === "emparejando") return "Emparejando…";
        if (d.state === BluetoothDeviceState.Connecting || p === "conectando") return "Conectando…";
        if (d.state === BluetoothDeviceState.Disconnecting) return "Desconectando…";
        if (d.connected) return "Conectado" + (d.batteryAvailable ? "  ·  " + Math.round(d.battery * 100) + " % de batería" : "");
        if (d.paired || d.bonded) return "Emparejado, sin conectar";
        return "Disponible para emparejar";
    }

    function marcar(d, accion) {
        const p = Object.assign({}, pendientes);
        const e = Object.assign({}, errores);
        if (accion) p[d.address] = accion; else delete p[d.address];
        delete e[d.address];
        pendientes = p;
        errores = e;
        if (accion) vencimiento.restart();
    }

    // ---------- Acciones ----------
    function energia(encender) {
        if (!adaptador) return;
        if (encender && bloqueado)
            Quickshell.execDetached(["sh", "-c", "rfkill unblock bluetooth"]);
        adaptador.enabled = encender;
    }
    function hacerVisible(si) { if (adaptador) adaptador.discoverable = si; }
    function buscar(si) { if (encendido) adaptador.discovering = si; }

    function conectar(d) { marcar(d, "conectando"); d.trusted = true; d.connect(); }
    function desconectar(d) { marcar(d, ""); d.disconnect(); }
    function emparejar(d) { marcar(d, "emparejando"); d.pair(); }
    function olvidar(d) { marcar(d, ""); d.forget(); }

    // Al terminar de emparejar: confiar en él (reconecta solo) y conectarlo
    Instantiator {
        model: bt.vigilando ? bt.dispositivos : []
        delegate: Connections {
            required property var modelData
            target: modelData
            function onPairedChanged() {
                if (modelData.paired && bt.pendientes[modelData.address] === "emparejando")
                    bt.conectar(modelData);
            }
            function onConnectedChanged() {
                if (modelData.connected) bt.marcar(modelData, "");
            }
        }
    }

    // Si algo pedido no ocurrió en 25 s, se dice
    Timer {
        id: vencimiento
        interval: 25000
        onTriggered: {
            const e = {};
            for (const dir in bt.pendientes) {
                const d = bt.dispositivos.find(x => x.address === dir);
                if (d && !d.connected)
                    e[dir] = bt.pendientes[dir] === "emparejando"
                        ? "No se pudo emparejar. Ponlo en modo de emparejamiento e inténtalo de nuevo."
                        : "No respondió. Revisa que esté encendido y cerca.";
            }
            bt.pendientes = ({});
            bt.errores = e;
        }
    }

    // Buscar mientras la página está abierta; al cerrarla se deja de buscar
    // y el equipo deja de ser visible
    onVigilandoChanged: {
        if (vigilando) buscar(true);
        else if (adaptador && adaptador.enabled) { adaptador.discovering = false; adaptador.discoverable = false; }
    }
    onEncendidoChanged: if (encendido && vigilando) buscar(true)
}
