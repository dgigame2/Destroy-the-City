#!/bin/bash
# Junta a gravação do Studio num vídeo comparado com rótulos, tirando o instante de cada troca de câmera.
# video.sh bruto.mp4 saida.mp4 "BREEZE APROVADO" "NOME NOVO"
# Também grava saida.png com 6 quadros, para conferir antes de entregar.
set -e
IN="$(realpath "$1")"; OUT="$(realpath -m "$2")"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp /c/Windows/Fonts/arialbd.ttf "$T/f.ttf"; cd "$T"
printf %s "$3" > a.txt; printf %s "$4" > b.txt
C=$(ffmpeg -hide_banner -i "$IN" -vf "scale=320:-1,select='gt(scene,0.08)',showinfo" -f null - 2>&1 | grep -o "pts_time:[0-9.]*" | cut -d: -f2 || true)
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$IN")
echo "cortes: $C / duracao: $D"
python - "$D" $C > filtro.txt <<'P'
import sys
d, *c = map(float, sys.argv[1:])
c = [0.0] + [x for i, x in enumerate(c) if i == 0 or x - c[i - 1] > 1] + [d]
s = [(a + .3, b - .15) for a, b in zip(c, c[1:]) if b - a > 1.5]
lab = lambda f, x: f"drawtext=fontfile=f.ttf:textfile={f}:fontsize=46:fontcolor=white:borderw=4:x=w*{x}-tw/2:y=h-70"
print(''.join(f"[0:v]trim={a:.2f}:{b:.2f},setpts=PTS-STARTPTS[s{i}];" for i, (a, b) in enumerate(s)) + ''.join(f"[s{i}]" for i in range(len(s)))
      + f"concat=n={len(s)}:v=1,fps=30,crop=iw*.9:ih*.87:iw*.05:ih*.06,scale=1710:-2,{lab('a.txt', .29)},{lab('b.txt', .68)}[v]")
P
ffmpeg -v error -y -i "$IN" -filter_complex "$(cat filtro.txt)" -map "[v]" -c:v libx264 -crf 18 -pix_fmt yuv420p "$OUT"
L=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT")
ffmpeg -v error -y -i "$OUT" -vf "fps=6/$L,scale=850:-1,tile=2x3" -frames:v 1 "${OUT%.*}.png"
echo "ok $OUT ($L s)"
