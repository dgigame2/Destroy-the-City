"""Before / after previews: imports the OLD Leaderboard.fbx (colour + normal map, as the SurfaceAppearance had it)
and the NEW Leaderboard_v2.fbx (palette), renders both with the same cameras and light, and writes
preview/antes_<view>.png, preview/depois_<view>.png and preview/comparar_<view>.png (side by side).
Backface culling is on, like Roblox.  blender -b --factory-startup --python Leaderboard_v2_preview.py [-- view ...]
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "preview")
W, H = 960, 640

# view -> (camera position, look-at, focal mm) in Blender coords (front = -Y, up = +Z, studs)
VIEWS = {
    "fileiras": ((8.5, -8.0, 19.5), (2.2, -0.5, 21.2), 40),   # print 38: top rows from the right
    "trofeu": ((-4.2, -5.6, 31.6), (-7.2, -0.9, 27.6), 40),   # print 39: trophy from above
    "holofotes": ((-6.0, -16.0, 2.6), (3.0, -6.0, 2.6), 28),  # print 40: spotlights + plinth band
    "geral": ((17.0, -50.0, 15.0), (0.0, -1.0, 13.0), 38),    # overall
    "costas": ((-16.0, 40.0, 14.0), (0.0, 0.0, 13.0), 38),    # back (holes / flipped faces)
}


def setup_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = W, H
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Standard"
    sc.eevee.taa_render_samples = 32
    world = bpy.data.worlds.new("Sky")
    sc.world = world
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.55, 0.7, 0.95, 1)
    bg.inputs["Strength"].default_value = 0.9
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.2
    sun.data.angle = math.radians(3)
    sun.rotation_euler = (math.radians(50), 0, math.radians(-30))
    sc.collection.objects.link(sun)
    ground = bpy.data.meshes.new("Ground")
    ground.from_pydata([(-200, -200, 0), (200, -200, 0), (200, 200, 0), (-200, 200, 0)], [], [(0, 1, 2, 3)])
    g = bpy.data.objects.new("Ground", ground)
    gm = bpy.data.materials.new("GroundMat")
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.75, 0.77, 0.8, 1)
    ground.materials.append(gm)
    sc.collection.objects.link(g)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    return sc, cam


def import_model(fbx, color, normal=None):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=fbx)
    objs = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    mat = bpy.data.materials.new("Preview")
    mat.use_backface_culling = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.6
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(color)
    tex.interpolation = "Linear"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if normal:
        nimg = bpy.data.images.load(normal)
        nimg.colorspace_settings.name = "Non-Color"
        nt2 = nt.nodes.new("ShaderNodeTexImage")
        nt2.image = nimg
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(nt2.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(mat)
    return objs


def aim(cam, pos, target, lens):
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    cam.data.clip_start = 0.1


def render_all(sc, cam, prefix, views):
    for v in views:
        aim(cam, *VIEWS[v])
        sc.render.filepath = os.path.join(OUT, f"{prefix}_{v}.png")
        bpy.ops.render.render(write_still=True)


def side_by_side(views):
    for v in views:
        a = bpy.data.images.load(os.path.join(OUT, f"antes_{v}.png"))
        b = bpy.data.images.load(os.path.join(OUT, f"depois_{v}.png"))
        pa = np.array(a.pixels[:]).reshape(H, W, 4)
        pb = np.array(b.pixels[:]).reshape(H, W, 4)
        gap = np.ones((H, 12, 4))
        out = np.concatenate([pa, gap, pb], axis=1)
        img = bpy.data.images.new(f"cmp_{v}", out.shape[1], H)
        img.pixels = out.ravel()
        img.filepath_raw = os.path.join(OUT, f"comparar_{v}.png")
        img.file_format = "PNG"
        img.save()


if __name__ == "__main__":
    views = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(VIEWS)
    os.makedirs(OUT, exist_ok=True)
    sc, cam = setup_scene()
    old = import_model(os.path.join(HERE, "Leaderboard.fbx"), os.path.join(HERE, "Leaderboard_Color.png"),
                       os.path.join(HERE, "Leaderboard_Normal.png"))
    render_all(sc, cam, "antes", views)
    for o in old:
        bpy.data.objects.remove(o)
    import_model(os.path.join(HERE, "Leaderboard_v2.fbx"), os.path.join(HERE, "Leaderboard_v2_Palette.png"))
    render_all(sc, cam, "depois", views)
    side_by_side(views)
    print("PREVIEW_OK")
