# Ficha de diseño: cartera

> **Estado: VIGENTE**
> Firmado: 2026-07-23 por Fede
> *Procedencia de la firma (`claude-batuta` · `decisiones/018`): elección explícita de Fede en sesión interactiva del 2026-07-23 — «Estampala vos en mi nombre, AHORA» entre tres opciones presentadas con sus tradeoffs — acto humano rastreable registrado en la conversación y la memoria del taller. Ratifica esta ficha como plano del proyecto.*
> Diseñada: 2026-07-18 (decisiones de diseño firmadas por Fede el 2026-07-18) · Construcción: **VERIFICADA con corridas reales el 2026-07-23** — los criterios y su evidencia viven en [§6](#6-criterios-de-aceptación), que es su única fuente · Plan de obra **C1–C3 COMPLETO** · **C4 abierta 2026-08-07** (cablear la coherencia; tracker + cola de issues)
>
> *Esta línea decía «en texto, sin verificar» hasta el 2026-08-05, cuando ya llevaba trece días
> contradiciendo a §6 del propio documento: C3 marcó los cinco criterios y su cabecera quedó atrás.
> Se corrige **remitiendo** a §6 en vez de repetir su contenido — duplicarlo es lo que la hizo derivar.
> Dirimido por re-auditoría delegada (ruteo de `batuta`, fase 1) contra la evidencia real:
> `docs/audits/c3-bateria-2026-07-23.md` y los transcripts de `c3-corridas/`.*

## 1. Propósito

**Problema que resuelve:** la metodología del taller es hoy por-proyecto. Cada herramienta mira UN repo; el estado vive fragmentado (tracker HTML por repo, issues por repo, snapshot local gitignoreado). Con muchos proyectos en varias máquinas, nadie responde a nivel flota: "¿qué proyectos tienen la auditoría en rojo, PRs esperando mi firma, referencias vencidas o encargos trabados — y dónde meto mi próxima hora?".

**Para quién:** Fede, mayormente solo y en varias máquinas, gestionando su cartera de proyectos.

**Una frase:** `cartera` recorre TODOS tus proyectos y te devuelve UNA lista de trabajo priorizada entre ellos, leyendo solo evidencia dura que ya existe — sin tocar nada.

## 2. Tipo y forma

**Plugin de Claude Code propio** (`cartera@fede-tools`), corrible desde la raíz del taller (que "no es un repo"). Herramienta **separada** del audit-tracker a propósito: el audit-tracker es "una obra a la vez" (bounded context mono-repo); `cartera` es "todas las obras a la vez". Mezclar las dos alturas en un plugin le ensucia la identidad a ambos (Screaming Architecture).

## 3. Funciones

| Función | Entrada | Salida | Comportamiento |
|---|---|---|---|
| `/cartera` | El roster de proyectos (el estado sale de GitHub repo por repo — sin org: §5 lo excluye) | Lista de trabajo priorizada entre proyectos + panel HTML | Para cada repo del roster lee la **capa dura**: issues/PRs de GitHub (encargos abiertos, PRs esperando firma, escalados), el tracker commiteado (estado de auditoría), y los registries (publicado vs repo). Rankea el trabajo ENTRE proyectos y emite el worklist. **Regla de honestidad:** lo que no puede confirmar con evidencia fresca se reporta como "evidencia VENCIDA — corré /audit-tracker acá", NUNCA como un verde cacheado. |
| `/cartera-roster` | Escaneo del disco (descubrimiento) | Propuestas de repos a sumar al roster, confirmadas por el humano | Escanea `~/Developer` (u origen configurado) y **enumera TODAS las carpetas de primer nivel**, clasificándolas (propio / vendored / desconocido) — no detecta marcadores de metodología: nada se saltea en silencio (ratificado 2026-07-23). Propone sumarlas al roster; el humano confirma. El roster canónico es la lista estable de la flota — igual en todas las máquinas —, no "lo que este disco tiene bajado". |

**Regla transversal:** `cartera` es **estrictamente read-only** — jamás audita código, ejecuta encargos, mergea ni aplica cambios. Solo lee evidencia y prioriza. Es imposible que auto-aplique una decisión sin firma.

## 4. Decisiones técnicas

| Decisión | Elegido | Alternativas descartadas | Por qué |
|---|---|---|---|
| Forma (firmada) | Plugin propio corrible desde la raíz | Comando dentro de audit-tracker | Altura distinta (flota vs repo); mantiene limpia la identidad de ambos. |
| Fuente de datos | Capa dura: GitHub (verdad) + tracker commiteado + registries; snapshot local solo como cache con caveat de frescura | Leer el estado del disco local | GitHub es la fuente de verdad (verificado: `.claude/audit-tracker-state.json` está gitignoreado y es per-máquina). El disco miente (copias viejas, sin commitear). |
| Descubrimiento de repos (firmada — híbrido) | El disco DESCUBRE candidatos → propone al roster → el humano confirma → GitHub provee el estado | Solo lista a mano; solo escaneo de disco como fuente; solo descubrimiento por org de GitHub | Honra "no mantener lista a mano" (el disco descubre) SIN el defecto de la vista per-máquina: el roster canónico es estable entre máquinas y el estado sale de GitHub, no del disco. |
| Verificación mecánica de coherencia (C4) | **Chequeo anclado en PUNTERO, no en léxico** — la cabecera debe *remitir* a §6, y las dos vistas (artefacto y tracker) deben coincidir en seis campos | Patrones léxicos sobre la prosa («¿dice "sin verificar"?»); comparar sólo fecha y contador | Un chequeo léxico daría **ROJO sobre la propia nota que documenta un drift ya corregido** —la cabecera contiene hoy esa frase dentro de su historial— y el único modo de ponerlo verde sería **borrar esa evidencia**. Anclar en la presencia del link es mecánico, sin vocabulario e inmune a narración. Los seis campos salen de una medición: el drift del 2026-08-05 vivía en `deuda`, `CHANGELOG` y `plan`, que una versión más chica del cable no miraba. |
| Salida (firmada) | Worklist priorizado PRIMERO + panel HTML supeditado a él | Solo worklist; solo panel | HTML aceptado con salvaguarda anti-"dashboard bonito": arriba va el worklist accionable, cada rojo linkea a la evidencia/comando, etiquetas fresco/vencido visibles. Empuja a actuar, no a admirar. |
| Taxonomía de proyectos (ratificada 2026-07-23) | Clases `propio` / `vendored` / `desconocido`; class inválida cae a `desconocido`, se lista aparte y jamás se audita como propio | Sin clasificación | El roster mezcla repos propios con vendorizados; sin clase, la cartera auditaría lo ajeno. Fallback conservador. |
| Filtro de corrida (ratificada 2026-07-23) | `/cartera [proyecto \| clase de urgencia]` vía `$ARGUMENTS` — opcional | Corrida siempre-completa | Poder mirar UN proyecto o UNA clase sin recorrer toda la flota. |
| Umbral de frescura (ratificada 2026-07-23) | 14 días desde la última auditoría, configurable; pasado el umbral (o con commits posteriores a la auditoría) ⇒ VENCIDO | Frescura sin cuantificar | «Fresco» sin número no es verificable — la regla de honestidad exige un umbral. |
| Marcador de firma (ratificada 2026-07-23) | La convención del taller: `✅ validado` del dueño (o review aprobado) como señal de firma en PRs | Convención propia | cartera LEE la señal que `/orquestar` ya usa; jamás la emite. |
| Distribución (ratificada 2026-07-23) | Catálogo único `fede-tools` (marketplace de `claude-audit-tracker`); cartera NO declara marketplace propio | Marketplace propio | Evita colisiones de catálogo; un solo lugar de instalación para el taller. Antes vivía solo en el README. |

## 5. Fuera de alcance (v1)

- No audita código ni docs de ningún proyecto — para eso, remite a `/audit-tracker` en el repo.
- No ejecuta encargos, no abre/mergea PRs, no escribe en ningún repo (salvo el propio archivo de roster).
- No prioriza ENTRE tareas de un mismo repo a nivel fino — eso es del tracker de ese repo; `cartera` prioriza entre proyectos.
- No descubre repos por org de GitHub en v1 (el descubrimiento es por disco + confirmación).

## 6. Criterios de aceptación

> Verificados el 2026-07-23 con corridas reales contra la flota — evidencia: `docs/audits/c3-bateria-2026-07-23.md` (transcripts en `c3-corridas/`). La marca la firma el merge del dueño del PR #8.

- [x] Con un roster de ≥3 repos de prueba (uno con PR esperando firma, uno con auditoría roja, uno limpio), el worklist los rankea y ubica el trabajo urgente arriba, con evidencia trazable a su fuente (issue/PR/tracker).
- [x] Un repo cuyo tracker/estado está vencido aparece como "evidencia VENCIDA — corré /audit-tracker acá", NUNCA como verde (repo de prueba con snapshot stale sembrado).
- [x] `/cartera-roster` descubre un repo nuevo sembrado en el disco y lo PROPONE sin sumarlo hasta la confirmación del humano.
- [x] Corrida en dos "máquinas" (dos carpetas con distinto contenido en disco pero el mismo roster), la vista de cartera es la MISMA (el roster manda, no el disco).
- [x] El panel HTML abre con el worklist accionable arriba y cada ítem rojo linkea a su evidencia o comando; ninguna acción de escritura sobre repos ajenos ocurre en toda la corrida.

## 7. Plan de construcción

1. **S01 — Esqueleto:** plugin `cartera@fede-tools` instalable, comandos placeholder → `/plugin install` funciona.
2. **S02 — Roster:** `/cartera-roster` (descubrimiento por disco + confirmación + archivo de roster canónico) → criterio 3.
3. **S03 — Lectura de la capa dura:** GitHub (issues/PRs) + tracker commiteado + registries, con la regla de frescura → criterios 1 y 2.
4. **S04 — Priorización cross-proyecto:** el worklist rankeado entre proyectos → criterio 1 completo; verificación de invariancia entre máquinas → criterio 4.
5. **S05 — Panel HTML e integración:** panel worklist-first con salvaguarda anti-dashboard; publicación → criterio 5.

## 8. Referencias

- `~/Developer/tools/claude-audit-tracker` — `hooks/state.js` (parser del snapshot), el contrato "GitHub es verdad, el snapshot es cache", estructura de plugin y marketplace, formato del tracker HTML.
- README del audit-tracker, sección "Estado entre sesiones" — `.claude/audit-tracker-state.json` gitignoreado, per-máquina.
- Análisis del 2026-07-17 (workflow multi-agente) — `cartera` como la herramienta #1 de altitud de cartera; el hueco de portafolio es el más fuerte del mapa.
