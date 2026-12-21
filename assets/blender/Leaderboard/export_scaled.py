"""Re-exports the kit's baked mesh at real size (x7 -> ~28.7 studs tall).
blender -b Leaderboard.blend --python export_scaled.py -- <out.fbx>"""
import sys
import bpy
from mathutils import Matrix

out = sys.argv[sys.argv.index("--") + 1]
low = bpy.data.objects["Leaderboard"]
low.data.transform(Matrix.Scale(7.0, 4))
for o in bpy.context.view_layer.objects.selected:
    o.select_set(False)
low.hide_set(False)
low.select_set(True)
bpy.context.view_layer.objects.active = low
bpy.ops.export_scene.fbx(filepath=out, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                         apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y",
                         mesh_smooth_type="FACE", path_mode="COPY", embed_textures=True, bake_space_transform=True)
xs, ys, zs = zip(*[tuple(v.co) for v in low.data.vertices])
print("SCALED_OK", round(max(xs) - min(xs), 2), round(max(zs) - min(zs), 2), round(max(ys) - min(ys), 2))
