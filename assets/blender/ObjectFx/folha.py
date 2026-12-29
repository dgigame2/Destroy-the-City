# Monta os quadros: folha N x N (flipbook) ou contato para olhar. Uso: py -3.13 folha.py <pasta> <colunas> <lado> <saida> [fundo hex]
import sys, glob
from PIL import Image
src, n, side, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
files = sorted(glob.glob(src + "/*.png")); rows = -(-len(files) // n)
im = Image.new("RGBA", (n * side, rows * side), "#" + sys.argv[5] if len(sys.argv) > 5 else (0, 0, 0, 0))
for i, f in enumerate(files):
    t = Image.open(f).convert("RGBa").resize((side, side), Image.LANCZOS).convert("RGBA")  # alfa pré-multiplicado: sem borda escura
    im.alpha_composite(t, (i % n * side, i // n * side))
im.save(out)
