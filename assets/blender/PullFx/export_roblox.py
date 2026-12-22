"""Junta as 6 pecas num FBX so (um Model no Roblox). blender -b PullFx.blend --python export_roblox.py"""
import os, bpy
HERE = os.path.dirname(os.path.abspath(__file__))
NAMES = ["WindRibbon_Short", "WindRibbon_Long", "ChargeSpiral", "ReleaseSpiral", "ShockWave", "ShockWave_Threads"]
for o in bpy.context.scene.objects:
    o.select_set(False)
for n in NAMES:
    o = bpy.data.objects[n]
    o.data.name = n
    o.data.materials.clear()  # as texturas sobem a parte (SurfaceAppearance)
    o.select_set(True)
    print(n, len(o.data.polygons), tuple(round(v, 4) for v in o.dimensions), len(o.data.uv_layers))
bpy.ops.export_scene.fbx(filepath=os.path.join(HERE, "PullFx.fbx"), use_selection=True, object_types={"MESH"}, bake_space_transform=True,
                         apply_scale_options="FBX_SCALE_UNITS", bake_anim=False)
