import bpy, bmesh, json, sys
from pathlib import Path
from mathutils import Vector
src, out = map(Path, sys.argv[-2:])
assert src.is_file() and not out.exists()
bpy.ops.wm.open_mainfile(filepath=str(src))
s=bpy.context.scene
muzzle,= [o for o in s.objects if o.name.startswith('Muzzle ')]
liners=[o for o in s.objects if o.name.startswith('Nostril inner ')]
assert len(liners)==2
before=[muzzle.matrix_world@v.co for v in muzzle.data.vertices]
y0=min(v.y for v in before)
affected=[muzzle,*liners]
for o in affected:
    to_world=o.matrix_world.copy()
    to_local=to_world.inverted()
    for v in o.data.vertices:
        p=to_world@v.co
        p.y=y0+(p.y-y0)*.86
        v.co=to_local@p
    o.data.update()
after=[muzzle.matrix_world@v.co for v in muzzle.data.vertices]
assert all(abs(a.x-b.x)<1e-6 and abs(a.z-b.z)<1e-6 for a,b in zip(after,before))
assert abs(min(v.y for v in after)-y0)<1e-6
de=bpy.context.evaluated_depsgraph_get()
tris=0
for o in s.objects:
    if o.type!='MESH': continue
    ev=o.evaluated_get(de)
    m=ev.to_mesh(); m.calc_loop_triangles(); tris+=len(m.loop_triangles)
    bm=bmesh.new();bm.from_mesh(m)
    assert all(e.is_manifold for e in bm.edges),o.name
    bm.free();ev.to_mesh_clear()
assert tris==3672
out.mkdir()
s.render.filepath='//render-'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Cow_Multiview.blend'))
(out/'muzzle-qa.json').write_text(json.dumps(dict(triangles=tris,depth_before=max(v.y for v in before)-y0,depth_after=max(v.y for v in after)-y0,edited=[o.name for o in affected]),indent=2),encoding='utf-8')
for label,name in [('front','01 Front'),('side','02 Side'),('rear','03 Rear'),('top','04 Top'),('three-quarter','05 Presentation')]:
    s.camera=s.objects[name]
    s.render.filepath=str(out/(label+'.png'))
    bpy.ops.render.render(write_still=True)

