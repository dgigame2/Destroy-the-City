# build_ash_smoke_v3.py - Fumaca do Ashfall v3 (v2 "achatada demais"): ~30 x 16 studs,
# cumulo alto de 3 niveis de lobos. v1/v2 intactas.
# SO lobos redondos (sem rabos/curvas): cumulo alto, lobos grandes no centro,
# camadas de lobos menores na frente e nos lados, como a imagem de referencia.
# Rodar no Blender (MCP): g={}; exec(open(r"...\build_ash_smoke_v3.py").read(), g)
# Metodo: elipsoides -> uniao por voxel remesh -> suaviza leve -> corte base Z=0 (tampa com
# normal propria) -> decimate -> smooth shading -> UV por vertice na paleta com degrade
# POR LOBO (claro no topo de cada lobo, escuro embaixo e na dobra com os vizinhos).
# Pecas separadas, TODAS com origem = centro da base (0,0,0). 1 unidade = 1 stud.
#   ASH_PREVIEW=0 pula os renders. v1 (build_ash_smoke_v1.py) fica intacta.
import bpy, bmesh, math, os, random
from mathutils import Vector, Matrix

DIR = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else \
    r"C:\Users\Pichau\Documents\DisasterEvolution\assets\blender"
PREV = os.path.join(DIR, "preview")
PALETTE = os.path.join(DIR, "Ash_Palette_v3.png")
PREVIEW = os.environ.get("ASH_PREVIEW", "1") != "0"
H_REF = 16.0

# ---------------- paleta: 16 tons, escuro (0) -> claro (15) ----------------
DARK, MID, LIGHT = (0x55, 0x58, 0x80), (0x72, 0x75, 0x9E), (0x9A, 0x9D, 0xC4)
NP = 16


def lerp3(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


PAL = []
for i in range(NP):
    t = i / (NP - 1)
    PAL.append(lerp3(DARK, MID, t / 0.5) if t <= 0.5 else lerp3(MID, LIGHT, (t - 0.5) / 0.5))


def clamp(v, a, b):
    return a if v < a else b if v > b else v


# ---------------- cena propria ----------------
scene = bpy.data.scenes.get("AshSmokeV3Scene") or bpy.data.scenes.new("AshSmokeV3Scene")
for o in list(scene.collection.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights,
             bpy.data.worlds):
    for d in list(coll):
        if (d.name.startswith("AshV3") or "_v3" in d.name) and d.users == 0:
            coll.remove(d)
bpy.context.window.scene = scene

img = bpy.data.images.get("AshV3Palette") or bpy.data.images.new("AshV3Palette", NP, 4)
img.scale(NP, 4)
px = []
for y in range(4):
    for x in range(NP):
        c = PAL[x]
        px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = px
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()

mat = bpy.data.materials.get("AshV3Mat") or bpy.data.materials.new("AshV3Mat")
mat.use_nodes = True
nt = mat.node_tree
for n in list(nt.nodes):
    nt.nodes.remove(n)
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = img
tex.interpolation = "Linear"
tex.extension = "EXTEND"
bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
bsdf.inputs["Roughness"].default_value = 1.0
bsdf.inputs["Specular IOR Level"].default_value = 0.0
out = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

# ---------------- lobos: (x, y, z, rx, ry, rz, rotZ) ----------------
rng = random.Random(19)


def polar(a_deg, R, z, rr, rt, rz):
    t = math.radians(a_deg)
    return (R * math.cos(t), R * math.sin(t), z, rr, rt, rz, t)


def j(v, d):
    return v + rng.uniform(-d, d)


CORE = [
    # nivel 3 (topo): cumulo grande, mais alto um pouco fora do centro
    (0.8, 0.6, 11.0, 4.6, 4.4, 4.6, 0.0),     # topo ~15.6
    (-3.6, -0.6, 9.8, 3.8, 3.6, 3.8, 0.0),
    (3.9, -1.9, 9.5, 3.7, 3.5, 3.7, 0.0),
    (0.4, 3.6, 9.3, 3.6, 3.5, 3.6, 0.0),
    (-0.8, -3.6, 9.0, 3.4, 3.3, 3.4, 0.0),
]
for k in range(5):          # nivel 2: ombros largos em volta do topo (degrau, nao coluna)
    rr = j(3.7, 0.3)
    CORE.append(polar(k * 72 + 10 + j(0, 6), j(5.8, 0.3), j(7.0, 0.4), rr, rr * 1.08, rr))
for k in range(8):          # nivel 1: degrau do meio
    rr = j(3.3, 0.3)
    CORE.append(polar(k * 45 + 30 + j(0, 6), j(8.0, 0.4), j(4.0, 0.3), rr, rr * 1.08,
                      rr * 0.97))
for k in range(12):         # saia baixa do miolo (tapa vao quando os aneis giram)
    rr = j(2.4, 0.25)
    CORE.append(polar(k * 30 + 15 + j(0, 6), j(9.6, 0.4), rr * 0.70, rr, rr * 1.1, rr * 0.95))


def ring(g):
    a0 = g * 120
    L = []
    for k in range(5):      # fileira de fora, tamanhos variados
        rr = j(2.6, 0.5)
        L.append(polar(a0 + 12 + k * 24 + j(0, 5), j(12.2, 0.7), rr * 0.66, rr, rr * 1.12,
                       rr * 0.96))
    for k in range(2):      # degrau de dentro, mais alto
        rr = j(2.9, 0.25)
        L.append(polar(a0 + 32 + k * 52 + j(0, 6), j(10.2, 0.3), j(3.2, 0.2), rr, rr * 1.15,
                       rr))
    return L


RING_A, RING_B, RING_C = ring(0), ring(1), ring(2)
# puffs no topo (sobem/descem): lobos redondos afundados no cumulo
PUFF_A = [polar(35, 3.4, 12.2, 3.0, 3.0, 2.9), polar(70, 4.6, 11.0, 2.4, 2.4, 2.3)]
PUFF_B = [polar(215, 3.6, 11.6, 2.8, 2.8, 2.7), polar(250, 4.8, 10.4, 2.3, 2.3, 2.2)]


def lobe_matrix(L):
    x, y, z, rx, ry, rz, t = L
    return Matrix.Translation(Vector((x, y, z))) @ Matrix.Rotation(t, 4, "Z") @ \
        Matrix.Diagonal((rx, ry, rz, 1.0))


def bm_from(lobes):
    bm = bmesh.new()
    for L in lobes:
        bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=1.0,
                                  matrix=lobe_matrix(L))
    return bm


def eval_mesh(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    return bpy.data.meshes.new_from_object(obj.evaluated_get(dg))


def build_piece(name, lobes, voxel, target_tris, cut_base=True):
    inv = [lobe_matrix(L).inverted() for L in lobes]
    bm = bm_from(lobes)
    me0 = bpy.data.meshes.new(name + "_raw")
    bm.to_mesh(me0)
    bm.free()
    o = bpy.data.objects.new(name + "_raw", me0)
    scene.collection.objects.link(o)
    rm = o.modifiers.new("remesh", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = voxel
    sm = o.modifiers.new("smooth", "SMOOTH")
    sm.factor = 0.6
    sm.iterations = 6
    me1 = eval_mesh(o)
    bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.meshes.remove(me0)
    bm = bmesh.new()
    bm.from_mesh(me1)
    if cut_base:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-4, plane_co=(0, 0, 0),
                               plane_no=(0, 0, 1), clear_inner=True)
    bm.to_mesh(me1)
    bm.free()
    o = bpy.data.objects.new(name + "_dec", me1)
    scene.collection.objects.link(o)
    ntri = sum(len(p.vertices) - 2 for p in me1.polygons)
    cap_est = 0.08 if cut_base else 0.0
    dec = o.modifiers.new("dec", "DECIMATE")
    dec.ratio = clamp(target_tris * (1 - cap_est) / max(ntri, 1), 0.001, 1.0)
    dec.use_collapse_triangulate = True
    me2 = eval_mesh(o)
    bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.meshes.remove(me1)
    bm = bmesh.new()
    bm.from_mesh(me2)
    cap_faces = set()
    if cut_base:
        for v in bm.verts:
            if v.co.z < 0.05:
                v.co.z = 0.0
        bnd = [e for e in bm.edges if e.is_boundary]
        res = bmesh.ops.holes_fill(bm, edges=bnd, sides=0)
        tri = bmesh.ops.triangulate(bm, faces=res["faces"], quad_method="BEAUTY",
                                    ngon_method="BEAUTY")
        cap_faces = set(tri["faces"])
        bmesh.ops.split_edges(bm, edges=bnd)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.normal_update()
    # concavidade (dobra entre lobos), espalhada para nao manchar
    cav = {}
    for v in bm.verts:
        if not v.link_edges:
            cav[v] = 0.0
            continue
        nb = [e.other_vert(v).co for e in v.link_edges]
        avg = sum(nb, Vector()) / len(nb)
        el = sum((p - v.co).length for p in nb) / len(nb)
        cav[v] = v.normal.dot(avg - v.co) / max(el, 1e-4)
    for _ in range(2):
        nc = {}
        for v in bm.verts:
            vals = [cav[e.other_vert(v)] for e in v.link_edges] + [cav[v]]
            nc[v] = sum(vals) / len(vals)
        cav = nc
    uvl = bm.loops.layers.uv.verify()
    cap_verts = {v for f in cap_faces for v in f.verts}
    for v in bm.verts:
        if v in cap_verts:
            f = 0.0
        else:
            # lobo dono do vertice = menor distancia normalizada ao elipsoide
            best, bz = 9e9, 0.0
            for m in inv:
                lp = m @ v.co
                d = lp.length
                if d < best:
                    best, bz = d, lp.z / max(d, 1e-4)
            s = 0.5 + 0.5 * clamp(bz, -1.0, 1.0)      # 0 = baixo do lobo, 1 = topo
            up = clamp(v.normal.z, 0.0, 1.0)
            th = clamp(v.co.z / H_REF, 0.0, 1.0)
            f = 15.0 * (0.70 * s * s * (3 - 2 * s) + 0.15 * up + 0.15 * th) + 0.5
            f -= clamp(cav[v] * 14.0, 0.0, 6.0)
            f = clamp(f, 0.0, 15.0)
        u = (f + 0.5) / NP
        for lp_ in v.link_loops:
            lp_[uvl].uv = (u, 0.5)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.validate(clean_customdata=False)
    bpy.data.meshes.remove(me2)
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat)
    obj = bpy.data.objects.new(name, me)
    scene.collection.objects.link(obj)
    return obj


PIECES = [
    ("Ash_Core_v3", CORE, 0.18, 2750, True),
    ("Ash_Ring_A_v3", RING_A, 0.14, 800, True),
    ("Ash_Ring_B_v3", RING_B, 0.14, 800, True),
    ("Ash_Ring_C_v3", RING_C, 0.14, 800, True),
    ("Ash_Puff_A_v3", PUFF_A, 0.12, 340, False),
    ("Ash_Puff_B_v3", PUFF_B, 0.12, 340, False),
]
objs = {}
for name, lobes, vox, tt, cut in PIECES:
    objs[name] = build_piece(name, lobes, vox, tt, cut)
bpy.context.view_layer.update()

info = {}
total = 0
for name, o in objs.items():
    me = o.data
    tris = len(me.polygons)
    total += tris
    info[name] = {"tris": tris, "zmin": round(min(v.co.z for v in me.vertices), 3),
                  "zmax": round(max(v.co.z for v in me.vertices), 2)}
xs = [v.co.x for o in objs.values() for v in o.data.vertices]
ys = [v.co.y for o in objs.values() for v in o.data.vertices]
zs = [v.co.z for o in objs.values() for v in o.data.vertices]
info["TOTAL_tris"] = total
info["size"] = (round(max(xs) - min(xs), 2), round(max(ys) - min(ys), 2), round(max(zs), 2))

for name, obj in objs.items():
    for o in scene.objects:
        o.select_set(o == obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, name + ".glb"), export_format="GLB",
                              use_selection=True, use_active_scene=True, export_yup=True,
                              export_apply=True)
for o in scene.objects:
    o.select_set(o in objs.values())
bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, "Ash_Montada_v3_preview.glb"),
                          export_format="GLB", use_selection=True, use_active_scene=True,
                          export_yup=True, export_apply=True)

# (rot Z graus, sobe Z, escala). Aneis giram JUNTOS + balanco +-6 graus + bob;
# miolo pulsa; puffs sobem/descem.
POSES = {
    "movimento_1": {"Ash_Ring_A_v3": (20 + 5, 0.30, 1), "Ash_Ring_B_v3": (20 - 4, -0.10, 1),
                    "Ash_Ring_C_v3": (20 + 2, 0.15, 1), "Ash_Puff_A_v3": (10, 0.6, 1.05),
                    "Ash_Puff_B_v3": (10, -0.2, 0.95), "Ash_Core_v3": (5, 0, 1.03)},
    "movimento_2": {"Ash_Ring_A_v3": (40 - 4, -0.10, 1), "Ash_Ring_B_v3": (40 + 6, 0.30, 1),
                    "Ash_Ring_C_v3": (40 + 5, 0.0, 1), "Ash_Puff_A_v3": (20, -0.2, 0.95),
                    "Ash_Puff_B_v3": (20, 0.6, 1.05), "Ash_Core_v3": (10, 0, 0.97)},
    "movimento_3": {"Ash_Ring_A_v3": (60 + 6, 0.25, 1), "Ash_Ring_B_v3": (60 - 6, 0.05, 1),
                    "Ash_Ring_C_v3": (60 - 3, 0.30, 1), "Ash_Puff_A_v3": (30, 0.3, 1.0),
                    "Ash_Puff_B_v3": (30, 0.3, 1.0), "Ash_Core_v3": (15, 0, 1.02)},
}


def set_pose(pose):
    for name, o in objs.items():
        rz, dz, s = pose.get(name, (0, 0, 1)) if pose else (0, 0, 1)
        o.rotation_euler = (0, 0, math.radians(rz))
        o.location = (0, 0, dz)
        o.scale = (s, s, s)


if PREVIEW:
    os.makedirs(PREV, exist_ok=True)
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 1000, 640
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("AshV3World")
    world.use_nodes = True
    wn = world.node_tree
    bg = wn.nodes.get("Background")              # luz ambiente neutra
    bg.inputs[0].default_value = (0.20, 0.21, 0.26, 1.0)
    bg.inputs[1].default_value = 1.0
    bg2 = wn.nodes.new("ShaderNodeBackground")   # fundo azul escuro da referencia (so camera)
    bg2.inputs[0].default_value = (0.012, 0.03, 0.12, 1.0)
    lp = wn.nodes.new("ShaderNodeLightPath")
    mix = wn.nodes.new("ShaderNodeMixShader")
    wn.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    wn.links.new(bg.outputs[0], mix.inputs[1])
    wn.links.new(bg2.outputs[0], mix.inputs[2])
    wn.links.new(mix.outputs[0], wn.nodes["World Output"].inputs[0])
    scene.world = world
    sun_d = bpy.data.lights.new("AshV3Sun", "SUN")
    sun_d.energy = 1.7
    sun_d.angle = math.radians(30)
    sun = bpy.data.objects.new("AshV3Sun", sun_d)
    sun.rotation_euler = (math.radians(30), math.radians(8), math.radians(-25))
    scene.collection.objects.link(sun)
    fill_d = bpy.data.lights.new("AshV3Fill", "SUN")
    fill_d.energy = 0.5
    fill = bpy.data.objects.new("AshV3Fill", fill_d)
    fill.rotation_euler = (math.radians(70), 0, math.radians(160))
    scene.collection.objects.link(fill)
    cam_d = bpy.data.cameras.new("AshV3Cam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("AshV3Cam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 7.0))
    VIEWS = {"frente": (Vector((0, -1, 0.18)), 40.0), "lado": (Vector((1, 0, 0.18)), 40.0),
             "tres_quartos": (Vector((0.7, -0.8, 0.45)), 42.0),
             "cima": (Vector((0.0, -0.05, 1)), 54.0)}

    def shoot(fname, dv, osc):
        cam_d.ortho_scale = osc
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, fname)
        bpy.ops.render.render(write_still=True)

    set_pose(None)
    for vname, (dv, osc) in VIEWS.items():
        shoot("fumaca_v3_%s.png" % vname, dv, osc)
    for pname, pose in POSES.items():
        set_pose(pose)
        shoot("fumaca_v3_%s.png" % pname, VIEWS["tres_quartos"][0], 42.0)
    set_pose(None)

result = info
print(result)
