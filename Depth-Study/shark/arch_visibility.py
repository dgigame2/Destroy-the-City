import json
import pathlib
import bpy
from mathutils import Vector
DG=bpy.context.evaluated_depsgraph_get()
S=bpy.context.scene
C=next(q for q in bpy.data.objects if q.name.startswith('CAM | Boca frontal'))
D=(C.matrix_world.to_quaternion() @ Vector((0,0,-1))).normalized()
L=[]
for o in sorted([q for q in bpy.data.objects if q.name.startswith('Arcada ')],key=lambda q:q.name):
    me=o.evaluated_get(DG).data
    me.calc_loop_triangles()
    hits=0
    tries=0
    for tri in me.loop_triangles:
       vv=[o.matrix_world@me.vertices[i].co for i in tri.vertices]
       for bc in [(1/3,1/3,1/3),(.62,.19,.19),(.19,.62,.19),(.19,.19,.62)]:
           pos=sum((v*w for v,w in zip(vv,bc)),Vector((0,0,0)))
           did,P,N,index,which,M=S.ray_cast(DG,pos-D*5,D,distance=5.001)
           hits+=bool(did and which and which.name==o.name)
           tries+=1
    L.append(dict(name=o.name,visible_cells=hits,tested_cells=tries))
P=pathlib.Path(bpy.data.filepath).parent/'visibilidade_frontal.json'
P.write_text(json.dumps(L,indent=2),encoding='utf-8')
print('VISIBLE',sum(x['visible_cells']>0 for x in L),'/',len(L))
print('OCCLUDED',[x['name'] for x in L if not x['visible_cells']])

