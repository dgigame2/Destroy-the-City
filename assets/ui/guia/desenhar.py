"""Setas do tutorial (chevron do chão, seta do alvo, cantos do alvo): cinza + contorno preto, o jogo tinge
com ImageColor3. Todas apontam para cima. Uso: python assets/ui/guia/desenhar.py"""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).parent
K = 4  # desenha 4x maior e reduz (borda lisa)
N = 256


def blob(points, r):
    """Máscara de um polígono de cantos redondos: polígono + traço de raio r."""
    m = Image.new("L", (N * K, N * K), 0)
    d = ImageDraw.Draw(m)
    p = [(x * K, y * K) for x, y in points]
    d.polygon(p, fill=255)
    for i, a in enumerate(p):
        d.line([a, p[(i + 1) % len(p)]], fill=255, width=int(2 * r * K))
        d.ellipse([a[0] - r * K, a[1] - r * K, a[0] + r * K, a[1] + r * K], fill=255)
    return m


def paint(img, mask, top, bottom=None):
    bottom = top if bottom is None else bottom
    g = Image.linear_gradient("L").resize(img.size).point(lambda v: int(top + (bottom - top) * v / 255))
    layer = Image.merge("RGBA", (g, g, g, mask))
    img.alpha_composite(layer)


def save(img, name):
    img.resize((N, N), Image.LANCZOS).save(OUT / name)


def union(masks):
    m = masks[0]
    for other in masks[1:]:
        m = ImageChops.lighter(m, other)
    return m


blank = lambda: Image.new("RGBA", (N * K, N * K), (0, 0, 0, 0))

# chevron do chão
shape = [(128, 48), (228, 130), (228, 200), (128, 118), (28, 200), (28, 130)]
img = blank()
paint(img, blob(shape, 17), 12)
paint(img, blob(shape, 4), 200)
paint(img, blob([(x, y - 7) for x, y in shape], 1), 255, 235)
save(img, "SetaChao.png")

# seta do alvo: brilho em volta, contorno grosso, lateral escura (3D) e reflexo
shape = [(128, 40), (212, 126), (162, 126), (162, 208), (94, 208), (94, 126), (44, 126)]
img = blank()
halo = blob(shape, 24).filter(ImageFilter.GaussianBlur(9 * K)).point(lambda v: int(v * 0.8))
paint(img, halo, 255)
paint(img, blob(shape, 19), 12)
paint(img, blob(shape, 9), 165)
paint(img, blob([(x - 3, y - 5) for x, y in shape], 6), 255, 225)
save(img, "SetaAlvo.png")

# cantos do alvo
masks = lambda r: union(
    [
        blob([(128 + sx * 96, 128 + sy * 96), (128 + sx * 96, 128 + sy * 48), (128 + sx * 96, 128 + sy * 96), (128 + sx * 48, 128 + sy * 96)], r)
        for sx in (-1, 1)
        for sy in (-1, 1)
    ]
)
img = blank()
paint(img, masks(16), 12)
paint(img, masks(9), 255)
save(img, "CantosAlvo.png")
