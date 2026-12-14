# build_ash_smoke_v1.py - Nuvem de fumaca do Ashfall (Ash Twister, skill 9, nivel 19).
# Rodar no Blender (MCP): g={}; exec(open(r"...\build_ash_smoke_v1.py").read(), g)
# Metodo: cada peca = varios elipsoides (lobos) -> uniao por voxel remesh -> suavizar ->
# corte da base plana em Z=0 (tampa com normal propria, sem sombra estranha) -> decimate
# p/ orcamento -> smooth shading -> UV por vertice numa paleta de 16 tons (degrade vertical
# + topo de cada lobo mais claro + dobras entre lobos mais escuras).
# Pecas separadas (o codigo anima cada uma). TODAS com origem = centro da base (0,0,0).
# 1 unidade = 1 stud. Conjunto ~30 x 30 x 9.
#   ASH_PREVIEW=0 pula os renders.
import bpy, bmesh, math, os
from mathutils import Vector, Matrix

DIR = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else \
    r"C:\Users\Pichau\Documents\DisasterEvolution\assets\blender"
PREV = os.path.join(DIR, "preview")
PALETTE = os.path.join(DIR, "Ash_Palette.png")
PREVIEW = os.environ.get("ASH_PREVIEW", "1") != "0"
H_REF = 9.0          # altura de referencia do degrade (topo do miolo)

# ---------------- paleta: 16 tons, escuro (0) -> claro (15) ----------------
DARK, MID, LIGHT = (0x54, 0x57, 0x7D), (0x6D, 0x70, 0x96), (0x8A, 0x8D, 0xB5)
NP = 16


def lerp3(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


PAL = []
for i in range(NP):
    t = i / (NP - 1)
    PAL.append(lerp3(DARK, MID, t / 0.5) if t <= 0.5 else lerp3(MID, LIGHT, (t - 0.5) / 0.5))


def clamp(v, a, b):
    return a if v < a else b if v > b else v


def srgb2lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


# ---------------- cena propria ----------------
scene = bpy.data.scenes.get("AshSmokeScene") or bpy.data.scenes.new("AshSmokeScene")
for o in list(scene.collection.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights,
             bpy.data.worlds):
    for d in list(coll):
        if d.name.startswith("Ash") and d.users == 0:
            coll.remove(d)
bpy.context.window.scene = scene

# PNG 16x4: 1 pixel por tom; filtro linear do motor => degrade continuo
img = bpy.data.images.get("AshPalette") or bpy.data.images.new("AshPalette", NP, 4)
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

mat = bpy.data.materials.get("AshMat") or bpy.data.materials.new("AshMat")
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

# ---------------- lobos ----------------
# miolo: (x, y, z, rx, ry, rz) - lobo maior e mais alto no centro, degraus para fora
CORE = [
    (0.0, 0.0, 4.4, 5.4, 5.4, 4.5),
    (-4.6, 1.4, 3.4, 4.3, 4.1, 3.7),
    (4.3, -1.7, 3.5, 4.4, 4.1, 3.8),
    (2.4, 4.3, 3.0, 3.9, 3.7, 3.3),
    (-2.0, -4.5, 2.9, 3.9, 3.7, 3.2),
    (-6.6, -2.6, 2.1, 3.4, 3.2, 2.9),
    (6.8, 2.9, 2.1, 3.4, 3.2, 2.9),
    (-5.4, 5.2, 2.0, 3.2, 3.0, 2.7),
    (5.4, -5.6, 2.0, 3.2, 3.0, 2.7),
    (0.2, 7.7, 1.8, 3.1, 3.0, 2.6),    # fecham a saia do miolo (r ~10 em toda volta,
    (-2.7, -7.4, 1.8, 3.1, 3.0, 2.6),  #  sem vao quando os aneis giram)
    (7.6, -2.5, 1.8, 3.1, 3.0, 2.6),
    (-7.7, 1.6, 1.8, 3.0, 3.0, 2.6),
    (1.9, -1.4, 6.9, 2.7, 2.5, 2.1),   # bolinhas no topo (topo lobado, nao uma cupula)
    (-1.9, 1.7, 6.5, 2.7, 2.5, 2.1),
]
# aneis: (angulo graus, raio polar, z, r_radial, r_tangencial, rz)
# 4 lobos de fora a cada ~30 graus (encostam e se sobrepoem, sem "colar de contas") +
# 1 lobo de dentro comprido na tangente (degrau entre o miolo e a borda, tapa o vao)
RING_A = [
    (8, 12.4, 1.3, 2.8, 3.7, 2.8),
    (38, 12.9, 1.0, 2.6, 3.5, 2.5),
    (68, 12.2, 1.4, 3.0, 3.9, 3.0),
    (98, 12.8, 1.0, 2.5, 3.4, 2.4),
    (53, 9.0, 2.4, 3.1, 5.6, 3.2),     # degrau de dentro, mais alto
]
RING_B = [
    (128, 12.6, 1.2, 2.7, 3.6, 2.7),
    (158, 12.1, 1.5, 3.1, 4.0, 3.1),
    (188, 12.9, 1.0, 2.5, 3.4, 2.4),
    (218, 12.3, 1.3, 2.8, 3.7, 2.8),
    (173, 8.8, 2.5, 3.1, 5.6, 3.3),
]
RING_C = [
    (248, 12.3, 1.4, 2.9, 3.8, 2.9),
    (278, 13.0, 1.0, 2.5, 3.4, 2.4),
    (308, 12.2, 1.5, 3.0, 3.9, 3.0),
    (338, 12.7, 1.1, 2.6, 3.5, 2.6),
    (293, 9.1, 2.3, 3.0, 5.5, 3.1),
]
# rabos: arco em espiral (ang0, ang1, R0, R1, z0, z1, grossura0, grossura1)
# curtos e grossos, nascendo de dentro do miolo; ponta redonda (grossura final alta)
WISP_A = (22, 125, 4.0, 8.4, 6.5, 4.7, 2.5, 1.6)
WISP_B = (202, 298, 4.4, 8.0, 6.2, 4.5, 2.3, 1.5)
WISP_FLAT = 0.82      # achata o rabo na vertical


def add_ellipsoid(bm, c, r, rot_z=0.0):
    m = Matrix.Translation(Vector(c)) @ Matrix.Rotation(rot_z, 4, "Z") @ \
        Matrix.Diagonal((r[0], r[1], r[2], 1.0))
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=1.0, matrix=m)


def bm_core():
    bm = bmesh.new()
    for x, y, z, rx, ry, rz in CORE:
        add_ellipsoid(bm, (x, y, z), (rx, ry, rz))
    return bm


def bm_ring(lobes):
    bm = bmesh.new()
    for a, R, z, rr, rt, rz in lobes:
        t = math.radians(a)
        add_ellipsoid(bm, (R * math.cos(t), R * math.sin(t), z), (rr, rt, rz), t)
    return bm


def bm_wisp(w):
    a0, a1, R0, R1, z0, z1, g0, g1 = w
    bm = bmesh.new()
    n = 22
    for i in range(n):
        s = i / (n - 1)
        e = s * s * (3 - 2 * s) * 0.35 + s * 0.65
        t = math.radians(a0 + (a1 - a0) * s)
        R = R0 + (R1 - R0) * e
        z = z0 + (z1 - z0) * s + 0.5 * math.sin(math.pi * s)   # leve arco para cima
        g = g0 + (g1 - g0) * s
        add_ellipsoid(bm, (R * math.cos(t), R * math.sin(t), z), (g, g, g * WISP_FLAT), t)
    return bm


def eval_mesh(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    return bpy.data.meshes.new_from_object(obj.evaluated_get(dg))


def build_piece(name, bm, voxel, target_tris, cut_base=True):
    # 1) uniao dos lobos (voxel remesh) + suavizar as dobras de leve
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
    # 2) corte da base em Z=0 (sem tampa ainda; decimate trabalha na casca)
    bm = bmesh.new()
    bm.from_mesh(me1)
    if cut_base:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-4, plane_co=(0, 0, 0),
                               plane_no=(0, 0, 1), clear_inner=True)
    bm.to_mesh(me1)
    bm.free()
    # 3) decimate para o orcamento
    o = bpy.data.objects.new(name + "_dec", me1)
    scene.collection.objects.link(o)
    ntri = sum(len(p.vertices) - 2 for p in me1.polygons)
    cap_est = 0.10 if cut_base else 0.0
    dec = o.modifiers.new("dec", "DECIMATE")
    dec.ratio = clamp(target_tris * (1 - cap_est) / max(ntri, 1), 0.001, 1.0)
    dec.use_collapse_triangulate = True
    me2 = eval_mesh(o)
    bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.meshes.remove(me1)
    # 4) tampa plana da base (vertices separados -> normal propria para baixo)
    bm = bmesh.new()
    bm.from_mesh(me2)
    cap_faces = set()
    if cut_base:
        for v in bm.verts:
            if v.co.z < 0.05:
                v.co.z = 0.0
        bnd = [e for e in bm.edges if e.is_boundary]
        res = bmesh.ops.holes_fill(bm, edges=bnd, sides=0)
        newf = res["faces"]
        tri = bmesh.ops.triangulate(bm, faces=newf, quad_method="BEAUTY",
                                    ngon_method="BEAUTY")
        cap_faces = set(tri["faces"])
        bmesh.ops.split_edges(bm, edges=bnd)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.normal_update()
    # 5) cor: UV por vertice na paleta
    bm.verts.ensure_lookup_table()
    cav = {}
    for v in bm.verts:
        if not v.link_edges:
            cav[v] = 0.0
            continue
        nb = [e.other_vert(v).co for e in v.link_edges]
        avg = sum(nb, Vector()) / len(nb)
        el = sum((p - v.co).length for p in nb) / len(nb)
        cav[v] = v.normal.dot(avg - v.co) / max(el, 1e-4)   # >0 = dobra (concavo)
    for _ in range(3):  # espalha para nao virar mancha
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
            th = clamp(v.co.z / H_REF, 0.0, 1.0)
            up = clamp(v.normal.z, 0.0, 1.0)
            down = clamp(-v.normal.z, 0.0, 1.0)
            f = 15.0 * (0.62 * th + 0.38 * up) + 1.0
            f -= clamp(cav[v] * 9.0, 0.0, 3.5)       # dobra entre lobos
            f -= 2.5 * down                         # barriga
            f = clamp(f, 0.0, 15.0)
        u = (f + 0.5) / NP
        for lp in v.link_loops:
            lp[uvl].uv = (u, 0.5)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    bpy.data.meshes.remove(me2)
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat)
    obj = bpy.data.objects.new(name, me)
    scene.collection.objects.link(obj)
    return obj


PIECES = [
    ("Ash_Core", bm_core, 0.22, 1600, True),
    ("Ash_Ring_A", lambda: bm_ring(RING_A), 0.18, 760, True),
    ("Ash_Ring_B", lambda: bm_ring(RING_B), 0.18, 760, True),
    ("Ash_Ring_C", lambda: bm_ring(RING_C), 0.18, 760, True),
    ("Ash_Wisp_A", lambda: bm_wisp(WISP_A), 0.14, 300, False),
    ("Ash_Wisp_B", lambda: bm_wisp(WISP_B), 0.14, 300, False),
]
objs = {}
for name, fn, vox, tt, cut in PIECES:
    objs[name] = build_piece(name, fn(), vox, tt, cut)
bpy.context.view_layer.update()

# ---------------- checagens ----------------
info = {}
total = 0
for name, o in objs.items():
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    nonman = sum(1 for e in bm.edges if not e.is_manifold)
    bm.free()
    tris = len(me.polygons)
    total += tris
    info[name] = {"tris": tris, "zmin": round(min(v.co.z for v in me.vertices), 3),
                  "zmax": round(max(v.co.z for v in me.vertices), 2), "nonmanifold": nonman}
xs = [v.co.x for o in objs.values() for v in o.data.vertices]
ys = [v.co.y for o in objs.values() for v in o.data.vertices]
zs = [v.co.z for o in objs.values() for v in o.data.vertices]
info["TOTAL_tris"] = total
info["size"] = (round(max(xs) - min(xs), 2), round(max(ys) - min(ys), 2), round(max(zs), 2))

# ---------------- export (uma malha por GLB, origem = centro da base) ----------------
for name, obj in objs.items():
    for o in scene.objects:
        o.select_set(o == obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, name + ".glb"), export_format="GLB",
                              use_selection=True, use_active_scene=True, export_yup=True,
                              export_apply=True)
# versao montada so para previa (as 6 malhas num arquivo; o jogo usa as pecas)
for o in scene.objects:
    o.select_set(o in objs.values())
bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, "Ash_Montada_preview.glb"),
                          export_format="GLB", use_selection=True, use_active_scene=True,
                          export_yup=True, export_apply=True)

# ---------------- previas ----------------
# simula o que o codigo vai fazer: (rot Z graus, sobe Z, escala).
# Aneis: giro comum (mesmo sentido) + balanco proprio de +-8 graus -> nunca abre vao grande.
POSES = {
    "movimento_1": {"Ash_Ring_A": (25 + 6, 0.35, 1), "Ash_Ring_B": (25 - 7, -0.15, 1),
                    "Ash_Ring_C": (25 + 3, 0.2, 1), "Ash_Wisp_A": (60, 0.3, 1),
                    "Ash_Wisp_B": (50, 0.0, 1), "Ash_Core": (8, 0, 1.04)},
    "movimento_2": {"Ash_Ring_A": (50 - 6, -0.15, 1), "Ash_Ring_B": (50 + 5, 0.35, 1),
                    "Ash_Ring_C": (50 + 8, -0.1, 1), "Ash_Wisp_A": (120, 0.0, 1),
                    "Ash_Wisp_B": (100, 0.3, 1), "Ash_Core": (16, 0, 0.97)},
    "movimento_3": {"Ash_Ring_A": (75 + 8, 0.3, 1), "Ash_Ring_B": (75 - 8, 0.0, 1),
                    "Ash_Ring_C": (75 - 5, 0.35, 1), "Ash_Wisp_A": (180, 0.25, 1),
                    "Ash_Wisp_B": (150, 0.1, 1), "Ash_Core": (24, 0, 1.02)},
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
    world = bpy.data.worlds.new("AshWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.55, 0.62, 0.75, 1.0)
    bg.inputs[1].default_value = 1.0
    scene.world = world
    sun_d = bpy.data.lights.new("AshSun", "SUN")
    sun_d.energy = 1.6
    sun_d.angle = math.radians(25)
    sun = bpy.data.objects.new("AshSun", sun_d)
    sun.rotation_euler = (math.radians(40), math.radians(10), math.radians(-35))
    scene.collection.objects.link(sun)
    cam_d = bpy.data.cameras.new("AshCam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("AshCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 3.5))
    VIEWS = {"frente": (Vector((0, -1, 0.10)), 34.0), "lado": (Vector((1, 0, 0.10)), 34.0),
             "tres_quartos": (Vector((0.7, -0.8, 0.45)), 36.0),
             "cima": (Vector((0.0, -0.05, 1)), 52.0)}

    def shoot(fname, dv, osc):
        cam_d.ortho_scale = osc
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, fname)
        bpy.ops.render.render(write_still=True)

    set_pose(None)
    for vname, (dv, osc) in VIEWS.items():
        shoot("fumaca_v1_%s.png" % vname, dv, osc)
    for pname, pose in POSES.items():
        set_pose(pose)
        shoot("fumaca_v1_%s.png" % pname, VIEWS["tres_quartos"][0], 36.0)
    set_pose(None)

result = info
print(result)
