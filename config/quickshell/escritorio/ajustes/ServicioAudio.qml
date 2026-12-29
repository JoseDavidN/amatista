// ==========================================================
// Estado y acciones de audio para la página de ajustes
//
// Dispositivos, volumen y silencio salen del módulo nativo de PipeWire.
// Mover una app de salida y los perfiles de las tarjetas usan pactl
// (viene con pipewire-pulse): PipeWire no los expone a Quickshell.
// El índice de PulseAudio de un flujo es su "object.serial".
// ==========================================================
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: audio

    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource

    function filtrar(condicion) {
        const r = [];
        const lista = Pipewire.nodes.values;
        for (let i = 0; i < lista.length; i++) {
            const n = lista[i];
            if (n && n.audio && condicion(n)) r.push(n);
        }
        return r;
    }

    // Medidores de nivel (stream.monitor, como el de esta misma página) y el
    // visualizador de música: no son apps que suenen o graben
    function esPropio(n) {
        const p = n.properties || {};
        return String(p["stream.monitor"]) === "true"
            || /cava/i.test(String(p["application.name"] || "") + " " + String(n.name || ""));
    }

    readonly property var salidas: filtrar(n => n.isSink && !n.isStream)
    readonly property var entradas: filtrar(n => !n.isSink && !n.isStream)
    readonly property var reproduccion: filtrar(n => n.isStream && n.isSink && !esPropio(n))
    readonly property var grabacion: filtrar(n => n.isStream && !n.isSink && !esPropio(n))

    // PipeWire solo entrega volumen y propiedades de los nodos que se rastrean.
    // Se rastrean TODOS los de audio, sin filtrar: si la lista dependiera de las
    // propiedades (que llegan al rastrear), se rastrearía y soltaría el mismo
    // nodo sin fin, y Quickshell se cae.
    readonly property var nodos: filtrar(() => true)
    PwObjectTracker {
        objects: audio.nodos
    }

    // ---------- Nombres e iconos ----------
    function nombreNodo(n) {
        return n ? String(n.description || n.nickname || n.name || "Dispositivo") : "";
    }

    function nombreApp(n) {
        const p = n.properties || {};
        return String(p["application.name"] || n.description || n.name || "Aplicación");
    }

    // Lo que suena o graba (título de la canción, de la pestaña...). Los nombres
    // genéricos que ponen algunas apps ("Playback") no dicen nada: no se muestran
    function detalleApp(n) {
        const p = n.properties || {};
        const m = String(p["media.name"] || "");
        if (m === nombreApp(n) || /^(playback|playstream|audio ?stream|output|capture|record(ing)?)$/i.test(m)) return "";
        return m;
    }

    // Nombre sin lo que repiten todos los de la lista ("Audio Interno Estéreo
    // analógico" y "Audio Interno HDMI" quedan "Estéreo analógico" y "HDMI")
    function nombreCorto(n, lista) {
        const nombre = nombreNodo(n);
        if (!lista || lista.length < 2) return nombre;
        const palabras = lista.map(x => nombreNodo(x).split(" "));
        let comunes = 0;
        while (palabras.every(w => w.length > comunes + 1 && w[comunes] === palabras[0][comunes])) comunes++;
        return comunes > 0 ? nombre.split(" ").slice(comunes).join(" ") : nombre;
    }

    function iconoDispositivo(n) {
        if (!n) return "󰓃";
        const t = (String(n.name) + " " + String(n.description)).toLowerCase();
        if (!n.isSink) return t.includes("bluez") || t.includes("headset") ? "󰋎" : "󰍬";
        if (t.includes("headphone") || t.includes("headset") || t.includes("bluez") || t.includes("auricular")) return "󰋋";
        if (t.includes("hdmi") || t.includes("displayport")) return "󰔂";
        return "󰓃";
    }

    // Ruta del icono de la app, o "" si no tiene (se muestra un glifo)
    function iconoApp(n) {
        const p = n.properties || {};
        const nombres = [p["application.icon-name"], p["application.id"],
                         p["application.process.binary"], p["application.name"]];
        for (const nombre of nombres) {
            if (!nombre) continue;
            const ruta = Quickshell.iconPath(String(nombre), true);
            if (ruta !== "") return ruta;
            const e = DesktopEntries.heuristicLookup(String(nombre));
            if (e && e.icon) {
                const r = Quickshell.iconPath(e.icon, true);
                if (r !== "") return r;
            }
        }
        return "";
    }

    // ---------- Dispositivos ----------
    function esPredeterminado(n) {
        return n !== null && n === (n.isSink ? salida : entrada);
    }

    function predeterminar(n) {
        if (n.isSink) Pipewire.preferredDefaultAudioSink = n;
        else Pipewire.preferredDefaultAudioSource = n;
    }

    // Dispositivo al que está unido un flujo (null si aún no suena)
    function destinoDe(flujo) {
        const grupos = Pipewire.linkGroups.values;
        for (let i = 0; i < grupos.length; i++) {
            const g = grupos[i];
            if (!g || !g.source || !g.target) continue;
            if (flujo.isSink && g.source === flujo && !g.target.isStream) return g.target;
            if (!flujo.isSink && g.target === flujo && !g.source.isStream) return g.source;
        }
        return null;
    }

    function mover(flujo, dispositivo) {
        const serial = String((flujo.properties || {})["object.serial"] || "");
        if (serial === "" || !dispositivo) return;
        Quickshell.execDetached(["pactl", flujo.isSink ? "move-sink-input" : "move-source-output",
                                 serial, String(dispositivo.name)]);
    }

    // ---------- Tarjetas de sonido y sus perfiles ----------
    // [{ nombre, descripcion, activo, perfiles: [{ clave, descripcion }] }]
    property var tarjetas: []
    // La página lo enciende mientras está abierta: escucha cambios de tarjetas
    property bool vigilando: false

    function leerTarjetas() {
        if (!lectura.running) lectura.running = true;
    }

    function usarPerfil(tarjeta, clave) {
        Quickshell.execDetached(["pactl", "set-card-profile", tarjeta, clave]);
        espera.restart();
    }

    function procesarTarjetas(json) {
        let lista = [];
        try { lista = JSON.parse(json); } catch (e) { return; }
        const r = [];
        for (const c of lista) {
            const perfiles = [];
            for (const clave in (c.profiles || {})) {
                const p = c.profiles[clave];
                if (p.available === false && clave !== c.active_profile) continue;
                perfiles.push({ clave: clave, descripcion: String(p.description || clave),
                                prioridad: Number(p.priority || 0) });
            }
            // El más recomendado primero; "Apagado" al final
            perfiles.sort((a, b) => (a.clave === "off") - (b.clave === "off") || b.prioridad - a.prioridad);
            const props = c.properties || {};
            r.push({
                nombre: String(c.name),
                descripcion: String(props["device.description"] || c.name),
                bluetooth: String(c.name).startsWith("bluez"),
                activo: String(c.active_profile || ""),
                perfiles: perfiles
            });
        }
        tarjetas = r;
    }

    Process {
        id: lectura
        command: ["pactl", "-f", "json", "list", "cards"]
        stdout: StdioCollector {
            onStreamFinished: audio.procesarTarjetas(this.text)
        }
    }

    // Cambios de tarjetas (otro programa, o un dispositivo Bluetooth que llega)
    Process {
        running: audio.vigilando
        command: ["pactl", "subscribe"]
        stdout: SplitParser {
            onRead: linea => { if (linea.includes(" card ")) espera.restart(); }
        }
    }

    // Junta varios avisos seguidos en una sola lectura
    Timer {
        id: espera
        interval: 300
        onTriggered: audio.leerTarjetas()
    }
}
