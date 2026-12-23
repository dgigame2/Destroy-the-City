"""Paints the single Breeze atlas (1024 RGBA). Layout is shared with build_breeze.py.
x 0..512   core skin, 3 arms side by side, along = profile t (row 0 = foot, last row = bottom of the mouth)
x 512..992 five 96 px strips: sheetA, sheetB, sheetC, wisp, dust (alpha tips)
x 992..1024 ghost streak (soft alpha)
Inside every strip: across 0 = upper tucked edge, 1 = lower exposed edge."""
import numpy as np, os
from PIL import Image
N = 1024
rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'textures', 'Breeze_Atlas.png')
hexc = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
RAMP = [(0, '4a6987'), (.16, '65869f'), (.34, '87a8bf'), (.52, 'a6c5d6'), (.7, 'c3dce7'), (.86, 'dff0f5'), (1, 'f8fcfe')]
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def ramp(s):
    k = [r[0] for r in RAMP]
    c = np.array([hexc(r[1]) for r in RAMP])
    return np.stack([np.interp(s, k, c[:, i]) for i in range(3)], -1)


def strokes(h, w, n, wide, long, soft=.35, amax=.93):
    """Sum of brush strokes: long crescents, pointed at both ends, crisp on one side and soft on the other. 0..1"""
    out = np.zeros((h, w))
    y, x = np.mgrid[0:h, 0:w]
    y, x = y / h, (x + .5) / w
    for _ in range(n):
        c, l = rng.uniform(.02, amax), rng.uniform(-.05, 1.05)
        L, W = rng.uniform(*long) / 2, rng.uniform(*wide) / 2
        bend, slope = rng.uniform(-.5, .5) * W, rng.uniform(-.35, .35) * W
        q = (y - l) / L
        k = np.clip(1 - q * q, 0, 1) ** 1.25 * W
        d = (x - c - bend * q * q - slope * q) * rng.choice([-1, 1])
        m = ss(-k, -k + soft * W + 1e-4, d) * (1 - ss(k * .75, k + 1e-4, d)) * (k > 1e-4)
        out = np.maximum(out, m * rng.uniform(.55, 1))
    return out


def paint(a, bias, line=.05, k=1.):
    """One strip. a = across coordinate, bias = brightness offset, k = brush contrast."""
    h, w = a.shape
    s = .16 + .50 * ss(.02, .42, a) + .14 * ss(.4, .7, a) - .12 * ss(.86, .97, a) + bias  # blue shadow under the band above
    s -= .16 * k * strokes(h, w, 6, (.24, .50), (.16, .42))
    s += .17 * k * strokes(h, w, 6, (.24, .55), (.16, .42))
    s += .24 * k * strokes(h, w, 6, (.16, .40), (.14, .34)) * ss(.2, .4, a)
    col = ramp(np.clip(s, 0, 1))
    m = (.55 * strokes(h, w, 5, (.26, .55), (.16, .34)) * ss(.35, .6, s))[..., None]
    col = col * (1 - m) + hexc('b6e8e6') * m
    m = (.50 * strokes(h, w, 4, (.2, .45), (.14, .36)) * ss(.2, .5, s) * (1 - ss(.75, .95, s)))[..., None]
    col = col * (1 - m) + hexc('a3bbdb') * m
    m = (.85 * ss(1 - line * 1.6, 1 - line * .6, a))[..., None]
    return col * (1 - m) + hexc('54789a') * m


img = np.zeros((N, N, 4))
img[..., 3] = 255
LIP = .60  # must match build_breeze.LIP
for i in range(3):
    x0, x1 = round(i * 512 / 3), round((i + 1) * 512 / 3)
    a = np.tile((np.arange(x1 - x0) + .5) / (x1 - x0), (N, 1))
    t = np.linspace(0, 1, N)[:, None] * np.ones_like(a)
    bias = -.12 * (1 - ss(0, .3, t)) + .05 * ss(.3, LIP, t) - .24 * ss(LIP + .03, LIP + .11, t) - .42 * ss(LIP + .08, LIP + .24, t)
    k = 1 - .7 * ss(.34, .46, t)  # calm under the mouth: a full highlight there reads as a white patch
    c = paint(a, bias, k=k)
    m = (ss(.40, .47, t) * (1 - ss(LIP - .02, LIP, t)))[..., None]  # near the mouth each band is two currents, see SPLIT in the builder
    c = c * (1 - m) + paint(np.where(a < .51, a / .51, (a - .51) / .49), bias, k=k) * m
    m2 = (.92 * ss(LIP + .17, LIP + .31, t))[..., None]  # calm dark floor of the mouth
    img[:, x0:x1, :3] = c * (1 - m2) + hexc('49698a') * m2
for i, b in enumerate((.02, .08, -.03)):
    a = np.tile(np.clip((np.arange(96) - 6) / 84, 0, 1), (N, 1))
    c = paint(a, b, k=.4)  # calm: a hard light patch on a turning sheet flashes
    m = (.7 * (1 - ss(.02, .06, a)))[..., None]  # upper edge gets a softer line
    img[:, 512 + 96 * i:608 + 96 * i, :3] = c * (1 - m) + hexc('6f95b1') * m

a = np.tile(np.clip((np.arange(96) - 6) / 84, 0, 1), (N, 1))
L = np.linspace(0, 1, N)[:, None] * np.ones((1, 96))
for x in (512, 704):  # body sheets: the outer quarters dissolve, the middle half is opaque
    img[:, x:x + 96, 3] = 255 * ss(.03, .24, L) * ss(.03, .24, 1 - L)
s = .60 + .30 * (1 - ss(.35, .75, a)) - .10 * ss(.7, .95, a) + .14 * strokes(N, 96, 9, (.1, .3), (.2, .5))
c = ramp(np.clip(s, 0, 1))
m = (.8 * np.maximum(ss(.88, .94, a), 1 - ss(.05, .11, a)))[..., None]
c = c * (1 - m) + hexc('6c92ae') * m
img[:, 800:896, :3] = c
img[:, 608:704, :3] = c  # strip 1 = free end of the mouth tips: the wisp paint, dissolving towards the point
img[:, 608:704, 3] = 255 * ss(.02, .32, L)

s = strokes(N, 96, 14, (.1, .3), (.2, .6))
img[:, 896:992, :3] = hexc('e2d8c8') * (1 - s[..., None]) + hexc('fdf8ee') * s[..., None]
img[:, 896:992, 3] = 250 * ss(.02, .45, L) * ss(.02, .45, 1 - L) * (.8 + .2 * s) * ss(0, .25, a) * ss(0, .25, 1 - a)

a = np.tile((np.arange(32) + .5) / 32, (N, 1))
L = L[:, :32]
img[:, 992:, :3] = hexc('e3f1f4')
img[:, 992:, 3] = 190 * ss(0, .5, L) * ss(0, .5, 1 - L) * ss(.03, .45, a) * ss(.03, .45, 1 - a)
Image.fromarray(np.clip(img, 0, 255).astype('uint8')).save(OUT)

# 2x2 flipbook of soft puffs for the ParticleEmitter
y, x = (np.mgrid[0:128, 0:128] + .5) / 64 - 1
sheet = np.zeros((256, 256, 4))
for i in range(4):
    lobes = [(*rng.uniform(-.24, .24, 2), rng.uniform(.5, .72)) for _ in range(4)]
    a = 1 - np.prod([1 - .62 * (1 - ss(0, r, np.hypot(x - u, (y - v) * (1 + .12 * i)))) for u, v, r in lobes], 0)
    cell = sheet[i // 2 * 128:i // 2 * 128 + 128, i % 2 * 128:i % 2 * 128 + 128]
    cell[..., :3] = hexc('fdf8ee') * (1 - .12 * ss(0, .8, y))[..., None]
    cell[..., 3] = 230 * a * (1 - ss(.75, 1, np.hypot(x, y)))
Image.fromarray(np.clip(sheet, 0, 255).astype('uint8')).save(os.path.join(os.path.dirname(OUT), 'Breeze_Puff.png'))
