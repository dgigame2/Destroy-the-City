# Orbit_Planet: planeta escuro facetado com anel roxo (item/pet que orbita o tornado). Cor so por paleta UV.
# Referencia: esfera roxo-preta low-poly (facetas grandes em degrade, mais clara em cima) + anel plano largo
#   roxo, com faixa interna mais clara, bordas chanfradas, levemente inclinado.
# Eixos Blender: "frente" em +X, +Z para cima. 1 unidade = 1 stud. Origem 0,0,0 = centro da esfera.
#   Diametro do anel ~ RING_OUT * 2 (~3,5 studs).
# Pecas (as duas usam Orbit_Planet_Palette.png; mesma origem):
#   Orbit_Planet (esfera), Orbit_Planet_Anel (anel; separado para o codigo poder girar/por Neon)
# Cor: cada triangulo aponta a UV para o centro de um bloco chapado de 8 px da paleta (16 blocos por linha).
#   O "sombreamento" e so a cor do bloco: cor base x luz fixa pela normal da faceta (degrade por faceta).
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_orbit_planet.py
#   ORBIT_PLANET_PREVIEW=0 pula renders; ORBIT_PLANET_REF=<imagem> gera preview/orbit_planet_comparacao.png
#   (recorte do planeta na imagem de referencia de 4 itens: caixa REF_BOX em fracao da imagem).
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Vector, Matrix

DIR = os.path.dirname(os.path.abspath(__file__))
NAME = "Orbit_Planet"
PALETTE = os.path.join(DIR, NAME + "_Palette.png")
GLB = os.path.join(DIR, NAME + ".glb")
PREV = os.path.join(DIR, "preview")
REF = os.environ.get("ORBIT_PLANET_REF", "")
PREVIEW = os.environ.get("ORBIT_PLANET_PREVIEW", "1") == "1"
REF_BOX = (100 / 1312, 170 / 1199, 600 / 1312, 500 / 1199)  # x0, y0, x1, y1 (y de cima para baixo)

bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(5)

# ---------------- medidas ----------------
R = 0.9                 # raio da esfera
SEG, RINGS = 10, 7       # facetas da esfera
JIT = 0.025              # irregularidade (fracao do raio)
RING_IN, RING_MID, RING_OUT = 1.16, 1.38, 1.76   # furo, fim da faixa clara, borda de fora
RING_T, RING_C = 0.16, 0.04                     # espessura e chanfro do anel
RING_N = 32                                      # segmentos do anel
RING_Z = -0.2                                    # anel um pouco abaixo do equador
RING_TILT_Y, RING_TILT_X = -15.0, 6.0            # inclinacao (graus)

# ---------------- cores base (sRGB 0-255) ----------------
PLANET = (58, 50, 74)
TOP_OUT = (92, 28, 214)
TOP_IN = (150, 50, 236)
EDGE_HI = (122, 54, 232)
SIDE = (76, 24, 186)
BOT = (50, 16, 120)
IN_SIDE = (112, 36, 214)

# luz "pintada" na paleta: de cima, um pouco de tras e do lado da camera (-Y)
LIGHT = Vector((-0.25, -0.5, 1.0)).normalized()


def shade(col, n, lo, hi, step=0.05):
    d = max(0.0, n.dot(LIGHT))
    k = lo + (hi - lo) * d
    k = round(k / step) * step
    return tuple(int(min(255, max(0, round(c * k / 3.0) * 3))) for c in col)


class MB:
    def __init__(s, lo, hi):
        s.tris = []   # (p0, p1, p2, base_color, normal_da_faceta)
        s.lo, s.hi = lo, hi

    def poly(s, pts, col):
        pts = [Vector(p) for p in pts]
        n = Vector((0, 0, 0))   # normal de Newell: a faceta inteira (quad) tem uma cor so
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
        n = n.normalized() if n.length > 1e-12 else Vector((0, 0, 1))
        for i in range(1, len(pts) - 1):
            s.tris.append((pts[0], pts[i], pts[i + 1], col, n))


planet, ring = MB(0.5, 1.5), MB(0.8, 1.1)

# ---------------- esfera facetada (UV esfera irregular) ----------------
rows = []
for i in range(1, RINGS):
    th = math.pi * i / RINGS
    row = []
    for j in range(SEG):
        ph = 2 * math.pi * j / SEG
        r = R * (1 + random.uniform(-JIT, JIT))
        row.append(Vector((math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th))) * r)
    rows.append(row)
top = Vector((0, 0, R * (1 + random.uniform(-JIT, JIT))))
bot = Vector((0, 0, -R * (1 + random.uniform(-JIT, JIT))))
for j in range(SEG):
    k = (j + 1) % SEG
    planet.poly([top, rows[0][j], rows[0][k]], PLANET)
    planet.poly([bot, rows[-1][k], rows[-1][j]], PLANET)
for i in range(len(rows) - 1):   # facetas de 4 lados (uma cor por quad, mesmo com os 4 pontos fora do plano)
    a, b = rows[i], rows[i + 1]
    for j in range(SEG):
        k = (j + 1) % SEG
        planet.poly([a[j], b[j], b[k], a[k]], PLANET)

# ---------------- anel (perfil chanfrado revolvido) ----------------
Ri, Rm, Ro, T, c = RING_IN, RING_MID, RING_OUT, RING_T, RING_C
PROF = [(Ri + c, -T / 2), (Ro - c, -T / 2), (Ro, -T / 2 + c), (Ro, T / 2 - c), (Ro - c, T / 2),
        (Rm, T / 2), (Ri + c, T / 2), (Ri, T / 2 - c), (Ri, -T / 2 + c)]
PCOL = [BOT, SIDE, SIDE, EDGE_HI, TOP_OUT, TOP_IN, EDGE_HI, IN_SIDE, IN_SIDE]
RM = Matrix.Translation((0, 0, RING_Z)) @ (Matrix.Rotation(math.radians(RING_TILT_X), 4, "X")
                                          @ Matrix.Rotation(math.radians(RING_TILT_Y), 4, "Y"))


def rp(k, j):
    a = 2 * math.pi * j / RING_N
    r, z = PROF[k % len(PROF)]
    return RM @ Vector((r * math.cos(a), r * math.sin(a), z))


for j in range(RING_N):
    for k in range(len(PROF)):
        ring.poly([rp(k, j), rp(k, j + 1), rp(k + 1, j + 1), rp(k + 1, j)], PCOL[k])

# ---------------- finaliza (origem = centro da esfera, sem escala extra: medidas ja em studs) ----------------


def finalize(mb):
    out = []
    for p0, p1, p2, col, n in mb.tris:
        if (p1 - p0).cross(p2 - p0).length < 1e-9:
            continue
        out.append((p0, p1, p2, shade(col, n, mb.lo, mb.hi)))
    return out


parts = {NAME: finalize(planet), NAME + "_Anel": finalize(ring)}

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
             "tres_quartos": Vector((0.25, -1, 0.42)), "cima": Vector((0.0001, 0.0001, 1))}
    for vname, dv in VIEWS.items():
        shot(os.path.join(PREV, "orbit_planet_%s.png" % vname), dv, tgt, 4.6)

    if REF and os.path.exists(REF):
        ref = load_np(REF)
        H, W = ref.shape[:2]
        x0, y0, x1, y1 = (int(REF_BOX[0] * W), int(REF_BOX[1] * H), int(REF_BOX[2] * W), int(REF_BOX[3] * H))
        crop = ref[H - y1:H - y0, x0:x1]          # pixels do Blender vem de baixo para cima
        ch, cw = crop.shape[:2]
        fp = os.path.join(PREV, "_tmp_cmp_planet.png")
        shot(fp, Vector((0.25, -1, 0.42)), tgt + Vector((0, 0, -0.05)), 3.95, cw, ch)
        mine = load_np(fp)
        os.remove(fp)
        mine = resize_np(mine, cw, ch)
        save_np(np.concatenate([crop, mine], axis=1), os.path.join(PREV, "orbit_planet_comparacao.png"))

print("ORBIT_PLANET_RESULT", {"tris": tris, "total": total, "dims": dims, "cores": len(PAL), "paleta_px": (PW, PH),
                           "glb": GLB})
