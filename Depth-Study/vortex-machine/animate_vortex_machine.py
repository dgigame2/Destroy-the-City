import bpy, sys, math, json
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[-1])
base=p/'Maquina_Vortice_Editavel.blend'
dst=p/'Maquina_Vortice_Editavel_Loop.blend'
assert base.is_file() and not dst.exists()
bpy.ops.wm.open_mainfile(filepath=str(base))
s=bpy.context.scene
group=next(c for c in s.collection.children if c.name.startswith('01-03 |'))
targets=sorted([o for o in group.all_objects if o.type=='MESH' and o.name.startswith(('01.','02.'))],key=lambda o:o.name)
assert len(targets)==17
loops=bpy.data.collections.new('91 | Movimento decorativo');s.collection.children.link(loops)
helpers=[]
for name,match,turns in [
 ('Vórtice: 1 volta',lambda o:o.name.startswith('01.'),1),
 ('Fitas de vento: 2 voltas',lambda o:o.name.startswith(('02.1 ','02.2 ','02.3 ','02.4 ')),2),
 ('Partículas: 3 voltas',lambda o:o.name.startswith('02.') and not o.name.startswith(('02.1 ','02.2 ','02.3 ','02.4 ')),3)]:
 selected=[o for o in targets if match(o)];assert selected, name
 empty=bpy.data.objects.new(name,None);loops.objects.link(empty);empty.empty_display_size=.15
 for ob in selected:
  cf=ob.matrix_world.copy();ob.parent=empty;ob.matrix_world=cf
 f=empty.driver_add('rotation_euler',2)
 f.driver.type='SCRIPTED';f.driver.expression=f'(frame - 1) * {turns*math.tau/144:.15f}'
 helpers.append((empty,selected))
s.render.fps=24;s.frame_start=1;s.frame_end=144
def snapshot(frame):
 s.frame_set(frame);dg=bpy.context.evaluated_depsgraph_get()
 verts=[]
 for o in targets:
  ob=o.evaluated_get(dg);me=ob.to_mesh()
  verts.append(ob.matrix_world@me.vertices[min(len(me.vertices)-1,7)].co)
  ob.to_mesh_clear()
 return verts
a=snapshot(1);b=snapshot(37);c=snapshot(145)
worst=max((x-y).length for x,y in zip(a,c))
assert worst<1e-5,worst
assert max((x-y).length for x,y in zip(a,b))>.3
s.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(dst))
(p/'loop_qa.json').write_text(json.dumps({'duration_s':6,'fps':24,'frame_range':[1,144],'mesh_count':len(targets),'max_join_error':worst},indent=2),encoding='utf-8')
print('VFX_LOOP_OK',dst,worst,flush=True)

