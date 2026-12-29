// ==========================================================
// Montaje automático de memorias USB y discos externos (reemplaza a udiskie)
//
// Al conectar una memoria, la abre y avisa (con un botón para verla en
// Yazi). Solo monta lo que udisks2 marca como "montar solo" (HintAuto) y no
// es del equipo. Cada volumen se intenta una sola vez mientras siga
// conectado: si lo cierras desde Ajustes, no se vuelve a abrir solo.
// Los cifrados no se abren solos (piden contraseña).
// ==========================================================
import QtQuick
import Quickshell

Scope {
    id: automontaje

    // Volúmenes ya intentados (ruta de udisks -> true)
    property var intentados: ({})

    Connections {
        target: ServicioDiscos
        function onActualizado() {
            const presentes = {};
            for (const u of ServicioDiscos.externas) {
                for (const v of u.volumenes) {
                    presentes[v.ruta] = true;
                    if (automontaje.intentados[v.ruta]) continue;
                    automontaje.intentados[v.ruta] = true;
                    if (v.auto && !v.sistema && !v.cifrado && v.montajes.length === 0)
                        ServicioDiscos.montar(v, true);
                }
            }
            // Lo que se desconectó se olvida: al volver a conectarlo se abre otra vez
            for (const r in automontaje.intentados)
                if (!presentes[r]) delete automontaje.intentados[r];
        }
    }
}
