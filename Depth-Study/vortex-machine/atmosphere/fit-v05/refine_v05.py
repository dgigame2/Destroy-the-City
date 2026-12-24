"""Reopen the upper flare and seat the visual tip precisely. Nozzle is unchanged."""
import bpy, bmesh, json, sys
from pathlib import Path
from mathutils import Vector
out=Path(sys.argv[-1])
s=bpy.context.scene
art=next(c for c in s.collection.children if c.name.startswith('01-03 |'))
funnel=next(o for o in art.objects if o.name.startswith('01.1'))
def group(prefix):
    return [o for o in art.objects if o.name.startswith(prefix)]
def smooth(a,b,x):
    t=max(0,min(1,(x-a)/(b-a)))
    return t*t*(3-2*t)
def center(pts):
    return sum((p.co for p in pts),Vector())/len(pts)
N=14
sectors=16
assert len(funnel.data.vertices)==2*N*sectors
rows=[[funnel.data.vertices[k*N*sectors+i*sectors+j] for k in (0,1) for j in range(sectors)] for i in range(N)]
centers=[center(rr) for rr in rows]
assert all(b.z>a.z for a,b in zip(centers,centers[1:]))
bottom_before=min(p.co.z for p in rows[0])
top_before=max(v.co.z for v in funnel.data.vertices)
radi=lambda rr,c:max(((p.co.x-c.x)**2+(p.co.y-c.y)**2)**.5 for p in rr)
width_before=radi(rows[-1],centers[-1])
for i,(rr,c) in enumerate(zip(rows,centers)):
    t=i/(N-1)
    expansion=1+.157*smooth(.60,1,t)
    hold=smooth(0,.24,t)
    upper=smooth(.46,1,t)
    # Anchor at zero and release toward the original soft lean as the cone rises.
    dx=c.x*(hold-1)-.046*upper
    dy=c.y*(hold-1)
    dz=(5.184-bottom_before)*(1-smooth(0,.21,t))
    for p in rr:
        p.co.x=c.x+(p.co.x-c.x)*expansion+dx
        p.co.y=c.y+(p.co.y-c.y)*expansion+dy
        p.co.z+=dz
funnel['fit_v05']='Upper 40% flare; +15.7% lip radius. Lower radii unchanged. Lowest rim at the octagonal nozzle center and held within top aperture.'
for ix in (1,2):
    obj=group(f'02.{ix} |')[0]
    gain={1:1.095,2:1.057}[ix]
    c=center(obj.data.vertices)
    for p in obj.data.vertices:
        p.co.x=c.x+(p.co.x-c.x)*gain-.04
        p.co.y=c.y+(p.co.y-c.y)*gain
for ob in group('02.'):
    if 'ionizado' in ob.name:
        gain=1+.055*smooth(7.07,7.8,ob.location.z)
        ob.location.x=ob.location.x*gain-.02*smooth(7.07,7.8,ob.location.z)
        ob.location.y*=gain
metrics={'source':'r04d / atmosphere/refine','tip_min_Z':min(p.co.z for p in rows[0]), 'tip_center_XY':list(center(rows[0]))[:2],
 'lip_Z_before':top_before,'lip_Z_after':max(v.co.z for v in funnel.data.vertices),
 'lip_radius_before':width_before,'lip_radius_after':radi(rows[-1],center(rows[-1])), 'nozzle_changed':False}
assert abs(metrics['tip_center_XY'][0])<1e-6 and abs(metrics['tip_center_XY'][1])<1e-6
assert abs(metrics['lip_Z_before']-metrics['lip_Z_after'])<1e-7
assert abs(metrics['tip_min_Z']-5.184)<1e-6
tris=0
for o in art.objects:
    o.data.update()
    o.data.calc_loop_triangles()
    tris+=len(o.data.loop_triangles)
    b=bmesh.new(); b.from_mesh(o.data)
    assert all(e.is_manifold for e in b.edges),o
    b.free()
assert len(art.objects)==19 and tris==2480
metrics.update(triangles=tris,meshes=len(art.objects))
s.render.filepath='//fit-v05-preview.png'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Atmosphere.blend'))
(out/'Atmosphere_QA.json').write_text(json.dumps(metrics,indent=2),encoding='utf8')
print('FIT V05 READY',metrics,flush=True)
s.render.resolution_percentage=75;s.cycles.samples=12
bpy.ops.render.render(write_still=True)
