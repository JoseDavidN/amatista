// ==========================================================
// Red para Ajustes > Red (reemplaza a nm-connection-editor)
//
// Todo con nmcli: el módulo de red de Quickshell (0.3.2) no muestra las
// conexiones por cable. Solo consulta mientras la página está abierta
// (vigilando), con "nmcli monitor" para enterarse de los cambios.
//
// wifi:      { dispositivo, encendido, hardware } o null si no hay Wi-Fi
// redes:     [{ ssid, senal, seguridad, segura, empresarial, conectada, guardada }]
// cables:    [{ dispositivo, estado, conectado, conexion, uuid, velocidad, mac, ip, puerta, dns, ip6 }]
// guardadas: [{ uuid, nombre, tipo ("wifi" | "cable"), activa, dispositivo }]
// vpns:      [{ uuid, nombre, tipo, activa, complemento, falta, claves }]
// complementos: [{ nombre, servicio, titulo }] complementos de VPN instalados
// archivosVpn: archivos de VPN (.ovpn, .pcf, .conf de WireGuard) en Descargas y Documentos
//
// Amatista no instala complementos de VPN: cada uno instala el de su VPN
// (networkmanager-openvpn, -vpnc, -l2tp...). Se detectan en cada lectura,
// así que basta con instalarlo y volver a abrir la página. WireGuard viene
// con NetworkManager.
//
// Las contraseñas (VPN, 802.1X) van por la entrada estándar de nmcli
// (passwd-file /dev/stdin), nunca como argumento: así no se ven en la
// lista de procesos. NetworkManager las guarda al conectar.
// ==========================================================
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: red

    property bool vigilando: false

    property var wifi: null
    property var redes: []
    property var cables: []
    property var guardadas: []
    property var vpns: []
    property var archivosVpn: []
    property var complementos: []

    // Nombre para mostrar de cada complemento (el resto, con su nombre tal cual)
    readonly property var titulosVpn: ({
        openvpn: "OpenVPN", vpnc: "Cisco IPsec (vpnc)", openconnect: "OpenConnect (AnyConnect, GlobalProtect...)",
        l2tp: "L2TP", pptp: "PPTP", strongswan: "IPsec (strongSwan)", libreswan: "IPsec (Libreswan)",
        fortisslvpn: "Fortinet SSL", sstp: "SSTP", iodine: "iodine", ssh: "SSH"
    })
    function tituloVpn(nombre) { return titulosVpn[nombre] || nombre; }

    // Dónde guarda cada complemento el usuario y la contraseña (vpn.data / vpn.secrets).
    // Los que no están aquí (OpenConnect, por ejemplo) piden sus datos en su propia
    // ventana de acceso o no usan contraseña: se conectan sin campos.
    readonly property var clavesVpn: ({
        openvpn:     { usuario: "username",          secreto: "password",      banderas: "password-flags" },
        vpnc:        { usuario: "Xauth username",    secreto: "Xauth password", banderas: "Xauth password-flags" },
        l2tp:        { usuario: "user",              secreto: "password",      banderas: "password-flags" },
        pptp:        { usuario: "user",              secreto: "password",      banderas: "password-flags" },
        sstp:        { usuario: "user",              secreto: "password",      banderas: "password-flags" },
        fortisslvpn: { usuario: "user",              secreto: "password",      banderas: "password-flags" },
        strongswan:  { usuario: "user",              secreto: "password",      banderas: "password-flags" },
        libreswan:   { usuario: "leftxauthusername", secreto: "xauthpassword", banderas: "xauthpassword-flags" }
    })
    property var datosWifi: null     // datos de IP de la Wi-Fi conectada

    // Acción en curso: { clave: "wifi:<ssid>" | "conexion:<uuid>" | ..., texto }
    property string ocupado: ""
    // Último error por clave, en español
    property var errores: ({})

    signal terminado(string clave, bool bien)

    readonly property var iconosWifi: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"]
    function iconoSenal(s) { return iconosWifi[Math.min(4, Math.floor(s / 20))]; }

    // ---------- Lectura ----------
    // nmcli -t separa con ":" y escapa los ":" de los valores como "\:"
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
    function lineas(t) { return (t || "").split("\n").filter(l => l.trim() !== ""); }

    // Asigna solo si cambió, para no rehacer las listas (ni cerrar lo que el usuario abrió)
    function poner(propiedad, valor) {
        if (JSON.stringify(red[propiedad]) !== JSON.stringify(valor)) red[propiedad] = valor;
    }

    function procesar(salida) {
        const p = salida.split("@@@\n");
        const radio = campos((p[0] || "").trim());

        // Dispositivos
        let dispWifi = "";
        const estadoDe = {};
        for (const l of lineas(p[1])) {
            const c = campos(l);   // DEVICE,TYPE,STATE,CONNECTION,CON-UUID
            estadoDe[c[0]] = { tipo: c[1], estado: c[2], conexion: c[3], uuid: c[4] };
            if (c[1] === "wifi" && !dispWifi) dispWifi = c[0];
        }

        // Detalles (bloques "CLAVE:valor" separados por líneas vacías)
        const detalle = {};
        for (const bloque of (p[4] || "").split("\n\n")) {
            const d = { dns: [], ip: "", ip6: "" };
            for (const l of lineas(bloque)) {
                const i = l.indexOf(":");
                const k = l.slice(0, i), v = l.slice(i + 1);
                if (k === "GENERAL.DEVICE") d.dispositivo = v;
                else if (k === "GENERAL.HWADDR") d.mac = v;
                else if (k === "CAPABILITIES.SPEED") d.velocidad = v.replace("Mb/s", "Mbit/s").replace("unknown", "");
                else if (k.startsWith("IP4.ADDRESS") && !d.ip) d.ip = v;
                else if (k === "IP4.GATEWAY") d.puerta = v;
                else if (k.startsWith("IP4.DNS")) d.dns.push(v);
                else if (k.startsWith("IP6.ADDRESS") && !d.ip6 && !v.startsWith("fe80")) d.ip6 = v;
            }
            if (d.dispositivo) detalle[d.dispositivo] = d;
        }

        // Conexiones guardadas (solo Wi-Fi y cable; las VPN están en el panel de la barra)
        const tipos = { "802-11-wireless": "wifi", "802-3-ethernet": "cable" };
        const guardadasNuevas = [];
        const ssidGuardados = {};
        for (const l of lineas(p[3])) {
            const c = campos(l);   // UUID,TYPE,NAME,ACTIVE,DEVICE
            if (!tipos[c[1]]) continue;
            guardadasNuevas.push({ uuid: c[0], tipo: tipos[c[1]], nombre: c[2], activa: c[3] === "yes", dispositivo: c[4] });
            if (c[1] === "802-11-wireless") ssidGuardados[c[2]] = true;
        }
        // VPN guardadas (Tailscale no: se maneja desde su panel)
        const servicio = {};
        for (const l of lineas(p[5])) { const c = l.split("|"); servicio[c[0]] = c[1] || ""; }
        const instalados = [];
        const porServicio = {};
        for (const l of lineas(p[6])) {
            const c = l.split("|");
            if (!c[0] || porServicio[c[1]]) continue;
            const x = { nombre: c[0], servicio: c[1], titulo: tituloVpn(c[0]) };
            instalados.push(x);
            porServicio[c[1]] = x;
        }
        instalados.sort((a, b) => a.titulo.localeCompare(b.titulo));
        poner("complementos", instalados);
        const vpnsNuevas = [];
        for (const l of lineas(p[3])) {
            const c = campos(l);
            if (c[1] !== "vpn" && c[1] !== "wireguard") continue;
            const sv = servicio[c[0]] || "";
            // El nombre del complemento es lo último del servicio (org.freedesktop.NetworkManager.openvpn)
            const comp = c[1] === "wireguard" ? "wireguard" : sv.split(".").pop();
            vpnsNuevas.push({
                uuid: c[0], nombre: c[2], activa: c[3] === "yes",
                tipo: c[1] === "wireguard" ? "WireGuard" : tituloVpn(comp || "VPN"),
                complemento: comp,
                falta: c[1] === "vpn" && !porServicio[sv],
                claves: c[1] === "vpn" ? (clavesVpn[comp] || null) : null
            });
        }
        vpnsNuevas.sort((a, b) => (b.activa - a.activa) || a.nombre.localeCompare(b.nombre));
        poner("vpns", vpnsNuevas);

        guardadasNuevas.sort((a, b) => (b.activa - a.activa) || a.tipo.localeCompare(b.tipo) || a.nombre.localeCompare(b.nombre));

        // Redes Wi-Fi a la vista: una por nombre, la de mejor señal
        const porSsid = {};
        for (const l of lineas(p[2])) {
            const c = campos(l);   // IN-USE,SIGNAL,SECURITY,SSID
            const ssid = c[3];
            if (!ssid) continue;
            const seguridad = c[2] === "--" ? "" : c[2];
            const r = {
                ssid: ssid,
                senal: parseInt(c[1]) || 0,
                seguridad: seguridad,
                segura: seguridad !== "",
                empresarial: seguridad.includes("802.1X"),
                conectada: c[0] === "*",
                guardada: !!ssidGuardados[ssid]
            };
            const previa = porSsid[ssid];
            if (!previa || r.conectada || (!previa.conectada && r.senal > previa.senal)) porSsid[ssid] = r;
        }
        const redesNuevas = Object.values(porSsid)
            .sort((a, b) => (b.conectada - a.conectada) || (b.guardada - a.guardada) || (b.senal - a.senal));

        const cablesNuevos = [];
        for (const dispositivo in estadoDe) {
            const e = estadoDe[dispositivo];
            if (e.tipo !== "ethernet") continue;
            const d = detalle[dispositivo] || {};
            const conectado = e.estado === "connected";
            cablesNuevos.push({
                dispositivo: dispositivo,
                estado: e.estado,
                conectado: conectado,
                conexion: e.conexion === "--" ? "" : e.conexion,
                uuid: e.uuid === "--" ? "" : e.uuid,
                velocidad: conectado ? (d.velocidad || "") : "",
                mac: d.mac || "",
                ip: conectado ? d.ip : "",
                puerta: conectado ? (d.puerta || "") : "",
                dns: conectado ? d.dns.join(", ") : "",
                ip6: conectado ? d.ip6 : ""
            });
        }
        cablesNuevos.sort((a, b) => a.dispositivo.localeCompare(b.dispositivo));

        poner("wifi", dispWifi ? { dispositivo: dispWifi, hardware: radio[0] !== "missing" && radio[0] !== "disabled", encendido: radio[1] === "enabled" } : null);
        poner("redes", red.wifi && red.wifi.encendido ? redesNuevas : []);
        poner("cables", cablesNuevos);
        poner("guardadas", guardadasNuevas);
        const dw = dispWifi ? detalle[dispWifi] : null;
        poner("datosWifi", dw && estadoDe[dispWifi].estado === "connected"
            ? { ip: dw.ip, puerta: dw.puerta || "", dns: dw.dns.join(", "), mac: dw.mac || "", ip6: dw.ip6 } : null);
    }

    function leer() { espera.restart(); }

    Process {
        id: consulta
        environment: ({ LC_ALL: "C" })
        command: ["sh", "-c",
            "nmcli -t -f WIFI-HW,WIFI radio; echo @@@; " +
            "nmcli -t -f DEVICE,TYPE,STATE,CONNECTION,CON-UUID device; echo @@@; " +
            "nmcli -t -f IN-USE,SIGNAL,SECURITY,SSID device wifi list --rescan no 2>/dev/null; echo @@@; " +
            "nmcli -t -f UUID,TYPE,NAME,ACTIVE,DEVICE connection show; echo @@@; " +
            "nmcli -t -f GENERAL.DEVICE,GENERAL.HWADDR,CAPABILITIES.SPEED,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS device show; echo @@@; " +
            // Qué clase de VPN es cada perfil "vpn" (OpenVPN, ...)
            "for u in $(nmcli -g UUID,TYPE connection show | awk -F: '$2 == \"vpn\" { print $1 }'); do " +
            "echo \"$u|$(nmcli -g vpn.service-type connection show uuid \"$u\")\"; done; echo @@@; " +
            // Complementos de VPN instalados: nombre|servicio
            "for f in /usr/lib/NetworkManager/VPN/*.name /etc/NetworkManager/VPN/*.name; do " +
            "[ -f \"$f\" ] && echo \"$(sed -n 's/^name=//p' \"$f\" | head -n 1)|$(sed -n 's/^service=//p' \"$f\" | head -n 1)\"; done"]
        stdout: StdioCollector { onStreamFinished: red.procesar(this.text) }
    }

    // Cambios de NetworkManager (conectar, desconectar, redes nuevas...)
    Process {
        running: red.vigilando
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: red.leer() }
    }

    Timer {
        id: espera
        interval: 300
        onTriggered: if (!consulta.running) consulta.running = true
    }

    // La lista de redes Wi-Fi se renueva cada 15 s mientras la página está abierta
    Timer {
        interval: 15000
        repeat: true
        triggeredOnStart: true
        running: red.vigilando && red.wifi !== null && red.wifi.encendido
        onTriggered: buscar()
    }

    onVigilandoChanged: if (vigilando) { leer(); buscarArchivos(); }

    // Archivos de VPN a mano para importarlos
    function buscarArchivos() { if (!busquedaArchivos.running) busquedaArchivos.running = true; }
    Process {
        id: busquedaArchivos
        command: ["sh", "-c",
            'for d in "$HOME/Descargas" "$HOME/Downloads" "$HOME/Documentos" "$HOME/Documents"; do ' +
            '[ -d "$d" ] && find "$d" -maxdepth 3 -type f \\( -iname "*.ovpn" -o -iname "*.pcf" -o -iname "*.conf" \\) -size -256k 2>/dev/null; ' +
            'done | while IFS= read -r f; do ' +
            'case $f in *.ovpn|*.OVPN|*.pcf|*.PCF) echo "$f" ;; *) grep -qs "^\\[Interface\\]" "$f" && echo "$f" ;; esac; done | head -n 12']
        stdout: StdioCollector { onStreamFinished: red.poner("archivosVpn", red.lineas(this.text)) }
    }

    // ---------- Acciones ----------
    // Una sola acción a la vez; su resultado llega por "terminado"
    property string claveAccion: ""
    property string ssidAccion: ""
    property bool nuevaAccion: false
    property string entradaAccion: ""   // lo que se le pasa a nmcli por la entrada estándar

    function ejecutar(clave, comando, ssidNuevo, entrada) {
        if (accion.running) return;
        entradaAccion = entrada || "";
        const e = Object.assign({}, errores);
        delete e[clave];
        errores = e;
        claveAccion = clave;
        ssidAccion = ssidNuevo || "";
        nuevaAccion = !!ssidNuevo;
        ocupado = clave;
        accion.command = comando;
        accion.running = true;
    }

    function mensajeError(clave, codigo, texto) {
        if (codigo === 3) return "Se guardó, pero no se pudo reconectar con esos datos.";
        if (clave === "importar") {
            if (codigo === 4) {
                const falta = texto.trim().split(/\s+/)[0];
                return "Para importar este archivo instala el complemento de " + tituloVpn(falta)
                     + " (sudo pacman -S networkmanager-" + falta + ") y vuelve a intentarlo.";
            }
            if (codigo === 5)
                return "No hay complementos de VPN instalados que lean este archivo. Instala el de tu VPN "
                     + "(por ejemplo networkmanager-openvpn) y vuelve a intentarlo.";
            return "Ningún complemento instalado pudo leer el archivo ("
                 + (complementos.map(x => x.titulo).join(", ") || "solo WireGuard") + ").";
        }
        if (/no valid vpn plugin|plugin.*not (found|installed)|failed to find.*plugin|service.*not.*available/i.test(texto))
            return "Falta el complemento de esta VPN. Instálalo (networkmanager-<tipo>) y vuelve a intentarlo.";
        return traducir(texto, clave);
    }

    // Errores de nmcli, en palabras de todos los días
    function traducir(texto, clave) {
        const t = texto.toLowerCase();
        if (/no valid vpn plugin|plugin.*not (found|installed)|failed to find.*plugin/.test(t))
            return "Falta el complemento de esa VPN en el sistema.";
        if (/unknown.*file|failed to import|unsupported/.test(t))
            return "No se pudo leer el archivo: no parece una configuración de OpenVPN ni de WireGuard.";
        if (/secrets were required|psk|password|authentication|802-1x/.test(t))
            return "La contraseña no es correcta.";
        if (/invalid ip address|invalid ipv4 address|invalid ipv4|prefix/.test(t))
            return "La dirección IP no es válida. Escríbela como 192.168.1.20/24.";
        if (/gateway/.test(t)) return "La puerta de enlace no es válida.";
        if (/dns/.test(t)) return "Algún servidor DNS no es válido.";
        if (/no network with ssid/.test(t)) return "No se encontró esa red. Revisa el nombre.";
        if (/timeout|timed out/.test(t)) return "La red no respondió a tiempo.";
        if (/not authorized|permission/.test(t)) return "No tienes permiso para cambiar esta conexión.";
        if (/ip configuration could not be reserved|no carrier|unavailable/.test(t))
            return "No se pudo conectar. Revisa el cable o los datos de IP.";
        return "No se pudo completar: " + texto.trim().replace(/^Error: /, "");
    }

    Process {
        id: accion
        environment: ({ LC_ALL: "C" })
        stderr: StdioCollector { id: salidaError }
        stdout: StdioCollector { id: salidaNormal }
        stdinEnabled: true
        // La contraseña se escribe y la entrada se cierra enseguida
        onStarted: {
            if (red.entradaAccion !== "") accion.write(red.entradaAccion);
            red.entradaAccion = "";
            accion.stdinEnabled = false;
        }
        onExited: codigo => {
            accion.stdinEnabled = true;
            const clave = red.claveAccion;
            red.ocupado = "";
            if (codigo !== 0) {
                // Un perfil nuevo que no conectó se borra, para poder reintentar
                if (red.nuevaAccion && red.ssidAccion !== "")
                    Quickshell.execDetached(["nmcli", "connection", "delete", "id", red.ssidAccion]);
                const e = Object.assign({}, red.errores);
                e[clave] = red.mensajeError(clave, codigo, salidaError.text + " " + salidaNormal.text);
                red.errores = e;
            }
            red.terminado(clave, codigo === 0);
            red.leer();
        }
    }

    function radio(encender) {
        Quickshell.execDetached(["nmcli", "radio", "wifi", encender ? "on" : "off"]);
        leer();
    }
    function buscar() {
        if (wifi) Quickshell.execDetached(["nmcli", "device", "wifi", "rescan"]);
        reLectura.restart();
    }
    Timer { id: reLectura; interval: 4000; onTriggered: red.leer() }

    // Conectar a una red: si es guardada, con su perfil; si no, con la contraseña dada
    function conectarWifi(r, clave) {
        const k = "wifi:" + r.ssid;
        if (r.guardada && !clave) {
            ejecutar(k, ["nmcli", "-w", "30", "connection", "up", "id", r.ssid]);
        } else if (r.guardada) {
            // Contraseña nueva para una red guardada: se borra el perfil viejo antes
            ejecutar(k, ["sh", "-c",
                'nmcli connection delete id "$1" >/dev/null 2>&1; exec nmcli -w 30 device wifi connect "$1" password "$2"',
                "sh", r.ssid, clave], r.ssid);
        } else {
            const c = ["nmcli", "-w", "30", "device", "wifi", "connect", r.ssid];
            if (clave) c.push("password", clave);
            ejecutar(k, c, r.ssid);
        }
    }
    function conectarOculta(ssid, clave) {
        const c = ["nmcli", "-w", "30", "device", "wifi", "connect", ssid, "hidden", "yes"];
        if (clave) c.push("password", clave);
        ejecutar("oculta", c, ssid);
    }
    function desconectarDispositivo(dispositivo) {
        ejecutar("disp:" + dispositivo, ["nmcli", "device", "disconnect", dispositivo]);
    }
    function conectarDispositivo(dispositivo) {
        ejecutar("disp:" + dispositivo, ["nmcli", "-w", "30", "device", "connect", dispositivo]);
    }
    function olvidar(uuid) {
        ejecutar("conexion:" + uuid, ["nmcli", "connection", "delete", "uuid", uuid]);
    }

    // ---------- Editar una conexión guardada ----------
    // Lee sus datos y los entrega en "leida"
    signal leida(string uuid, var datos)

    function leerConexion(uuid) {
        const p = lector.createObject(red, { uuid: uuid });
        p.running = true;
    }

    Component {
        id: lector
        Process {
            id: proc
            property string uuid: ""
            environment: ({ LC_ALL: "C" })
            command: ["nmcli", "-t", "-f",
                "connection.autoconnect,connection.metered,ipv4.method,ipv4.addresses,ipv4.gateway,ipv4.dns,ipv4.ignore-auto-dns," +
                "802-11-wireless-security.key-mgmt,802-1x.eap,802-1x.phase2-auth,802-1x.identity,802-1x.anonymous-identity," +
                "802-1x.system-ca-certs,802-1x.domain-suffix-match,vpn.data",
                "connection", "show", "uuid", uuid]
            stdout: StdioCollector {
                onStreamFinished: {
                    const d = {};
                    for (const l of red.lineas(this.text)) {
                        const i = l.indexOf(":");
                        d[l.slice(0, i)] = l.slice(i + 1);
                    }
                    red.leida(proc.uuid, {
                        auto: d["connection.autoconnect"] === "yes",
                        medida: d["connection.metered"] === "yes",
                        manual: d["ipv4.method"] === "manual",
                        ip: (d["ipv4.addresses"] || "").split(",")[0].trim(),
                        puerta: d["ipv4.gateway"] || "",
                        dns: (d["ipv4.dns"] || "").split(",").map(x => x.trim()).filter(x => x).join(", "),
                        eap: d["802-1x.eap"] ? {
                            metodo: d["802-1x.eap"].split(",")[0],
                            interna: d["802-1x.phase2-auth"] || "mschapv2",
                            usuario: d["802-1x.identity"] || "",
                            anonima: d["802-1x.anonymous-identity"] || "",
                            sistema: d["802-1x.system-ca-certs"] === "yes",
                            dominio: d["802-1x.domain-suffix-match"] || ""
                        } : null,
                        empresarial: d["802-11-wireless-security.key-mgmt"] === "wpa-eap",
                        datosVpn: red.datosVpn(d["vpn.data"] || "")
                    });
                    proc.destroy();
                }
            }
        }
    }

    // Opciones que se aplican al momento (interruptores)
    function cambiar(uuid, opcion, valor) {
        Quickshell.execDetached(["nmcli", "connection", "modify", "uuid", uuid, opcion, valor]);
    }

    // Guarda la IP (y la autenticación 802.1X); si la conexión está en uso o
    // hay una contraseña nueva, la reconecta para aplicarla y guardarla.
    //   eap: null (sin cambios), "quitar", o { metodo, interna, usuario, anonima, sistema, dominio }
    function guardar(c, manual, ip, puerta, dns, eap, clave) {
        const listaDns = dns.split(/[\s,;]+/).filter(x => x).join(",");
        let args;
        if (manual) {
            if (ip !== "" && !ip.includes("/")) ip += "/24";
            args = ["ipv4.method", "manual", "ipv4.addresses", ip, "ipv4.gateway", puerta,
                    "ipv4.dns", listaDns, "ipv4.ignore-auto-dns", "no"];
        } else {
            args = ["ipv4.method", "auto", "ipv4.addresses", "", "ipv4.gateway", "",
                    "ipv4.dns", listaDns, "ipv4.ignore-auto-dns", listaDns !== "" ? "yes" : "no"];
        }
        if (eap && eap !== "quitar") args = args.concat(argumentosEap(eap));
        ejecutar("conexion:" + c.uuid, ["sh", "-c",
            'u=$1; a=$2; q=$3; shift 3; nmcli connection modify uuid "$u" "$@" || exit 1; ' +
            'if [ "$q" = 1 ]; then nmcli connection modify uuid "$u" remove 802-1x || exit 1; fi; ' +
            '[ "$a" = 1 ] || exit 0; nmcli -w 40 connection up uuid "$u" passwd-file /dev/stdin >/dev/null || exit 3',
            "sh", c.uuid, (c.activa || clave) ? "1" : "0", eap === "quitar" ? "1" : "0"].concat(args),
            "", clave ? "802-1x.password:" + clave + "\n" : "");
    }

    // ---------- 802.1X (redes empresariales) ----------
    function argumentosEap(e) {
        return ["802-1x.eap", e.metodo,
                "802-1x.phase2-auth", e.metodo === "peap" ? "mschapv2" : e.interna,
                "802-1x.identity", e.usuario,
                "802-1x.anonymous-identity", e.anonima,
                "802-1x.system-ca-certs", e.sistema ? "yes" : "no",
                "802-1x.domain-suffix-match", e.sistema ? e.dominio : "",
                "802-1x.password-flags", "0"];
    }

    // Una Wi-Fi empresarial nueva: se crea su perfil y se conecta
    function conectarEmpresarial(ssid, eap, clave) {
        ejecutar("wifi:" + ssid, ["sh", "-c",
            's=$1; shift; nmcli connection delete id "$s" >/dev/null 2>&1; ' +
            'nmcli connection add type wifi con-name "$s" ssid "$s" wifi-sec.key-mgmt wpa-eap "$@" >/dev/null || exit 1; ' +
            'exec nmcli -w 40 connection up id "$s" passwd-file /dev/stdin',
            "sh", ssid].concat(argumentosEap(eap)), ssid, "802-1x.password:" + clave + "\n");
    }

    // ---------- VPN ----------
    // vpn.data de nmcli ("clave = valor, clave = valor") a un objeto
    function datosVpn(texto) {
        const r = {};
        for (const par of texto.split(/,\s*(?=[^,=]+ = )/)) {
            const i = par.indexOf(" = ");
            if (i > 0) r[par.slice(0, i).trim()] = par.slice(i + 3).trim();
        }
        return r;
    }

    // Importa un archivo de VPN con el complemento que corresponda:
    //   [Interface] -> WireGuard · .ovpn -> OpenVPN · .pcf -> vpnc ·
    //   otro -> se prueba con cada complemento instalado.
    // Sale con 4 si falta el complemento que el archivo necesita, con 5 si no
    // hay ninguno. Queda sin conectarse sola: se conecta cuando lo pidas.
    function importarVpn(ruta) {
        ejecutar("importar", ["sh", "-c",
            'f=$1; shift; necesita=""; ' +
            'if grep -qs "^\\[Interface\\]" "$f"; then tipos=wireguard; else ' +
            'case $f in *.ovpn|*.OVPN) necesita=openvpn ;; *.pcf|*.PCF) necesita=vpnc ;; esac; ' +
            'if [ -n "$necesita" ]; then tipos=$necesita; ' +
            'case " $* " in *" $necesita "*) ;; *) echo "$necesita" >&2; exit 4 ;; esac; ' +
            'else tipos="$*"; [ -n "$tipos" ] || exit 5; fi; fi; ' +
            'r=""; for t in $tipos; do r=$(nmcli connection import type "$t" file "$f" 2>/dev/null) && break; r=""; done; ' +
            '[ -n "$r" ] || exit 1; ' +
            'u=$(printf "%s" "$r" | grep -oE "[0-9a-f]{8}(-[0-9a-f]+){4}" | head -n 1); ' +
            '[ -n "$u" ] && nmcli connection modify uuid "$u" connection.autoconnect no && ' +
            'nmcli connection down uuid "$u" >/dev/null 2>&1; exit 0',
            "sh", ruta].concat(complementos.map(x => x.nombre)));
    }

    // Conectar; si se dan usuario o contraseña, se guardan primero (con las
    // claves del complemento de esa VPN)
    function conectarVpn(v, usuario, clave) {
        const k = v.claves;
        if (!k) { usuario = ""; clave = ""; }
        ejecutar("vpn:" + v.uuid, ["sh", "-c",
            'u=$1; ku=$2; n=$3; kb=$4; ' +
            'if [ -n "$n" ]; then nmcli connection modify uuid "$u" +vpn.data "$ku=$n" || exit 1; fi; ' +
            'if [ -n "$kb" ]; then nmcli connection modify uuid "$u" +vpn.data "$kb=0" || exit 1; fi; ' +
            'exec nmcli -w 60 connection up uuid "$u" passwd-file /dev/stdin',
            "sh", v.uuid, k ? k.usuario : "", usuario, k && clave !== "" ? k.banderas : ""], "",
            k && clave !== "" ? "vpn.secrets." + k.secreto + ":" + clave + "\n" : "");
    }
    function desconectarVpn(v) {
        ejecutar("vpn:" + v.uuid, ["nmcli", "connection", "down", "uuid", v.uuid]);
    }
}
