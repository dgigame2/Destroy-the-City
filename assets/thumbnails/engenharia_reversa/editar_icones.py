"""icone/base/*.png -> icone/<n>_<nome>.png (1024) e icone/512/: contorno, clarão atrás do tornado, brilho, cor e cantos escuros."""
import os
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from contorno import contorno
os.makedirs("icone/512", exist_ok=True)
N = (("torre", "#fff0c0"), ("engole", "#ffe08a"), ("boca", "#ffe9b0"), ("vaca", "#e6fbff"), ("arremesso", "#f0b8ff"), ("evolucao", "#ffd27a"))
for i, (n, cor) in enumerate(N, 1):
    m = Image.open(f"icone/base/{n}_mask.png").getchannel("A"); o = np.asarray(contorno(n, "icone/base")).astype(np.float32) / 255; h = o.shape[0]
    a = np.asarray(m).astype(np.float32)[..., None] / 255; y, x = np.mgrid[0:h, 0:h] / h
    c = np.array([int(cor[k:k + 2], 16) for k in (1, 3, 5)]) / 255
    r = np.hypot(x - .5, y - .36)[..., None]; clarao = np.clip(1 - r / .62, 0, 1) ** 1.6 * .62 * (1 - a) * (y < .62)[..., None]
    borda = np.asarray(m.filter(ImageFilter.GaussianBlur(5))).astype(np.float32)[..., None] / 255; clarao *= 1 - np.clip(borda * 3, 0, 1) * .7
    o = 1 - (1 - o) * (1 - clarao * c)
    im = Image.fromarray((o * 255).clip(0, 255).astype(np.uint8)); g = np.asarray(im.filter(ImageFilter.GaussianBlur(h // 60))).astype(np.float32) / 255
    s = g.max(2, keepdims=True) - g.min(2, keepdims=True); o = 1 - (1 - o) * (1 - g * s * .3 * a)  # brilho só no que é colorido
    o *= 1 - np.clip(np.hypot(x - .5, y - .5) - .5, 0, 1)[..., None] * 1.1
    im = Image.fromarray((o * 255).clip(0, 255).astype(np.uint8)); im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.12)).enhance(1.05)
    im.save(f"icone/{i}_{n}.png"); im.resize((512, 512), Image.LANCZOS).save(f"icone/512/{i}_{n}.png")
