"""Só cor, desenho intacto: céu mais rosa, verde mais limpo, azul do funil mais forte. Pele, cabelo e branco ficam."""
import numpy as np
from PIL import Image, ImageFilter
im = Image.open("icones/icone1_funil_ia2_2000.png").convert("RGB")
a = np.asarray(im).astype(np.float32)  # HSV em float: o de 8 bits deixava degraus no céu
v = a.max(2); d = v - a.min(2); s = np.where(v > 0, d / np.maximum(v, 1) * 255, 0); e = np.maximum(d, 1e-6)
H = np.where(v == a[..., 0], (a[..., 1] - a[..., 2]) / e % 6, np.where(v == a[..., 1], (a[..., 2] - a[..., 0]) / e + 2, (a[..., 0] - a[..., 1]) / e + 4)) * 60; sat = np.clip((s - 60) / 60, 0, 1)
def faixa(a, b, r=12):  # máscara suave de matiz
    c, m = (a + b) / 2, (b - a) / 2
    d = np.abs((H - c + 180) % 360 - 180); return np.clip((m + r - d) / r, 0, 1) * sat
g, az, ro = faixa(70, 130), faixa(180, 250), faixa(300, 350, 30)
yy = np.linspace(1, 0, H.shape[0])[:, None]; ro = ro * np.clip((yy - .5) * 5, 0, 1)  # só o céu
ro = np.asarray(Image.fromarray((ro * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10))).astype(np.float32) / 255 * np.minimum(ro * 4, 1)
H = H + g * 14 - ro * 6
s = s * (1 + .12 * g + .28 * az + .10 * ro); v = v * (1 + .16 * g + .05 * az + .22 * ro)
s, v, x = np.clip(s, 0, 255) / 255, np.clip(v, 0, 255), (H % 360) / 60
o = np.stack([v * (1 - s * np.clip(np.minimum((n + x) % 6, 4 - (n + x) % 6), 0, 1)) for n in (5, 3, 1)], 2)
o = Image.fromarray(o.round().astype(np.uint8)); o.save("icones/icone1_funil_cor_2000.png")
o.resize((512, 512), Image.LANCZOS).save("icones/icone1_funil_cor.png")
