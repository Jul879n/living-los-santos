#!/usr/bin/env bash
# Living Los Santos: instalador para Linux / Steam Deck / Proton / Heroic.
# Uso: ./instalar.sh [--juego DIR] [--magic magic.dat | --claves DIR] [--euphoria RUTA] [--sin-euphoria]
#                    [--sin-textos] [--hud-gta6 RUTA] [--simular] [--forzar] [--si]
#   --juego DIR       carpeta del juego (donde está GTA5.exe); si no, se busca en Steam y Heroic y se pregunta
#   --magic RUTA      magic.dat de CodeWalker: con él y TU GTA5.exe se derivan las claves para leer los RPF
#   --claves DIR      carpeta con claves ya derivadas (aes.key, ng_keys.bin, ng_tables.bin, lut.bin)
#   --euphoria RUTA   el .oiv (o physicstasks.ymt) de «matt's Authentic Euphoria Overhaul» v1.1 que descargaste
#   --sin-euphoria    no aplica Euphoria aunque esté en la carpeta euphoria/ del paquete
#   --sin-textos      no aplica el parche de textos es-CL (solo scripts)
#   --hud-gta6 RUTA   el .oiv (o la carpeta extraída) de GTA VI-Inspired HUD 2.8.2: se copian solo sus texturas
#   --simular         revisa todo y muestra qué haría, sin escribir nada
#   --forzar          sigue aunque la build no sea 1.0.3717.0 (no recomendado)
#   --si              no pregunta (falla si necesita preguntar algo)
# Sin descargas: todo lo que falte se lista en GUIA-INSTALACION.md.
set -euo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd)"
LLS="$AQUI/herramientas/lls.py"
G=""; MAGIC=""; CLAVES=""; EUP=""; SIN_EUP=0; SIN_TXT=0; HUD6=""; SIM=0; FORZAR=0; SI=0
while [ $# -gt 0 ]; do
  case "$1" in
    --juego) G="$2"; shift ;; --magic) MAGIC="$2"; shift ;; --claves) CLAVES="$2"; shift ;;
    --euphoria) EUP="$2"; shift ;; --sin-euphoria) SIN_EUP=1 ;; --sin-textos) SIN_TXT=1 ;;
    --hud-gta6) HUD6="$2"; shift ;; --simular) SIM=1 ;; --forzar) FORZAR=1 ;; --si) SI=1 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "Opción desconocida: $1 (usa --help)" >&2; exit 2 ;;
  esac; shift
done
ok()   { echo "  [OK] $*"; }
aviso(){ echo "  [AVISO] $*"; }
alto() { echo "  [ERROR] $*" >&2; exit 1; }
paso() { echo; echo "== $*"; }

paso "Living Los Santos $(sed -n 's/^fix: //p' "$AQUI/VERSION.txt" 2>/dev/null || echo '(sin VERSION.txt)')$([ $SIM = 1 ] && echo ' — SIMULACIÓN: no se escribe nada')"
command -v python3 >/dev/null || alto "Falta python3 (Steam Deck: viene instalado; en otras distros instálalo con tu gestor de paquetes)."
python3 -c 'import sys; sys.exit(sys.version_info < (3, 8))' || alto "Se necesita Python 3.8 o más nuevo."
PY="python3 -I"
if [ -f "$AQUI/SHA256SUMS" ]; then
  (cd "$AQUI" && sha256sum --quiet -c SHA256SUMS) || alto "El paquete está incompleto o dañado (SHA256SUMS). Vuelve a descomprimirlo."
  ok "paquete íntegro (SHA256SUMS)"
fi

# ---- 1. carpeta del juego
es_juego() { [ -n "$1" ] && [ -f "$1/GTA5.exe" ]; }
buscar_juego() {
  local c vdf
  for vdf in "$HOME/.steam/steam/steamapps/libraryfolders.vdf" "$HOME/.local/share/Steam/steamapps/libraryfolders.vdf" \
             "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/libraryfolders.vdf"; do
    [ -f "$vdf" ] || continue
    while IFS= read -r c; do
      es_juego "$c/steamapps/common/Grand Theft Auto V" && { echo "$c/steamapps/common/Grand Theft Auto V"; return; }
    done < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"/\1/p' "$vdf")
  done
  # Heroic (sideload, Epic, GOG): cualquier ruta de sus JSON que contenga GTA5.exe
  $PY - "$HOME/.config/heroic" "$HOME/.var/app/com.heroicgameslauncher.hgl/config/heroic" <<'PYEOF' || true
import json, os, sys
def rutas(x):
    if isinstance(x, dict):
        for v in x.values(): yield from rutas(v)
    elif isinstance(x, list):
        for v in x: yield from rutas(v)
    elif isinstance(x, str) and x.startswith("/"): yield x
for base in sys.argv[1:]:
    for raiz, _, fs in os.walk(base):
        for f in fs:
            if not f.endswith(".json"): continue
            try: d = json.load(open(os.path.join(raiz, f), encoding="utf-8"))
            except Exception: continue
            for r in rutas(d):
                c = os.path.dirname(r) if r.lower().endswith("gta5.exe") else r
                if os.path.isfile(os.path.join(c, "GTA5.exe")): print(c); sys.exit(0)
sys.exit(1)
PYEOF
  for c in "$HOME/Games/Grand Theft Auto V" "$HOME/Games/Heroic/Grand Theft Auto V" "$HOME/Games/Heroic/GTAV"; do
    es_juego "$c" && { echo "$c"; return; }
  done
}
paso "Carpeta del juego"
[ -n "$G" ] || G="$(buscar_juego | head -1)"
if ! es_juego "$G"; then
  [ $SI = 1 ] && alto "No encontré GTA5.exe. Indica la carpeta con --juego \"/ruta/Grand Theft Auto V\"."
  read -r -p "  No encontré el juego. Escribe la ruta de la carpeta donde está GTA5.exe: " G
  es_juego "$G" || alto "En «$G» no hay GTA5.exe."
fi
G="$(cd "$G" && pwd)"; ok "$G"

# ---- 2. juego cerrado y requisitos
paso "Requisitos"
# juego abierto: se detiene si hay cualquier GTA5.exe (no se puede saber de qué carpeta es bajo Wine), salvo que la
# carpeta sea de prueba en /tmp y ese proceso no la mencione (pruebas/prueba-seca.sh con el juego real abierto).
ABIERTO="$(pgrep -fa -i 'GTA5\.exe|PlayGTAV\.exe' || true)"
if [ -n "$ABIERTO" ]; then
  case "$G" in
    /tmp/*) if printf '%s' "$ABIERTO" | grep -qF "$G/"; then alto "El juego está abierto. Ciérralo primero."; fi
            echo "  [AVISO] hay un GTA5.exe abierto de otra carpeta; se sigue porque $G es una carpeta de prueba en /tmp" ;;
    *) alto "El juego está abierto. Ciérralo primero." ;;
  esac
fi
ok "el juego está cerrado"
VER="$($PY "$LLS" version "$G/GTA5.exe" || true)"
if [ "$VER" = "1.0.3717.0" ]; then ok "GTA5.exe $VER (GTA V Legacy build 3717)"
elif [ $FORZAR = 1 ]; then aviso "GTA5.exe $VER: el pack se probó solo con 1.0.3717.0 (sigues por --forzar)"
else alto "GTA5.exe es $VER; el pack es para GTA V Legacy 1.0.3717.0 (no Enhanced). Usa --forzar bajo tu riesgo."; fi
[ -f "$G/ScriptHookV.dll" ] || alto "Falta ScriptHookV.dll (Script Hook V de Alexander Blade; ver GUIA-INSTALACION.md)."
ok "ScriptHookV.dll $($PY "$LLS" version "$G/ScriptHookV.dll" || echo '?')"
[ -f "$G/dinput8.dll" ] || aviso "No veo dinput8.dll (cargador ASI de Script Hook V). Si usas otro cargador ASI, ignora este aviso."
[ -f "$G/ScriptHookVDotNet3.dll" ] || alto "Falta ScriptHookVDotNet3.dll (Script Hook V .NET 3.7 nightly)."
SV="$($PY "$LLS" version "$G/ScriptHookVDotNet3.dll" || echo 0.0.0.0)"
case "$SV" in
  3.7.0.*) [ "${SV##*.}" -ge 211 ] 2>/dev/null && ok "ScriptHookVDotNet3 $SV" || aviso "ScriptHookVDotNet3 $SV: probado con 3.7.0 nightly 211; si algo falla, actualiza." ;;
  *) alto "ScriptHookVDotNet3 es $SV; se necesita 3.7.0 nightly (probado: nightly 211)." ;;
esac
{ [ -f "$G/ScriptHookVDotNet-Loader.asi" ] || [ -f "$G/ScriptHookVDotNet.asi" ]; } || alto "Falta ScriptHookVDotNet-Loader.asi (viene en el zip de SHVDN nightly)."
if [ -f "$G/ScriptHookVDotNet.ini" ]; then
  grep -Eiq '^ScriptsLocation *= *"?scripts"?' "$G/ScriptHookVDotNet.ini" && ok "ScriptHookVDotNet.ini: ScriptsLocation = scripts" \
    || aviso "ScriptHookVDotNet.ini no usa ScriptsLocation=\"scripts\": el mod no cargará desde otra carpeta."
else aviso "No hay ScriptHookVDotNet.ini (usa el que trae el zip de SHVDN nightly)."; fi
TXT=1; [ $SIN_TXT = 1 ] && TXT=0
if [ ! -f "$G/OpenIV.asi" ]; then
  aviso "Falta OpenIV.asi: sin él el juego no lee la carpeta mods/. Se instalan solo los scripts (sin textos ni Euphoria)."
  TXT=0; SIN_EUP=1
else ok "OpenIV.asi (carpeta mods/)"; fi
for x in GTA6Hud.dll ViExtras.dll; do
  if [ -f "$G/scripts/$x" ]; then aviso "Tienes scripts/$x: GTA6Hud/ViExtras NO son compatibles con este pack (ver GUIA-INSTALACION.md)."; fi
done

# ---- 3. Euphoria, claves y texturas: todo se revisa antes de escribir nada
if [ $SIN_EUP = 0 ] && [ -z "$EUP" ]; then
  EUP="$(find "$AQUI/euphoria" -maxdepth 2 \( -iname '*.oiv' -o -iname 'physicstasks.ymt' \) 2>/dev/null | head -1 || true)"
fi
if [ $SIN_EUP = 1 ]; then EUP=""; fi
TMPK=""; trap 'if [ -n "$TMPK" ]; then rm -rf "$TMPK"; fi' EXIT
if [ $TXT = 1 ] || [ -n "$EUP" ]; then
  paso "Textos es-CL$([ -n "$EUP" ] && echo ' + Euphoria') (revisión previa)"
  if [ -z "$CLAVES" ] && [ -n "$MAGIC" ]; then
    [ -f "$MAGIC" ] || alto "No existe $MAGIC"
    TMPK="$(mktemp -d)"; CLAVES="$TMPK/claves"
    $PY "$LLS" claves --exe "$G/GTA5.exe" --magic "$MAGIC" --salida "$CLAVES" || alto "No se pudieron derivar las claves."
  fi
  ARGS=(--juego "$G" --textos "$AQUI/textos" --claves "${CLAVES:--}")
  if [ $TXT = 0 ]; then ARGS+=(--sin-textos); fi
  if [ -n "$EUP" ]; then ARGS+=(--euphoria "$EUP"); fi
  set +e; $PY "$LLS" aplicar "${ARGS[@]}" --simular; rc=$?; set -e
  if [ $rc = 4 ]; then alto "Tus RPF están cifrados: agrega --magic /ruta/magic.dat (ver GUIA-INSTALACION.md) o usa --sin-textos."; fi
  [ $rc = 0 ] || alto "La revisión de textos falló (código $rc)."
fi
if [ -n "$HUD6" ]; then
  paso "Texturas de GTA VI-Inspired HUD (revisión previa)"
  $PY "$LLS" terceros --fuente "$HUD6" --lista "$AQUI/terceros/texturas-gta6hud.tsv" --destino "$G/scripts" --simular \
    || alto "La descarga del HUD no tiene todas las texturas esperadas (¿no es la 2.8.2?)."
fi

# ---- 4. espacio
NEC=$((60 * 1024))   # KiB
if [ $TXT = 1 ] || [ -n "$EUP" ]; then NEC=$((NEC + 3 * 1024 * 1024)); fi
LIB=$(df -Pk "$G" | awk 'NR==2 {print $4}')
[ "$LIB" -ge "$NEC" ] || alto "Poco espacio libre en el disco del juego: $((LIB / 1024)) MiB; se necesitan ~$((NEC / 1024)) MiB."
ok "espacio libre: $((LIB / 1024)) MiB"

if [ $SIM = 1 ]; then
  paso "Simulación terminada: todo está listo para instalar (no se escribió nada)."
  echo "  Se copiarían $(wc -l < "$AQUI/juego/scripts.sha256") archivos a $G/scripts$([ $TXT = 1 ] && echo ', textos es-CL a mods/')$([ -n "$EUP" ] && echo ', Euphoria a mods/update/update.rpf')$([ -n "$HUD6" ] && echo ', texturas del HUD a scripts/Hud')."
  exit 0
fi

# ---- 5. respaldo e instalación
FECHA="$(date +%Y%m%d-%H%M%S)"; B="$G/LivingLosSantos-respaldo/$FECHA"; mkdir -p "$B"
LOG="$B/instalacion.log"; exec > >(tee -a "$LOG") 2>&1
L="$B/lista.tsv"; : > "$L"
respaldar() {  # $1 = ruta relativa a la carpeta del juego; $2 = cp|mv
  local rel="$1"
  if [ -e "$G/$rel" ]; then
    mkdir -p "$B/archivos/$(dirname "$rel")"
    if [ "$2" = mv ]; then mv "$G/$rel" "$B/archivos/$rel"; else cp -p "$G/$rel" "$B/archivos/$rel"; fi
    printf 'reemplazado\t%s\t%s\n' "$rel" "$(sha256sum "$B/archivos/$rel" | cut -d' ' -f1)" >> "$L"
  else
    printf 'creado\t%s\t-\n' "$rel" >> "$L"
  fi
}
paso "Respaldo en $B"

paso "Scripts"
mkdir -p "$G/scripts"
while read -r h rel; do
  dst="scripts/$rel"
  if [ "$rel" = 0Harmony.dll ] && [ -f "$G/$dst" ]; then
    hv="$($PY "$LLS" version "$G/$dst" || echo 0)"
    if [ "$(printf '%s\n2.4.3.0\n' "$hv" | sort -V | head -1)" = 2.4.3.0 ]; then ok "0Harmony.dll $hv ya instalado (se conserva)"; continue; fi
  fi
  respaldar "$dst" cp
  mkdir -p "$G/$(dirname "$dst")"; cp "$AQUI/juego/scripts/$rel" "$G/$dst"
done < "$AQUI/juego/scripts.sha256"
(cd "$G/scripts" && grep -v '  0Harmony.dll$' "$AQUI/juego/scripts.sha256" | sha256sum --quiet -c -) || alto "SHA256 de scripts no coincide tras copiar."
ok "$(wc -l < "$AQUI/juego/scripts.sha256") archivos copiados y verificados (SHA256)"

if [ -n "$HUD6" ]; then
  paso "Texturas de GTA VI-Inspired HUD (desde tu descarga)"
  while IFS=$'\t' read -r dest _ _; do case "$dest" in \#*|"") continue ;; esac; respaldar "scripts/$dest" cp; done < "$AQUI/terceros/texturas-gta6hud.tsv"
  $PY "$LLS" terceros --fuente "$HUD6" --lista "$AQUI/terceros/texturas-gta6hud.tsv" --destino "$G/scripts" || alto "Fallo al copiar texturas."
fi

if [ $TXT = 1 ] || [ -n "$EUP" ]; then
  paso "Textos es-CL$([ -n "$EUP" ] && echo ' + Euphoria') en mods/ (minutos; los RPF originales no se tocan)"
  $PY "$LLS" aplicar "${ARGS[@]}" --lista "$B/rpf-nuevos.tsv"
  while IFS=$'\t' read -r rel h; do
    respaldar "mods/$rel" mv
    mv "$G/mods/$rel.lls-nuevo" "$G/mods/$rel"
    [ "$(sha256sum "$G/mods/$rel" | cut -d' ' -f1)" = "$h" ] || alto "SHA256 de mods/$rel no coincide."
    ok "mods/$rel (SHA256 $h)"
  done < "$B/rpf-nuevos.tsv"
fi

paso "Listo"
echo "  Respaldo y registro: $B"
echo "  En el juego: idioma Español (México) y, si usas mando, mando Xbox. La guía está en el menú de pausa → «GUÍA DE LIVING LOS SANTOS» (si tu versión la incluye)."
echo "  Para desinstalar: ./desinstalar.sh --juego \"$G\""
