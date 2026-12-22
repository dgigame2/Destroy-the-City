# Renders das orbs (Cycles, fundo transparente).
# blender -b Orbs.blend --python render_orbs.py -- still          -> preview/_frente.png e _34.png
# blender -b Orbs.blend --python render_orbs.py -- anim <pasta>   -> 96 quadros do loop
import bpy, math, os, sys
from mathutils import Matrix, Vector

DIR = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(DIR, "preview")
args = sys.argv[sys.argv.index("--") + 1:]; mode = args[0]
sc = bpy.context.scene
NAMES = ["Common", "Rare", "Epic", "BuffXp15", "BuffXp30x15", "BuffXp30", "BuffBuild30", "Storm", "BuffXp3x60"]
sc.render.engine = "CYCLES"; sc.cycles.samples = 64 if mode == "still" else 20; sc.cycles.use_denoising = True
p = bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type = "OPTIX"; p.get_devices()
for d in p.devices: d.use = d.type == "OPTIX"
sc.cycles.device = "GPU"; sc.cycles.transparent_max_bounces = 16; sc.cycles.max_bounces = 3
sc.render.film_transparent = True; sc.render.use_persistent_data = True; sc.view_settings.view_transform = "Standard"
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
if not bg:
    bg = w.node_tree.nodes.new("ShaderNodeBackground"); o = w.node_tree.nodes.new("ShaderNodeOutputWorld"); w.node_tree.links.new(bg.outputs[0], o.inputs[0])
bg.inputs[0].default_value = (.85, .92, 1, 1); bg.inputs[1].default_value = .42
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); sc.collection.objects.link(sun); sun.data.energy = 1.5; sun.data.angle = .2

def halo(root):
    """halo suave: no Roblox e um BillboardGui/ParticleEmitter; aqui um disco com degrade, so na previa"""
    r = 2 * root["orb_scale"]; bpy.ops.mesh.primitive_plane_add(size=r * 3.3); o = bpy.context.object
    m = bpy.data.materials.new("Halo"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N, L = nt.nodes.new, nt.links.new
    tc, ln, mp, e, t, mx, out = N("ShaderNodeTexCoord"), N("ShaderNodeVectorMath"), N("ShaderNodeMapRange"), N("ShaderNodeEmission"), N("ShaderNodeBsdfTransparent"), N("ShaderNodeMixShader"), N("ShaderNodeOutputMaterial")
    ln.operation = "LENGTH"; L(tc.outputs["Object"], ln.inputs[0]); L(ln.outputs["Value"], mp.inputs[0])
    mp.interpolation_type = "SMOOTHERSTEP"
    for i, v in ((1, r * .95), (2, r * 1.6), (3, .42), (4, 0)): mp.inputs[i].default_value = v
    h = root["halo"]; e.inputs[0].default_value = (*[(int(h[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5)], 1)
    L(mp.outputs[0], mx.inputs[0]); L(t.outputs[0], mx.inputs[1]); L(e.outputs[0], mx.inputs[2]); L(mx.outputs[0], out.inputs[0])
    o.data.materials.append(m); o.visible_shadow = o.visible_diffuse = o.visible_glossy = False; return o

for o in bpy.data.objects:   # no jogo CastShadow = false em todas as pecas
    if o.type == "MESH": o.visible_shadow = o.visible_diffuse = o.visible_glossy = False
halos = {n: halo(bpy.data.objects[n + "_OrbRoot"]) for n in NAMES}
def place(az, el, cols, gap):
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    q = (-d).to_track_quat("-Z", "Y"); R, U = q @ Vector((1, 0, 0)), q @ Vector((0, 1, 0))
    cam.rotation_euler = q.to_euler(); cam.location = d * 60
    sun.rotation_euler = (q @ Vector((.45, -.75, -.75))).to_track_quat("-Z", "Y").to_euler()
    rows = -(-len(NAMES) // cols)
    face = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(-e, 3, "X")
    for i, n in enumerate(NAMES):
        root = bpy.data.objects[n + "_OrbRoot"]
        root.delta_location = R * ((i % cols - (cols - 1) / 2) * gap) + U * (((rows - 1) / 2 - i // cols) * gap)
        halos[n].location = root.delta_location - d * (9 + i); halos[n].rotation_euler = q.to_euler()
        for s in ("GlassShell", "ShellCracks") + (("EnergyCore",) if i > 0 else ()):   # viram para a camera, como no jogo
            o = bpy.data.objects.get(n + "_" + s)
            if o: o.rotation_mode = "QUATERNION"; o.rotation_quaternion = face.to_quaternion()
    cam.data.ortho_scale = cols * gap; return rows / cols

if mode == "still":
    for tag, az, el in (("frente", 0, 0), ("34", 38, 22)):
        k = place(az, el, 5, 8.8); sc.render.resolution_x = 3000; sc.render.resolution_y = int(3000 * k)
        sc.frame_set(1); sc.render.filepath = os.path.join(OUT, "_%s.png" % tag); bpy.ops.render.render(write_still=True)
else:
    k = place(0, 12, 5, 8.8); sc.render.resolution_x = 1600; sc.render.resolution_y = int(1600 * k)
    sc.render.filepath = os.path.join(args[1], "f_"); bpy.ops.render.render(animation=True)
