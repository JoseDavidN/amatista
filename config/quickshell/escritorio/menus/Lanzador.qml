// ==========================================================
// Lanzador: panel centrado con apps fijadas, categorías y sesión
// - Inicio: apps fijadas (4 x 2) y categorías (3 columnas)
// - Clic o Enter en una categoría: lista de sus apps (Esc o Retroceso vuelve)
// - Al escribir se busca en apps y acciones de sesión a la vez
// - Empieza con ">" para ejecutar un comando (por ejemplo: >kitty -e htop)
// - Ctrl+P o clic derecho en una app: fijarla o quitarla de Fijadas.
//   Los huecos libres de Fijadas se llenan con las apps que más abres.
// - Sesión: bloquear, suspender, cerrar sesión, reiniciar, apagar
//   (las tres últimas piden confirmación)
// Los fondos de pantalla tienen su propio selector (Super+W).
//
// Teclas: flechas para moverse, Tab cambia de zona, Enter abrir,
// Ctrl+P fijar, Escape vuelve, cancela o cierra
//
//   qs -c escritorio ipc call lanzador alternar
//   qs -c escritorio ipc call lanzador sesion     (abre con la sesión elegida)
// ==========================================================
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Comun

Scope {
    id: lanzador

    readonly property string home: Quickshell.env("HOME")
    readonly property string dirEstado: home + "/.local/state/amatista"

    // ---------- Medidas ----------
    readonly property int ancho: 520
    readonly property int altoCuerpo: 392
    readonly property int columnasFijadas: 4
    readonly property int maxFijadas: 8
    readonly property int columnasCategorias: 3
    readonly property int espacio: 14          // igual al de Superposicion

    // ---------- Estado ----------
    property var usos: ({})          // id del .desktop -> veces abierta
    property var fijadas: []         // ids del .desktop, en orden
    property string consulta: ""
    property string categoria: ""    // "" = inicio
    property string porConfirmar: ""
    property string tiempoEncendido: ""
    property string nombreUsuario: {
        const u = Quickshell.env("USER") || "";
        return u.charAt(0).toUpperCase() + u.slice(1);
    }

    // Elemento elegido: zona (índice en "zonas") y posición dentro de ella
    property int zona: 0
    property int indice: 0

    function glifo(c) { return String.fromCodePoint(c); }

    readonly property var opcionesSesion: [
        { id: "bloquear",  icono: glifo(0xf033e), texto: "Bloquear",      detalle: "Pedir la contraseña para volver", verbo: "bloquear", claves: ["lock"] },
        { id: "suspender", icono: glifo(0xf0904), texto: "Suspender",     detalle: "Bloquear y dormir el equipo", verbo: "suspender", claves: ["dormir", "sleep"] },
        { id: "salir",     icono: glifo(0xf0343), texto: "Cerrar sesión", detalle: "Volver a la pantalla de inicio", verbo: "cerrar la sesión", claves: ["salir", "logout"], confirmar: true },
        { id: "reiniciar", icono: glifo(0xf0709), texto: "Reiniciar",     detalle: "Reiniciar el equipo", verbo: "reiniciar", claves: ["reboot"], confirmar: true },
        { id: "apagar",    icono: glifo(0xf0425), texto: "Apagar",        detalle: "Apagar el equipo", verbo: "apagar", claves: ["poweroff", "shutdown"], confirmar: true, peligro: true }
    ]

    // Categorías en el orden en que se muestran. Cada app va a la primera
    // que coincida con su archivo .desktop
    readonly property var categorias: [
        { nombre: "Internet",      color: Tema.cian,    claves: ["Network", "WebBrowser", "Email"] },
        { nombre: "Desarrollo",    color: Tema.verde,   claves: ["Development", "IDE"] },
        { nombre: "Multimedia",    color: Tema.naranja, claves: ["AudioVideo", "Audio", "Video", "Player"] },
        { nombre: "Gráficos",      color: Tema.rosa,    claves: ["Graphics", "Photography"] },
        { nombre: "Oficina",       color: Tema.durazno, claves: ["Office", "Education"] },
        { nombre: "Juegos",        color: Tema.ambar,   claves: ["Game"] },
        { nombre: "Configuración", color: Tema.lima,    claves: ["Settings", "DesktopSettings"] },
        { nombre: "Sistema",       color: Tema.morado,  claves: ["System", "TerminalEmulator", "Monitor", "FileManager"] },
        { nombre: "Utilidades",    color: Tema.acento,  claves: ["Utility", "Accessibility"] }
    ]

    function categoriaDe(e) {
        const c = e.categories || [];
        for (let i = 0; i < categorias.length; i++)
            for (let j = 0; j < c.length; j++)
                if (categorias[i].claves.indexOf(String(c[j])) >= 0) return categorias[i].nombre;
        return "Otras";
    }

    // ---------- Apps ----------
    readonly property var apps: {
        const vistos = {}, lista = [];
        const todas = DesktopEntries.applications.values;
        for (let i = 0; i < todas.length; i++) {
            const e = todas[i];
            if (!e || e.noDisplay || vistos[e.id]) continue;
            vistos[e.id] = true;
            lista.push(e);
        }
        lista.sort((a, b) => String(a.name).localeCompare(String(b.name)));
        return lista;
    }

    readonly property var porId: {
        const m = {};
        for (const e of apps) m[e.id] = e;
        return m;
    }

    // Apps de cada categoría: { "Internet": [entradas], ... }
    readonly property var appsPorCategoria: {
        const g = {};
        for (const e of apps) {
            const c = categoriaDe(e);
            (g[c] = g[c] || []).push(e);
        }
        return g;
    }

    // Solo las categorías que tienen apps
    readonly property var categoriasVisibles: {
        const r = [];
        for (const c of categorias)
            if (appsPorCategoria[c.nombre]) r.push({ nombre: c.nombre, color: c.color, total: appsPorCategoria[c.nombre].length });
        if (appsPorCategoria["Otras"]) r.push({ nombre: "Otras", color: Tema.tenue, total: appsPorCategoria["Otras"].length });
        return r;
    }

    // Fijadas primero (en su orden); los huecos, con las más usadas
    readonly property var appsFijadas: {
        const r = [], puestas = {};
        for (const id of fijadas) {
            const e = porId[id];
            if (e && !puestas[id] && r.length < maxFijadas) { r.push({ entrada: e, fijada: true }); puestas[id] = true; }
        }
        const usadas = apps.filter(e => !puestas[e.id] && usos[e.id] > 0)
                           .sort((a, b) => usos[b.id] - usos[a.id]);
        for (const e of usadas) {
            if (r.length >= maxFijadas) break;
            r.push({ entrada: e, fijada: false });
            puestas[e.id] = true;
        }
        // Equipo recién instalado: completar con las primeras en orden alfabético
        for (const e of apps) {
            if (r.length >= maxFijadas) break;
            if (!puestas[e.id]) { r.push({ entrada: e, fijada: false }); puestas[e.id] = true; }
        }
        return r;
    }

    function estaFijada(id) { return fijadas.indexOf(id) >= 0; }

    function alternarFijada(id) {
        if (!id) return;
        let f = fijadas.slice();
        const i = f.indexOf(id);
        if (i >= 0) f.splice(i, 1);
        else {
            f.push(id);
            if (f.length > maxFijadas) f = f.slice(f.length - maxFijadas);
        }
        fijadas = f;
        guardar();
    }

    function iconoDe(e) {
        const i = String(e && e.icon || "");
        if (i === "") return "";
        if (i.startsWith("/")) return "file://" + i;
        return Quickshell.iconPath(i, true);
    }

    // ---------- Búsqueda ----------
    function normalizar(t) {
        let s = String(t || "").toLowerCase();
        try { s = s.normalize("NFD").replace(/[̀-ͯ]/g, ""); } catch (e) {}
        return s;
    }

    function puntuar(titulo, extra, q, flexible) {
        const nombre = normalizar(titulo);
        if (nombre === q) return 1000;
        if (nombre.startsWith(q)) return 800;
        const palabras = nombre.split(/[\s\-_.]+/);
        for (let i = 0; i < palabras.length; i++)
            if (palabras[i].startsWith(q)) return 600;
        if (nombre.includes(q)) return 400;
        if (normalizar(extra).includes(q)) return 200;
        if (!flexible) return 0;
        // Letras en orden ("ffx" -> "firefox")
        let j = 0;
        for (let i = 0; i < nombre.length && j < q.length; i++)
            if (nombre[i] === q[j]) j++;
        return j === q.length ? 100 : 0;
    }

    function filaApp(e) { return { tipo: "app", id: e.id, entrada: e, texto: String(e.name), detalle: String(e.comment || e.genericName || "") }; }
    function filaSesion(o) { return { tipo: "sesion", id: o.id, texto: o.texto, detalle: o.detalle, opcion: o }; }

    function buscarTodo(texto) {
        const q = normalizar(texto);
        const r = [];
        for (const e of apps) {
            const extra = [e.genericName || "", Array.from(e.keywords || []).join(" "), e.comment || ""].join(" ");
            const p = puntuar(e.name, extra, q, true);
            if (p > 0) r.push({ p: p + Math.min((usos[e.id] || 0) * 15, 150) + (estaFijada(e.id) ? 50 : 0), f: filaApp(e) });
        }
        for (const o of opcionesSesion) {
            const p = puntuar(o.texto, o.claves.join(" "), q, false);
            if (p > 0) r.push({ p: p, f: filaSesion(o) });
        }
        r.sort((a, b) => b.p - a.p);
        // Si no hay nada, ofrecer ejecutarlo como comando
        return r.length ? r.map(x => x.f) : [{ tipo: "comando", texto: texto, detalle: "Ejecutar comando" }];
    }

    readonly property string vista: consulta.trim() !== "" ? "busqueda" : categoria !== "" ? "categoria" : "inicio"

    // Filas de la lista (categoría abierta o resultados de búsqueda)
    readonly property var filasLista: {
        const texto = consulta.trim();
        if (texto.startsWith(">")) {
            const comando = texto.substring(1).trim();
            return comando === "" ? [] : [{ tipo: "comando", texto: comando, detalle: "Ejecutar comando" }];
        }
        if (texto !== "") return buscarTodo(texto);
        if (categoria !== "") return (appsPorCategoria[categoria] || []).map(filaApp);
        return [];
    }

    // ---------- Navegación ----------
    // Cada zona es una cuadrícula: n elementos en "cols" columnas
    readonly property var zonas: vista === "inicio"
        ? [{ id: "fijadas",    n: appsFijadas.length,        cols: columnasFijadas },
           { id: "categorias", n: categoriasVisibles.length, cols: columnasCategorias },
           { id: "sesion",     n: opcionesSesion.length,     cols: opcionesSesion.length }]
        : [{ id: "lista",      n: filasLista.length,         cols: 1 },
           { id: "sesion",     n: opcionesSesion.length,     cols: opcionesSesion.length }]

    readonly property string zonaId: zonas[zona] ? zonas[zona].id : ""

    // Lo que Enter activaría
    readonly property var actual: {
        if (zonaId === "fijadas")    return appsFijadas[indice] ? filaApp(appsFijadas[indice].entrada) : null;
        if (zonaId === "categorias") return categoriasVisibles[indice] ? { tipo: "categoria", texto: categoriasVisibles[indice].nombre } : null;
        if (zonaId === "lista")      return filasLista[indice] || null;
        if (zonaId === "sesion")     return opcionesSesion[indice] ? filaSesion(opcionesSesion[indice]) : null;
        return null;
    }

    onConsultaChanged: Qt.callLater(irAlInicio)
    onCategoriaChanged: Qt.callLater(irAlInicio)
    onZonasChanged: {
        // Si la zona cambió de tamaño (por ejemplo al fijar una app), no salirse
        const zn = zonas[zona];
        if (!zn || zn.n === 0) Qt.callLater(irAlInicio);
        else if (indice >= zn.n) indice = zn.n - 1;
    }

    function irAlInicio() {
        porConfirmar = "";
        for (let z = 0; z < zonas.length; z++) {
            if (zonas[z].n > 0) { zona = z; indice = 0; break; }
        }
        lista.positionViewAtBeginning();
    }

    function irAZona(id) {
        for (let z = 0; z < zonas.length; z++)
            if (zonas[z].id === id && zonas[z].n > 0) { seleccionar(z, 0); return; }
    }

    function seleccionar(z, i) {
        if (z === zona && i === indice) return;
        porConfirmar = "";
        zona = z;
        indice = i;
        if (zonas[z] && zonas[z].id === "lista") lista.positionViewAtIndex(i, ListView.Contain);
    }

    function elegirEn(id, i) {
        for (let z = 0; z < zonas.length; z++)
            if (zonas[z].id === id) { seleccionar(z, i); return; }
    }

    function siguienteZona(z, paso) {
        for (let k = z + paso; k >= 0 && k < zonas.length; k += paso)
            if (zonas[k].n > 0) return k;
        return -1;
    }

    function moverH(paso) {
        const zn = zonas[zona];
        if (!zn) return;
        const i = indice + paso;
        if (i >= 0 && i < zn.n) { seleccionar(zona, i); return; }
        const z = siguienteZona(zona, paso);
        if (z >= 0) seleccionar(z, paso > 0 ? 0 : zonas[z].n - 1);
    }

    function moverV(paso) {
        const zn = zonas[zona];
        if (!zn) return;
        const col = indice % zn.cols;
        const i = indice + paso * zn.cols;
        if (i >= 0 && i < zn.n) { seleccionar(zona, i); return; }
        // Última fila incompleta: bajar al último elemento
        if (paso > 0 && Math.floor(indice / zn.cols) < Math.floor((zn.n - 1) / zn.cols)) {
            seleccionar(zona, zn.n - 1);
            return;
        }
        const z = siguienteZona(zona, paso);
        if (z < 0) return;
        const destino = zonas[z];
        const c = Math.min(Math.floor(col * destino.cols / zn.cols), destino.cols - 1);
        if (paso > 0) {
            seleccionar(z, Math.min(c, destino.n - 1));
        } else {
            const inicioFila = Math.floor((destino.n - 1) / destino.cols) * destino.cols;
            seleccionar(z, Math.min(inicioFila + c, destino.n - 1));
        }
    }

    function saltar(paso) {
        if (zonaId !== "lista") { moverV(paso); return; }
        seleccionar(zona, Math.max(0, Math.min(zonas[zona].n - 1, indice + paso * 6)));
    }

    function cambiarZona(paso) {
        const n = zonas.length;
        for (let k = 1; k <= n; k++) {
            const z = ((zona + paso * k) % n + n) % n;
            if (zonas[z].n > 0) { seleccionar(z, 0); return; }
        }
    }

    // El ratón quieto no elige: al abrir o desplazar la lista también llegan
    // eventos, pero con la misma posición en la pantalla
    property var ultimoRaton: null
    function ratonSeMovio(p) {
        const u = ultimoRaton;
        ultimoRaton = p;
        return u !== null && (Math.abs(u.x - p.x) > 1 || Math.abs(u.y - p.y) > 1);
    }

    // ---------- Abrir ----------
    function activar(f) {
        if (!f) return;
        if (f.tipo === "categoria") { abrirCategoria(f.texto); return; }
        if (f.tipo === "sesion") { activarSesion(f.opcion); return; }
        if (f.tipo === "comando") {
            Quickshell.execDetached(["sh", "-c", f.texto]);
            sup.cerrar();
            return;
        }
        if (f.tipo === "app") abrirApp(f.entrada);
    }

    function abrirCategoria(nombre) {
        categoria = nombre;
        campo.forceActiveFocus();
    }

    function volver() {
        categoria = "";
        campo.forceActiveFocus();
    }

    function abrirApp(e) {
        if (!e) return;
        if (e.runInTerminal) {
            const cmd = [];
            const c = e.command || [];
            for (let i = 0; i < c.length; i++)
                if (!/^%[a-zA-Z]$/.test(String(c[i]))) cmd.push(String(c[i]));
            Quickshell.execDetached(["kitty", "-e"].concat(cmd));
        } else {
            e.execute();
        }
        const u = Object.assign({}, usos);
        u[e.id] = (u[e.id] || 0) + 1;
        usos = u;
        guardar();
        sup.cerrar();
    }

    function activarSesion(o) {
        if (!o) return;
        if (o.confirmar && porConfirmar !== o.id) {
            porConfirmar = o.id;
            return;
        }
        sup.cerrar();
        ejecutarSesion(o.id);
    }

    function ejecutarSesion(id) {
        if (id === "bloquear") {
            Quickshell.execDetached([home + "/.local/bin/bloquear"]);
        } else if (id === "suspender") {
            Quickshell.execDetached(["sh", "-c", "\"$HOME/.local/bin/bloquear\" & sleep 1; systemctl suspend"]);
        } else if (id === "salir") {
            // Cierra Hyprland de forma ordenada; greetd vuelve a mostrar el inicio de sesion.
            // Con uwsm se usa "uwsm stop"; si Hyprland no responde, se termina la sesion de logind.
            Quickshell.execDetached(["sh", "-c", "if command -v uwsm >/dev/null 2>&1 && uwsm check is-active >/dev/null 2>&1; then uwsm stop; else hyprctl dispatch 'hl.dsp.exit()' || loginctl terminate-session \"$XDG_SESSION_ID\"; fi"]);
        } else if (id === "reiniciar") {
            Quickshell.execDetached(["systemctl", "reboot"]);
        } else if (id === "apagar") {
            Quickshell.execDetached(["systemctl", "poweroff"]);
        }
    }

    // Texto de ayuda de la última línea
    readonly property string pista: {
        if (porConfirmar !== "") {
            const o = opcionesSesion.find(x => x.id === porConfirmar);
            return "Presiona otra vez para " + (o ? o.verbo : "confirmar") + "   ·   Esc cancela";
        }
        const f = actual;
        if (!f) return vista === "busqueda" ? "Escribe el comando a ejecutar" : "Esc cerrar";
        if (f.tipo === "sesion") return f.texto + ": " + f.detalle;
        if (f.tipo === "categoria") return "Enter ver la categoría   ·   Tab cambiar de zona   ·   Esc cerrar";
        if (f.tipo === "comando") return "Enter ejecutar   ·   Esc borrar";
        return "Enter abrir   ·   Ctrl+P " + (estaFijada(f.id) ? "quitar de fijadas" : "fijar") + "   ·   Esc " + (vista === "inicio" ? "cerrar" : vista === "categoria" ? "volver" : "borrar");
    }

    // ---------- Archivos y procesos ----------
    function guardar() {
        archivoEstado.setText(JSON.stringify({ usos: usos, fijadas: fijadas }) + "\n");
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", dirEstado])

    // { usos: {...}, fijadas: [...] }
    FileView {
        id: archivoEstado
        path: lanzador.dirEstado + "/lanzador.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                lanzador.usos = d.usos || {};
                lanzador.fijadas = d.fijadas || [];
            } catch (e) {}
        }
        // Primera vez: traer el conteo de usos del lanzador anterior
        onLoadFailed: archivoAnterior.path = lanzador.home + "/.cache/quickshell-lanzador.json"
    }

    FileView {
        id: archivoAnterior
        printErrors: false
        onLoaded: {
            try { lanzador.usos = JSON.parse(text()); } catch (e) {}
        }
    }

    // Nombre completo del usuario (campo GECOS), si lo tiene
    Process {
        running: true
        command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = this.text.trim();
                if (n !== "") lanzador.nombreUsuario = n;
            }
        }
    }

    // Tiempo encendido: "3h 12m"
    Process {
        id: lecturaUptime
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const s = Math.floor(parseFloat(this.text) || 0);
                const h = Math.floor(s / 3600);
                const m = Math.floor((s % 3600) / 60);
                lanzador.tiempoEncendido = h > 0 ? h + "h " + m + "m" : m + "m";
            }
        }
    }

    IpcHandler {
        target: "lanzador"
        function alternar(): void { if (sup.abierto) sup.cerrar(); else sup.abrir(); }
        function abrir(): void { sup.abrir(); }
        // Desde la píldora de la barra: sale de ella (posición en la pantalla)
        function desdePildora(x: int, y: int, ancho: int, alto: int): void {
            if (sup.abierto) { sup.cerrar(); return; }
            sup.origen = Qt.rect(x, y, ancho, alto);
            sup.abrir();
        }
        function cerrar(): void { sup.cerrar(); }
        function sesion(): void {
            if (!sup.abierto) sup.abrir();
            Qt.callLater(() => lanzador.irAZona("sesion"));
        }
    }

    // ---------- Ventana ----------
    Superposicion {
        id: sup

        ancho: lanzador.ancho
        // Centrada en la pantalla (la tarjeta suma 18 px de margen arriba y abajo)
        posicionY: {
            const alto = sup.screen ? sup.screen.height : 1080;
            const tarjeta = cabecera.height + cajaBusqueda.height + cuerpo.height + pie.height
                          + textoPista.height + lanzador.espacio * 4 + 36;
            return Math.max(0.02, (alto - tarjeta) / 2 / alto);
        }

        onAbrio: {
            lanzador.ultimoRaton = null;
            lanzador.categoria = "";
            campo.text = "";
            lecturaUptime.running = true;
            Qt.callLater(lanzador.irAlInicio);
            Qt.callLater(() => campo.forceActiveFocus());
        }
        onCerro: lanzador.porConfirmar = ""

        // ---------- Cabecera: usuario y tiempo encendido ----------
        Item {
            id: cabecera
            width: parent.width
            height: 44

            Rectangle {
                id: avatar
                width: 44
                height: 44
                radius: 22
                color: Tema.acento
                Text {
                    anchors.centerIn: parent
                    text: lanzador.nombreUsuario.charAt(0).toUpperCase()
                    color: Tema.fondo
                    font.family: Tema.fuenteBarra
                    font.pixelSize: 18
                    font.bold: true
                }
            }

            Column {
                anchors.left: avatar.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: lanzador.nombreUsuario
                    color: Tema.texto
                    font.family: Tema.fuenteBarra
                    font.pixelSize: 14
                    font.bold: true
                }
                Text {
                    text: "Encendido " + lanzador.tiempoEncendido
                    color: Tema.tenue
                    font.family: Tema.fuenteBarra
                    font.pixelSize: 11
                }
            }
        }

        // ---------- Barra de búsqueda ----------
        Rectangle {
            id: cajaBusqueda
            width: parent.width
            height: 46
            radius: 14
            color: Tema.campo
            border.width: 1
            border.color: campo.activeFocus ? Tema.conAlfa(Tema.acento, 0.6) : Tema.borde

            Text {
                id: lupa
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: lanzador.consulta.trim().startsWith(">") ? lanzador.glifo(0xf018d) : lanzador.glifo(0xf0349)
                color: Tema.acento
                font.family: Tema.fuenteBarra
                font.pixelSize: 18
            }

            TextInput {
                id: campo
                anchors.left: lupa.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                color: Tema.texto
                selectionColor: Tema.acento
                font.family: Tema.fuenteBarra
                font.pixelSize: 14
                clip: true
                focus: true

                onTextChanged: lanzador.consulta = text

                Keys.onPressed: event => {
                    const vacio = text === "";
                    const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                    if (event.key === Qt.Key_Escape) {
                        if (lanzador.porConfirmar !== "") lanzador.porConfirmar = "";
                        else if (!vacio) text = "";
                        else if (lanzador.categoria !== "") lanzador.volver();
                        else sup.cerrar();
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        // Mantener Enter presionado no confirma un apagado
                        if (!event.isAutoRepeat) lanzador.activar(lanzador.actual);
                    } else if (ctrl && event.key === Qt.Key_P) {
                        const f = lanzador.actual;
                        if (f && f.tipo === "app") lanzador.alternarFijada(f.id);
                    } else if (event.key === Qt.Key_Backspace && vacio && lanzador.categoria !== "") {
                        lanzador.volver();
                    } else if (event.key === Qt.Key_Tab) {
                        lanzador.cambiarZona(1);
                    } else if (event.key === Qt.Key_Backtab) {
                        lanzador.cambiarZona(-1);
                    } else if (event.key === Qt.Key_Down) {
                        lanzador.moverV(1);
                    } else if (event.key === Qt.Key_Up) {
                        lanzador.moverV(-1);
                    } else if (event.key === Qt.Key_PageDown) {
                        lanzador.saltar(1);
                    } else if (event.key === Qt.Key_PageUp) {
                        lanzador.saltar(-1);
                    } else if ((event.key === Qt.Key_Left || event.key === Qt.Key_Right)
                               && (lanzador.zonaId === "sesion" || (vacio && lanzador.zonaId !== "lista"))) {
                        // Con texto escrito, las flechas laterales mueven el cursor
                        lanzador.moverH(event.key === Qt.Key_Right ? 1 : -1);
                    } else {
                        return;
                    }
                    event.accepted = true;
                }
            }

            Text {
                anchors.left: campo.left
                anchors.verticalCenter: parent.verticalCenter
                visible: campo.text.length === 0
                text: lanzador.categoria !== "" ? "Buscar en todo…" : "Buscar apps y acciones…"
                color: Tema.tenue
                font.family: Tema.fuenteBarra
                font.pixelSize: 14
            }
        }

        // ---------- Cuerpo (alto fijo: no salta al buscar) ----------
        Item {
            id: cuerpo
            width: parent.width
            height: lanzador.altoCuerpo

            // ----- Inicio: fijadas y categorías -----
            Column {
                anchors.fill: parent
                visible: lanzador.vista === "inicio"
                spacing: 8

                Text {
                    leftPadding: 4
                    text: "Fijadas"
                    color: Tema.acento
                    font.family: Tema.fuenteBarra
                    font.pixelSize: 12
                    font.bold: true
                }

                Grid {
                    id: rejillaFijadas
                    width: parent.width
                    columns: lanzador.columnasFijadas
                    spacing: 8

                    Repeater {
                        model: lanzador.appsFijadas

                        delegate: Rectangle {
                            id: tarjetaApp

                            required property var modelData
                            required property int index
                            readonly property bool elegida: lanzador.zonaId === "fijadas" && lanzador.indice === index

                            width: (rejillaFijadas.width - rejillaFijadas.spacing * (lanzador.columnasFijadas - 1)) / lanzador.columnasFijadas
                            height: 80
                            radius: 14
                            color: elegida ? Tema.conAlfa(Tema.acento, 0.22) : zonaApp.containsMouse ? Tema.campoHover : "transparent"
                            border.width: elegida ? 1 : 0
                            border.color: Tema.conAlfa(Tema.acento, 0.7)
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Item {
                                id: iconoApp
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                anchors.topMargin: 10
                                width: 40
                                height: 40

                                Image {
                                    id: imagenApp
                                    anchors.fill: parent
                                    visible: status === Image.Ready
                                    source: lanzador.iconoDe(tarjetaApp.modelData.entrada)
                                    sourceSize.width: 80
                                    sourceSize.height: 80
                                    asynchronous: true
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: !imagenApp.visible
                                    text: lanzador.glifo(0xf003b)
                                    color: Tema.acento
                                    font.family: Tema.fuenteBarra
                                    font.pixelSize: 28
                                }
                            }

                            // Marca de "fijada a mano"
                            Rectangle {
                                visible: tarjetaApp.modelData.fijada
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 8
                                width: 6
                                height: 6
                                radius: 3
                                color: Tema.acento
                            }

                            Text {
                                anchors.top: iconoApp.bottom
                                anchors.topMargin: 6
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - 12
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: String(tarjetaApp.modelData.entrada.name)
                                color: Tema.texto
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 11
                                font.bold: tarjetaApp.elegida
                            }

                            MouseArea {
                                id: zonaApp
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onPositionChanged: mouse => {
                                    if (lanzador.ratonSeMovio(mapToItem(null, mouse.x, mouse.y))) lanzador.elegirEn("fijadas", tarjetaApp.index);
                                }
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton) lanzador.alternarFijada(tarjetaApp.modelData.entrada.id);
                                    else lanzador.abrirApp(tarjetaApp.modelData.entrada);
                                }
                            }
                        }
                    }
                }

                Item { width: 1; height: 6 }

                Text {
                    leftPadding: 4
                    text: "Categorías"
                    color: Tema.acento
                    font.family: Tema.fuenteBarra
                    font.pixelSize: 12
                    font.bold: true
                }

                Grid {
                    id: rejillaCategorias
                    width: parent.width
                    columns: lanzador.columnasCategorias
                    spacing: 6

                    Repeater {
                        model: lanzador.categoriasVisibles

                        delegate: Rectangle {
                            id: botonCategoria

                            required property var modelData
                            required property int index
                            readonly property bool elegida: lanzador.zonaId === "categorias" && lanzador.indice === index

                            width: (rejillaCategorias.width - rejillaCategorias.spacing * (lanzador.columnasCategorias - 1)) / lanzador.columnasCategorias
                            height: 36
                            radius: 10
                            color: elegida ? Tema.conAlfa(Tema.acento, 0.22) : zonaCategoria.containsMouse ? Tema.pildoraHover : Tema.pildora
                            border.width: elegida ? 1 : 0
                            border.color: Tema.conAlfa(Tema.acento, 0.7)
                            Behavior on color { ColorAnimation { duration: 100 } }

                            Rectangle {
                                id: puntoCategoria
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 8
                                height: 8
                                radius: 4
                                color: botonCategoria.modelData.color
                            }

                            Text {
                                anchors.left: puntoCategoria.right
                                anchors.leftMargin: 8
                                anchors.right: totalCategoria.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                text: botonCategoria.modelData.nombre
                                color: Tema.texto
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 12
                                font.bold: botonCategoria.elegida
                            }

                            Text {
                                id: totalCategoria
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                text: botonCategoria.modelData.total
                                color: Tema.tenue
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 11
                            }

                            MouseArea {
                                id: zonaCategoria
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onPositionChanged: mouse => {
                                    if (lanzador.ratonSeMovio(mapToItem(null, mouse.x, mouse.y))) lanzador.elegirEn("categorias", botonCategoria.index);
                                }
                                onClicked: lanzador.abrirCategoria(botonCategoria.modelData.nombre)
                            }
                        }
                    }
                }
            }

            // ----- Categoría abierta o resultados de búsqueda -----
            Item {
                anchors.fill: parent
                visible: lanzador.vista !== "inicio"

                // Encabezado de la categoría: volver
                Item {
                    id: encabezadoCategoria
                    width: parent.width
                    height: lanzador.vista === "categoria" ? 34 : 0
                    visible: height > 0

                    Rectangle {
                        id: botonVolver
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: textoVolver.implicitWidth + 20
                        height: 30
                        radius: 10
                        color: zonaVolver.containsMouse ? Tema.pildoraHover : Tema.pildora
                        Text {
                            id: textoVolver
                            anchors.centerIn: parent
                            text: lanzador.glifo(0xf004d) + " Volver"
                            color: Tema.suave
                            font.family: Tema.fuenteBarra
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: zonaVolver
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: lanzador.volver()
                        }
                    }

                    Text {
                        anchors.left: botonVolver.right
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: lanzador.categoria
                        color: Tema.acento
                        font.family: Tema.fuenteBarra
                        font.pixelSize: 13
                        font.bold: true
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: lanzador.filasLista.length + (lanzador.filasLista.length === 1 ? " app" : " apps")
                        color: Tema.tenue
                        font.family: Tema.fuenteBarra
                        font.pixelSize: 11
                    }
                }

                ListView {
                    id: lista

                    anchors.top: encabezadoCategoria.bottom
                    anchors.topMargin: encabezadoCategoria.height > 0 ? 6 : 0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    clip: true
                    spacing: 2
                    model: lanzador.filasLista
                    boundsBehavior: Flickable.StopAtBounds
                    keyNavigationEnabled: false

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 40
                        visible: lista.count === 0
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        text: lanzador.consulta.trim() !== "" ? "Escribe el comando a ejecutar" : "Sin apps en esta categoría"
                        color: Tema.tenue
                        font.family: Tema.fuenteBarra
                        font.pixelSize: 13
                    }

                    delegate: Rectangle {
                        id: fila

                        required property var modelData
                        required property int index

                        readonly property string tipo: modelData.tipo
                        readonly property bool elegida: lanzador.zonaId === "lista" && lanzador.indice === index
                        readonly property bool confirmando: tipo === "sesion" && lanzador.porConfirmar === modelData.id
                        readonly property bool peligro: tipo === "sesion" && modelData.opcion.peligro === true

                        width: lista.width
                        height: 48
                        radius: 12
                        color: confirmando ? Tema.conAlfa(Tema.error, 0.35)
                             : elegida ? Tema.conAlfa(peligro ? Tema.error : Tema.acento, 0.22)
                             : zonaFila.containsMouse ? Tema.campoHover : "transparent"
                        border.width: elegida ? 1 : 0
                        border.color: Tema.conAlfa(peligro || confirmando ? Tema.error : Tema.acento, 0.7)
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Item {
                            id: iconoFila
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 32
                            height: 32

                            Image {
                                id: imagenFila
                                anchors.fill: parent
                                visible: status === Image.Ready
                                source: fila.tipo === "app" ? lanzador.iconoDe(fila.modelData.entrada) : ""
                                sourceSize.width: 64
                                sourceSize.height: 64
                                asynchronous: true
                            }
                            Text {
                                anchors.centerIn: parent
                                visible: !imagenFila.visible
                                text: fila.confirmando ? lanzador.glifo(0xf002a)
                                    : fila.tipo === "sesion" ? fila.modelData.opcion.icono
                                    : fila.tipo === "comando" ? lanzador.glifo(0xf018d) : lanzador.glifo(0xf003b)
                                color: fila.peligro || fila.confirmando ? Tema.error : Tema.acento
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 22
                            }
                        }

                        Column {
                            anchors.left: iconoFila.right
                            anchors.leftMargin: 12
                            anchors.right: marcaFila.left
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                width: parent.width
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: fila.modelData.texto
                                color: fila.peligro ? Tema.error : Tema.texto
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 13
                                font.bold: fila.elegida
                            }
                            Text {
                                width: parent.width
                                visible: text !== ""
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                text: fila.confirmando ? "Presiona otra vez para confirmar" : fila.modelData.detalle || ""
                                color: fila.confirmando ? Tema.error : Tema.tenue
                                font.family: Tema.fuenteBarra
                                font.pixelSize: 11
                            }
                        }

                        // Tipo del resultado, o la chincheta si la app está fijada
                        Text {
                            id: marcaFila
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: fila.tipo === "sesion" ? "sesión"
                                : fila.tipo === "comando" ? "comando"
                                : lanzador.estaFijada(fila.modelData.id) ? lanzador.glifo(0xf0403) : ""
                            color: Tema.tenue
                            font.family: Tema.fuenteBarra
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: zonaFila
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onPositionChanged: mouse => {
                                if (lanzador.ratonSeMovio(mapToItem(null, mouse.x, mouse.y))) lanzador.elegirEn("lista", fila.index);
                            }
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    if (fila.tipo === "app") lanzador.alternarFijada(fila.modelData.id);
                                    return;
                                }
                                lanzador.elegirEn("lista", fila.index);
                                lanzador.activar(fila.modelData);
                            }
                        }
                    }
                }
            }
        }

        // ---------- Pie: sesión ----------
        Column {
            id: pie
            width: parent.width
            spacing: 12

            Rectangle {
                width: parent.width
                height: 1
                color: Tema.borde
            }

            Row {
                id: botonesSesion
                width: parent.width
                spacing: 8

                Repeater {
                    model: lanzador.opcionesSesion

                    delegate: Rectangle {
                        id: botonSesion

                        required property var modelData
                        required property int index
                        readonly property bool elegida: lanzador.zonaId === "sesion" && lanzador.indice === index
                        readonly property bool confirmando: lanzador.porConfirmar === modelData.id
                        readonly property bool peligro: modelData.peligro === true

                        width: (botonesSesion.width - botonesSesion.spacing * (lanzador.opcionesSesion.length - 1)) / lanzador.opcionesSesion.length
                        height: 44
                        radius: 12
                        color: confirmando ? Tema.conAlfa(Tema.error, 0.35)
                             : elegida ? Tema.conAlfa(peligro ? Tema.error : Tema.acento, 0.22)
                             : zonaSesion.containsMouse ? (peligro ? Tema.conAlfa(Tema.error, 0.25) : Tema.pildoraHover)
                             : peligro ? Tema.pildoraPeligro : Tema.pildora
                        border.width: elegida || confirmando ? 1 : 0
                        border.color: Tema.conAlfa(peligro || confirmando ? Tema.error : Tema.acento, 0.7)
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            anchors.centerIn: parent
                            text: botonSesion.confirmando ? lanzador.glifo(0xf002a) : botonSesion.modelData.icono
                            color: botonSesion.peligro || botonSesion.confirmando ? Tema.error : Tema.acento
                            font.family: Tema.fuenteBarra
                            font.pixelSize: 18
                        }

                        MouseArea {
                            id: zonaSesion
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: mouse => {
                                if (lanzador.ratonSeMovio(mapToItem(null, mouse.x, mouse.y))) lanzador.elegirEn("sesion", botonSesion.index);
                            }
                            onClicked: {
                                lanzador.elegirEn("sesion", botonSesion.index);
                                lanzador.activarSesion(botonSesion.modelData);
                            }
                        }
                    }
                }
            }
        }

        // ---------- Pista de teclas ----------
        Text {
            id: textoPista
            width: parent.width
            height: 14
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: lanzador.pista
            color: lanzador.porConfirmar !== "" ? Tema.error : Tema.conAlfa(Tema.tenue, 0.85)
            font.family: Tema.fuenteBarra
            font.pixelSize: 11
        }
    }
}
