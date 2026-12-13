# Rachaduras de lava do Volcanic Cataclysm (Q do Magma Titan) - rede de veios vista de cima, cor por paleta UV. (v2)
# Referencia (images/13.webp): hexagono de lava no centro, 6 veios grossos (+2 que saem deles) ramificando e afinando
#   ate a borda; aneis de rachaduras em zigue-zague ligando veios vizinhos (celulas hexagonais); miolo amarelo vivo,
#   faixa laranja e beira escura queimada; placas de rocha escura (tesselacao entre os veios) rachadas e um pouco
#   levantadas/inclinadas perto do centro.
# Eixos Blender: chao = plano XY, +Z = para cima. 1 unidade = 1 stud. Raio da rede = 100 (RM): o codigo escala por
#   raio da zona de dano / 100. Origem 0,0,0 = centro da rede, no chao.
# Pecas por ANEL (distancia ao centro), para o codigo revelar do centro para fora (aneis: RINGS):
#   Magma_Borda_1..6 (faixa laranja + beira escura; paleta), Magma_Nucleo_1..6 (miolo estreito por cima: Neon no
#   codigo), Magma_Placas_1..4 (placas de rocha com rachaduras finas e fundo escuro entre elas; paleta).
# Saida: MagmaCracks.glb, MagmaCracks_Palette.png, magma_cracks_pieces.json (tris, offsets no eixo do Roblox,
#   jatos ao longo dos veios principais), preview/magma_cracks_*.png.
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_magma_cracks.py
#   MAGMA_PREVIEW=0 pula renders; MAGMA_REF=<imagem> gera preview/magma_cracks_comparacao.png; MAGMA_SEED=<n>.
import bpy, bmesh, math, os, random, json
from collections import deque
import numpy as np
from mathutils import Vector

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "MagmaCracks_Palette.png")
GLB = os.path.join(DIR, "MagmaCracks.glb")
JSONP = os.path.join(DIR, "magma_cracks_pieces.json")
PREV = os.path.join(DIR, "preview")
REF = os.environ.get("MAGMA_REF", "")
PREVIEW = os.environ.get("MAGMA_PREVIEW", "1") == "1"
SEED = int(os.environ.get("MAGMA_SEED", "13"))

RM = 100.0                              # raio da rede (studs em escala 1)
RINGS = [0, 12, 28, 46, 64, 82]         # comeco (raio) de cada anel 1..6
PLATE_R = 64.0                          # placas so ate o anel 4
rnd = random.Random(SEED)

if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


def ring_of(r):
    k = 1
    for i, s in enumerate(RINGS):
        if r >= s:
            k = i + 1
    return k


class MB:
    """malha simples; c = cor RGB (0-255) por triangulo (vira indice de paleta no fim)."""
    def __init__(s):
        s.v, s.f, s.c = [], [], []

    def vert(s, p):
        s.v.append(Vector(p))
        return len(s.v) - 1

    def tri(s, a, b, c, col, out=None):
        if out is not None:
            n = (s.v[b] - s.v[a]).cross(s.v[c] - s.v[a])
            if n.dot(out) < 0:
                b, c = c, b
        s.f.append((a, b, c))
        s.c.append(col)

    def quad(s, a, b, c, d, col, out=None):
        s.tri(a, b, c, col, out)
        s.tri(a, c, d, col, out)


def V2(a, r):
    return Vector((math.cos(a) * r, math.sin(a) * r))


def angdiff(a, b):
    return (a - b + math.pi) % (2 * math.pi) - math.pi


def lerp(a, b, f):
    return a + (b - a) * f


def q(c):
    return tuple(int(max(0, min(255, round(x)))) for x in c)


def clip_circle(p, qq):
    """ponto onde o segmento p->qq cruza o circulo RM (p dentro)."""
    d = qq - p
    a = d.dot(d)
    b = 2 * p.dot(d)
    c = p.dot(p) - RM * RM
    t = (-b + math.sqrt(max(0.0, b * b - 4 * a * c))) / (2 * a)
    return p + d * max(0.0, min(1.0, t))


# ---------------- rede de veios (polilinhas com largura por vertice) ----------------
lines = []   # {"pts": [Vector2], "ws": [largura], "closed": bool, "kind": str}


def grow(p, heading, length, wfun, bias, wander, step):
    pts, ws = [p.copy()], [wfun(0.0, p.length)]
    done = 0.0
    while done < length:
        s = rnd.uniform(*step)
        radial = math.atan2(p.y, p.x)
        heading += rnd.uniform(-wander, wander)
        heading += angdiff(radial, heading) * bias
        qq = p + V2(heading, s)
        done += s
        if qq.length >= RM:
            qq = clip_circle(p, qq)
            pts.append(qq)
            ws.append(wfun(min(1.0, done / length), qq.length))
            break
        pts.append(qq)
        ws.append(wfun(min(1.0, done / length), qq.length))
        p = qq
    return pts, ws


def heading_at(pts, i):
    d = pts[min(len(pts) - 1, i + 1)] - pts[max(0, i - 1)]
    return math.atan2(d.y, d.x)


def main_w(_f, r):
    return 4.4 * (1 - 0.72 * min(1.0, r / RM) ** 1.4)


# hexagono do centro
A0 = rnd.uniform(0, math.pi / 3)
hexv = [V2(A0 + k * math.pi / 3 + rnd.uniform(-0.1, 0.1), 7.0 * rnd.uniform(0.9, 1.1)) for k in range(6)]
lines.append({"pts": hexv, "ws": [2.8] * 6, "closed": True, "kind": "hex"})

mains = []
for k in range(6):
    p = hexv[k]
    pts, ws = grow(p, math.atan2(p.y, p.x), 400.0, main_w, 0.3, 0.3, (4.5, 7.0))
    mains.append(pts)
    lines.append({"pts": pts, "ws": ws, "closed": False, "kind": "main"})
def point_at_radius(pts, rr):
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        if a.length <= rr <= b.length:
            f = (rr - a.length) / max(1e-6, b.length - a.length)
            return a.lerp(b, f)
    return None


def angle_at(pts, rr):
    p = point_at_radius(pts, rr) or pts[-1]
    return math.atan2(p.y, p.x)


# 2 veios grossos extras nas 2 maiores folgas entre os principais (a ref tem 7-8 veios grossos), saindo do anel 17
for _ in range(2):
    angs = sorted(angle_at(pts, 17) for pts in mains)
    gaps = [((angs[(i + 1) % len(angs)] - angs[i]) % (2 * math.pi), angs[i]) for i in range(len(angs))]
    gap, a0 = max(gaps)
    a = a0 + gap * rnd.uniform(0.42, 0.58)
    p = V2(a, 17 * rnd.uniform(0.95, 1.05))
    epts, ews = grow(p, a, 400.0, lambda f, r: 0.85 * main_w(f, r), 0.3, 0.3, (4.5, 7.0))
    lines.append({"pts": epts, "ws": ews, "closed": False, "kind": "main"})
    mains.append(epts)


def branch_from(pts, ws, i, side, length, wend, bias, wander, step):
    w0 = 0.55 * ws[i]
    return grow(pts[i], heading_at(pts, i) + side * rnd.uniform(0.65, 1.1), length,
                lambda f, _r: lerp(w0, wend, f), bias, wander, step)


# galhos dos veios grossos e alguns galhinhos (a ref e mais rede que arbusto: poucas pontas soltas)
for ln in [x for x in lines if x["kind"] == "main"]:
    pts, ws = ln["pts"], ln["ws"]
    side = rnd.choice((-1, 1))
    for i in range(2, len(pts) - 1):
        r = pts[i].length
        if r < 22 or r > 92 or rnd.random() > 0.5:
            continue
        side = -side
        bpts, bws = branch_from(pts, ws, i, side, rnd.uniform(16, 36) * (1 - 0.3 * r / RM), 0.35,
                                0.03, 0.3, (4.0, 6.5))
        lines.append({"pts": bpts, "ws": bws, "closed": False, "kind": "branch"})
        for j in range(1, len(bpts) - 1):
            if rnd.random() > 0.3:
                continue
            tpts, tws = branch_from(bpts, bws, j, rnd.choice((-1, 1)), rnd.uniform(6, 13), 0.25,
                                    0.05, 0.4, (2.5, 4.5))
            lines.append({"pts": tpts, "ws": tws, "closed": False, "kind": "twig"})


# aneis de rachaduras em zigue-zague ligando veios grossos vizinhos (celulas hexagonais perto do centro)
ring_mains = sorted(mains, key=lambda pts: angle_at(pts, 17))
NM = len(ring_mains)
for rr, prob, w in ((17, 1.0, 2.0), (29, 0.85, 1.5), (42, 0.75, 1.15), (56, 0.55, 0.9)):
    for k in range(NM):
        if rnd.random() > prob:
            continue
        a = point_at_radius(ring_mains[k], rr * rnd.uniform(0.92, 1.08))
        b = point_at_radius(ring_mains[(k + 1) % NM], rr * rnd.uniform(0.92, 1.08))
        if a is None or b is None or (a - b).length < 4:
            continue
        seg = max(2, int((a - b).length / 5))
        pts, ws = [a], [w]
        for s in range(1, seg):
            m = a.lerp(b, s / seg)
            bulge = 1 + 0.08 * math.sin(math.pi * s / seg)
            pts.append(m.normalized() * (m.length * bulge) + V2(rnd.uniform(0, 6.3), rnd.uniform(0.6, 1.8)))
            ws.append(w * 0.85)
        pts.append(b)
        ws.append(w)
        lines.append({"pts": pts, "ws": ws, "closed": False, "kind": "ring"})
        # rachadura curta para fora a partir do anel (fecha celulas)
        if rr < 50 and rnd.random() < 0.5:
            i = rnd.randrange(1, len(pts) - 1) if len(pts) > 2 else 0
            cpts, cws = grow(pts[i], math.atan2(pts[i].y, pts[i].x) + rnd.uniform(-0.3, 0.3), rnd.uniform(8, 14),
                             lambda f, _r, w=w: lerp(w * 0.7, 0.4, f), 0.2, 0.3, (3.0, 5.0))
            lines.append({"pts": cpts, "ws": cws, "closed": False, "kind": "twig"})

# ---------------- faixas (fita com paredes) por anel ----------------
borda = {k: MB() for k in range(1, 7)}
nucleo = {k: MB() for k in range(1, 7)}
CHAR_TOP, CHAR_SIDE = (46, 24, 17), (30, 16, 12)
BORDA_TOP, BORDA_SIDE = (255, 92, 14), (196, 42, 8)
NUC_TOP, NUC_SIDE = (255, 228, 96), (255, 165, 32)
UP = Vector((0, 0, 1))


def ribbon(target, pts, ws, kw, ztop, zbot, col_top, col_side, closed):
    pts = list(pts)
    ws = list(ws)
    if closed:
        pts.append(pts[0])
        ws.append(ws[0])
    n = len(pts)
    if n < 2:
        return
    L, R = [], []
    for i in range(n):
        if closed and (i == 0 or i == n - 1):
            d = (pts[1] - pts[0]).normalized() + (pts[n - 1] - pts[n - 2]).normalized()
        elif i == 0:
            d = pts[1] - pts[0]
        elif i == n - 1:
            d = pts[-1] - pts[-2]
        else:
            d = (pts[i + 1] - pts[i]).normalized() + (pts[i] - pts[i - 1]).normalized()
        if d.length < 1e-6:
            d = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        d.normalize()
        nrm = Vector((-d.y, d.x))
        m = 1.0
        if 0 < i < n - 1 or closed:
            j = i if i < n - 1 else 0
            seg = (pts[j + 1] - pts[j]).normalized()
            m = 1.0 / max(0.5, abs(nrm.dot(Vector((-seg.y, seg.x)))))
        hw = ws[i] * kw * 0.5 * min(m, 2.0)
        L.append((pts[i] + nrm * hw, nrm * hw))
        R.append((pts[i] - nrm * hw, -nrm * hw))
    for i in range(n - 1):
        mb = target[ring_of(min(pts[i].length, pts[i + 1].length))]

        def v(e, k, z, out=0.0):
            p = e[k][0] + e[k][1] * out
            return mb.vert((p.x, p.y, z))

        tl = [v(L, i, ztop), v(L, i + 1, ztop)]
        tr = [v(R, i, ztop), v(R, i + 1, ztop)]
        mb.quad(tl[0], tr[0], tr[1], tl[1], col_top, UP)
        if col_side is None:
            continue  # so o topo (camada que fica por cima ou por baixo de outra): menos tris
        bl = [v(L, i, zbot, 0.2), v(L, i + 1, zbot, 0.2)]
        br = [v(R, i, zbot, 0.2), v(R, i + 1, zbot, 0.2)]
        mb.quad(tl[0], tl[1], bl[1], bl[0], col_side, Vector((L[i][1].x, L[i][1].y, 0)))
        mb.quad(tr[0], tr[1], br[1], br[0], col_side, Vector((R[i][1].x, R[i][1].y, 0)))


for ln in lines:
    ribbon(borda, ln["pts"], ln["ws"], 1.75, 0.1, -0.4, CHAR_TOP, None, ln["closed"])          # beira queimada
    ribbon(borda, ln["pts"], ln["ws"], 1.0, 0.22, -0.4, BORDA_TOP, BORDA_SIDE, ln["closed"])   # faixa laranja
    ribbon(nucleo, ln["pts"], ln["ws"], 0.36, 0.36, 0.0, NUC_TOP, None, ln["closed"])          # miolo amarelo

# ---------------- placas: celulas entre os veios (tesselacao em grade) ----------------
segs = []
for ln in lines:
    pts = ln["pts"] + ([ln["pts"][0]] if ln["closed"] else [])
    ws = ln["ws"] + ([ln["ws"][0]] if ln["closed"] else [])
    for i in range(len(pts) - 1):
        segs.append((pts[i], pts[i + 1], 0.5 * 1.75 * max(ws[i], ws[i + 1])))
SA = np.array([[a.x, a.y] for a, _, _ in segs])
SB = np.array([[b.x, b.y] for _, b, _ in segs])
SH = np.array([h for _, _, h in segs])

G = 0.5
axis = np.arange(-PLATE_R, PLATE_R + G, G)
NX = len(axis)
GX, GY = np.meshgrid(axis, axis, indexing="ij")
P = np.stack([GX.ravel(), GY.ravel()], 1)
vd = np.full(len(P), np.inf)
for s in range(0, len(SA), 48):
    a, b, h = SA[s:s + 48], SB[s:s + 48], SH[s:s + 48]
    d = b - a
    t = np.clip(((P[:, None, :] - a[None]) * d[None]).sum(2) / np.maximum((d * d).sum(1), 1e-9)[None], 0, 1)
    c = a[None] + d[None] * t[:, :, None]
    vd = np.minimum(vd, (np.sqrt(((P[:, None, :] - c) ** 2).sum(2)) - h[None]).min(1))

# sementes das placas (distancia minima ~6.5) e borda irregular da area de placas
seeds = [Vector((0, 0))]
for _ in range(5000):
    c = V2(rnd.uniform(0, 2 * math.pi), PLATE_R * math.sqrt(rnd.random()))
    if all((c - o).length > 6.5 for o in seeds):
        seeds.append(c)
S = np.array([[s.x, s.y] for s in seeds])
ds = np.sqrt(((P[:, None, :] - S[None]) ** 2).sum(2))
order = np.argsort(ds, 1)[:, :2]
d1 = ds[np.arange(len(P)), order[:, 0]]
d2 = ds[np.arange(len(P)), order[:, 1]]
owner = order[:, 0]
th = np.arctan2(P[:, 1], P[:, 0])
rr = np.sqrt((P ** 2).sum(1))
ph1, ph2 = rnd.uniform(0, 6.3), rnd.uniform(0, 6.3)
rlim = 54 + 7 * np.sin(3 * th + ph1) + 5 * np.sin(5 * th + ph2)
ok = (vd > 0.5) & ((d2 - d1) > 0.7) & (rr < np.minimum(rlim, PLATE_R - 1))

seen = np.zeros(len(P), dtype=bool)
comps = []
okg = ok.reshape(NX, NX)
own = owner.reshape(NX, NX)
for start in np.flatnonzero(ok):
    if seen[start]:
        continue
    i0, j0 = divmod(int(start), NX)
    lab = own[i0, j0]
    qd = deque([(i0, j0)])
    seen[start] = True
    cells = []
    while qd:
        i, j = qd.popleft()
        cells.append((i, j))
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a, b = i + di, j + dj
            if 0 <= a < NX and 0 <= b < NX and okg[a, b] and own[a, b] == lab and not seen[a * NX + b]:
                seen[a * NX + b] = True
                qd.append((a, b))
    comps.append(cells)


def hull(points):
    pts = sorted(set(points))
    if len(pts) < 3:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cross(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def area(poly):
    return 0.5 * abs(sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1]
                         for i in range(len(poly))))


def simplify(poly, tol=0.25):
    poly = list(poly)
    changed = True
    while changed and len(poly) > 4:
        changed = False
        for i in range(len(poly)):
            a, b, c = poly[i - 1], poly[i], poly[(i + 1) % len(poly)]
            if area([a, b, c]) < tol:
                poly.pop(i)
                changed = True
                break
    return poly


plates = []
for cells in comps:
    if len(cells) < 12:
        continue
    pts = [(axis[i], axis[j]) for i, j in cells]
    hp = hull(pts)
    if len(hp) < 3 or area(hp) > 1.35 * len(cells) * G * G + 1.0:
        continue
    hp = simplify(hp)
    c = Vector((sum(p[0] for p in hp) / len(hp), sum(p[1] for p in hp) / len(hp)))
    poly = [Vector(p) for p in hp]
    r = c.length
    if r > 34 and rnd.random() < (r - 34) / 34:
        continue  # borda da area de placas rala e irregular (a ref vai sumindo aos poucos)
    plates.append({"c": c, "poly": poly, "h": lerp(1.5, 0.5, min(1.0, r / 60)) * rnd.uniform(0.8, 1.2),
                   "tilt": V2(rnd.uniform(0, 2 * math.pi), 1), "slope": math.tan(math.radians(rnd.uniform(3, 9))),
                   "size": math.sqrt(len(cells)) * G})

placas = {k: MB() for k in range(1, 5)}
LIGHT = Vector((0.3, -0.4, 0.87)).normalized()
ROCK_SIDE = (30, 25, 23)
CRACK = (20, 14, 12)
UNDER = (26, 18, 15)


def zplane(pl, v):
    return pl["h"] + pl["slope"] * (v - pl["c"]).dot(pl["tilt"])


for pl in plates:
    mb = placas[min(4, ring_of(pl["c"].length))]
    n = len(pl["poly"])
    # fundo escuro um pouco maior que a placa: fecha as frestas entre placas vizinhas
    cu = mb.vert((pl["c"].x, pl["c"].y, 0.04))
    us = [mb.vert(((pl["c"] + (v - pl["c"]) * 1.12 + (v - pl["c"]).normalized() * 0.4).x,
                   (pl["c"] + (v - pl["c"]) * 1.12 + (v - pl["c"]).normalized() * 0.4).y, 0.04)) for v in pl["poly"]]
    for j in range(n):
        mb.tri(cu, us[j], us[(j + 1) % n], UNDER, UP)
    base = rnd.uniform(-9, 9)
    top_col = (76 + base, 67 + base, 60 + base)
    ctop = mb.vert((pl["c"].x, pl["c"].y, zplane(pl, pl["c"])))
    tops = [mb.vert((v.x, v.y, zplane(pl, v))) for v in pl["poly"]]
    bots = [mb.vert((v.x, v.y, -0.3)) for v in pl["poly"]]
    for j in range(n):
        j2 = (j + 1) % n
        nrm = (mb.v[tops[j]] - mb.v[ctop]).cross(mb.v[tops[j2]] - mb.v[ctop]).normalized()
        if nrm.z < 0:
            nrm = -nrm
        shade = 0.85 + 0.25 * max(0.0, nrm.dot(LIGHT))
        mb.tri(ctop, tops[j], tops[j2], q(tuple(x * shade for x in top_col)), UP)
        out = Vector(((pl["poly"][j] + pl["poly"][j2]) * 0.5 - pl["c"]).to_3d())
        mb.quad(tops[j], tops[j2], bots[j2], bots[j], ROCK_SIDE, out)
    # rachaduras finas no topo
    for _ in range(rnd.choice((1, 2, 2, 3)) if pl["size"] > 3 else 1):
        s = pl["c"] + V2(rnd.uniform(0, 6.3), rnd.uniform(0, 0.3) * pl["size"])
        e = s.lerp(pl["poly"][rnd.randrange(n)], 0.9)
        d = e - s
        if d.length < 0.8:
            continue
        nn = Vector((-d.y, d.x)).normalized() * 0.12
        m = s.lerp(e, 0.5) + nn * rnd.uniform(-4, 4)
        for a, b in ((s, m), (m, e)):
            k1 = mb.vert(((a + nn).x, (a + nn).y, zplane(pl, a) + 0.05))
            k2 = mb.vert(((a - nn).x, (a - nn).y, zplane(pl, a) + 0.05))
            k3 = mb.vert(((b - nn).x, (b - nn).y, zplane(pl, b) + 0.05))
            k4 = mb.vert(((b + nn).x, (b + nn).y, zplane(pl, b) + 0.05))
            mb.quad(k1, k2, k3, k4, CRACK, UP)

# ---------------- paleta: grade de blocos de 8 px, 16 por linha ----------------
allmb = list(borda.values()) + list(nucleo.values()) + list(placas.values())
PX, COLS = 8, 16
PAL = sorted(set(c for mb in allmb for c in mb.c), key=lambda c: (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2], c))
assert len(PAL) <= 256, "paleta passou de 256 cores (%d)" % len(PAL)
PIDX = {c: i for i, c in enumerate(PAL)}
ROWS = (len(PAL) + COLS - 1) // COLS
PW, PH = COLS * PX, ROWS * PX


def uv_of(ci):
    return ((ci % COLS * PX + PX * 0.5) / PW, ((ci // COLS) * PX + PX * 0.5) / PH)


img = bpy.data.images.new("MagmaCracks_Palette", PW, PH, alpha=False)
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
    b.inputs["Roughness"].default_value = 0.85
    if "Emission Color" in b.inputs:
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 0.0   # exporta sem emissao; so a previa liga
    return m


MATS = {n: make_mat("Magma_%s_Mat" % n) for n in ("Borda", "Nucleo", "Placas")}


def make_obj(name, mat, mb):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in mb.v], [], mb.f)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly, col in zip(me.polygons, mb.c):
        uv = uv_of(PIDX[col])
        for li in poly.loop_indices:
            uvl.data[li].uv = uv
    me.materials.append(MATS[mat])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    for f in bm.faces:
        f.smooth = False
    bm.to_mesh(me)
    bm.free()
    return ob


parts = []
for k in range(1, 7):
    if borda[k].f:
        parts.append(make_obj("Magma_Borda_%d" % k, "Borda", borda[k]))
    if nucleo[k].f:
        parts.append(make_obj("Magma_Nucleo_%d" % k, "Nucleo", nucleo[k]))
for k in range(1, 5):
    if placas[k].f:
        parts.append(make_obj("Magma_Placas_%d" % k, "Placas", placas[k]))

# ---------------- checagem, offsets e export ----------------
bpy.context.view_layer.update()


def bbox(o):
    vs = [o.matrix_world @ v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return mn, mx


def to_roblox(v):
    # Blender (x, y, z) -> glTF (x, z, -y) -> import do Roblox gira 180 em Y: (-x, z, y) (conferir no import)
    return [round(-v.x, 3), round(v.z, 3), round(v.y, 3)]


info = {}
for o in parts:
    mn, mx = bbox(o)
    info[o.name] = {"tris": len(o.data.polygons), "size_blender": [round(mx[i] - mn[i], 3) for i in range(3)],
                    "offset_roblox": to_roblox((mn + mx) * 0.5)}
total = sum(v["tris"] for v in info.values())

# jatos da erupcao: nos 6 veios do hexagono a 35% e 70% do raio (X, Z no eixo do Roblox, escala 1)
jets = []
for f in (0.35, 0.7):
    for pts in mains[:6]:
        p = point_at_radius(pts, RM * f)
        if p is not None:
            jets.append([round(-p.x, 2), round(p.y, 2)])

with open(JSONP, "w") as fh:
    json.dump({"seed": SEED, "model_radius": RM, "rings": RINGS, "pieces": info, "tris_total": total,
               "jets_xz_roblox": jets, "plates": len(plates), "lines": len(lines), "cores": len(PAL)}, fh, indent=1)

bpy.ops.object.select_all(action="DESELECT")
for o in parts:
    o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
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
        scene.eevee.taa_render_samples = 16
    except AttributeError:
        pass
    scene.view_settings.view_transform = "Standard"
    for name, em in (("Borda", 0.5), ("Nucleo", 0.9), ("Placas", 0.0)):
        b = MATS[name].node_tree.nodes.get("Principled BSDF")
        if "Emission Strength" in b.inputs:
            b.inputs["Emission Strength"].default_value = em
    # chao verde de previa (nao exporta)
    bpy.ops.mesh.primitive_plane_add(size=600, location=(0, 0, -0.05))
    ground = bpy.context.active_object
    gm = bpy.data.materials.new("PrevGround")
    gm.use_nodes = True
    gm.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (0.1, 0.32, 0.06, 1)
    ground.data.materials.append(gm)
    world = bpy.data.worlds.new("MagmaWorld")
    world.use_nodes = True
    world.node_tree.nodes.get("Background").inputs[0].default_value = (0.55, 0.7, 0.9, 1.0)
    world.node_tree.nodes.get("Background").inputs[1].default_value = 0.5
    scene.world = world
    sun_d = bpy.data.lights.new("MagmaSun", "SUN")
    sun_d.energy = 2.5
    sun = bpy.data.objects.new("MagmaSun", sun_d)
    sun.rotation_euler = LIGHT.to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(sun)
    cam_d = bpy.data.cameras.new("MagmaCam")
    cam_d.clip_end = 3000.0
    cam = bpy.data.objects.new("MagmaCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shot(path, dv, target, scale, ortho=True, rx=1100, ry=1100):
        scene.render.resolution_x, scene.render.resolution_y = rx, ry
        cam_d.type = "ORTHO" if ortho else "PERSP"
        cam_d.ortho_scale = scale
        cam_d.lens = 30
        cam.location = target + dv.normalized() * (800 if ortho else scale)
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    tgt = Vector((0, 0, 0))
    shot(os.path.join(PREV, "magma_cracks_cima.png"), Vector((0.0001, 0.0001, 1)), tgt, 210)
    shot(os.path.join(PREV, "magma_cracks_tres_quartos.png"), Vector((0.2, -1, 0.9)), tgt, 230, ortho=False)
    shot(os.path.join(PREV, "magma_cracks_perto.png"), Vector((0.3, -1, 0.8)), tgt, 70, ortho=False)

    # crescimento: aneis 1-2, 1-4 e todos, lado a lado
    frames = []
    for upto in (2, 4, 6):
        for o in parts:
            o.hide_render = int(o.name.rsplit("_", 1)[1]) > upto
        fp = os.path.join(PREV, "_tmp_grow_%d.png" % upto)
        shot(fp, Vector((0.0001, 0.0001, 1)), tgt, 210, rx=600, ry=600)
        frames.append(load_np(fp))
        os.remove(fp)
    for o in parts:
        o.hide_render = False
    save_np(np.concatenate(frames, axis=1), os.path.join(PREV, "magma_cracks_crescimento.png"))

    if REF and os.path.exists(REF):
        fp = os.path.join(PREV, "_tmp_cmp.png")
        shot(fp, Vector((0.05, -1, 1.6)), tgt, 200, ortho=False, rx=1000, ry=1000)
        mine = load_np(fp)
        os.remove(fp)
        ref = load_np(REF)
        h = min(ref.shape[0], mine.shape[0])
        ref, mine = ref[:h, :], mine[:h, :]
        save_np(np.concatenate([ref, mine], axis=1), os.path.join(PREV, "magma_cracks_comparacao.png"))

print("MAGMA_RESULT", {"tris": {k: v["tris"] for k, v in info.items()}, "total": total, "plates": len(plates),
                       "lines": len(lines), "cores": len(PAL), "paleta_px": (PW, PH), "glb": GLB})
