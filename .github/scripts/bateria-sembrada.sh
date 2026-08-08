#!/usr/bin/env bash
# bateria-sembrada.sh — verifica que el CABLE DETECTA.
#
# El criterio de aceptación de un cable NO es «el chequeo pasa» sino **que
# FALLE cuando debe**. Un chequeo que nunca se vio fallar es una intención con
# formato de comando.
#
# Esta batería siembra el defecto y exige el veredicto correcto. Corre en cada
# PR junto al chequeo, así la garantía no es histórica sino vigente: si alguien
# rompe la detección, esto se pone rojo aunque el repo esté sano.
#
# ── LOS ESPEJOS NO SON DECORACIÓN ───────────────────────────────────────
# Por cada escenario que exige ROJO hay uno que exige VERDE ante el caso
# legítimo parecido. Sin espejos, un «endurecimiento» futuro del chequeo
# pasaría inadvertido — y en este cable el espejo es CRÍTICO: la cabecera de
# `FICHA.md` contiene hoy la frase «en texto, sin verificar» DENTRO de la nota
# que documenta un drift ya corregido. Un chequeo léxico daría ROJO sobre el
# documento correcto, y el único modo de ponerlo verde sería BORRAR esa nota.
# El espejo `s_frase_en_nota_historica` existe para que nadie vuelva a
# intentarlo.
#
# Códigos exigidos:  0 = VERDE · 1 = ROJO (detectó) · 2 = FRENA (no evaluó)
#
# Uso: bateria-sembrada.sh [ruta-del-repo]     (default: .)

set -uo pipefail
export LC_ALL=C

REPO="${1:-.}"
CABLE="$REPO/.github/scripts/coherencia-cartera.sh"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fallas=0; corridos=0

[ -x "$CABLE" ] || { echo "⛔ FRENA · no encuentro el cable ejecutable en $CABLE"; exit 2; }

escenario() {
  local nombre="$1" esperado="$2" pista="$3"; shift 3
  corridos=$((corridos + 1))
  local caja="$TMP/caja-$corridos"
  rm -rf "$caja"; mkdir -p "$caja/.github/scripts"
  cp -R "$REPO/docs" "$caja/docs"
  cp "$CABLE" "$caja/.github/scripts/"

  SEMBRAR_EN="$caja" "$@"

  local salida rc
  salida=$("$CABLE" "$caja" 2>&1); rc=$?

  printf '  %-52s ' "$nombre"
  if [ "$rc" -ne "$esperado" ]; then
    echo "✗ esperaba exit $esperado, dio $rc"
    printf '%s\n' "$salida" | sed 's/^/        /'
    fallas=$((fallas + 1)); return
  fi
  if ! printf '%s' "$salida" | grep -q "$pista"; then
    echo "✗ exit $rc correcto, pero no dijo por qué"
    echo "        esperaba encontrar: $pista"
    printf '%s\n' "$salida" | sed 's/^/        /'
    fallas=$((fallas + 1)); return
  fi
  echo "✓ exit $rc"
}

# ── sembradores ─────────────────────────────────────────────────────────
# Solo sed, grep y jq: un chequeo cuya verificación depende de herramientas
# ausentes en el runner es frágil justo donde tiene que ser firme.
edita() { sed -i.bak "$1" "$2" && rm -f "$2.bak"; }
F() { echo "$SEMBRAR_EN/docs/FICHA.md"; }
T() { echo "$SEMBRAR_EN/docs/audits/claude-cartera-tracker.html"; }
J() { echo "$SEMBRAR_EN/docs/audits/claude-cartera-estado.json"; }
jqi() { jq "$1" "$(J)" > "$(J).x" && mv "$(J).x" "$(J)"; }

s_sano() { :; }

# ── chequeo 1 ──
# El puntero desaparece con §6 cerrada: la cabecera vuelve a ser afirmación suelta.
s_sin_puntero()   { edita 's|\[§6\](#6-criterios-de-aceptación)|§6|g' "$(F)"; }
# Sobre-declarar: un criterio se abre y la cabecera sigue remitiendo como si estuviera cerrado.
# ES LA DIRECCIÓN PELIGROSA — la que un chequeo unidireccional dejaría libre.
# `awk` y NO `sed '0,/re/s///'`: esa forma de «solo la primera ocurrencia» es
# GNU y el sed de macOS la ignora en silencio. El escenario NO SEMBRABA NADA y
# el cable daba verde sobre un archivo intacto — un escenario que no siembra
# certifica un arreglo que no está hecho, que es el modo de falla más peligroso
# de una batería: se ve idéntico a uno que pasa.
s_sobredeclara() {
  awk 'BEGIN{d=0} /^- \[x\]/ && !d {sub(/\[x\]/,"[ ]"); d=1} {print}' "$(F)" > "$(F).x" \
    && mv "$(F).x" "$(F)"
}

# ── chequeo 2 · un escenario por campo ──
# Si uno solo cubriera varios, el día que el cable dejara de mirar uno los otros lo taparían.
s_audit()    { edita "s/^const LAST_AUDIT = '[^']*';/const LAST_AUDIT = '2020-01-01';/" "$(T)"; }
s_closed()   { edita 's/^const CLOSED_COUNT = [0-9]*;/const CLOSED_COUNT = 1;/' "$(T)"; }
s_bloques()  { jqi '.bloques += [{"id":"c99","nombre":"sembrado","zona":"x","estado":"hecho","pendientes":[]}]'; }
s_deuda()    { jqi '.deuda += ["entrada sembrada que el tracker no tiene"]'; }
s_plan()     { jqi '.plan += ["C9 sembrada"]'; }
# La fecha sin respaldo: LAST_AUDIT afirma un día que el CHANGELOG no registra.
# Es EXACTAMENTE el drift que 926becf introdujo el 2026-08-05.
s_cl_sin_respaldo() { edita "s/^const LAST_AUDIT = '[^']*';/const LAST_AUDIT = '2099-01-01';/" "$(T)"
                      jqi '.last_audit = "2099-01-01"'; }

# ── ESPEJOS: tienen que dar VERDE ──
# 1. La frase «sin verificar» DENTRO de la nota histórica, con el puntero puesto.
#    Si algún día alguien "endurece" el chequeo a búsqueda léxica, este escenario
#    se pone rojo y lo delata. Es el guardián de la evidencia del drift.
s_frase_en_nota_historica() {
  edita 's|^> \*\*Estado: VIGENTE\*\*|> **Estado: VIGENTE**\n> *Nota: hasta 2026-08-05 esto decía «en texto, sin verificar» y contradecía a §6.*|' "$(F)"; }
# 2. Cambiar una sección que la cabecera NO referencia no puede disparar nada.
s_otra_seccion() { edita 's|^## 3\. Funciones|## 3. Funciones\n\n- línea sembrada en §3, que la cabecera no referencia.|' "$(F)"; }

# ── FRENOS: exit 2, jamás verde silencioso ──
s_sin_tracker() { rm -f "$(T)"; }
s_sin_criterios() { edita 's/^- \[x\] /- /' "$(F)"; }


# ── SIEMBRA DEL CHEQUEO 3 · §4 (fuente) vs DECISIONS (vista) ────────────
# Un escenario por DIRECCIÓN: si uno solo cubriera las dos, el día que el
# cable dejara de mirar una, la otra lo taparía.
# ⚠️ ACOTADO AL BLOQUE `DECISIONS`, y no es detalle: la primera versión
# anclaba en `{id:` a secas y borró una entrada de `DATA` —que también usa
# `id:`— así que el escenario NO SEMBRABA NADA en la vista que decía sembrar
# y el cable daba VERDE. Tercera vez que un sembrador de esta batería apunta
# al lugar equivocado y certifica un arreglo que no está hecho.
s_dec_faltante() {  # la vista pierde una entrada → ROJO
  awk '
    /^const DECISIONS = \[/ { dentro=1; print; next }
    dentro && /^\];/        { dentro=0; print; next }
    dentro && /\{[[:space:]]*id[[:space:]]*:/ && !borrada { borrada=1; next }
    { print }
  ' "$(T)" > "$(T).x" && mv "$(T).x" "$(T)"
}
s_fila4_sin_entrada() {  # la fuente suma una fila y la vista no → ROJO
  awk '/^\| Forma \(firmada\)/{print "| Sembrada | x | x | x |"} {print}' "$(F)" > "$(F).x" \
    && mv "$(F).x" "$(F)"
}

# EL ESPEJO, y es el que protege de un cable demasiado goloso: cambiar el
# TEXTO de una entrada sin tocar cardinalidad ni ids tiene que dar VERDE.
# El chequeo 3 mide ESTRUCTURA, no contenido — igual que los otros dos. Sin
# este escenario, un futuro «endurecimiento» a comparar títulos pasaría sin
# que nadie lo note, y encima sería indecidible: los títulos de §4 y de
# DECISIONS son distintos POR DISEÑO (uno es tabla, el otro panel).
s_dec_texto_distinto() {
  edita "s/t:'Forma: plugin propio, separado del audit-tracker'/t:'Forma: plugin propio (texto reescrito, misma decisión)'/" "$(T)"
}

echo "═══ Batería sembrada — ¿el cable DETECTA? ═══"
echo
echo "control (el repo sano tiene que pasar):"
escenario "repo sin sembrar" 0 "VERDE" s_sano

echo
echo "el cable tiene que ponerse ROJO (exit 1):"
escenario "§6 cerrada y la cabecera SIN puntero"            1 "NO remite a §6"     s_sin_puntero
escenario "§6 con un criterio abierto y la cabecera remite" 1 "peligrosa"          s_sobredeclara
escenario "tracker: LAST_AUDIT divergente"                  1 "LAST_AUDIT"         s_audit
escenario "tracker: CLOSED_COUNT divergente"                1 "CLOSED_COUNT"       s_closed
escenario "artefacto suma un bloque y el tracker no"        1 "bloques"            s_bloques
escenario "artefacto suma una deuda y el tracker no"        1 "deuda/DEBT"         s_deuda
escenario "artefacto suma plan y el tracker no"             1 "plan/PLAN"          s_plan
escenario "la vista DECISIONS pierde una entrada"           1 "vista no refleja"   s_dec_faltante
escenario "§4 suma una fila y la vista no la tiene"         1 "vista no refleja"   s_fila4_sin_entrada
escenario "LAST_AUDIT sin entrada de CHANGELOG que lo avale" 1 "SIN RESPALDO"      s_cl_sin_respaldo

echo
echo "el cable tiene que FRENAR, no dar verde (exit 2):"
escenario "no existe el tracker"                            2 "FRENA" s_sin_tracker
escenario "§6 sin criterios evaluables"                     2 "FRENA" s_sin_criterios

echo
echo "y NO tiene que dar falso positivo (los ESPEJOS):"
escenario "«sin verificar» en la NOTA HISTÓRICA, con puntero" 0 "VERDE" s_frase_en_nota_historica
escenario "cambia §3, que la cabecera no referencia"         0 "VERDE" s_otra_seccion
escenario "una entrada de DECISIONS cambia de TEXTO"         0 "VERDE" s_dec_texto_distinto

echo
echo "───────────────────────────────────────────────"
if [ "$fallas" -eq 0 ]; then
  echo "VERDE · $corridos/$corridos escenarios · el cable detecta lo que promete"
  exit 0
fi
echo "ROJO · $fallas de $corridos escenarios fallaron"
echo "El cable NO detecta lo que promete. Eso es peor que no tenerlo."
exit 1
