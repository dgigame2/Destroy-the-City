import bpy, sys, json, math, hashlib, struct
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[-2]); out=Path(sys.argv[-1])
out.mkdir(exist_ok=True)
assert not (out/'Maquina_Vortice_Editavel_Loop.blend').exists()
bpy.ops.wm.open_mainfile(filepath=str(root/'v06'/'Maquina_Vortice_Editavel_Loop.blend'))
s=bpy.context.scene
coll=lambda p:next(c for c in s.collection.children if c.name.startswith(p))
emit=coll('04,11 |'); fx=coll('01-03 |'); rings=coll('02b |')
arms, ducts=([o for o in emit.all_objects if o.name.startswith(p)] for p in ('04 ','11 '))
funnel=next(o for o in fx.objects if o.name.startswith('01.1'))
ribbons=[o for o in fx.objects if o.name.startswith(('02.1 |','02.2 |'))]
assert len(ribbons)==2 and len(rings.objects)==12
arms=[o for o in arms if not o.name.startswith(('04 Base','04 Aro pequeno','04 Garfo','04 Pino'))]
ducts=[o for o in ducts if o.name.startswith(('11 Duto continuo','11 Colar'))]
changed=set(arms+ducts+[funnel]+ribbons+list(rings.objects))
assert len(ducts)==8, len(ducts)
def fingerprint(objects):
    dg=bpy.context.evaluated_depsgraph_get(); h=hashlib.sha256()
    for o in sorted(objects,key=lambda q:q.name):
        if o.type!='MESH': continue
        e=o.evaluated_get(dg); me=e.to_mesh()
        h.update(o.name.encode())
        for v in me.vertices:
            h.update(struct.pack('<3d',*(e.matrix_world@v.co)))
        for p in me.polygons:
            h.update(str((p.material_index,tuple(p.vertices))).encode())
        for m in me.materials:
            if m: h.update(repr((m.name,tuple(m.diffuse_color))).encode())
        e.to_mesh_clear()
    return h.hexdigest()
locked=set(s.objects)-changed
s.frame_set(1); bpy.context.view_layer.update()
before=fingerprint(locked)
base_before=fingerprint(coll('12 |').all_objects)
core_before=fingerprint(coll('05-10 |').all_objects)
def smooth(a,b,x):
    t=min(1,max(0,(x-a)/(b-a))); return t*t*(3-2*t)
outlets=json.loads((root/'emitters'/'fit-v06'/'emitter_duct_QA.json').read_text(encoding='utf-8-sig'))['decorative_outlets']
axes=[Vector(q['axis']).normalized() for q in outlets]
tips=[Vector(q['position']) for q in outlets]
def edit(ob,fn):
    if ob.data.users>1: ob.data=ob.data.copy()
    cf=ob.matrix_world.copy(); inv=cf.inverted()
    for v in ob.data.vertices: v.co=inv@fn(cf@v.co)
    ob.data.update()
for ob in arms:
    center=sum((ob.matrix_world@v.co for v in ob.data.vertices),Vector())/len(ob.data.vertices)
    idx=max(range(4),key=lambda i: center.xy.dot(tips[i].xy))
    axis,tip=axes[idx],tips[idx]
    lip=ob.name.startswith('04 Aro laranja'); lens=ob.name.startswith('04 Lente')
    def move(p):
        a=(p-tip).dot(axis)
        offset=axis*.135*smooth(-1.15,-.22,a)
        if lip or lens:
            offset+=(p-tip-axis*a)*(.105 if lip else .045)+axis*a*(.12 if lip else .0)
        return p+offset
    edit(ob,move)
for ob in ducts:
    if not ob.name.startswith(('11 Duto continuo','11 Colar')): continue
    def bend(p):
        # Keep the seated flanges and the tangent ends fixed; only bow the elbow inward/down.
        r=p.xy.length
        t=smooth(1.22,2.14,r)*smooth(1.58,2.40,p.z)
        return p-Vector((p.x/r*.205*t,p.y/r*.205*t,.145*t))
    edit(ob,bend)
centers=[]
N=14; n=16
for i in range(N):
    row=[funnel.data.vertices[k*N*n+i*n+j] for k in (0,1) for j in range(n)]
    c=sum((p.co for p in row),Vector())/len(row);centers.append(c)
    k=1+.095*smooth(.55,1,i/(N-1))
    for p in row:
        p.co.x=(p.co.x-c.x)*k; p.co.y=(p.co.y-c.y)*k
funnel.data.update()
for ob in ribbons:
    c=sum((v.co for v in ob.data.vertices),Vector())/len(ob.data.vertices)
    k=1+.064*smooth(6.8,8.0,max(v.co.z for v in ob.data.vertices))
    for v in ob.data.vertices:
        v.co.x=(v.co.x-c.x)*k;v.co.y=(v.co.y-c.y)*k
    ob.data.update()
for o in rings.objects:
    j,k=map(int,o.name.split()[1].split('.')); idx=k-1
    axis,tip=axes[j-1],tips[j-1]
    r=(.52,.389,.267)[idx]
    width=(.114,.082,.061)[idx]
    depth=(.037,.030,.021)[idx]
    n=24; m=8
    verts=[];faces=[]
    for i in range(n):
        t=math.tau*i/n
        for b in range(m):
            h=math.tau*b/m; rr=r-width/2+width/2*math.cos(h)
            verts.append((rr*math.cos(t),rr*math.sin(t),depth*math.sin(h)))
    for i in range(n):
        for b in range(m):
            a=i*m; c=((i+1)%n)*m; d=(b+1)%m
            faces.append((a+b,c+b,c+d,a+d))
    mat=o.data.materials[0]
    mesh=bpy.data.meshes.new(o.name+' - solid ribbon');mesh.from_pydata(verts,[],faces);mesh.update()
    mesh.materials.append(mat);o.data=mesh
    o.location=tip+axis*(.135+(.36,.74,1.14)[idx])
    mix=next(n for n in mat.node_tree.nodes if n.type=='MIX_SHADER')
    mix.inputs[0].default_value=(.79,.66,.51)[idx]
def loop(frame):
    s.frame_set(frame); dg=bpy.context.evaluated_depsgraph_get()
    return [tuple(o.evaluated_get(dg).matrix_world @ v.co) for o in [funnel,*ribbons] for v in o.data.vertices]
a=loop(1); b=loop(145); s.frame_set(1); bpy.context.view_layer.update()
error=max(math.dist(x,y) for x,y in zip(a,b))
assert error<.0001 and before==fingerprint(locked)
assert base_before==fingerprint(coll('12 |').all_objects)
assert core_before==fingerprint(coll('05-10 |').all_objects)
(out/'fit_and_lock_qa.json').write_text(json.dumps(dict(locked_meshes=sum(o.type=='MESH' for o in locked),locked_hash=before,base_hash=base_before,core_hash=core_before,loop_error=error),indent=2),encoding='utf8')
cams=[o for o in s.objects if o.type=='CAMERA']
cam=lambda prefix:next(o for o in cams if o.name.startswith(prefix+' |'))
s.camera=cam('B')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Maquina_Vortice_Editavel_Loop.blend'))
for shot,prefix in zip(('assembled-front','assembled-oblique','assembled-emitter-front','rear','side','top'),'ABCDEF'):
    s.camera=cam(prefix); s.render.filepath=str(out/(shot+'.png'))
    bpy.ops.render.render(write_still=True)

