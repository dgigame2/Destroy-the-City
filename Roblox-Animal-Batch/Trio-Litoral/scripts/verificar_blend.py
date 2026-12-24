"""Read-only re-open check for a saved native asset."""
import bpy, sys, json
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from petkit import audit
sc=bpy.context.scene
assert bpy.data.filepath and (sc.frame_start,sc.frame_end,sc.render.fps)==(1,144,24)
a=audit(sc,8000)
packed=any(im.packed_file and im.size[0]==128 and im.size[1]==128 for im in bpy.data.images)
assert a["passed"] and packed
assert sc.camera and len([o for o in sc.objects if o.type=='LIGHT'])==3
assert not [o for o in sc.objects if o.type in {'VOLUME','GREASEPENCIL'}]
p=Path(bpy.data.filepath).parent/'reopen.json'
p.write_text(json.dumps(dict(frame_end=sc.frame_end,loop_delta=a['loop_matrix_error'],triangles=a['triangles'],packed_studs=packed)),encoding='utf-8')

