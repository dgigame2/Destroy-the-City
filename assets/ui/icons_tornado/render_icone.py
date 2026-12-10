import bpy, math, os
from mathutils import Vector
OUT = os.path.dirname(__file__)
import sys
NAME, PAL = (sys.argv[sys.argv.index("--") + 1:] + [""])[:2]
sc = max(bpy.data.scenes, key=lambda s: sum(o.type == "MESH" and not o.name.startswith("Studio_") for o in s.objects))
if PAL:
    img = bpy.data.images.load(PAL)
    for m in bpy.data.materials:
        for n in (m.node_tree.nodes if m.node_tree else []):
            if n.type == "TEX_IMAGE": n.image = img
for o in [o for o in sc.objects if o.name.startswith("Studio_") or o.type in ("LIGHT", "CAMERA")]:
    bpy.data.objects.remove(o, do_unlink=True)
def add(n, d):
    o = bpy.data.objects.new(n, d); sc.collection.objects.link(o); return o
w = bpy.data.worlds.new("IconWorld"); w.use_nodes = True
bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (.55, .62, .75, 1); bg.inputs[1].default_value = .62; sc.world = w
_all = [o.matrix_world @ v.co for o in sc.objects if o.type == "MESH" and not o.hide_render for v in o.data.vertices]
CENTER = Vector([(min(p[i] for p in _all) + max(p[i] for p in _all)) / 2 for i in range(3)])
print("MODEL", NAME, sc.name, [o.name for o in sc.objects if o.type == "MESH"])
def light(n, loc, energy, color, size=None):
    l = bpy.data.lights.new(n, "AREA" if size else "SUN"); l.energy = energy; l.color = color
    if size: l.size = size
    o = add(n, l); o.location = loc; o.rotation_euler = (CENTER - o.location).to_track_quat("-Z", "Y").to_euler()
light("Key", (-6, -6, 9), 3.4, (1, .90, .72))
light("Fill", (8, -5, 2), 170, (.75, .88, 1), 5)
light("Rim", (5, 6, 7), 700, (.35, .95, 1), 2)
light("Rim2", (-7, 4, 3), 350, (.55, .70, 1), 2)
pts = [o.matrix_world @ v.co for o in sc.objects if o.type == "MESH" and not o.hide_render for v in o.data.vertices]
cam = add("Cam", bpy.data.cameras.new("Cam")); cam.data.lens = 85; sc.camera = cam
a, e = math.radians(float(__import__("os").environ.get("ICON_AZ", 24))), math.radians(float(__import__("os").environ.get("ICON_EL", 20)))
d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
q = (-d).to_track_quat("-Z", "Y"); R, U = q @ Vector((1, 0, 0)), q @ Vector((0, 1, 0))
t = CENTER.copy(); half = 18 / cam.data.lens * .86
for _ in range(4):
    dist = max((p - t).dot(d) + max(abs((p - t).dot(R)), abs((p - t).dot(U))) / half for p in pts)
    xs = [(p - t).dot(R) / (dist - (p - t).dot(d)) for p in pts]; ys = [(p - t).dot(U) / (dist - (p - t).dot(d)) for p in pts]
    t += R * (max(xs) + min(xs)) / 2 * dist + U * (max(ys) + min(ys)) / 2 * dist
cam.location = t + d * dist; cam.rotation_euler = q.to_euler()
r = sc.render; r.film_transparent = True; r.resolution_x = r.resolution_y = 1024; r.resolution_percentage = 100
r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"; sc.view_settings.exposure = .05
if hasattr(sc.eevee, "taa_render_samples"): sc.eevee.taa_render_samples = 64
r.filepath = os.path.join(OUT, NAME + "_raw.png"); bpy.ops.render.render(write_still=True, scene=sc.name)
