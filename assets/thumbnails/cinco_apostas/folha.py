"""Prova de leitura: cada arte em 960, 160 px, cinza e desfocada (squint)."""
from pathlib import Path
from PIL import Image, ImageFilter, ImageDraw
import sys
fs = [Path(a) for a in sys.argv[1:]] or [Path(f"rascunho/{n}.png") for n in "bite grow clear swallow clash".split()]
fs = [f for f in fs if f.exists()]
W = Image.new("RGB", (640 + 3 * 336 + 40, len(fs) * 372 + 10), "#15171c")
for i, f in enumerate(fs):
    im = Image.open(f).convert("RGB"); y = i * 372 + 10
    p = im.resize((160, 90), Image.LANCZOS)
    W.paste(im.resize((640, 360), Image.LANCZOS), (0, y))
    W.paste(p, (650, y))
    W.paste(p.convert("L").convert("RGB"), (650, y + 100))
    W.paste(p.filter(ImageFilter.GaussianBlur(4)), (650, y + 200))
    W.paste(p.resize((480, 270), Image.NEAREST).convert("L").convert("RGB"), (830, y))
W.save("rascunho/_folha.png")
