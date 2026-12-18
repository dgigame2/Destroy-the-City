# Cow (v2, refeito do zero): vaca blocky fofa de brinquedo (item que orbita o tornado).
# Referencia: imagem de 4 itens, canto de cima a direita (vaca creme com manchas, focinho rosa, chifres dourados).
# Eixos Blender: frente em +X, +Z para cima, lado que a camera da referencia ve = -Y.
#   1 unidade = 1 stud. Origem = centro da caixa do corpo. Comprimento final em X = TARGET_LEN.
# Pecas (mesma paleta Cow_Palette.png, colecao "Cow"):
#   Cow_Body (corpo, cabeca, focinho com narinas rebaixadas, orelhas, chifres, pernas, cascos, rabo, manchas, bochechas)
#   Cow_Eyes (olhos pretos + brilho branco; separado para piscar/trocar)
# Cor: cada triangulo aponta a UV para o centro de um bloco chapado de 8 px da paleta (16 por linha).
#   Faces grandes usam a cor EXATA; chanfros ganham um tom um pouco mais claro e faces de baixo um pouco mais escuro.
# Faces totalmente dentro de outra caixa solida (topo das pernas, fundo da cabeca etc.) sao descartadas.
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_v2_cow.py
#   V2_PREVIEW=0 pula renders; V2_REF=<imagem de 4 itens> gera preview/v2_cow_comparacao.png
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Vector, Matrix

DIR = os.path.dirname(os.path.abspath(__file__))
NAME = "Cow"
PALETTE = os.path.join(DIR, NAME + "_Palette.png")
GLB = os.path.join(DIR, NAME + ".glb")
FBX = os.path.join(DIR, NAME + ".fbx")
BLEND = os.path.join(DIR, NAME + ".blend")
PREV = os.path.join(DIR, "preview")
PFX = "v2_cow"
REF = os.environ.get("V2_REF", "")
PREVIEW = os.environ.get("V2_PREVIEW", "1") == "1"
REF_BOX = (690 / 1312, 105 / 1199, 1235 / 1312, 545 / 1199)  # x0, y0, x1, y1 (fracao, y de cima p/ baixo)
TARGET_LEN = 3.5


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


CREAM = hexc("#E8D3AE")
SPOT = hexc("#443743")
PINK = hexc("#F07E98")        # focinho
NOSTRIL = hexc("#B8506C")     # fundo das narinas
EAR_IN = hexc("#F08CA4")
BLUSH = hexc("#F4889E")
HORN = hexc("#F2B43A")
HOOF = hexc("#3E3A48")
EYE = hexc("#17131C")
WHITE = hexc("#FFFFFF")
EXACT = {EYE, WHITE}          # sem variacao de tom


def tint(col, k):
    return tuple(int(min(255, max(0, round(c * k)))) for c in col)


def tone(col, n):
    """Cor exata nas faces grandes; chanfro (normal diagonal) um pouco mais claro; faces de baixo mais escuras."""
    if col in EXACT:
        return col
    ax = max(abs(n.x), abs(n.y), abs(n.z))
    if n.z < -0.5:
        return tint(col, 0.86)
    if ax < 0.97:
        return tint(col, 1.07) if n.z > -0.2 else tint(col, 0.92)
    return col


body, eyes = [], []           # (p0, p1, p2, cor)
SOLIDS = []                   # caixas (min, max) para descartar faces internas


def inside_solid(pts, skip):
    for i, (a, b) in enumerate(SOLIDS):
        if i == skip:
            continue
        if all(a.x + 1e-4 < p.x < b.x - 1e-4 and a.y + 1e-4 < p.y < b.y - 1e-4 and a.z + 1e-4 < p.z < b.z - 1e-4
               for p in pts):
            return True
    return False


def poly(dst, pts, col, solid_idx=None):
    pts = [Vector(p) for p in pts]
    if inside_solid(pts, solid_idx):
        return
    for i in range(1, len(pts) - 1):
        dst.append((pts[0], pts[i], pts[i + 1], col))


def bevel_box(dst, size, center, col, bev=0.06, rot=None, solid=True, skip_face=None, colfn=None):
    """Caixa com chanfro de 1 segmento. Retorna as faces (lista de listas de pontos) para uso extra."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bev > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bev, segments=1, affect="EDGES",
                        profile=0.5)
    R = rot if rot else Matrix.Identity(3)
    M = Matrix.Translation(Vector(center)) @ R.to_4x4()
    idx = None
    if solid and rot is None:
        h = Vector(size) / 2
        SOLIDS.append((Vector(center) - h, Vector(center) + h))
        idx = len(SOLIDS) - 1
    kept = []
    for f in bm.faces:
        pts = [M @ v.co for v in f.verts]
        n = (R @ f.normal).normalized()
        if skip_face and skip_face(n):
            kept.append(pts)
            continue
        c = colfn(sum(pts, Vector()) / len(pts), n) if colfn else col
        poly(dst, pts, c, idx)
    bm.free()
    return kept


def frame(n, u):
    n = Vector(n).normalized()
    u = (Vector(u) - n * Vector(u).dot(n)).normalized()
    return n, u, n.cross(u)


def slab(dst, origin, n, u, pts2d, col, h=0.03, depth=0.03, top_scale=0.88):
    """Placa saliente sobre uma superficie (mancha, olho, bochecha): base enterrada, topo menor = chanfro."""
    n, u, v = frame(n, u)
    o = Vector(origin)
    cx = sum(p[0] for p in pts2d) / len(pts2d)
    cy = sum(p[1] for p in pts2d) / len(pts2d)
    area = sum(pts2d[i][0] * pts2d[(i + 1) % len(pts2d)][1] - pts2d[(i + 1) % len(pts2d)][0] * pts2d[i][1]
               for i in range(len(pts2d)))
    if area < 0:
        pts2d = pts2d[::-1]
    B = [o + u * x + v * y - n * depth for x, y in pts2d]
    T = [o + u * (cx + (x - cx) * top_scale) + v * (cy + (y - cy) * top_scale) + n * h for x, y in pts2d]
    k = len(B)
    for i in range(k):
        j = (i + 1) % k
        poly(dst, [B[i], B[j], T[j], T[i]], col)
    poly(dst, T, col)


def ngon(rx, k, ry=None, rot=0.0, jit=0.0):
    ry = rx if ry is None else ry
    out = []
    for i in range(k):
        a = rot + 2 * math.pi * i / k
        r = 1 + (random.uniform(-jit, jit) if jit else 0)
        out.append((math.cos(a) * rx * r, math.sin(a) * ry * r))
    return out


def horn(dst, base, axis, r0, r1, height, k, col, rot=0.0):
    """Chifre: tronco de piramide de k lados, com pequeno chanfro no topo."""
    a = Vector(axis).normalized()
    n, u, v = frame(a, Vector((1, 0, 0)) if abs(a.x) < 0.9 else Vector((0, 1, 0)))
    b = Vector(base)
    ring = lambda c, r: [c + (u * math.cos(rot + 2 * math.pi * i / k) + v * math.sin(rot + 2 * math.pi * i / k)) * r
                         for i in range(k)]
    B = ring(b, r0)
    M = ring(b + a * height * 0.84, r1 * 1.25)
    T = ring(b + a * height, r1 * 0.7)
    for L0, L1 in ((B, M), (M, T)):
        for i in range(k):
            j = (i + 1) % k
            poly(dst, [L0[i], L0[j], L1[j], L1[i]], col)
    poly(dst, T, col)


random.seed(5)

# ---------------- corpo ----------------
BL, BW, BH = 1.62, 1.3, 1.2
BEV = 0.09
bevel_box(body, (BL, BW, BH), (0, 0, 0), CREAM, bev=BEV)

# ---------------- cabeca (grande: quase da altura do corpo) ----------------
HL, HW, HH = 0.88, 1.24, 1.14
HC = Vector((BL / 2 + HL / 2 - 0.14, 0, BH / 2 + 0.05 - HH / 2))
bevel_box(body, (HL, HW, HH), HC, CREAM, bev=BEV)
HF = HC.x + HL / 2            # frente da cabeca

# focinho rosa saliente (frente montada a mao com 2 narinas rebaixadas)
SL, SW, SH, SB = 0.36, 0.98, 0.62, 0.09
SC = Vector((HF + SL / 2 - 0.08, 0, HC.z - HH / 2 + SH / 2 - 0.02))
front = bevel_box(body, (SL, SW, SH), SC, PINK, bev=SB, skip_face=lambda n: n.x > 0.99)[0]
SNOUT_IDX = len(SOLIDS) - 1
xf = front[0].x
y0, y1 = min(p.y for p in front), max(p.y for p in front)
z0, z1 = min(p.z for p in front), max(p.z for p in front)
NW, NH, ND = 0.1, 0.2, 0.07                  # narina: largura, altura, profundidade
NZ = SC.z - 0.01
c, d = NZ - NH / 2, NZ + NH / 2
holes = [(-0.2 - NW / 2, -0.2 + NW / 2), (0.2 - NW / 2, 0.2 + NW / 2)]
(a1, b1), (a2, b2) = holes
P = lambda y, z: Vector((xf, y, z))
fp = [  # regiao da frente em volta dos 2 furos (sem juncao T): vista de +X, anti-horario = y crescendo, z crescendo
    [P(y0, z0), P(y1, z0), P(b2, c), P(a2, c), P(b1, c), P(a1, c)],     # faixa de baixo
    [P(y1, z1), P(y0, z1), P(a1, d), P(b1, d), P(a2, d), P(b2, d)],     # faixa de cima
    [P(y0, z0), P(a1, c), P(a1, d), P(y0, z1)],                          # esquerda
    [P(b1, c), P(a2, c), P(a2, d), P(b1, d)],                            # meio
    [P(b2, c), P(y1, z0), P(y1, z1), P(b2, d)],                          # direita
]
for q in fp:
    nq = (q[1] - q[0]).cross(q[2] - q[0])
    if nq.x < 0:
        q = q[::-1]
    poly(body, q, PINK, SNOUT_IDX)
for a, b in holes:
    r = [P(a, c), P(b, c), P(b, d), P(a, d)]
    rb = [p - Vector((ND, 0, 0)) for p in r]
    for i in range(4):
        j = (i + 1) % 4
        w = [r[i], rb[i], rb[j], r[j]]        # paredes viradas para dentro do furo
        nw = (w[1] - w[0]).cross(w[2] - w[0])
        cen = sum(w, Vector()) / 4
        if nw.dot(Vector((xf - ND / 2, (a + b) / 2, NZ)) - cen) < 0:
            w = w[::-1]
        poly(body, w, NOSTRIL, SNOUT_IDX)
    poly(body, rb, NOSTRIL, SNOUT_IDX)         # fundo (anti-horario visto de +X)

# mancha da cabeca: capa escura na metade da frente do topo, descendo pela frente ate o focinho
# (nao dobra para o lado -Y do olho; dobra um pouco no lado +Y)
px0, px1 = HC.x - HL * 0.05, HF + 0.025
py0, py1 = HC.y - HW * 0.1, HC.y + HW / 2 + 0.025
pz0, pz1 = SC.z + SH / 2 + 0.03, HC.z + HH / 2 + 0.025
bevel_box(body, (px1 - px0, py1 - py0, pz1 - pz0), ((px0 + px1) / 2, (py0 + py1) / 2, (pz0 + pz1) / 2), SPOT,
          bev=0.08, solid=False)

# chifres dourados curtos (6 lados, afunilados, levemente para fora)
for s in (-1, 1):
    base = Vector((HC.x - HL * 0.26, s * HW * 0.3, HC.z + HH / 2 - 0.04))
    horn(body, base, (0.05, s * 0.16, 1.0), 0.17, 0.075, 0.38, 6, HORN, rot=0.5)

# orelhas: placas saindo para o lado no alto de tras da cabeca, interior rosa para a frente
for s in (-1, 1):
    ec = Vector((HC.x - HL * 0.32, s * (HW / 2 + 0.22), HC.z + HH * 0.3))
    rot = Matrix.Rotation(math.radians(s * 18), 3, "Z") @ Matrix.Rotation(math.radians(-s * 10), 3, "X")
    bevel_box(body, (0.15, 0.56, 0.4), ec, CREAM, bev=0.045, rot=rot, solid=False)
    nf = rot @ Vector((1, 0, 0))
    slab(body, ec + nf * 0.075 + rot @ Vector((0, s * 0.04, -0.01)), nf, rot @ Vector((0, 1, 0)),
         [(-0.18, -0.115), (0.18, -0.115), (0.18, 0.115), (-0.18, 0.115)], EAR_IN, h=0.012, depth=0.02, top_scale=0.8)

# olhos (peca separada) e bochechas, nos dois lados da cabeca
EYE_X, EYE_Z = HF - 0.3, HC.z + 0.13
for s in (-1, 1):
    side = s * HW / 2
    slab(eyes, (EYE_X, side, EYE_Z), (0, s, 0), (1, 0, 0), ngon(0.155, 10, 0.18, rot=math.pi / 10),
         EYE, h=0.03, depth=0.02, top_scale=0.9)
    slab(eyes, (EYE_X + 0.04, side + s * 0.03, EYE_Z + 0.06), (0, s, 0), (1, 0, 0), ngon(0.05, 8),
         WHITE, h=0.02, depth=0.02, top_scale=0.85)
    slab(body, (EYE_X - 0.13, side, EYE_Z - 0.27), (0, s, 0), (1, 0, 0), ngon(0.12, 8, 0.075),
         BLUSH, h=0.012, depth=0.02, top_scale=0.85)

# manchas do corpo (poligonos irregulares chanfrados, um pouco salientes)
TOPZ, SIDEY = BH / 2, BW / 2
slab(body, (-0.12, -0.12, TOPZ), (0, 0, 1), (1, 0, 0), ngon(0.5, 8, 0.42, 0.2, 0.12), SPOT, h=0.025)     # topo
slab(body, (0.5, 0.42, TOPZ), (0, 0, 1), (1, 0, 0), ngon(0.18, 7, 0.16, 0.0, 0.1), SPOT, h=0.025)
slab(body, (-0.18, -SIDEY, 0.0), (0, -1, 0), (1, 0, 0), ngon(0.36, 7, 0.38, 0.3, 0.16), SPOT, h=0.025)  # lado
slab(body, (0.4, -SIDEY, -0.36), (0, -1, 0), (1, 0, 0), ngon(0.13, 6, 0.14, 0.0, 0.06), SPOT, h=0.025)
slab(body, (-0.1, SIDEY, 0.08), (0, 1, 0), (1, 0, 0), ngon(0.38, 8, 0.32, 0.1, 0.16), SPOT, h=0.025)    # +Y
slab(body, (0.4, SIDEY, -0.32), (0, 1, 0), (1, 0, 0), ngon(0.14, 7, 0.13, 0.0, 0.1), SPOT, h=0.025)
slab(body, (-BL / 2, 0.22, 0.12), (-1, 0, 0), (0, 1, 0), ngon(0.24, 7, 0.22, 0.0, 0.12), SPOT, h=0.025)  # traseira

# pernas curtas + cascos escuros em bloco
LEG, LEGH, HOOFH = 0.46, 0.64, 0.22
for sx in (-1, 1):
    for sy in (-1, 1):
        lx, ly = sx * (BL / 2 - 0.28), sy * (BW / 2 - 0.26)
        top = -BH / 2 + 0.12
        bot = -BH / 2 - LEGH
        lb = bot + HOOFH - 0.04                   # perna entra um pouco no casco (sem face coplanar)
        bevel_box(body, (LEG, LEG, top - lb), (lx, ly, (top + lb) / 2), CREAM, bev=0.045)
        bevel_box(body, (LEG + 0.04, LEG + 0.04, HOOFH), (lx, ly, bot + HOOFH / 2), HOOF, bev=0.045)

# rabo curto e anguloso: sai do alto da traseira, desce, ponta escura em bloco
TY = -0.36
TZ = BH / 2 - 0.2
bevel_box(body, (0.44, 0.14, 0.14), (-BL / 2 - 0.16, TY, TZ), CREAM, bev=0.035)
bevel_box(body, (0.14, 0.14, 0.4), (-BL / 2 - 0.31, TY, TZ - 0.19), CREAM, bev=0.035)
bevel_box(body, (0.26, 0.26, 0.3), (-BL / 2 - 0.31, TY, TZ - 0.48), SPOT, bev=0.05)

# ---------------- escala final (origem = centro do corpo) ----------------
allp = [p for tl in (body, eyes) for t in tl for p in t[:3]]
SCL = TARGET_LEN / (max(p.x for p in allp) - min(p.x for p in allp))


def finalize(tl):
    out = []
    for p0, p1, p2, col in tl:
        n = (p1 - p0).cross(p2 - p0)
        if n.length < 1e-10:
            continue
        out.append((p0 * SCL, p1 * SCL, p2 * SCL, tone(col, n.normalized())))
    return out


parts = {NAME + "_Body": finalize(body), NAME + "_Eyes": finalize(eyes)}

# ---------------- paleta: blocos de 8 px, 16 por linha ----------------
PX, COLS = 8, 16
PAL = sorted(set(tr[3] for tl in parts.values() for tr in tl), key=lambda c: (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2], c))
PIDX = {c: i for i, c in enumerate(PAL)}
ROWS = (len(PAL) + COLS - 1) // COLS
PW, PH = COLS * PX, ROWS * PX


def uv_of(ci):
    return ((ci % COLS * PX + PX * 0.5) / PW, 1.0 - ((ci // COLS) * PX + PX * 0.5) / PH)


bpy.ops.wm.read_factory_settings(use_empty=True)
img = bpy.data.images.new(NAME + "_Palette", PW, PH, alpha=False)
_px = np.zeros((PH, PW, 4), dtype=np.float32)
_px[..., 3] = 1.0
for ci, c in enumerate(PAL):
    y, x = PH - (ci // COLS) * PX - PX, (ci % COLS) * PX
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

col_root = bpy.data.collections.new(NAME)
bpy.context.scene.collection.children.link(col_root)


def make_obj(name, tl):
    verts, faces, cols = [], [], []
    for p0, p1, p2, c in tl:
        b = len(verts)
        verts += [tuple(p0), tuple(p1), tuple(p2)]
        faces.append((b, b + 1, b + 2))
        cols.append(c)
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for pl, c in zip(me.polygons, cols):
        uv = uv_of(PIDX[c])
        for li in pl.loop_indices:
            uvl.data[li].uv = uv
    me.materials.append(mat)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    for f in bm.faces:
        f.smooth = False
    bm.to_mesh(me)
    bm.free()
    me.update()
    ob = bpy.data.objects.new(name, me)
    col_root.objects.link(ob)
    return ob


objs = [make_obj(n, tl) for n, tl in parts.items()]
bpy.context.view_layer.update()

# ---------------- checagens ----------------
report = {}
for o in objs:
    bm = bmesh.new()
    bm.from_mesh(o.data)
    report[o.name] = {"tris": len(o.data.polygons), "verts": len(o.data.vertices)}
    bm.free()
allv = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
mn = Vector((min(v.x for v in allv), min(v.y for v in allv), min(v.z for v in allv)))
mx = Vector((max(v.x for v in allv), max(v.y for v in allv), max(v.z for v in allv)))
dims = tuple(round(mx[i] - mn[i], 3) for i in range(3))

# ---------------- export ----------------
bpy.ops.object.select_all(action="DESELECT")
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_apply=True)
bpy.ops.export_scene.fbx(filepath=FBX, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_ALL",
                         axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", path_mode="COPY",
                         embed_textures=True, bake_space_transform=False)
bpy.context.preferences.filepaths.save_version = 0   # sem .blend1
bpy.ops.wm.save_as_mainfile(filepath=BLEND, check_existing=False, compress=True)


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


def resize_np(a, w, h):
    ys = (np.arange(h) * a.shape[0] / h).astype(int)
    xs = (np.arange(w) * a.shape[1] / w).astype(int)
    return a[ys][:, xs]


def srgb_to_lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


if PREVIEW:
    os.makedirs(PREV, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    try:
        scene.eevee.taa_render_samples = 48
    except AttributeError:
        pass
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = False
    sb = mat.node_tree.nodes.get("Principled BSDF")
    mat.node_tree.links.new(mat.node_tree.nodes["Image Texture"].outputs["Color"], sb.inputs["Emission Color"])
    sb.inputs["Emission Strength"].default_value = 0.1
    mat.use_backface_culling = True   # previa: face invertida aparece como buraco

    BG = tuple(srgb_to_lin(c) for c in hexc("#456087")) + (1.0,)
    world = bpy.data.worlds.new("PrevWorld")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    bg.inputs[0].default_value = (0.8, 0.78, 0.76, 1.0)
    bg.inputs[1].default_value = 0.35
    bg2 = nt.nodes.new("ShaderNodeBackground")
    bg2.inputs[0].default_value = BG
    lp = nt.nodes.new("ShaderNodeLightPath")
    mixn = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mixn.inputs[0])
    nt.links.new(bg.outputs[0], mixn.inputs[1])
    nt.links.new(bg2.outputs[0], mixn.inputs[2])
    nt.links.new(mixn.outputs[0], nt.nodes.get("World Output").inputs[0])
    scene.world = world

    def add_light(name, direction, energy, size_deg, color=(1, 1, 1)):
        d = bpy.data.lights.new(name, "SUN")
        d.energy = energy
        d.angle = math.radians(size_deg)
        d.color = color
        o = bpy.data.objects.new(name, d)
        o.rotation_euler = Vector(direction).normalized().to_track_quat("Z", "Y").to_euler()
        scene.collection.objects.link(o)

    add_light("Key", (-0.45, -0.5, 1.0), 2.2, 20, (1.0, 0.93, 0.88))   # estudio suave, quente, de cima/esquerda
    add_light("Fill", (1.0, -0.3, 0.3), 0.6, 40)

    cam_d = bpy.data.cameras.new("Cam")
    cam_d.clip_end = 400.0
    cam_d.sensor_width = 36.0
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shot(path, dv, target, scale, rx=900, ry=800, persp=False):
        """Ortografica (scale = largura vista) ou perspectiva leve de 60 mm (distancia para caber a largura)."""
        scene.render.resolution_x, scene.render.resolution_y = rx, ry
        if persp:
            cam_d.type = "PERSP"
            cam_d.lens = 60.0
            cam_d.sensor_fit = "HORIZONTAL"
            dist = (scale / 2) / math.tan(math.atan(18.0 / 60.0))
        else:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = scale
            dist = 100
        cam.location = target + Vector(dv).normalized() * dist
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    tgt = (mn + mx) / 2
    CMP_DIR = (math.sin(math.radians(40)), -math.cos(math.radians(40)), math.tan(math.radians(23)))
    VIEWS = {"frente": (1, 0.0001, 0.05), "lado": (0.0001, -1, 0.05), "tras": (-1, 0.0001, 0.05),
             "cima": (0.0001, 0.0001, 1), "tres_quartos": CMP_DIR}
    for vname, dv in VIEWS.items():
        shot(os.path.join(PREV, "%s_%s.png" % (PFX, vname)), dv, tgt, 4.4, persp=False)

    if REF and os.path.exists(REF):
        ref = load_np(REF)
        H, W = ref.shape[:2]
        x0, y0, x1, y1 = (int(REF_BOX[0] * W), int(REF_BOX[1] * H), int(REF_BOX[2] * W), int(REF_BOX[3] * H))
        crop = ref[H - y1:H - y0, x0:x1]
        ch, cw = crop.shape[:2]
        fp = os.path.join(PREV, "_tmp_cmp_cow.png")
        shot(fp, CMP_DIR, tgt + Vector((-0.05, 0, 0.0)), 4.3, cw, ch, persp=False)
        mine = resize_np(load_np(fp), cw, ch)
        os.remove(fp)
        save_np(np.concatenate([crop, mine], axis=1), os.path.join(PREV, PFX + "_comparacao.png"))

print("V2_COW_RESULT", {"pecas": report, "dims": dims, "cores": len(PAL), "paleta_px": (PW, PH), "escala": SCL})
