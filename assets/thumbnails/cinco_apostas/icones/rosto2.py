"""Rosto no estilo da arte aprovada (olhos esbugalhados, boca torta, suor). Gera icones/rosto2.png."""
from PIL import Image, ImageDraw
s = 4; k = s * 4; c = lambda *b: [v * k for v in b]
t = Image.open("../personagem/Handle1_diff.png").convert("RGB").resize((4096, 2048), Image.LANCZOS)
ImageDraw.Draw(t).rectangle([(930 * s, 28 * s), (990 * s, 104 * s)], fill=t.getpixel((1000 * s, 100 * s)))
im = Image.new("RGBA", (80 * k, 96 * k)); q = ImageDraw.Draw(im); P = "#15121a"
for x, p in ((28, 30.5), (52, 50.5)):
    q.ellipse(c(x - 10.5, 21, x + 10.5, 47), fill="#fff", outline=P, width=int(2.4 * k))
    q.ellipse(c(p - 3.1, 30.5, p + 3.1, 38.5), fill=P); q.ellipse(c(p - .4, 32.3, p + 1.4, 34.4), fill="#fff")
def curva(p0, p1, p2, w):
    pts = [((1 - u) ** 2 * p0[0] + 2 * u * (1 - u) * p1[0] + u * u * p2[0], (1 - u) ** 2 * p0[1] + 2 * u * (1 - u) * p1[1] + u * u * p2[1]) for u in [i / 40 for i in range(41)]]
    for i, (x, y) in enumerate(pts):
        r = w * (.45 + .55 * (i / 40)); q.ellipse(c(x - r, y - r, x + r, y + r), fill=P)
curva((14, 20), (22, 17), (31, 11), 1.7); curva((66, 20), (58, 17), (49, 11), 1.7)
curva((17, 47), (24, 52), (32, 49.5), .5); curva((63, 47), (56, 52), (48, 49.5), .5)
def suave(p, n=3):
    for _ in range(n):
        p = [v for a, b in zip(p, p[1:] + p[:1]) for v in ((a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75))]
    return [(x * k, y * k) for x, y in p]
B = [(21, 56), (40, 53), (59, 56), (65, 80), (52, 77), (40, 80), (28, 77), (15, 80)]
q.polygon(suave(B), fill=P)
M = Image.new("L", im.size); ImageDraw.Draw(M).polygon(suave([(40 + (x - 40) * .88, 67 + (y - 67) * .82) for x, y in B]), fill=255)
bo = Image.new("RGBA", im.size); d = ImageDraw.Draw(bo)
d.rectangle(c(0, 0, 80, 96), fill="#6d0f17"); d.rectangle(c(0, 0, 80, 60.5), fill="#fff"); d.ellipse(c(36, 68, 62, 90), fill="#e8636b")
im.paste(bo, (0, 0), M)
for x, y in ((9, 58), (71, 54)):
    q.polygon(suave([(x, y - 6), (x + 3, y + 1), (x + 2, y + 5), (x - 2, y + 5), (x - 3, y + 1)]), fill="#8fd4f7", outline="#4a9fd0")
f = 1.12; im = im.resize((int(80 * s * f), int(96 * s * f)), Image.LANCZOS)
t.paste(im, (int(959 * s - im.width / 2), int(17 * s)), im); t.save("icones/rosto2.png")
t.crop((895 * s, 0, 1024 * s, 128 * s)).save("rascunho/rosto2.png")
