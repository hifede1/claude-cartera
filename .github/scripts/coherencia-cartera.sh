#!/usr/bin/env bash
# coherencia-cartera.sh — el cable de C4.
#
# `cartera` tiene DOS vistas derivadas de un mismo estado:
#   docs/audits/claude-cartera-estado.json   (el artefacto que audit-tracker emite)
#   docs/audits/claude-cartera-tracker.html  (el panel que el humano lee)
# y un PLANO —docs/FICHA.md— que afirma cosas sobre sí mismo.
#
# Hasta el 2026-08-07 nada de eso lo miraba nadie, y se cobró DOS veces en el
# mismo día:
#
#   1. La cabecera de FICHA decía «en texto, sin verificar» mientras §6
#      declaraba los cinco criterios verificados con corridas reales y firma
#      del PR #8. Trece días contradiciéndose. (encargo #11 → PR #12)
#   2. El bookkeeping que cerró ESA corrida movió `LAST_AUDIT` del tracker sin
#      traer la deuda ni la entrada de CHANGELOG que la respaldara. El agente
#      creó drift mientras cerraba una corrida sobre drift. (#14 → PR #15)
#
# El segundo lo encontró un PASE ADVERSARIAL atacando este mismo cable cuando
# todavía no existía — y encontró además que la versión propuesta del cable
# NO LO HABRÍA DETECTADO. De ahí salen los seis campos del chequeo 2.
#
# ── DOS REGLAS DE DISEÑO, las dos aprendidas fallando ────────────────────
#
#   FRENAR ≠ FALLAR. Precondición ausente o vista no evaluable → exit 2, con
#   motivo. Jamás verde silencioso. Por eso NO usa `set -e`: un chequeo que
#   muere a mitad se ve igual que uno que pasa.
#
#   ANCLAR EN LA ESTRUCTURA, JAMÁS EN EL VOCABULARIO. El chequeo 1 mira la
#   PRESENCIA DE UN LINK, no si la prosa «suena a verificado». La versión
#   léxica se descartó con evidencia: la cabecera contiene hoy la frase «en
#   texto, sin verificar» DENTRO de la nota que documenta el drift corregido,
#   así que un chequeo de palabras daría ROJO sobre el documento correcto —
#   y el único modo de ponerlo verde sería BORRAR la evidencia del drift.
#   Un cable que presiona a destruir el registro es peor que no tener cable.
#
# Usa grep/awk POSIX y jq: corre en cualquier runner sin instalar nada.
#
# Uso: coherencia-cartera.sh [ruta-del-repo]     (default: .)

set -uo pipefail
export LC_ALL=C

REPO="${1:-.}"
FICHA="$REPO/docs/FICHA.md"
ESTADO="$REPO/docs/audits/claude-cartera-estado.json"
TRACKER="$REPO/docs/audits/claude-cartera-tracker.html"
fallas=0

echo "═══ Coherencia de cartera (C4) ═══"
echo

for req in "$FICHA" "$ESTADO" "$TRACKER"; do
  if [ ! -f "$req" ]; then
    echo "⛔ FRENA · no existe: ${req#$REPO/}"
    echo "   Esto NO es un verde: el chequeo no pudo correr."
    exit 2
  fi
done
if ! command -v jq >/dev/null 2>&1; then
  echo "⛔ FRENA · falta jq"; exit 2
fi
echo "plano: ${FICHA#$REPO/}   vistas: ${ESTADO#$REPO/} · ${TRACKER#$REPO/}"
echo

# ── CHEQUEO 1 · LA CABECERA NO CONTRADICE A §6 ──────────────────────────
# BIDIRECCIONAL, y esa es la mitad que importa. El drift real de 2026-08-05
# fue SUB-declarar (decir «sin verificar» estando verificado), que es la
# dirección INOCUA. La peligrosa es la contraria —afirmar verificado con
# criterios abiertos— y es la que un chequeo unidireccional dejaría libre.
#
# La cabecera es el bloque de líneas `^> ` contiguas del principio; §6 se
# extrae por su encabezado. El vínculo que se exige es el LINK a §6, que es
# lo que la corrección del 2026-08-05 eligió naturalmente: «se corrige
# REMITIENDO a §6 en vez de repetir su contenido — duplicarlo es lo que la
# hizo derivar».
printf '1· la cabecera no contradice a §6 ... '
cabecera=$(awk '/^# /{f=1;next} f&&/^> /{print;next} f&&NF&&!/^> /{exit}' "$FICHA")
sec6=$(awk '/^## 6\./{f=1;next} f&&/^## /{exit} f' "$FICHA")
if [ -z "$cabecera" ] || [ -z "$sec6" ]; then
  echo "⛔ FRENA"
  echo "     no pude extraer la cabecera y/o §6 de ${FICHA#$REPO/}."
  echo "     Esto NO es un verde: el chequeo 1 no tuvo qué comparar."
  exit 2
fi
abiertos=$(printf '%s\n' "$sec6" | grep -c '^- \[ \]')
marcados=$(printf '%s\n' "$sec6" | grep -c '^- \[x\]')
if [ $((abiertos + marcados)) -eq 0 ]; then
  echo "⛔ FRENA"
  echo "     §6 no expone criterios evaluables (\`- [x]\` / \`- [ ]\`)."
  echo "     Esto NO es un verde: el chequeo 1 no pudo evaluar nada."
  exit 2
fi
# El puntero: un link markdown a §6, en cualquiera de sus formas de ancla.
tiene_link=$(printf '%s\n' "$cabecera" | grep -c '(#6-criterios-de-aceptaci')
if [ "$abiertos" -eq 0 ] && [ "$tiene_link" -eq 0 ]; then
  echo "✗ FALLA"
  echo "     §6 tiene sus $marcados criterios en [x] y la cabecera NO remite a §6."
  echo "     Sin el puntero, la cabecera vuelve a ser una afirmación suelta sobre"
  echo "     el estado — que es exactamente como derivó trece días en 2026-07/08."
  fallas=$((fallas + 1))
elif [ "$abiertos" -gt 0 ] && [ "$tiene_link" -gt 0 ]; then
  echo "✗ FALLA"
  echo "     §6 tiene $abiertos criterio(s) en [ ] y la cabecera remite a §6 como si"
  echo "     estuviera cerrado. **Sobre-declarar es la dirección peligrosa**: un"
  echo "     lector —o batuta en su precondición— lee un verde que no existe."
  fallas=$((fallas + 1))
else
  echo "✓ ($marcados en [x] · $abiertos en [ ] · puntero: $tiene_link)"
fi

# ── CHEQUEO 2 · LAS DOS VISTAS COINCIDEN ────────────────────────────────
# SEIS campos, y los tres últimos existen por una medición: el drift del
# 2026-08-05 vivía justo ahí. Un chequeo de los tres primeros habría dado
# VERDE sobre él.
#
# Se cuentan OCURRENCIAS (`grep -o | wc -l`), no LÍNEAS (`grep -c`): dos
# entradas en una misma línea son JS válido y `grep -c` las cuenta como una.
# Lección pagada en claude-batuta S20.
printf '2· tracker == artefacto ............. '
t_audit=$(grep -m1 "^const LAST_AUDIT" "$TRACKER" | sed "s/.*'\([^']*\)'.*/\1/")
t_closed=$(grep -m1 '^const CLOSED_COUNT' "$TRACKER" | grep -oE '[0-9]+' | head -1)
if [ -z "$t_audit" ] || [ -z "$t_closed" ]; then
  echo "⛔ FRENA"
  echo "     no pude leer LAST_AUDIT o CLOSED_COUNT del tracker."
  echo "     Esto NO es un verde: el chequeo 2 no pudo comparar nada."
  exit 2
fi
# `index()` y NO regex: la variable llevaba `\[` escapado y awk la procesaba
# como escape de `-v`, rompiendo el match con un error de sintaxis que el
# script se comía. El síntoma fue peor que el error: `DEBT` devolvía 0 y el
# cable acusaba un drift INEXISTENTE contra un repo que estaba sano.
# Un extractor roto no da error: da un número plausible y equivocado.
# Y el `];` puede venir EN LA MISMA LÍNEA: `const PLAN = [];` es un bloque
# vacío legítimo. Sin ese caso, el extractor no encontraba nunca su cierre y
# seguía contando hasta el final del archivo — devolvía 5 donde había 0.
# Segundo número plausible y falso del mismo extractor, encontrado corriéndolo.
bloque() {
  awk -v ini="const $1 = [" '
    index($0, ini)==1 { if (index($0, "];")) exit; f=1; next }
    f && /^\];/ { exit }
    f
  ' "$TRACKER"
}
t_bloques=$(grep -oE "id:[[:space:]]*'c[0-9]+'" "$TRACKER" | wc -l | tr -d ' ')
t_debt=$(bloque DEBT | grep -oE "\{[[:space:]]*t[[:space:]]*:" | wc -l | tr -d ' ')
t_plan=$(bloque PLAN | grep -oE "\{[[:space:]]*[a-z]+[[:space:]]*:" | wc -l | tr -d ' ')
t_cl=$(bloque CHANGELOG | grep -oE "f:'[0-9-]+'" | grep -oE '[0-9-]{10}' | sort | tail -1)

f_audit=$(jq -r '.last_audit // empty' "$ESTADO")
f_closed=$(jq -r '.closed_count // empty' "$ESTADO")
f_bloques=$(jq -r '.bloques | length' "$ESTADO")
f_debt=$(jq -r '.deuda | length' "$ESTADO")
f_plan=$(jq -r '.plan | length' "$ESTADO")

probs=""
[ "$t_audit"   != "$f_audit"   ] && probs="$probs\n     LAST_AUDIT   · tracker $t_audit · artefacto $f_audit"
[ "$t_closed"  != "$f_closed"  ] && probs="$probs\n     CLOSED_COUNT · tracker $t_closed · artefacto $f_closed"
[ "$t_bloques" != "$f_bloques" ] && probs="$probs\n     bloques      · tracker $t_bloques · artefacto $f_bloques"
[ "$t_debt"    != "$f_debt"    ] && probs="$probs\n     deuda/DEBT   · tracker $t_debt · artefacto $f_debt"
[ "$t_plan"    != "$f_plan"    ] && probs="$probs\n     plan/PLAN    · tracker $t_plan · artefacto $f_plan"
# LAST_AUDIT tiene que estar RESPALDADO: si la vista dice «auditado el X», su
# propio CHANGELOG tiene que registrar algo de ese día. Una fecha sin registro
# es una afirmación sin respaldo — el drift exacto que 926becf introdujo.
if [ -z "$t_cl" ]; then
  probs="$probs\n     CHANGELOG    · sin entradas fechadas legibles"
elif [ "$t_cl" \< "$t_audit" ]; then
  probs="$probs\n     CHANGELOG    · LAST_AUDIT dice $t_audit y la última entrada es $t_cl — fecha SIN RESPALDO"
fi

if [ -n "$probs" ]; then
  echo "✗ FALLA"
  echo "     las dos vistas del mismo estado divergen:"
  printf '%b\n' "${probs#\\n}"
  echo "     Corregirlo a mano no cierra esto: el cable existe para que no vuelva a envejecer solo."
  fallas=$((fallas + 1))
else
  echo "✓ ($t_audit · $t_closed cierres · $t_bloques bloques · $t_debt deudas · $t_plan plan · CHANGELOG $t_cl)"
fi

# ── CHEQUEO 3 · §4 ES LA FUENTE, DECISIONS ES SU VISTA (C5) ─────────────
# `FICHA §4` y `const DECISIONS` del tracker registran lo MISMO: las decisiones
# técnicas del proyecto. Hasta el 2026-08-07 nadie los cruzaba, y ya habían
# derivado — en las dos direcciones:
#
#   · 5 filas de §4 sin entrada en DECISIONS (Verificación mecánica C4,
#     Taxonomía, Filtro, Umbral, Distribución)
#   · `F4` con TEXTO MUERTO: decía «drift a corregir en C2» quince días
#     después de que C2 cerrara (4abbb52). Sobrevivió a cuatro commits
#     posteriores, tres de ellos re-auditorías. Nadie lo vio porque nadie
#     lo miraba.
#
# La jerarquía la fija `030`: §4 es la FUENTE —vive en el documento firmado—
# y DECISIONS es una VISTA DERIVADA. Si divergen, la que miente es la vista.
#
# ANCLA EN ESTRUCTURA, jamás en léxico: cardinalidad + mapeo de ids. Comparar
# el TEXTO sería medir contenido, que este cable declara fuera de su alcance
# en tres lugares distintos.
printf '3· §4 == DECISIONS (fuente vs vista) '
sec4=$(awk '/^## 4\./{f=1;next} f&&/^## /{exit} f' "$FICHA")
# El header y el separador de la tabla no son decisiones.
filas4=$(printf '%s\n' "$sec4" | grep -E '^\| ' | grep -vE '^\| Decisión|^\|[[:space:]]*-' | wc -l | tr -d ' ')
dec=$(bloque DECISIONS | grep -oE "\{[[:space:]]*id[[:space:]]*:" | wc -l | tr -d ' ')
if [ -z "$sec4" ] || [ "$filas4" -eq 0 ]; then
  echo "⛔ FRENA"
  echo "     §4 no expone filas de decisión evaluables."
  echo "     Esto NO es un verde: el chequeo 3 no pudo comparar nada."
  exit 2
fi
if [ "$dec" -eq 0 ]; then
  echo "⛔ FRENA"
  echo "     no pude extraer 'const DECISIONS' del tracker."
  echo "     Esto NO es un verde: el chequeo 3 no tuvo vista que comparar."
  exit 2
fi
if [ "$filas4" != "$dec" ]; then
  echo "✗ FALLA"
  echo "     la vista no refleja a su fuente:"
  echo "       §4 (FUENTE) ...... $filas4 decisiones"
  echo "       DECISIONS (vista)  $dec entradas"
  echo "     §4 vive en el documento firmado y manda. Si la vista tiene menos,"
  echo "     hay decisiones que el panel no muestra; si tiene más, muestra"
  echo "     decisiones que el contrato no registra."
  fallas=$((fallas + 1))
else
  echo "✓ ($filas4 decisiones · vista al día)"
fi

# ── LÍMITE DECLARADO, porque un límite callado es el cartel de siempre ───
# Estos dos chequeos miden ESTRUCTURA y CARDINALIDAD, no CONTENIDO. Un
# tracker con los seis campos al día y textos que mienten pasa. Una cabecera
# con el link puesto y una prosa equivocada pasa. Eso es JUICIO, y el juicio
# es de la re-auditoría y del dueño. El cable obliga a MIRAR; no dictamina.

echo
if [ "$fallas" -eq 0 ]; then
  echo "VERDE · las vistas coinciden y el plano no se contradice"
  exit 0
fi
echo "ROJO · $fallas de 3 chequeos en falla"
exit 1
