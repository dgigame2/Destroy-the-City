import bpy,sys
from pathlib import Path
t=Path(sys.argv[-1])
s=bpy.context.scene
for o in s.objects:
    if o.type=='MESH' and o.name[:2] in {'01','02','03','04','05','06','07','08','09'}:
        o.hide_render=True
s.render.filepath=str(t/'head-v13-baseline.png')
bpy.ops.render.render(write_still=True)

