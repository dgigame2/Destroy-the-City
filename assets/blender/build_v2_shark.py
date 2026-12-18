# Shark v2 - tubarao low-poly gordinho e chanfrado (refeito do zero; o Orbit_Shark antigo foi reprovado).
# Referencia: folha com 4 itens, tubarao embaixo-esquerda. Corpo blocky grosso (altura ~46% do comprimento),
#   topo quase reto e barriga funda, focinho largo cortado em planos, dorsal e cauda grossas em bloco,
#   peitorais em placa grossa azul-escura, olho preto medio com pontinho branco, 2 guelras em chevron,
#   boca pequena sorrindo com poucos dentes, barriga creme subindo em faixa irregular.
# Eixos: frente +X, cima +Z. 1 unidade = 1 stud. Origem = centro da caixa do corpo. Comprimento ~3,6.
# Cor por paleta UV (blocos de 8 px em Shark_Palette.png), normais flat, uma peca (Shark) na colecao Shark.
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_v2_shark.py
#   V2_PREVIEW=0 pula renders; V2_REF=<folha de referencia> gera preview/v2_shark_comparacao.png
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector
import v2_sd_kit as K

NAME = "Shark"
DIR = os.path.dirname(os.path.abspath(__file__))
PREV = os.path.join(DIR, "preview")
REF = os.environ.get("V2_REF", "")
PREVIEW = os.environ.get("V2_PREVIEW", "1") == "1"
TARGET_LEN = 3.6
REF_CROP = (60, 680, 620, 1040)

BLUE = K.hexc("#168AD5")
FIN = K.hexc("#2457AE")
CREAM = K.hexc("#F4E0C0")
GILL = K.hexc("#173A7C")
EYE = K.hexc("#14141E")
WHITE = K.hexc("#FFFFFF")
MOUTH = K.hexc("#2A2038")
TOOTH = K.hexc("#FFF8EA")

K.reset_scene()

# ---------------- corpo (loft de secoes chanfradas) ----------------
# perfil em volta (u lateral, v vertical, -1..1): topo largo, chanfros, lado, barriga
PROF = [(0.60, 1.0), (1.0, 0.48), (1.0, -0.28), (0.76, -0.78), (0.32, -1.0),
        (-0.32, -1.0), (-0.76, -0.78), (-1.0, -0.28), (-1.0, 0.48), (-0.60, 1.0)]
# (x, z topo, z baixo, meia-largura, cisalhamento em x por v)
RINGS = [
    (-1.30, 0.52, 0.24, 0.15, 0.00),
    (-0.95, 0.62, 0.02, 0.30, 0.00),
    (-0.50, 0.69, -0.30, 0.46, 0.00),
    (0.00, 0.68, -0.57, 0.55, 0.00),
    (0.45, 0.63, -0.63, 0.57, 0.00),
    (0.85, 0.55, -0.58, 0.56, 0.02),
    (1.15, 0.45, -0.50, 0.52, 0.04),
    (1.34, 0.34, -0.43, 0.50, 0.06),
    (1.47, 0.18, -0.32, 0.44, 0.07),
]


def belly_z(x):
    """altura da divisa azul/creme (irregular: dentes no labio, sobe para a cauda)."""
    pts = [(-1.4, 0.36), (-0.95, 0.16), (-0.5, -0.08), (-0.1, -0.26), (0.15, -0.36), (0.32, -0.16),
           (0.55, -0.20), (0.95, -0.16), (1.3, -0.12), (1.5, -0.10)]
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        if x0 <= x <= x1:
            return K.lerp(z0, z1, (x - x0) / (x1 - x0))
    return pts[0][1] if x < pts[0][0] else pts[-1][1]


def body_col(k, i, n, c):
    if n.z > 0.35:
        return BLUE
    if c.z < belly_z(c.x):
        return CREAM
    return BLUE


rings = []
for (x, zt, zb, hw, sh) in RINGS:
    zm, hh = (zt + zb) / 2, (zt - zb) / 2
    rings.append([Vector((x + sh * v, u * hw, zm + v * hh)) for (u, v) in PROF])
body = K.Part("Shark_body")
K.loft(body, rings, body_col)
BMIN = Vector((min(v.x for v in body.v), min(v.y for v in body.v), min(v.z for v in body.v)))
BMAX = Vector((max(v.x for v in body.v), max(v.y for v in body.v), max(v.z for v in body.v)))
bvh = K.bvh_of([body])

# ---------------- dorsal (bloco grosso, varrida para tras) ----------------
dorsal = K.Part("Shark_dorsal")
D_OUT = [(0.60, 0.40), (0.52, 0.58), (0.14, 1.12), (0.06, 1.19), (-0.26, 1.35), (-0.36, 1.33),
         (-0.44, 1.10), (-0.50, 0.42)]
K.slab(dorsal, D_OUT, (0, 0, 0), K.X, K.Z, lambda a, b: K.lerp(0.22, 0.13, max(0.0, min(1.0, (b - 0.6) / 0.7))),
       FIN, inset=0.07, edge=0.5)

# ---------------- cauda (V largo, lobo de cima maior) ----------------
tail = K.Part("Shark_tail")
T_OUT = [(-1.12, 0.52), (-1.36, 1.14), (-1.47, 1.26), (-1.88, 1.33), (-1.96, 1.23), (-1.63, 0.42),
         (-1.92, -0.06), (-1.92, -0.24), (-1.77, -0.25), (-1.42, 0.04), (-1.12, 0.27)]
K.slab(tail, T_OUT, (0, 0, 0), K.X, K.Z, lambda a, b: K.lerp(0.15, 0.085, max(0.0, min(1.0, (-1.15 - a) / 0.7))),
       BLUE, inset=0.06, edge=0.5)

# ---------------- peitorais (placa grossa azul-escura, varrida para tras e para baixo) ----------------
pects = []
for sy in (1, -1):
    pp = K.Part("Shark_pect%d" % sy)
    root = Vector((0.14, sy * 0.40, -0.30))
    A = Vector((-1.0, sy * 0.50, -0.30)).normalized()            # envergadura (para tras, fora, baixo)
    Nn = Vector((0.0, sy * 0.55, 1.0)).normalized()              # face de cima olha para cima/fora
    B = Nn.cross(A).normalized()
    if B.x < 0:
        B = -B
    P_OUT = [(-0.1, 0.30), (-0.1, -0.24), (0.55, -0.27), (1.12, -0.20), (1.34, -0.08), (1.32, 0.05),
             (0.85, 0.20), (0.35, 0.30)]
    K.slab(pp, P_OUT, root, A, B, lambda a, b: K.lerp(0.12, 0.07, max(0.0, min(1.0, a / 1.3))), FIN,
           inset=0.05, edge=0.5)
    pects.append(pp)

# ---------------- dentes (poucos, triangulares, pendurados no labio) ----------------
teeth = K.Part("Shark_teeth")
TEETH_X = [(1.02, 0.12), (1.19, 0.13)]


def mouth_z(x):
    return belly_z(x) + 0.03 - 0.05 * math.sin(math.pi * max(0.0, min(1.0, (x - 0.80) / 0.60)))


for sy in (1, -1):
    for (tx, tl) in TEETH_X:
        loc, nrm = K.surf(bvh, (tx, sy * 3, mouth_z(tx)), (0, -sy, 0))
        base = loc - Vector((0, sy * 0.035, 0))
        K.pyramid(teeth, base, (0.0, sy * 0.03, -tl - 0.03), 0.055, 3, TOOTH, twist=math.pi / 2, squash=1.0)

# ---------------- decalques: olho, brilho, guelras, boca ----------------
deco = K.Part("Shark_deco", closed=False)
for sy in (1, -1):
    d = K.Decal(bvh, "Y", sy, off=0.012)
    ex, ez = 0.72, 0.08
    d.disk(deco, 0.16, 12, EYE, ex, ez, sx=0.92, dome=0.02)
    d.disk(deco, 0.05, 6, WHITE, ex + 0.045, ez + 0.055, extra=0.022)
    # guelras: chevron '>' (ponta para a frente)
    for gx in (0.18, 0.04):
        d.strip(deco, [(gx - 0.06, 0.15), (gx + 0.05, -0.04), (gx - 0.07, -0.24)], 0.065, GILL)
    # boca: linha escura sorrindo logo acima da divisa creme
    mouth = [(x, mouth_z(x)) for x in (0.80, 0.92, 1.04, 1.16, 1.27, 1.36, 1.42)]
    d.strip(deco, mouth, 0.07, MOUTH)

# ---------------- montagem ----------------
CEN = (BMIN + BMAX) / 2
parts = [body, dorsal, tail] + pects + [teeth, deco]
allx = [v.x for p in parts if p.closed for v in p.v]
SCL = TARGET_LEN / (max(allx) - min(allx))
K.transform_parts(parts, CEN, SCL)
objs, pal, img, mat = K.assemble(NAME, [(NAME, [body, dorsal, tail] + pects + [teeth], [deco], None)], parts,
                                 os.path.join(DIR, NAME + "_Palette.png"), NAME)
ob, nm = objs[0]
K.export_all([ob], os.path.join(DIR, NAME + ".glb"), os.path.join(DIR, NAME + ".fbx"), os.path.join(DIR, NAME + ".blend"))
vs = [v.co for v in ob.data.vertices]
dims = tuple(round(max(v[i] for v in vs) - min(v[i] for v in vs), 2) for i in range(3))
print("V2_SHARK_RESULT", {"tris": K.tri_count(ob), "dims": dims, "nao_manifold": nm, "cores": len(pal)})

if PREVIEW:
    K.previews("v2_shark", PREV, [ob], 4.4, REF, REF_CROP, Vector((0.38, -1, 0.30)), 3.95, Vector((0.0, 0, 0.05)))
