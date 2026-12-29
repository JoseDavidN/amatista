# Amatista

Distribución sobre Arch Linux con Hyprland y Quickshell. Todo el proyecto está en español.

## Reglas obligatorias

Estos dos documentos son **regla**: todo cambio los sigue, sin excepciones.

- @DISENO.md — paleta, tipografía, formas, composición, **animaciones**, textos.
- @ARQUITECTURA.md — sistema vs. usuario, paquetes, módulos de Quickshell, scripts, nombres.

Si un cambio necesita contradecirlos, primero se actualiza el documento (en el mismo
cambio, diciendo por qué) y se avisa al usuario. Nunca se rompe una regla en silencio.

Antes de dar un cambio por terminado: `herramientas/verificar.sh` (debe terminar en 0).

## Otros documentos

- `PLAN.md`: avance; marcar `[x]` solo lo que se verificó.
- `PAQUETES.md`: diseño de la distribución (paquetes, repo, ISO, instalador).
- `LEEME.md` de `paquetes/`, `migraciones/`, `licencias/`, `sistema/hardware/`.
