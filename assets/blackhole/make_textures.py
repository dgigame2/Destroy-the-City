"""Texturas do Black Hole (Void Storm). Gera PNGs RGBA em assets/blackhole/. Uso: python make_textures.py
Cores/gradiente seguem a referência (branco quente -> lilás -> violeta -> roxo profundo). Sem Blender: são imagens 2D."""
import numpy as np
from PIL import Image
import os

OUT = os.path.dirname(os.path.abspath(__file__))
N = 512
rng = np.random.default_rng(18)
y, x = np.mgrid[0:N, 0:N]
u = (x + 0.5) / N * 2 - 1
v = (y + 0.5) / N * 2 - 1
r = np.sqrt(u * u + v * v)  # 0 centro .. 1 borda da imagem
ang = np.arctan2(v, u)

def sstep(a, b, t):
    k = np.clip((t - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)

def ramp(t, stops):
    """stops: [(pos,(r,g,b))] -> array HxWx3 (0..1)"""
    t = np.clip(t, 0, 1)
    out = np.zeros(t.shape + (3,))
    for c in range(3):
        out[..., c] = np.interp(t, [s[0] for s in stops], [s[1][c] / 255 for s in stops])
    return out

def lobes(seed, count, depth):
    """variação orgânica de brilho ao longo do ângulo (suave, periódica)"""
    g = np.random.default_rng(seed)
    m = np.ones_like(ang)
    for k in range(1, count + 1):
        m += depth / k * np.cos(k * ang + g.uniform(0, 6.28)) * g.uniform(0.4, 1)
    return np.clip(m, 0.35, 1.6)

def streaks(seed, bands, sharp):
    """faixas concêntricas de espessuras diferentes, com ruído angular (fluxo)"""
    g = np.random.default_rng(seed)
    f = np.zeros_like(r)
    for _ in range(bands):
        c = g.uniform(0.3, 0.95); w = g.uniform(0.008, 0.05); a = g.uniform(0.35, 1)
        f += a * np.exp(-((r - c) / w) ** 2)
    ph = g.uniform(0, 6.28, 6)
    ang_noise = 0.55 + 0.25 * np.cos(3 * ang + ph[0]) + 0.2 * np.cos(7 * ang + ph[1]) + 0.12 * np.cos(13 * ang + ph[2] + 4 * r)
    return np.clip(f * ang_noise, 0, 1) ** sharp

def save(name, rgb, a):
    img = np.dstack([np.clip(rgb, 0, 1), np.clip(a, 0, 1)])
    Image.fromarray((img * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))

# 1) halo: brilho concentrado perto da borda interna, dissolve para fora
rim0 = 0.40
h = np.where(r < rim0, 0, np.exp(-np.abs((r - rim0) / 0.2) ** 1.4)) * sstep(0.38, 0.43, r) * (1 - sstep(0.85, 1.0, r))
save("bh_halo.png", ramp((r - rim0) / 0.55, [(0, (255, 240, 255)), (0.25, (205, 170, 255)), (0.7, (118, 78, 232)), (1, (50, 10, 120))]), h * 0.9 * lobes(3, 3, 0.18))

# 2) anel do horizonte: borda fina, branco levemente quente por dentro -> lilás -> violeta por fora
ring_c, ring_w = 0.45, 0.036
core = np.exp(-((r - (ring_c - 0.004)) / ring_w) ** 2)
glow = np.exp(-np.abs((r - ring_c) / 0.09) ** 1.2) * 0.6 * (r > ring_c - 0.02)
a = np.clip(core + glow, 0, 1) * sstep(0.30, 0.40, r) * (1 - sstep(0.62, 0.74, r)) * lobes(11, 4, 0.25)
save("bh_photon.png", ramp((r - 0.40) / 0.16, [(0, (255, 246, 236)), (0.3, (236, 214, 255)), (0.6, (180, 130, 255)), (1, (110, 50, 210))]), a)

# 3) disco: poucas faixas finas de espessuras diferentes (como o anel de Saturno da referência: a faixa da frente cruza o núcleo
# como uma linha brilhante, não como uma névoa). Borda interna branca -> lilás -> roxo profundo; pontas dissolvem.
def disc(name, seed, bands, base, r0, r1):
    g = np.random.default_rng(seed)
    f = np.zeros_like(r)
    for c, w, a in bands:
        f += a * np.exp(-((r - c) / w) ** 2)
    ph = g.uniform(0, 6.28, 4)
    flow = 0.62 + 0.22 * np.cos(2 * ang + ph[0]) + 0.16 * np.cos(5 * ang + ph[1] + 3 * r) + 0.1 * np.cos(9 * ang + ph[2])
    t = (r - r0) / (r1 - r0)
    env = sstep(0, 0.08, t) * (1 - sstep(0.75, 1.0, t))
    col = ramp(t, [(0, (255, 246, 255)), (0.25, (226, 196, 255)), (0.6, (140, 100, 245)), (1, (58, 26, 150))])
    a = env * np.clip((base + f) * flow, 0, 1)
    save(name, np.clip(col * (1.0 + 0.3 * f[..., None]), 0, 1), a)
disc("bh_disc_inner.png", 5, [(0.46, 0.07, 1.0), (0.57, 0.03, 0.8), (0.68, 0.05, 0.85), (0.8, 0.025, 0.6)], 0.14, 0.34, 0.9)
disc("bh_disc_outer.png", 9, [(0.52, 0.045, 1.0), (0.62, 0.02, 0.7), (0.7, 0.07, 0.65), (0.83, 0.03, 0.7), (0.92, 0.015, 0.5)], 0.12, 0.45, 0.98)

# 4) onda de choque no chão: anel que dissolve para fora
sw = np.exp(-((r - 0.82) / 0.06) ** 2) + 0.25 * np.exp(-((r - 0.72) / 0.18) ** 2)
save("bh_shock.png", ramp((r - 0.6) / 0.4, [(0, (230, 200, 255)), (1, (120, 60, 230))]), sw * (1 - sstep(0.9, 1.0, r)))

# 5) poça de luz violeta no chão (suave, sem borda dura)
p = (1 - sstep(0.0, 1.0, r)) ** 1.6
save("bh_pool.png", ramp(r, [(0, (95, 40, 200)), (1, (25, 5, 70))]), p * 0.7)
print("ok")

# 6) raio horizontal (Beam, Texture esticada): miolo branco, brilho violeta; cada chamada sorteia outra forma só em tempo de projeto
W, H = 512, 64
yy, xx = np.mgrid[0:H, 0:W]
g = np.random.default_rng(7)
cy = H / 2 + np.cumsum(g.normal(0, 2.2, W)); cy = H / 2 + (cy - cy.mean()) * 0.8
cy = np.clip(cy, 14, H - 14)
d = np.abs(yy - cy[xx[0]][None, :].repeat(H, 0) if False else yy - cy[None, :])
env = np.sin(np.linspace(0, np.pi, W)) ** 0.4
core = np.exp(-(d / 1.6) ** 2); glow = np.exp(-(d / 7.0) ** 2) * 0.55
al = np.clip((core + glow) * env[None, :], 0, 1)
t = np.clip(core, 0, 1)[..., None]
col = np.array([150, 90, 255]) / 255 * (1 - t) + np.array([255, 255, 255]) / 255 * t
Image.fromarray((np.dstack([col, al]) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "bh_bolt.png"))
