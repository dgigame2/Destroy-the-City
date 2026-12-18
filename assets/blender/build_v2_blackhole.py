# MiniBlackHole (v2, refeito do zero): esfera low-poly quase preta + anel plano largo (item que orbita o tornado).
# Referencia: imagem de 4 itens, canto de cima a esquerda (planeta escuro com anel violeta).
# Eixos Blender: frente em +X, +Z para cima. 1 unidade = 1 stud. Origem = centro da esfera.
# Pecas (malhas separadas, mesma paleta, colecao "MiniBlackHole"):
#   MiniBlackHole_Sphere (UV sphere 16 segmentos x 8 aneis, flat, reflexos roxo-escuros sutis)
#   MiniBlackHole_Ring   (anel plano, chanfrado; topo #6018E8, laterais/baixo #310889, aro interno #BA44FF)
#   O anel fica PLANO (eixo = +Z) para poder girar em volta do proprio eixo no jogo; a inclinacao da
#   referencia e so da camera (a comparacao usa roll de camera).
# Cor: cada triangulo aponta a UV para o centro de um bloco chapado de 8 px da paleta (16 por linha).
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_v2_blackhole.py
#   V2_PREVIEW=0 pula renders; V2_REF=<imagem de 4 itens> gera preview/v2_blackhole_comparacao.png
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix

DIR = os.path.dirname(os.path.abspath(__file__))
NAME = "MiniBlackHole"
PALETTE = os.path.join(DIR, NAME + "_Palette.png")
GLB = os.path.join(DIR, NAME + ".glb")
FBX = os.path.join(DIR, NAME + ".fbx")
BLEND = os.path.join(DIR, NAME + ".blend")
PREV = os.path.join(DIR, "preview")
PFX = "v2_blackhole"
REF = os.environ.get("V2_REF", "")
PREVIEW = os.environ.get("V2_PREVIEW", "1") == "1"
REF_BOX = (95 / 1312, 165 / 1199, 605 / 1312, 525 / 1199)  # x0, y0, x1, y1 (fracao, y de cima p/ baixo)

# ---------------- medidas (studs) ----------------
R_SPHERE = 1.0                 # esfera: diametro 2.0
R_OUT = 1.8 * R_SPHERE         # anel: diametro externo = 1,8x o da esfera (3.6 studs)
R_IN = 1.12 * R_SPHERE         # furo do anel (folga visivel ate a esfera)
RING_T = 0.2                   # espessura do anel
CH_OUT = 0.05                  # chanfro da borda externa
CH_IN = 0.12                 # chanfro da borda interna (aro brilhante)
RING_SEG = 48
SPH_SEG, SPH_RINGS = 16, 8


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


VIOLET = hexc("#6018E8")       # topo do anel
RING_DK = hexc("#310889")      # laterais e baixo do anel
RIM = hexc("#BA44FF")          # aro interno
# esfera: quase preta com leve tom roxo; degraus por faceta (luz de cima/frente-esquerda)
SPH_TONES = [hexc(c) for c in ("#0D0912", "#15101D", "#1D1628", "#271E35", "#332845", "#433858")]
SPH_REFLECT = [hexc(c) for c in ("#160D26", "#1E1233", "#271741", "#311D52")]   # reflexo roxo do anel
LIGHT = Vector((-0.4, -0.45, 1.0)).normalized()

tris = {"Sphere": [], "Ring": []}


def add_poly(part, pts, col, outward=None):
    pts = [Vector(p) for p in pts]
    if outward is not None:
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if n.dot(Vector(outward)) < 0:
            pts = pts[::-1]
    for i in range(1, len(pts) - 1):
        tris[part].append((pts[0], pts[i], pts[i + 1], col))


# ---------------- esfera ----------------
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=SPH_SEG, v_segments=SPH_RINGS, radius=R_SPHERE)
bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(11.25), 3, "Z"))
for f in bm.faces:
    n = f.normal.copy()
    c = f.calc_center_median()
    if n.dot(c) < 0:
        n = -n
    d = 0.5 + 0.5 * n.dot(LIGHT)
    if -0.75 < n.z < 0.05:      # faixa de baixo do equador: pega reflexo do anel
        col = SPH_REFLECT[min(len(SPH_REFLECT) - 1, int(d * len(SPH_REFLECT)))]
    else:
        col = SPH_TONES[min(len(SPH_TONES) - 1, int(d * len(SPH_TONES)))]
    add_poly("Sphere", [v.co for v in f.verts], col, outward=n)
bm.free()

# ---------------- anel (perfil r,z girado) ----------------
t = RING_T / 2
PROFILE = [  # (r, z), percorrido no sentido em que a normal externa = (-dz, dr)
    (R_IN, -t + CH_IN * 0.6),      # P0 parede interna embaixo
    (R_IN, t - CH_IN * 0.6),       # P1 parede interna em cima
    (R_IN + CH_IN, t),             # P2 fim do chanfro interno (topo)
    (R_OUT - CH_OUT, t),           # P3 topo
    (R_OUT, t - CH_OUT * 0.8),     # P4
    (R_OUT, -t + CH_OUT * 0.8),    # P5
    (R_OUT - CH_OUT, -t),          # P6
    (R_IN + CH_IN, -t),            # P7
]
EDGE_COL = [RIM, RIM, VIOLET, RING_DK, RING_DK, RING_DK, RING_DK, RING_DK]
for i in range(RING_SEG):
    a0 = 2 * math.pi * i / RING_SEG
    a1 = 2 * math.pi * (i + 1) / RING_SEG
    am = (a0 + a1) / 2
    for k in range(len(PROFILE)):
        (r0, z0), (r1, z1) = PROFILE[k], PROFILE[(k + 1) % len(PROFILE)]
        nr, nz = -(z1 - z0), (r1 - r0)
        out = Vector((math.cos(am) * nr, math.sin(am) * nr, nz))
        q = [(math.cos(a0) * r0, math.sin(a0) * r0, z0), (math.cos(a1) * r0, math.sin(a1) * r0, z0),
             (math.cos(a1) * r1, math.sin(a1) * r1, z1), (math.cos(a0) * r1, math.sin(a0) * r1, z1)]
        add_poly("Ring", q, EDGE_COL[k], outward=out)

parts = {NAME + "_" + k: v for k, v in tris.items()}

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
bsdf.inputs["Roughness"].default_value = 0.55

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
    for poly, c in zip(me.polygons, cols):
        uv = uv_of(PIDX[c])
        for li in poly.loop_indices:
            uvl.data[li].uv = uv
    me.materials.append(mat)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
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
    nm = sum(1 for e in bm.edges if not e.is_manifold)
    report[o.name] = {"tris": len(o.data.polygons), "nao_manifold": nm}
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
img.filepath = PALETTE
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

    # material de previa: aro interno com emissao sutil (so na previa; o export ja foi feito)
    pm = mat.copy()
    pm.name = NAME + "_PrevGlow"
    pb = pm.node_tree.nodes.get("Principled BSDF")
    pb.inputs["Emission Strength"].default_value = 0.5
    pm.node_tree.links.new(pm.node_tree.nodes["Image Texture"].outputs["Color"], pb.inputs["Emission Color"])
    ring = bpy.data.objects[NAME + "_Ring"]
    ring.data.materials.append(pm)
    rim_uv = uv_of(PIDX[RIM])
    uvl = ring.data.uv_layers.active
    for poly in ring.data.polygons:
        u = uvl.data[poly.loop_indices[0]].uv
        if abs(u[0] - rim_uv[0]) < 1e-4 and abs(u[1] - rim_uv[1]) < 1e-4:
            poly.material_index = 1
    sb = mat.node_tree.nodes.get("Principled BSDF")
    sb.inputs["Emission Strength"].default_value = 0.12
    mat.use_backface_culling = True   # previa: face invertida aparece como buraco
    pm.use_backface_culling = True
    mat.node_tree.links.new(mat.node_tree.nodes["Image Texture"].outputs["Color"], sb.inputs["Emission Color"])
    sb.inputs["Specular IOR Level"].default_value = 0.6
    sb.inputs["Roughness"].default_value = 0.4

    BG = tuple(srgb_to_lin(c) for c in hexc("#456087")) + (1.0,)
    world = bpy.data.worlds.new("PrevWorld")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    bg.inputs[0].default_value = (0.62, 0.66, 0.78, 1.0)
    bg.inputs[1].default_value = 0.22
    bg2 = nt.nodes.new("ShaderNodeBackground")
    bg2.inputs[0].default_value = BG
    lp = nt.nodes.new("ShaderNodeLightPath")
    mixn = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mixn.inputs[0])
    nt.links.new(bg.outputs[0], mixn.inputs[1])
    nt.links.new(bg2.outputs[0], mixn.inputs[2])
    nt.links.new(mixn.outputs[0], nt.nodes.get("World Output").inputs[0])
    scene.world = world

    def add_light(name, direction, energy, size_deg):
        d = bpy.data.lights.new(name, "SUN")
        d.energy = energy
        d.angle = math.radians(size_deg)
        o = bpy.data.objects.new(name, d)
        o.rotation_euler = Vector(direction).normalized().to_track_quat("Z", "Y").to_euler()
        scene.collection.objects.link(o)

    add_light("Key", (-0.55, -0.5, 1.0), 3.4, 20)     # luz de estudio suave de cima/frente
    add_light("Fill", (1.0, 0.6, 0.4), 0.5, 40)

    cam_d = bpy.data.cameras.new("Cam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shot(path, dv, target, scale, rx=900, ry=800, roll=0.0):
        scene.render.resolution_x, scene.render.resolution_y = rx, ry
        cam_d.ortho_scale = scale
        cam.location = target + Vector(dv).normalized() * 100
        q = (target - cam.location).to_track_quat("-Z", "Y")
        cam.rotation_euler = (q @ Matrix.Rotation(math.radians(roll), 4, "Z").to_quaternion()).to_euler()
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    tgt = (mn + mx) / 2
    VIEWS = {"frente": (1, 0.0001, 0.05), "lado": (0.0001, -1, 0.05), "tras": (-1, 0.0001, 0.05),
             "cima": (0.0001, 0.0001, 1), "tres_quartos": (0.6, -1, 0.65)}
    for vname, dv in VIEWS.items():
        shot(os.path.join(PREV, "%s_%s.png" % (PFX, vname)), dv, tgt, 4.4)

    if REF and os.path.exists(REF):
        ref = load_np(REF)
        H, W = ref.shape[:2]
        x0, y0, x1, y1 = (int(REF_BOX[0] * W), int(REF_BOX[1] * H), int(REF_BOX[2] * W), int(REF_BOX[3] * H))
        crop = ref[H - y1:H - y0, x0:x1]
        ch, cw = crop.shape[:2]
        fp = os.path.join(PREV, "_tmp_cmp_bh.png")
        el = math.radians(27)
        shot(fp, (0.0001, -math.cos(el), math.sin(el)), tgt + Vector((0, 0, -0.1)), 4.1, cw, ch, roll=-9)
        mine = resize_np(load_np(fp), cw, ch)
        os.remove(fp)
        save_np(np.concatenate([crop, mine], axis=1), os.path.join(PREV, PFX + "_comparacao.png"))

print("V2_BLACKHOLE_RESULT", {"pecas": report, "dims": dims, "cores": len(PAL), "paleta_px": (PW, PH)})
