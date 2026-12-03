// ==========================================================
// Servidor de notificaciones (reemplaza a mako)
//
// - Esquina superior derecha, maximo 5 visibles, la mas nueva arriba.
// - Baja: 3 s · Normal: 5 s · Critica: se queda hasta cerrarla.
// - Clic izquierdo: accion principal · derecho: cerrar · central: cerrar todas.
// - Historial de las ultimas 30 y modo "no molestar".
//
// Control desde la terminal o atajos de Hyprland:
//   qs -c escritorio ipc call notificaciones cerrar
//   qs -c escritorio ipc call notificaciones cerrarTodas
//   qs -c escritorio ipc call notificaciones restaurar
//   qs -c escritorio ipc call notificaciones noMolestar
// ==========================================================
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.Comun

Scope {
    id: servicio

    // ---------- Ajustes ----------
    readonly property int maxVisibles: 5
    readonly property int duracionBaja: 3000
    readonly property int duracionNormal: 5000
    readonly property int duracionMaxima: 30000

    // Apps con duracion propia (nombre de app -> milisegundos)
    readonly property var duracionPorApp: ({
        "networkmanager_dmenu": 3000,
        "Red": 3000
    })

    readonly property bool noMolestar: Centro.noMolestar

    // ---------- Estado ----------
    // Las notificaciones vivas se guardan en un mapa, nunca en el modelo:
    // el servidor las destruye al cerrarse y un modelo con referencias
    // muertas hace fallar la siguiente lectura.
    property var vivas: ({})

    // Lo que se muestra en pantalla y el historial guardan solo copias de datos
    property ListModel popups: ListModel {}
    // (el historial vive en Centro, para mostrarlo en la barra)
    readonly property ListModel historial: Centro.historial

    // ---------- Conversion de una notificacion a datos simples ----------
    function urgenciaDe(n) {
        if (n.urgency === NotificationUrgency.Critical) return 2;
        if (n.urgency === NotificationUrgency.Low) return 0;
        return 1;
    }

    function duracionPara(n) {
        if (n.urgency === NotificationUrgency.Critical) return 0;
        let base = n.urgency === NotificationUrgency.Low ? duracionBaja : duracionNormal;
        const app = String(n.appName || "");
        if (duracionPorApp[app] !== undefined) base = duracionPorApp[app];
        let pedida = Number(n.expireTimeout || 0);
        if (pedida > 0 && pedida < 100) pedida *= 1000;
        return pedida > 0 ? Math.min(duracionMaxima, pedida) : base;
    }

    function iconoPara(n) {
        const imagen = String(n.image || "");
        if (imagen !== "") return imagen.startsWith("/") ? "file://" + imagen : imagen;
        const icono = String(n.appIcon || "");
        if (icono === "") return "";
        if (icono.startsWith("/")) return "file://" + icono;
        if (icono.startsWith("file://")) return icono;
        return Quickshell.iconPath(icono, true);
    }

    // Icono de la app que envía, de respaldo si la imagen ya no existe
    function iconoAppDe(n) {
        const propio = String(n.appIcon || "");
        if (propio !== "" && !/^(\/|file:)/.test(propio)) {
            const ruta = Quickshell.iconPath(propio, true);
            if (ruta !== "") return ruta;
        }
        for (const nombre of [String(n.desktopEntry || ""), String(n.appName || "")]) {
            if (nombre === "") continue;
            const e = DesktopEntries.heuristicLookup(nombre);
            if (e && e.icon) return Quickshell.iconPath(e.icon, true);
        }
        return "";
    }

    function accionesDe(n) {
        const lista = [];
        const acciones = n.actions;
        for (let i = 0; i < acciones.length; i++)
            lista.push({ id: String(acciones[i].identifier), texto: String(acciones[i].text) });
        return JSON.stringify(lista);
    }

    function valorDe(n) {
        const hints = n.hints || {};
        return hints.value !== undefined ? Number(hints.value) : -1;
    }

    function datosDe(n) {
        return {
            nid: n.id,
            app: String(n.appName || "Sistema"),
            resumen: String(n.summary || ""),
            cuerpo: String(n.body || ""),
            icono: iconoPara(n) || iconoAppDe(n),
            iconoApp: iconoAppDe(n),
            urgencia: urgenciaDe(n),
            duracion: duracionPara(n),
            acciones: accionesDe(n),
            valor: valorDe(n),
            hora: Date.now(),
            restaurada: false
        };
    }

    function copiar(o) {
        return {
            nid: o.nid, app: o.app, resumen: o.resumen, cuerpo: o.cuerpo,
            icono: o.icono, iconoApp: o.iconoApp, urgencia: o.urgencia, duracion: o.duracion,
            acciones: o.acciones, valor: o.valor, hora: o.hora,
            restaurada: o.restaurada
        };
    }

    function indiceEn(modelo, nid) {
        for (let i = 0; i < modelo.count; i++) {
            if (modelo.get(i).nid === nid) return i;
        }
        return -1;
    }

    // ---------- Flujo principal ----------
    function recibir(n) {
        n.tracked = true;
        vivas[n.id] = n;
        const datos = datosDe(n);
        const nid = datos.nid;

        // La app cerro la notificacion por su cuenta
        n.closed.connect(() => servicio.cerradaPorApp(nid));

        // Notificaciones que se actualizan (por ejemplo, el volumen)
        const refrescar = () => servicio.actualizar(nid);
        n.summaryChanged.connect(refrescar);
        n.bodyChanged.connect(refrescar);
        n.hintsChanged.connect(refrescar);

        // En "no molestar" solo pasan las criticas
        if (noMolestar && datos.urgencia < 2) {
            agregarAlHistorial(datos, false);
            delete vivas[nid];
            n.expire();
            return;
        }

        mostrar(datos);
    }

    function mostrar(datos) {
        const i = indiceEn(popups, datos.nid);
        if (i >= 0) popups.remove(i);
        popups.insert(0, datos);
        while (popups.count > maxVisibles)
            ocultar(popups.get(popups.count - 1).nid, "expirada");
    }

    function actualizar(nid) {
        const n = vivas[nid];
        const i = indiceEn(popups, nid);
        if (!n || i < 0) return;
        popups.set(i, {
            resumen: String(n.summary || ""),
            cuerpo: String(n.body || ""),
            valor: valorDe(n)
        });
    }

    // Quita la tarjeta, la guarda en el historial y avisa a la app
    function ocultar(nid, razon) {
        const i = indiceEn(popups, nid);
        if (i < 0) return;
        const datos = copiar(popups.get(i));
        popups.remove(i);
        // Cerrarla a mano cuenta como leída
        agregarAlHistorial(datos, razon !== "expirada");

        const n = vivas[nid];
        delete vivas[nid];
        if (n) {
            try {
                if (razon === "expirada") n.expire();
                else n.dismiss();
            } catch (e) {}
        }
    }

    function cerradaPorApp(nid) {
        delete vivas[nid];
        const i = indiceEn(popups, nid);
        if (i >= 0) popups.remove(i);
    }

    function agregarAlHistorial(datos, leida) {
        Centro.agregar(datos, leida);
    }

    function invocar(nid, accionId) {
        const n = vivas[nid];
        if (!n) {
            ocultar(nid, "descartada");
            return;
        }
        const acciones = n.actions;
        for (let i = 0; i < acciones.length; i++) {
            if (String(acciones[i].identifier) === accionId) {
                try { acciones[i].invoke(); } catch (e) {}
                break;
            }
        }
        if (vivas[nid] && !n.resident)
            ocultar(nid, "descartada");
    }

    function cerrarPrimera() {
        if (popups.count > 0) ocultar(popups.get(0).nid, "descartada");
    }

    function cerrarTodas() {
        while (popups.count > 0)
            ocultar(popups.get(0).nid, "descartada");
    }

    // Vuelve a mostrar la ultima notificacion cerrada (como "makoctl restore")
    function restaurar() {
        if (historial.count === 0) return;
        const datos = copiar(historial.get(0));
        Centro.quitar(0);
        datos.restaurada = true;
        if (datos.duracion === 0 && datos.urgencia < 2) datos.duracion = duracionNormal;
        mostrar(datos);
    }

    // ---------- Servidor D-Bus (org.freedesktop.Notifications) ----------
    NotificationServer {
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        actionsSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => servicio.recibir(n)
    }

    // ---------- Control por IPC (atajos de teclado, scripts) ----------
    IpcHandler {
        target: "notificaciones"

        function cerrar(): void { servicio.cerrarPrimera(); }
        function cerrarTodas(): void { servicio.cerrarTodas(); }
        function restaurar(): void { servicio.restaurar(); }
        function noMolestar(): string {
            Centro.noMolestar = !Centro.noMolestar;
            return Centro.noMolestar ? "No molestar: activado" : "No molestar: desactivado";
        }
    }

    // ---------- Ventana ----------
    // Ocupa toda la altura del lado derecho, pero la mascara solo deja
    // recibir clics sobre las tarjetas: el resto es transparente al raton.
    PanelWindow {
        id: ventana

        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        color: "transparent"

        WlrLayershell.namespace: "notificaciones"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        // Llega hasta el filo: las tarjetas salen del marco de la pantalla
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            right: true
        }

        implicitWidth: Tema.anchoNotificacion + Tema.grosorMarco + 8

        mask: Region { item: lista }

        ListView {
            id: lista

            anchors.top: parent.top
            anchors.right: parent.right
            // Debajo de la cápsula derecha y de las curvas de unión
            anchors.topMargin: Tema.barraAlto + Tema.radioUnion + 18

            width: parent.width
            height: contentHeight
            spacing: 32   // sitio para las curvas entre una y otra
            interactive: false
            model: servicio.popups

            delegate: Tarjeta {
                onCerrar: nid => servicio.ocultar(nid, "descartada")
                onExpirar: nid => servicio.ocultar(nid, "expirada")
                onCerrarTodas: servicio.cerrarTodas()
                onAccion: (nid, accionId) => servicio.invocar(nid, accionId)
            }

            add: Transition {
                NumberAnimation { property: "salida"; from: 0; to: 1; duration: Tema.animAbrir; easing.type: Easing.OutCubic }
            }

            remove: Transition {
                NumberAnimation { property: "salida"; to: 0; duration: Tema.animCerrar; easing.type: Easing.InCubic }
            }

            // Tambien termina de salir la que se mueva a mitad de su entrada
            displaced: Transition {
                NumberAnimation { property: "y"; duration: Tema.animCambio; easing.type: Easing.OutCubic }
                NumberAnimation { property: "salida"; to: 1; duration: Tema.animCambio }
            }
        }
    }
}
