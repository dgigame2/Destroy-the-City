# Foto da caixa com fundo transparente: blender -b --factory-startup -P icon.py -- <pasta de saída> <Id> [<Id> ...]
import bpy, math, os, sys
from mathutils import Vector

out, *crates = sys.argv[sys.argv.index("--") + 1:]
here = os.path.dirname(os.path.abspath(__file__))
for crate in crates:
    bpy.ops.wm.open_mainfile(filepath=os.path.join(here, crate.lower(), crate + ".blend"))
    sc = bpy.context.scene
    for ob in [o for o in sc.objects if o.type != "MESH"]:
        bpy.data.objects.remove(ob)
    for m in bpy.data.materials:  # sem brilho branco: cor cheia, como os outros ícones
        b = m.node_tree and m.node_tree.nodes.get("Principled BSDF")
        if b:
            b.inputs["Specular IOR Level"].default_value = 0
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 32
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.resolution_x = sc.render.resolution_y = 1024
    w = bpy.data.worlds.new("icon"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.9, 0.93, 1, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.85
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sun.data.energy = 3.0; sun.data.angle = 0.3
    sun.rotation_euler = (math.radians(38), math.radians(-14), 0); sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.lens = 85
    sc.collection.objects.link(cam); sc.camera = cam
    t, a, p = Vector((0, 0, 2.6)), math.radians(30), math.radians(20)
    cam.location = t + Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p))) * 24
    cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(out, crate + ".png")
    bpy.ops.render.render(write_still=True)

