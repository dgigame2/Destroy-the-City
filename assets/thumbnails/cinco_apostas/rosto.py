"""Cópia da textura do Bacon Hair com cara de grito. O original em ../personagem não muda."""
from PIL import Image, ImageDraw, ImageChops
s = 4; k = s * 4
t = Image.open("../personagem/Handle1_diff.png").convert("RGB").resize((4096, 2048), Image.LANCZOS)
ImageDraw.Draw(t).rectangle([(930 * s, 28 * s), (990 * s, 104 * s)], fill=t.getpixel((1000 * s, 100 * s)))
im = Image.new("RGBA", (80 * k, 96 * k)); q = ImageDraw.Draw(im)
c = lambda *b: [v * k for v in b]
for x in (27, 53):
    q.ellipse(c(x - 12, 10, x + 12, 38), fill="#fff", outline="#111", width=int(2.4 * k))
    q.ellipse(c(x - 3.4, 21, x + 3.4, 29), fill="#111")
q.line(c(12, 7, 30, 1), fill="#3a1c0a", width=int(4 * k)); q.line(c(50, 1, 68, 7), fill="#3a1c0a", width=int(4 * k))
q.ellipse(c(20, 42, 60, 90), fill="#111")
boca = Image.new("RGBA", im.size); b = ImageDraw.Draw(boca)
b.rectangle(c(0, 0, 80, 96), fill="#7a1020"); b.rectangle(c(0, 0, 80, 54), fill="#fff"); b.ellipse(c(28, 70, 52, 96), fill="#ff5d6c")
m = Image.new("L", im.size); ImageDraw.Draw(m).ellipse(c(23.5, 45.5, 56.5, 86.5), fill=255)
im.paste(boca, (0, 0), m)
im = im.resize((80 * s, 96 * s), Image.LANCZOS)
t.paste(im, ((959 - 40) * s, (58 - 42) * s), im); t.save("rosto_grito.png")
