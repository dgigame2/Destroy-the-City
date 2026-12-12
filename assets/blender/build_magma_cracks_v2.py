# Rachaduras de lava do Magma Titan - v2 (do zero; a v1 foi reprovada por parecer decalque plano).
#
# Ideia: o modelo fica POR CIMA do chao (nada abaixo de z=0). A profundidade e ilusao:
#  - miolo: celulas de Voronoi viram PLACAS de rocha grossas, levantadas e inclinadas; o vao entre
#    elas e a fenda, com paredes que descem ate a lava rente ao chao (z~0.05).
#  - fora do miolo: valas com "labios" de rocha levantados dos dois lados, lava no fundo; ramificam
#    em varios niveis, se ligam (formam celulas) e afinam ate sumir (mais baixas e escuras na ponta).
# Pecas por anel (centro -> fora): Magma2_Rocha_k (paleta), Magma2_Lava_k e Magma2_Brasa_k (Neon no Roblox).
# Low: mesma rede, geometria reduzida (Magma2Low_*).
#
# Rodar: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python assets/blender/build_magma_cracks_v2.py
#   MAGMA_PREVIEW=0 pula renders; MAGMA_REF=<imagem> faz a comparacao; MAGMA_SEED=<n> outra rede.
# Unidades: 1 = 1 stud em escala 1 (raio 100). No lvl 24 (zona 171) o codigo escala x1,71.

import bpy, math, os, random, json, heapq
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
PREV = os.path.join(HERE, "preview")
GLB = os.path.join(HERE, "MagmaCracks_v2.glb")
GLB_LOW = os.path.join(HERE, "MagmaCracks_v2_Low.glb")
PALETTE = os.path.join(HERE, "MagmaCracks_v2_Palette.png")
JSONP = os.path.join(HERE, "magma_cracks_v2_pieces.json")
REF = os.environ.get("MAGMA_REF", "")
PREVIEW = os.environ.get("MAGMA_PREVIEW", "1") == "1"
SEED = int(os.environ.get("MAGMA_SEED", "21"))
rnd = random.Random(SEED)

RM = 100.0
GAME_SCALE = 1.71
RINGS = [0, 14, 30, 48, 66, 84]
LAVA_Z = 0.05


def ring_of(r):
    k = 1
    for i, r0 in enumerate(RINGS):
        if r >= r0:
            k = i + 1
    return k


def clamp(x, a, b):
    return a if x < a else (b if x > b else x)


def smooth(a, b, x):
    t = clamp((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def V2(a, r=1.0):
    return Vector((math.cos(a) * r, math.sin(a) * r))


def angdiff(a, b):
    return (a - b + math.pi) % (2 * math.pi) - math.pi


def cross2(a, b):
    return a.x * b.y - a.y * b.x


# ============================ cores (sRGB 0-255) ============================
LAVA_Y = [(255, 206, 44), (255, 194, 32), (255, 216, 70)]
LAVA_YO = (255, 156, 22)
BRASA = (255, 96, 12)
BRASA2 = (226, 64, 12)
EMBER = (140, 32, 12)
EMBER2 = (80, 30, 20)
HOT_WALL = (226, 92, 32)
HOT_WALL2 = (198, 70, 26)
WARM_WALL = (84, 38, 28)
TRENCH_HOT = (150, 52, 24)
ROCK_WALL = (58, 41, 36)
ROCK_WALL2 = (48, 35, 31)
ROCK_TOP_IN = [(70, 60, 56), (62, 54, 51), (78, 66, 60), (56, 49, 47)]
ROCK_TOP_MID = [(78, 70, 52), (70, 64, 48), (84, 74, 54)]
TURF_TOP = [(88, 150, 62), (80, 140, 56), (96, 158, 66)]   # grama chamuscada (placas de fora)
TURF_CHAMFER = (116, 172, 76)
SOIL_WALL = (72, 52, 40)
CHAMFER_MID = (112, 96, 74)
CHAMFER_IN = (112, 90, 78)
LIP_TOP = [(74, 122, 50), (68, 114, 46), (80, 128, 52)]   # beira levantada = grama chamuscada
SLOPE = (66, 104, 44)
SLOPE_THIN = (74, 120, 50)
HAIR = [(132, 38, 14), (204, 78, 22)]


# ============================ 1) sementes e zona das placas ============================
PH = [rnd.uniform(0, 6.283) for _ in range(3)]


def RZ(a):
    return 57.0 + 5.0 * math.sin(3 * a + PH[0]) + 3.5 * math.sin(5 * a + PH[1]) + 2.0 * math.sin(8 * a + PH[2])


seeds = [Vector((0.0, 0.0))]
a0 = rnd.uniform(0, 6.283)
for k in range(6):
    seeds.append(V2(a0 + k * math.pi / 3 + rnd.uniform(-0.12, 0.12), 11.5 + rnd.uniform(-0.8, 0.8)))
for k in range(10):
    seeds.append(V2(a0 + math.pi / 5 * k + math.pi / 10 + rnd.uniform(-0.1, 0.1), 23.5 + rnd.uniform(-1.5, 1.5)))


def spacing(r):
    return 9.0 + 0.06 * r


for _ in range(30000):
    r = math.sqrt(rnd.uniform(30.0 ** 2, 82.0 ** 2))
    p = V2(rnd.uniform(0, 6.283), r)
    d = spacing(r)
    if all((p - s).length >= d for s in seeds):
        seeds.append(p)

NS = len(seeds)
incl = [s.length < RZ(math.atan2(s.y, s.x)) for s in seeds]


def nearest_seed(p):
    best, bi = 1e18, -1
    for i, s in enumerate(seeds):
        d = (p.x - s.x) ** 2 + (p.y - s.y) ** 2
        if d < best:
            best, bi = d, i
    return bi


def in_plates(p):
    return incl[nearest_seed(p)]


# ============================ 2) Voronoi por recorte de semi-planos ============================
def clip(P, L, f, lab):
    ov, ol = [], []
    n = len(P)
    for k in range(n):
        a, b, la = P[k], P[(k + 1) % n], L[k]
        da, db = f(a), f(b)
        if da <= 0:
            ov.append(a)
            if db <= 0:
                ol.append(la)
            else:
                x = a + (b - a) * (da / (da - db))
                ol.append(la)
                ov.append(x)
                ol.append(lab)
        elif db <= 0:
            x = a + (b - a) * (da / (da - db))
            ov.append(x)
            ol.append(la)
    return ov, ol


cells = []  # por semente: lista de (A, B, vizinho)
for i, s in enumerate(seeds):
    B = 260.0
    P = [Vector((-B, -B)), Vector((B, -B)), Vector((B, B)), Vector((-B, B))]
    L = [-1, -1, -1, -1]
    near = sorted(range(NS), key=lambda j: (seeds[j] - s).length)[1:28]
    for j in near:
        n = (seeds[j] - s).normalized()
        m = (seeds[j] + s) * 0.5
        P, L = clip(P, L, lambda x, n=n, m=m: (x - m).dot(n), j)
        if len(P) < 3:
            break
    cells.append([(P[k], P[(k + 1) % len(P)], L[k]) for k in range(len(P))])

# grafo das fendas do miolo (arestas entre duas celulas incluidas)
SNAP = {}
VPOS = []


def vid(p):
    kx, ky = int(round(p.x * 20)), int(round(p.y * 20))
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for v in SNAP.get((kx + dx, ky + dy), ()):
                if (VPOS[v] - p).length < 0.02:
                    return v
    VPOS.append(p.copy())
    SNAP.setdefault((kx, ky), []).append(len(VPOS) - 1)
    return len(VPOS) - 1


edges = {}  # (i, j) i<j -> dict
bverts = set()
for i in range(NS):
    if not incl[i]:
        continue
    for A, B_, j in cells[i]:
        if (A - B_).length < 1e-4:
            continue
        if j >= 0 and incl[j]:
            if i < j:
                edges[(i, j)] = {"a": vid(A), "b": vid(B_), "main": False}
        else:
            bverts.add(vid(A))
            bverts.add(vid(B_))

adj = {}
for key, e in edges.items():
    adj.setdefault(e["a"], []).append((e["b"], key))
    adj.setdefault(e["b"], []).append((e["a"], key))

for A, B_, j in cells[0]:
    if j >= 0 and incl[j]:
        edges[(min(0, j), max(0, j))]["main"] = True


def zone_t(p):
    return clamp(p.length / RZ(math.atan2(p.y, p.x)), 0.0, 1.0)


for key, e in edges.items():
    mid = (VPOS[e["a"]] + VPOS[e["b"]]) * 0.5
    t = zone_t(mid)
    if e["main"]:
        e["w"] = 1.45  # anel de lava em volta da placa central
    else:
        e["w"] = lerp(0.82, 0.45, t) * rnd.uniform(0.8, 1.2)


# ============================ 3) valas (crescimento) ============================
class Crack:
    pass


cracks = []
HASH = {}
HC = 6.0


def hkey(p):
    return (int(math.floor(p.x / HC)), int(math.floor(p.y / HC)))


def register(ci, si):
    c = cracks[ci]
    a, b = c.pts[si], c.pts[si + 1]
    ks = {hkey(a), hkey(b), hkey((a + b) * 0.5)}
    for k in ks:
        HASH.setdefault(k, []).append((ci, si))


def seg_closest(p, a, b):
    d = b - a
    L2 = d.length_squared
    t = 0.0 if L2 < 1e-9 else clamp((p - a).dot(d) / L2, 0.0, 1.0)
    return a + d * t, t


def find_join(p, me, wme):
    kx, ky = hkey(p)
    best = None
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for ci, si in HASH.get((kx + dx, ky + dy), ()):
                if ci == me.id:
                    continue
                if me.parent is not None and ci == me.parent and me.slen < me.ramp + 2.5:
                    continue
                o = cracks[ci]
                q, t = seg_closest(p, o.pts[si], o.pts[si + 1])
                wo = lerp(o.ws[si], o.ws[si + 1], t)
                lim = wme + 0.6 * wo + 1.6
                d = (q - p).length
                if d < lim and (best is None or d < best[0]):
                    best = (d, ci, si, q, wo)
    return best


queue = []


def taper(t, main=False):
    t = clamp(t, 0.0, 1.0)
    if main:
        return (1.0 - t ** 1.7) ** 0.8  # veio principal: grosso ate longe, afina no fim
    return (1.0 - t) ** 0.7


def grow(start, heading, w0, L, level, parent=None, pidx=0, ramp=1.5, main=False, bias=0.05):
    c = Crack()
    c.id = len(cracks)
    cracks.append(c)
    c.pts, c.ws, c.level, c.parent, c.pidx, c.ramp, c.main = [start.copy()], [w0], level, parent, pidx, ramp, main
    c.inz = [in_plates(start)]
    c.joined = False
    c.join = None
    c.dip = {1: [1.0], -1: [1.0]}
    c.slen = 0.0
    s = 0.0
    nextb = rnd.uniform(3.0, 7.0) + ramp
    ypos = L * rnd.uniform(0.42, 0.6) if (main and level == 0) else 1e9
    side = rnd.choice((1, -1))
    while s < L - 1e-3:
        w = w0 * taper(s / L, main)
        step = clamp(1.7 + 1.8 * w, 1.7, 3.6)
        if L - s < step * 1.4:
            step = L - s
        p = c.pts[-1]
        inz_p = c.inz[-1]
        heading += rnd.gauss(0, (0.075 if inz_p else 0.12) if main else 0.17)
        if main and not inz_p and rnd.random() < 0.12:
            heading += rnd.choice((-1, 1)) * rnd.uniform(0.18, 0.38)  # quina (veio quebrado, nao cano)
        ra = math.atan2(p.y, p.x)
        heading -= bias * angdiff(heading, ra)
        if math.cos(angdiff(heading, ra)) < -0.1 and p.length > 5:
            heading -= 0.35 * angdiff(heading, ra)
        q = p + V2(heading, step)
        s += step
        c.slen = s
        wq = w0 * taper(s / L, main)
        if q.length > 118:
            break
        inz = in_plates(q)
        if inz and not main and s > ramp + 1.0:
            break
        hit = find_join(q, c, wq) if (s > ramp + 0.5 and not inz) else None
        if hit:
            d, ci, si, qq, wo = hit
            c.pts.append(qq)
            c.ws.append(max(wq, 0.12))
            c.inz.append(False)
            c.dip[1].append(1.0)
            c.dip[-1].append(1.0)
            register(c.id, len(c.pts) - 2)
            o = cracks[ci]
            sd = 1 if cross2(o.pts[si + 1] - o.pts[si], p - o.pts[si]) > 0 else -1
            for kk in (si, si + 1):
                o.dip[sd][kk] = min(o.dip[sd][kk], 0.25)
            c.joined = True
            c.join = ci
            break
        c.pts.append(q)
        c.ws.append(wq)
        c.inz.append(inz)
        c.dip[1].append(1.0)
        c.dip[-1].append(1.0)
        register(c.id, len(c.pts) - 2)
        if s >= ypos and not inz:
            queue.append((c.id, len(c.pts) - 1, rnd.choice((1, -1)), heading, wq, L - s, -1, "Y"))
            ypos = 1e9
        elif s >= nextb and level < 3 and wq > 0.2 and L - s > 4 and not inz:
            queue.append((c.id, len(c.pts) - 1, side, heading, wq, L - s, level))
            side = -side
            nextb = s + rnd.uniform(3.5, 7.0) * (1.0 if main else 0.85)
    # pontas: garfo fino perto do fim (fissuras que somem)
    if not c.joined and level < 4 and w0 > 0.15 and len(c.pts) > 4:
        k = int(len(c.pts) * 0.72)
        tang = c.pts[min(k + 1, len(c.pts) - 1)] - c.pts[k - 1]
        hd = math.atan2(tang.y, tang.x)
        rest = sum((c.pts[m + 1] - c.pts[m]).length for m in range(k, len(c.pts) - 1))
        for sd in (1, -1):
            if rnd.random() < 0.85 and not c.inz[k]:
                queue.append((c.id, k, sd, hd, c.ws[k] * 0.8, rest * rnd.uniform(0.7, 1.1) + 2.0, level + 1, "tip"))
    return c


# veios principais: estrela saindo do anel central; atravessam (e cortam) as placas
NMAIN = 8
main_ang = [a0 + math.pi / 6 + 2 * math.pi * k / NMAIN + rnd.uniform(-0.2, 0.2) for k in range(NMAIN)]
for ang in main_ang:
    d = V2(ang)
    r0 = 1e9
    for A, B_, j in cells[0]:
        e = B_ - A
        den = cross2(d, e)
        if abs(den) < 1e-9:
            continue
        t = cross2(A, e) / den
        u = cross2(A, d) / den
        if t > 0 and -1e-6 <= u <= 1 + 1e-6:
            r0 = min(r0, t)
    if r0 > 1e8:
        r0 = 4.0
    grow(d * r0, ang, 1.9, rnd.uniform(96.0, 112.0) - r0, 0, ramp=1.0, main=True, bias=0.1)
mains = [c for c in cracks if c.main]


# ============================ 4) placas (celulas cortadas pelos veios) ============================
def poly_area(P):
    return 0.5 * sum(cross2(P[k], P[(k + 1) % len(P)]) for k in range(len(P)))


def seg_hits_poly(a, b, P):
    t0, t1 = 0.0, 1.0
    cen = sum(P, Vector((0, 0))) / len(P)
    d = b - a
    for k in range(len(P)):
        A, B_ = P[k], P[(k + 1) % len(P)]
        e = B_ - A
        nin = Vector((-e.y, e.x))
        if (cen - A).dot(nin) < 0:
            nin = -nin
        num = (a - A).dot(nin)
        den = d.dot(nin)
        if abs(den) < 1e-12:
            if num < 0:
                return False
            continue
        t = -num / den
        if den > 0:
            t0 = max(t0, t)
        else:
            t1 = min(t1, t)
        if t0 > t1:
            return False
    return True


plates = []
for i in range(NS):
    if not incl[i]:
        continue
    P0 = [A for A, B_, j in cells[i] if (A - B_).length > 1e-4]
    L0 = [("n", j) for A, B_, j in cells[i] if (A - B_).length > 1e-4]
    subs = [(P0, L0)]
    if i != 0:
        for c in mains:
            best = None
            for si in range(len(c.pts) - 1):
                if not (c.inz[si] or c.inz[si + 1]):
                    continue
                a, b = c.pts[si], c.pts[si + 1]
                dd = (b - a).normalized()
                if seg_hits_poly(a - dd * 1.2, b + dd * 1.2, P0):
                    dist = ((a + b) * 0.5 - seeds[i]).length
                    if best is None or dist < best[0]:
                        best = (dist, si)
            if best is None:
                continue
            si = best[1]
            a, b = c.pts[si], c.pts[si + 1]
            nrm = Vector((-(b - a).y, (b - a).x)).normalized()
            lab = ("v", c.id, si)
            new = []
            for Q, LQ in subs:
                for sg in (1.0, -1.0):
                    Q1, L1 = clip(Q, LQ, lambda x, a=a, nrm=nrm, sg=sg: sg * (x - a).dot(nrm), lab)
                    if len(Q1) >= 3 and abs(poly_area(Q1)) > 4.0 and abs(poly_area(Q1)) > 0.035 * sum((Q1[k] - Q1[k - 1]).length for k in range(len(Q1))) ** 2:
                        new.append((Q1, L1))
            subs = new
    for sub_i, (Q, LQ) in enumerate(subs):
        c0 = sum(Q, Vector((0, 0))) / len(Q)
        t = zone_t(c0)
        H0 = lerp(1.7, 0.42, t ** 0.9) * rnd.uniform(0.88, 1.12)
        ed = []
        for k in range(len(Q)):
            A, B_ = Q[k], Q[(k + 1) % len(Q)]
            if (A - B_).length < 1e-4:
                continue
            d = B_ - A
            nin = Vector((-d.y, d.x)).normalized()
            if (c0 - A).dot(nin) < 0:
                nin = -nin
            lab = LQ[k]
            if lab[0] == "v":
                cv = cracks[lab[1]]
                w = max(cv.ws[lab[2]], cv.ws[lab[2] + 1])
                ed.append({"A": A, "n": nin, "top": w, "lean": min(0.22 * H0, 0.35 * w), "crack": True, "w": w})
            elif lab[1] >= 0 and incl[lab[1]]:
                w = edges[(min(i, lab[1]), max(i, lab[1]))]["w"]
                ed.append({"A": A, "n": nin, "top": w, "lean": min(0.22 * H0, 0.35 * w), "crack": True, "w": w})
            else:
                ed.append({"A": A, "n": nin, "top": 0.2, "lean": 0.35 * H0, "crack": False, "w": 0})
        Pp = [Vector((-300, -300)), Vector((300, -300)), Vector((300, 300)), Vector((-300, 300))]
        Ll = [-1] * 4
        for k, e in enumerate(ed):
            Pp, Ll = clip(Pp, Ll, lambda x, e=e: e["top"] - (x - e["A"]).dot(e["n"]), k)
            if len(Pp) < 3:
                break
        if len(Pp) < 3 or -1 in Ll:
            continue
        if poly_area(Pp) < 2.0:
            continue
        plates.append({"i": i * 16 + sub_i, "top": Pp, "lab": Ll, "ed": ed, "H0": H0, "t": t})


def line_x(e, off):
    # linha {x : (x-A).n = off}
    return e["A"] + e["n"] * off, Vector((-e["n"].y, e["n"].x))


def inter(p1, d1, p2, d2):
    den = cross2(d1, d2)
    if abs(den) < 1e-9:
        return None
    t = cross2(p2 - p1, d2) / den
    return p1 + d1 * t


for pl in plates:
    P, Lb, ed = pl["top"], pl["lab"], pl["ed"]
    n = len(P)
    c = sum(P, Vector((0, 0))) / n
    pl["c"] = c
    F = []
    ok = True
    for k in range(n):
        e1, e2 = ed[Lb[k - 1]], ed[Lb[k]]
        p1, d1 = line_x(e1, e1["top"] - e1["lean"])
        p2, d2 = line_x(e2, e2["top"] - e2["lean"])
        x = inter(p1, d1, p2, d2)
        if x is None or (x - P[k]).length > 3.0:
            ok = False
            break
        F.append(x)
    if ok:
        for k in range(n):
            if (F[(k + 1) % n] - F[k]).dot(P[(k + 1) % n] - P[k]) <= 0:
                ok = False
                break
    if not ok:
        lm = min(e["lean"] for e in ed)
        F = [P[k] + (P[k] - c).normalized() * lm for k in range(n)]
    pl["foot"] = F
    # plano inclinado: borda de dentro mais alta (empurrada pelo centro) + aleatorio
    rad = c.normalized() if c.length > 0.5 else V2(rnd.uniform(0, 6.28))
    gdir = (-rad * 0.6 + V2(rnd.uniform(0, 6.283)) * 0.8)
    if gdir.length < 1e-3:
        gdir = -rad
    gdir.normalize()
    ext = max(abs((p - c).dot(gdir)) for p in P) + 1e-3
    tilt = rnd.uniform(0.22, 0.45) * pl["H0"] / ext
    pl["g"] = gdir * tilt


def plate_z(pl, p):
    return max(0.3, pl["H0"] + pl["g"].dot(p - pl["c"]))


# ============================ 5) valas secundarias: continuam as fendas do miolo ============================
for v in bverts:
    if v not in adj:
        continue
    P0 = VPOS[v]
    for u, key in adj[v]:
        e = edges[key]
        d = (P0 - VPOS[u]).normalized()
        hd = math.atan2(d.y, d.x)
        ra = math.atan2(P0.y, P0.x)
        hd = ra + 0.45 * angdiff(hd, ra)
        grow(P0, hd, max(0.45, e["w"] * 1.1), rnd.uniform(18.0, 40.0), 1, ramp=1.5, bias=0.06)

qi = 0
while qi < len(queue):
    item = queue[qi]
    qi += 1
    ci, idx, sd, hd, wb, rest, level = item[:7]
    kind_q = item[7] if len(item) > 7 else ""
    par = cracks[ci]
    if kind_q == "Y":
        # garfo grande do veio principal (forma de Y, como na referencia)
        ang = hd + sd * rnd.uniform(0.38, 0.6)
        par.dip[sd][idx] = min(par.dip[sd][idx], 0.2)
        grow(par.pts[idx], ang, wb * 0.85, rest * rnd.uniform(0.8, 0.95), 1, parent=ci, pidx=idx,
             ramp=par.ws[idx] * 1.4 + 0.8, main=True, bias=0.08)
        continue
    if kind_q == "tip":
        ang = hd + sd * rnd.uniform(0.3, 0.55)
        w = wb
        L = rest
    else:
        ang = hd + sd * rnd.uniform(0.75, 1.35)
        w = wb * rnd.uniform(0.5, 0.72)
        L = rest * rnd.uniform(0.45, 0.85) + 3.0
    if w < 0.08 or L < 2.5:
        continue
    par.dip[sd][idx] = min(par.dip[sd][idx], 0.2)
    if idx > 0:
        par.dip[sd][idx - 1] = min(par.dip[sd][idx - 1], 0.55)
    if idx + 1 < len(par.dip[sd]):
        par.dip[sd][idx + 1] = min(par.dip[sd][idx + 1], 0.55)
    grow(par.pts[idx], ang, w, L, level + 1, parent=ci, pidx=idx, ramp=par.ws[idx] * 1.4 + 0.8, bias=0.04)

# ============================ 6) geometria ============================
# dono de cada face (para o recorte da secao 6b): OWN[0] = ("K", id) vala, ("H", v) junta,
# ("E", key) lava entre placas, ("P", i) placa. Papel: "Y" lava amarela, "S" faixa laranja do
# lado da lava, "C" miolo laranja de vala fina, "R" rocha/beira/placa.
OWN = [None]


class MB:
    def __init__(self):
        self.v, self.f, self.c = [], [], []
        self.o, self.r = [], []

    def face(self, pts, col, want=None, role="R"):
        q = []
        for p in pts:
            if not q or (p - q[-1]).length > 1e-4:
                q.append(p)
        if len(q) > 2 and (q[0] - q[-1]).length < 1e-4:
            q.pop()
        if len(q) < 3:
            return
        nrm = Vector((0, 0, 0))
        for k in range(len(q)):
            a, b = q[k], q[(k + 1) % len(q)]
            nrm += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
        if nrm.length < 1e-5:
            return
        if want is not None and nrm.dot(want) < 0:
            q.reverse()
        base = len(self.v)
        self.v.extend(q)
        self.f.append(tuple(range(base, base + len(q))))
        self.c.append(col)
        self.o.append(OWN[0])
        self.r.append(role)

    def tris(self):
        return sum(len(f) - 2 for f in self.f)


UP = Vector((0, 0, 1))


def V3(p, z):
    return Vector((p.x, p.y, z))


def in_corr(p, margin=0.15):
    # ponto dentro do corredor de lava de um veio principal?
    kx, ky = hkey(p)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for ci, si in HASH.get((kx + dx, ky + dy), ()):
                o = cracks[ci]
                if not o.main:
                    continue
                q, t = seg_closest(p, o.pts[si], o.pts[si + 1])
                if (q - p).length < lerp(o.ws[si], o.ws[si + 1], t) + margin:
                    return True
    return False


def dist_crack(p, o):
    best = (1e18, 0.0)
    for si in range(len(o.pts) - 1):
        q, t = seg_closest(p, o.pts[si], o.pts[si + 1])
        d = (q - p).length
        if d < best[0]:
            best = (d, lerp(o.ws[si], o.ws[si + 1], t))
    return best


def exit_len(path, oid):
    # (comprimento do caminho ate sair da lava do veio oid, rampa da beira depois disso)
    o = cracks[oid]
    s = 0.0
    prev = None
    for k, p in enumerate(path):
        d, w = dist_crack(p, o)
        if k > 0:
            s += (p - path[k - 1]).length
        if d >= w + 0.05:
            if prev is None:
                return (0.0, 0.8 + 0.4 * w)
            pd, pw, ps = prev
            f = clamp(((pw + 0.05) - pd) / max(1e-6, (d - w) - (pd - pw)), 0.0, 1.0)
            return (lerp(ps, s, f), 0.8 + 0.4 * w)
        prev = (d, w, s)
    return (s, 0.8)


def build(lod):
    pieces = {}
    pre = "Magma2Low" if lod else "Magma2"

    def mb(kind, r):
        k = ring_of(r)
        name = "%s_%s_%d" % (pre, kind, k)
        if name not in pieces:
            pieces[name] = MB()
        return pieces[name]

    def core_col(w, k):
        if w >= 0.45:
            return "Lava", LAVA_Y[k % 3]
        if w >= 0.28:
            return "Brasa", LAVA_YO
        if w >= 0.17:
            return "Brasa", BRASA
        if w >= 0.1:
            return "Brasa", BRASA2
        if w >= 0.05:
            return "Rocha", EMBER
        return "Rocha", EMBER2

    # ---- placas
    for pl in plates:
        P, F, Lb, ed, c = pl["top"], pl["foot"], pl["lab"], pl["ed"], pl["c"]
        OWN[0] = ("P", pl["i"])
        n = len(P)
        R = mb("Rocha", c.length)
        pr = random.Random(pl["i"] * 7 + 3)
        tz = pl["t"] + pr.uniform(-0.1, 0.1)
        zone = 0 if tz < 0.42 else (1 if tz < 0.68 else 2)
        topc = pr.choice((ROCK_TOP_IN, ROCK_TOP_MID, TURF_TOP)[zone])
        chc = (CHAMFER_IN, CHAMFER_MID, TURF_CHAMFER)[zone]
        cz = min(0.22, 0.12 * pl["H0"] + 0.05) if not lod else 0.0
        T = [V3(P[k], plate_z(pl, P[k]) - cz) for k in range(n)]
        if lod:
            R.face(T, topc, UP)
        else:
            Ii = []
            for k in range(n):
                d = c - P[k]
                q = P[k] + d.normalized() * min(0.42, 0.28 * d.length)
                Ii.append(V3(q, plate_z(pl, q)))
            R.face(Ii, topc, UP)
            for k in range(n):
                k2 = (k + 1) % n
                out = V3((P[k] + P[k2]) * 0.5 - c, 0).normalized() + UP
                R.face([T[k], T[k2], Ii[k2], Ii[k]], chc, out)
            # fissuras finas no topo (no plano da placa)
            for h in range(rnd.choice((1, 2, 2, 3)) if pl["H0"] > 0.7 else rnd.choice((0, 1))):
                k = rnd.randrange(n)
                k2 = (k + 1) % n
                e_pt = Ii[k].lerp(Ii[k2], rnd.uniform(0.3, 0.7))
                e2 = Vector((e_pt.x, e_pt.y))
                s2 = c + (Vector((Ii[rnd.randrange(n)].x, Ii[rnd.randrange(n)].y)) - c) * rnd.uniform(0.0, 0.35)
                dd = e2 - s2
                if dd.length < 1.2:
                    continue
                nn = Vector((-dd.y, dd.x)).normalized()
                m2 = s2.lerp(e2, 0.5) + nn * rnd.uniform(-0.12, 0.12) * dd.length
                hw = rnd.uniform(0.09, 0.14) * (1 + 0.3 * pl["H0"])
                col = HAIR[h % 2]

                def zz(p):
                    return plate_z(pl, p) + 0.04
                R.face([V3(s2, zz(s2)), V3(m2 + nn * hw, zz(m2 + nn * hw)), V3(m2 - nn * hw, zz(m2 - nn * hw))], col, UP)
                R.face([V3(m2 - nn * hw, zz(m2 - nn * hw)), V3(m2 + nn * hw, zz(m2 + nn * hw)),
                        V3(e2 + nn * hw * 0.7, zz(e2 + nn * hw * 0.7)), V3(e2 - nn * hw * 0.7, zz(e2 - nn * hw * 0.7))], col, UP)
        # paredes: faixa de cima rocha escura, faixa de baixo aquecida (so nas fendas)
        for k in range(n):
            k2 = (k + 1) % n
            e = ed[Lb[k]]
            out = V3((P[k] + P[k2]) * 0.5 - c, 0).normalized()
            Fk, Fk2 = V3(F[k], 0.0), V3(F[k2], 0.0)
            if lod:
                R.face([T[k], Fk, Fk2, T[k2]], HOT_WALL2 if e["crack"] else SOIL_WALL, out)
                continue
            fr = 0.38 if e["crack"] else 0.3
            Mk, Mk2 = Fk.lerp(T[k], fr), Fk2.lerp(T[k2], fr)
            R.face([T[k], Mk, Mk2, T[k2]], (ROCK_WALL if zone < 2 else SOIL_WALL) if e["crack"] else SOIL_WALL, out)
            hot = (HOT_WALL if e["w"] > 1.0 else HOT_WALL2) if e["crack"] else SOIL_WALL
            R.face([Mk, Fk, Fk2, Mk2], hot, out)

    # ---- lava entre as placas (cortada onde passa um veio principal, que ja tem a sua)
    vmaxw = {}
    for key, e in edges.items():
        A, B_ = VPOS[e["a"]], VPOS[e["b"]]
        d = B_ - A
        if d.length < 1e-3:
            continue
        u = d.normalized()
        nn = Vector((-u.y, u.x))
        w = e["w"]
        OWN[0] = ("E", key)
        lean = min(0.22 * 1.2, 0.35 * w)
        foot = w + 0.1  # termina embaixo da placa (a parede cobre)
        for vv in (e["a"], e["b"]):
            vmaxw[vv] = max(vmaxw.get(vv, 0), w)
        N = max(2, int(d.length / 0.7))
        keep = [e["main"] or not in_corr(A + d * ((k + 0.5) / N)) for k in range(N)]
        parts, k = [], 0
        while k < N:
            if keep[k]:
                k0 = k
                while k < N and keep[k]:
                    k += 1
                parts.append((k0 / N, k / N))
            else:
                k += 1
        ch = 0.5 * (w - lean)
        for t0, t1 in parts:
            A2 = A + d * t0 - (u * w if t0 == 0 else u * 0.6)
            B2 = A + d * t1 + (u * w if t1 == 1 else u * 0.6)
            mid = (A2 + B2) * 0.5
            kind, col = core_col(w, key[0])
            rl = "Y" if kind == "Lava" else "C"
            if lod:
                mb(kind, mid.length).face([V3(A2 - nn * foot, LAVA_Z), V3(B2 - nn * foot, LAVA_Z),
                                           V3(B2 + nn * foot, LAVA_Z), V3(A2 + nn * foot, LAVA_Z)], col, UP, rl)
                continue
            mb(kind, mid.length).face([V3(A2 - nn * ch, LAVA_Z), V3(B2 - nn * ch, LAVA_Z),
                                       V3(B2 + nn * ch, LAVA_Z), V3(A2 + nn * ch, LAVA_Z)], col, UP, rl)
            A3, B3 = A + d * t0, A + d * t1
            Bm = mb("Brasa", mid.length)
            for sd in (1, -1):
                Bm.face([V3(A3 + nn * sd * ch, LAVA_Z), V3(B3 + nn * sd * ch, LAVA_Z),
                         V3(B3 + nn * sd * foot, 0.3), V3(A3 + nn * sd * foot, 0.3)], BRASA, UP, "S")
    if not lod:
        for vv, w in vmaxw.items():
            p = VPOS[vv]
            OWN[0] = ("H", vv)
            kind, col = core_col(w, vv)
            mb(kind, p.length).face([V3(p + V2(math.pi / 3 * k + 0.3, w * 0.85), LAVA_Z + 0.004) for k in range(6)], col, UP,
                                    "Y" if kind == "Lava" else "C")

    # ---- valas
    for c in cracks:
        pts, ws = c.pts, c.ws
        OWN[0] = ("K", c.id)
        idx = list(range(len(pts)))
        if lod:
            idx = [i for i in idx if i == 0 or i == len(pts) - 1 or i % 2 == 0]
            if max(ws) < 0.12:
                continue
        if len(idx) < 2:
            continue
        lipc = LIP_TOP[c.id % 3]
        zc = LAVA_Z - 0.002 * min(c.level, 4)
        # arco
        sl = [0.0]
        for a, b in zip(idx, idx[1:]):
            sl.append(sl[-1] + (pts[b] - pts[a]).length)
        since, last = [], None  # distancia desde que o veio saiu da zona das placas
        for m, i in enumerate(idx):
            if c.inz[i]:
                last = sl[m]
            since.append(1e9 if last is None else sl[m] - last)
        # ramo que nasce num veio (ou termina em outro): a beira sobe a partir da BORDA do outro veio,
        # nao do meio dele (o recorte da 6b tira o que ficar por cima da lava do outro)
        e0 = exit_len([pts[i] for i in idx], c.parent) if c.parent is not None else None
        e1 = exit_len([pts[i] for i in reversed(idx)], c.join) if c.join is not None else None
        prof = []
        for m, i in enumerate(idx):
            a = pts[idx[max(m - 1, 0)]]
            b = pts[idx[min(m + 1, len(idx) - 1)]]
            tg = (b - a)
            tg = tg.normalized() if tg.length > 1e-6 else Vector((1, 0))
            nn = Vector((-tg.y, tg.x))
            w = ws[i]
            lip = min(smooth(0.0, c.ramp, sl[m]), smooth(0.0, 3.0, since[m]))
            if e0 is not None:
                lip = min(lip, smooth(e0[0], e0[0] + e0[1], sl[m]))
            if e1 is not None:
                lip = min(lip, smooth(e1[0], e1[0] + e1[1], sl[-1] - sl[m]))
            side = {}
            for sd in (1, -1):
                dipf = c.dip[sd][i]
                H = min(0.8, 0.55 * w + 0.1 * min(1.0, w / 0.1)) * lip * dipf
                xf = w + (0.15 if c.inz[i] else 0.0)
                mf = 0.0 if lod else smooth(0.35, 0.75, w)
                xc = w * (1 - 0.45 * mf)
                zf = zc + 0.2 * mf
                xt = xf + 0.18 * H + 0.04 * lip
                Lp = 0.0 if lod else (0.15 + 0.35 * w) * smooth(0.4, 0.8, w)
                xo = xt + Lp
                zo = H * (1 - 0.25 * Lp / (Lp + 0.5))
                xg = xo + 0.8 * H + 0.1 * lip
                p0 = pts[i]
                side[sd] = [V3(p0 + nn * sd * xc, zc), V3(p0 + nn * sd * xf, zf), V3(p0 + nn * sd * xt, H),
                            V3(p0 + nn * sd * xo, zo), V3(p0 + nn * sd * xg, 0.0)]
            prof.append((side, w))
        for m in range(len(idx) - 1):
            (s1, w1), (s2, w2) = prof[m], prof[m + 1]
            wm = 0.5 * (w1 + w2)
            mid = (pts[idx[m]] + pts[idx[m + 1]]) * 0.5
            r = mid.length
            kind, col = core_col(wm, c.id + m)
            mb(kind, r).face([s1[-1][0], s2[-1][0], s2[1][0], s1[1][0]], col, UP, "Y" if kind == "Lava" else "C")
            if c.inz[idx[m]] and c.inz[idx[m + 1]]:
                # dentro das placas: so a lava; as paredes sao as das placas
                if not lod and wm > 0.3:
                    for sd in (1, -1):
                        a, b = s1[sd], s2[sd]
                        mb("Brasa", r).face([a[0], b[0], b[1], a[1]], BRASA, UP, "S")
                continue
            wallc = TRENCH_HOT if wm > 0.45 else (WARM_WALL if wm > 0.2 else ROCK_WALL)
            R = mb("Rocha", r)
            for sd in (1, -1):
                a, b = s1[sd], s2[sd]
                nrm_out = V3(((a[4] + b[4]) * 0.5).xy - mid, 0).normalized()
                if not lod and wm > 0.3:
                    mb("Brasa", r).face([a[0], b[0], b[1], a[1]], BRASA, UP, "S")
                R.face([a[1], b[1], b[2], a[2]], wallc, -nrm_out + UP * 0.2)
                if not lod and wm > 0.3:
                    R.face([a[2], b[2], b[3], a[3]], lipc, UP)
                R.face([a[3], b[3], b[4], a[4]], SLOPE if wm > 0.25 else SLOPE_THIN, nrm_out + UP)
    return pieces


# ============================ 6b) lava limpa: recorte geometrico ============================
# Ramo, parede, beira, placa ou faixa de outra peca nao pode ficar por cima da lava amarela de
# outro dono. Cada face perde (recorte 2D exato, z interpolado) a pegada das lavas que a regra manda:
#  - lava amarela "Y": perde a amarela de vala com mais prioridade (veio pai > ramo; vala > junta/fenda),
#    para nao brigar (z-fighting) por baixo do veio;
#  - faixa "S" / miolo laranja "C" e placa "P": perdem a amarela de vala de outro dono;
#  - rocha "R" de vala (parede, beira, rampa): perde amarela e faixa de qualquer outro dono.
def prio(o):
    return (("K", "H", "E", "P").index(o[0]),) + (tuple(o[1]) if isinstance(o[1], tuple) else (o[1],))


def cuts(fo, fr, ko, kr):
    if ko == fo:
        return False
    if fr == "Y":
        return kr == "Y" and ko[0] == "K" and prio(ko) < prio(fo)
    if fr in ("S", "C") or fo[0] == "P":
        # junta de fendas entre placas e lava que passa por baixo da parede da placa sao do desenho
        return kr == "Y" and ko[0] == "K"
    return True


def clip3(P, g):
    # mantem a parte com g(xy) <= 0; z (e x, y) interpolados na aresta
    out = []
    n = len(P)
    for k in range(n):
        a, b = P[k], P[(k + 1) % n]
        da, db = g(a), g(b)
        if da <= 0:
            out.append(a)
        if (da < 0 < db) or (db < 0 < da):
            out.append(a + (b - a) * (da / (da - db)))
    return out


def area3(P):
    nrm = Vector((0, 0, 0))
    for k in range(len(P)):
        a, b = P[k], P[(k + 1) % len(P)]
        nrm += a.cross(b)
    return 0.5 * nrm.length


def ok_poly(P):
    return len(P) >= 3 and area3(P) > 1e-5


def edge_fn(a, b):
    ex, ey = b.x - a.x, b.y - a.y
    return lambda x: ex * (x.y - a.y) - ey * (x.x - a.x)  # > 0 = lado de dentro (triangulo CCW)


def subtract(P, T):
    # P menos o poligono convexo T (CCW): ate len(T) pedacos convexos
    gs = [edge_fn(T[k], T[(k + 1) % len(T)]) for k in range(len(T))]
    if any(all(g(p) <= 1e-9 for p in P) for g in gs):
        return [P]  # nao encosta
    rem, out = P, []
    for g in gs:
        o = clip3(rem, g)
        if ok_poly(o):
            out.append(o)
        rem = clip3(rem, lambda x, g=g: -g(x))
        if not ok_poly(rem):
            break
    if abs(sum(area3(o) for o in out) - area3(P)) < 1e-6:
        return [P]  # so tocou a borda: nao corta a toa
    return out


GC = 4.0


def bb2(P):
    return (min(p.x for p in P), min(p.y for p in P), max(p.x for p in P), max(p.y for p in P))


def lava_index(pieces):
    tris, grid = [], {}
    for m in pieces.values():
        for fi, f in enumerate(m.f):
            if m.r[fi] not in ("Y", "S"):
                continue
            q = [m.v[i].xy for i in f]
            if poly_area(q) < 0:
                q.reverse()
            n = len(q)
            convex = all(cross2(q[(k + 1) % n] - q[k], q[(k + 2) % n] - q[(k + 1) % n]) >= -1e-9 for k in range(n))
            if convex:
                polys = [q]
            else:
                polys = [[q[0], q[k], q[k + 1]] for k in range(1, n - 1)]
            for T in polys:
                ar = poly_area(T)
                if ar < 1e-7:
                    continue
                b = bb2(T)
                ti = len(tris)
                tris.append((T, b, m.o[fi], m.r[fi]))
                for gx in range(int(math.floor(b[0] / GC)), int(math.floor(b[2] / GC)) + 1):
                    for gy in range(int(math.floor(b[1] / GC)), int(math.floor(b[3] / GC)) + 1):
                        grid.setdefault((gx, gy), []).append(ti)
    return tris, grid


def near_tris(idx, P, fo, fr):
    tris, grid = idx
    b = bb2(P)
    seen = set()
    for gx in range(int(math.floor(b[0] / GC)), int(math.floor(b[2] / GC)) + 1):
        for gy in range(int(math.floor(b[1] / GC)), int(math.floor(b[3] / GC)) + 1):
            for ti in grid.get((gx, gy), ()):
                if ti in seen:
                    continue
                seen.add(ti)
                T, tb, ko, kr = tris[ti]
                if tb[0] > b[2] or tb[2] < b[0] or tb[1] > b[3] or tb[3] < b[1]:
                    continue
                if cuts(fo, fr, ko, kr):
                    yield T, ko


def inside_tri(T, p, margin):
    for k in range(len(T)):
        a, b = T[k], T[(k + 1) % len(T)]
        e = b - a
        if cross2(e, p - a) < margin * e.length:
            return False
    return True


def audit(pieces, idx, margin=0.03):
    # amostra cada face (miolo + perto dos cantos e meios das arestas) contra as lavas que ela nao pode cobrir
    bad, kinds = 0, {}
    for m in pieces.values():
        for fi, f in enumerate(m.f):
            q = [m.v[i] for i in f]
            fo, fr = m.o[fi], m.r[fi]
            cen = sum(q, Vector((0, 0, 0))) / len(q)
            smp = [cen] + [cen.lerp(p, 0.9) for p in q] + [cen.lerp((q[k] + q[(k + 1) % len(q)]) * 0.5, 0.9) for k in range(len(q))]
            hit = None
            for T, ko in near_tris(idx, q, fo, fr):
                if any(inside_tri(T, s.xy, margin) for s in smp):
                    hit = ko
                    break
            if hit is not None:
                bad += 1
                kk = "%s%s>%s" % (fo[0], fr, hit[0])
                kinds[kk] = kinds.get(kk, 0) + 1
    return bad, kinds


def merge_parts(parts):
    # junta pedacos vizinhos (mesma face de origem) enquanto a uniao continuar convexa: menos tris
    if len(parts) < 2:
        return parts
    nrm = Vector((0, 0, 0))
    for P in parts:
        for k in range(len(P)):
            nrm += P[k].cross(P[(k + 1) % len(P)])
    ax = max(range(3), key=lambda i: abs(nrm[i]))
    u, v = [i for i in range(3) if i != ax]
    sgn = 1 if nrm[ax] >= 0 else -1

    def key(p):
        return (round(p.x, 5), round(p.y, 5), round(p.z, 5))

    def tidy(P):
        q = []
        for p in P:
            if not q or key(p) != key(q[-1]):
                q.append(p)
        if len(q) > 1 and key(q[0]) == key(q[-1]):
            q.pop()
        changed = True
        while changed and len(q) > 3:
            changed = False
            for k in range(len(q)):
                a, b, c = q[k - 1], q[k], q[(k + 1) % len(q)]
                if (b - a).cross(c - b).length < 1e-7 * max(1e-6, (c - a).length):
                    q.pop(k)
                    changed = True
                    break
        return q

    def convex(P):
        n = len(P)
        for k in range(n):
            a, b, c = P[k], P[(k + 1) % n], P[(k + 2) % n]
            z = (b[u] - a[u]) * (c[v] - b[v]) - (b[v] - a[v]) * (c[u] - b[u])
            if z * sgn < -1e-9:
                return False
        return True

    parts = [tidy(P) for P in parts]
    merged = True
    while merged:
        merged = False
        for i in range(len(parts)):
            A = parts[i]
            ka = [key(p) for p in A]
            for j in range(i + 1, len(parts)):
                B = parts[j]
                kb = [key(p) for p in B]
                posb = {k: n for n, k in enumerate(kb)}
                for s in range(len(A)):
                    a0, a1 = ka[s], ka[(s + 1) % len(A)]
                    if a1 in posb and a0 in posb and posb[a0] == (posb[a1] + 1) % len(B):
                        # A: ... a0 a1 ...   B: ... a1 a0 ...  -> A ate a0, depois B de a0 ate a1
                        C = [A[(s + 1 + t) % len(A)] for t in range(len(A))]  # comeca em a1, termina em a0
                        jb = posb[a0]
                        C += [B[(jb + t) % len(B)] for t in range(1, len(B) - 1)]  # B depois de a0 ate antes de a1
                        C = tidy(C)
                        if len(C) >= 3 and convex(C):
                            parts[i] = C
                            parts.pop(j)
                            merged = True
                        break
                if merged:
                    break
            if merged:
                break
    return parts


TRI_GROW = {}


def clean(pieces):
    idx = lava_index(pieces)
    before = audit(pieces, idx)
    out = {}
    cut_faces = 0
    for name, m in pieces.items():
        nm = MB()
        for fi, f in enumerate(m.f):
            q = [m.v[i] for i in f]
            fo, fr = m.o[fi], m.r[fi]
            parts = [q]
            touched = False
            for T, ko in near_tris(idx, q, fo, fr):
                nxt = []
                for P in parts:
                    res = subtract(P, T)
                    if len(res) != 1 or res[0] is not P:
                        touched = True
                    nxt.extend(res)
                parts = nxt
                if not parts:
                    break
            cut_faces += touched
            if touched:
                parts = merge_parts(parts)
            kk = fo[0] + fr
            TRI_GROW[kk] = TRI_GROW.get(kk, 0) + sum(len(P) - 2 for P in parts) - (len(q) - 2)
            OWN[0] = fo
            for P in parts:
                nm.face(P, m.c[fi], None, fr)
        if nm.f:
            out[name] = nm
    after = audit(out, idx)
    return out, before, after, cut_faces


pieces_hi = build(0)
pieces_lo = build(1)
pieces_hi, AUD_HI_B, AUD_HI_A, CUT_HI = clean(pieces_hi)
pieces_lo, AUD_LO_B, AUD_LO_A, CUT_LO = clean(pieces_lo)
print("MAGMA2_AUDIT", json.dumps({"hi_before": AUD_HI_B, "hi_after": AUD_HI_A, "hi_faces_cut": CUT_HI,
                                  "lo_before": AUD_LO_B, "lo_after": AUD_LO_A, "lo_faces_cut": CUT_LO,
                                  "tri_growth": TRI_GROW}))

# ============================ 7) paleta, materiais, objetos ============================
allmb = list(pieces_hi.values()) + list(pieces_lo.values())
PX, COLS = 8, 16
PAL = sorted(set(c for m in allmb for c in m.c), key=lambda c: (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2], c))
PIDX = {c: i for i, c in enumerate(PAL)}
ROWS = (len(PAL) + COLS - 1) // COLS
PW, PH_ = COLS * PX, ROWS * PX


def uv_of(ci):
    return ((ci % COLS * PX + PX * 0.5) / PW, 1.0 - ((ci // COLS) * PX + PX * 0.5) / PH_)


img = bpy.data.images.new("MagmaCracks_v2_Palette", PW, PH_, alpha=False)
_px = np.zeros((PH_, PW, 4), dtype=np.float32)
_px[..., 3] = 1.0
for ci, c in enumerate(PAL):
    y, x = (ci // COLS) * PX, (ci % COLS) * PX
    yy = PH_ - y - PX  # pixels do Blender comecam embaixo
    _px[yy:yy + PX, x:x + PX, :3] = np.array(c, dtype=np.float32) / 255.0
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
    b.inputs["Roughness"].default_value = 0.9
    if "Emission Color" in b.inputs:
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 0.0
    return m


MATS = {k: make_mat("Magma2_%s_Mat" % k) for k in ("Rocha", "Lava", "Brasa")}


def make_obj(name, m):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in m.v], [], m.f)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly, col in zip(me.polygons, m.c):
        uv = uv_of(PIDX[col])
        for li in poly.loop_indices:
            uvl.data[li].uv = uv
    for poly in me.polygons:
        poly.use_smooth = False
    me.materials.append(MATS[name.split("_")[1]])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)


def order(name):
    p = name.split("_")
    return (int(p[2]), ("Rocha", "Brasa", "Lava").index(p[1]))


objs_hi = [make_obj(n, pieces_hi[n]) for n in sorted(pieces_hi, key=order)]
objs_lo = [make_obj(n, pieces_lo[n]) for n in sorted(pieces_lo, key=order)]
bpy.context.view_layer.update()


def tri_count(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def bbox(o):
    vs = [o.matrix_world @ v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return mn, mx


def to_roblox(v):
    # Blender (x, y, z) -> glTF (x, z, -y) -> import do Roblox gira 180 em Y: (-x, z, y) (conferir no import)
    return [round(-v.x, 3), round(v.z, 3), round(v.y, 3)]


def info_of(objs):
    inf = {}
    for o in objs:
        mn, mx = bbox(o)
        inf[o.name] = {"tris": tri_count(o), "ring": int(o.name.rsplit("_", 1)[1]),
                       "size_blender": [round(mx[i] - mn[i], 3) for i in range(3)],
                       "offset_roblox": to_roblox((mn + mx) * 0.5), "min_z": round(mn.z, 4)}
    return inf


inf_hi, inf_lo = info_of(objs_hi), info_of(objs_lo)
tot_hi = sum(v["tris"] for v in inf_hi.values())
tot_lo = sum(v["tris"] for v in inf_lo.values())
minz = min(v["min_z"] for v in list(inf_hi.values()) + list(inf_lo.values()))
ptops = sorted(max(plate_z(pl, p) for p in pl["top"]) for pl in plates)
maxz = max(bbox(o)[1].z for o in objs_hi)
lipmax = max((min(0.8, 0.55 * w + 0.1) for c in cracks if not any(c.inz) for w in c.ws), default=0)

jets = []
mains = [c for c in cracks if c.main]
for c in mains:
    for f in (0.35, 0.7):
        best = min(c.pts, key=lambda p: abs(p.length - RM * f))
        if abs(best.length - RM * f) < 6:
            jets.append([round(-best.x, 2), round(best.y, 2)])

with open(JSONP, "w") as fh:
    json.dump({"seed": SEED, "model_radius": RM, "game_scale_lvl24": GAME_SCALE, "rings": RINGS,
               "tris_total": tot_hi, "tris_total_low": tot_lo, "pieces": inf_hi, "pieces_low": inf_lo,
               "relief": {"plate_top_max": round(ptops[-1], 2), "plate_top_median": round(ptops[len(ptops) // 2], 2),
                          "lip_max": round(lipmax, 2), "max_z": round(maxz, 2), "min_z": minz,
                          "max_z_studs_lvl24": round(maxz * GAME_SCALE, 2)},
               "neon_pieces": "Magma2_Lava_* (amarelo) e Magma2_Brasa_* (laranja); Rocha_* = paleta sem Neon",
               "jets_xz_roblox": jets, "plates": len(plates), "cracks": len(cracks), "cores": len(PAL)}, fh, indent=1)


def export(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True)


export(objs_hi, GLB)
export(objs_lo, GLB_LOW)

print("MAGMA2_RESULT", json.dumps({"total": tot_hi, "low": tot_lo, "plates": len(plates), "cracks": len(cracks),
                                   "cores": len(PAL), "minz": minz, "maxz": round(maxz, 2),
                                   "plate_top_med": round(ptops[len(ptops) // 2], 2),
                                   "pieces": {k: v["tris"] for k, v in inf_hi.items()},
                                   "pieces_low": {k: v["tris"] for k, v in inf_lo.items()}}))


# ============================ 8) previas ============================
def save_np(arr, path):
    h, w = arr.shape[:2]
    im = bpy.data.images.new("tmp_out", w, h, alpha=True)
    im.pixels.foreach_set(np.clip(arr, 0, 1).astype(np.float32).ravel())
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


def box_blur(a, r):
    for ax in (0, 1):
        c = np.cumsum(np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in range(a.ndim)], mode="edge"), axis=ax)
        sl_hi = [slice(None)] * a.ndim
        sl_lo = [slice(None)] * a.ndim
        sl_hi[ax] = slice(2 * r + 1, None)
        sl_lo[ax] = slice(0, -(2 * r + 1))
        a = (c[tuple(sl_hi)] - c[tuple(sl_lo)]) / (2 * r + 1)
    return a


def glow(a, strength=0.6):
    rgb = a[..., :3]
    m = ((rgb[..., 0] > 0.82) & (rgb[..., 1] > 0.3) & (rgb[..., 2] < 0.55) & (rgb[..., 0] - rgb[..., 2] > 0.4))
    # brilho do Neon: halo laranja (nao branco) em volta da lava
    g = m.astype(np.float32)[..., None] * np.array([1.0, 0.42, 0.06], dtype=np.float32)
    r = max(2, a.shape[1] // 220)
    for _ in range(3):
        g = box_blur(g, r)
    out = a.copy()
    out[..., :3] = 1 - (1 - rgb) * (1 - np.clip(g * strength, 0, 1))
    return out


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
        scene.eevee.taa_render_samples = 24
    except AttributeError:
        pass
    scene.view_settings.view_transform = "Standard"
    # previa do Neon: cor exata da paleta (sem luz do sol somando e lavando para branco)
    for name, em in (("Lava", 1.0), ("Brasa", 1.0), ("Rocha", 0.0)):
        nt = MATS[name].node_tree
        b = nt.nodes.get("Principled BSDF")
        if em > 0:
            for lk in list(b.inputs["Base Color"].links):
                nt.links.remove(lk)
            b.inputs["Base Color"].default_value = (0, 0, 0, 1)
            if "Specular IOR Level" in b.inputs:
                b.inputs["Specular IOR Level"].default_value = 0.0
        if "Emission Strength" in b.inputs:
            b.inputs["Emission Strength"].default_value = em
    bpy.ops.mesh.primitive_plane_add(size=900, location=(0, 0, -0.002))
    ground = bpy.context.active_object
    gm = bpy.data.materials.new("PrevGround")
    gm.use_nodes = True
    gb = gm.node_tree.nodes.get("Principled BSDF")
    gb.inputs["Base Color"].default_value = (0.13, 0.42, 0.07, 1)
    gb.inputs["Roughness"].default_value = 1.0
    ground.data.materials.append(gm)
    world = bpy.data.worlds.new("Magma2World")
    world.use_nodes = True
    world.node_tree.nodes.get("Background").inputs[0].default_value = (0.55, 0.7, 0.9, 1.0)
    world.node_tree.nodes.get("Background").inputs[1].default_value = 0.7
    scene.world = world
    sun_d = bpy.data.lights.new("Magma2Sun", "SUN")
    sun_d.energy = 4.0
    try:
        sun_d.angle = math.radians(2.0)
    except AttributeError:
        pass
    sun = bpy.data.objects.new("Magma2Sun", sun_d)
    LIGHT = Vector((-0.7, 0.45, 0.62))
    sun.rotation_euler = LIGHT.to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(sun)
    cam_d = bpy.data.cameras.new("Magma2Cam")
    cam_d.clip_end = 3000.0
    cam_d.clip_start = 0.5
    cam = bpy.data.objects.new("Magma2Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shot(path, dv, target, dist, ortho=False, lens=30, rx=1100, ry=1100, post=True):
        scene.render.resolution_x, scene.render.resolution_y = rx, ry
        cam_d.type = "ORTHO" if ortho else "PERSP"
        cam_d.ortho_scale = dist
        cam_d.lens = lens
        cam.location = target + dv.normalized() * (800 if ortho else dist)
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        if post:
            save_np(glow(load_np(path)), path)

    def show(objs):
        for o in objs_hi + objs_lo:
            o.hide_render = o not in objs

    O = Vector((0, 0, 0))
    show(objs_hi)
    shot(os.path.join(PREV, "magma_cracks_v2_cima.png"), Vector((0.0001, 0.0001, 1)), O, 235, ortho=True)
    shot(os.path.join(PREV, "magma_cracks_v2_tres_quartos_baixo.png"), Vector((0.3, -1, 0.4)), Vector((0, 10, 0)), 150, lens=32)
    shot(os.path.join(PREV, "magma_cracks_v2_perto.png"), Vector((0.35, -1, 0.5)), Vector((4, 6, 0.5)), 42, lens=28)

    # veio grosso de fora, onde nascem os ramos (lava tem que estar limpa)
    vs = []
    for c in [c for c in cracks if c.main and c.level == 0][:3]:
        p = min(c.pts, key=lambda p: abs(p.length - 66.0))
        vs.append(Vector((p.x, p.y, 0.0)))
    fr = []
    for v in vs:
        fp = os.path.join(PREV, "_tmp_v.png")
        shot(fp, Vector((0.0001, 0.0001, 1)), v, 34, ortho=True, rx=600, ry=600)
        fr.append(load_np(fp))
        os.remove(fp)
    save_np(np.concatenate(fr, axis=1), os.path.join(PREV, "magma_cracks_v2_veio_cima.png"))
    fr = []
    for v in vs:
        fp = os.path.join(PREV, "_tmp_v.png")
        shot(fp, Vector((0.3, -1, 0.75)), v, 26, lens=28, rx=600, ry=600)
        fr.append(load_np(fp))
        os.remove(fp)
    save_np(np.concatenate(fr, axis=1), os.path.join(PREV, "magma_cracks_v2_veio_perto.png"))
    print("MAGMA2_VEIOS", [(round(v.x, 2), round(v.y, 2)) for v in vs])

    frames = []
    for upto in (2, 4, 6):
        show([o for o in objs_hi if int(o.name.rsplit("_", 1)[1]) <= upto])
        fp = os.path.join(PREV, "_tmp_grow_%d.png" % upto)
        shot(fp, Vector((0.0001, 0.0001, 1)), O, 235, ortho=True, rx=600, ry=600)
        frames.append(load_np(fp))
        os.remove(fp)
    save_np(np.concatenate(frames, axis=1), os.path.join(PREV, "magma_cracks_v2_crescimento.png"))

    fr = []
    for objs in (objs_hi, objs_lo):
        show(objs)
        fp = os.path.join(PREV, "_tmp_lod.png")
        shot(fp, Vector((0.25, -1, 0.6)), O, 200, lens=32, rx=800, ry=800)
        fr.append(load_np(fp))
        os.remove(fp)
    save_np(np.concatenate(fr, axis=1), os.path.join(PREV, "magma_cracks_v2_hi_vs_low.png"))
    show(objs_hi)

    if REF and os.path.exists(REF):
        ref = load_np(REF)
        h, w = ref.shape[:2]
        fp = os.path.join(PREV, "_tmp_cmp.png")
        shot(fp, Vector((0.0, -1, 1.5)), Vector((0, -4, 0)), 165, lens=30, rx=w, ry=h)
        mine = load_np(fp)
        os.remove(fp)
        save_np(np.concatenate([ref, mine], axis=1), os.path.join(PREV, "magma_cracks_v2_comparacao.png"))
