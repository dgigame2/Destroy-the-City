# Prints do ChaoUnico.blend (Workbench, sem GPU). Rodar:
#   blender.exe ChaoUnico.blend --background --python render_prev.py
import bpy, math, os
from mathutils import Vector

HERE = os.path.dirname(bpy.data.filepath)
PREV = os.path.join(HERE, "prev")
sc = bpy.context.scene
for o in bpy.data.objects:
    if o.type == 'MESH' and o.data.color_attributes:
        o.data.color_attributes.active_color = o.data.color_attributes[0]
        o.data.color_attributes.render_color_index = 0
for m in bpy.data.materials:
    if m.use_nodes:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE':
                m.node_tree.nodes.active = n
                if n.image and not n.image.has_data:
                    n.image.filepath = "//ChaoGrama.png"
                    n.image.reload()
sc.render.engine = 'BLENDER_WORKBENCH'
sc.display.shading.light = 'STUDIO'
sc.display.shading.show_cavity = True
sc.display.shading.show_object_outline = False
sc.render.film_transparent = False
sc.world = sc.world or bpy.data.worlds.new("W")
sc.display.shading.background_type = 'VIEWPORT'
sc.display.shading.background_color = (0.55, 0.72, 0.85)

cam_data = bpy.data.cameras.new("Cam")
cam = bpy.data.objects.new("Cam", cam_data)
sc.collection.objects.link(cam)
sc.camera = cam
cam_data.clip_end = 40000


def shot(name, loc, look, ortho=None, color='TEXTURE', res=(1600, 1000), wire=False):
    sc.display.shading.color_type = color
    sc.render.resolution_x, sc.render.resolution_y = res
    cam.location = Vector(loc)
    d = Vector(look) - cam.location
    cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    if ortho:
        cam_data.type = 'ORTHO'; cam_data.ortho_scale = ortho
    else:
        cam_data.type = 'PERSP'; cam_data.lens = 30
    sc.render.filepath = os.path.join(PREV, name)
    bpy.ops.render.render(write_still=True)


# Roblox (x, y, z) -> Blender (x, -z, y)
shot("topo_textura.png", (0, -0.01, 9000), (0, 0, 0), ortho=7000, color='TEXTURE', res=(1600, 1500))
shot("topo_zonas.png", (0, -0.01, 9000), (0, 0, 0), ortho=7000, color='VERTEX', res=(1600, 1500))
shot("tres_quartos.png", (-2600, 2600, 1500), (0, -300, 0), color='TEXTURE')
# morro do sudeste (pocket em x~850, z~787) e baía
shot("morro_perto.png", (780, -720, 40), (850, -787, 3), color='VERTEX')
shot("baia_3q.png", (100, -900, 500), (100, -1700, 0), color='VERTEX')
# blocos com cor diferente para ver as costuras
sc.display.shading.color_type = 'RANDOM'
shot("blocos.png", (0, -0.01, 9000), (0, 0, 0), ortho=7000, color='RANDOM', res=(1600, 1500))
print("prints OK")
