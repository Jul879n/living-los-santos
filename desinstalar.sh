#!/usr/bin/env bash
# Living Los Santos: desinstalador (Linux / Steam Deck / Proton / Heroic).
# Uso: ./desinstalar.sh --juego DIR [--respaldo DIR] [--simular] [--si]
# Restaura el respaldo más reciente que no se haya restaurado (o el indicado): borra lo que el instalador creó y
# devuelve lo que reemplazó, verificando cada archivo por SHA256. Los archivos de estado que el mod crea al jugar
# (scripts/ViIA.poli, ViIA.mem, ViIA.dano, ViIA.pand, ViIA.coima, ViDelitos.estado, ViMods.log...) no se tocan.
set -euo pipefail
G=""; B=""; SIM=0; SI=0
while [ $# -gt 0 ]; do
  case "$1" in
    --juego) G="$2"; shift ;; --respaldo) B="$2"; shift ;; --simular) SIM=1 ;; --si) SI=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; exit 2 ;;
  esac; shift
done
alto() { echo "  [ERROR] $*" >&2; exit 1; }
[ -n "$G" ] || { [ $SI = 1 ] && alto "Indica --juego"; read -r -p "Ruta de la carpeta del juego (donde está GTA5.exe): " G; }
[ -f "$G/GTA5.exe" ] || alto "En «$G» no hay GTA5.exe."
G="$(cd "$G" && pwd)"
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
if [ -z "$B" ]; then
  B="$(find "$G/LivingLosSantos-respaldo" -mindepth 1 -maxdepth 1 -type d ! -name '*.restaurado' 2>/dev/null | sort | tail -1)"
fi
[ -n "$B" ] && [ -f "$B/lista.tsv" ] || alto "No hay respaldo pendiente en $G/LivingLosSantos-respaldo."
echo "== Restaurando $B$([ $SIM = 1 ] && echo ' (SIMULACIÓN)')"
n=0
# en orden inverso: lo último instalado es lo primero que se deshace
while IFS=$'\t' read -r accion rel h; do
  case "$accion" in
    creado)
      echo "  borrar    $rel"
      [ $SIM = 1 ] || rm -f "$G/$rel" ;;
    reemplazado)
      [ -f "$B/archivos/$rel" ] || alto "Falta $B/archivos/$rel en el respaldo."
      echo "  restaurar $rel"
      if [ $SIM = 0 ]; then
        mkdir -p "$G/$(dirname "$rel")"
        case "$rel" in mods/*) mv -f "$B/archivos/$rel" "$G/$rel" ;; *) cp -p "$B/archivos/$rel" "$G/$rel" ;; esac
        [ "$(sha256sum "$G/$rel" | cut -d' ' -f1)" = "$h" ] || alto "SHA256 de $rel no coincide tras restaurar."
      fi ;;
    *) continue ;;
  esac
  n=$((n + 1))
done < <(tac "$B/lista.tsv")
[ $SIM = 1 ] && { echo "== Simulación: $n acciones; no se cambió nada."; exit 0; }
find "$G/mods" -name '*.lls-nuevo' -delete 2>/dev/null || true
mv "$B" "$B.restaurado"
echo "== Listo: $n archivos restaurados o borrados y verificados. Respaldo marcado como $B.restaurado"
