# Sprites do burst (fogo, fumaça, faísca, flash), 512x512 RGBA em tons de cinza: a cor vem do ParticleEmitter.
# Estilo: bolotas irregulares com faces iluminadas e fendas escuras (volume), borda rasgada por ruído.
# Uso: python build_burst_textures.py
import os
import numpy as np
from PIL import Image

N = 512
DIR = os.path.dirname(os.path.abspath(__file__))
yy, xx = np.mgrid[0:N, 0:N] / (N / 2) - 1.0


def noise(rng, cells):
    """ruído de valor suave em NxN."""
    small = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8))
    return np.asarray(small.resize((N, N), Image.BICUBIC), dtype=np.float32) / 255


def fbm(seed, base=5, octaves=5):
    rng = np.random.default_rng(seed)
    total, amp, norm = 0, 1.0, 0
    for i in range(octaves):
        total = total + noise(rng, base * 2 ** i) * amp
        norm += amp
        amp *= 0.55
    return total / norm


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save(name, value, alpha):
    img = np.dstack([value, value, value, alpha])
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").save(os.path.join(DIR, name + ".png"))


def cluster(seed, blobs, warp):
    """monte de esferas sobrepostas (couve-flor): devolve luz e cobertura."""
    rng = np.random.default_rng(seed)
    wx = xx + (fbm(seed + 1) - 0.5) * warp
    wy = yy + (fbm(seed + 2) - 0.5) * warp
    depth = np.full((N, N), -1.0)
    light = np.zeros((N, N))
    for i in range(blobs):
        a, d = rng.random() * 6.283, (rng.random() ** 0.6) * 0.46 if i else 0
        cx, cy = np.cos(a) * d, np.sin(a) * d
        r = 0.42 if i == 0 else 0.17 + rng.random() * 0.17
        dx, dy = (wx - cx) / r, (wy - cy) / r
        inside = 1 - dx * dx - dy * dy
        z = np.sqrt(np.clip(inside, 0, None))
        h = z * r + (0.25 - d * 0.3)
        front = (inside > 0) & (h > depth)
        depth = np.where(front, h, depth)
        lit = np.clip(-0.45 * dx - 0.65 * dy + 0.6 * z, 0, 1)  # luz de cima à esquerda
        light = np.where(front, lit, light)
    cover = smooth(-0.02, 0.06, depth)
    return light, cover


# fumaça: volume macio, sombra forte embaixo, borda rasgada
light, cover = cluster(11, 26, 0.22)
grain = fbm(3, 8)
edge = smooth(0.95, 0.5, np.sqrt(xx**2 + yy**2) + (fbm(4) - 0.5) * 0.55)
save("burst_smoke", 0.28 + 0.62 * light + (grain - 0.5) * 0.45, cover * edge * (0.78 + 0.22 * grain))

# fogo: línguas rasgadas, veias brilhantes e fendas escuras
light, cover = cluster(23, 20, 0.38)
veins = 1 - np.abs(fbm(8, 6) * 2 - 1)
holes = smooth(0.30, 0.46, fbm(9, 7))
edge = smooth(0.92, 0.42, np.sqrt(xx**2 + yy**2) + (fbm(10, 6) - 0.5) * 0.85)
value = 0.62 + 0.3 * light + 0.6 * smooth(0.82, 0.99, veins) - 0.28 * (1 - holes)
save("burst_fire", value, cover * edge * (0.35 + 0.65 * holes))

# faísca: risco vertical com cabeça quente (o emissor alinha o vertical com a velocidade)
taper = np.clip(1 - np.abs(yy + 0.1) / 0.88, 0, 1) ** 0.7
width = 0.11 * taper * (1 - 0.45 * smooth(-0.5, 0.9, yy)) + 1e-4
core = np.exp(-((xx / (width * 0.45)) ** 2)) * (taper > 0)
glow = np.exp(-((xx / (width * 1.8)) ** 2)) * taper
head = np.exp(-((xx**2 + (yy + 0.55) ** 2) / 0.012))
save("burst_spark", np.ones((N, N)), core + 0.45 * glow + head)

# flash: estrela irregular de pontas finas
rng = np.random.default_rng(31)
ang, rad = np.arctan2(yy, xx), np.sqrt(xx**2 + yy**2)
rays = np.zeros((N, N))
for i in range(15):
    a0 = i / 15 * 6.283 + rng.random() * 0.3
    length = 0.45 + rng.random() * 0.52
    diff = np.angle(np.exp(1j * (ang - a0)))
    half = 0.11 * np.clip(1 - rad / length, 0, 1)
    rays = np.maximum(rays, smooth(1.0, 0.3, np.abs(diff) / (half + 1e-5)) * (rad < length))
save("burst_flash", np.ones((N, N)), np.maximum(rays * smooth(1.0, 0.2, rad), np.exp(-((rad / 0.24) ** 2))))

# folha de conferência sobre fundo escuro
sheet = Image.new("RGB", (N * 4, N), (30, 40, 60))
for i, name in enumerate(("burst_fire", "burst_smoke", "burst_spark", "burst_flash")):
    im = Image.open(os.path.join(DIR, name + ".png"))
    sheet.paste(im, (N * i, 0), im)
sheet.resize((1200, 300)).save(os.path.join(DIR, "preview.png"))
print("ok")
