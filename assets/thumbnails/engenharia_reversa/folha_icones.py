"""Folha de escolha: os seis ícones numerados, com a prova em 150 px (cor e cinza)."""
import glob
from PIL import Image, ImageDraw, ImageFont
F = ImageFont.truetype("../../../tools/video/out/Montserrat-Black.ttf", 44); W = Image.new("RGB", (1900, 1660), "#15171c"); d = ImageDraw.Draw(W)
for k, f in enumerate(sorted(glob.glob("icone/[1-6]_*.png"))):
    x, y = 20 + k % 3 * 630, 20 + k // 3 * 820; im = Image.open(f); W.paste(im.resize((600, 600), Image.LANCZOS), (x, y)); p = im.resize((150, 150), Image.LANCZOS)
    d.text((x + 10, y + 650), str(k + 1), font=F, fill="#fff"); W.paste(p, (x + 70, y + 615)); W.paste(p.convert("L").convert("RGB"), (x + 235, y + 615)); W.paste(im.resize((64, 64), Image.LANCZOS), (x + 400, y + 615))
W.save("icone/_escolha.png")
