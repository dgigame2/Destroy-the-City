import bpy, sys, json, math, hashlib, struct
from pathlib import Path
from mathutils import Vector,Quaternion
root=Path(sys.argv[-2]);out=Path(sys.argv[-1]);out.mkdir(exist_ok=True);assert not (out/'Maquina_Vortice_Editavel_Loop.blend').exists()
bpy.ops.wm.open_mainfile(filepath=str(root/'v07c'/'Maquina_Vortice_Editavel_Loop.blend'))
s=bpy.context.scene; s.frame_set(1);bpy.context.view_layer.update()
coll=lambda p:next(c for c in s.collection.children if c.name.startswith(p))
emit=coll('04,11 |'); fx=coll('01-03 |');rings=coll('02b |')
funnel=next(o for o in fx.objects if o.name.startswith('01.1'))
ducts=[o for o in emit.all_objects if o.name.startswith('11 Duto continuo')]
bezels=[o for o in emit.all_objects if o.name.startswith('04 Aro laranja')]
assert len(ducts)==len(bezels)==4 and len(rings.objects)==12
locked=set(s.objects)-{funnel,*ducts,*bezels,*rings.objects}
prev=(root/'refine_silhouette_v07c.py').read_text(encoding='utf-8-sig')
for a,b in [('def fingerprint','locked=set'),('def smooth','outlets='),('def edit','for ob in arms:')]:
    start=prev.index(a);exec(prev[start:prev.index(b,start)])
before={p:fingerprint(coll(p).all_objects) for p in ('12 |','05-10 |')}
other=fingerprint(locked)
outlets=json.loads((root/'emitters'/'fit-v06'/'emitter_duct_QA.json').read_text(encoding='utf-8-sig'))['decorative_outlets']
axes=[Vector(q['axis']).normalized() for q in outlets]
tips=[Vector(q['position']) for q in outlets]
for o in ducts:
    def lift(p):
        r=p.xy.length
        return p+Vector((0,0,.076*smooth(1.28,2.20,r)*smooth(1.72,2.51,p.z)))
    edit(o,lift)
for o in bezels:
    c=sum((o.matrix_world@v.co for v in o.data.vertices),Vector())/len(o.data.vertices)
    i=max(range(4),key=lambda j:c.xy.dot(tips[j].xy));a=axes[i]
    edit(o,lambda p: c+a*((p-c).dot(a)*1.115+.028)+((p-c)-a*(p-c).dot(a))*1.03)
for o in rings.objects:
    j,k=map(int,o.name.split()[1].split('.'));a=axes[j-1]
    tangent=Vector((0,0,1)).cross(a).normalized()
    axis=Quaternion(tangent,math.radians(-2.0))@a
    o.location-=a*(.026+.025*(k-1))
    o.rotation_mode='QUATERNION';o.rotation_quaternion=axis.to_track_quat('Z','Y')
cams=[o for o in s.objects if o.type=='CAMERA']
cam=lambda prefix:next(o for o in cams if o.name.startswith(prefix+' |'))
right=cam('C').matrix_world.to_quaternion()@Vector((1,0,0))
right.z=0; right.normalize()
pivot=Vector((0,0,5.184))
q=Quaternion(Vector((0,0,1)).cross(-right),math.radians(.95))
rv=list(funnel.data.vertices);n=16;rows=14
for i in range(rows):
    row=[rv[k*rows*n+i*n+j] for k in (0,1) for j in range(n)]
    c=sum((v.co for v in row),Vector())/len(row)
    gain=.016*smooth(.78,1,i/(rows-1))
    for v in row:
        d=v.co-c; d.z=0
        v.co=pivot+q@(v.co+gain*d-pivot)
funnel.data.update()
def geometry_at(frame):
    s.frame_set(frame);bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    ob=funnel.evaluated_get(dg);me=ob.to_mesh()
    vs=[ob.matrix_world@v.co for v in me.vertices];ob.to_mesh_clear()
    return vs
a=geometry_at(1);b=geometry_at(145);s.frame_set(1);bpy.context.view_layer.update()
err=max((x-y).length for x,y in zip(a,b))
assert err<1e-5 and other==fingerprint(locked)
assert before=={p:fingerprint(coll(p).all_objects) for p in before}
(out/'fit_and_lock_qa.json').write_text(json.dumps(dict(locked_meshes=sum(o.type=='MESH' for o in locked),locked_hash=other,base_and_core=before,loop_error=err),indent=2))
s.camera=cam('B')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Maquina_Vortice_Editavel_Loop.blend'))
for shot,prefix in zip(('assembled-front','assembled-oblique','assembled-emitter-front','rear','side','top'),'ABCDEF'):
    s.camera=cam(prefix);s.render.filepath=str(out/(shot+'.png'))
    bpy.ops.render.render(write_still=True)

