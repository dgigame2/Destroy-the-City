import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath="../personagem/bacon.obj",use_split_groups=True)
for o in bpy.data.objects:
  v=[o.matrix_world@x.co for x in o.data.vertices];print("P",o.name,[[round(f(p[i] for p in v),2) for i in range(3)] for f in (min,max)])
