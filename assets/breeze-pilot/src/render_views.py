"""Six EEVEE views (transparent PNG), composed later by compose_sheet.py. The .blend is written by rig_breeze.py. args: -- outdir [views,comma,separated]"""
import bpy, sys, os, math
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig_breeze as R
av = sys.argv[sys.argv.index('--') + 1:]
out, only = av[0], (av[1].split(',') if len(av) > 1 else None)
sc, rig, *_ = R.setup()
rig.data.pose_position = 'REST'  # the modelled shape, exact in-game bounds
sc.frame_set(20)  # only the VFX depend on it
sc.render.engine = 'BLENDER_EEVEE'
sc.eevee.taa_render_samples = 32
sc.render.film_transparent = True
sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x, sc.render.resolution_y = 1280, 960
w = bpy.data.worlds.new('W')
sc.world = w
w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (.35, .4, .46, 1)
sun = bpy.data.objects.new('Key', bpy.data.lights.new('Key', 'SUN'))
sun.data.energy, sun.data.angle = 2.6, .6
sun.data.use_shadow = False
sc.collection.objects.link(sun)
cam = sc.camera
VIEWS = {'front': (-90, 5), 'rear': (90, 5), 'left': (180, 5), 'right': (0, 5), 'top': (-90, 89.9), 'elev': (-90, 33)}
VIEWS.update({n: (int(n[1:]), 5) for n in only or [] if n[1:].isdigit()})  # extra angles for inspection: a225
for n, (az, el) in VIEWS.items():
    if only and n not in only:
        continue
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
    tgt = Vector((0, 0, 2.95))
    cam.data.type = 'ORTHO' if n == 'top' else 'PERSP'
    cam.data.ortho_scale, cam.data.angle = 10, math.radians(25)
    cam.location = tgt + d * (5 / math.tan(math.radians(12.5)))
    cam.rotation_euler = (tgt - cam.location).to_track_quat('-Z', 'Y').to_euler()
    # key light follows the camera (upper left), as painted on the sheet
    sun.rotation_euler = (cam.rotation_euler.to_matrix() @ Vector((-.35, .45, 1))).to_track_quat('Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(out, n + '.png')
    bpy.ops.render.render(write_still=True)
