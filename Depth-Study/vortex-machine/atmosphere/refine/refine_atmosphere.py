"""Alternative 01-03, fitted from v03 plate. Original module and nozzle untouched."""
import bpy, math, bmesh, json, sys
from pathlib import Path
from mathutils import Vector
from math import sin, pi
s=bpy.context.scene
out=Path(sys.argv[-1])
art=next(c for c in s.collection.children if c.name.startswith('01-03 |'))
tip=5.241
def at(t, curve):
    for (a,v),(b,w) in zip(curve,curve[1:]):
        if t<=b: return v+(w-v)*(t-a)/(b-a)
    return curve[-1][1]
def mod(p,kind,idx=0):
    x,y,z=p
    t=min(max((z-tip)/2.991,0),1)
    zz=tip+(z-tip)*.891
    cx=-.105*sin(2*pi*t)+.055*sin(pi*t)-.035*t*t
    cy=.065*sin(pi*t)*t
    if kind==1:
        scale=at(t,[(0,1),(.23,.96),(.51,.79),(.76,.82),(1,.87)])
        zz+=(.083*x-.183*y)*t**5
    elif kind==2:
        scale=(.924,.926,.894,.892)[idx]
        zz+=(.153,.087,0,0)[idx]+(.032*x-.090*y)*t*t
    else:
        scale=at(t,[(0,1),(.25,.97),(.68,.89),(1,.92)])
    return Vector((scale*x+cx,scale*y+cy,zz))
for o in art.objects:
    if o.name.startswith('01.1'):
        for v in o.data.vertices:v.co=mod(v.co,1)
        for m,a in zip(o.data.materials,[.19,.26,.335,.438,.155]):
            n=m.node_tree.nodes.get('Principled BSDF')
            n.inputs['Alpha'].default_value=a
            m.diffuse_color[3]=a
        o['matched_design']='Shortened optical tip-to-lip span based on three v03 registered views; angled open lip and narrowed mid-body.'
    elif o.name[:4] in ('02.1','02.2','02.3','02.4'):
        ix=int(o.name[3])-1
        for v in o.data.vertices:v.co=mod(v.co,2,ix)
        for j,m in enumerate(o.data.materials):
            cp=m.copy()
            n=cp.node_tree.nodes.get('Principled BSDF')
            a=n.inputs['Alpha'].default_value*(.88,.81,.52,.43)[ix]
            n.inputs['Alpha'].default_value=a
            n.inputs['Emission Strength'].default_value*=(.84,.80,.60,.55)[ix]
            cp.diffuse_color[3]=a
            o.data.materials[j]=cp
    elif o.name.startswith('02.'):
        o.location=mod(o.location,3)
        m=o.data.materials[0]
        if o.name.startswith(('02.06','02.10','02.12')):
            m=m.copy()
            n=m.node_tree.nodes.get('Principled BSDF')
            n.inputs['Emission Strength'].default_value*=1.22
            o.data.materials[0]=m
    o.data.update()
s.camera.location=(4,-12,9.28)
s.camera.rotation_euler=(Vector((0,0,6.29))-s.camera.location).to_track_quat('-Z','Y').to_euler()
s.camera.data.ortho_scale=4.22
s.render.filepath='//atmosphere-refined-hero.png'
bpy.context.view_layer.update()
geo=[]
for o in art.objects:
    o.data.calc_loop_triangles()
    b=bmesh.new(); b.from_mesh(o.data)
    assert all(e.is_manifold for e in b.edges),o.name
    b.free()
    coord=[o.matrix_world@p.co for p in o.data.vertices]
    geo.append((o.name,len(o.data.loop_triangles),min(p.z for p in coord),max(p.z for p in coord)))
assert len(geo)==19
assert abs(max(g[3] for g in geo if g[0].startswith('03.'))-5.201)<.0001
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Atmosphere.blend'))
(out/'Atmosphere_QA.json').write_text(json.dumps({'objects':geo,'tris':sum(g[1] for g in geo),'nozzle_changed':False,'tip_anchor':tip},indent=2),encoding='utf-8')
s.render.resolution_percentage=86;s.cycles.samples=12
bpy.ops.render.render(write_still=True)
