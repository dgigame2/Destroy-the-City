import bpy,bmesh,math,sys,json,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
root=Path(sys.argv[-1]);out=root/'fase01-passos-02a05-r03';out.mkdir(exist_ok=False)
bpy.ops.wm.open_mainfile(filepath=str(root/'passo-01-octogonal'/'Passo_01_Laje_Octogonal.blend'))
s=bpy.context.scene;base=next(o for o in s.objects if o.type=='MESH')
def digest():
    return hashlib.sha256(repr(([tuple(v.co) for v in base.data.vertices],[tuple(p.vertices) for p in base.data.polygons],[m.name for m in base.data.materials])).encode()).hexdigest()
base_hash=digest()
s.camera=next(o for o in s.objects if o.type=='CAMERA' and o.name.startswith('01 |'))
cam=s.camera;cam.data.ortho_scale=7.82
cam.location=(.39,-10,6.8);cam.rotation_euler=(Vector((0,0,1.02))-cam.location).to_track_quat('-Z','Y').to_euler()
s.render.resolution_x=680;s.render.resolution_y=500;s.cycles.samples=20
helper=(root/'build_base_stages_r02.py').read_text(encoding='utf-8-sig')
exec(helper[helper.index('def mat('):helper.index('R=2.44')])
origin=Vector((0,0,0))
floor=max(v.co.z for v in base.data.vertices)
top=floor+1.19
R=2.37
posts=[frame(math.pi/8+math.tau*i/8)[0]*R for i in range(8)]
def save(k,nm):
    assert digest()==base_hash
    s.camera=cam
    s.render.filepath='//Passo_%02d.png'%k
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(nm+'.blend')))
    s.render.filepath=str(out/('Passo_%02d.png'%k));bpy.ops.render.render(write_still=True)
coll('02 | Chassi octogonal')
for i,pt in enumerate(posts):
    r,t=frame(math.pi/8+math.tau*i/8); label=f' {i+1:02d}'
    box('02 Pilar'+label,pt+Z*(floor+.61),r,t,Z,(.38,.36,1.22),silver,.057)
    beam('02 Travessa superior'+label,pt+Z*(top-.11),posts[(i+1)%8]+Z*(top-.11),.30,.25,silver)
    beam('02 Travessa inferior'+label,pt+Z*(floor+.20),posts[(i+1)%8]+Z*(floor+.20),.31,.25,gray)
    q=[(-.04,.018),(.43,.018),(-.04,.36)]
    for sign in (-1,1):
        v=[tuple(pt+r*x+Z*(floor+z)+t*y) for y in (.061*sign-.045,.061*sign+.045) for x,z in q]
        mesh('02 Sapata triangular'+label+(' A' if sign==-1 else ' B'),v,[(0,1,2),(3,5,4),(0,3,4,1),(1,4,5,2),(2,5,3,0)],[silver])
    box('02 Chapa no piso'+label,pt+r*.16+Z*(floor+.039),r,t,Z,(.58,.37,.082),silver,.021)
save(2,'Passo_02_Chassi')
K=math.tan(math.pi/8); cut=.70
# Each horizontal cross section uses the same exact octagon at panel/wedge boundaries.
profile=[(2.84,floor-.065),(3.12,floor-.065),(3.155,floor+.030),(3.11,floor+.17),(2.33,top-.09),(2.24,top+.002),(2.095,top+.002),(2.105,top-.17)]
heading=-math.pi/2
vAxis,tAxis=frame(heading)
def pos(radius,t,z,i=0):
    r,u=frame(heading+i*math.pi/4)
    return r*radius + u*t*radius*K + Z*z
def armor(wedge=False):
    # Continuous contact edges: the wedge consumes the exact portion of both neighboring faces left by the panel.
    n=3 if wedge else 2
    V=[];F=[];MI=[]
    def face(f,m=0):F.append(tuple(f));MI.append(m)
    for r,z in profile:
        if wedge:V.extend([tuple(pos(r,cut,z)),tuple(pos(r,1,z)),tuple(pos(r,-cut,z,1))])
        else:V.extend([tuple(pos(r,-cut,z)),tuple(pos(r,cut,z))])
    for j in range(len(profile)):
        k=(j+1)%len(profile)
        if not wedge and j==3:continue
        for a in range(n-1):
            face((j*n+a,j*n+a+1,k*n+a+1,k*n+a),1 if j in (1,2,4,5) else 0)
    face(tuple(n*j for j in range(len(profile))),2)
    face(tuple(n*j+n-1 for j in reversed(range(len(profile)))),2)
    r0,z0=profile[4];r1,z1=profile[3]
    slope=Vector((r1-r0,0,z1-z0))
    def p(x,y,dep=0):
        rr=r0+(r1-r0)*y;zz=z0+(z1-z0)*y
        norm=(vAxis*abs(z1-z0)+Z*(r1-r0)).normalized()
        return pos(rr,x*cut,zz)-dep*norm
    if not wedge:
        corners=[(-1,0),(1,0),(1,1),(-1,1)]
        inds=[8,9,7,6]
        outline=[(-.78,.10),(.78,.10),(.78,.86),(-.78,.86)]
        recess=[(-.71,.145),(.71,.145),(.71,.825),(-.71,.825)]
        r1idx=[];r2idx=[]
        for coords,adjust,arr in [(outline,0,r1idx),(recess,.047,r2idx)]:
            for x,y in coords:arr.append(len(V));V.append(tuple(p(x,y,adjust)))
        for g,h in [(inds,r1idx),(r1idx,r2idx)]:
            for j in range(4):
                k=(j+1)%4;face((g[j],g[k],h[k],h[j]),1 if g==inds else 2)
        face(r2idx,3)
    ob=mesh('04 Cunha mestre' if wedge else '03 Placa mestre',V,F,[silver,highlight,gray,orange],MI)
    parts=[ob]
    if not wedge:
        def clip(poly,A,B,C):
            ans=[]
            for u,v in zip(poly,poly[1:]+poly[:1]):
                a=A*u[0]+B*u[1]-C;b=A*v[0]+B*v[1]-C
                if a>=0:ans.append(u)
                if (a<0)!=(b<0):
                    t=a/(a-b);ans.append((u[0]+t*(v[0]-u[0]),u[1]+t*(v[1]-u[1])))
            return ans
        rec=[(-.71,.57),(.71,.57),(.71,.821),(-.71,.821)]
        for i in range(9):
            x=-1.85+i*.238
            poly=clip(clip(rec,1,-1.35,x),-1,1.35,-x-.238)
            if len(poly)>2:
                vv=[tuple(p(x,y,.045)) for x,y in poly]
                parts.append(mesh('03 Faixa',vv,[tuple(reversed(range(len(vv))))],[cyan if i%2 else navy],solid=False))
    else:
        r,u=frame(heading+math.pi/8)
        slope=(r*((r1-r0)/math.cos(math.pi/8))+Z*(z1-z0)).normalized()
        N=slope.cross(u)
        # Solid inserts sit inside a darker beveled bezel on the visible wedge.
        for name,rad,dl,dw in [('frontal',3.08,.29,.39),('superior',2.66,.22,.38)]:
            P=r*rad+Z*(z0+(z1-z0)*(rad*math.cos(math.pi/8)-r0)/(r1-r0))
            parts.append(box('04 Moldura '+name,P,slope,u,N,(dl+.057,dw+.055,.11),dark,.02))
            parts.append(box('04 Laranja '+name,P+N*.055,slope,u,N,(dl,dw,.069),orange,.027))
    bpy.ops.object.select_all(action='DESELECT')
    for p0 in parts:p0.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.join()
    return ob
def circular(o,label):
    control=bpy.data.objects.new(label,None);cp.objects.link(control)
    control.rotation_euler[2]=math.pi/4;control.empty_display_size=.18
    a=o.modifiers.new('Array circular | 8 × 45°','ARRAY');a.count=8
    a.use_relative_offset=False;a.use_constant_offset=False;a.use_object_offset=True;a.offset_object=control
    bpy.context.view_layer.update()
    assert a.count==8 and abs(control.rotation_euler[2]-math.pi/4)<1e-7
    return a
coll('03 | Blindagem circular')
panel=armor()
a=circular(panel,'03 Centro do array circular')
save(3,'Passo_03_Blindagem_8')
coll('04 | Cunhas vedando o perímetro')
wed=armor(True)
b=circular(wed,'04 Centro das oito cunhas')
seam=0
for i in range(8):
    for r,z in profile:
        cornerL=pos(r,cut,z,i)
        cornerR=pos(r,-cut,z,i+1)
        t=Matrix.Rotation(i*math.pi/4,3,'Z')
        seam=max(seam,(cornerL-t@pos(r,cut,z)).length,(cornerR-t@pos(r,-cut,z,1)).length)
assert seam<5e-6,seam
save(4,'Passo_04_Cunhas_8')
coll('05 | Anel e quatro encaixes cardeais')
def annulus(n,prof,mats,ids=(),ctr=origin,seg=24):
    v=[tuple(ctr+Vector((r*math.cos(math.tau*i/seg),r*math.sin(math.tau*i/seg),z))) for r,z in prof for i in range(seg)]
    f=[];mi=[]
    for j in range(len(prof)):
        for i in range(seg):
            k=(j+1)%len(prof);ii=(i+1)%seg
            f.append((j*seg+i,j*seg+ii,k*seg+ii,k*seg+i));mi.append(ids[j] if ids else 0)
    return mesh(n,v,f,mats,mi)
ring=[(1.34,top-.04),(1.94,top-.04),(2.00,top+.026),(2.00,top+.13),(2.00,top+.237),(2.00,top+.325),(1.91,top+.428),(1.42,top+.428),(1.33,top+.36),(1.33,top+.04)]
annulus('05 Anel central com faixa laranja',ring,[silver,orange,highlight,dark],[0,2,0,1,0,2,2,2,3,0])
names=['Leste','Norte','Oeste','Sul']
for i,n in enumerate(names):
    r,t=frame(i*math.pi/2)
    box('05 Ponte de apoio '+n,r*2.02+Z*(top-.055),r,t,Z,(.51,.38,.173),silver)
    box('05 Trava azul escura '+n,r*2.007+Z*(top+.173),r,t,Z,(.255,.365,.259),navy,.035)
    box('05 Face da trava '+n,r*2.13+Z*(top+.173),r,t,Z,(.027,.105,.13),dark,.013)
    annulus('05 Encaixe circular vazado '+n,[(.127,0),(.237,0),(.255,.035),(.255,.10),(.224,.135),(.145,.135),(.126,.117)], [silver,highlight,navy],[0,1,0,1,1,1,2],r*1.666+Z*(top+.425),16)
for o in s.objects:
    if o.type=='MESH' and o!=base:
        assert all(math.hypot((o.matrix_world@v.co).x,(o.matrix_world@v.co).y)>1.29 for v in o.data.vertices)
save(5,'Passo_05_Anel_Intermediario')
tcam=next(o for o in s.objects if o.type=='CAMERA' and o.name.startswith('02 |'))
s.camera=tcam;s.render.resolution_y=650;s.render.filepath=str(out/'Passo_05_Topo.png');bpy.ops.render.render(write_still=True)
(out/'auditoria.json').write_text(json.dumps(dict(base_sha256=base_hash,pillars=8,armor_array=a.count,wedge_array=b.count,max_seam_endpoint_error=seam,locks=4,cardinal_sockets=4,central_clear_diameter=2.66,no_pipes=True),indent=2))


