# Amatista

Distribución sobre Arch Linux con Hyprland y Quickshell. Todo el proyecto está en español.

## Reglas obligatorias

Estos dos documentos son **regla**: todo cambio los sigue, sin excepciones.

- @DISENO.md — paleta, tipografía, formas, composición, **animaciones**, textos.
- @ARQUITECTURA.md — sistema vs. usuario, paquetes, módulos de Quickshell, scripts, nombres, ramas y pull requests.

Si un cambio necesita contradecirlos, primero se actualiza el documento (en el mismo
cambio, diciendo por qué) y se avisa al usuario. Nunca se rompe una regla en silencio.

Antes de dar un cambio por terminado: `herramientas/verificar.sh` (debe terminar en 0).

## Ramas y pull requests (ARQUITECTURA.md § 11)

Obligatorio para Claude y cualquier agente:

1. Cada implementación en una **rama nueva** desde `main` actualizado; nunca se trabaja
   ni se hace push directo en `main`.
2. Se **comprueba que funciona** (verificador y la prueba que corresponda).
3. Se sube la rama y se abre una **pull request contra `main`**, con qué cambia, cómo se
   probó y qué falta probar.
4. La pull request **la aprueba el usuario**; el agente nunca la une por su cuenta.
5. Unida la pull request: `git switch main && git pull` y se borra la rama **solo en
   local** (`git branch -d`).

## Otros documentos

- `PLAN.md`: avance; marcar `[x]` solo lo que se verificó.
- `PAQUETES.md`: diseño de la distribución (paquetes, repo, ISO, instalador).
- `LEEME.md` de `paquetes/`, `migraciones/`, `licencias/`, `sistema/hardware/`.
