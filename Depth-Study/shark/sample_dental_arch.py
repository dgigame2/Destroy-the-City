import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
dg=bpy.context.evaluated_depsgraph_get()
o=[next(q for q in bpy.data.objects if q.name.startswith(s)) for s in ('01 |','09 |')]
a,b=[BVHTree.FromObject(q,dg) for q in o]
for y in [0,.1,.2,.3,.4,.5,.6,.68,.74]:
 print('Y',y,[(x, round(z[2],3) if z else None,round(w[2],3) if w else None) for x in [-3.17,-3.1,-3.02,-2.95,-2.88,-2.79,-2.68,-2.57,-2.45,-2.33,-2.18] for z in (a.ray_cast(Vector((x,y,-1.2)),Vector((0,0,1)))[0],) for w in (b.ray_cast(Vector((x,y,.4)),Vector((0,0,-1)))[0],)],flush=True)

