import bpy,bmesh,math,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[-1]);out=root/'fase-01-r02';out.mkdir(exist_ok=False)
bpy.ops.wm.open_mainfile(filepath=str(root/'passo-01'/'Passo_01_Fundacao.blend'))
s=bpy.context.scene
base=next(o for o in s.objects if o.name.startswith('01.01'))
assert len([o for o in s.objects if o.type=='MESH'])==1
def sig():
    return hashlib.sha256(repr(([tuple(v.co) for v in base.data.vertices],[tuple(p.vertices) for p in base.data.polygons],tuple(base.location))).encode()).hexdigest()
keep=sig()
z0=max(v.co.z for v in base.data.vertices)
studio=next(c for c in s.collection.children if c.name.startswith('90 |'))
cam=s.camera
H=Vector((0,0,.47));cam.location=(.32,-9,6.13)
cam.rotation_euler=(H-cam.location).to_track_quat('-Z','Y').to_euler(); cam.data.ortho_scale=7.7
s.render.resolution_x=720;s.render.resolution_y=510;s.cycles.samples=17
def mat(name,col):
    m=bpy.data.materials.new(name); m.diffuse_color=(*col,1);m.use_nodes=True
    n=m.node_tree.nodes.get('Principled BSDF');n.inputs['Base Color'].default_value=(*col,1);n.inputs['Roughness'].default_value=.67
    return m
silver=mat('Aço fosco',(.38,.416,.455)); highlight=mat('Aço | faces claras',(.57,.61,.63)); dark=mat('Aço | encaixes',(.13,.167,.21)); gray=mat('Aço | corpo cinza',(.268,.30,.33)); orange=mat('Laranja de segurança',(.88,.30,.058)); amber=mat('Laranja claro',(.94,.44,.108)); cyan=mat('Ciano sinalização',(.022,.54,.67)); navy=mat('Azul escuro sinalização',(.035,.106,.164))
cp=None
def coll(name):
    global cp
    cp=bpy.data.collections.new(name);s.collection.children.link(cp)
def mesh(n,verts,faces,mats,idx=None,solid=True):
    me=bpy.data.meshes.new(n);me.from_pydata(verts,[],faces);me.update()
    bm=bmesh.new();bm.from_mesh(me)
    if solid:
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        assert all(e.is_manifold for e in bm.edges) and bm.calc_volume()>1e-8,n
        bm.to_mesh(me)
    bm.free()
    for m in mats:me.materials.append(m)
    if idx:
        for p,i in zip(me.polygons,idx):p.material_index=i
    o=bpy.data.objects.new(n,me);cp.objects.link(o);return o
def rect(w,d,c):
    return ((-w+c,-d), (w-c,-d), (w,-d+c), (w,d-c), (w-c,d), (-w+c,d), (-w,d-c), (-w,-d+c))
def box(n,P,U,V,W,dimensions,m,edge=.032):
    dx,dy,dz=[x/2 for x in dimensions];edge=min(edge,dx*.5,dy*.5,dz*.45)
    v=[]
    for factor,z in [(0,-dz),(1,-dz+edge),(1,dz-edge),(0,dz)]:
        for x,y in rect(dx-(1-factor)*edge,dy-(1-factor)*edge,edge):
            v.append(tuple(P+U*x+V*y+W*z))
    f=[tuple(range(8)),tuple(range(24,32))]
    mi=[0,1]
    for k in range(3):
        for i in range(8):
            j=(i+1)%8;f.append((8*k+i,8*k+j,8*(k+1)+j,8*(k+1)+i));mi.append(0 if k==1 else 1)
    return mesh(n,v,f,[m,highlight if m in (silver,gray) else m],mi)
Z=Vector((0,0,1));X=Vector((1,0,0));Y=Vector((0,1,0))
def frame(t):
    r=Vector((math.cos(t),math.sin(t),0));return r,Z.cross(r)
def beam(n,a,b,width,height,m):
    u=(b-a).normalized()
    return box(n,(a+b)/2,u,Z.cross(u),Z,((a-b).length,width,height),m)
R=2.44; ang=[math.tau*i/8+math.pi/8 for i in range(8)]
post=[frame(a)[0]*R for a in ang]
def save(k,name):
    assert keep==sig()
    s.camera=cam
    s.render.filepath='//Passo_%02d.png'%k
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')))
    s.render.filepath=str(out/('Passo_%02d.png'%k))
    bpy.ops.render.render(write_still=True)
coll('02 | Chassi interno')
for i,pos in enumerate(post):
    r,t=frame(ang[i]); suffix=' %02d'%(i+1)
    box('02 Poste chanfrado'+suffix,pos+Z*.835,r,t,Z,(.32,.30,1.17),silver,.045)
    beam('02 Viga superior'+suffix,pos+Z*1.35,post[(i+1)%8]+Z*1.35,.25,.20,silver)
    beam('02 Viga no piso'+suffix,pos+Z*.45,post[(i+1)%8]+Z*.45,.24,.20,gray)
    box('02 Sapata'+suffix,pos+r*.21+Z*(z0+.055),r,t,Z,(.45,.36,.13),silver)
    for d in [-.075,.075]:
        A=pos+r*.03+t*d+Z*.56;B=pos+r*.39+t*d+Z*.35
        u=(B-A).normalized()
        box('02 Mão francesa'+suffix,(A+B)/2,u,t,u.cross(t),((B-A).length,.061,.11),silver,.018)
save(2,'Passo_02_Chassi')
def clip(poly,A,B,C):
    ans=[]
    for p,q in zip(poly,poly[1:]+poly[:1]):
        pa=A*p[0]+B*p[1]-C;qa=A*q[0]+B*q[1]-C
        if pa>=0:ans.append(p)
        if (pa<0)!=(qa<0):
            z=pa/(pa-qa);ans.append((p[0]+z*(q[0]-p[0]),p[1]+z*(q[1]-p[1])))
    return ans
def skin(n,r,t,u,v,dims,fn,m,lift):
    w,h=dims
    pol=[(u-w/2,v-h/2),(u+w/2,v-h/2),(u+w/2,v+h/2),(u-w/2,v+h/2)]
    return mesh(n,[fn(x,y,lift) for x,y in pol],[(0,1,2,3)],[m],solid=False)
def panel(i,wedge=False):
    r,t=frame(i*math.tau/8-math.pi/2+(math.pi/8 if wedge else 0))
    if wedge:
        r0,r1,wa,wb,za,zb=2.45,3.18,.27,.365,1.32,.30
    else:
        r0,r1,wa,wb,za,zb=2.13,3.22,.69,.965,1.48,.30
    front=[tuple(r*rad+t*q+Z*z) for rad,q,z in [(r0,-wa,za),(r0,wa,za),(r1,wb,zb),(r1,-wb,zb)]]
    back=[tuple(Vector(v)-Z*.225-r*.065) for v in front]
    n=('04 Cunha' if wedge else '03 Placa')+' %02d'%(i+1)
    mesh(n,front+back,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],[silver,gray,highlight],[0,1,2,1,2,1])
    def f(x,y,lift):return tuple(r*(r0+y*(r1-r0))+t*x+Z*(za+y*(zb-za)+lift))
    if wedge:
        skin(n+' / Moldura',r,t,0,.30,(.42,.47),f,dark,.008)
        U=(r*(r1-r0)+Z*(zb-za)).normalized()
        N=U.cross(t)
        box(n+' / Topo laranja em relevo',Vector(f(0,.19,.020))+N*.067,U,t,N,(.33,.44,.135),amber,.025)
        skin(n+' / Encaixe laranja',r,t,0,.38,(.29,.21),f,orange,.012)
        return
    skin(n+' / Cavidade do painel',r,t,0,.46,(1.17,.73),f,dark,.008)
    skin(n+' / Borda laranja',r,t,0,.46,(1.095,.654),f,orange,.012)
    if i%2==1:
        skin(n+' / Painel laranja',r,t,0,.345,(.93,.38),f,amber,.017)
        lo,hi=.565,.748
    else:
        lo,hi=.27,.68
    w=.510; rect2=[(-w,lo),(w,lo),(w,hi),(-w,hi)]
    for j in range(9):
        q=-.85+j*.208
        poly=clip(clip(rect2,1,-.70,q),-1,.70,-q-.208)
        if len(poly)>2:
            mesh(n+' / Faixa %02d'%j,[f(x,y,.022) for x,y in poly],[tuple(range(len(poly)))],[cyan if j%2 else navy],solid=False)
coll('03 | Oito placas de blindagem')
for i in range(8):panel(i)
save(3,'Passo_03_Blindagem')
coll('04 | Oito cunhas de canto')
for i in range(8):panel(i,True)
save(4,'Passo_04_Cunhas')
coll('05 | Anel intermediário')
def annulus(n,profile,mats):
    seg=24
    v=[(R*math.cos(math.tau*i/seg),R*math.sin(math.tau*i/seg),z) for R,z in profile for i in range(seg)]
    f=[];mi=[]
    for j in range(len(profile)):
        k=(j+1)%len(profile)
        for i in range(seg):
            ii=(i+1)%seg;f.append((j*seg+i,j*seg+ii,k*seg+ii,k*seg+i));mi.append([1,0,1,1,2,2,0,0][j%8])
    return mesh(n,v,f,mats,mi)
annulus('05.01 Colar concêntrico vazado',[(1.36,1.53),(1.78,1.53),(1.84,1.62),(1.84,1.92),(1.76,2.02),(1.40,2.02),(1.33,1.96),(1.33,1.64)],[silver,highlight,dark])
for j in range(8):
    r,t=frame(j*math.tau/8-math.pi/2)
    box('05 Sapata radial %02d'%j,r*1.82+Z*1.665,r,t,Z,(.31,.44,.30),silver)
    box('05 Braço de encaixe %02d'%j,r*2.02+Z*1.49,r,t,Z,(.67,.23,.15),gray)
    box('05 Cabeça do parafuso %02d'%j,r*1.595+Z*2.035,r,t,Z,(.15,.14,.036),dark,.015)
save(5,'Passo_05_Anel')
# Step six uses the assembled form; no new decorative geometry.
cam.location=(.42,-9,6.35)
cam.rotation_euler=(Vector((0,0,.62))-cam.location).to_track_quat('-Z','Y').to_euler()
save(6,'Passo_06_Base_Completa')
meshes=[o for o in s.objects if o.type=='MESH']
for o in meshes:o.data.calc_loop_triangles()
(out/'auditoria_base.json').write_text(json.dumps(dict(foundation_preserved=keep,center_is_open=True,panels=8,wedges=8,mesh_objects=len(meshes),triangles=sum(len(o.data.loop_triangles) for o in meshes)),indent=2))

