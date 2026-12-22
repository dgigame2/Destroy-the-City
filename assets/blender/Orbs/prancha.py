# Monta as pranchas a partir de preview/_frente.png e _34.png. python prancha.py
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "preview")
F = lambda s: ImageFont.truetype("bahnschrift.ttf", s)
LABEL = ["01 Common  x1.00", "02 Rare  x1.10", "03 Epic  x1.20", "04 BuffXp15  x1.15", "05 BuffXp30x15  x1.17", "06 BuffXp30  x1.22", "07 BuffBuild30  x1.22", "08 Storm  x1.35", "09 BuffXp3x60  x1.28"]
front, side = (Image.open(os.path.join(DIR, f)).convert("RGBA") for f in ("_frente.png", "_34.png"))
C = front.width // 5
tile = lambda im, i: im.crop((i % 5 * C, i // 5 * C, (i % 5 + 1) * C, (i // 5 + 1) * C))

# prancha comparativa: mesma escala, frente em cima e 3/4 embaixo
W, H = 9 * 400, 2 * 400 + 200
b = Image.new("RGBA", (W, H), "#1B2230"); d = ImageDraw.Draw(b)
for i in range(9):
    for r, im in enumerate((front, side)):
        t = tile(im, i).resize((400, 400), Image.LANCZOS); b.alpha_composite(t, (i * 400, 90 + r * 400))
    d.text((i * 400 + 200, H - 50), LABEL[i], "#FFFFFF", F(30), "mm")
d.text((30, 45), "Disaster Evolution - orbs, mesma escala: frente (cima) e 3/4 (baixo)", "#B8C4D8", F(34), "lm")
b.convert("RGB").save(os.path.join(DIR, "prancha_comparativa.png"))

# legibilidade: diametro da Common em pixels, sobre cidade clara e escura
def city(w, h, sky, ground, blocks, win):
    im = Image.new("RGBA", (w, h), sky); d = ImageDraw.Draw(im); x = 0; k = 0
    while x < w:
        bw = 60 + k * 37 % 70; top = h * (.12 + (k * 53 % 40) / 100); d.rectangle((x, top, x + bw, h * .82), blocks[k % len(blocks)])
        for wy in range(int(top) + 12, int(h * .78), 26):
            for wx in range(int(x) + 10, int(x + bw) - 12, 22): d.rectangle((wx, wy, wx + 10, wy + 13), win)
        x += bw + 6; k += 1
    d.rectangle((0, h * .82, w, h), ground); return im.filter(ImageFilter.GaussianBlur(1.2))
sizes = (72, 44, 26, 16); rows = [int(s * 2.3) for s in sizes]; W, H = 1560, sum(rows) + 50
b = Image.new("RGBA", (W, 2 * H))
for n, a in enumerate((("#A9DDF5", "#8FCB6B", ["#F2E6D0", "#E8B98A", "#D9DEE5", "#F5D77A"], "#7FB4D6"), ("#151C2E", "#23303A", ["#2B3550", "#3A2F45", "#27424F", "#41474F"], "#E9C86A"))):
    b.paste(city(W, H, *a), (0, n * H)); y = n * H + 25; d = ImageDraw.Draw(b)
    for s, rh in zip(sizes, rows):
        z = round(s * 8.8 / 4)   # o quadro de cada orb tem 8.8 studs; a Common, 4
        for i in range(9):
            t = tile(front, i).resize((z, z), Image.LANCZOS); b.alpha_composite(t, (100 + i * 162 + 81 - z // 2, y + rh // 2 - z // 2))
        d.rectangle((8, y + rh // 2 - 14, 78, y + rh // 2 + 14), "#000000"); d.text((43, y + rh // 2), "%d px" % s, "#FFFFFF", F(20), "mm"); y += rh
b.convert("RGB").save(os.path.join(DIR, "prancha_legibilidade.png"))
