# Presa/lamina de obsidiana do Fang Storm (Q do Obsidian Fang) - cristal facetado, cor por paleta UV. (v3)
# Referencia: cristal hexagonal facetado e curvo; traseira cortada em diagonal (topo mais a frente, ponta de baixo
#   recuada); parte grossa a ~25%; ponta longa curvada para cima; faces escuras que viram roxo vivo na ponta em
#   degrade; brilho so nas arestas principais (some nas pontas); rachaduras discretas; estilhacos soltos atras.
#   Fumaca = particulas no codigo (nao modelada).
# Eixos Blender: ponta em +X, +Z = para cima (curva), Y = largura (lado da camera lateral = -Y).
#   1 unidade = 1 stud. Corpo com ~10.9 studs em X; origem 0,0,0 = centro da caixa do corpo.
# Pecas (um material cada, todas usam Fang_Palette.png):
#   Fang_Corpo (cristal), Fang_Arestas (chanfros claros: o codigo pode por Neon), Fang_Rachaduras, Fang_Estilhacos.
# Cor: UV de cada triangulo aponta para o centro de um bloco chapado de 8 px em Fang_Palette.png
#   (grade de 16 blocos por linha = 128 px de largura; as cores sao geradas pelas rampas abaixo).
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_fang.py
#   FANG_PREVIEW=0 pula renders; FANG_REF=<imagem> gera preview/fang_comparacao.png.
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Fang_Palette.png")
GLB = os.path.join(DIR, "Fang.glb")
PREV = os.path.join(DIR, "preview")
REF = os.environ.get("FANG_REF", "")
PREVIEW = os.environ.get("FANG_PREVIEW", "1") == "1"

TARGET_LEN = 10.9   # comprimento final do corpo em X (studs)
L0 = 10.0           # comprimento "cru" da espinha (antes de escalar)
RISE_A, RISE_B, RISE_P = 0.9, 5.4, 3.4   # z(t) = A*t + B*t^P -> quase reto atras, curva forte na ponta
SUB = 3             # aneis por intervalo entre estacoes-chave (mais faixas = degrade mais suave)
rnd = random.Random(7)

if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


class MB:
    """malha simples; c = cor RGB (0-255) por triangulo (vira indice de paleta no fim)."""
    def __init__(s):
        s.v, s.f, s.c = [], [], []

    def vert(s, p):
        s.v.append(Vector(p))
        return len(s.v) - 1

    def tri(s, a, b, c, col, out=None):
        """out: direcao 'para fora' esperada; se dada, corrige a ordem dos vertices."""
        if out is not None:
            n = (s.v[b] - s.v[a]).cross(s.v[c] - s.v[a])
            if n.dot(out) < 0:
                b, c = c, b
        s.f.append((a, b, c))
        s.c.append(col)

    def quad(s, a, b, c, d, col, out=None, flip=False):
        if flip:
            s.tri(a, b, d, col, out)
            s.tri(b, c, d, col, out)
        else:
            s.tri(a, b, c, col, out)
            s.tri(a, c, d, col, out)

    def normal(s, i):
        a, b, c = s.f[i]
        return (s.v[b] - s.v[a]).cross(s.v[c] - s.v[a]).normalized()


# ---------------- cores (rampas continuas, quantizadas em poucos degraus) ----------------
# luz do "concept": de cima, vindo da ponta (+X) e do lado da camera (-Y)
LIGHT = Vector((0.35, -0.5, 0.8)).normalized()


def lerp(a, b, f):
    return a + (b - a) * f


def mix(a, b, f):
    return tuple(lerp(a[i], b[i], f) for i in range(3))


def sstep(e0, e1, x):
    x = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return x * x * (3 - 2 * x)


def ramp(stops, d):
    if d <= stops[0][0]:
        return stops[0][1]
    for (d0, c0), (d1, c1) in zip(stops, stops[1:]):
        if d <= d1:
            return mix(c0, c1, (d - d0) / (d1 - d0))
    return stops[-1][1]


def q(c):
    return tuple(int(max(0, min(255, round(x)))) for x in c)


# d = normal . LUZ. Atras: cinza-roxo (topo ja puxado para roxo medio); ponta: roxo vivo.
RAMP_BACK = [(-1.0, (8, 5, 15)), (-0.35, (16, 12, 28)), (0.08, (28, 22, 46)), (0.42, (40, 31, 66)),
             (0.72, (60, 42, 108)), (1.0, (90, 58, 166))]
RAMP_TIP = [(-1.0, (30, 10, 66)), (-0.35, (52, 20, 118)), (0.08, (82, 36, 180)), (0.42, (114, 58, 230)),
            (0.72, (142, 90, 250)), (1.0, (172, 128, 255))]
LILAC = (222, 200, 255)


def body_rgb(n, t):
    d = round(n.dot(LIGHT) * 5) / 5            # 11 degraus de luz
    t = round(t * 16) / 16                     # 17 faixas ao longo do comprimento
    up = max(d, 0.0)
    m = sstep(0.42 - 0.2 * up, 0.95, t)        # faces de cima comecam a roxear antes (item 3)
    c = mix(ramp(RAMP_BACK, d), ramp(RAMP_TIP, d), m)
    if t > 0.9 and d > 0.3:                    # pontinha clara
        c = mix(c, LILAC, sstep(0.88, 1.0, t) * 0.7 * up)
    return q(c)


def edge_rgb(I, t):
    I = round(max(0.0, min(1.0, I)) * 7) / 7   # 8 degraus de brilho
    t = round(t * 4) / 4
    m = sstep(0.3, 0.9, t)
    base = mix((52, 40, 90), (100, 48, 206), m)       # tom perto da face (brilho apagado)
    hi = mix((192, 168, 250), (204, 156, 255), m)      # brilho cheio
    return q(mix(base, hi, I ** 1.25))


def crack_rgb(under):
    lum = 0.3 * under[0] + 0.59 * under[1] + 0.11 * under[2]
    if lum < 34:     # face escura: rachadura so um pouco mais clara e roxa
        return q((under[0] * 1.3 + 10, under[1] * 1.2 + 5, under[2] * 1.3 + 22))
    return q((under[0] * 0.66, under[1] * 0.64, under[2] * 0.72))   # face clara: um pouco mais escura


# ---------------- espinha ----------------
def spine(t):
    return Vector(((t - 0.5) * L0, 0.0, RISE_A * t + RISE_B * t ** RISE_P))


def frame(t):
    e = 1e-3
    T = (spine(min(t + e, 1)) - spine(max(t - e, 0))).normalized()
    Y = Vector((0, 1, 0))
    N = T.cross(Y).normalized()          # perpendicular a T no plano XZ, para cima
    return T, Y, N


# perfil hexagonal com ombros (u = Y, v = N). Lado da camera lateral = -Y.
#   0 crista do topo, 1 ombro de cima, 2 aresta do meio (vira para a camera), 3 ombro de baixo, 4 quina de baixo
PROFILE = [(0.0, 1.0), (-0.52, 0.52), (-1.0, -0.04), (-0.80, -0.62), (-0.30, -1.0),
           (0.30, -1.0), (0.80, -0.62), (1.0, -0.04), (0.52, 0.52)]
NP = len(PROFILE)

# estacoes-chave (t, meia-largura w, meia-altura h). Grossa a ~25%, afina numa ponta longa.
KEYS = [
    (0.00, 1.08, 1.86),
    (0.09, 1.24, 2.08),
    (0.18, 1.32, 2.20),
    (0.26, 1.34, 2.24),   # parte mais grossa
    (0.37, 1.27, 2.08),
    (0.49, 1.12, 1.82),
    (0.60, 0.94, 1.50),
    (0.70, 0.75, 1.16),
    (0.78, 0.59, 0.90),
    (0.85, 0.44, 0.66),
    (0.905, 0.31, 0.45),
    (0.95, 0.18, 0.26),
    (0.982, 0.07, 0.10),
]
NK = len(KEYS)
BACK_SHEAR = 0.9   # corte traseiro: a quina de baixo recua (-X) ate BACK_SHEAR*h; o topo fica

# variacao por estacao-chave e vertice (raio e deslocamento em t) -> facetas internas marcadas
JR = [[1.0] * NP for _ in range(NK)]
JT = [[0.0] * NP for _ in range(NK)]
for i in range(1, 9):   # ponta sem ruido: facetas limpas e longas
    gap = min(KEYS[i][0] - KEYS[i - 1][0], KEYS[i + 1][0] - KEYS[i][0])
    for k in range(NP):
        JR[i][k] = rnd.uniform(0.975, 1.025)
        JT[i][k] = rnd.uniform(-0.12, 0.12) * gap * (1.0 if i <= 4 else 0.3)
# losango do topo (como na ref.): aresta do meio salta na parte grossa, ombro de cima recolhe
for side in (2, 7):
    JR[3][side] = 1.1
    JR[5][side] = 0.93
for side in (1, 8):
    JR[3][side] = 0.92
    JR[5][side] = 1.08
    JR[2][side] = 1.04
JR[3][0], JR[6][0] = 1.06, 0.95
# divisas em chevron (">" apontando para a ponta), como os losangos da ref.
for key, amp in ((3, 0.045), (7, 0.03)):
    for k, f in ((0, -1.0), (1, -0.3), (2, 1.0), (3, 0.0), (4, -0.8)):
        JT[key][k] = f * amp
        JT[key][(NP - k) % NP] = f * amp


def ring_params(i, f):
    """i = chave, f in [0,1) fracao ate a proxima chave."""
    j = min(i + 1, NK - 1)
    t = lerp(KEYS[i][0], KEYS[j][0], f)
    w = lerp(KEYS[i][1], KEYS[j][1], f)
    h = lerp(KEYS[i][2], KEYS[j][2], f)
    r = [lerp(JR[i][k], JR[j][k], f) for k in range(NP)]
    dt = [lerp(JT[i][k], JT[j][k], f) for k in range(NP)]
    sh = BACK_SHEAR * (1 - f) * 0.45 if (i == 0 and f > 0) else (BACK_SHEAR if (i == 0 and f == 0) else 0.0)
    return t, w, h, r, dt, sh


def ring_pos(t, w, h, r, dt, sh, k):
    tk = t + dt[k]
    T, Y, N = frame(tk)
    u, v = PROFILE[k]
    p = spine(tk) + Y * (u * w * r[k]) + N * (v * h * r[k])
    p.x += sh * h * (v - 1.0) * 0.5      # traseira em diagonal: topo fica, base recua
    p.x += -0.55 * (sh / BACK_SHEAR) * u * w * r[k]   # e o corte vira um pouco para o lado -Y (camera)
    return p


def wh_at(t):
    for i in range(NK - 1):
        if KEYS[i][0] <= t <= KEYS[i + 1][0]:
            f = (t - KEYS[i][0]) / (KEYS[i + 1][0] - KEYS[i][0])
            return lerp(KEYS[i][1], KEYS[i + 1][1], f), lerp(KEYS[i][2], KEYS[i + 1][2], f)
    return 0.02, 0.02


body = MB()
rings, ring_t = [], []
for i in range(NK):
    for f in ([s / SUB for s in range(SUB)] if i < NK - 1 else (0.0,)):
        t, w, h, r, dt, sh = ring_params(i, f)
        rings.append([body.vert(ring_pos(t, w, h, r, dt, sh, k)) for k in range(NP)])
        ring_t.append(t)
tip = body.vert(spine(1.0))
NR = len(rings)

# faixas entre aneis: os 2 triangulos de cada quad pegam a MESMA cor (normal media) -> sem xadrez
for i in range(NR - 1):
    ra, rb = rings[i], rings[i + 1]
    cen = (spine(ring_t[i]) + spine(ring_t[i + 1])) * 0.5
    tm = (ring_t[i] + ring_t[i + 1]) * 0.5
    for k in range(NP):
        k2 = (k + 1) % NP
        a, b, c, d = ra[k], ra[k2], rb[k2], rb[k]
        out = (body.v[a] + body.v[b] + body.v[c] + body.v[d]) / 4 - cen
        flip = ((i // SUB) + k) % 2 == 1
        n0 = len(body.f)
        body.quad(a, b, c, d, None, out, flip)
        col = body_rgb((body.normal(n0) + body.normal(n0 + 1)).normalized(), tm)
        body.c[n0] = body.c[n0 + 1] = col
# ponta
cen = spine(0.99)
for k in range(NP):
    k2 = (k + 1) % NP
    a, b = rings[-1][k], rings[-1][k2]
    out = (body.v[a] + body.v[b]) / 2 - cen
    body.tri(a, b, tip, None, out)
    body.c[-1] = body_rgb(body.normal(len(body.f) - 1), 1.0)

# tampa traseira com chanfro: anel interno + leque
R0 = rings[0]
c0 = sum((body.v[q_] for q_ in R0), Vector()) / NP
n0 = Vector()
for k in range(NP):
    p, q2 = body.v[R0[k]], body.v[R0[(k + 1) % NP]]
    n0 += Vector(((p.y - q2.y) * (p.z + q2.z), (p.z - q2.z) * (p.x + q2.x), (p.x - q2.x) * (p.y + q2.y)))
n0.normalize()
if n0.dot(c0 - spine(0.15)) < 0:
    n0 = -n0
inner = []
for k in range(NP):
    p = body.v[R0[k]]
    inner.append(body.vert(c0 + (p - c0) * 0.7 + n0 * 0.12))
cap_c = body.vert(c0 + n0 * 0.2 + Vector((0, 0, 0.1)))
for k in range(NP):
    k2 = (k + 1) % NP
    n_a = len(body.f)
    body.quad(R0[k], R0[k2], inner[k2], inner[k], None, n0)
    nq = (body.normal(n_a) + body.normal(n_a + 1)).normalized()
    body.c[n_a] = body.c[n_a + 1] = body_rgb(nq, 0.0)
    body.tri(inner[k], inner[k2], cap_c, None, n0)
    body.c[-1] = body_rgb(body.normal(len(body.f) - 1), 0.0)

# ---------------- arestas / chanfros (so as principais; brilho em degrade que some nas pontas) ----------------
edges = MB()
EDGE_W = 0.11   # meia-largura do chanfro na parte grossa (antes de escalar)


def strip(pts, ls, rs, os_, ts, env, peak, wd_scale=1.0, closed=False, tip_end=None):
    """chanfro com 5 vertices na secao (borda-meio-borda): faixas internas brilham, externas fazem a
    transicao para a face. env[j] in [0,1] = envelope (brilho e largura) em cada ponto."""
    ids = []
    for P, l, r, o, t, e in zip(pts, ls, rs, os_, ts, env):
        w, h = wh_at(min(t, 0.98))
        wd = max(0.02, EDGE_W * (h / 2.2) ** 0.55) * wd_scale * (0.2 + 0.8 * e)
        eps = 0.025
        ids.append(([edges.vert(P + l * wd + o * eps),
                     edges.vert(P + l * wd * 0.42 + o * (eps + wd * 0.2)),
                     edges.vert(P + o * (eps + wd * 0.3)),
                     edges.vert(P + r * wd * 0.42 + o * (eps + wd * 0.2)),
                     edges.vert(P + r * wd + o * eps)], o, t, e))
    n = len(ids)
    segs = n if closed else n - 1
    for j in range(segs):
        A, B = ids[j], ids[(j + 1) % n]
        o = (A[1] + B[1]).normalized()
        tm = (A[2] + B[2]) * 0.5
        I = peak * (A[3] + B[3]) * 0.5
        for s in range(4):
            col = edge_rgb(I if s in (1, 2) else I * 0.3, tm)
            edges.quad(A[0][s], A[0][s + 1], B[0][s + 1], B[0][s], col, o)
    if tip_end is not None:
        A = ids[-1]
        tp = edges.vert(tip_end)
        for s in range(4):
            edges.tri(A[0][s], A[0][s + 1], tp, edge_rgb(peak * A[3] * (1.0 if s in (1, 2) else 0.3), 1.0), A[1])


def bis(P, a, b, fallback):
    l = (a - P).normalized()
    r = (b - P).normalized()
    o = -(l + r)
    if o.length < 1e-4 or o.dot(fallback) < 0.2 * fallback.length:   # aresta concava: chanfro deitado p/ fora
        o = fallback
    return l, r, o.normalized()


def envelope(t, t0, t1, fin, fout, floor_in=0.0, floor_out=0.0):
    a = lerp(floor_in, 1.0, sstep(0.0, 1.0, (t - t0) / fin)) if fin > 0 else 1.0
    b = lerp(floor_out, 1.0, sstep(0.0, 1.0, (t1 - t) / fout)) if fout > 0 else 1.0
    return min(a, b)


def long_edge(k, t0, t1, peak, wd_scale, fin, fout, floor_in=0.0, floor_out=0.0, to_tip=False):
    pts, ls, rs, os_, ts, env = [], [], [], [], [], []
    for i in range(NR):
        if not (t0 - 1e-6 <= ring_t[i] <= t1 + 1e-6):
            continue
        P = body.v[rings[i][k]]
        l, r, o = bis(P, body.v[rings[i][(k - 1) % NP]], body.v[rings[i][(k + 1) % NP]], P - spine(ring_t[i]))
        pts.append(P); ls.append(l); rs.append(r); os_.append(o); ts.append(ring_t[i])
        env.append(envelope(ring_t[i], t0, t1, fin, fout, floor_in, floor_out))
    strip(pts, ls, rs, os_, ts, env, peak, wd_scale, tip_end=body.v[tip] if to_tip else None)


# crista do topo e borda da face grande lateral (lado da camera) vao ate a ponta, apagando;
# o resto termina antes (ponta limpa: so 2 linhas).
long_edge(0, 0.0, 1.0, 1.0, 1.15, 0.12, 0.6, floor_in=0.35, to_tip=True)
long_edge(2, 0.0, 1.0, 0.85, 1.0, 0.12, 0.6, floor_in=0.3, to_tip=True)
long_edge(7, 0.0, 0.70, 0.6, 0.9, 0.12, 0.35, floor_in=0.3)
long_edge(1, 0.0, 0.48, 0.5, 0.75, 0.1, 0.3, floor_in=0.35)   # contorno do cume (lado da camera)
long_edge(3, 0.0, 0.42, 0.35, 0.7, 0.1, 0.25, floor_in=0.3)    # base da face lateral, discreta

# contorno do corte traseiro (mais claro em cima)
pts, ls, rs, os_, ts, env = [], [], [], [], [], []
for k in range(NP):
    P = body.v[R0[k]]
    l = (body.v[inner[k]] - P).normalized()
    r = (body.v[rings[1][k]] - P).normalized()
    o = -(l + r)
    o = (o if o.length > 1e-4 else P - c0).normalized()
    pts.append(P); ls.append(l); rs.append(r); os_.append(o); ts.append(0.0)
    env.append(0.35 + 0.65 * (PROFILE[k][1] + 1) / 2)
strip(pts, ls, rs, os_, ts, env, 0.55, 0.9, closed=True)

# uma divisa transversal so (topo do losango, na parte grossa), apagando nos lados
i = 3 * SUB
ks = [8, 0, 1, 2]
pts, ls, rs, os_, ts, env = [], [], [], [], [], []
for j, k in enumerate(ks):
    P = body.v[rings[i][k]]
    l = (body.v[rings[i - 1][k]] - P).normalized()
    r = (body.v[rings[i + 1][k]] - P).normalized()
    o = (P - spine(ring_t[i])).normalized()
    pts.append(P); ls.append(l); rs.append(r); os_.append(o); ts.append(ring_t[i])
    env.append(0.25 + 0.75 * math.sin(math.pi * (j + 0.5) / len(ks)))
strip(pts, ls, rs, os_, ts, env, 0.45, 0.6)

# ---------------- rachaduras (tiras finas coladas na superficie, tom perto da face) ----------------
bvh = BVHTree.FromPolygons([tuple(v) for v in body.v], body.f)
cracks = MB()


def surf(t, s):
    k = int(math.floor(s)) % NP
    f = s - math.floor(s)
    u0, v0 = PROFILE[k]
    u1, v1 = PROFILE[(k + 1) % NP]
    u, v = lerp(u0, u1, f), lerp(v0, v1, f)
    w, h = wh_at(t)
    T, Y, N = frame(t)
    d = (Y * (u * w) + N * (v * h)).normalized()
    loc, nrm, idx, dist = bvh.ray_cast(spine(t), d, 20.0)
    if loc is None:
        return None
    if nrm.dot(d) < 0:
        nrm = -nrm
    return loc, nrm, idx


def crack(t0, s0, steps, dt, sig, wd=0.03, seed=0):
    rr = random.Random(seed)
    path = [(t0, s0)]
    t, s = t0, s0
    ds = rr.uniform(-sig, sig)
    for _ in range(steps):
        t += dt * rr.uniform(0.7, 1.25)
        ds = ds * 0.4 + rr.gauss(0, sig)
        s += ds
        path.append((t, s))
    hits = [surf(t, s) for (t, s) in path]
    hits = [x for x in hits if x is not None]
    n = len(hits)
    ids = []
    for j, (p, nr, fi) in enumerate(hits):
        a = hits[max(j - 1, 0)][0]
        b = hits[min(j + 1, n - 1)][0]
        side = (b - a).cross(nr)
        if side.length < 1e-6:
            continue
        taper = 0.1 + 0.9 * math.sin(math.pi * (j + 0.5) / n)
        side = side.normalized() * wd * 0.8 * taper
        lift = nr * 0.025
        ids.append((cracks.vert(p - side + lift), cracks.vert(p + side + lift), nr, fi))
    for j in range(len(ids) - 1):
        A, B = ids[j], ids[j + 1]
        cracks.quad(A[0], A[1], B[1], B[0], crack_rgb(body.c[A[3]]), A[2])
    return path


# poucas, sem galhos: lado da camera (s 1..3), topo e lado de tras (s 7..8)
crack(0.07, 1.55, 11, 0.026, 0.09, 0.03, 1)
crack(0.30, 2.45, 10, 0.026, 0.09, 0.028, 3)
crack(0.44, 1.35, 8, 0.024, 0.08, 0.026, 4)
crack(0.20, 7.45, 10, 0.027, 0.09, 0.028, 7)
crack(0.12, 6.5, 8, 0.026, 0.09, 0.026, 9)

# ---------------- estilhacos soltos (cristais pequenos, irregulares) ----------------
shards = MB()


def shard(center, size, yaw, pitch, seed):
    rr = random.Random(seed)
    nside = 5
    ax = Vector((math.cos(yaw) * math.cos(pitch), math.sin(yaw) * math.cos(pitch), math.sin(pitch)))
    up = Vector((0, 0, 1)) if abs(ax.z) < 0.9 else Vector((1, 0, 0))
    b1 = ax.cross(up).normalized()
    b2 = ax.cross(b1).normalized()
    top = shards.vert(center + ax * size * 1.5)
    bot = shards.vert(center - ax * size * 0.8)
    r1, r2 = [], []
    for k in range(nside):
        a = 2 * math.pi * k / nside + rr.uniform(-0.25, 0.25)
        rad = size * rr.uniform(0.45, 0.62)
        r1.append(shards.vert(center + ax * size * 0.35 + (b1 * math.cos(a) + b2 * math.sin(a)) * rad))
        r2.append(shards.vert(center - ax * size * 0.15 + (b1 * math.cos(a + 0.4) + b2 * math.sin(a + 0.4)) * rad * 0.85))
    for k in range(nside):
        k2 = (k + 1) % nside
        for tri in ((r1[k], r1[k2], top), (r2[k], r2[k2], r1[k2]), (r2[k], r1[k2], r1[k]), (r2[k2], r2[k], bot)):
            mid = (shards.v[tri[0]] + shards.v[tri[1]] + shards.v[tri[2]]) / 3
            shards.tri(*tri, None, mid - center)
            shards.c[-1] = body_rgb(shards.normal(len(shards.f) - 1), 0.35)


shard(Vector((-7.0, -0.9, 2.4)), 0.3, 2.6, 0.5, 21)
shard(Vector((-9.3, 0.6, 1.0)), 0.2, 3.6, -0.3, 22)
shard(Vector((-8.4, -1.4, -0.9)), 0.24, 2.2, -0.6, 23)
shard(Vector((-6.6, 1.3, -0.4)), 0.18, 4.4, 0.2, 24)
shard(Vector((-10.2, -0.5, -0.2)), 0.15, 3.0, 0.9, 25)

# ---------------- normalizar: origem no centro da caixa do corpo, comprimento TARGET_LEN ----------------
bmn = Vector((min(v.x for v in body.v), min(v.y for v in body.v), min(v.z for v in body.v)))
bmx = Vector((max(v.x for v in body.v), max(v.y for v in body.v), max(v.z for v in body.v)))
CEN = (bmn + bmx) / 2
SCL = TARGET_LEN / (bmx.x - bmn.x)
for mb in (body, edges, cracks, shards):
    mb.v = [(v - CEN) * SCL for v in mb.v]

# ---------------- paleta: grade de blocos de 8 px, 16 por linha ----------------
PX, COLS = 8, 16
PAL = sorted(set(c for mb in (body, edges, cracks, shards) for c in mb.c),
             key=lambda c: (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2], c))
assert len(PAL) <= 256, "paleta passou de 256 cores (%d)" % len(PAL)
PIDX = {c: i for i, c in enumerate(PAL)}
ROWS = (len(PAL) + COLS - 1) // COLS
PW, PH = COLS * PX, ROWS * PX


def uv_of(ci):
    return ((ci % COLS * PX + PX * 0.5) / PW, ((ci // COLS) * PX + PX * 0.5) / PH)


img = bpy.data.images.get("Fang_Palette") or bpy.data.images.new("Fang_Palette", PW, PH, alpha=False)
_px = np.zeros((PH, PW, 4), dtype=np.float32)
_px[..., 3] = 1.0
for ci, c in enumerate(PAL):
    y, x = (ci // COLS) * PX, (ci % COLS) * PX
    _px[y:y + PX, x:x + PX, :3] = np.array(c, dtype=np.float32) / 255.0
img.pixels.foreach_set(_px.ravel())
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()


def make_mat(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = img
    t.interpolation = "Closest"
    m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.55
    if "Emission Color" in b.inputs:
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 0.0   # exporta sem emissao; so a previa liga
    return m


MATS = {n: make_mat(n + "_Mat") for n in ("Fang_Corpo", "Fang_Arestas", "Fang_Rachaduras", "Fang_Estilhacos")}


def make_obj(name, mb):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in mb.v], [], mb.f)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly, col in zip(me.polygons, mb.c):
        uv = uv_of(PIDX[col])
        for li in poly.loop_indices:
            uvl.data[li].uv = uv
    me.materials.append(MATS[name])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    for f in bm.faces:
        f.smooth = False
    bm.to_mesh(me)
    bm.free()
    return ob


fang = make_obj("Fang_Corpo", body)
parts = [fang, make_obj("Fang_Arestas", edges), make_obj("Fang_Rachaduras", cracks), make_obj("Fang_Estilhacos", shards)]

# ---------------- checagem e export ----------------
bpy.context.view_layer.update()
tris = {o.name: len(o.data.polygons) for o in parts}
total = sum(tris.values())
allv = [o.matrix_world @ v.co for o in parts for v in o.data.vertices]
mn = Vector((min(v.x for v in allv), min(v.y for v in allv), min(v.z for v in allv)))
mx = Vector((max(v.x for v in allv), max(v.y for v in allv), max(v.z for v in allv)))
dims = tuple(round(mx[i] - mn[i], 2) for i in range(3))
fv = [v.co for v in fang.data.vertices]
fdims = tuple(round(max(v[i] for v in fv) - min(v[i] for v in fv), 2) for i in range(3))
used = len(PAL)

bpy.ops.object.select_all(action="DESELECT")
for o in parts:
    o.select_set(True)
bpy.context.view_layer.objects.active = fang
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_apply=True)


def save_np(arr, path):
    h, w = arr.shape[:2]
    im = bpy.data.images.new("tmp_out", w, h, alpha=True)
    im.pixels.foreach_set(arr.astype(np.float32).ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def load_np(path):
    im = bpy.data.images.load(path)
    w, h = im.size
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)


if PREVIEW:
    os.makedirs(PREV, exist_ok=True)
    scene = bpy.context.scene
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    try:
        scene.eevee.taa_render_samples = 32
    except AttributeError:
        pass
    scene.view_settings.view_transform = "Standard"
    # previa: emissao da paleta (as arestas como Neon), luz de cima realca faces claras x escuras
    for name, em in (("Fang_Corpo", 0.4), ("Fang_Arestas", 1.4), ("Fang_Rachaduras", 0.9), ("Fang_Estilhacos", 0.6)):
        b = MATS[name].node_tree.nodes.get("Principled BSDF")
        if "Emission Strength" in b.inputs:
            b.inputs["Emission Strength"].default_value = em
    world = bpy.data.worlds.new("FangWorld")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    bg.inputs[0].default_value = (0.25, 0.2, 0.45, 1.0)
    bg.inputs[1].default_value = 0.2
    bg2 = nt.nodes.new("ShaderNodeBackground")
    bg2.inputs[0].default_value = (0.009, 0.02, 0.055, 1.0)  # fundo azul-marinho (como a referencia)
    lp = nt.nodes.new("ShaderNodeLightPath")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    nt.links.new(bg.outputs[0], mix.inputs[1])
    nt.links.new(bg2.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], nt.nodes.get("World Output").inputs[0])
    scene.world = world
    sun_d = bpy.data.lights.new("FangSun", "SUN")
    sun_d.energy = 1.05
    sun_d.angle = math.radians(6)
    sun = bpy.data.objects.new("FangSun", sun_d)
    sun.rotation_euler = LIGHT.to_track_quat("Z", "Y").to_euler()   # luz de um SUN anda no -Z local
    scene.collection.objects.link(sun)
    rim_d = bpy.data.lights.new("FangRim", "SUN")
    rim_d.energy = 0.6
    rim_d.color = (0.55, 0.3, 1.0)
    rim = bpy.data.objects.new("FangRim", rim_d)
    rim.rotation_euler = Vector((0.7, -0.3, -0.45)).normalized().to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(rim)

    cam_d = bpy.data.cameras.new("FangCam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("FangCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shot(path, dv, target, scale, rx=1200, ry=1000):
        scene.render.resolution_x, scene.render.resolution_y = rx, ry
        cam_d.ortho_scale = scale
        cam.location = target + dv.normalized() * 100
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    tgt = (mn + mx) / 2
    VIEWS = {"lado": Vector((0, -1, 0.02)), "frente": Vector((1, 0.0001, 0.05)),
             "tres_quartos": Vector((0.5, -1, 0.45)), "cima": Vector((0.0001, 0.0001, 1))}
    for name, dv in VIEWS.items():
        shot(os.path.join(PREV, "fang_%s.png" % name), dv, tgt, 19.0)

    if REF and os.path.exists(REF):
        fp = os.path.join(PREV, "_tmp_cmp.png")
        shot(fp, Vector((-0.5, -1, 0.3)), tgt + Vector((0.2, 0, -0.3)), 17.0, 1254, 1254)
        mine = load_np(fp)
        os.remove(fp)
        ref = load_np(REF)
        if ref.shape[:2] != mine.shape[:2]:
            h = min(ref.shape[0], mine.shape[0])
            ref, mine = ref[:h, :], mine[:h, :]
        save_np(np.concatenate([ref, mine], axis=1), os.path.join(PREV, "fang_comparacao.png"))

print("FANG_RESULT", {"tris": tris, "total": total, "dims": dims, "corpo": fdims, "cores": len(PAL), "paleta_px": (PW, PH),
                      "usadas": used, "glb": GLB})
