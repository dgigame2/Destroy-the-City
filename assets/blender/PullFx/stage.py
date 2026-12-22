"""Cenarios das previas: estudio limpo (tornado simples) e cidade com o Supertornado real e a camera do jogo."""
import bpy, math, os
from mathutils import Vector, Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); ASSETS = os.path.dirname(HERE)
R = 6 * 1.102 ** 11  # Supertornado, nivel 12 (TornadoConfig.Radius)
H = 1.62 * R


def simple(name, rgb, rough=0.9):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = rough
    return m


def mesh_ob(name, verts, faces, mat, coll):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.materials.append(mat)
    o = bpy.data.objects.new(name, me); coll.objects.link(o); return o


def base(sc, sky, sun_dir, sun_e, amb):
    sc.render.engine = "BLENDER_EEVEE"; sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y, sc.render.fps = 1280, 720, 60
    sc.eevee.taa_render_samples = 16
    if hasattr(sc.eevee, "use_raytracing"): sc.eevee.use_raytracing = False
    sc.render.image_settings.file_format = "JPEG"; sc.render.image_settings.quality = 95
    w = bpy.data.worlds.new("Ceu"); w.use_nodes = True; sc.world = w
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (*sky, 1); bg.inputs[1].default_value = amb
    l = bpy.data.lights.new("Sol", "SUN"); l.energy = sun_e; l.angle = 0.05
    s = bpy.data.objects.new("Sol", l); s.rotation_euler = Vector(sun_dir).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(s)


def camera(sc, target, az, el, dist, fov):
    """az = lado de onde a camera olha (0 = da frente do tornado, 180 = de tras); fov vertical."""
    c = bpy.data.cameras.new("Cam"); c.sensor_fit = "VERTICAL"; c.angle = math.radians(fov); c.clip_end = 4000
    o = bpy.data.objects.new("Cam", c); a, e = math.radians(az), math.radians(el)
    d = Vector((math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e)))
    o.location = Vector(target) + d * dist; o.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(o); sc.camera = o


def studio(sc):
    base(sc, (0.10, 0.14, 0.20), (-0.4, 0.5, -1), 3, 1)
    C = sc.collection; S = 400
    mesh_ob("Chao", [(-S, -S, 0), (S, -S, 0), (S, S, 0), (-S, S, 0)], [(0, 1, 2, 3)], simple("Chao", (0.055, 0.075, 0.10)), C)
    v, f = [], []
    for i in range(-20, 21):
        for a, b, c, d in ((i * 10 - .12, -200, i * 10 + .12, 200), (-200, i * 10 - .12, 200, i * 10 + .12)):
            n = len(v); v += [(a, b, .03), (c, b, .03), (c, d, .03), (a, d, .03)]; f.append((n, n + 1, n + 2, n + 3))
    mesh_ob("Grade", v, f, simple("Grade", (0.11, 0.14, 0.18)), C)
    # funil simples: camadas facetadas com sulcos, para dar para ver o giro
    v, f, n, rows = [], [], 14, 9
    for j in range(rows):
        k = j / (rows - 1); r0 = R * (0.22 + 0.55 * k ** 1.5) * (1.07 if j % 2 else 0.95)
        for i in range(n):
            a = 2 * math.pi * i / n + k * 2.4; r = r0 * (1 + 0.10 * math.cos(3 * 2 * math.pi * i / n))
            v.append((r * math.cos(a), r * math.sin(a), H * k + 0.05))
    for j in range(rows - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n; f.append((a, b, b + n, a + n))
    f.append(tuple(range((rows - 1) * n, rows * n)))
    o = mesh_ob("TornadoSimples", v, f, simple("Funil", (0.20, 0.25, 0.33)), C)
    camera(sc, (R * 0.55, 0, R * 0.75), 48, 24, R * 4.9, 40)
    return [(o, 1.0, Matrix.Identity(4))]


def city(sc):
    base(sc, (0.42, 0.68, 0.95), (0.35, 0.55, -1), 2.3, 0.6)
    C = sc.collection; at = Vector((85, 525, 0))
    with bpy.data.libraries.load(os.path.join(ASSETS, "Ruas", "Ruas.blend")) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith("Street")]
    for o in dst.objects:
        C.objects.link(o); o.matrix_world = Matrix.Translation(-at) @ o.matrix_basis  # avenida no eixo X
    grass = simple("Grama", (0.13, 0.36, 0.09))
    mesh_ob("Grama", [(-900, -900, -.05), (900, -900, -.05), (900, 900, -.05), (-900, 900, -.05)], [(0, 1, 2, 3)], grass, C)
    lib = {}

    def put(name, x, y, rot):
        if name not in lib:
            before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(ASSETS, name + ".glb"))
            new = [o for o in bpy.data.objects if o not in before]
            lib[name] = [(o.data, o.matrix_world.copy()) for o in new if o.type == "MESH"]
            for o in new: bpy.data.objects.remove(o, do_unlink=True)
        m = Matrix.Translation((x, y, 0.1)) @ Matrix.Rotation(math.radians(rot), 4, "Z")
        for d, w in lib[name]:
            o = bpy.data.objects.new(name, d); C.objects.link(o); o.matrix_world = m @ w
    # frente = +X, avenida no eixo X; lotes dos dois lados, livres em volta do tornado
    left = ["House", "Bakery", "Apartment", "Office", "Hotel", "GlassTower", "ApartmentTall", "OfficeTower"]
    right = ["Townhouse", "FlowerShop", "Office", "Apartment", "GlassTower", "Hotel", "OfficeTower", "ApartmentTall"]
    for i, (a, b) in enumerate(zip(left, right)):
        x = 34 + i * 27
        put(a, x, 27, 0); put(b, x + 6, -27, 180)
        put(right[(i + 3) % 8], x + 10, 62, 0); put(left[(i + 4) % 8], x, -62, 180)
    for x in range(-60, 240, 30):
        put("Lamp", x, 11.5, 180); put("Lamp", x + 15, -11.5, 0)
    with bpy.data.libraries.load(os.path.join(ASSETS, "SuperTornado", "SuperTornado.blend")) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith("SuperTornado_")]
    speed = {"Outer": .5, "Inner": .5, "Base": 1, "Wind": 1, "Debris": 1, "Sparks": 1}  # SpinModelConfig
    k, out = H / 6.33, []
    for o in dst.objects:
        C.objects.link(o); o.parent = None
        out.append((o, speed[o.name.split("_")[1].split(".")[0]], Matrix.Scale(k, 4)))
    # CameraController: foco no meio do funil, distancia = esfera / sin(35) x 1.08, FOV 70
    hh, outer = R * (1.62 + 1.65 / 2) / 2, R * 1.516
    camera(sc, (0, 0, hh), 180, 24, math.hypot(hh, outer) / math.sin(math.radians(35)) * 1.08, 70)
    return out


def spin(tornado, t):
    for o, sp, m in tornado:  # Forms.Spin 1.3 voltas/s x Speed da peca
        o.matrix_world = Matrix.Rotation(t * 1.3 * 2 * math.pi * sp, 4, "Z") @ m
