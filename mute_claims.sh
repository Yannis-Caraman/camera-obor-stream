#!/usr/bin/env bash
# Pune pe mut (silence) segmentele cu muzică revendicată dintr-un video RAW,
# înainte să intre în live. Video-ul NU se re-encodează (copy), doar sunetul.
#
# Folosire:
#   ./mute_claims.sh input.mp4 output.mp4 "4:40:50-4:41:51" "7:14:25-7:15:28" ...
#
# Timpii sunt din fișierul RAW (nu din live-ul de 12h, vezi README din mesaj).
# Se adaugă automat PAD secunde înainte și după fiecare segment,
# pentru că intervalele Content ID sunt aproximative.

set -euo pipefail

PAD="${PAD:-5}"

if [ "$#" -lt 3 ]; then
  echo "Folosire: $0 input.mp4 output.mp4 \"H:MM:SS-H:MM:SS\" [...]" >&2
  exit 1
fi

IN="$1"; OUT="$2"; shift 2

to_sec() {
  local t="$1" h=0 m=0 s=0
  IFS=: read -r a b c <<< "$t"
  if [ -n "${c:-}" ]; then h=$a; m=$b; s=$c
  elif [ -n "${b:-}" ]; then m=$a; s=$b
  else s=$a; fi
  echo $(( 10#$h * 3600 + 10#$m * 60 + 10#$s ))
}

EXPR=""
for seg in "$@"; do
  start=$(to_sec "${seg%-*}")
  end=$(to_sec "${seg#*-}")
  start=$(( start - PAD )); [ "$start" -lt 0 ] && start=0
  end=$(( end + PAD ))
  EXPR="${EXPR:+$EXPR+}between(t,$start,$end)"
  echo "Mut: ${start}s -> ${end}s"
done

ffmpeg -hide_banner -y -i "$IN" \
  -map 0:v -map 0:a \
  -c:v copy \
  -af "volume=enable='$EXPR':volume=0" \
  -c:a aac -b:a 160k \
  "$OUT"

echo "Gata: $OUT"
