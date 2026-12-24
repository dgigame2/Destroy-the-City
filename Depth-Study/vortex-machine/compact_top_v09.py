import bpy,sys,math,json,hashlib,struct
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[-2]);out=Path(sys.argv[-1]);out.mkdir(exist_ok=False)
bpy.ops.wm.open_mainfile(filepath=str(root/'v08b'/'Maquina_Vortice_Editavel_Loop.blend'))
s=bpy.context.scene;s.frame_set(1);bpy.context.view_layer.update()
coll=lambda p:next(c for c in s.collection.children if c.name.startswith(p))
fx=coll('01-03 |'); core=coll('05-10 |'); arms=coll('04,11 |'); rings=coll('02b |')
bez=[o for o in arms.all_objects if o.name.startswith('04 Aro laranja')]
ao=[o for o in arms.all_objects if o.name.startswith('04 ')]
co=[o for o in core.all_objects if o.name.startswith(('05.','06.'))]
noz=[o for o in fx.objects if o.name.startswith('03.')]
funnel=next(o for o in fx.objects if o.name.startswith('01.1'))
assert [len(x) for x in (ao,bez,co,noz,rings.objects)]==[100,4,50,2,12]
prev=(root/'refine_silhouette_v07c.py').read_text(encoding='utf-8-sig')
for a,b in [('def fingerprint','locked=set'),('def smooth','outlets='),('def edit','for ob in arms:')]:
    start=prev.index(a);exec(prev[start:prev.index(b,start)])
lock=set(s.objects)-{*ao,*co,*noz,*rings.objects,funnel}
before=fingerprint(lock)
old=json.loads((root/'emitters'/'fit-v06'/'emitter_duct_QA.json').read_text(encoding='utf-8-sig'))['decorative_outlets']
frames=[]
for k in old:
    radial=Vector((*k['position'][:2],0)).normalized()
    lateral=Vector((0,0,1)).cross(radial)
    a=Vector(k['axis']).normalized()
    b=(radial+Vector((0,0,1))).normalized()
    m=.98*radial+Vector((0,0,4.17))
    frames.append((radial,lateral,a,b,m,m-Vector((0,0,.12))))
metrics=[]
outlet={}
for o in ao:
    cn=sum((o.matrix_world@v.co for v in o.data.vertices),Vector())/len(o.data.vertices)
    i=max(range(4),key=lambda k:cn.dot(frames[k][0]))
    r,u,a,b,m,m2=frames[i]
    flange=o.name.startswith('04 Aro laranja')
    lens=o.name.startswith('04 Lente')
    body=o.name.startswith('04 Carca')
    support=o.name.startswith(('04 Garfo','04 Pino','04 Aro pequeno','04 Base','04 Encaixe','04 C'))
    def shape(p):
        pp=p-m
        t=pp.dot(a)
        cross_h=pp.dot(u)
        cross_v=pp.dot(a.cross(u))
        thick=(1.22 if flange else 1.20 if lens else 1.39)
        zthick=(thick if flange or lens else 1.31)
        if body:
            # The rear shell extends into the collar; the front face retains its chamfer.
            t-=.35*(1-smooth(.48,.98,t))
        if flange: 
            mid=(cn-m).dot(a)
            t=mid+1.42*(t-mid)
        return m2+b*(.755*t)+u*(thick*cross_h)+b.cross(u)*(zthick*cross_v)
    edit(o,shape)
    if lens:
        vs=[o.matrix_world@v.co for v in o.data.vertices]
        end=max((v-m2).dot(b) for v in vs)
        outlet[i]=(m2+b*end,b)
    if flange:
        original=(cn-m).dot(a)
        vs=[o.matrix_world@v.co for v in o.data.vertices]
        metrics.append((i,original,(sum(vs,Vector())/len(vs)-m2).dot(b)))
for o in co:
    def collar(p):
        w=smooth(3.88,4.43,p.z)
        radius=p.xy.length
        factor=1+.14*smooth(.80,1.43,radius)
        band=o.name.startswith(('05.C','05.D'))
        if band: factor+=.026
        z=p.z-.125*w + (.25*(p.z-4.188) if band else 0)
        return Vector((p.x*factor,p.y*factor,z))
    edit(o,collar)
for o in noz:
    def socket(p):
        r=p.xy.length
        k=1+.25*smooth(.37,.85,r)+.045
        # Widen the solid foot and keep the hole open around the funnel.
        return Vector((p.x*k,p.y*k,p.z-.115-.052*smooth(4.63,5.20,p.z)))
    edit(o,socket)
edit(funnel,lambda p:p-Vector((0,0,.167*(1-smooth(5.20,6.67,p.z)))))
for o in rings.objects:
    j,k=map(int,o.name.split()[1].split('.'));idx=k-1
    tip,axis=outlet[j-1]
    if o.data.users>1:o.data=o.data.copy()
    mat=o.data.materials[0]
    n=14;v=[];f=[]
    outer=(.535,.422,.30)[idx]
    inner=outer-(.144,.115,.086)[idx]
    depth=(.080,.060,.044)[idx]
    for rr,z in [(outer,0),(outer-.025,depth/2),(inner+.025,depth/2),(inner,0),(inner+.025,-depth/2),(outer-.025,-depth/2)]:
        for t in range(n):
            h=math.tau*t/n
            v.append((rr*math.cos(h),rr*math.sin(h),z))
    for a in range(6):
        for i in range(n):
            k1=a*n; k2=((a+1)%6)*n;j1=(i+1)%n
            f.append((k1+i,k1+j1,k2+j1,k2+i))
    mesh=bpy.data.meshes.new(o.name+' - faceted disc')
    mesh.from_pydata(v,[],f);mesh.update();mesh.materials.append(mat);o.data=mesh
    o.location=tip+axis*(.21,.47,.73)[idx];o.rotation_mode='QUATERNION';o.rotation_quaternion=axis.to_track_quat('Z','Y')
def geom(frame):
    s.frame_set(frame);bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get(); e=funnel.evaluated_get(dg); me=e.to_mesh()
    data=[e.matrix_world@v.co for v in me.vertices];e.to_mesh_clear();return data
a=geom(1);b=geom(145);s.frame_set(1);bpy.context.view_layer.update()
lo=max((x-y).length for x,y in zip(a,b))
assert lo<1e-5 and before==fingerprint(lock)
assert len(metrics)==4 and len(outlet)==4
(out/'fit_and_lock_qa.json').write_text(json.dumps(dict(body_cross_section_width_increase=.39,body_cross_section_height_increase=.31,axial_scale=.755,emitter_angle=45,mount_drop=.12,locked_meshes=sum(o.type=='MESH' for o in lock),locked_hash=before,loop_error=lo,bezel_centers=metrics),indent=2))
cams=[o for o in s.objects if o.type=='CAMERA']
cam=lambda pre:next(o for o in cams if o.name.startswith(pre+' |'))
s.camera=cam('B')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Maquina_Vortice_Editavel_Loop.blend'))
for shot,prefix in zip(('assembled-front','assembled-oblique','assembled-emitter-front','rear','side','top'),'ABCDEF'):
    s.camera=cam(prefix);s.render.filepath=str(out/(shot+'.png'));bpy.ops.render.render(write_still=True)

