"""Acabamento dos renders. Saída 512x512 (e 1024) em PNG."""
from PIL import Image, ImageChops, ImageEnhance, ImageFilter
I = {}
for n, c in (("icone1_funil", "funil"), ("icone2_black_hole", "buraco"), ("icone3_clash", "briga")):
    im = Image.open(f"icones/_{c}.png").convert("RGB")
    luz = im.point(lambda v: max(0, v - 170) * 2).filter(ImageFilter.GaussianBlur(22)).point(lambda v: int(v * .35))
    I[n] = ImageEnhance.Contrast(ImageEnhance.Color(ImageChops.screen(im, luz)).enhance(1.12)).enhance(1.06)
for n, im in I.items():
    im.save(f"icones/{n}_1024.png"); im.resize((512, 512), Image.LANCZOS).save(f"icones/{n}.png")
