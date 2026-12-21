"""Desenha a rede de ruas (eixos) de cima, com as pontas soltas marcadas.
Entrada: dados/rede.json (lune run dumpnet). Saída: prev/rede_nova.png (depois) e prev/rede_antes_v17.png (antes).
Uso: python assets/blender/Ruas/rede_png.py   (1 px = 2 studs, norte em cima = -Z)
"""
import json
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
data = json.load(open(os.path.join(HERE, "dados", "rede.json"), encoding="utf-8"))
f = data["cellsPerUnit"]
W, D = data["width"], data["depth"]
CELL_PX = 1.5  # célula de 3 studs, 1 px = 2 studs
LEGEND = 60

GROUND = {
    "~": (120, 170, 215),
    "s": (238, 222, 170),
    "w": (205, 220, 185),
    "a": (90, 150, 210),
    "p": (250, 236, 190),
    "A": (172, 168, 160),
    "R": (40, 40, 48),
    "b": (190, 190, 190),
}
LAND = (226, 230, 208)
END_COLOR = {"cidade": (220, 30, 30), "mar": (30, 90, 210), "praca": (255, 140, 0), "patio": (140, 60, 200)}


def px(u):
    return u * f * CELL_PX


def draw(net, title, path):
    img = Image.new("RGB", (int(W * CELL_PX), int(D * CELL_PX) + LEGEND), LAND)
    d = ImageDraw.Draw(img)
    for z, row in enumerate(data["ground"]):
        y0 = z * CELL_PX
        x = 0
        while x < W:
            c = row[x]
            x1 = x
            while x1 + 1 < W and row[x1 + 1] == c:
                x1 += 1
            col = GROUND.get(c)
            if col:
                d.rectangle([x * CELL_PX, y0, (x1 + 1) * CELL_PX - 1, y0 + CELL_PX - 1], fill=col)
            x = x1 + 1
    for line in net["lines"]:
        pts = [(px(p[0]), px(p[1])) for p in line["p"]]
        width = max(2, int(px(line["w"]) * (0.55 if line["w"] < 3 else 0.6)))
        color = (60, 60, 68) if line["w"] >= 3 else (135, 135, 135)
        d.line(pts, fill=color, width=width, joint="curve")
    s = data["safe"]
    d.ellipse([px(s[0]), px(s[1]), px(s[2]), px(s[3])], outline=(0, 150, 60), width=4)
    for e in net["ends"]:
        x, y = px(e[0]), px(e[1])
        d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=END_COLOR[e[2]], outline=(255, 255, 255))
    y = int(D * CELL_PX) + 8
    x = 10
    c = net["count"]
    for key, label in (("cidade", "beco sem saida"), ("mar", "para no mar/borda"), ("praca", "para na praca"), ("patio", "para em patio")):
        d.ellipse([x, y + 2, x + 12, y + 14], fill=END_COLOR[key])
        d.text((x + 18, y + 2), f"{label}: {c[key]}", fill=(0, 0, 0))
        x += 190
    d.text((10, y + 26), f"{title}: {net['total']} pontas soltas, {len(net['lines'])} ruas. 1 px = 2 studs, norte em cima.", fill=(0, 0, 0))
    img.save(path)
    print(path)


draw(data["depois"], "Garden Village v18 (rede sem beco + anel da praca)", os.path.join(HERE, "prev", "rede_nova.png"))
draw(data["antes"], "Garden Village v17 (antes)", os.path.join(HERE, "prev", "rede_antes_v17.png"))
