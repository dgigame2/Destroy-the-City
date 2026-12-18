# Orbit_Shark - tubarao low-poly facetado que orbita o tornado (item/pet coletavel).
# Referencia: tubarao azul fofo (dorso azul vivo, facetas laterais azul-claro, nadadeiras azul escuro), barriga bege,
#   nadadeira dorsal grande, peitorais, cauda em forquilha, 3 riscas de guelra, boca sorridente com dentes brancos,
#   olho grande escuro com brilho branco.
# Eixos Blender: frente (focinho) em +X, +Z para cima, Y = lateral. 1 unidade = 1 stud.
#   Origem 0,0,0 = centro da caixa do corpo (sem nadadeiras). Comprimento total ~3,6 studs.
# Uma peca so (Orbit_Shark), um material, cor por paleta UV: cada triangulo aponta para o centro de um bloco
#   chapado de 8 px em Orbit_Shark_Palette.png (grade de 16 blocos por linha). Sombreamento = cor da paleta
#   (tom por direcao da face, quantizado), normais flat.
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_orbit_shark.py
#   ORBIT_SHARK_PREVIEW=0 pula renders; ORBIT_SHARK_REF=<imagem> gera preview/orbit_shark_comparacao.png
#   (a imagem e a folha com 4 itens; o tubarao e recortado do canto de baixo-esquerdo).
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def env(k, d):
    return os.environ.get("ORBIT_SHARK_" + k, os.environ.get("SHARK_" + k, d))


NAME = "Orbit_Shark"
DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, NAME + "_Palette.png")
GLB = os.path.join(DIR, NAME + ".glb")
PREV = os.path.join(DIR, "preview")
REF = env("REF", "")
PREVIEW = env("PREVIEW", "1") == "1"
TARGET_LEN = 3.6
REF_CROP = (55, 680, 625, 1050)   # x0, y0, x1, y1 (pixels, origem em cima-esquerda) na folha de referencia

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
    k = round(k * 25) / 25          # poucos degraus -> paleta pequena e facetas legiveis
    k = 1.0 + (k - 1.0) * amt
    return q(tuple(x * k for x in base))


# ---------------- cores ----------------
BLUE = (30, 116, 226)        # dorso / cauda
BLUE_SIDE = (48, 142, 238)   # faixa lateral de cima
BLUE_LIGHT = (86, 176, 246)  # facetas laterais claras
BLUE_DARK = (26, 80, 200)    # nadadeiras
BLUE_FIN = (34, 96, 214)     # dorsal
GILL = (18, 62, 160)
BEIGE = (240, 222, 188)
MOUTH = (52, 28, 46)
EYE = (26, 26, 40)
WHITE = (252, 252, 252)

# ---------------- corpo (loft de aneis com 10 vertices) ----------------
# (x, meia-largura, topo, ombro, meio, divisa da barriga, fundo)
ST = [
    (1.62, 0.24, 0.18, 0.14, -0.08, -0.22, -0.30),
    (1.45, 0.52, 0.52, 0.42, 0.02, -0.26, -0.52),
    (1.10, 0.72, 0.76, 0.62, 0.04, -0.31, -0.68),
    (0.62, 0.80, 0.85, 0.69, 0.04, -0.34, -0.73),
    (0.05, 0.76, 0.80, 0.64, 0.02, -0.33, -0.66),
    (-0.50, 0.66, 0.71, 0.56, 0.03, -0.29, -0.57),
    (-0.95, 0.48, 0.54, 0.43, 0.04, -0.20, -0.40),
    (-1.28, 0.30, 0.34, 0.27, 0.04, -0.11, -0.22),
    (-1.45, 0.20, 0.24, 0.19, 0.04, -0.06, -0.14),
]


def profile(w, top, up, mid, low, bot):
    half = [(0.0, top), (0.62 * w, up), (w, mid), (0.8 * w, low), (0.4 * w, bot * 0.93 + low * 0.07)]
    pts = half + [(0.0, bot)] + [(-y, z) for (y, z) in reversed(half[1:])]
    return pts   # 10 pontos: 0 topo, 1 ombro, 2 meio, 3 divisa, 4 barriga, 5 fundo, 6..9 espelho


BAND = [BLUE, BLUE_SIDE, BLUE_LIGHT, BEIGE, BEIGE]   # banda k -> k+1 (e o espelho)


def band_col(k):
    kk = min(k, 9 - k)   # banda 5 (5->6) = espelho da 4, ... banda 9 (9->0) = espelho da 0
    return BAND[kk]


body = MB()
rings = []
for (x, w, top, up, mid, low, bot) in ST:
    rings.append([body.vert((x, y, z)) for (y, z) in profile(w, top, up, mid, low, bot)])
NPF = 10


def ring_center(i):
    return sum((body.v[j] for j in rings[i]), Vector()) / NPF


for i in range(len(rings) - 1):
    cen = (ring_center(i) + ring_center(i + 1)) / 2
    for k in range(NPF):
        k2 = (k + 1) % NPF
        a, b, c, d = rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]
        out = (body.v[a] + body.v[b] + body.v[c] + body.v[d]) / 4 - cen
        body.quad(a, b, c, d, band_col(k), out, 0.55 if band_col(k) == BEIGE else 1.0)
# focinho e traseira: leque
nose = body.vert((1.70, 0.0, -0.06))
tailp = body.vert((-1.52, 0.0, 0.03))
for k in range(NPF):
    k2 = (k + 1) % NPF
    body.tri(rings[0][k], rings[0][k2], nose, band_col(k), Vector((1, 0, 0)) + (body.v[rings[0][k]] - ring_center(0)))
    body.tri(rings[-1][k], rings[-1][k2], tailp, band_col(k), Vector((-1, 0, 0)))

BODY_MIN = Vector((min(v.x for v in body.v), min(v.y for v in body.v), min(v.z for v in body.v)))
BODY_MAX = Vector((max(v.x for v in body.v), max(v.y for v in body.v), max(v.z for v in body.v)))
bvh = BVHTree.FromPolygons([tuple(v) for v in body.v], body.f)


def zc_at(x):
    for i in range(len(ST) - 1):
        x0, x1 = ST[i][0], ST[i + 1][0]
        if x1 <= x <= x0:
            f = (x0 - x) / (x0 - x1)
            return lerp((ST[i][2] + ST[i][6]) / 2, (ST[i + 1][2] + ST[i + 1][6]) / 2, f)
    return 0.0


def surf(x, ang):
    """ponto da superficie do corpo na secao x, na direcao ang (graus, 0 = +Y, 90 = cima, 180 = -Y)."""
    a = math.radians(ang)
    o = Vector((x, 0.0, zc_at(x)))
    d = Vector((0.0, math.cos(a), math.sin(a)))
    loc, nrm, idx, dist = bvh.ray_cast(o, d, 5.0)
    if loc is None:
        return None
    if nrm.dot(d) < 0:
        nrm = -nrm
    return loc, nrm


def basis(n):
    up = Vector((0, 0, 1)) - n * n.z
    if up.length < 1e-4:
        up = Vector((1, 0, 0)) - n * n.x
    up.normalize()
    return n.cross(up).normalized(), up   # (direita/tangente, cima no plano)


def proj(p, n, lift):
    loc, nrm, idx, dist = bvh.ray_cast(p + n * 0.4, -n, 1.0)
    if loc is None:
        return p + n * lift
    if nrm.dot(n) < 0:
        nrm = -nrm
    return loc + nrm * lift


deco = MB()


def disk(x, ang, r, seg, lift, col, dome=0.0, du=0.0, dv=0.0, sx=1.0, amt=0.5):
    h = surf(x, ang)
    if h is None:
        return
    p, n = h
    U, V = basis(n)
    c = p + U * du + V * dv
    ring = [deco.vert(proj(c + (U * math.cos(2 * math.pi * s / seg) * sx + V * math.sin(2 * math.pi * s / seg)) * r, n, lift))
            for s in range(seg)]
    cc = deco.vert(proj(c, n, lift + dome))
    for s in range(seg):
        deco.tri(ring[s], ring[(s + 1) % seg], cc, col, n, amt)


def strip(path, wd, lift, col, amt=0.6, taper=True, sub=3):
    dense = []
    for j in range(len(path) - 1):
        for s in range(sub):
            f = s / sub
            dense.append((lerp(path[j][0], path[j + 1][0], f), lerp(path[j][1], path[j + 1][1], f)))
    dense.append(path[-1])
    hits = [surf(x, a) for (x, a) in dense]
    hits = [h for h in hits if h is not None]
    n = len(hits)
    ids = []
    for j, (p, nr) in enumerate(hits):
        a = hits[max(j - 1, 0)][0]
        b = hits[min(j + 1, n - 1)][0]
        side = (b - a).cross(nr).normalized()
        tp = (0.45 + 0.55 * math.sin(math.pi * (j + 0.5) / n)) if taper else 1.0
        ids.append((deco.vert(proj(p - side * wd * tp, nr, lift)), deco.vert(proj(p + side * wd * tp, nr, lift)), nr))
    for j in range(n - 1):
        A, B = ids[j], ids[j + 1]
        deco.quad(A[0], A[1], B[1], B[0], col, A[2], amt)
    return hits


def tooth(x, ang, w, h, lift):
    hit = surf(x, ang)
    if hit is None:
        return
    p, n = hit
    U, V = basis(n)
    a = deco.vert(proj(p + U * w * 0.5, n, lift))
    b = deco.vert(proj(p - U * w * 0.5, n, lift))
    c = deco.vert(proj(p - V * h, n, lift + 0.015))
    m = deco.vert(proj(p - V * h * 0.35, n, lift + 0.035))
    deco.tri(a, b, m, WHITE, n, 0.3)
    deco.tri(b, c, m, WHITE, n, 0.3)
    deco.tri(c, a, m, WHITE, n, 0.3)


for side in (1, -1):
    A = (lambda a: a) if side > 0 else (lambda a: 180.0 - a)
    # boca sorridente: linha escura que sobe no canto; dentes pendurados logo abaixo
    mouth = [(1.66, -50), (1.58, -41), (1.45, -35), (1.32, -32), (1.19, -29), (1.07, -23), (0.99, -14)]
    strip([(x, A(a)) for (x, a) in mouth], 0.05, 0.02, MOUTH, 0.3)
    for (x, a) in ((1.56, -40), (1.43, -35), (1.30, -32), (1.18, -29)):
        tooth(x, A(a - 4.0), 0.11, 0.13, 0.03)
    # olho grande: branco fino por fora, escuro, brilho branco em cima-frente
    disk(0.98, A(19), 0.235, 10, 0.02, WHITE, 0.01, amt=0.2)
    disk(0.98, A(19), 0.205, 10, 0.035, EYE, 0.035, amt=0.3)
    disk(0.98, A(19), 0.065, 6, 0.08, WHITE, 0.0, du=0.06 * side, dv=0.07, amt=0.0)
    # 3 riscas de guelra (levemente curvas, "(" )
    for gx in (0.47, 0.33, 0.19):
        strip([(gx + 0.035, A(18)), (gx, A(4)), (gx, A(-10)), (gx + 0.04, A(-23))], 0.034, 0.03, GILL, 0.4)


# ---------------- nadadeiras (lente facetada: borda fina, rampas, tampo) ----------------
fins = MB()


def fin(outline, origin, A, B, e, t, s, col, cen=None, col_top=None):
    N = A.cross(B).normalized()
    if cen is None:
        cen = (sum(p[0] for p in outline) / len(outline), sum(p[1] for p in outline) / len(outline))
    P = lambda a, b: origin + A * a + B * b
    n = len(outline)
    op, om, ip, im = [], [], [], []
    for (a, b) in outline:
        base = P(a, b)
        ia, ib = cen[0] + (a - cen[0]) * s, cen[1] + (b - cen[1]) * s
        op.append(fins.vert(base + N * e))
        om.append(fins.vert(base - N * e))
        ip.append(fins.vert(P(ia, ib) + N * t))
        im.append(fins.vert(P(ia, ib) - N * t))
    cP = fins.vert(P(*cen) + N * t * 1.08)
    cM = fins.vert(P(*cen) - N * t * 1.08)
    cc = P(*cen)
    ct = col_top or col
    for k in range(n):
        k2 = (k + 1) % n
        mid = (fins.v[op[k]] + fins.v[op[k2]]) / 2 - cc
        fins.quad(op[k], op[k2], om[k2], om[k], col, mid)
        fins.quad(op[k], op[k2], ip[k2], ip[k], col, N + mid.normalized() * 0.5)
        fins.quad(om[k], om[k2], im[k2], im[k], col, -N + mid.normalized() * 0.5)
        fins.tri(ip[k], ip[k2], cP, ct, N)
        fins.tri(im[k], im[k2], cM, ct, -N)


X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# dorsal: grossa, trapezio inclinado para tras com topo chato
fin([(0.56, 0.66), (0.22, 1.08), (-0.06, 1.46), (-0.18, 1.55), (-0.42, 1.52), (-0.34, 1.12), (-0.44, 0.62)],
    Vector((0, 0, 0)), X, Z, 0.05, 0.2, 0.6, BLUE_FIN, cen=(-0.05, 0.95))
# cauda em forquilha (lobo de cima maior, ponta cortada)
fin([(-1.24, 0.21), (-1.55, 0.56), (-1.84, 0.98), (-2.02, 1.14), (-2.14, 1.02), (-1.98, 0.48), (-1.84, 0.08),
     (-1.97, -0.24), (-2.06, -0.54), (-1.94, -0.64), (-1.62, -0.36), (-1.24, -0.13)],
    Vector((0, 0, 0)), X, Z, 0.04, 0.17, 0.55, BLUE, cen=(-1.62, 0.08), col_top=BLUE_SIDE)
# peitorais: placas grossas para baixo-tras-fora
for side in (1, -1):
    ang = math.radians(32)
    Bv = Vector((0, side * math.cos(ang), -math.sin(ang)))
    Av = Vector((1, 0, -0.1)).normalized()
    fin([(0.36, 0.0), (0.16, 0.42), (-0.24, 0.84), (-0.70, 1.06), (-0.62, 0.80), (-0.40, 0.40), (-0.30, 0.0)],
        Vector((0.74, side * 0.5, -0.42)), Av, Bv, 0.04, 0.11, 0.5, BLUE_DARK, cen=(-0.12, 0.38))
# barbatana anal pequena (de baixo, atras) para fechar a silhueta
fin([(-0.60, -0.36), (-0.86, -0.58), (-0.98, -0.56), (-0.92, -0.22)], Vector((0, 0, 0)), X, Z, 0.025, 0.07, 0.5,
    BLUE_DARK, cen=(-0.82, -0.36))

# ---------------- juntar, centralizar e escalar ----------------
mesh = MB()
for m in (body, deco, fins):
    mesh.merge(m)
CEN = (BODY_MIN + BODY_MAX) / 2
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
    # imagem do Blender cresce de baixo para cima; glTF inverte V na exportacao (casa com o PNG)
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
    bsdf.inputs["Emission Strength"].default_value = 0.0   # exporta sem emissao; so a previa liga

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
    bg2.inputs[0].default_value = (0.062, 0.105, 0.2, 1.0)   # azul acinzentado da folha de referencia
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
        shot(os.path.join(PREV, "orbit_shark_%s.png" % nm), dv, tgt, 4.6)

    if REF and os.path.exists(REF):
        ref = load_np(REF)
        H = ref.shape[0]
        x0, y0, x1, y1 = REF_CROP
        ref = ref[H - y1:H - y0, x0:x1]
        fp = os.path.join(PREV, "_tmp_cmp_shark.png")
        shot(fp, Vector((0.55, -1, 0.32)), tgt + Vector((0.1, 0, 0.05)), 4.5, x1 - x0, y1 - y0)
        mine = load_np(fp)
        os.remove(fp)
        save_np(np.concatenate([ref, mine], axis=1), os.path.join(PREV, "orbit_shark_comparacao.png"))

print("ORBIT_SHARK_RESULT", {"tris": tris, "dims": dims, "cores": len(PAL), "paleta_px": (PW, PH), "glb": GLB})
