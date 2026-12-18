# Orbit_Cow: vaca blocky fofa (item/pet que orbita o tornado). Low-poly facetado, cor so por paleta UV.
# Referencia: vaca de caixas chanfradas bege, manchas marrom-escuras (octogonos achatados na superficie),
#   chifres laranja (piramides), focinho rosa com narinas, orelhas com interior rosa, rabo fino com tufo,
#   4 pernas retas com cascos escuros, olhos grandes escuros com brilho branco, blush rosa.
# Eixos Blender: frente em +X, +Z para cima, lado que a camera da referencia ve = -Y.
#   1 unidade = 1 stud. Origem 0,0,0 = centro da caixa do corpo. Comprimento final em X = TARGET_LEN.
# Pecas (todas usam Orbit_Cow_Palette.png; origem igual):
#   Orbit_Cow (corpo, cabeca, pernas, manchas, chifres, focinho, orelhas, rabo, blush)
#   Orbit_Cow_Olhos (olhos + brilho; separado para o codigo poder trocar material/piscar)
# Cor: cada triangulo aponta a UV para o centro de um bloco chapado de 8 px da paleta (16 blocos por linha).
#   O "sombreamento" e so a cor do bloco: cor base x luz fixa pela normal da face (degrade por faceta).
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_orbit_cow.py
#   ORBIT_COW_PREVIEW=0 pula renders; ORBIT_COW_REF=<imagem> gera preview/orbit_cow_comparacao.png
#   (recorte da vaca na imagem de referencia de 4 itens: caixa REF_BOX em fracao da imagem).
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Vector, Matrix

DIR = os.path.dirname(os.path.abspath(__file__))
NAME = "Orbit_Cow"
PALETTE = os.path.join(DIR, NAME + "_Palette.png")
GLB = os.path.join(DIR, NAME + ".glb")
PREV = os.path.join(DIR, "preview")
REF = os.environ.get("ORBIT_COW_REF", "")
PREVIEW = os.environ.get("ORBIT_COW_PREVIEW", "1") == "1"
REF_BOX = (690 / 1312, 100 / 1199, 1230 / 1312, 540 / 1199)  # x0, y0, x1, y1 (y de cima para baixo)
TARGET_LEN = 3.5

bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(7)

# ---------------- cores base (sRGB 0-255) ----------------
BEIGE = (238, 208, 172)
SPOT = (92, 54, 62)
PINK = (240, 128, 150)
PINK_D = (190, 76, 102)
HORN = (248, 176, 44)
HOOF = (64, 60, 76)
EYE = (32, 26, 40)
WHITE = (252, 252, 252)
BLUSH = (242, 120, 146)
EAR_IN = (238, 138, 160)

# luz "pintada" na paleta: de cima, um pouco de tras e do lado da camera (-Y)
LIGHT = Vector((0.2, -0.55, 1.0)).normalized()


def shade(col, n, lo=0.74, hi=1.06):
    d = max(0.0, n.dot(LIGHT))
    k = lo + (hi - lo) * d
    k = round(k / 0.04) * 0.04          # poucos degraus = paleta pequena e facetas legiveis
    return tuple(int(min(255, max(0, round(c * k / 3.0) * 3))) for c in col)


class MB:
    def __init__(s):
        s.tris = []   # (p0, p1, p2, base_color, flat)

    def poly(s, pts, col, flat=False):
        pts = [Vector(p) for p in pts]
        for i in range(1, len(pts) - 1):
            s.tris.append((pts[0], pts[i], pts[i + 1], col, flat))


def bevel_box(mb, size, center, col, bev=0.06, rot=None, colfn=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bev > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bev, segments=1,
                        affect="EDGES", profile=0.5)
    M = Matrix.Translation(Vector(center)) @ (rot.to_4x4() if rot else Matrix.Identity(4))
    for f in bm.faces:
        pts = [M @ v.co for v in f.verts]
        c = colfn(f.calc_center_median(), f.normal) if colfn else col
        mb.poly(pts, c)
    bm.free()


def frame(n, u):
    n = Vector(n).normalized()
    u = (Vector(u) - n * Vector(u).dot(n)).normalized()
    return n, u, n.cross(u)


def slab(mb, origin, n, u, pts2d, col, h=0.035, depth=0.03, top_scale=0.86, cap=True):
    """Placa (mancha/olho) sobre uma superficie: anel de baixo enterrado, de cima um pouco menor (chanfro)."""
    n, u, v = frame(n, u)
    o = Vector(origin)
    cx = sum(p[0] for p in pts2d) / len(pts2d)
    cy = sum(p[1] for p in pts2d) / len(pts2d)
    # garante sentido anti-horario visto de +n
    area = sum(pts2d[i][0] * pts2d[(i + 1) % len(pts2d)][1] - pts2d[(i + 1) % len(pts2d)][0] * pts2d[i][1]
               for i in range(len(pts2d)))
    if area < 0:
        pts2d = pts2d[::-1]
    B = [o + u * x + v * y - n * depth for x, y in pts2d]
    T = [o + u * (cx + (x - cx) * top_scale) + v * (cy + (y - cy) * top_scale) + n * h for x, y in pts2d]
    k = len(B)
    for i in range(k):
        j = (i + 1) % k
        mb.poly([B[i], B[j], T[j], T[i]], col)
    if cap:
        mb.poly(T, col)


def blob(rx, ry, k=8, jit=0.12, rot=0.0):
    pts = []
    for i in range(k):
        a = rot + 2 * math.pi * i / k + random.uniform(-0.06, 0.06)
        r = 1 + random.uniform(-jit, jit)
        pts.append((math.cos(a) * rx * r, math.sin(a) * ry * r))
    return pts


def ngon(r, k, ry=None, rot=0.0):
    ry = r if ry is None else ry
    return [(math.cos(rot + 2 * math.pi * i / k) * r, math.sin(rot + 2 * math.pi * i / k) * ry) for i in range(k)]


def cone(mb, base, axis, r0, r1, height, k, col, rot=0.0):
    """Piramide/tronco de k lados (chifre)."""
    a = Vector(axis).normalized()
    u = (Vector((1, 0, 0)) if abs(a.x) < 0.9 else Vector((0, 1, 0)))
    n, u, v = frame(a, u)
    b = Vector(base)
    B = [b + (u * math.cos(rot + 2 * math.pi * i / k) + v * math.sin(rot + 2 * math.pi * i / k)) * r0 for i in range(k)]
    T = [b + a * height + (u * math.cos(rot + 2 * math.pi * i / k) + v * math.sin(rot + 2 * math.pi * i / k)) * r1
         for i in range(k)]
    for i in range(k):
        j = (i + 1) % k
        mb.poly([B[i], B[j], T[j], T[i]], col)
    mb.poly(T, col)


body, eyes = MB(), MB()

# ---------------- corpo ----------------
BL, BW, BH = 1.62, 1.3, 1.36         # caixa do corpo (X, Y, Z), centro na origem
bevel_box(body, (BL, BW, BH), (0, 0, 0), BEIGE, bev=0.08)

# cabeca: grande, na frente, topo quase no nivel do topo do corpo
HL, HW, HH = 0.98, 1.2, 1.12
HC = Vector((BL / 2 + HL / 2 - 0.3, 0, 0.14))
bevel_box(body, (HL, HW, HH), HC, BEIGE, bev=0.08)

# mancha da cabeca: capa escura no topo-frente, metade +Y (passa pela frente e pelo lado +Y)
px0, px1 = HC.x - HL * 0.18, HC.x + HL / 2 + 0.025
py0, py1 = HC.y - HW * 0.05, HC.y + HW / 2 + 0.025
pz0, pz1 = HC.z + HH * 0.1, HC.z + HH / 2 + 0.025
bevel_box(body, (px1 - px0, py1 - py0, pz1 - pz0), ((px0 + px1) / 2, (py0 + py1) / 2, (pz0 + pz1) / 2), SPOT, bev=0.08)

# focinho rosa grande na frente, metade de baixo da cabeca
SL, SW, SH = 0.36, 1.0, 0.6
SC = Vector((HC.x + HL / 2 + SL / 2 - 0.06, 0, HC.z - HH * 0.19))
bevel_box(body, (SL, SW, SH), SC, PINK, bev=0.09)
for s in (-1, 1):  # narinas: retangulos verticais mais escuros
    slab(body, (SC.x + SL / 2, s * 0.2, SC.z - 0.01), (1, 0, 0), (0, 1, 0),
         [(-0.05, -0.09), (0.05, -0.09), (0.05, 0.09), (-0.05, 0.09)], PINK_D, h=0.012, depth=0.02, top_scale=0.75)

# chifres laranja (troncos de piramide de 6 lados, inclinados para fora)
for s in (-1, 1):
    base = Vector((HC.x - HL * 0.1, s * HW * 0.3, HC.z + HH / 2 - 0.03))
    if s > 0:
        base.z += 0.025   # o do lado +Y nasce em cima da mancha
    cone(body, base, (0.04, s * 0.22, 1.0), 0.15, 0.06, 0.34, 6, HORN, rot=0.25)

# orelhas: placas paralelas ao lado da cabeca, saindo para tras no alto; interior rosa virado para fora
for s in (-1, 1):
    ec = Vector((HC.x - HL * 0.5 + 0.02, s * (HW / 2 + 0.17), HC.z + HH * 0.3))
    rot = Matrix.Rotation(math.radians(-s * 45), 3, "Z") @ Matrix.Rotation(math.radians(12), 3, "Y")
    bevel_box(body, (0.54, 0.1, 0.42), ec, BEIGE, bev=0.045, rot=rot)
    n = rot @ Vector((0, s, 0))
    o = ec + n * 0.05 + rot @ Vector((-0.03, 0, -0.01))
    slab(body, o, n, rot @ Vector((1, 0, 0)), ngon(0.19, 6, 0.14), EAR_IN, h=0.012, depth=0.02, top_scale=0.85)

# blush (dos dois lados, abaixo e a frente do olho)
EYE_X, EYE_Z = HC.x + HL * 0.1, HC.z + HH * 0.08
for s in (-1, 1):
    slab(body, (EYE_X + 0.05, s * HW / 2, EYE_Z - 0.3), (0, s, 0), (1, 0, 0), ngon(0.12, 8, 0.085),
         BLUSH, h=0.008, depth=0.02, top_scale=0.85)

# olhos (peca separada): disco escuro grande + brilho branco no alto, para a frente
for s in (-1, 1):
    slab(eyes, (EYE_X, s * HW / 2, EYE_Z), (0, s, 0), (1, 0, 0), ngon(0.18, 10, 0.195, rot=0.3),
         EYE, h=0.03, depth=0.02, top_scale=0.92)
    slab(eyes, (EYE_X + 0.045, s * (HW / 2 + 0.03), EYE_Z + 0.07), (0, s, 0), (1, 0, 0), ngon(0.06, 6, 0.06),
         WHITE, h=0.022, depth=0.02, top_scale=0.85)

# manchas do corpo (octogonos achatados irregulares, saindo da superficie)
TOPZ, SIDEY = BH / 2, BW / 2
random.seed(11)
slab(body, (0.02, -0.1, TOPZ), (0, 0, 1), (1, 0, 0), blob(0.5, 0.38, 8, 0.12, 0.2), SPOT)           # topo, frente
slab(body, (-0.58, 0.35, TOPZ), (0, 0, 1), (1, 0, 0), blob(0.2, 0.18, 7, 0.1), SPOT)                 # topo, tras
slab(body, (-0.3, -SIDEY, 0.0), (0, -1, 0), (1, 0, 0), blob(0.4, 0.37, 8, 0.15, 0.4), SPOT)          # lado grande
slab(body, (0.36, -SIDEY, -0.36), (0, -1, 0), (1, 0, 0), blob(0.14, 0.14, 6, 0.08), SPOT)             # lado pequena
slab(body, (0.0, SIDEY, 0.05), (0, 1, 0), (1, 0, 0), blob(0.4, 0.32, 8, 0.15, 0.1), SPOT)             # lado +Y
slab(body, (-0.56, SIDEY, -0.32), (0, 1, 0), (1, 0, 0), blob(0.16, 0.14, 6, 0.1), SPOT)
slab(body, (-BL / 2, -0.2, 0.08), (-1, 0, 0), (0, 1, 0), blob(0.28, 0.24, 7, 0.12), SPOT)             # traseira

# pernas retas e grossas + cascos escuros
LEG, LEGH, HOOFH = 0.44, 0.56, 0.22
for sx in (-1, 1):
    for sy in (-1, 1):
        lx, ly = sx * (BL / 2 - 0.3), sy * (BW / 2 - 0.29)
        top = -BH / 2 + 0.1
        bot = -BH / 2 - LEGH
        bevel_box(body, (LEG, LEG, top - (bot + HOOFH)), (lx, ly, (top + bot + HOOFH) / 2), BEIGE, bev=0.05)
        bevel_box(body, (LEG + 0.03, LEG + 0.03, HOOFH), (lx, ly, bot + HOOFH / 2), HOOF, bev=0.05)

# rabo: barra para tras saindo do alto da traseira, desce, tufo escuro (um pouco para o lado da camera)
TX, TY = -BL / 2, -0.25
bevel_box(body, (0.36, 0.15, 0.15), (TX - 0.12, TY, BH / 2 - 0.2), BEIGE, bev=0.03)
bevel_box(body, (0.15, 0.15, 0.42), (TX - 0.26, TY, BH / 2 - 0.38), BEIGE, bev=0.03)
bevel_box(body, (0.27, 0.27, 0.32), (TX - 0.26, TY, BH / 2 - 0.7), SPOT, bev=0.05)

# ---------------- escala final (origem = centro do corpo) ----------------
allp = [p for mb in (body, eyes) for t in mb.tris for p in t[:3]]
xmin, xmax = min(p.x for p in allp), max(p.x for p in allp)
SCL = TARGET_LEN / (xmax - xmin)


def finalize(mb):
    out = []
    for p0, p1, p2, col, flat in mb.tris:
        n = (p1 - p0).cross(p2 - p0)
        if n.length < 1e-9:
            continue
        n.normalize()
        c = col if flat or col in (WHITE, EYE) else shade(col, n)
        out.append((p0 * SCL, p1 * SCL, p2 * SCL, c))
    return out


parts = {NAME: finalize(body), NAME + "_Olhos": finalize(eyes)}

# ---------------- paleta: blocos de 8 px, 16 por linha ----------------
PX, COLS = 8, 16
PAL = sorted(set(t[3] for tl in parts.values() for t in tl), key=lambda c: (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2], c))
PIDX = {c: i for i, c in enumerate(PAL)}
ROWS = (len(PAL) + COLS - 1) // COLS
PW, PH = COLS * PX, ROWS * PX


def uv_of(ci):
    return ((ci % COLS * PX + PX * 0.5) / PW, 1.0 - ((ci // COLS) * PX + PX * 0.5) / PH)


img = bpy.data.images.new(NAME + "_Palette", PW, PH, alpha=False)
_px = np.zeros((PH, PW, 4), dtype=np.float32)
_px[..., 3] = 1.0
for ci, c in enumerate(PAL):
    y, x = PH - (ci // COLS) * PX - PX, (ci % COLS) * PX   # linha 0 no topo da imagem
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
    b.inputs["Roughness"].default_value = 0.6
    if "Emission Color" in b.inputs:
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 0.0   # exporta sem emissao; so a previa liga
    return m


MATS = {}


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
    for poly, col in zip(me.polygons, cols):
        uv = uv_of(PIDX[col])
        for li in poly.loop_indices:
            uvl.data[li].uv = uv
    MATS[name] = make_mat(name + "_Mat")
    me.materials.append(MATS[name])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)   # junta vertices (UV continua por face)
    for f in bm.faces:
        f.smooth = False
    bm.to_mesh(me)
    bm.free()
    return ob


objs = [make_obj(n, tl) for n, tl in parts.items()]

# ---------------- checagem e export ----------------
bpy.context.view_layer.update()
tris = {o.name: len(o.data.polygons) for o in objs}
total = sum(tris.values())
allv = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
mn = Vector((min(v.x for v in allv), min(v.y for v in allv), min(v.z for v in allv)))
mx = Vector((max(v.x for v in allv), max(v.y for v in allv), max(v.z for v in allv)))
dims = tuple(round(mx[i] - mn[i], 2) for i in range(3))

bpy.ops.object.select_all(action="DESELECT")
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]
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


def resize_np(a, w, h):
    ys = (np.arange(h) * a.shape[0] / h).astype(int)
    xs = (np.arange(w) * a.shape[1] / w).astype(int)
    return a[ys][:, xs]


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
    scene.render.film_transparent = False
    for m in MATS.values():   # previa: metade emissao (cor da paleta legivel) + luz
        b = m.node_tree.nodes.get("Principled BSDF")
        if "Emission Strength" in b.inputs:
            b.inputs["Emission Strength"].default_value = 0.55
    world = bpy.data.worlds.new("PrevWorld")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    bg.inputs[0].default_value = (0.5, 0.55, 0.65, 1.0)
    bg.inputs[1].default_value = 0.25
    bg2 = nt.nodes.new("ShaderNodeBackground")
    bg2.inputs[0].default_value = (0.062, 0.105, 0.2, 1.0)   # azul da referencia
    lp = nt.nodes.new("ShaderNodeLightPath")
    mixn = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mixn.inputs[0])
    nt.links.new(bg.outputs[0], mixn.inputs[1])
    nt.links.new(bg2.outputs[0], mixn.inputs[2])
    nt.links.new(mixn.outputs[0], nt.nodes.get("World Output").inputs[0])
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

    def shot(path, dv, target, scale, rx=900, ry=800):
        scene.render.resolution_x, scene.render.resolution_y = rx, ry
        cam_d.ortho_scale = scale
        cam.location = target + dv.normalized() * 100
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    tgt = (mn + mx) / 2
    VIEWS = {"frente": Vector((1, 0.0001, 0.05)), "lado": Vector((0, -1, 0.02)),
             "tres_quartos": Vector((0.5, -1, 0.6)), "cima": Vector((0.0001, 0.0001, 1))}
    for vname, dv in VIEWS.items():
        shot(os.path.join(PREV, "orbit_cow_%s.png" % vname), dv, tgt, 4.6)

    if REF and os.path.exists(REF):
        ref = load_np(REF)
        H, W = ref.shape[:2]
        x0, y0, x1, y1 = (int(REF_BOX[0] * W), int(REF_BOX[1] * H), int(REF_BOX[2] * W), int(REF_BOX[3] * H))
        crop = ref[H - y1:H - y0, x0:x1]          # pixels do Blender vem de baixo para cima
        ch, cw = crop.shape[:2]
        fp = os.path.join(PREV, "_tmp_cmp_cow.png")
        shot(fp, Vector((0.5, -1, 0.6)), tgt + Vector((0, 0, -0.05)), 4.3, cw, ch)
        mine = load_np(fp)
        os.remove(fp)
        mine = resize_np(mine, cw, ch)
        save_np(np.concatenate([crop, mine], axis=1), os.path.join(PREV, "orbit_cow_comparacao.png"))

print("ORBIT_COW_RESULT", {"tris": tris, "total": total, "dims": dims, "cores": len(PAL), "paleta_px": (PW, PH),
                           "glb": GLB})
