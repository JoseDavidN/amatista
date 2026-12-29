// ==========================================================
// Red (estado de NetworkManager con nmcli cada 5 s)
// Icono de la conexión y latencia a Internet (ping cada 10 s)
// Avisa si hay conexión pero no Internet, o si falta un portal cautivo
// Con una VPN activa (Tailscale, WireGuard...) se agrega un escudo
// La IP, la señal, el router y las VPN van en el tooltip
// Clic: panel de red · Derecho: Ajustes > Red
// ==========================================================
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Comun
import qs.paneles

Pildora {
    id: mod

    property string tipo: "ninguna"   // "wifi", "cable" o "ninguna"
    property int senal: 0
    // En pantallas angostas solo los iconos; la latencia va en el tooltip
    property bool compacta: false
    property string ip: ""
    property string interfaz: ""
    property var vpns: []             // nombres de las VPN activas
    property real latencia: -1        // ms hasta Internet; -1 sin medir
    property real router: -1          // ms hasta el router
    property string estado: ""        // "", "ok", "sinping", "portal" o "sin"
    property int fallos: 0

    function nombreVpn(n) {
        return /^tailscale/.test(n) ? "Tailscale" : /^zt/.test(n) ? "ZeroTier" : /^wt\d/.test(n) ? "NetBird"
             : n === "CloudflareWARP" ? "Cloudflare WARP" : n === "nordlynx" ? "NordVPN" : /^proton/.test(n) ? "Proton VPN"
             : /^wg/.test(n) ? "WireGuard" : n;
    }

    // nmcli separa con ":" y escapa los ":" de los valores como "\\:"
    function campos(linea) {
        const r = [];
        let actual = "";
        for (let i = 0; i < linea.length; i++) {
            const ch = linea[i];
            if (ch === "\\" && i + 1 < linea.length) { actual += linea[i + 1]; i++; }
            else if (ch === ":") { r.push(actual); actual = ""; }
            else actual += ch;
        }
        r.push(actual);
        return r;
    }

    function procesar(salida) {
        const partes = salida.split("---");

        // 1) Dispositivos: DEVICE:TYPE:STATE
        let t = "ninguna", activa = "";
        const tuneles = [];
        for (const linea of (partes[0] || "").trim().split("\n")) {
            const c = campos(linea);
            if (c.length < 3 || !c[2].startsWith("connected")) continue;
            if (c[1] === "wifi") { t = "wifi"; activa = c[0]; }
            else if (c[1] === "ethernet" && t === "ninguna") { t = "cable"; activa = c[0]; }
            else if (c[1] === "wireguard") tuneles.push(c[0]);
        }

        // 2) Senal de la red Wi-Fi en uso: IN-USE:SIGNAL
        let s = 0;
        for (const linea of (partes[1] || "").trim().split("\n")) {
            const c = campos(linea);
            if (c.length >= 2 && c[0] === "*") s = parseInt(c[1]) || 0;
        }

        // 3) IP de la interfaz activa (salida de "ip -4 -o addr show")
        let direccion = "";
        for (const linea of (partes[2] || "").trim().split("\n")) {
            const c = linea.trim().split(/\s+/);
            if (c.length < 4 || c[2] !== "inet") continue;
            if (c[1] === activa) direccion = c[3].split("/")[0];
            // Una VPN con dirección está activa
            if (/^(tailscale|tun|tap|wg|ppp|zt|wt\d|nordlynx|proton|CloudflareWARP)/.test(c[1]) && tuneles.indexOf(c[1]) < 0)
                tuneles.push(c[1]);
        }

        tipo = t;
        senal = s;
        ip = direccion;
        if (interfaz !== activa) {
            interfaz = activa;
            latencia = router = -1;
            estado = "";
            fallos = 0;
            medir();
        }
        const nombres = tuneles.map(nombreVpn);
        if (nombres.join() !== vpns.join()) vpns = nombres;
    }

    function refrescar() {
        if (!consulta.running) consulta.running = true;
    }

    Process {
        id: consulta
        command: ["sh", "-c", "nmcli -t -f DEVICE,TYPE,STATE device; echo ---; nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no; echo ---; ip -4 -o addr show"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: mod.procesar(this.text)
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: mod.refrescar()
    }

    function medir() {
        if (interfaz !== "" && !medicion.running) medicion.running = true;
    }

    function procesarMedicion(salida) {
        if (interfaz === "") return;
        const [internet, puerta] = salida.split("---");
        const ms = t => { const m = /time[=<]([\d.]+)/.exec(t || ""); return m ? Number(m[1]) : -1; };
        const l = ms(internet);
        router = ms(puerta);
        if (l >= 0) {
            fallos = 0;
            latencia = l;
            estado = "ok";
            return;
        }
        // Un fallo suelto no cuenta: se vuelve a medir enseguida
        if (++fallos < 2) { repetir.restart(); return; }
        latencia = -1;
        estado = /\bportal\b/.test(internet) ? "portal" : /\bfull\b/.test(internet) ? "sinping" : "sin";
    }

    // Si el ping no responde, NetworkManager comprueba por HTTP (hay redes que lo bloquean)
    Process {
        id: medicion
        command: ["sh", "-c", "ping -n -c1 -W2 1.1.1.1 || ping -n -c1 -W2 8.8.8.8 || nmcli networking connectivity check; echo ---; g=$(ip -4 route show default | sed -n 's/.* via \\([^ ]*\\).*/\\1/p' | head -n1); [ -n \"$g\" ] && ping -n -c1 -W1 \"$g\""]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: mod.procesarMedicion(this.text)
        }
    }

    Timer { id: repetir; interval: 2000; onTriggered: mod.medir() }

    Timer {
        interval: 10000
        running: mod.interfaz !== ""
        repeat: true
        onTriggered: mod.medir()
    }

    icono: tipo === "wifi" ? "󰖩" : tipo === "cable" ? "󰈀" : ""
    colorIcono: tipo === "ninguna" || estado === "sin" ? Tema.error : Tema.ambar
    readonly property string textoLatencia: latencia < 0 ? "" : latencia < 1 ? "<1 ms" : Math.round(latencia) + " ms"
    texto: compacta ? "" : tipo === "ninguna" ? "sin red"
         : estado === "sin" ? "sin Internet" : estado === "portal" ? "portal" : estado === "sinping" ? "en línea"
         : textoLatencia
    colorTexto: estado === "sin" ? Tema.error : estado === "portal" || latencia >= 150 ? Tema.ambar : Tema.textoBarra
    icono2: vpns.length > 0 ? String.fromCodePoint(0xf0565) : ""
    colorIcono2: Tema.verde
    tooltip: tipo === "ninguna" ? "Sin red"
           : [(tipo === "wifi" ? "Wi-Fi" + (senal > 0 ? " " + senal + "%" : "") : "Cable") + (ip !== "" ? " · " + ip : ""),
              estado === "sin" ? "Conectado, pero sin Internet"
              : estado === "portal" ? "Hay que iniciar sesión en el portal de la red"
              : estado === "sinping" ? "Con Internet (la red bloquea el ping)"
              : textoLatencia !== "" ? "Internet: " + textoLatencia : "",
              router >= 0 ? "Router: " + (router < 1 ? "<1" : Math.round(router)) + " ms" : estado !== "" ? "El router no responde al ping" : "",
              vpns.length > 0 ? "VPN activa: " + vpns.join(", ") : ""].filter(t => t).join("\n")

    PanelRed {
        id: panel
        objetivo: mod
        // Al cerrar el panel, actualizar la pildora
        onAbiertoChanged: if (!abierto) mod.refrescar()
    }

    activa: panel.abierto
    onClicIzquierdo: panel.alternar()
    onClicDerecho: Quickshell.execDetached(["qs", "-c", "escritorio", "ipc", "call", "ajustes", "abrir", "red"])
}
