#!/usr/bin/env bash
# uso: compose.sh <pasta dos quadros de render.py> ; gera preview/*.mp4 e a prancha
set -e
F=$(cd "$1" && pwd); P="$(cd "$(dirname "$0")" && pwd)/preview"; T=$(mktemp -d); cd "$T"
cp /c/Windows/Fonts/arialbd.ttf f.ttf
X="-c:v libx264 -preset slow -crf 16 -pix_fmt yuv420p -r 60"
declare -A T0=([tap]=-0.10 [charge]=0 [release]=-0.30) NAME=([tap]="1 TOQUE" [charge]="2 CARGA" [release]="3 SOLTAR CARREGADO")
txt="drawtext=fontfile=f.ttf:fontcolor=white:borderw=3:bordercolor=0x10202c"
# clip <clean|game> <estado> : real (1 a cada 4 quadros) e lento (todos) a 60 FPS, com relogio
for w in clean game; do for s in tap charge release; do
  lab() { echo "$txt:fontsize=34:x=30:y=26:text='${NAME[$s]}  $1',$txt:fontsize=30:x=30:y=72:text='%{eif\:(n/$2+(${T0[$s]}))*1000\:d} ms'"; }
  ffmpeg -v error -y -framerate 240 -i "$F/${w}_${s}_%04d.jpg" -vf "select='not(mod(n,4))',setpts=N/60/TB,$(lab 'velocidade real' 60)" $X ${w}_${s}_1.mp4
  ffmpeg -v error -y -framerate 60 -i "$F/${w}_${s}_%04d.jpg" -vf "$(lab '0.25x' 240)" $X ${w}_${s}_4.mp4
done; done
cat_() { out=$1; shift; printf "file '%s'\n" "$@" > l.txt; ffmpeg -v error -y -f concat -i l.txt -c copy -movflags +faststart "$P/$out"; }
i=1; for s in tap:toque charge:carga release:soltar; do
  k=${s%%:*}; n=${s##*:}
  if [ $k = charge ]; then cat_ "${i}_${n}_real.mp4" clean_${k}_1.mp4; else cat_ "${i}_${n}_real.mp4" clean_${k}_1.mp4 clean_${k}_1.mp4 clean_${k}_1.mp4; fi
  cat_ "${i}_${n}_025x.mp4" clean_${k}_4.mp4; i=$((i+1)); done
# comparativo: lado a lado, quem acaba antes segura o ultimo quadro
for v in 1:1.6 4:6.4; do q=${v%%:*}; d=${v##*:}; c="crop=960:720:0:0,scale=640:480,tpad=stop_mode=clone:stop_duration=9"
  ffmpeg -v error -y -i clean_tap_$q.mp4 -i clean_charge_$q.mp4 -i clean_release_$q.mp4 -filter_complex "[0]$c[a];[1]$c[b];[2]$c[c];[a][b][c]hstack=3" -t $d $X cmp_$q.mp4; done
cat_ 4_comparativo.mp4 cmp_1.mp4 cmp_1.mp4 cmp_4.mp4
cat_ 5_no_jogo.mp4 game_tap_1.mp4 game_tap_1.mp4 game_charge_1.mp4 game_release_1.mp4 game_release_1.mp4 game_tap_4.mp4 game_charge_4.mp4 game_release_4.mp4
# prancha: quadro = (t - T0) x 240
n=0; for w in clean game; do for r in "tap 0.03 0.08 0.13 0.17 0.24 0.30" "charge 0.20 0.45 0.70 0.90 1.00 1.40" "release 0.03 0.07 0.11 0.16 0.24 0.30"; do
  set -- $r; s=$1; shift
  for t in "$@"; do f=$(python -c "print('%04d'%round(($t-(${T0[$s]}))*240))")
    ffmpeg -v error -y -i "$F/${w}_${s}_$f.jpg" -vf "crop=960:720:$([ $w = clean ] && echo 100 || echo 160):0,scale=640:480,$txt:fontsize=26:x=14:y=12:text='${NAME[$s]}  $t s'" $(printf "p%02d.png" $n); n=$((n+1)); done; done; done
ffmpeg -v error -y -i p%02d.png -vf "tile=6x6" -frames:v 1 "$P/0_prancha.png"
ls -la "$P"
