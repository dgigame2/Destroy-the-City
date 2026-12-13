# build_cloud_v4.py - Nuvem de tempestade v4 (do zero, pela referencia do usuario).
# Rodar no Blender (MCP): exec(open(r"...\build_cloud_v4.py").read())
# Metodo: lobos elipsoides em metaball (fundidos numa massa so) -> malha -> decimate
# (facetas low-poly grandes) -> corte da base plana em Z=0 -> escala p/ 32x18x15 ->
# cor por face via UV numa paleta pequena (um cinza-azulado so, com 2 tons vizinhos
# e violeta sutil so embaixo e nas dobras). Raios: malha SEPARADA (Cloud_v4_Bolts.glb),
# tubos finos de 4 lados em zigue-zague, conferidos contra a nuvem (nao entram nela).
# 1 unidade = 1 stud. Origem de ambos = centro da base da nuvem (0,0,0).
#   CLOUD_PREVIEW=0 pula os renders.
import bpy, bmesh, math, os, random
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

DIR = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else \
    r"C:\Users\Pichau\Documents\DisasterEvolution\assets\blender"
GLB = os.path.join(DIR, "Cloud_v4.glb")
GLB_BOLTS = os.path.join(DIR, "Cloud_v4_Bolts.glb")
PALETTE = os.path.join(DIR, "Cloud_v4_Palette.png")
PREV = os.path.join(DIR, "preview")
PREVIEW = os.environ.get("CLOUD_PREVIEW", "1") != "0"

SIZE = Vector((32.0, 18.0, 15.0))   # X largura, Y profundidade, Z altura
RFAC = 1.22                            # raio do campo (lobo visivel ~0.9r, vizinhos fundem)
CUT = 0.6                              # altura do corte da base (base plana continua)
DECIMATE = 0.045                       # ajustado para ficar <= 3000 tris
CREASE_PCT = 0.92                      # top 8% mais concavo = dobra
BOLT_RGB = (236, 228, 255)             # branco com leve lilas

# ---------------- paleta (sRGB 0-255) ----------------
PAL = [
    (64, 68, 103),    # 0 dobra escura
    (69, 73, 110),    # 1
    (74, 78, 117),    # 2 corpo  #4A4E75
    (78, 83, 123),    # 3
    (82, 87, 128),    # 4 ~#50557F
    (78, 72, 132),    # 5 dobra com toque violeta
    (84, 72, 150),    # 6 barriga violeta
    (88, 74, 160),    # 7 base: brilho violeta (#6C4DFF bem misturado)
]
PX = 8
NP = len(PAL)


def uv_of(ci):
    return ((ci + 0.5) / NP, 0.5)


def clamp(v, a, b):
    return a if v < a else b if v > b else v


def smooth(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def srgb2lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


# ---------------- limpar (cena propria) ----------------
scene = bpy.data.scenes.get("CloudV4Scene") or bpy.data.scenes.new("CloudV4Scene")
for o in list(scene.collection.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for coll in (bpy.data.meshes, bpy.data.metaballs, bpy.data.materials, bpy.data.cameras,
             bpy.data.lights, bpy.data.worlds):
    for d in list(coll):
        if d.name.startswith("CloudV4") and d.users == 0:
            coll.remove(d)
bpy.context.window.scene = scene

# ---------------- paleta PNG ----------------
img = bpy.data.images.get("CloudV4Palette") or bpy.data.images.new("CloudV4Palette", NP * PX, PX)
img.scale(NP * PX, PX)
px = []
for y in range(PX):
    for x in range(NP * PX):
        c = PAL[x // PX]
        px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = px
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()

# ---------------- lobos ----------------
# (x, y, z, raio, sx, sy, sz) em studs aproximados (escala final corrige).
# Frente = -Y. Vista de frente: lobo grande alto no topo centro-direita, degraus
# descendo pros lados, fileira baixa e larga na frente, lobos pequenos na base.
LOBES = [
    # topo
    (2.5, 0.5, 9.0, 6.2, 1.10, 1.00, 1.00),    # lobo grande alto (centro-dir)
    (-5.5, 0.5, 7.4, 5.0, 1.10, 1.00, 0.95),   # degrau esq 1
    (-11.5, 0.0, 5.4, 4.0, 1.10, 1.00, 0.92),  # degrau esq 2
    (9.5, 0.0, 6.8, 4.8, 1.10, 1.00, 0.95),    # degrau dir 1
    (14.0, 0.0, 4.6, 3.6, 1.05, 1.00, 0.92),   # degrau dir 2
    (-15.0, 0.0, 3.6, 3.0, 1.0, 1.0, 0.9),     # ponta esq
    # recheio atras da fileira da frente (sem vale fundo entre frente e topo)
    (-2.0, -1.8, 6.6, 4.4, 1.2, 1.0, 0.9),
    (6.5, -1.6, 6.0, 4.0, 1.2, 1.0, 0.9),
    (-9.5, -1.5, 5.2, 3.6, 1.2, 1.0, 0.9),
    # fileira baixa e larga da frente
    (-9.0, -4.6, 3.8, 4.0, 1.12, 0.95, 0.88),
    (-2.0, -5.2, 4.1, 4.2, 1.12, 0.95, 0.88),
    (5.2, -4.9, 3.9, 4.1, 1.12, 0.95, 0.88),
    (11.8, -4.0, 3.4, 3.5, 1.10, 0.95, 0.88),
    # tras (fecha a massa vista de tras/lado)
    (-6.0, 4.6, 4.4, 4.2, 1.30, 0.95, 0.90),
    (3.0, 4.8, 5.2, 4.6, 1.30, 0.95, 0.90),
    (11.0, 4.0, 3.8, 3.6, 1.25, 0.95, 0.90),
    # base: lobos pequenos (ondas da barriga, cortados em Z=0)
    (-12.5, -2.6, 1.5, 2.8, 1.35, 1.1, 0.8),
    (-6.3, -3.4, 1.4, 2.9, 1.35, 1.1, 0.8),
    (-0.2, -3.6, 1.4, 3.0, 1.35, 1.1, 0.8),
    (5.8, -3.4, 1.4, 2.9, 1.35, 1.1, 0.8),
    (11.6, -2.6, 1.5, 2.8, 1.35, 1.1, 0.8),
    (-5.0, 3.0, 1.2, 3.0, 1.4, 1.1, 0.8),
    (5.0, 3.0, 1.2, 3.0, 1.4, 1.1, 0.8),
    # miolo da base (pegada unica embaixo, sem ilhas)
    (-9.5, 0.4, 1.1, 3.0, 1.3, 1.2, 0.75),
    (-3.0, 0.2, 1.0, 3.1, 1.3, 1.2, 0.75),
    (3.2, 0.2, 1.0, 3.1, 1.3, 1.2, 0.75),
    (9.6, 0.4, 1.1, 3.0, 1.3, 1.2, 0.75),
    (0.0, 3.4, 1.1, 2.8, 1.3, 1.1, 0.75),
    (10.5, 3.0, 1.2, 2.7, 1.2, 1.1, 0.75),
    (-10.5, 3.0, 1.2, 2.7, 1.2, 1.1, 0.75),
]

mb = bpy.data.metaballs.new("CloudV4Meta")
mb.resolution = 0.30
mb.render_resolution = 0.30
mb.threshold = 0.6
for (x, y, z, r, sx, sy, sz) in LOBES:
    e = mb.elements.new(type="ELLIPSOID")
    e.co = (x, y, z)
    e.radius = r * RFAC
    e.size_x, e.size_y, e.size_z = sx, sy, sz
    e.stiffness = 2.0
mobj = bpy.data.objects.new("CloudV4MetaObj", mb)
scene.collection.objects.link(mobj)
bpy.context.view_layer.update()

dg = bpy.context.evaluated_depsgraph_get()
me = bpy.data.meshes.new_from_object(mobj.evaluated_get(dg))
me.name = "CloudV4Mesh"
bpy.data.objects.remove(mobj, do_unlink=True)
body = bpy.data.objects.new("CloudV4", me)
scene.collection.objects.link(body)

# ---------------- decimate (facetas grandes) ----------------
for o in scene.objects:
    o.select_set(o == body)
bpy.context.view_layer.objects.active = body
mod = body.modifiers.new("Dec", "DECIMATE")
mod.decimate_type = "COLLAPSE"
mod.ratio = DECIMATE
mod.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier=mod.name)

# ---------------- corte da base em Z=0 + escala ----------------
bm = bmesh.new()
bm.from_mesh(me)
res = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-4,
                             plane_co=(0, 0, CUT), plane_no=(0, 0, 1), clear_inner=True)
cut_edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
cap = bmesh.ops.holes_fill(bm, edges=cut_edges, sides=0)
bmesh.ops.triangulate(bm, faces=cap["faces"], quad_method="BEAUTY", ngon_method="BEAUTY")
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
for v in bm.verts:
    v.co.z -= CUT
    if abs(v.co.z) < 1e-3:
        v.co.z = 0.0
xs = [v.co.x for v in bm.verts]
ys = [v.co.y for v in bm.verts]
zs = [v.co.z for v in bm.verts]
cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
sx = SIZE.x / (max(xs) - min(xs))
sy = SIZE.y / (max(ys) - min(ys))
sz = SIZE.z / max(zs)
for v in bm.verts:
    v.co = Vector(((v.co.x - cx) * sx, (v.co.y - cy) * sy, v.co.z * sz))
# leve ruido nas quinas (so fora da base) p/ facetas irregulares
for v in bm.verts:
    if v.co.z > 0.05:
        n = noise.noise_vector(v.co * 0.35)
        v.co += n * 0.10
        if v.co.z < 0.05:
            v.co.z = 0.05
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])

# ---------------- cor por face ----------------
uvl = bm.loops.layers.uv.new("UVMap")
bm.normal_update()
cv = {}
for v in bm.verts:
    es = v.link_edges
    cv[v] = sum(v.normal.dot((e.other_vert(v).co - v.co).normalized()) for e in es) / max(1, len(es))
for _ in range(2):
    cv = {v: (cv[v] + sum(cv[e.other_vert(v)] for e in v.link_edges)) / (1 + len(v.link_edges)) for v in bm.verts}


CREASE = sorted(cv.values())[int(len(cv) * CREASE_PCT)]


def face_color(c, n, concav):
    if n.z < -0.97 and c.z < 0.02:
        return 7                                   # base plana: brilho violeta
    if c.z < 0.9 and n.z < -0.35:
        return 6                                   # barriga (faixa fina junto da base)
    if c.z < 1.4 and n.z < -0.1:
        return 5                                   # passagem p/ a barriga
    if concav > CREASE and c.z < 9.0:
        return 5 if 1.5 < c.z < 5.0 else 1         # dobra entre lobos
    h = noise.noise(c * 0.45)                      # variacao leve por faceta
    t = 2 + (1 if n.z > 0.55 else 0) - (1 if n.z < -0.1 else 0)
    t += 1 if h > 0.28 else (-1 if h < -0.28 else 0)
    return clamp(t, 1, 4)


hist = [0] * NP
for f in bm.faces:
    ci = face_color(f.calc_center_median(), f.normal, sum(cv[v] for v in f.verts) / len(f.verts))
    hist[ci] += 1
    for l in f.loops:
        l[uvl].uv = uv_of(ci)
bmesh.ops.triangulate(bm, faces=bm.faces[:])
for f in bm.faces:
    f.smooth = False
bm.to_mesh(me)
bm.free()
me.update()

mat = bpy.data.materials.new("CloudV4Mat")
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes["Principled BSDF"]
bsdf.inputs["Roughness"].default_value = 0.9
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = img
tex.interpolation = "Closest"
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
me.materials.append(mat)
bpy.context.view_layer.update()

# ---------------- raios (objeto separado) ----------------
bvh = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())


def clearance(p):
    loc, nrm, _, dist = bvh.find_nearest(p)
    if loc is None:
        return 99.0
    return dist if (p - loc).dot(nrm) > 0 else -dist


def surface_hit(origin_dir, target):
    o = target + origin_dir.normalized() * 60
    loc, nrm, _, _ = bvh.ray_cast(o, -origin_dir.normalized(), 200)
    return loc, nrm


def zigzag(rng, p0, nrm, d, length, segs, amp_deg):
    d = d.normalized()
    perp = d.cross(Vector((0, 1, 0)))
    if perp.length < 0.2:
        perp = d.cross(Vector((1, 0, 0)))
    perp = (perp + d.cross(perp) * rng.uniform(-0.6, 0.6)).normalized()   # um pouco de profundidade
    pts = [p0.copy()]
    cur = p0.copy()
    sign = rng.choice((-1, 1))
    seg_l = length / segs
    for i in range(segs):
        if i == 0:
            sd = (nrm * 0.9 + d).normalized()
            L = seg_l * rng.uniform(0.55, 0.8)
        else:
            a = math.radians(rng.uniform(amp_deg * 0.45, amp_deg)) * sign
            if rng.random() < 0.8:
                sign = -sign
            sd = (d * math.cos(a) + perp * math.sin(a)).normalized()
            sd += Vector((rng.uniform(-.12, .12), rng.uniform(-.12, .12), rng.uniform(-.12, .12)))
            sd.normalize()
            L = seg_l * rng.uniform(0.75, 1.3)
        cur = cur + sd * L
        pts.append(cur.copy())
    return pts, perp


def valid(pts, skip=0.7):
    walked = 0.0
    for a, b in zip(pts, pts[1:]):
        n = max(2, int((b - a).length / 0.25))
        for k in range(1, n + 1):
            p = a.lerp(b, k / n)
            if walked + (b - a).length * k / n < skip:
                continue
            if clearance(p) < 0.35:
                return False
        walked += (b - a).length
    return True


bolt_v, bolt_f = [], []
SIDES = 4


def tube(pts, r0, r1):
    n = len(pts)
    base = len(bolt_v)
    prev_u = None
    for i in range(n - 1):
        if i == 0:
            t = (pts[1] - pts[0]).normalized()
        else:
            t = ((pts[i] - pts[i - 1]).normalized() + (pts[i + 1] - pts[i]).normalized()).normalized()
        u = prev_u - t * prev_u.dot(t) if prev_u is not None else t.cross(Vector((0.3, 1, 0.2)))
        u.normalize()
        w = t.cross(u)
        prev_u = u
        r = r0 + (r1 - r0) * (i / (n - 1))
        for s in range(SIDES):
            a = 2 * math.pi * s / SIDES
            bolt_v.append(pts[i] + (u * math.cos(a) + w * math.sin(a)) * r)
    tip = len(bolt_v)
    bolt_v.append(pts[-1].copy())
    for i in range(n - 2):
        a0, b0 = base + i * SIDES, base + (i + 1) * SIDES
        for s in range(SIDES):
            s2 = (s + 1) % SIDES
            bolt_f.append((a0 + s, a0 + s2, b0 + s2))
            bolt_f.append((a0 + s, b0 + s2, b0 + s))
    last = base + (n - 2) * SIDES
    for s in range(SIDES):
        bolt_f.append((last + s, last + (s + 1) % SIDES, tip))
    bolt_f.append((base + 0, base + 2, base + 1))       # tampa da raiz
    bolt_f.append((base + 0, base + 3, base + 2))


# (direcao de onde o raio sai, alvo p/ achar a pele, direcao do raio, comprimento, segs, seed)
BOLTS = [
    (Vector((-1, -0.15, 0.1)), Vector((0, 0, 5.5)), Vector((-0.75, -0.1, -0.65)), 8.0, 4, 1),   # lado esq
    (Vector((1, -0.15, 0.2)), Vector((0, 0, 6.5)), Vector((0.7, -0.1, -0.7)), 8.5, 5, 2),      # lado dir
    (Vector((0.05, -1, 0.05)), Vector((0.9, 0, 4.6)), Vector((0.1, -0.55, -0.85)), 7.0, 4, 3),  # frente meio
    (Vector((-0.35, -0.3, -1)), Vector((-11.5, -2.0, 0.0)), Vector((-0.45, -0.25, -1)), 6.5, 4, 4),  # baixo esq
    (Vector((0.3, -0.3, -1)), Vector((11.0, -2.0, 0.0)), Vector((0.45, -0.2, -1)), 7.0, 5, 5),   # baixo dir
    (Vector((0.05, -0.55, -1)), Vector((-3.5, -5.5, 0.0)), Vector((-0.15, -0.35, -1)), 5.5, 3, 6),  # baixo frente
]
bolt_info = []
for (odir, tgt, d, L, segs, seed) in BOLTS:
    loc, nrm = surface_hit(odir, tgt)
    if loc is None:
        bolt_info.append("miss")
        continue
    ok = None
    for tries in range(120):
        rng = random.Random(seed * 1000 + tries)
        p0 = loc - nrm * 0.12
        pts, perp = zigzag(rng, p0, nrm, d, L, segs, 42)
        if not valid(pts):
            continue
        branches = []
        if rng.random() < 0.6:
            k = rng.randint(1, segs - 2) if segs > 2 else 1
            bd = (pts[k + 1] - pts[k]).normalized()
            side = perp * rng.choice((-1, 1))
            bdir = (bd + side * 0.9).normalized()
            bp, _ = zigzag(rng, pts[k], bdir, bdir, L * 0.3, 2, 30)
            if valid(bp, skip=0.0):
                branches.append(bp)
        ok = (pts, branches, tries)
        break
    if ok is None:
        bolt_info.append("fail")
        continue
    pts, branches, tries = ok
    tube(pts, 0.20, 0.05)
    for bp in branches:
        tube(bp, 0.11, 0.03)
    bolt_info.append(len(branches))

bme = bpy.data.meshes.new("CloudV4BoltsMesh")
bme.from_pydata([tuple(v) for v in bolt_v], [], bolt_f)
bme.validate()
for p in bme.polygons:
    p.use_smooth = False
bolts = bpy.data.objects.new("CloudV4Bolts", bme)
scene.collection.objects.link(bolts)
bmat = bpy.data.materials.new("CloudV4BoltMat")
bmat.use_nodes = True
bb = bmat.node_tree.nodes["Principled BSDF"]
lin = tuple(srgb2lin(c) for c in BOLT_RGB) + (1.0,)
bb.inputs["Base Color"].default_value = lin
bb.inputs["Emission Color"].default_value = lin
bb.inputs["Emission Strength"].default_value = 4.0
bme.materials.append(bmat)
bpy.context.view_layer.update()

# ---------------- export ----------------
for obj, path in ((body, GLB), (bolts, GLB_BOLTS)):
    for o in scene.objects:
        o.select_set(o == obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              use_active_scene=True, export_yup=True, export_apply=True)

# ---------------- previas ----------------
if PREVIEW:
    os.makedirs(PREV, exist_ok=True)
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 1000, 760
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("CloudV4World")
    world.use_nodes = True
    wn = world.node_tree
    bg = wn.nodes.get("Background")
    bg.inputs[0].default_value = (0.30, 0.32, 0.45, 1.0)
    bg.inputs[1].default_value = 0.9
    bg2 = wn.nodes.new("ShaderNodeBackground")
    bg2.inputs[0].default_value = (0.004, 0.014, 0.05, 1.0)
    lp = wn.nodes.new("ShaderNodeLightPath")
    mix = wn.nodes.new("ShaderNodeMixShader")
    wn.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    wn.links.new(bg.outputs[0], mix.inputs[1])
    wn.links.new(bg2.outputs[0], mix.inputs[2])
    wn.links.new(mix.outputs[0], wn.nodes["World Output"].inputs[0])
    scene.world = world
    sun_d = bpy.data.lights.new("CloudV4Sun", "SUN")
    sun_d.energy = 1.4
    sun_d.angle = math.radians(10)
    sun = bpy.data.objects.new("CloudV4Sun", sun_d)
    sun.rotation_euler = (math.radians(35), math.radians(15), math.radians(-30))
    scene.collection.objects.link(sun)
    cam_d = bpy.data.cameras.new("CloudV4Cam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("CloudV4Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 3.5))
    VIEWS = {"frente": Vector((0, -1, 0.12)), "lado": Vector((1, 0, 0.12)),
             "baixo": Vector((0.15, -0.35, -1)), "tres_quartos": Vector((0.75, -0.85, 0.5))}
    for name, dv in VIEWS.items():
        cam_d.ortho_scale = 44.0
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, "nuvem_v4_%s.png" % name)
        bpy.ops.render.render(write_still=True)

result = {"tris_cloud": len(me.polygons), "tris_bolts": len(bme.polygons),
          "dims_cloud": tuple(round(d, 2) for d in body.dimensions),
          "zmin": round(min(v.co.z for v in me.vertices), 3),
          "hist": hist, "bolts": bolt_info}
print(result)
