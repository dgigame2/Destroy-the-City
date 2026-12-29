# Explosão estilizada em quadros (flipbook 6x6) para os Objetos: bolas de fogo com ruído que esfriam até virar fumaça.
# Uso: blender -b --factory-startup -P explosao.py -- [quadros a renderizar, ex.: 1 5 9]
import bpy, sys, os, random, math
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "preview", "explosao"); os.makedirs(OUT, exist_ok=True)
FRAMES = 36; rnd = random.Random(7)
only = [int(a) for a in sys.argv[sys.argv.index("--") + 1:]] if "--" in sys.argv else range(1, FRAMES + 1)
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.frame_end = FRAMES; S.render.fps = 30

def shader():
    m = bpy.data.materials.new("Fogo"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes.new; L = nt.links.new
    info = N("ShaderNodeObjectInfo"); sep = N("ShaderNodeSeparateColor"); L(info.outputs["Color"], sep.inputs[0])  # r=calor g=dissolve
    geo = N("ShaderNodeNewGeometry"); dot = N("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"; dot.inputs[1].default_value = Vector((-.35, -.45, .82)).normalized(); L(geo.outputs["Normal"], dot.inputs[0])
    tc = N("ShaderNodeTexCoord"); no = N("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 1.7; no.inputs["Detail"].default_value = 1; L(tc.outputs["Object"], no.inputs["Vector"])
    def math_(op, a, b):
        n = N("ShaderNodeMath"); n.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L(v, n.inputs[i])
        return n.outputs[0]
    v = math_("ADD", sep.outputs[0], math_("MULTIPLY", dot.outputs["Value"], .17)); v = math_("ADD", v, math_("MULTIPLY", math_("SUBTRACT", no.outputs[0], .5), .16))
    r = N("ShaderNodeValToRGB"); L(v, r.inputs[0]); r.color_ramp.interpolation = "EASE"; el = r.color_ramp.elements
    lin = lambda h: tuple((c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))) + (1,)
    stops = [(0, "3d3350"), (.10, "473b5a"), (.15, "6a5b78"), (.22, "7b6a88"), (.27, "a693a8"), (.33, "bba9b8"), (.38, "a3200f"), (.46, "d5280c"), (.50, "ff5a08"), (.61, "ff7d0c"), (.65, "ffb41a"), (.76, "ffd23a"), (.80, "fff3b0"), (.93, "ffffff")]
    while len(el) < len(stops): el.new(.5)
    for e, (p, c) in zip(el, stops): e.position = p; e.color = lin(c)
    em = N("ShaderNodeEmission"); L(r.outputs[0], em.inputs[0]); tr = N("ShaderNodeBsdfTransparent"); mix = N("ShaderNodeMixShader")
    n2 = N("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 1.25; n2.inputs["Detail"].default_value = 1.5; L(tc.outputs["Object"], n2.inputs["Vector"])
    L(math_("GREATER_THAN", n2.outputs[0], sep.outputs[1]), mix.inputs[0]); L(tr.outputs[0], mix.inputs[1]); L(em.outputs[0], mix.inputs[2])
    L(mix.outputs[0], N("ShaderNodeOutputMaterial").inputs[0]); m.surface_render_method = "DITHERED"; m.use_backface_culling = True
    return m
M = shader()
tex = bpy.data.textures.new("Nuvem", "CLOUDS"); tex.noise_scale = .62; tex.noise_depth = 0
def ball(n, stretch=None):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=1); o = bpy.context.object; o.name = n; bpy.ops.object.shade_smooth(); o.data.materials.append(M)
    if stretch is None:
        d = o.modifiers.new("Ruido", "DISPLACE"); d.texture = tex; d.strength = .5; d.mid_level = .45; d.texture_coords = "OBJECT"
        e = bpy.data.objects.new(n + " vento", None); S.collection.objects.link(e); d.texture_coords_object = e
        a = Vector([rnd.uniform(-9, 9) for _ in range(3)])
        for f in (1, FRAMES): e.location = a + Vector((0, 0, -(f - 1) * .035)); e.keyframe_insert("location", frame=f)
    return o
def key(o, f, p, s, heat, gone):
    o.location = p; o.scale = s if isinstance(s, tuple) else (s,) * 3; o.color = (heat, gone, 0, 1)
    for path in ("location", "scale", "color"): o.keyframe_insert(path, frame=f)
def out(t): return 1 - (1 - t) ** 3.2
# bolas: saem rápido, freiam, sobem devagar; esfriam em tempos diferentes
for i in range(34):
    a = 2 * math.pi * i * .618; lift = rnd.random(); ring = i < 14
    d = Vector((math.cos(a), math.sin(a) * .8, .12 + .15 * lift)) if ring else Vector((math.cos(a) * .75, math.sin(a) * .6, .35 + lift * 1.05))
    reach = rnd.uniform(1.25, 1.75) if ring else rnd.uniform(.35, 1.45); big = rnd.uniform(.36, .52) if ring else rnd.uniform(.5, .82)
    o = ball(f"Bola {i}"); late = rnd.uniform(0, 1.5); cool = rnd.uniform(.85, 1.2)
    for f in range(1, FRAMES + 1):
        t = max(0, f - 1 - late) / (FRAMES - 1); p = d * reach * (.12 + .88 * out(min(1, t * 2.1))) * (1 + .28 * t) + Vector((0, 0, .8 * t))
        s = big * (.35 + .75 * out(min(1, t * 3.4))) * max(.001, 1 - 1.02 * (max(0, t - .3 - .16 * lift) / (.68 - .16 * lift)) ** 1.35); q = t * cool
        heat = 1.05 - 1.05 * min(1, q / .27) * .62 - .25 * min(1, max(0, q - .27) / .24); gone = .0
        key(o, f, p, s if t > 0 or late < .3 else .001, heat, gone)
# estilhaços de luz: riscos que saem na frente e somem
for i in range(11):
    a = math.pi * (i + rnd.uniform(.1, .9)) / 11; d = Vector((math.cos(a), -.1, math.sin(a) * .95 + .08)).normalized(); o = ball(f"Risco {i}", 1)
    o.rotation_euler = d.to_track_quat("X", "Z").to_euler(); far = rnd.uniform(2.1, 2.6)
    for f in range(1, FRAMES + 1):
        t = min(1, (f - 1) / rnd.uniform(9.5, 10)); L_ = .75 * math.sin(math.pi * min(1, .15 + t * .85))
        key(o, f, d * far * (.15 + .75 * out(t)), (max(.001, L_), max(.001, .085 * (1 - t)), max(.001, .085 * (1 - t))) if t < 1 else .001, .95 - .4 * t, 0)
cam = bpy.data.cameras.new("Camera"); co = bpy.data.objects.new("Camera", cam); S.collection.objects.link(co); cam.type = "ORTHO"; cam.ortho_scale = 5.7
co.location = (0, -12, 4.2); co.rotation_euler = (Vector((0, 0, 1.2)) - co.location).to_track_quat("-Z", "Y").to_euler(); S.camera = co
R = S.render; R.engine = "BLENDER_EEVEE"; R.film_transparent = True; R.resolution_x = R.resolution_y = 384; S.eevee.taa_render_samples = 16; S.view_settings.view_transform = "Standard"; R.image_settings.color_mode = "RGBA"
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "Explosao.blend"), compress=True)
for f in only: S.frame_set(f); R.filepath = os.path.join(OUT, f"{f:02}.png"); bpy.ops.render.render(write_still=True)
