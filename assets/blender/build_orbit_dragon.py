# Orbit_Dragon - dragaozinho roxo blocky low-poly que orbita o tornado (item/pet coletavel).
# Referencia: corpo roxo, barriga/pescoco lilas-claro, cabeca grande fofa com focinho quadrado e narinas,
#   2 asas de membrana lilas com ossos roxos, chifres e espinhos dorsais laranja, cauda comprida enrolada em
#   espiral na ponta, 4 pernas robustas com garras bege, olho grande escuro com brilho branco.
# Eixos Blender: frente (focinho) em +X, +Z para cima, Y = lateral. 1 unidade = 1 stud.
#   Origem 0,0,0 = centro da caixa do tronco. Comprimento total (ponta da cauda ao focinho) ~3,6 studs.
# Uma peca so (Orbit_Dragon), um material, cor por paleta UV: cada triangulo aponta para o centro de um bloco
#   chapado de 8 px em Orbit_Dragon_Palette.png (grade de 16 blocos por linha). Sombreamento = cor da paleta
#   (tom por direcao da face, quantizado), normais flat.
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_orbit_dragon.py
#   ORBIT_DRAGON_PREVIEW=0 pula renders; ORBIT_DRAGON_REF=<imagem> gera preview/orbit_dragon_comparacao.png
#   (a imagem e a folha com 4 itens; o dragao e recortado do canto de baixo-direito).
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree


def env(k, d):
    return os.environ.get("ORBIT_DRAGON_" + k, os.environ.get("DRAGON_" + k, d))


NAME = "Orbit_Dragon"
DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, NAME + "_Palette.png")
GLB = os.path.join(DIR, NAME + ".glb")
PREV = os.path.join(DIR, "preview")
REF = env("REF", "")
PREVIEW = env("PREVIEW", "1") == "1"
TARGET_LEN = 3.6
REF_CROP = (670, 640, 1255, 1100)   # x0, y0, x1, y1 (pixels, origem em cima-esquerda) na folha de referencia

if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


# ---------------- malha simples ----------------
class MB:
    """triangulos; c = (cor base RGB 0-255, forca do sombreamento 0-1) por triangulo."""
    def __init__(s):
        s.v, s.f, s.c = [], [], []

    def vert(s, p):
        s.v.append(Vector(p))
        return len(s.v) - 1

    def tri(s, a, b, c, col, out=None, amt=1.0):
        if out is not None:
            n = (s.v[b] - s.v[a]).cross(s.v[c] - s.v[a])
            if n.dot(out) < 0:
                b, c = c, b
        s.f.append((a, b, c))
        s.c.append((col, amt))

    def quad(s, a, b, c, d, col, out=None, amt=1.0):
        s.tri(a, b, c, col, out, amt)
        s.tri(a, c, d, col, out, amt)

    def normal(s, i):
        a, b, c = s.f[i]
        n = (s.v[b] - s.v[a]).cross(s.v[c] - s.v[a])
        return n.normalized() if n.length > 1e-12 else Vector((0, 0, 1))

    def merge(s, o):
        base = len(s.v)
        s.v += o.v
        s.f += [(a + base, b + base, c + base) for (a, b, c) in o.f]
        s.c += o.c


def lerp(a, b, f):
    return a + (b - a) * f


def q(c):
    return tuple(int(max(0, min(255, round(x)))) for x in c)


LIGHT = Vector((0.35, -0.55, 0.76)).normalized()


def shade(base, n, amt):
    d = n.dot(LIGHT)
    k = 0.86 + 0.2 * d
    if n.z < -0.55:
        k -= 0.07
    k = round(k * 25) / 25
    k = 1.0 + (k - 1.0) * amt
    return q(tuple(x * k for x in base))


# ---------------- cores ----------------
PURPLE = (152, 80, 216)
PURPLE_DARK = (120, 58, 192)
LILAC = (218, 172, 240)
MEMB = (216, 162, 232)
ORANGE = (250, 174, 36)
CLAW = (242, 218, 182)
EYE = (32, 24, 46)
WHITE = (252, 252, 252)
NOSTRIL = (74, 34, 104)

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
mesh = MB()


def const(col, amt=1.0):
    return lambda n, c: (col, amt)


# ---------------- primitivas ----------------
def cbox(center, size, bevel, colfn, taper=1.0, rot=None, mb=None):
    """caixa chanfrada (26 faces). taper = escala X/Y da face de baixo. colfn(normal, centro_face)."""
    mb = mb or mesh
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        f = taper if v.co.z < 0 else 1.0
        v.co = Vector((v.co.x * size[0] * f, v.co.y * size[1] * f, v.co.z * size[2]))
    bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bevel, segments=1, affect="EDGES",
                    profile=0.5)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    M = rot.to_4x4() if rot is not None else Matrix.Identity(4)
    base = len(mb.v)
    for v in bm.verts:
        mb.v.append(M @ v.co + Vector(center))
    bm.verts.index_update()
    for f in bm.faces:
        ids = [base + v.index for v in f.verts]
        a, b, c = ids
        n = (mb.v[b] - mb.v[a]).cross(mb.v[c] - mb.v[a]).normalized()
        cen = (mb.v[a] + mb.v[b] + mb.v[c]) / 3
        col, amt = colfn(n, cen)
        mb.f.append((a, b, c))
        mb.c.append((col, amt))
    bm.free()


def frame(T, side_hint=Y):
    N = T.cross(side_hint)
    if N.length < 1e-4:
        N = T.cross(X)
    N.normalize()
    S = N.cross(T).normalized()
    return S, N


def tube(path, sizes, prof, colfn, cap0=True, tip=None, mb=None, side_hint=Y):
    """loft ao longo de path; sizes[i] = (meia-largura, meia-altura); prof = [(u, v)] em volta.
    colfn(k, i, normal) -> (cor, amt). tip = ponto final (leque) ou None (tampa plana)."""
    mb = mb or mesh
    n = len(prof)
    rings = []
    for i, P in enumerate(path):
        P = Vector(P)
        a = Vector(path[max(i - 1, 0)])
        b = Vector(path[min(i + 1, len(path) - 1)])
        S, N = frame((b - a).normalized(), side_hint)
        w, h = sizes[i]
        rings.append([mb.vert(P + S * u * w + N * v * h) for (u, v) in prof])
    for i in range(len(rings) - 1):
        cen = (Vector(path[i]) + Vector(path[i + 1])) / 2
        for k in range(n):
            k2 = (k + 1) % n
            a, b, c, d = rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]
            out = (mb.v[a] + mb.v[b] + mb.v[c] + mb.v[d]) / 4 - cen
            f0 = len(mb.f)
            mb.quad(a, b, c, d, None, out)
            nq = (mb.normal(f0) + mb.normal(f0 + 1)).normalized()
            col = colfn(k, i, nq)
            mb.c[f0] = mb.c[f0 + 1] = col
    p0, p1 = Vector(path[0]), Vector(path[1])
    if cap0:
        c0 = mb.vert(p0 - (p1 - p0).normalized() * 0.02)
        for k in range(n):
            mb.tri(rings[0][k], rings[0][(k + 1) % n], c0, None, p0 - p1)
            mb.c[-1] = colfn(k, 0, mb.normal(len(mb.f) - 1))
    pe, pd = Vector(path[-1]), Vector(path[-2])
    tp = mb.vert(Vector(tip) if tip is not None else pe + (pe - pd).normalized() * 0.02)
    for k in range(n):
        mb.tri(rings[-1][k], rings[-1][(k + 1) % n], tp, None, (pe - pd) + (mb.v[rings[-1][k]] - pe))
        mb.c[-1] = colfn(k, len(rings) - 1, mb.normal(len(mb.f) - 1))
    return rings


def cone(base, axis_vec, r, sides, col, amt=1.0, twist=0.0, side_hint=Y, bend=None):
    """espinho/chifre: piramide de 'sides' lados; bend = deslocamento do meio (curva)."""
    base = Vector(base)
    ax = Vector(axis_vec)
    pts = [base, base + ax * 0.5 + (Vector(bend) if bend else Vector()), base + ax]
    prof = [(math.cos(2 * math.pi * k / sides + twist), math.sin(2 * math.pi * k / sides + twist)) for k in range(sides)]
    tube(pts[:2], [(r, r), (r * 0.6, r * 0.6)], prof, lambda k, i, n: (col, amt), cap0=True, tip=pts[2])


def spike(base, axis_vec, r, sides, col, amt=1.0, twist=0.0):
    """piramide simples (base enterrada, sem tampa): 'sides' triangulos."""
    base, ax = Vector(base), Vector(axis_vec)
    T = ax.normalized()
    S, N = frame(T, Y if abs(T.y) < 0.9 else X)
    ring = [mesh.vert(base + (S * math.cos(2 * math.pi * k / sides + twist) + N * math.sin(2 * math.pi * k / sides + twist)) * r)
            for k in range(sides)]
    tp = mesh.vert(base + ax)
    for k in range(sides):
        a, b = ring[k], ring[(k + 1) % sides]
        mesh.tri(a, b, tp, col, (mesh.v[a] + mesh.v[b]) / 2 - base, amt)


def flat_disk(center, n, r, seg, col, dome=0.0, amt=0.3, sx=1.0, rot=0.0):
    n = Vector(n).normalized()
    up = Z - n * n.z
    if up.length < 1e-4:
        up = X - n * n.x
    up.normalize()
    rt = n.cross(up).normalized()
    ring = [mesh.vert(Vector(center) + (rt * math.cos(2 * math.pi * s / seg + rot) * sx + up * math.sin(2 * math.pi * s / seg + rot)) * r)
            for s in range(seg)]
    cc = mesh.vert(Vector(center) + n * dome)
    for s in range(seg):
        mesh.tri(ring[s], ring[(s + 1) % seg], cc, col, n, amt)


def membrane(outline, origin, A, B, e, t, s, col, cen):
    """placa fina facetada (como as nadadeiras do tubarao)."""
    N = A.cross(B).normalized()
    P = lambda a, b: origin + A * a + B * b
    n = len(outline)
    op, om, ip, im = [], [], [], []
    for (a, b) in outline:
        ia, ib = cen[0] + (a - cen[0]) * s, cen[1] + (b - cen[1]) * s
        op.append(mesh.vert(P(a, b) + N * e))
        om.append(mesh.vert(P(a, b) - N * e))
        ip.append(mesh.vert(P(ia, ib) + N * t))
        im.append(mesh.vert(P(ia, ib) - N * t))
    cP = mesh.vert(P(*cen) + N * t)
    cM = mesh.vert(P(*cen) - N * t)
    cc = P(*cen)
    for k in range(n):
        k2 = (k + 1) % n
        mid = (mesh.v[op[k]] + mesh.v[op[k2]]) / 2 - cc
        mesh.quad(op[k], op[k2], om[k2], om[k], col, mid)
        mesh.quad(op[k], op[k2], ip[k2], ip[k], col, N + mid.normalized() * 0.3)
        mesh.quad(om[k], om[k2], im[k2], im[k], col, -N + mid.normalized() * 0.3)
        mesh.tri(ip[k], ip[k2], cP, col, N)
        mesh.tri(im[k], im[k2], cM, col, -N)
    return P


OCT = [(0.62, 1.0), (1.0, 0.62), (1.0, -0.62), (0.62, -1.0), (-0.62, -1.0), (-1.0, -0.62), (-1.0, 0.62), (-0.62, 1.0)]
# OCT: (u = lado S, v = cima N). k: 0 topo, 1 quina de cima, 2 lado, 3 quina de baixo, 4 fundo, 5..7 outro lado
HEX = [(math.cos(math.radians(90 + 60 * k)), math.sin(math.radians(90 + 60 * k))) for k in range(6)]


def is_belly(n, extra=0.0):
    return n.z < -0.45 + extra


# ---------------- tronco ----------------
TORSO = [  # (x, meia-largura, meia-altura, z do centro)
    (-1.00, 0.52, 0.46, 1.15),
    (-0.60, 0.66, 0.58, 1.12),
    (0.10, 0.70, 0.62, 1.12),
    (0.70, 0.64, 0.60, 1.20),
    (1.00, 0.55, 0.55, 1.32),
]


def torso_col(k, i, n):
    if k in (3, 4) and i >= 1:      # barriga: fundo + quina de baixo
        return (LILAC, 0.6)
    return (PURPLE, 1.0)


body = MB()
tube([(x, 0, z) for (x, w, h, z) in TORSO], [(w, h) for (x, w, h, z) in TORSO], OCT, torso_col, mb=body)
TMIN = Vector((min(v.x for v in body.v), min(v.y for v in body.v), min(v.z for v in body.v)))
TMAX = Vector((max(v.x for v in body.v), max(v.y for v in body.v), max(v.z for v in body.v)))
# pescoco: sobe para frente; frente/baixo lilas (continua a barriga ate o queixo)
NECK = [(0.82, 0, 1.36), (1.12, 0, 1.76), (1.32, 0, 2.06)]


def neck_col(k, i, n):
    if k in (3, 4, 5) or (n.x > 0.5 and n.z < 0.3):
        return (LILAC, 0.6)
    return (PURPLE, 1.0)


tube(NECK, [(0.52, 0.50), (0.48, 0.47), (0.46, 0.45)], OCT, neck_col, mb=body)

# cauda: vai para tras, sobe e enrola em espiral (horario na vista de lado, ponta para dentro)
tail = [(-0.85, 0, 1.20), (-1.32, 0, 1.13), (-1.80, 0, 1.20), (-2.22, 0, 1.40), (-2.48, 0, 1.70)]
SC = Vector((-2.30, 0, 2.30))
NSP = 11
for j in range(NSP):
    f = j / (NSP - 1)
    ang = math.radians(198 - 340 * f)
    r = lerp(0.62, 0.17, f ** 0.8)
    tail.append((SC.x + r * math.cos(ang), 0, SC.z + r * math.sin(ang)))
NT = len(tail)
tail_sizes = []
for j in range(NT):
    f = j / (NT - 1)
    s = lerp(0.42, 0.065, f ** 0.5)
    tail_sizes.append((s, s * 0.92))


def tail_col(k, i, n):
    if k in (2, 3) and i <= 2:   # baixo da raiz da cauda lilas (continua a barriga)
        return (LILAC, 0.6)
    return (PURPLE, 1.0)


# side_hint -Y: com a cauda indo para -X, N aponta para cima (k 0 = topo, k 3 = baixo)
tube(tail, tail_sizes, HEX, tail_col, cap0=False, mb=body, side_hint=-Y)
bvh_body = BVHTree.FromPolygons([tuple(v) for v in body.v], body.f)
mesh.merge(body)


def top_at(x, y=0.0):
    loc, nrm, idx, dist = bvh_body.ray_cast(Vector((x, y, 6.0)), Vector((0, 0, -1)), 10.0)
    return loc, nrm


# ---------------- cabeca (grande e fofa) ----------------
HEAD_C = Vector((1.55, 0.0, 2.45))
HEAD_S = (1.15, 1.25, 1.12)


def head_col(n, c):
    if n.z < -0.5:
        return (LILAC, 0.6)
    return (PURPLE, 1.0)


cbox(HEAD_C, HEAD_S, 0.15, head_col)
SNOUT_C = Vector((2.30, 0.0, 2.25))
SNOUT_S = (0.78, 0.92, 0.72)
cbox(SNOUT_C, SNOUT_S, 0.11, head_col)
# narinas: retangulos escuros na frente do focinho
fx = SNOUT_C.x + SNOUT_S[0] / 2 + 0.012
for sy in (1, -1):
    flat_disk((fx, sy * 0.19, SNOUT_C.z + 0.07), (1, 0, 0), 0.13, 4, NOSTRIL, 0.0, 0.2, sx=0.5, rot=math.pi / 4)
# olhos grandes nos lados da cabeca: aro branco fino, escuro, brilho
for sy in (1, -1):
    yf = sy * (HEAD_S[1] / 2)
    ec = Vector((HEAD_C.x + 0.17, yf, HEAD_C.z + 0.08))
    flat_disk(ec + Vector((0, sy * 0.012, 0)), (0, sy, 0), 0.27, 10, WHITE, 0.0, 0.2, sx=0.88)
    flat_disk(ec + Vector((0, sy * 0.03, 0)), (0, sy, 0), 0.235, 10, EYE, 0.03, 0.3, sx=0.88)
    flat_disk(ec + Vector((0.07, sy * 0.075, 0.09)), (0, sy, 0), 0.075, 6, WHITE, 0.0, 0.0)
# chifres grandes (laranja, para cima e um pouco para tras) e espinhos de tras da cabeca
for sy in (1, -1):
    top = HEAD_C.z + HEAD_S[2] / 2
    cone((HEAD_C.x - 0.12, sy * 0.32, top - 0.1), (-0.22, sy * 0.05, 0.80), 0.2, 5, ORANGE, 0.8,
         bend=(-0.05, 0, 0.0))
    spike((HEAD_C.x - 0.48, sy * 0.48, HEAD_C.z + 0.22), (-0.42, sy * 0.16, 0.16), 0.12, 4, ORANGE, 0.8)
    spike((HEAD_C.x - 0.46, sy * 0.50, HEAD_C.z - 0.14), (-0.34, sy * 0.18, -0.02), 0.1, 4, ORANGE, 0.8)

# ---------------- pernas (coxa + pe) e garras ----------------
LEGS = [  # (x, y, tamanho da coxa, x do pe, tamanho do pe)
    (0.62, 0.50, (0.62, 0.54, 0.86), 0.74, (0.78, 0.62, 0.27)),
    (-0.58, 0.56, (0.78, 0.62, 0.90), -0.46, (0.84, 0.66, 0.27)),
]
for (lx, ly, ls, fxp, fs) in LEGS:
    for sy in (1, -1):
        cbox((lx, sy * ly, 0.22 + ls[2] / 2), ls, 0.11, const(PURPLE), taper=0.9)
        cbox((fxp, sy * ly, fs[2] / 2), fs, 0.08, const(PURPLE))
        front = fxp + fs[0] / 2
        for cy in (-0.2, 0.0, 0.2):
            spike((front - 0.1, sy * ly + cy, 0.11), (0.24, 0, -0.07), 0.12, 4, CLAW, 0.5, twist=math.pi / 4)

# ---------------- espinhos dorsais (pescoco, costas, raiz da cauda) ----------------
for x in (0.95, 0.42, -0.12, -0.62):
    loc, nrm = top_at(x)
    if loc is not None:
        spike(loc - Vector((0, 0, 0.08)), (-0.14, 0, 0.46), 0.17, 4, ORANGE, 0.8, twist=math.pi / 4)
for j in (1, 2, 3):
    P = Vector(tail[j])
    T = (Vector(tail[j + 1]) - Vector(tail[j - 1])).normalized()
    S, N = frame(T, -Y)
    s = tail_sizes[j][1]
    spike(P + N * (s - 0.07), N * (0.22 + s * 0.35) - T * 0.08, 0.06 + s * 0.22, 4, ORANGE, 0.8, twist=math.pi / 4)

# ---------------- asas (membrana lilas + ossos roxos) ----------------
for sy in (1, -1):
    root = Vector((0.30, sy * 0.46, 1.62))
    A = Vector((-1.0, sy * 0.75, 0.0)).normalized()     # para tras (abrindo para fora)
    B = Vector((0.0, sy * 0.30, 1.0)).normalized()      # para cima (abrindo para fora)
    W = (0.24, 1.76)                                     # pulso (ponto mais alto, na frente)
    tips = [(1.66, 1.54), (1.66, 0.72), (1.0, 0.10)]
    outline = [(0.0, 0.0), (0.02, 0.92), W, tips[0], (1.30, 1.12), tips[1], (1.10, 0.48), tips[2], (0.48, 0.06)]
    P = membrane(outline, root, A, B, 0.025, 0.05, 0.55, MEMB, cen=(0.68, 0.85))
    sq = [(1, 1), (1, -1), (-1, -1), (-1, 1)]

    def bone(p0, p1, r0, r1):
        tube([P(*p0), P(*p1)], [(r0, r0), (r1, r1)], sq, lambda k, i, n: (PURPLE_DARK, 1.0), cap0=False,
             side_hint=Z)

    bone((0.0, -0.1), (0.02, 0.92), 0.12, 0.11)
    bone((0.02, 0.92), W, 0.11, 0.10)
    bone(W, tips[0], 0.10, 0.06)      # borda de cima grossa
    bone(W, tips[1], 0.06, 0.035)
    bone(W, tips[2], 0.06, 0.035)

# ---------------- centralizar e escalar ----------------
CEN = (TMIN + TMAX) / 2
allx = [v.x for v in mesh.v]
SCL = TARGET_LEN / (max(allx) - min(allx))
mesh.v = [(v - CEN) * SCL for v in mesh.v]
cols = [shade(base, mesh.normal(i), amt) for i, (base, amt) in enumerate(mesh.c)]

# ---------------- paleta ----------------
PX, COLS = 8, 16
PAL = sorted(set(cols), key=lambda c: (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2], c))
assert len(PAL) <= 256
PIDX = {c: i for i, c in enumerate(PAL)}
ROWS = (len(PAL) + COLS - 1) // COLS
PW, PH = COLS * PX, ROWS * PX


def uv_of(ci):
    return ((ci % COLS * PX + PX * 0.5) / PW, ((ci // COLS) * PX + PX * 0.5) / PH)


img = bpy.data.images.new(NAME + "_Palette", PW, PH, alpha=False)
_px = np.zeros((PH, PW, 4), dtype=np.float32)
_px[..., 3] = 1.0
for ci, c in enumerate(PAL):
    y, x = (ci // COLS) * PX, (ci % COLS) * PX
    _px[y:y + PX, x:x + PX, :3] = np.array(c, dtype=np.float32) / 255.0
img.pixels.foreach_set(_px.ravel())
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()

mat = bpy.data.materials.new(NAME + "_Mat")
mat.use_nodes = True
bsdf = mat.node_tree.nodes.get("Principled BSDF")
tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
tex.image = img
tex.interpolation = "Closest"
mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.6
if "Emission Color" in bsdf.inputs:
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 0.0

me = bpy.data.meshes.new(NAME)
me.from_pydata([tuple(v) for v in mesh.v], [], mesh.f)
me.update()
uvl = me.uv_layers.new(name="UVMap")
for poly, col in zip(me.polygons, cols):
    uv = uv_of(PIDX[col])
    for li in poly.loop_indices:
        uvl.data[li].uv = uv
me.materials.append(mat)
bm = bmesh.new()
bm.from_mesh(me)
for f in bm.faces:
    f.smooth = False
bm.to_mesh(me)
bm.free()
obj = bpy.data.objects.new(NAME, me)
bpy.context.scene.collection.objects.link(obj)

bpy.context.view_layer.update()
tris = len(me.polygons)
vs = [v.co for v in me.vertices]
mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
dims = tuple(round(mx[i] - mn[i], 2) for i in range(3))

bpy.ops.object.select_all(action="DESELECT")
obj.select_set(True)
bpy.context.view_layer.objects.active = obj
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_apply=True)


# ---------------- previas ----------------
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
    if "Emission Strength" in bsdf.inputs:
        bsdf.inputs["Emission Strength"].default_value = 0.45
    world = bpy.data.worlds.new("OrbitWorld")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    bg.inputs[0].default_value = (0.8, 0.85, 1.0, 1.0)
    bg.inputs[1].default_value = 0.35
    bg2 = nt.nodes.new("ShaderNodeBackground")
    bg2.inputs[0].default_value = (0.062, 0.105, 0.2, 1.0)
    lp = nt.nodes.new("ShaderNodeLightPath")
    mixs = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mixs.inputs[0])
    nt.links.new(bg.outputs[0], mixs.inputs[1])
    nt.links.new(bg2.outputs[0], mixs.inputs[2])
    nt.links.new(mixs.outputs[0], nt.nodes.get("World Output").inputs[0])
    scene.world = world
    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 1.6
    sun_d.angle = math.radians(8)
    sun = bpy.data.objects.new("Sun", sun_d)
    sun.rotation_euler = LIGHT.to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(sun)
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shot(path, dv, target, scale, rx=1000, ry=800):
        scene.render.resolution_x, scene.render.resolution_y = rx, ry
        cam_d.ortho_scale = scale
        cam.location = target + dv.normalized() * 50
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    tgt = (mn + mx) / 2
    VIEWS = {"frente": Vector((1, 0.0001, 0.08)), "lado": Vector((0.0001, -1, 0.05)),
             "tres_quartos": Vector((0.75, -1, 0.5)), "cima": Vector((0.0001, 0.0001, 1))}
    for nm, dv in VIEWS.items():
        shot(os.path.join(PREV, "orbit_dragon_%s.png" % nm), dv, tgt, 4.6)

    if REF and os.path.exists(REF):
        ref = load_np(REF)
        H = ref.shape[0]
        x0, y0, x1, y1 = REF_CROP
        ref = ref[H - y1:H - y0, x0:x1]
        fp = os.path.join(PREV, "_tmp_cmp_dragon.png")
        shot(fp, Vector((0.62, -1, 0.32)), tgt + Vector((0.0, 0, 0.0)), 4.4, x1 - x0, y1 - y0)
        mine = load_np(fp)
        os.remove(fp)
        save_np(np.concatenate([ref, mine], axis=1), os.path.join(PREV, "orbit_dragon_comparacao.png"))

print("ORBIT_DRAGON_RESULT", {"tris": tris, "dims": dims, "cores": len(PAL), "paleta_px": (PW, PH), "glb": GLB})
