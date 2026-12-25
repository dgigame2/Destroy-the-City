"""Contorno preto + branco em volta do assunto, a partir de base e _mask do Blender."""
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter
def crescer(m, px):  # dilatação lisa
    return m.filter(ImageFilter.GaussianBlur(px)).point(lambda v: max(0, min(255, int((v - 26) * 12))))
def contorno(n, pasta="base"):
    im = Image.open(f"{pasta}/{n}.png").convert("RGB"); m = Image.open(f"{pasta}/{n}_mask.png").getchannel("A")
    m = m.point(lambda v: 255 if v > 128 else 0).filter(ImageFilter.MinFilter(15)).filter(ImageFilter.MaxFilter(15))  # solta lascas pequenas
    q = Image.new("L", (m.width // 4 + 2, m.height // 4 + 2)); q.paste(m.resize((m.width // 4, m.height // 4)).point(lambda v: 255 if v > 128 else 0), (1, 1))
    ImageDraw.floodfill(q, (0, 0), 128); q = q.point(lambda v: 255 if v == 0 else 0).crop((1, 1, q.width - 1, q.height - 1)).filter(ImageFilter.MaxFilter(3))
    m = ImageChops.lighter(m, q.resize(m.size, Image.BICUBIC).point(lambda v: 255 if v > 128 else 0))  # vão fechado não ganha contorno
    fora = Image.new("RGB", im.size, "#ffffff"); preto = Image.new("RGB", im.size, "#14101c"); o = im.copy()
    o.paste(fora, (0, 0), crescer(m, 9)); o.paste(preto, (0, 0), crescer(m, 4)); o.paste(im, (0, 0), m.filter(ImageFilter.GaussianBlur(1)))
    return ImageEnhance.Contrast(ImageEnhance.Color(o).enhance(1.1)).enhance(1.05)
