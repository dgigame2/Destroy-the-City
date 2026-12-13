# build_cloud_v3.py - Nuvem de tempestade v3 (lobos mais fundidos, mais alta) (raio do tornado nivel 12).
# Rodar no Blender (MCP): exec(open(r"...\build_cloud_v3.py").read())
# Metodo: metaballs (bolas FUNDIDAS numa massa so) -> malha -> decimate (facetas low-poly)
# -> corte da base em Z=0 -> cor por face via UV numa paleta de 16 cores chapadas
# (gradiente violeta embaixo / cinza-azul no miolo / azul claro no topo e contorno, com
# ruido leve e escurecimento nas dobras) -> raios finos em zigue-zague no mesmo mesh.
# 1 unidade = 1 stud. Saida: Cloud_v3.glb, Cloud_v3_Palette.png, preview/nuvem_v3_*.png
#   CLOUD_PREVIEW=0 pula os renders.
import bpy, bmesh, math, os, random
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

DIR = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else \
    r"C:\Users\Pichau\Documents\DisasterEvolution\assets\blender"
GLB = os.path.join(DIR, "Cloud_v3.glb")
PALETTE = os.path.join(DIR, "Cloud_v3_Palette.png")
PREV = os.path.join(DIR, "preview")
PREVIEW = os.environ.get("CLOUD_PREVIEW", "1") != "0"
random.seed(12)

WIDTH = 30.0          # largura final (X)
HEIGHT = 16.0      # altura final (Z)
TARGET_TRIS = 2400  # tris da massa (raios somam por cima)

# ---------------- paleta (sRGB 0-255), rampa unica violeta -> cinza-azul -> azul claro ----------------
PAL = [
    (152, 96, 255),   # 0 violeta brilhante (base)
    (132, 84, 236),   # 1
    (114, 76, 208),   # 2
    (98, 74, 176),    # 3
    (88, 78, 146),    # 4 cinza-violeta (passagem base -> corpo, sem faixa escura)
    (52, 55, 86),     # 5 cinza-azul mais escuro (dobras)
    (60, 64, 94),     # 6
    (69, 74, 104),    # 7
    (79, 85, 115),    # 8 miolo
    (90, 97, 128),    # 9
    (102, 111, 143),  # 10
    (116, 128, 162),  # 11
    (132, 150, 188),  # 12 topo claro azulado
    (150, 176, 220),  # 13
    (170, 204, 250),  # 14 rim azul claro
    (236, 238, 255),  # 15 raio branco
]
PX = 8
NP = len(PAL)
BOLT_WHITE, BOLT_VIOLET = 15, 14   # 2a cor do prisma = azul bem claro


def uv_of(ci):
    return ((ci + 0.5) / NP, 0.5)


def clamp(v, a, b):
    return a if v < a else b if v > b else v


def smooth(e0, e1, x):
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ---------------- limpar (cena propria, nao mexe em outras) ----------------
scene = bpy.data.scenes.get("CloudV3Scene") or bpy.data.scenes.new("CloudV3Scene")
for o in list(scene.collection.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for coll in (bpy.data.meshes, bpy.data.metaballs, bpy.data.materials, bpy.data.cameras,
             bpy.data.lights, bpy.data.images, bpy.data.worlds):
    for d in list(coll):
        if d.name.startswith("CloudV3") and d.users == 0:
            coll.remove(d)
bpy.context.window.scene = scene

# ---------------- paleta PNG ----------------
img = bpy.data.images.get("CloudV3Palette") or bpy.data.images.new("CloudV3Palette", NP * PX, PX)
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

# ---------------- metaballs: bolas que se fundem ----------------
# (x, y, z, raio, sx, sz). X = largura, Y = profundidade (frente = -Y), Z = altura.
# Medido na referencia (vista de frente, 30 studs de largura, z a partir da barriga).
# sx/sz: lobo eliptico (mais largo que alto = nuvem de desenho).
BALLS = [
    # topo: bolha principal + bolha de cima a esquerda + ombro direito
    (0.85, 0.6, 13.3, 4.85, 1.0, 1.0),
    (-5.0, 0.4, 12.2, 3.1, 1.05, 0.95),
    (6.6, 0.6, 11.2, 2.8, 1.05, 0.95),
    (0.6, 1.4, 9.6, 3.8, 1.3, 0.9),       # tapa o vao do miolo (por tras da fileira da frente)
    # lados (anel do meio)
    (-9.5, 0.0, 9.6, 2.9, 1.05, 0.95), (-11.6, -0.4, 7.2, 3.1, 1.05, 1.0),
    (9.6, 0.2, 7.8, 2.9, 1.05, 0.95), (11.8, -0.2, 6.2, 3.0, 1.05, 1.0),
    # fileira da frente (cobre a metade de baixo das bolhas do topo)
    (-1.4, -3.2, 6.3, 3.7, 1.6, 1.0), (4.6, -2.8, 5.4, 2.7, 1.2, 0.95),
    (-5.2, -0.4, 7.6, 3.0, 1.1, 1.0), (5.4, -0.4, 6.8, 3.0, 1.1, 1.0),   # enchem as cavernas (-10.4, -2.4, 5.6, 2.8, 1.1, 0.95), (10.2, -2.4, 5.0, 3.0, 1.45, 0.95),
    # fileira de baixo (barriga, achatada)
    (-4.5, -1.8, 2.6, 2.4, 1.5, 0.95), (0.6, -2.0, 2.2, 2.5, 1.5, 0.9), (6.0, -1.6, 2.6, 2.4, 1.45, 0.9),
    # tras (enche a nuvem para ser vista de todos os lados)
    (-5.5, 3.6, 9.2, 3.4, 1.2, 0.95), (5.2, 3.6, 9.0, 3.4, 1.2, 0.95), (-0.4, 4.0, 5.2, 3.6, 1.7, 0.9),
    (-10.6, 2.8, 5.4, 2.6, 1.05, 0.95), (10.8, 2.8, 5.0, 2.6, 1.05, 0.95),
    (-3.0, 1.6, 2.0, 2.2, 2.0, 0.8), (4.0, 1.6, 2.0, 2.2, 1.9, 0.8),
]

R_MUL = 1.38     # raio do metaball vs raio visivel medido na ref
STIFF = 3.6      # menor = bolas mais fundidas (2.0 derrete demais, 3.2+ vira pedras)
mb = bpy.data.metaballs.new("CloudV3Meta")
mb.resolution = 0.32
mb.render_resolution = 0.32
mb.threshold = 0.6
for (x, y, z, r, sx, sz) in BALLS:
    e = mb.elements.new()
    e.co = (x, y, z)
    e.type = "ELLIPSOID"
    e.size_x, e.size_y, e.size_z = sx, 1.0, sz
    e.radius = r * R_MUL
    e.stiffness = STIFF
mobj = bpy.data.objects.new("CloudV3Meta", mb)
scene.collection.objects.link(mobj)
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
me = bpy.data.meshes.new_from_object(mobj.evaluated_get(dg))
me.name = "CloudV3Mesh"
bpy.data.objects.remove(mobj, do_unlink=True)
bpy.data.metaballs.remove(mb)

body = bpy.data.objects.new("CloudV3", me)
scene.collection.objects.link(body)

# ---------------- normalizar escala, cortar base ----------------
bm = bmesh.new()
bm.from_mesh(me)
xs = [v.co.x for v in bm.verts]
sc = WIDTH / (max(xs) - min(xs))
cx = (max(xs) + min(xs)) / 2
ys = [v.co.y for v in bm.verts]
cy = (max(ys) + min(ys)) / 2
for v in bm.verts:
    v.co = Vector(((v.co.x - cx) * sc, (v.co.y - cy) * sc, v.co.z * sc))
zmin0 = min(v.co.z for v in bm.verts)
ZCUT = zmin0 + 0.5   # fatia fina da barriga vira a base plana
BELLY = 0.8
ZB = 2.2   # abaixo disso a barriga e achatada (lobos dobram para baixo em vez de parede)
for v in bm.verts:
    v.co.z -= ZCUT
    if v.co.z < ZB:
        v.co.z = ZB - (ZB - v.co.z) * BELLY
zlow = min(v.co.z for v in bm.verts) + 0.4   # corte da base plana
Z_STRETCH = HEIGHT / (max(v.co.z for v in bm.verts) - zlow)
for v in bm.verts:
    v.co.z = (v.co.z - zlow) * Z_STRETCH
bm.to_mesh(me)
bm.free()

# decimate (collapse) -> facetas irregulares low-poly
dec = body.modifiers.new("dec", "DECIMATE")
dec.decimate_type = "COLLAPSE"
dec.ratio = min(1.0, TARGET_TRIS / max(1, sum(len(p.vertices) - 2 for p in me.polygons)))
for o in scene.objects:
    o.select_set(o == body)
bpy.context.view_layer.objects.active = body
bpy.ops.object.modifier_apply(modifier="dec")

bm = bmesh.new()
bm.from_mesh(me)
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
bm.edges.ensure_lookup_table()
open_edges = [e for e in bm.edges if e.is_boundary]
if open_edges:
    bmesh.ops.holes_fill(bm, edges=open_edges, sides=0)
for v in bm.verts:
    if abs(v.co.z) < 1e-4:
        v.co.z = 0.0
bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
# base: beautify para nao ficar leque de triangulos finos
base_faces = [f for f in bm.faces if all(abs(v.co.z) < 1e-4 for v in f.verts)]
bmesh.ops.beautify_fill(bm, faces=base_faces, edges=list({e for f in base_faces for e in f.edges}))
bm.to_mesh(me)
bm.free()

# ---------------- cor por face ----------------
H = max(v.co.z for v in me.vertices)
def xform_z(z):
    z = z * sc - ZCUT
    if z < ZB:
        z = ZB - (ZB - z) * BELLY
    return (z - zlow) * Z_STRETCH


balls_s = [(Vector(((x - cx) * sc, (y - cy) * sc, xform_z(z))), r * sc) for (x, y, z, r, _sx, _sz) in BALLS]


def lobe_dir(c):
    # bola cuja "pele" esta mais perto do ponto -> direcao para fora daquele lobo
    best, bd = None, 1e9
    for (p, r) in balls_s:
        d = abs((c - p).length - r * 1.2)
        if d < bd:
            bd, best = d, p
    return (c - best).normalized()


def face_color(c, n, concav=0.0):
    h = clamp(c.z / H, 0, 1)
    nz = noise.noise(c * 0.22) * 0.5 + noise.noise(c * 0.6 + Vector((7, 3, 1))) * 0.25
    up = max(0.0, n.z)
    down = max(0.0, -n.z)
    # contorno: tudo que olha para cima/para fora na metade de cima fica azul claro
    rad = Vector((c.x / (WIDTH * 0.5), c.y / 9.0, 0))
    ro = clamp(rad.length, 0, 1.3)
    radial = Vector((c.x, c.y * 1.6, 0)).normalized() if rad.length > 1e-3 else Vector((0, 0, 1))
    side_out = max(0.0, n.dot(radial))
    rim = smooth(0.50, 0.92, up) * (0.35 + 0.65 * smooth(0.30, 0.85, h))
    rim = max(rim, min(1.0, side_out * smooth(0.5, 0.95, ro) * smooth(0.05, 0.30, h) * 1.3))
    # dobra entre lobos (oclusao barata)
    ao = clamp(n.dot(lobe_dir(c)), -1, 1)
    crease = max(smooth(0.85, 0.25, ao) * 0.5, smooth(0.01, 0.12, concav))
    # base violeta: altura baixa + face virada para baixo
    # transicao larga + ruido -> passa pelos tons intermediarios (sem faixa serrilhada)
    zt = c.z + noise.noise(c * 0.35 + Vector((3, 9, 2))) * 1.0
    viol = clamp(smooth(3.2, 0.3, zt) * (0.35 + 0.65 * smooth(-0.2, 0.7, down)) + down * 0.3, 0, 1)
    s = 0.40 + 0.10 * h + 0.62 * rim - 0.20 * crease + nz * 0.06
    # base: rampa violeta propria 0..4 (4 = cinza-violeta encosta no corpo)
    if viol >= 0.25:
        return clamp(int(round((1 - viol) / 0.75 * 4)), 0, 4)
    # corpo: s 0..1 -> indice 5 (dobra) .. 14 (contorno azul claro)
    return clamp(5 + int(round(clamp(s, 0, 1) * 9)), 5, 14)


# ---------------- raios em zigue-zague ----------------
bvh = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])


def surf(dirv, z):
    # ponto na superficie da nuvem, a partir de fora na direcao horizontal dirv, altura z
    o = Vector((dirv.x * 40, dirv.y * 40, z))
    hit = bvh.ray_cast(o, (Vector((0, 0, z)) - o).normalized())
    if hit[0] is None:
        return None, None
    return hit[0], hit[1]


bolt_verts, bolt_faces, bolt_cols = [], [], []


def add_bolt(pts, w0, w1, col, col2):
    # prisma triangular afinando ate ponta; normal livre (zigue-zague no espaco)
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        t = i / (n - 1)
        w = w0 + (w1 - w0) * t
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = d.cross(Vector((0.3, 0.2, 1)).normalized())
        if a.length < 1e-3:
            a = d.cross(Vector((1, 0, 0)))
        a.normalize()
        b = d.cross(a).normalized()
        if i == n - 1:   # ponta: um vertice so (malha fechada)
            tip = len(bolt_verts)
            bolt_verts.append(p.copy())
            rings.append([tip, tip, tip])
            continue
        ring = []
        for k in range(3):
            ang = k * 2 * math.pi / 3
            ring.append(len(bolt_verts))
            bolt_verts.append(p + (a * math.cos(ang) + b * math.sin(ang)) * w)
        rings.append(ring)
    # tampa inicial
    bolt_faces.append((rings[0][0], rings[0][2], rings[0][1]))
    bolt_cols.append(col)
    for i in range(n - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(3):
            k2 = (k + 1) % 3
            cc = col if k != 2 else col2
            if i < n - 2:
                bolt_faces.append((r0[k], r0[k2], r1[k2]))
                bolt_cols.append(cc)
                bolt_faces.append((r0[k], r1[k2], r1[k]))
                bolt_cols.append(cc)
            else:
                bolt_faces.append((r0[k], r0[k2], r1[0]))
                bolt_cols.append(cc)


def zigzag(p0, dirv, length, segs, amp, side):
    pts = [p0]
    p = p0.copy()
    dirv = dirv.normalized()
    side = side.normalized()
    for i in range(segs):
        step = dirv * (length / segs) * random.uniform(0.75, 1.25)
        flip = 1 if i % 2 == 0 else -1
        p = p + step + side * amp * flip * random.uniform(0.6, 1.3)
        pts.append(p.copy())
    return pts


def bolt_from_surface(ang_deg, z, down, out, length, segs, amp, w=0.22, branch=True):
    a = math.radians(ang_deg)
    dv = Vector((math.cos(a), math.sin(a), 0))
    p, nrm = surf(dv, z)
    if p is None:
        return
    p = p + nrm * 0.15
    dirv = dv * out + Vector((0, 0, -down))
    side = dirv.cross(Vector((0, 0, 1))) if abs(dirv.z) < 0.95 else Vector((1, 0, 0))
    side = (side + Vector((0, 0, 0.6))).normalized()
    pts = zigzag(p, dirv, length, segs, amp, side)
    for q in pts:
        q.z = max(q.z, 0.25)
    add_bolt(pts, w, 0.04, BOLT_WHITE, BOLT_VIOLET)
    if branch and len(pts) > 3:
        k = len(pts) // 2
        bp = zigzag(pts[k], dirv + side * 0.9, length * 0.4, 3, amp * 0.6, side)
        for q in bp:
            q.z = max(q.z, 0.25)
        add_bolt(bp, w * 0.6, 0.03, BOLT_WHITE, BOLT_VIOLET)


def bolt_on_surface(ang0, ang1, z0, z1, segs, w=0.16):
    # raio "rachadura" que corre por cima da pele da nuvem
    # zigue-zague no plano tangente (perpendicular ao caminho), projetado de volta na pele
    a0, a1 = math.radians(ang0), math.radians(ang1)
    p0, n0 = surf(Vector((math.cos(a0), math.sin(a0), 0)), z0)
    p1, n1 = surf(Vector((math.cos(a1), math.sin(a1), 0)), z1)
    if p0 is None or p1 is None:
        return
    navg = (n0 + n1).normalized()
    perp = (p1 - p0).cross(navg).normalized()
    amp = (p1 - p0).length * 0.07
    pts = []
    for i in range(segs + 1):
        t = i / segs
        off = 0.0 if i in (0, segs) else (1 if i % 2 else -1) * amp * random.uniform(0.6, 1.3)
        q = p0.lerp(p1, t) + perp * off
        hit = bvh.ray_cast(q + navg * 4.0, -navg)
        if hit[0] is None:
            continue
        pts.append(hit[0] + hit[1] * 0.12)
    if len(pts) >= 3:
        add_bolt(pts, w, 0.03, BOLT_WHITE, BOLT_VIOLET)


# bordas laterais (descem e saem), como na referencia; frente = -Y (angulo -90)
bolt_from_surface(176, 5.5, -1.0, 0.45, 5.0, 6, 0.6)     # esquerda: sobe pela borda
bolt_from_surface(4, 4.5, -0.9, 0.45, 5.0, 6, 0.6)       # direita: sobe pela borda
bolt_from_surface(-158, 3.2, 1.0, 0.45, 4.0, 5, 0.55)    # baixo frente-esq
bolt_from_surface(-22, 3.0, 1.0, 0.5, 4.2, 5, 0.55)      # baixo frente-dir
bolt_from_surface(60, 3.0, 1.0, 0.45, 4.0, 5, 0.55, branch=False)   # tras-dir
bolt_from_surface(130, 3.2, 1.0, 0.45, 4.0, 5, 0.55, branch=False)  # tras-esq
bolt_on_surface(-72, -38, 7.6, 5.0, 5)    # rachadura frente-dir (entre os lobos)
bolt_on_surface(-142, -116, 4.4, 2.6, 5)  # rachadura frente-esq
bolt_on_surface(105, 72, 7.0, 4.5, 6, w=0.14)  # rachadura tras

# ---------------- juntar tudo num mesh so ----------------
bm = bmesh.new()
bm.from_mesh(me)
uvl = bm.loops.layers.uv.new("UVMap")
# concavidade por vertice (dobra entre lobos = escuro), suavizada em 3 passadas
cv = {}
for v in bm.verts:
    es = v.link_edges
    cv[v] = sum(v.normal.dot((e.other_vert(v).co - v.co).normalized()) for e in es) / max(1, len(es))
for _ in range(3):
    cv = {v: (cv[v] + sum(cv[e.other_vert(v)] for e in v.link_edges)) / (1 + len(v.link_edges)) for v in bm.verts}
for f in bm.faces:
    ci = face_color(f.calc_center_median(), f.normal, sum(cv[v] for v in f.verts) / len(f.verts))
    for l in f.loops:
        l[uvl].uv = uv_of(ci)
f_body = len(bm.faces)
bv = [bm.verts.new(p) for p in bolt_verts]
for (a, b, c), ci in zip(bolt_faces, bolt_cols):
    try:
        f = bm.faces.new((bv[a], bv[b], bv[c]))
    except ValueError:
        continue
    for l in f.loops:
        l[uvl].uv = uv_of(ci)
bmesh.ops.triangulate(bm, faces=bm.faces[:])
# normais suaves com quinas fortes marcadas (facetado mas macio)
for f in bm.faces:
    f.smooth = True
for e in bm.edges:
    if len(e.link_faces) == 2:
        e.smooth = e.calc_face_angle(0) < math.radians(34)
    # base plana e raios: quina viva
    if all(abs(v.co.z) < 1e-4 for v in e.verts):
        e.smooth = False
bm.to_mesh(me)
bm.free()
# raios: sem suavizar
for p in me.polygons[f_body:]:
    p.use_smooth = False

# ---------------- material ----------------
mat = bpy.data.materials.new("CloudV3Mat")
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes["Principled BSDF"]
bsdf.inputs["Roughness"].default_value = 0.9
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = img
tex.interpolation = "Closest"
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
me.materials.append(mat)

# origem: centro da base em (0,0,0) - ja esta
bpy.context.view_layer.update()
tris = len(me.polygons)
dims = tuple(round(d, 2) for d in body.dimensions)
zmin = round(min(v.co.z for v in me.vertices), 3)

for o in scene.objects:
    o.select_set(o == body)
bpy.context.view_layer.objects.active = body
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, use_active_scene=True,
                          export_yup=True, export_apply=True)

# ---------------- previas ----------------
if PREVIEW:
    os.makedirs(PREV, exist_ok=True)
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 1000, 760
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("CloudV3World")
    world.use_nodes = True
    wn = world.node_tree
    bg = wn.nodes.get("Background")
    bg.inputs[0].default_value = (0.25, 0.30, 0.50, 1.0)   # luz ambiente azulada
    bg.inputs[1].default_value = 0.8
    bg2 = wn.nodes.new("ShaderNodeBackground")
    bg2.inputs[0].default_value = (0.004, 0.014, 0.05, 1.0)  # fundo azul escuro (ref)
    lp = wn.nodes.new("ShaderNodeLightPath")
    mix = wn.nodes.new("ShaderNodeMixShader")
    wn.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    wn.links.new(bg.outputs[0], mix.inputs[1])
    wn.links.new(bg2.outputs[0], mix.inputs[2])
    wn.links.new(mix.outputs[0], wn.nodes["World Output"].inputs[0])
    scene.world = world
    sun_d = bpy.data.lights.new("CloudV3Sun", "SUN")
    sun_d.energy = 1.5
    sun_d.angle = math.radians(10)
    sun = bpy.data.objects.new("CloudV3Sun", sun_d)
    sun.rotation_euler = (math.radians(35), math.radians(15), math.radians(-30))
    scene.collection.objects.link(sun)

    cam_d = bpy.data.cameras.new("CloudV3Cam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("CloudV3Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 6.0))
    VIEWS = {"frente": Vector((0, -1, 0.12)), "lado": Vector((1, 0, 0.12)),
             "baixo": Vector((0.15, -0.35, -1)), "tres_quartos": Vector((0.75, -0.85, 0.5))}
    for name, dv in VIEWS.items():
        cam_d.ortho_scale = 36.0
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, "nuvem_v3_%s.png" % name)
        bpy.ops.render.render(write_still=True)

result = {"tris": tris, "tris_body": f_body, "dims": dims, "zmin": zmin, "glb": GLB}
print(result)
