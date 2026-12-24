"""Camadas de texto separadas (final/*_so_texto.png) e montagem final 1920x1080 em JPG < 3 MB."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance
F = "../../../tools/video/out/Montserrat-Black.ttf"
def palavra(cam, txt, centro, tam, cor, giro=0):
    f = ImageFont.truetype(F, tam); q = Image.new("RGBA", (1920, 1080)); d = ImageDraw.Draw(q)
    kw = dict(font=f, anchor="mm")
    d.text((centro[0], centro[1] + tam * .06), txt, fill="#15121c", stroke_width=int(tam * .16), stroke_fill="#15121c", **kw)
    d.text(centro, txt, fill=cor, stroke_width=int(tam * .075), stroke_fill="#ffffff" if cor != "#ffffff" else "#15121c", **kw)
    cam.alpha_composite(q.rotate(giro, Image.BICUBIC, center=centro))
def seta(cam, x, y, l, cor="#ffffff"):
    d = ImageDraw.Draw(cam); p = lambda e: [(x - l - e, y - l * .8 - e * .6), (x + l + e, y - l * .8 - e * .6), (x, y + l * .7 + e)]
    d.polygon(p(16), fill="#15121c"); d.polygon(p(0), fill=cor)
def novo(): return Image.new("RGBA", (1920, 1080))
T = {}
T["grow"] = novo(); palavra(T["grow"], "LVL 1", (215, 640), 108, "#ffffff", 4); palavra(T["grow"], "LVL 18", (850, 190), 200, "#f3202b", 5)
T["bite"] = novo(); palavra(T["bite"], "YOU", (190, 215), 140, "#ffffff", 6)
for n in "bite grow clear swallow clash".split():
    im = Image.open(f"final/{n}_sem_texto.png").convert("RGB")
    im = ImageEnhance.Color(im).enhance(1.08); im = ImageEnhance.Contrast(im).enhance(1.05)
    im.save(f"final/{n}_sem_texto.jpg", quality=94, subsampling=0)
    if n in T:
        T[n].save(f"final/{n}_so_texto.png"); im = Image.alpha_composite(im.convert("RGBA"), T[n]).convert("RGB")
        im.save(f"final/{n}.jpg", quality=94, subsampling=0)
