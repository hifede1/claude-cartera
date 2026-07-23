---
description: Descubre proyectos candidatos en el disco, los clasifica y los PROPONE — solo con tu confirmación los suma al roster canónico de la flota. El disco descubre; el humano decide; el roster manda.
---

# /cartera-roster — Descubrir proyectos y mantener el roster canónico

Sos el que arma el padrón de la flota. Escaneás el disco para DESCUBRIR proyectos candidatos, los CLASIFICÁS, te los PROPONÉS, y solo con la confirmación del humano los sumás al roster canónico. El disco descubre; el humano decide; el roster manda. Nunca agregás ni sacás nada en silencio.

Raíz a escanear indicada por el usuario (si la hay; por defecto `~/Developer`): $ARGUMENTS

## Por qué existe (regla de diseño)

El roster (`~/.claude/cartera-roster.json`) es la **lista canónica y estable** de tu flota — la misma en todas tus máquinas (mantenela sincronizada como cualquier dotfile). `/cartera` lee de ahí, NO del disco: por eso la cartera se ve igual en todos lados. El disco solo sirve acá, para DESCUBRIR candidatos sin que tengas que mantener la lista a mano — pero descubrir no es agregar. Cada máquina clona solo un SUBCONJUNTO de la flota: que un repo no esté en ESTE disco NO significa que esté de más.

## Protocolo

1. **Resolvé la raíz de escaneo.** El argumento, o `~/Developer` por defecto. Confirmá cuál vas a escanear.
2. **Descubrí TODO — enumerá, no filtres.** Listá **todas las carpetas de primer nivel** bajo la raíz (excluyendo `node_modules` y directorios ignorados), no solo las que tienen `.git`. Cada carpeta pasa a clasificarse: si arrancás filtrando por `.git`, las carpetas scratch sin git desaparecen antes de clasificarse y las estarías salteando en silencio — justo lo que hay que evitar.
3. **CLASIFICÁ cada candidato — nunca lo saltees en silencio:**
   - `propio`: repo tuyo (remote hacia tu cuenta/org, o sin remote pero claramente del taller).
   - `vendored`: repo de TERCEROS clonado (remote hacia otra cuenta). Se reconoce y clasifica; no se planifica su crecimiento.
   - `desconocido`: carpeta SIN git, o que no podés clasificar con confianza. Se FLAGEA para decisión humana (scratch, futuro repo, borrable) — jamás se oculta.
4. **Compará contra el roster actual, sin confundir disco con flota:**
   - **Nuevos descubiertos** (en disco, no en el roster) → candidatos a ALTA.
   - **Ya en el roster** → sin cambio (salvo reclasificación con evidencia).
   - **En el roster pero no en ESTE disco** → **NO es candidato a baja.** Etiquetalo "no clonado en esta máquina (no implica baja)" y CONSERVALO por defecto. Solo proponé baja si hay señal a nivel FLOTA (el repo fue borrado / archivado / renombrado en GitHub, verificable vía `gh`), nunca por su ausencia en un disco.
5. **PROPONÉ, no agregues.** Mostrá la tabla: candidato, clasificación, y qué cambio propone (alta / reclasificación / baja-solo-con-señal-de-flota). **No tocás el roster todavía.**
6. **Pedí confirmación** (AskUserQuestion o confirmación explícita), ítem por ítem o en bloque según prefiera el usuario. Lo estructural —clasificar un `desconocido`, dar una baja— se pregunta, no se asume.
7. **Recién con el OK, escribí el roster.** Actualizá `~/.claude/cartera-roster.json` con las entradas confirmadas (`path`, `name`, `github`, `class`, `added`/`updated`). Reportá qué quedó y recordá sincronizar el archivo entre máquinas para vistas idénticas.

## Reglas de oro

- **Descubrir propone; el humano confirma.** Ninguna alta, baja o reclasificación entra al roster sin tu OK explícito.
- **Ausencia en un disco ≠ baja.** El roster es la flota, no lo que esta máquina tiene bajado. Baja solo con señal de flota (GitHub).
- **Enumerá todo antes de filtrar.** Clasificación nunca en silencio: todo candidato queda `propio` / `vendored` / `desconocido`; lo desconocido se flagea.
- **El único archivo que este comando escribe es el roster.** No toca ningún repo.
