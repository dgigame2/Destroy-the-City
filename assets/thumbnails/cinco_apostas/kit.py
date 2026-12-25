"""Kit das cinco apostas: carrega só modelos do jogo (somente leitura) e monta cenas novas em memória."""
import math, random
from pathlib import Path
import bpy
from mathutils import Matrix, Vector, Euler

AQUI = Path(__file__).resolve().parent
BL = AQUI.parents[1] / "blender"
FORMAS = {"breeze": "Breeze.glb", "dust": "SandTornado/SandTornado.glb", "tornado": "StormTornado/StormTornado.glb",
          "super": "SuperTornado/SuperTornado.glb", "hurricane": "Hurricane/Hurricane.glb", "fire": "Firenado/Firenado.glb",
          "void": "VoidStorm/VoidStorm.glb", "magma": "MagmaTitan/MagmaTitan.glb"}
_lib = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _lib.clear()


def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (1,)


def mat(name, hexcor, emit=0.0, rough=.8):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(hexcor)
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = srgb(hexcor)
        b.inputs["Emission Strength"].default_value = emit
    return m


def lib(nome):
    """Malha única, com a base no chão e centrada em x/y."""
    if nome in _lib:
        return _lib[nome]
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(BL / FORMAS.get(nome, nome + ".glb")))
    novos = [o for o in bpy.data.objects if o not in antes]
    malhas = [o for o in novos if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in malhas:
        o.data = o.data.copy()
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
        o.select_set(True)
    bpy.context.view_layer.objects.active = malhas[0]
    if len(malhas) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.data.transform(o.matrix_world)
    v = [p.co for p in o.data.vertices]
    lo = [min(p[i] for p in v) for i in range(3)]
    hi = [max(p[i] for p in v) for i in range(3)]
    o.data.transform(Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])))
    me = o.data
    for x in novos:
        try:
            bpy.data.objects.remove(x)
        except ReferenceError:
            pass
    _lib[nome] = (me, [hi[i] - lo[i] for i in range(3)])
    return _lib[nome]


def objeto(nome, me):
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def por(nome, loc, alt=None, rot=(0, 0, 0), grupo="City", esc=None):
    me, dim = lib(nome)
    s = esc or (alt / dim[2] if alt else 1)
    o = objeto(f"{grupo}_{nome}", me)
    o.matrix_world = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Scale(s, 4)
    return o


def cubo(nome, loc, dim, m, rot=(0, 0, 0)):
    me = bpy.data.meshes.new(nome)
    x, y, z = [d / 2 for d in dim]
    me.from_pydata([(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)], [],
                   [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    me.materials.append(m)
    o = objeto(nome, me)
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    return o


def cacos(centro, raio, n, cores, tam=(.5, 1.6), seed=1, nome="Debris_Chunk"):
    r = random.Random(seed)
    for i in range(n):
        p = Vector(centro) + Vector([r.uniform(-1, 1) * a for a in raio])
        d = r.uniform(*tam)
        cubo(nome, p, (d, d * r.uniform(.5, 1), d * r.uniform(.5, 1)), mat("caco" + (c := r.choice(cores)), c),
             [r.uniform(0, 360) for _ in range(3)])


def fita(pts, larg, m, nome="Wind_Ribbon"):
    """Fita curva que afina nas pontas."""
    cu = bpy.data.curves.new(nome, "CURVE")
    cu.dimensions = "3D"
    s = cu.splines.new("NURBS")
    s.points.add(len(pts) - 1)
    s.use_endpoint_u = True
    s.order_u = 4
    for i, (p, q) in enumerate(zip(s.points, pts)):
        p.co = (*q, 1)
        p.radius = math.sin(math.pi * (i + .15) / (len(pts) - .7)) ** .7
    cu.bevel_depth = larg
    cu.resolution_u = 16
    cu.materials.append(m)
    return objeto(nome, cu)


def ceu(topo, base, meio=.5, ambiente=("#dfe9ff", .75)):
    """Gradiente só para a câmera; a luz ambiente é neutra."""
    w = bpy.data.worlds.new("W")
    bpy.context.scene.world = w
    w.use_nodes = True
    n, l = w.node_tree.nodes, w.node_tree.links
    n.clear()
    out, mix, a, b = [n.new(t) for t in ("ShaderNodeOutputWorld", "ShaderNodeMixShader", "ShaderNodeBackground", "ShaderNodeBackground")]
    a.inputs[0].default_value, a.inputs[1].default_value = srgb(ambiente[0]), ambiente[1]
    tc, sep, r, lp = [n.new(t) for t in ("ShaderNodeTexCoord", "ShaderNodeSeparateXYZ", "ShaderNodeValToRGB", "ShaderNodeLightPath")]
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = srgb(base), srgb(topo)
    r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = meio - .25, 1
    l.new(tc.outputs["Window"], sep.inputs[0]); l.new(sep.outputs[1], r.inputs[0]); l.new(r.outputs[0], b.inputs[0])
    l.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); l.new(a.outputs[0], mix.inputs[1]); l.new(b.outputs[0], mix.inputs[2])
    l.new(mix.outputs[0], out.inputs[0])


def sol(rot, forca=3.5, cor="#fff3dc", ang=3):
    d = bpy.data.lights.new("Sol", "SUN")
    d.energy, d.color, d.angle = forca, srgb(cor)[:3], math.radians(ang)
    objeto("Key_Sol", d).rotation_euler = [math.radians(a) for a in rot]


def luz(loc, forca, cor, tam=6):
    d = bpy.data.lights.new("Luz", "POINT")
    d.energy, d.color, d.shadow_soft_size = forca, srgb(cor)[:3], tam
    objeto("Light", d).location = loc


def camera(loc, alvo, lente=35, rolar=0):
    d = bpy.data.cameras.new("Cam")
    d.lens, d.clip_end = lente, 5000
    c = objeto("Camera", d)
    q = (Vector(alvo) - Vector(loc)).to_track_quat("-Z", "Y")
    c.matrix_world = Matrix.Translation(loc) @ q.to_matrix().to_4x4() @ Matrix.Rotation(math.radians(rolar), 4, "Z")
    bpy.context.scene.camera = c


def render(saida, larg=640, amostras=24, quadrado=False, meia=False, cru=False):
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    p = bpy.context.preferences.addons["cycles"].preferences
    p.compute_device_type = "OPTIX"
    p.get_devices()
    for d in p.devices:
        d.use = d.type != "CPU"
    s.cycles.device = "GPU"
    s.cycles.samples, s.cycles.use_denoising = amostras, not cru
    s.cycles.filter_width = .01 if cru else 1.5
    s.cycles.max_bounces = 4
    s.cycles.transparent_max_bounces = 12
    s.view_settings.view_transform = "Raw" if cru else "Standard"
    s.render.resolution_x, s.render.resolution_y = larg // 2 if meia else larg, larg if quadrado else larg * 9 // 16
    s.render.image_settings.file_format = "PNG"
    s.render.filepath = str(saida)
    bpy.ops.render.render(write_still=True)
