import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
dg=bpy.context.evaluated_depsgraph_get()
[main,jaw]=[BVHTree.FromObject(next(q for q in bpy.data.objects if q.name.startswith(s)),dg) for s in ('01 |','09 |')]
for y in [0,.1,.2,.29,.33,.353,.385,.419,.452,.484,.52,.547,.566]:
 outs=[]
 for i in range(35):
  z=-.62+i*.011
  ray=Vector((-6,y,z));q=jaw.ray_cast(ray,Vector((1,0,0)))[0];m=main.ray_cast(ray,Vector((1,0,0)))[0]
  if q and (not m or q.x<m.x):outs.append((round(z,3),round(q.x,3)))
 print('Y',y,outs,flush=True)

