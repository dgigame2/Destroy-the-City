# Nuvem de tempestade v1 (Thunder Strike, raio nivel 12): low-poly facetada, bolas achatadas + raios finos.
# Eixos Blender: X = largura, +Y = frente, Z = altura. 1 unidade = 1 stud. Origem no centro da base (Z=0 = base plana).
# Cor: UV de cada triangulo aponta para um pixel chapado de Cloud_v1_Palette.png (mesmo metodo da onda v3).
# O brilho roxo de baixo e so COR (violeta); emissivo/luz tem de ser feito no jogo (Neon/PointLight).
# Uso: exec dentro do Blender aberto (define __file__) ou blender --background --python build_cloud_v1.py
#   CLOUD_PREVIEW=0 pula os renders.
import bpy, bmesh, math, os, random
from mathutils import Vector

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Cloud_v1_Palette.png")
GLB = os.path.join(DIR, "Cloud_v1.glb")
PREV = os.path.join(DIR, "preview")
PREVIEW = os.environ.get("CLOUD_PREVIEW", "1") == "1"
W_TARGET = 30.0
rnd = random.Random(7)

PAL = [
    (52, 54, 82),     # 0 cinza-azul bem escuro (sombra / topo)
    (82, 90, 130),    # 1 cinza-azul escuro
    (106, 120, 166),   # 2 cinza-azul medio
    (134, 152, 200),  # 3 cinza-azul claro
    (96, 138, 214),   # 4 azul de borda
    (140, 178, 244),  # 5 azul claro de borda
    (62, 44, 150),    # 6 violeta escuro (base)
    (112, 76, 232),   # 7 violeta
    (170, 130, 255),  # 8 violeta claro (brilho)
    (246, 242, 255),  # 9 branco do raio
]
PX = 4
PW = len(PAL) * PX


def uv_of(ci):
    return ((ci * PX + PX * 0.5) / PW, 0.5)


if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights, bpy.data.images, bpy.data.worlds):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)

img = bpy.data.images.get("Cloud_v1_Palette")
if img:
    bpy.data.images.remove(img)
img = bpy.data.images.new("Cloud_v1_Palette", PW, PX, alpha=False)
px = []
for x in range(PW):
    c = PAL[x // PX]
    px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = px * PX
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()

MAT = bpy.data.materials.new("Cloud_v1_Mat")
MAT.use_nodes = True
_bsdf = MAT.node_tree.nodes.get("Principled BSDF")
_tex = MAT.node_tree.nodes.new("ShaderNodeTexImage")
_tex.image = img
_tex.interpolation = "Closest"
MAT.node_tree.links.new(_tex.outputs["Color"], _bsdf.inputs["Base Color"])
_bsdf.inputs["Roughness"].default_value = 0.6

# (cx, cy, cz, rx, ry, rz) - cz = centro; base cortada em Z=0
BLOBS = [
    (1.5, 0.0, 6.2, 7.6, 7.0, 7.8),    # 0 grande topo
    (-5.5, 1.5, 4.6, 6.6, 6.0, 6.0),   # 1 grande topo 2
    (-12.2, 0.0, 2.6, 4.4, 4.6, 3.0),  # 2 lateral esq
    (11.5, 0.5, 3.0, 4.6, 4.8, 3.4),   # 3 lateral dir
    (7.5, -1.8, 5.2, 4.6, 4.6, 4.8),   # 4 dir alto
    (-9.0, -1.5, 4.2, 4.4, 4.6, 4.2),  # 5 esq alto
    (3.8, 5.0, 2.8, 6.0, 5.0, 3.2),    # 6 frente baixo dir
    (-3.5, 5.2, 2.6, 5.6, 4.8, 3.0),   # 7 frente baixo esq
    (14.0, -0.5, 1.7, 2.6, 3.0, 1.9),  # 8 ponta dir
    (0.0, -4.5, 3.4, 6.4, 4.6, 3.6),   # 9 fundo
]
LIGHT = Vector((-0.45, -0.3, 0.84)).normalized()


def blob_mesh(b):
    cx, cy, cz, rx, ry, rz = b
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    for v in bm.verts:
        n = v.co.normalized()
        k = 1.0 + rnd.uniform(-0.035, 0.035)
        p = Vector((n.x * rx * k, n.y * ry * k, n.z * rz * k)) + Vector((cx, cy, cz))
        if p.z < 0.0:  # base achatada
            p.z = 0.0
        v.co = p
    return bm


def tri_color(n, center, z):
    """cor da faceta: topo = cinza-azul escuro (sombreado pela luz), lados = borda azul, baixo = violeta."""
    nz = n.z
    if nz < -0.3 or (z < 0.6 and nz < 0.1):
        return 8 if nz < -0.85 and z < 0.6 else (7 if nz < -0.6 else 6)
    sh = n.dot(LIGHT)
    if -0.1 < nz < 0.12 and sh > 0.15:  # borda clara so no lado iluminado
        return 5
    if sh > 0.5:
        return 3
    if sh > 0.15:
        return 2
    if sh > -0.25:
        return 1
    return 0


V, F, C = [], [], []
for b in BLOBS:
    bm = blob_mesh(b)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    off = len(V)
    idx = {}
    for i, v in enumerate(bm.verts):
        idx[v.index] = off + i
        V.append(tuple(v.co))
    for f in bm.faces:
        c = f.calc_center_median()
        b0, b1, b2, b3, b4, b5 = b
        n = Vector(((c.x - b0) / b3 ** 2, (c.y - b1) / b4 ** 2, (c.z - b2) / b5 ** 2)).normalized()  # normal suave do elipsoide (cor sem ruido)
        if f.normal.z < -0.3:
            n = Vector((n.x, n.y, min(n.z, f.normal.z)))
        z = c.z
        # outward bias: a normal aponta para fora do blob (calc center - blob center)
        F.append(tuple(idx[v.index] for v in f.verts))
        C.append(tri_color(n, c, z))
    bm.free()
tris_body = len(F)

# raios finos em zigue-zague (prisma de 3 lados): (blob, azimute, elevacao, comprimento, seg)
BOLTS = [(2, 150, 50, 7.5, 8), (3, 15, 40, 7.0, 8), (4, 5, 25, 6.5, 8), (2, 200, -25, 6.0, 7),
         (6, 285, -15, 6.0, 7), (3, -35, -25, 6.5, 7), (1, 125, 60, 6.0, 7), (7, 250, -30, 6.0, 7),
         (9, 90, 35, 5.0, 6)]
for bi, az, el, L, ns in BOLTS:
    cx, cy, cz, rx, ry, rz = BLOBS[bi]
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))).normalized()
    p = Vector((cx + d.x * rx * 0.97, cy + d.y * ry * 0.97, max(0.3, cz + d.z * rz * 0.97)))
    side = d.cross(Vector((0, 0, 1)))
    if side.length < 0.1:
        side = Vector((1, 0, 0))
    side.normalize()
    up = d.cross(side).normalized()
    nodes = [p]
    sgn = 1.0
    for s in range(ns):
        seg = L / ns * rnd.uniform(0.8, 1.2)
        jag = (side * sgn * rnd.uniform(0.7, 1.3) + up * rnd.uniform(-0.5, 0.5)) * 0.9
        p = p + d * seg + jag
        nodes.append(p.copy())
        sgn = -sgn
    rings = []
    for i, q in enumerate(nodes):
        t = i / (len(nodes) - 1)
        r = 0.5 * (1.0 - t) + 0.1
        dirv = (nodes[min(i + 1, len(nodes) - 1)] - nodes[max(i - 1, 0)]).normalized()
        u = dirv.cross(Vector((0, 0, 1)))
        if u.length < 0.1:
            u = Vector((1, 0, 0))
        u.normalize()
        w = dirv.cross(u).normalized()
        ring = []
        for k in range(3):
            ang = k * 2 * math.pi / 3
            ring.append(len(V))
            V.append(tuple(q + (u * math.cos(ang) + w * math.sin(ang)) * r))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(3):
            a0, b0 = rings[i][k], rings[i][(k + 1) % 3]
            c0, d0 = rings[i + 1][(k + 1) % 3], rings[i + 1][k]
            col = 9 if (i % 3) else 8
            F.append((a0, b0, c0)); C.append(col)
            F.append((a0, c0, d0)); C.append(col)

me = bpy.data.meshes.new("CloudV1")
me.from_pydata(V, [], F)
me.update()
uvl = me.uv_layers.new(name="UVMap")
for poly, ci in zip(me.polygons, C):
    uv = uv_of(ci)
    for li in poly.loop_indices:
        uvl.data[li].uv = uv
me.materials.append(MAT)
obj = bpy.data.objects.new("CloudV1", me)
bpy.context.scene.collection.objects.link(obj)
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bm.to_mesh(me)
bm.free()
for p_ in me.polygons:
    p_.use_smooth = False  # facetado

# centraliza: origem no centro da base (X/Y pelo corpo), Z=0 na base; largura final W_TARGET
body_v = [me.vertices[i].co for i in range(len(me.vertices))]
xs = [v.x for v in body_v]
ys = [v.y for v in body_v]
cx_, cy_ = (min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5
sc = W_TARGET / (max(xs) - min(xs))
ZS = 1.12  # nuvem mais alta (altura ~14)
for v in me.vertices:
    v.co = Vector(((v.co.x - cx_) * sc, (v.co.y - cy_) * sc, v.co.z * sc * ZS))
me.update()
bpy.context.view_layer.update()
dims = tuple(round(d, 2) for d in obj.dimensions)
tris_total = len(me.polygons)

for o in bpy.context.scene.objects:
    o.select_set(o == obj)
bpy.context.view_layer.objects.active = obj
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_yup=True, export_apply=True)

scene = bpy.context.scene
if PREVIEW:
    # so para a previa: um pouco de emissao (mesma textura) deixa as cores legiveis; o GLB ja foi exportado sem ela
    _em = MAT.node_tree.links.new(_tex.outputs["Color"], _bsdf.inputs["Emission Color"])
    _bsdf.inputs["Emission Strength"].default_value = 0.3
    os.makedirs(PREV, exist_ok=True)
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    scene.render.resolution_x, scene.render.resolution_y = 1000, 800
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("CloudWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.004, 0.018, 0.085, 1.0)
    bg.inputs[1].default_value = 1.0
    scene.world = world
    sun_d = bpy.data.lights.new("CloudSun", "SUN")
    sun_d.energy = 2.4
    sun = bpy.data.objects.new("CloudSun", sun_d)
    sun.rotation_euler = (math.radians(35), math.radians(15), math.radians(-35))
    scene.collection.objects.link(sun)
    pl_d = bpy.data.lights.new("CloudGlow", "POINT")
    pl_d.energy = 6000
    pl_d.color = (0.5, 0.3, 1.0)
    pl_d.shadow_soft_size = 3
    pl = bpy.data.objects.new("CloudGlow", pl_d)
    pl.location = (0, 0, -6)
    scene.collection.objects.link(pl)
    cam_d = bpy.data.cameras.new("CloudCam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam_d.ortho_scale = 36.0
    cam = bpy.data.objects.new("CloudCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 6.0))
    VIEWS = {"frente": Vector((0, 1, 0.12)), "lado": Vector((1, 0, 0.12)),
             "baixo": Vector((0.15, 0.55, -0.85)), "tres_quartos": Vector((0.75, 0.9, 0.5))}
    for name, dv in VIEWS.items():
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, "nuvem_v1_%s.png" % name)
        bpy.ops.render.render(write_still=True)

result = {"tris_total": tris_total, "tris_body": tris_body, "dims": dims, "glb": GLB}
print(result)
