# Gera 3 variantes com contornos bem diferentes (tornado corda, supertornado cunha, hurricane disco),
# reaproveitando a base do SuperTornado. Rodar dentro do Blender; nao mexe nas cenas originais.
import os

ROOT = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender"
DIR = os.path.join(ROOT, "Variantes")
base = open(os.path.join(ROOT, "SuperTornado", "super_tornado.py"), encoding="utf-8").read()
head = base[base.index("import bpy"):base.index("W = lambda t:")]
tail = base[base.index("# paleta PNG"):]

def sub(s, a, b):
    assert a in s, a
    return s.replace(a, b, 1)

def span(s, start, end, new):
    i, j = s.index(start), s.index(end)
    return s[:i] + new + s[j:]

def make(name, H, seed, cols, profile, spine, body, tilt):
    h = head.replace("SuperTornado", name)
    h = sub(h, r'assets\blender\%s"' % name, r'assets\blender\Variantes"')
    h = sub(h, 'SCENE, H = "%s", 5.6\nrnd = random.Random(23)' % name, 'SCENE, H = "%s", %s\nrnd = random.Random(%d)' % (name, H, seed))
    h = span(h, "COL = [", "DARK, MID,", "COL = %r\n" % cols.split())
    h = span(h, "PROFILE = [", "def radius(", "PROFILE = %r\n" % profile)
    h = span(h, "def spine(t):", "def funnel(", "def spine(t):\n    t = max(t, 0); k = min(t / .3, 1); k = k * k * (3 - 2 * k)\n    return Vector((%s, %s, 0))\n\n" % spine)
    h = sub(h, "tilt = .20 *", "tilt = %s *" % tilt)
    h = sub(h, 'for n in ("Outer", "Inner", "Base", "Wind", "Debris", "Sparks")', 'for n in ("Outer", "Inner", "Rain", "Base", "Wind", "Debris", "Sparks")')
    t = tail.replace("SuperTornado", name)
    t = sub(t, "for name, g in G.items():\n", "for name, g in G.items():\n    if not g.f: continue\n")
    src = "# Variante gerada por make_variants.py. Pivo em (0,0,0).\n" + h + body + COMMON + t
    open(os.path.join(DIR, name + ".py"), "w", encoding="utf-8", newline="\n").write(src)
    g = {}
    exec(src, g)
    return g["result"]

# partes comuns: ponta no pivo e poeira no chao (BASE_R e BASE_S mudam o tamanho)
COMMON = '''
tip = [[Vector((0, 0, 0))]]
for t, k in ((.05, .8), (.11, .64), (.18, .48)):
    tip.append([spine(t) + Vector((radius(t) * k * math.cos(i * math.pi / 3 + t * 20), radius(t) * k * math.sin(i * math.pi / 3 + t * 20), t * H)) for i in range(6)])
tip.append([spine(.26) + Vector((0, 0, .26 * H))])
G["Inner"].loft(tip, lambda j, s: (DARK, INNER)[s % 2])
def puff(r, a, z, s, i):
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), max(z, s * .88))), s, DUST2 if i % 3 == 0 else DUST, DUST, squash=(1.1, 1.1, .74), jit=.12)
for i in range(8):
    puff(BASE_R * (.55 + rnd.uniform(-.08, .1)), i * math.tau / 8, BASE_S * (.30 + .15 * (i % 2)), BASE_S * (.38 - .02 * (i % 3)), i)
for i in range(8):
    puff(BASE_R * (1.15 + rnd.uniform(-.12, .2)), i * math.tau / 8 + .35, 0, BASE_S * (.26 - .03 * (i % 3)), i)
def drop(p, length, r):
    d = Vector((.28, -.10, -1)).normalized(); s1 = d.orthogonal().normalized(); q = d.cross(s1); m = p + d * length * .65
    v = [p, m + s1 * r, m + q * r, m - s1 * r, m - q * r, p + d * length]
    G["Rain"].add(v, [(0, 1 + (i + 1) % 4, 1 + i) for i in range(4)] + [(5, 1 + i, 1 + (i + 1) % 4) for i in range(4)], PALE)
'''
# drop() e usado pelo corpo do hurricane, que por isso chama as gotas depois (lista RAIN)
COMMON += '''for p, length in RAIN:
    drop(p, length, .022)
'''

# ordem das cores: DARK MID LIGHT INNER BROWN LEAF PALE GLOW1 HOT DUST DUST2 DEEP
ROPE = '''BASE_R, BASE_S, RAIN = .75, .85, []
W = lambda t: .065 + .22 * radius(t) ** .8
T = lambda t: .025 + .09 * radius(t)
for b, (t0, t1, turns) in enumerate(((.0, .98, 4.0), (.015, .93, 3.7), (.03, 1.0, 3.85))):
    c = ((PALE, LIGHT, MID), (LIGHT, MID, INNER), (PALE, LIGHT, MID))[b]
    G["Outer"].band(t0, t1, b * 2.0944, turns * math.tau, 1.0, lambda t: W(t) * (1.0, .9, .82)[b], T, int(turns * 12),
                    lambda j, s, c=c: (c[0], c[1], c[2], INNER, INNER, MID)[s], power=.34)
for b, (t0, t1, turns) in enumerate(((.02, .96, 3.2), (.08, .93, 3.0))):
    G["Inner"].band(t0, t1, 1.0 + b * math.pi, turns * math.tau, .68, lambda t: W(t) * 1.5, lambda t: T(t) * .6, int(turns * 10),
                    lambda j, s, b=b: (MID if b else INNER, INNER, DARK, DARK)[s], sides=4, power=.33)
G["Outer"].band(.955, 1.0, -2.3, 5.2, 1.06, lambda t: .22, lambda t: .15, 18, lambda j, s: (PALE, LIGHT, MID, INNER, DARK, MID)[s], power=.42)
for t0, t1, a0, span_, off, w in ((.84, .92, 5.3, 2.3, .34, .062), (.56, .64, 1.6, 2.4, .32, .055), (.30, .37, 3.9, 2.6, .30, .045), (.11, .15, 5.6, 2.8, .34, .040)):
    G["Wind"].band(t0, t1, a0, span_, 1.0, lambda t, w=w: w, lambda t: .020, 9, lambda j, s: (PALE, PALE, LIGHT)[s], sides=3, power=.8, off=off)
for t, a, off, s in ((.22, 1.2, .50, .10), (.44, 5.2, .55, .13), (.66, 2.7, .55, .11), (.86, .2, .50, .14)):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, BROWN)
for t, a, off, s in ((.16, -.8, .55, .13), (.30, 3.3, .65, .15), (.40, -1.7, .70, .16), (.52, .3, .60, .17), (.62, 4.4, .70, .15),
                     (.74, -1.0, .65, .18), (.84, 2.1, .55, .17), (.95, -.1, .55, .18)):
    G["Debris"].leaf(funnel(t, a, 1.0, off), s)
'''

WEDGE = '''BASE_R, BASE_S, RAIN = 1.55, 1.15, []
W = lambda t: min(.10 + .30 * radius(t) ** .7, .56)
T = lambda t: .05 + .09 * radius(t)
for b, (t0, t1, turns) in enumerate(((.0, .96, 2.3), (.015, .90, 2.1), (.03, .99, 2.2))):
    c = ((LIGHT, MID, DARK), (MID, DARK, INNER), (MID, MID, DARK))[b]
    G["Outer"].band(t0, t1, b * 2.0944, turns * math.tau, 1.0, lambda t: W(t) * (1.0, .92, .84)[b], T, int(turns * 12),
                    lambda j, s, c=c: (c[0], c[1], c[2], INNER, INNER, DARK)[s], power=.28)
# miolo macico: casca fechada que da massa
N = 12; rows = ((.05, .55), (.2, .74), (.4, .76), (.6, .78), (.8, .80), (.94, .82))
loop = [(t, k) for t, k in rows] + [(t, k - .12) for t, k in reversed(rows)]
verts = [funnel(t, i * math.tau / N + t * 4, k) for t, k in loop for i in range(N)]
faces, cc = [], []
for j in range(len(loop)):
    n = (j + 1) % len(loop)
    for i in range(N):
        q = (i + 1) % N
        faces.append((j * N + i, j * N + q, n * N + q, n * N + i)); cc.append(DEEP if (i + j) % 4 < 2 else INNER)
G["Inner"].add(verts, faces, cc)
G["Outer"].band(.955, 1.0, -2.3, 5.4, 1.07, lambda t: .40, lambda t: .30, 20, lambda j, s: (LIGHT, MID, DARK, INNER, DEEP, DARK)[s], power=.38)
# 2 aneis eletricos inclinados em volta
for t, off, tilt_, ph in ((.30, .70, .34, .3), (.66, .75, -.30, 2.4)):
    c = spine(t); r = radius(t) + off; n = 20
    pts = [Vector((c.x + (r + (.13 if i % 2 else -.05)) * math.cos(i * math.tau / n), c.y + (r + (.13 if i % 2 else -.05)) * math.sin(i * math.tau / n),
                   t * H + tilt_ * r * math.cos(i * math.tau / n - ph) + (.09 if i % 2 else -.09))) for i in range(n)]
    for i in range(n):
        G["Sparks"].stick(pts[i], pts[(i + 1) % n], .040, .030, GLOW1)
for t, a, n in ((.96, -1.35, 6), (.80, -.25, 6), (.62, -2.1, 5), (.90, .75, 5)):
    pts = [funnel(t - .066 * i, a + .09 * i + (.18 if i % 2 else -.09), 1.0, .30 + (.18 if i % 2 else 0)) for i in range(n)]
    G["Sparks"].bolt(pts, .095, GLOW1)
    side = (pts[3] - pts[1]).cross(Vector((0, 0, 1))).normalized()
    G["Sparks"].bolt([pts[2], pts[2].lerp(pts[3], .5) + side * .34, pts[3] + side * .62 + Vector((0, 0, -.25))], .045, HOT)
for t, a, off, s in ((.18, 3.9, .95, .16), (.38, 5.2, 1.0, .20), (.52, 2.7, .95, .14), (.74, 4.3, .80, .17), (.86, 1.7, .70, .22), (.45, -.4, 1.05, .15)):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, BROWN)
'''

DISC = '''BASE_R, BASE_S = 1.05, .85
def arm(a0, sweep, r0, r1, z0, z1, w, th, steps, colfn, power=.55):  # braco em espiral deitado
    rings = []
    c = spine(.9)
    for i in range(steps + 1):
        u = i / steps; r = r0 * (r1 / r0) ** u; a = a0 - sweep * u
        e = Vector((math.cos(a), math.sin(a), 0)); p = Vector((c.x, c.y, z0 + (z1 - z0) * u)) + e * r
        tp = math.sin(math.pi * min(max(u * .94 + .03, 0), 1)) ** power if 0 < u < 1 else 0
        if tp == 0: rings.append([p]); continue
        ww, hh = w * tp * (.55 + .75 * u), th * (.4 + .6 * tp)
        rings.append([p + e * (ww * x) + Vector((0, 0, hh * y)) for x, y in ((1, 0), (.55, 1), (-.55, 1), (-1, 0), (-.55, -.7), (.55, -.7))])
    G["Outer"].loft(rings, colfn)
# 4 bracos largos: topo claro, laterais azul-petroleo
for b in range(4):
    arm(b * math.pi / 2, 3.9, .95, 4.5, H * .93, H * .99, .55, .20, 20, lambda j, s: (LIGHT, PALE, LIGHT, DARK, DEEP, MID)[s])
# 4 bracos de baixo, mais escuros, fechando o disco
for b in range(4):
    arm(b * math.pi / 2 + .78, 3.2, .90, 3.7, H * .80, H * .90, .62, .14, 15, lambda j, s: (MID, DARK, MID, INNER, DEEP, INNER)[s], power=.4)
# parede do olho e fundo do disco: casca fechada
N = 16; c = spine(.9)
sec = ((.62, 1.02), (.95, .99), (2.0, .86), (3.0, .86), (2.9, .81), (1.9, .74), (.55, .70), (.28, .80))
verts = [Vector((c.x + r * math.cos(i * math.tau / N + r), c.y + r * math.sin(i * math.tau / N + r), z * H)) for r, z in sec for i in range(N)]
faces, cc = [], []
for j in range(len(sec)):
    n = (j + 1) % len(sec)
    for i in range(N):
        q = (i + 1) % N
        faces.append((j * N + i, j * N + q, n * N + q, n * N + i))
        cc.append(PALE if j == 0 and i % 4 < 2 else DEEP if j >= 6 else (INNER if (i + j) % 4 < 2 else DARK))
G["Inner"].add(verts, faces, cc)
# pe curto e grosso embaixo do disco
W = lambda t: .08 + .26 * radius(t) ** .7
for b in range(3):
    G["Outer"].band(.0 + .015 * b, .80, b * 2.0944, 2.1 * math.tau, 1.0, W, lambda t: .04 + .08 * radius(t), 18,
                    lambda j, s: (LIGHT, MID, DARK, INNER, INNER, DARK)[s], power=.36)
G["Inner"].band(.02, .78, 1.0, 1.8 * math.tau, .65, lambda t: W(t) * 1.6, lambda t: .05, 15, lambda j, s: (DARK, INNER, DEEP, DEEP)[s], sides=4, power=.3)
# cortina de chuva sob o disco
RAIN = []
for i in range(30):
    a = i * 2.39996; r = rnd.uniform(1.5, 4.0); z = rnd.uniform(.28, .70) * H
    RAIN.append((Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), z)), rnd.uniform(.45, .75)))
for t, a, n in ((.74, -1.5, 5), (.70, .2, 5)):
    pts = [funnel(t - .09 * i, a + .12 * i + (.2 if i % 2 else -.1), 1.0, .55 + (.22 if i % 2 else 0)) for i in range(n)]
    G["Sparks"].bolt(pts, .06, GLOW1)
for t, a, off, s in ((.22, 3.9, 1.1, .15), (.35, 1.2, 1.3, .12), (.48, 5.2, 1.4, .17), (.30, -.5, 1.5, .13), (.55, 2.7, 1.5, .14), (.15, .8, 1.2, .11)):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, BROWN)
'''

out = {}
out["TornadoV2"] = make("TornadoV2", 6.4, 5, "8A949C B4BEC4 DCE3E6 6C7780 7A5C40 6FA03C F4F7F8 BBE9FC EAF8FF B08D66 80603F 505A63",
    [(0, .02), (.08, .22), (.2, .33), (.4, .42), (.6, .56), (.75, .78), (.88, 1.12), (1, 1.5)],
    ("k * .55 * math.sin(math.pi * 2.1 * t)", ".22 * k * math.sin(math.pi * 1.6 * t)"), ROPE, ".14")
out["SupertornadoV2"] = make("SupertornadoV2", 5.2, 9, "231D47 3B2F6E 5E4EA0 17122F 6A5040 4F7A33 8B7BD0 35E0FF E0FBFF A89A8E 6F625C 0D0A1D",
    [(0, .03), (.07, .62), (.2, .90), (.4, 1.15), (.6, 1.45), (.8, 1.82), (1, 2.3)],
    ("k * .24 * math.sin(math.pi * 1.8 * t) + .22 * t ** 3", ".10 * k * math.sin(math.pi * 1.5 * t)"), WEDGE, ".16")
out["HurricaneV2"] = make("HurricaneV2", 4.0, 13, "0F3A47 18596B 2D8696 0A2530 6B533C 4F7A33 E9F6F8 BBE9FC EAF8FF BCA684 86704F 051218",
    [(0, .02), (.1, .28), (.3, .42), (.5, .55), (.65, .75), (.8, 1.2), (1, 2.0)],
    ("k * .18 * math.sin(math.pi * 1.6 * t)", ".08 * k * math.sin(math.pi * 1.3 * t)"), DISC, ".05")
result = {n: (r["total_tris"], r["size_xyz"]) for n, r in out.items()}
