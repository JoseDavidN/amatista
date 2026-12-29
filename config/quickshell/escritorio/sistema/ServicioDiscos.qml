// ==========================================================
// Discos y memorias del equipo (udisks2)
//
// Lee todo de udisks2 por D-Bus (busctl) y se actualiza con sus señales
// (gdbus monitor). Las marcas de udisks deciden qué es qué, igual que
// hacía udiskie: HintSystem (disco del equipo), HintIgnore (no mostrar),
// HintAuto (montar solo al conectarla). El espacio usado sale de df.
// Las acciones las hace amatista-discos (avisos y errores en español).
//
// unidades: [{ ruta, nombre, detalle, bus, externa, expulsable, dispositivo,
//              tamano, volumenes: [volumen] }]
// volumen:  { ruta, dispositivo, nombre, tipo, tamano, montajes: [],
//             cifrado, sistema, auto, usado, libre }
// ==========================================================
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: discos

    property var unidades: []
    readonly property var externas: unidades.filter(u => u.externa)
    readonly property var internas: unidades.filter(u => !u.externa)
    // Volúmenes de memorias y discos externos que están abiertos (para la barra)
    readonly property var abiertos: {
        const r = [];
        for (const u of externas)
            for (const v of u.volumenes)
                if (v.montajes.length > 0) r.push(v);
        return r;
    }

    // Se avisa cada vez que hay datos nuevos (lo usa el montaje automático)
    signal actualizado()

    // ---------- Acciones ----------
    function montar(v, avisar) {
        const orden = ["amatista-discos", "montar", v.dispositivo, v.nombre];
        if (avisar) orden.push("--avisar");
        Quickshell.execDetached(orden);
    }
    function desmontar(v) {
        Quickshell.execDetached(["amatista-discos", "desmontar", v.dispositivo, v.nombre]);
    }
    function expulsar(u) {
        Quickshell.execDetached(["amatista-discos", "expulsar", u.dispositivo, u.nombre]);
    }
    function abrir(v) {
        if (v.montajes.length > 0) Quickshell.execDetached(["xdg-open", v.montajes[0]]);
    }

    function leer() { espera.restart(); }

    // ---------- Formato ----------
    function tamano(bytes) {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let n = Number(bytes) || 0, i = 0;
        while (n >= 1000 && i < u.length - 1) { n /= 1000; i++; }
        return (n >= 100 || i === 0 ? Math.round(n) : n.toFixed(1).replace(".", ",")) + " " + u[i];
    }

    function nombreBus(bus) {
        return ({ usb: "USB", sdio: "Tarjeta SD", ieee1394: "FireWire" })[bus] || "";
    }

    function iconoUnidad(u) {
        if (u.bus === "sdio" || u.bus === "mmc") return "󰟜";
        if (u.bus === "usb") return "󰕓";
        return "󰋊";
    }

    // ---------- Lectura ----------
    function texto(ay) {            // ay de D-Bus (bytes con \0 final) a texto
        if (!ay) return "";
        let s = "";
        for (const b of ay) { if (b === 0) break; s += String.fromCharCode(b); }
        try { return decodeURIComponent(escape(s)); } catch (e) { return s; }
    }

    function procesar(json, usos) {
        let objetos = {};
        try { objetos = JSON.parse(json).data[0]; } catch (e) { return; }
        const v = (i, k) => (i && i[k]) ? i[k].data : undefined;

        const porUnidad = {};
        const datosUnidad = {};
        const discoDe = {};          // unidad -> dispositivo del disco completo

        for (const ruta in objetos) {
            const o = objetos[ruta];
            const d = o["org.freedesktop.UDisks2.Drive"];
            if (d) {
                datosUnidad[ruta] = {
                    nombre: [v(d, "Vendor"), v(d, "Model")].filter(x => x).join(" ").trim(),
                    bus: String(v(d, "ConnectionBus") || ""),
                    extraible: v(d, "Removable") || v(d, "MediaRemovable"),
                    expulsable: v(d, "Ejectable") || v(d, "CanPowerOff"),
                    tamano: v(d, "Size") || 0
                };
                continue;
            }
            const b = o["org.freedesktop.UDisks2.Block"];
            if (!b || v(b, "HintIgnore")) continue;
            const dispositivo = texto(v(b, "PreferredDevice")) || texto(v(b, "Device"));
            if (dispositivo.includes("zram")) continue;
            const loop = o["org.freedesktop.UDisks2.Loop"];
            const unidad = v(b, "Drive") !== "/" ? v(b, "Drive") : (loop ? ruta : "");
            if (!unidad) continue;
            if (!o["org.freedesktop.UDisks2.Partition"]) discoDe[unidad] = dispositivo;

            const fs = o["org.freedesktop.UDisks2.Filesystem"];
            const tipo = String(v(b, "IdType") || "");
            const cifrado = tipo === "crypto_LUKS";
            if (!fs && !cifrado) continue;

            const montajes = fs ? (v(fs, "MountPoints") || []).map(texto).sort((a, c) => a.length - c.length) : [];
            const uso = montajes.length > 0 ? usos[montajes[0]] : undefined;
            const etiqueta = String(v(b, "IdLabel") || "");
            const particion = o["org.freedesktop.UDisks2.Partition"];
            if (!porUnidad[unidad]) porUnidad[unidad] = { loop: !!loop, volumenes: [] };
            porUnidad[unidad].volumenes.push({
                ruta: ruta,
                dispositivo: dispositivo,
                nombre: etiqueta || String(v(particion, "Name") || "") || dispositivo.replace("/dev/", ""),
                tipo: tipo,
                tamano: v(b, "Size") || 0,
                montajes: montajes,
                cifrado: cifrado,
                sistema: !!v(b, "HintSystem"),
                auto: !!v(b, "HintAuto"),
                usado: uso ? uso.usado : 0,
                libre: uso ? uso.libre : 0
            });
        }

        const r = [];
        for (const unidad in porUnidad) {
            const g = porUnidad[unidad];
            const d = datosUnidad[unidad] || { nombre: "", bus: "", extraible: false, expulsable: g.loop, tamano: 0 };
            const externa = g.loop || d.extraible || g.volumenes.some(x => !x.sistema);
            g.volumenes.sort((a, c) => a.dispositivo.localeCompare(c.dispositivo));
            const unico = g.volumenes.length === 1 ? g.volumenes[0].nombre : "";
            r.push({
                ruta: unidad,
                nombre: g.loop ? "Imagen de disco" : (d.nombre || unico || "Disco"),
                bus: d.bus,
                externa: externa,
                expulsable: externa,
                dispositivo: discoDe[unidad] || (g.volumenes[0] ? g.volumenes[0].dispositivo : ""),
                tamano: d.tamano || g.volumenes.reduce((s, x) => s + x.tamano, 0),
                volumenes: g.volumenes
            });
        }
        r.sort((a, c) => (a.externa === c.externa ? a.dispositivo.localeCompare(c.dispositivo) : (a.externa ? -1 : 1)));
        unidades = r;
        actualizado();
    }

    // df: espacio usado y libre de cada punto de montaje
    function procesarUsos(salida) {
        const r = {};
        for (const linea of salida.split("\n").slice(1)) {
            const c = linea.trim().split(/\s+/);
            if (c.length < 4) continue;
            r[c.slice(3).join(" ")] = { usado: Number(c[1]), libre: Number(c[2]) };
        }
        return r;
    }

    property var usos: ({})

    Process {
        id: lectura
        command: ["sh", "-c",
            "timeout 5 df -B1 --output=size,used,avail,target 2>/dev/null; echo '@@'; " +
            "busctl --system --json=short call org.freedesktop.UDisks2 /org/freedesktop/UDisks2 " +
            "org.freedesktop.DBus.ObjectManager GetManagedObjects"]
        stdout: StdioCollector {
            onStreamFinished: {
                const partes = this.text.split("\n@@\n");
                if (partes.length < 2) return;
                discos.procesar(partes[1], discos.procesarUsos(partes[0]));
            }
        }
    }

    // Cualquier cambio en udisks2 (conectar, montar, expulsar...)
    Process {
        id: monitor
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.UDisks2"]
        stdout: SplitParser {
            onRead: linea => { if (linea.startsWith("/")) espera.restart(); }
        }
        // Si udisks2 se reinicia, el monitor termina: se vuelve a lanzar
        onRunningChanged: if (!running) reinicio.restart()
    }
    Timer { id: reinicio; interval: 5000; onTriggered: monitor.running = true }

    // Junta las señales seguidas (una memoria trae varias) en una sola lectura
    Timer {
        id: espera
        interval: 400
        onTriggered: if (!lectura.running) lectura.running = true
    }

    // El espacio libre cambia sin señales de udisks: se relee cada minuto si hay algo abierto
    Timer {
        interval: 60000
        repeat: true
        running: discos.abiertos.length > 0
        onTriggered: discos.leer()
    }

    Component.onCompleted: lectura.running = true
}
