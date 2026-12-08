# Estudio de avaliacao (nao entra no export): piso cinza com grade, fundo cinza escuro, luz-chave, rim.
# Rodar depois de reefbreaker.py.
import bpy, bmesh, math, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\Reefbreaker"
sc = bpy.data.scenes["Reefbreaker"]
for o in [o for o in sc.objects if o.name.startswith("Studio_")]:
    bpy.data.objects.remove(o, do_unlink=True)
def add(name, data):
    o = bpy.data.objects.new("Studio_" + name, data); sc.collection.objects.link(o); return o

def flat(name, v, rough=.9):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (v, v, v * 1.04, 1); b.inputs["Roughness"].default_value = rough
    return m
def mesh(name, verts, faces, mat):
    me = bpy.data.meshes.new("Studio_" + name); me.from_pydata(verts, [], faces); me.materials.append(mat); return add(name, me)
S = 60
mesh("Floor", [(-S, -S, -.02), (S, -S, -.02), (S, S, -.02), (-S, S, -.02)], [(0, 1, 2, 3)], flat("Studio_FloorMat", .10))
verts, faces = [], []
for i in range(-20, 21):
    for a, b, c, d in ((i - .012, -20, i + .012, 20), (-20, i - .012, 20, i + .012)):
        n = len(verts); z = -.012 if b == -20 else -.011
        verts += [(a, b, z), (c, b, z), (c, d, z), (a, d, z)]; faces.append((n, n + 1, n + 2, n + 3))
mesh("Grid", verts, faces, flat("Studio_GridMat", .17))

w = bpy.data.worlds.get("Studio_World") or bpy.data.worlds.new("Studio_World"); w.use_nodes = True
nt = w.node_tree; nt.nodes.clear()
out = nt.nodes.new("ShaderNodeOutputWorld"); mix = nt.nodes.new("ShaderNodeMixShader"); lp = nt.nodes.new("ShaderNodeLightPath")
amb, back = nt.nodes.new("ShaderNodeBackground"), nt.nodes.new("ShaderNodeBackground")
amb.inputs[0].default_value = (.72, .62, .54, 1); amb.inputs[1].default_value = .45
back.inputs[0].default_value = (.075, .078, .085, 1)
nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); nt.links.new(amb.outputs[0], mix.inputs[1]); nt.links.new(back.outputs[0], mix.inputs[2])
nt.links.new(mix.outputs[0], out.inputs[0]); sc.world = w

aim = lambda o, t: setattr(o, "rotation_euler", (Vector(t) - o.location).to_track_quat("-Z", "Y").to_euler())
def light(name, kind, loc, energy, color, size=None):
    l = bpy.data.lights.new("Studio_" + name, kind); l.energy = energy; l.color = color
    if kind == "AREA": l.size = size
    if kind == "SUN": l.angle = math.radians(12)
    o = add(name, l); o.location = loc; aim(o, (0, 0, 3.0))
light("Key", "SUN", (-3, -5, 10), 2.4, (1, .96, .90))
light("Fill", "AREA", (7, -5, 3), 130, (.9, .93, 1), 5)
light("Rim", "AREA", (3.5, 6, 6), 170, (.78, .88, .95), 2.5)
light("Rim2", "AREA", (-6, 3.5, 2.5), 110, (.78, .90, .95), 2)

cam = add("Cam", bpy.data.cameras.new("Studio_Cam")); cam.data.lens = 70; sc.camera = cam
sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items.keys() else "BLENDER_EEVEE_NEXT"
sc.render.resolution_x, sc.render.resolution_y = 1100, 1100
sc.view_settings.view_transform = "Standard"
for a, v in (("use_raytracing", False), ("use_shadows", True), ("taa_render_samples", 64)):
    if hasattr(sc.eevee, a): setattr(sc.eevee, a, v)

pts = [o.matrix_world @ v.co for o in sc.objects if o.type == "MESH" and not o.name.startswith("Studio_") for v in o.data.vertices]
def shot(name, az, el, fill=.76):
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    q = (-d).to_track_quat("-Z", "Y"); R, U = q @ Vector((1, 0, 0)), q @ Vector((0, 1, 0))
    target = Vector((0, 0, 3.2)); half = 18 / cam.data.lens * fill
    for _ in range(3):
        dist = max((p - target).dot(d) + max(abs((p - target).dot(R)), abs((p - target).dot(U))) / half for p in pts)
        xs = [(p - target).dot(R) / (dist - (p - target).dot(d)) for p in pts]; ys = [(p - target).dot(U) / (dist - (p - target).dot(d)) for p in pts]
        target += R * (max(xs) + min(xs)) / 2 * dist + U * (max(ys) + min(ys)) / 2 * dist
    cam.location = target + d * dist; cam.rotation_euler = q.to_euler()
    sc.render.filepath = os.path.join(DIR, "preview", name + ".png")
    bpy.ops.render.render(write_still=True, scene=sc.name)
for args in (("hero_34", 24, 20), ("front", 0, 8), ("side", 90, 8), ("back_34", 215, 20)):
    shot(*args)
result = {"engine": sc.render.engine}
