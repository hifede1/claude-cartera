# cartera — plugin de Claude Code

La vista de toda tu flota. Recorre **todos** tus proyectos y te devuelve **un worklist priorizado entre ellos** — dónde meter la próxima hora — leyendo solo evidencia dura que ya existe. Estrictamente **read-only**: no audita código, no ejecuta encargos, no escribe en ningún repo. Complementa al [audit-tracker](https://github.com/hifede1/claude-audit-tracker): el audit-tracker mira una obra a la vez; `cartera` mira todas.

## Comandos

- **`/cartera`** — lee el roster, cruza la capa dura de cada proyecto (GitHub issues/PRs, tracker commiteado, registries) y emite el worklist priorizado + panel HTML opcional. Lo que no puede confirmar con evidencia fresca lo marca **"evidencia VENCIDA — corré /audit-tracker acá"**, nunca un verde cacheado.
- **`/cartera-roster`** — descubre proyectos por disco, los clasifica (`propio` / `vendored` / `desconocido`), te los propone, y solo con tu confirmación los suma al roster canónico.

## Principios

- **El roster manda, no el disco.** La lista de proyectos sale de `~/.claude/cartera-roster.json`; `/cartera` lee de ahí, no de un escaneo. Con el mismo roster, la cartera se ve igual en todas tus máquinas (sincronizá ese archivo como cualquier dotfile).
- **GitHub es la fuente de verdad.** El snapshot local del audit-tracker es cache de arranque, con su antigüedad declarada.
- **Nunca un verde falso.** La honestidad fresco-vs-vencido es el producto.
- **Descubrir propone; el humano confirma.** Ninguna alta al roster entra sin tu OK.

## Instalación

`cartera` no declara su propio marketplace: se instala desde el catálogo único `fede-tools` (en el repo del audit-tracker) para evitar colisiones de nombre.

```
/plugin marketplace add hifede1/claude-audit-tracker
/plugin install cartera@fede-tools
```

## Diseño

El contrato de construcción está en [`docs/FICHA.md`](docs/FICHA.md).

## Licencia

MIT
