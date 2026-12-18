# BabyDragon v2 - dragaozinho roxo low-poly parrudo (refeito do zero; o Orbit_Dragon antigo foi reprovado).
# Referencia: folha com 4 itens, dragao embaixo-direita. Quadrupede compacto, cabeca retangular grande com
#   focinho saliente e 2 narinas, olho grande preto com brilho, 2 chifres dourados, espinhos dourados nas costas
#   e na cauda, 2 asas de morcego (armacao roxa grossa + membrana lavanda), barriga lavanda segmentada,
#   4 pernas curtas parrudas com garrinhas creme, cauda angulosa que enrola em espiral para cima.
# Eixos: frente +X, cima +Z. 1 unidade = 1 stud. Origem = centro da caixa do tronco. Comprimento ~3,6.
# Pecas (colecao BabyDragon): BabyDragon (corpo, uma peca), BabyDragon_WingL e BabyDragon_WingR (pivo no ombro).
# Cor por paleta UV (blocos de 8 px em BabyDragon_Palette.png), normais flat.
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_v2_dragon.py
#   V2_PREVIEW=0 pula renders; V2_REF=<folha de referencia> gera preview/v2_dragon_comparacao.png
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector, Matrix
import v2_sd_kit as K

NAME = "BabyDragon"
DIR = os.path.dirname(os.path.abspath(__file__))
PREV = os.path.join(DIR, "preview")
REF = os.environ.get("V2_REF", "")
PREVIEW = os.environ.get("V2_PREVIEW", "1") == "1"
TARGET_LEN = 3.6
REF_CROP = (670, 640, 1260, 1100)

PURPLE = K.hexc("#8539CC")
BELLY = K.hexc("#D7AEF0")      # lavanda da barriga / detalhes roxo-claro
MEMB = K.hexc("#DCAAEE")       # membrana lavanda clara
GOLD = K.hexc("#F5A92E")
CLAW = K.hexc("#F4DFC4")
EYE = K.hexc("#17121F")
WHITE = K.hexc("#FFFFFF")
NOSTRIL = K.hexc("#4A1C7A")

K.reset_scene()
body_shells = []


def shell(name):
    p = K.Part("BD_%s_%d" % (name, len(body_shells)))
    body_shells.append(p)
    return p


OCT = [(0.62, 1.0), (1.0, 0.55), (1.0, -0.55), (0.62, -1.0), (-0.62, -1.0), (-1.0, -0.55), (-1.0, 0.55), (-0.62, 1.0)]

# ---------------- tronco ----------------
TORSO = [  # (x, meia-largura, z topo, z baixo)
    (-1.00, 0.32, 1.42, 0.92),
    (-0.55, 0.42, 1.50, 0.74),
    (0.15, 0.46, 1.53, 0.70),
    (0.62, 0.44, 1.64, 0.74),
    (1.00, 0.38, 1.74, 0.84),
]


def torso_col(k, i, n, c):
    if n.z < -0.6 or (n.x > 0.45 and c.z < 1.45):   # barriga e peito lavanda
        return BELLY
    return PURPLE


torso = shell("torso")
K.loft(torso, [[Vector((x, u * hw, (zt + zb) / 2 + v * (zt - zb) / 2)) for (u, v) in OCT] for (x, hw, zt, zb) in TORSO],
       torso_col)
TMIN = Vector((min(v.x for v in torso.v), min(v.y for v in torso.v), min(v.z for v in torso.v)))
TMAX = Vector((max(v.x for v in torso.v), max(v.y for v in torso.v), max(v.z for v in torso.v)))

# barriga segmentada (placas lavanda no peito, inclinadas)
for (px, pz, w, ang) in ((1.04, 1.22, 0.64, -14), (1.00, 1.02, 0.64, -26), (0.91, 0.84, 0.58, -42)):
    K.cbox(shell("plate"), (px, 0, pz), (0.22, w, 0.20), 0.05, BELLY, rot=Matrix.Rotation(math.radians(ang), 3, "Y"))

# ---------------- cabeca ----------------
HEAD_C, HEAD_S = Vector((0.93, 0, 1.78)), (1.0, 0.98, 1.0)
SNOUT_C, SNOUT_S = Vector((1.50, 0, 1.62)), (0.72, 0.86, 0.68)
K.cbox(shell("head"), HEAD_C, HEAD_S, 0.12, PURPLE)
K.cbox(shell("snout"), SNOUT_C, SNOUT_S, 0.09, PURPLE)
# orelhas (abas roxas para tras)
for sy in (1, -1):
    K.pyramid(shell("ear"), (0.52, sy * 0.44, 1.96), (-0.48, sy * 0.22, 0.10), 0.18, 4, PURPLE, twist=math.pi / 4,
              squash=0.8)
# chifres dourados (para cima, levemente para tras e para fora)
for sy in (1, -1):
    K.pyramid(shell("horn"), (0.86, sy * 0.27, 2.18), (-0.20, sy * 0.06, 0.58), 0.18, 4, GOLD, bend=(-0.05, 0, 0),
              mid=0.5)
    # espinho pequeno atras da cabeca
    K.pyramid(shell("hspike"), (0.50, sy * 0.30, 2.18), (-0.30, sy * 0.06, 0.10), 0.09, 4, GOLD, twist=math.pi / 4)

# ---------------- pernas e garras ----------------
LEGS = [  # (x perna, y, tamanho perna, x pe, tamanho pe, z centro perna)
    (0.22, 0.40, (0.50, 0.44, 0.90), 0.30, (0.68, 0.52, 0.40), 0.66),
    (-0.62, 0.40, (0.66, 0.50, 1.00), -0.58, (0.62, 0.54, 0.46), 0.82),
]
for (lx, ly, ls, fx, fs, lz) in LEGS:
    for sy in (1, -1):
        K.cbox(shell("leg"), (lx, sy * ly, lz), ls, 0.08, PURPLE, taper=(0.92, 0.92))
        K.cbox(shell("foot"), (fx, sy * ly, fs[2] / 2), fs, 0.07, PURPLE)
        front = fx + fs[0] / 2
        for cy in (-0.15, 0.0, 0.15):
            K.pyramid(shell("claw"), (front - 0.07, sy * ly + cy, 0.11), (0.27, 0, -0.08), 0.10, 4, CLAW,
                      twist=math.pi / 4)

# ---------------- cauda (angulosa, enrola em espiral para cima) ----------------
TAIL = [(-0.80, 1.18), (-1.15, 1.22), (-1.45, 1.36), (-1.68, 1.58), (-1.80, 1.84), (-1.76, 2.07), (-1.58, 2.17),
        (-1.42, 2.08), (-1.40, 1.92), (-1.50, 1.85), (-1.57, 1.94)]
TS = [0.27, 0.24, 0.21, 0.18, 0.155, 0.135, 0.12, 0.10, 0.085, 0.07, 0.055]
HEX = [(math.cos(math.radians(90 + 60 * k)), math.sin(math.radians(90 + 60 * k))) for k in range(6)]
tail_rings, frames = [], []
for i, (x, z) in enumerate(TAIL):
    a = Vector(TAIL[max(i - 1, 0)])
    b = Vector(TAIL[min(i + 1, len(TAIL) - 1)])
    t2 = (b - a).normalized()
    T = Vector((t2.x, 0, t2.y))
    up = Vector((-T.z, 0, T.x))            # perpendicular no plano XZ
    if i < 4 and up.z < 0:
        up = -up
    if i >= 4:                             # mantem o mesmo lado (espiral)
        prev = frames[-1]
        if up.dot(prev) < 0:
            up = -up
    frames.append(up)
    P = Vector((x, 0, z))
    s = TS[i]
    tail_rings.append([P + K.Y * u * s * 1.05 + up * v * s for (u, v) in HEX])


def tail_col(k, i, n, c):
    return BELLY if (i <= 3 and n.z < -0.55) else PURPLE


K.loft(shell("tail"), tail_rings, tail_col)

# ---------------- espinhos dorsais (costas e cauda) ----------------
bvh_t = K.bvh_of([torso])
for (sx, h, r) in ((0.36, 0.28, 0.18), (0.0, 0.36, 0.22)):
    loc, nrm = K.surf(bvh_t, (sx, 0, 5), (0, 0, -1))
    K.pyramid(shell("spike"), loc - Vector((0, 0, 0.06)), (-0.08, 0, h + 0.06), r, 4, GOLD, squash=0.55, hint=K.Y)
for (j, h, r) in ((1, 0.30, 0.18), (2, 0.26, 0.15), (3, 0.21, 0.12)):
    P = Vector((TAIL[j][0], 0, TAIL[j][1]))
    up = frames[j]
    K.pyramid(shell("tspike"), P + up * (TS[j] - 0.05), up * (h + 0.05) + Vector((-0.06, 0, 0)), r, 4, GOLD,
              squash=0.55, hint=K.Y)

# ---------------- decalques: olhos e narinas ----------------
deco = K.Part("BD_deco", closed=False)
bvh_h = K.bvh_of([p for p in body_shells if p.name.startswith(("BD_head", "BD_snout"))])
for sy in (1, -1):
    d = K.Decal(bvh_h, "Y", sy, off=0.012)
    ex, ez = 0.98, 1.72
    d.disk(deco, 0.19, 12, WHITE, ex - 0.02, ez, sx=0.9)
    d.disk(deco, 0.155, 12, EYE, ex + 0.015, ez - 0.01, sx=0.9, extra=0.008, dome=0.015)
    d.disk(deco, 0.05, 6, WHITE, ex + 0.05, ez + 0.06, extra=0.03)
dn = K.Decal(bvh_h, "X", 1, off=0.012)
for sy in (1, -1):
    dn.poly(deco, [(sy * 0.17 - 0.04, 1.55), (sy * 0.17 + 0.04, 1.55), (sy * 0.17 + 0.04, 1.69), (sy * 0.17 - 0.04, 1.69)],
            NOSTRIL)

# ---------------- asas (pecas separadas, pivo no ombro) ----------------
wings = []
for sy in (1, -1):
    root = Vector((-0.15, sy * 0.36, 1.42))
    A = Vector((-1.0, 0.0, 0.0))
    B = Vector((0.0, sy * 0.30, 1.0)).normalized()
    W, E, T = (0.03, 0.80), (0.50, 1.07), (1.08, 1.12)
    F1, F2 = (0.92, 0.56), (0.46, 0.14)
    OUT = [(0.0, 0.05), W, E, T, F1, (0.74, 0.64), F2, (0.14, 0.02)]
    memb = K.Part("BD_memb%d" % sy)
    P, Nw = K.slab(memb, OUT, root, A, B, lambda a, b: 0.032, MEMB, inset=0.035, edge=0.6)
    parts = [memb]

    def beam(p0, p1, r, ext=0.0):
        a3, b3 = P(*p0), P(*p1)
        d = (b3 - a3).normalized()
        a3, b3 = a3 - d * ext, b3 + d * ext
        S = Nw.cross(d).normalized()
        sq = [(1, 1), (1, -1), (-1, -1), (-1, 1)]
        bp = K.Part("BD_bone%d_%d" % (sy, len(parts)))
        K.loft(bp, [[c + S * u * r + Nw * v * r * 1.15 for (u, v) in sq] for c in (a3, b3)], PURPLE)
        parts.append(bp)

    beam((0.0, -0.12), W, 0.10, 0.05)
    beam(W, E, 0.095, 0.06)
    beam(E, T, 0.085, 0.06)
    wings.append((parts, root))

# ---------------- montagem ----------------
CEN = (TMIN + TMAX) / 2
allp = body_shells + [deco] + [p for (ps, r) in wings for p in ps]
allx = [v.x for p in body_shells for v in p.v]
SCL = TARGET_LEN / (max(allx) - min(allx))
K.transform_parts(allp, CEN, SCL)
groups = [(NAME, body_shells, [deco], None)]
for (ps, r), nm in zip(wings, ("_WingL", "_WingR")):
    groups.append((NAME + nm, ps, [], (r - CEN) * SCL))
objs, pal, img, mat = K.assemble(NAME, groups, allp, os.path.join(DIR, NAME + "_Palette.png"), NAME)
obl = [o for (o, n) in objs]
K.export_all(obl, os.path.join(DIR, NAME + ".glb"), os.path.join(DIR, NAME + ".fbx"), os.path.join(DIR, NAME + ".blend"))
vs = [o.matrix_world @ v.co for o in obl for v in o.data.vertices]
dims = tuple(round(max(v[i] for v in vs) - min(v[i] for v in vs), 2) for i in range(3))
print("V2_DRAGON_RESULT", {"tris": {o.name: K.tri_count(o) for o in obl}, "dims": dims,
                           "nao_manifold": {o.name: n for (o, n) in objs}, "cores": len(pal)})

if PREVIEW:
    K.previews("v2_dragon", PREV, obl, 4.6, REF, REF_CROP, Vector((0.22, -1, 0.33)), 4.2)
