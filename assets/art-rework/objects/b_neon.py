# previa do O30 como no motor (Neon + transparencia): frente, lado, topo, 3/4 -> previews/objects/O30_MiniBlackHole.png
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from b_lib import *
name = "O30_MiniBlackHole"
bpy.ops.wm.open_mainfile(filepath=os.path.join(da.ROOT, "objects", name, name + ".blend"))
base = bpy.data.materials[name + "_Mat"]; img = next(n.image for n in base.node_tree.nodes if n.type == "TEX_IMAGE")
def mat(alpha):
    mt = bpy.data.materials.new("neon"); mt.use_nodes = True; nt = mt.node_tree; nt.nodes.clear(); N = nt.nodes.new
    tex = N("ShaderNodeTexImage"); tex.image = img; tex.interpolation = "Closest"
    em, tr, mix, out = N("ShaderNodeEmission"), N("ShaderNodeBsdfTransparent"), N("ShaderNodeMixShader"), N("ShaderNodeOutputMaterial")
    mix.inputs[0].default_value = alpha
    nt.links.new(tex.outputs["Color"], em.inputs["Color"]); nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out.inputs["Surface"])
    mt.surface_render_method = "BLENDED"; mt.use_backface_culling = True; mt.use_transparency_overlap = False
    return mt
for o in bpy.data.objects:
    if o.type != "MESH": continue
    part_ = o.name.split("_")[-1]
    o.data = o.data.copy()
    o.data.materials[0] = mat({"Core": 1.0, "Lens": 0.45, "DiskA": 1.0, "DiskA1": 0.85, "DiskB": 1.0, "DiskB1": 0.8, "Particles": 1.0}[part_])
sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes["Background"]; bg.inputs["Color"].default_value = (0.09, 0.09, 0.11, 1)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = "ORTHO"; cam.data.ortho_scale = 4.6
sc.render.resolution_x = sc.render.resolution_y = 420
tmp = []
for i, (yaw, pitch) in enumerate(((0, 0), (-90, 0), (0, 89.9), (-35, 30))):
    y, p = math.radians(yaw), math.radians(pitch); d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
    cam.location = d * 20; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    f = os.path.join(da.ROOT, "previews", "objects", f"_n{i}.png"); sc.render.filepath = f; bpy.ops.render.render(write_still=True); tmp.append(f)
da.grid(tmp, os.path.join(da.ROOT, "previews", "objects", name + ".png"))
