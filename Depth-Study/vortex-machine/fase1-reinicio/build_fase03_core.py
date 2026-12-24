import bpy,bmesh,math,sys,json,hashlib,struct
from pathlib import Path
from mathutils import Vector
root=Path(sys.argv[-1]);out=root/'fase03-core';out.mkdir(exist_ok=False)
bpy.ops.wm.open_mainfile(filepath=str(root/'fase02-dutos-r02'/'F02_05_Abracadeiras.blend'))
s=bpy.context.scene;bpy.context.view_layer.update()
old=list(s.objects);foundation=[o for o in old if o.type=='MESH']
prev=(root/'build_fase02_dutos_r02.py').read_text(encoding='utf-8-sig')
def extract(a,b):
    q=prev.index(a);exec(prev[q:prev.index(b,q)],globals())
extract('def fingerprint():','sig=fingerprint()')
extract('def material(','orange=material')
extract('def group(','c0=group')
extract('def camera(','cam=camera')
extract('def bmcheck(','def save')
sig=fingerprint()
assert len(foundation)==88
qa=json.loads((root/'fase02-dutos-r02'/'auditoria.json').read_text(encoding='utf-8-sig'))
CZ=qa['ends_z']; R=qa['endpoint_plane_radius']; C=Vector((0,0,CZ));Z=Vector((0,0,1))
axes=[Vector((1,0,0)),Vector((0,1,0)),Vector((-1,0,0)),Vector((0,-1,0))]
names=('Leste','Norte','Oeste','Sul')
gray=material('F03 Aço médio fosco',(.29,.34,.38));grayEdge=material('F03 Aço médio | chanfro',(.40,.45,.49))
coal=material('F03 Aço escuro fosco',(.105,.135,.166));coalEdge=material('F03 Aço escuro | chanfro',(.215,.263,.31))
ink=material('F03 Placa azul-escura',(.036,.102,.181)); bolt=material('F03 Rebaixo',(.053,.076,.104))
for m in (gray,grayEdge,coal,coalEdge):
    m.node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value=.22
def crystalmat(n,color,emission):
    m=material(n,color,.24);b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Emission Color'].default_value=(*color,1);b.inputs['Emission Strength'].default_value=emission
    return m
def shellmat(n,amount,wire):
    m=material(n,(.028,.48,.64),.22);nt=m.node_tree;N=nt.nodes;L=nt.links
    b=N.get('Principled BSDF');b.inputs['Emission Color'].default_value=(.01,.30,.49,1);b.inputs['Emission Strength'].default_value=.22
    b.inputs['Coat Weight'].default_value=.22
    p=N.new('ShaderNodeBsdfTransparent');p.inputs[0].default_value=(.93,.985,1,1)
    mix=N.new('ShaderNodeMixShader');L.new(p.outputs[0],mix.inputs[1]);L.new(b.outputs[0],mix.inputs[2]);mix.inputs[0].default_value=amount
    if wire:
        w=N.new('ShaderNodeWireframe');w.inputs[0].default_value=.006;w.use_pixel_size=False
        edge=N.new('ShaderNodeEmission');edge.inputs[0].default_value=(.017,.41,.59,1);edge.inputs[1].default_value=.50
        mx=N.new('ShaderNodeMixShader');L.new(w.outputs[0],mx.inputs[0]);L.new(mix.outputs[0],mx.inputs[1]);L.new(edge.outputs[0],mx.inputs[2]);mix=mx
    L.new(mix.outputs[0],N.get('Material Output').inputs[0])
    return m
glass=shellmat('F03 Ciano translúcido | exterior facetado',.29,True)
innerMat=shellmat('F03 Ciano translúcido | parede interna',.072,False)
lipMat=shellmat('F03 Borda ciano translúcida',.45,False)
c0=group('90c | Câmeras e luz do núcleo')
cam=camera('F03 | Perspectiva',(6.2,-9.4,7.7),(0,0,1.98),8.1)
front=camera('F03 | Frontal',(0,-12,2.15),(0,0,2.15),7.8)
top=camera('F03 | Direção superior',(0,-.0001,11),(0,0,0),7.55)
detail=camera('F03 | Detalhe do núcleo',(6.2,-9.4,5.45),(0,0,3.02),4.0)
s.render.resolution_x=720;s.render.resolution_y=560;s.cycles.samples=28
s.cycles.transparent_max_bounces=12
def save(k,name):
    bpy.context.view_layer.update();assert fingerprint()==sig
    s.camera=cam;s.render.filepath='//F03_Passo_%02d.png'%k
    bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')))
    s.render.filepath=str(out/('F03_Passo_%02d.png'%k));bpy.ops.render.render(write_still=True)
c1=group('F03.01 | Anel de assento')
seatTop=CZ-.825
# Upper face of the seat contacts the lower half where the crystal shell flares out.
seat=revolution('01 Anel de assento octogonal',Z*seatTop,Z,axes[0],
    [(.64,-.195),(1.370,-.195),(1.442,-.126),(1.442,-.048),(1.396,0),(.857,0),(.824,-.036),(.63,-.16)],
    [gray,grayEdge,bolt],[2,0,0,1,1,1,2,2],c1)
for r in axes:
    pos=r*1.189+Z*(seatTop+.005)
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    cutter=bpy.context.object;cutter.rotation_euler[2]=math.atan2(r.y,r.x);cutter.scale=(.222,.269,.122)
    cut(seat,cutter,2)
save(1,'F03_01_Anel_de_Assento')
c2=group('F03.02 | Quatro garras de retenção')
claw_tip=CZ-.316
for r,n in zip(axes,names):
    t=Z.cross(r)
    # Outer lower stem and inward-facing top jaw. The lower gear is seated inside its socket.
    P=[(1.080,seatTop-.055),(1.291,seatTop-.055),(1.332,seatTop+.052),(1.371,CZ-.465),(1.266,claw_tip),(1.127,claw_tip),(1.103,claw_tip-.056),(1.171,CZ-.49),(1.166,seatTop+.120),(1.075,seatTop+.010)]
    center=(1.225,(seatTop+claw_tip)/2)
    V=[];F=[]
    for dx,f in [(-.135,.92),(-.11,1),(.11,1),(.135,.92)]:
        for rr,z in P:V.append(tuple(r*(center[0]+(rr-center[0])*f)+Z*(center[1]+(z-center[1])*f)+t*dx))
    nn=len(P);F.extend([tuple(range(nn)),tuple(3*nn+i for i in range(nn))])
    mi=[0,0]
    for j in range(3):
        for i in range(nn):
            k=(i+1)%nn;F.append((j*nn+i,j*nn+k,(j+1)*nn+k,(j+1)*nn+i));mi.append(1 if j!=1 else 0)
    build('02 Garra chanfrada '+n,V,F,[coal,coalEdge],mi,c2)
    zc=CZ-.518; W=.093;DZ=.086
    vs=[tuple(r*(1.342+offset)+t*u+Z*(zc+v)) for offset in (0,.034) for u,v in [(-W+.016,-DZ),(W-.016,-DZ),(W,-DZ+.016),(W,DZ-.016),(W-.016,DZ),(-W+.016,DZ),(-W,DZ-.016),(-W,-DZ+.016)]]
    f=[tuple(range(8)),tuple(range(8,16))]+[(i,(i+1)%8,8+(i+1)%8,8+i) for i in range(8)]
    build('02 Placa azul-escura '+n,vs,f,[ink],[0]*len(f),c2)
assert claw_tip < CZ-.293
save(2,'F03_02_Garras')
def hemisphere(c,name,sign):
    v=[];f=[];ids=[]
    n=16; levels=(0,25,52,73)
    for Ri in (R,R-.028):
        for i,deg in enumerate(levels):
            phi=math.radians(deg)
            for k in range(n):
                theta=math.tau*(k+(i%2)*.5)/n
                rho=Ri*math.cos(phi)
                v.append(tuple(C+Vector((rho*math.cos(theta),rho*math.sin(theta),sign*Ri*math.sin(phi)))))
        v.append(tuple(C+Z*Ri*sign))
    block=n*len(levels)+1
    for offset,m in [(0,0),(block,1)]:
        for j in range(len(levels)-1):
            for i in range(n):
                k=(i+1)%n;a=offset+j*n;b=a+n
                ff=((a+i,a+k,b+i),(a+k,b+k,b+i)) if not j%2 else ((a+i,a+k,b+k),(a+i,b+k,b+i))
                f+=ff;ids.extend([m,m])
        a=offset+(len(levels)-1)*n
        for i in range(n):f.append((a+i,a+(i+1)%n,offset+block-1));ids.append(m)
    for i in range(n):
        k=(i+1)%n;f.append((i,k,block+k,block+i));ids.append(2)
    ob=build(name,v,f,[glass,innerMat,lipMat],ids,c)
    assert all(not p.use_smooth for p in ob.data.polygons)
    return ob,[Vector(x) for x in v[:n]]
c3=group('F03.03 | Hemisfério inferior')
bottom,lower_edge=hemisphere(c3,'03 Cúpula inferior ciano',-1)
save(3,'F03_03_Cupula_Inferior')
c4=group('F03.04 | Cristal de plasma')
m=[crystalmat('F03 Ciano vivo',(.027,.74,.89),1.35),crystalmat('F03 Ciano claro | face de luz',(.11,.89,.99),1.40),crystalmat('F03 Ciano mais profundo',(.016,.48,.77),1.18)]
V=[]
for z,rr,delta in [(-.31,.377,0),(-.18,.43,0),(.18,.43,0),(.31,.377,0)]:
    for i in range(6):
        a=(i+.5)*math.tau/6+delta
        V.append(tuple(C+Vector((rr*math.cos(a),rr*math.sin(a),z))))
V.extend([tuple(C-Z*.78),tuple(C+Z*.78)])
F=[];mi=[]
for i in range(6):
    k=(i+1)%6;F.append((i,k,24));mi.append((0,2,0,1,0,1)[i])
    for j in range(3):
        a=j*6;F.append((a+i,a+k,a+6+k,a+6+i));mi.append((1,0,2,0,1,2)[i])
    F.append((18+i,18+k,25));mi.append((1,0,2,1,0,1)[i])
gem=build('04 Cristal alongado emissivo',V,F,m,mi,c4)
assert all((Vector(v)-C).length<R-.10 for v in V)
lamp=bpy.data.lights.new('04 Halo ciano suave','POINT');lamp.color=(.065,.74,1);lamp.energy=7;lamp.shadow_soft_size=.27
gl=bpy.data.objects.new('04 Halo ciano suave',lamp);c4.objects.link(gl);gl.location=C
gl['decorativo']=True
save(4,'F03_04_Cristal_de_Plasma')
c5=group('F03.05 | Hemisfério superior')
upper,upper_edge=hemisphere(c5,'05 Cúpula superior ciano',1)
assert max((p-q).length for p,q in zip(lower_edge,upper_edge))<1e-7
assert max(abs(p.z-CZ) for p in upper_edge)<1e-6
for n,r in zip(names,axes):
    coupler=next(o for o in old if o.name=='05 Abraçadeira octogonal '+n)
    near=min((coupler.matrix_world@v.co).dot(r) for v in coupler.data.vertices)
    assert abs(R-near)<1e-6
save(5,'F03_05_Core_Completo')
for camer,fn,h in [(front,'F03_Frente.png',485),(top,'F03_Topo.png',680),(detail,'F03_Detalhe.png',550)]:
    s.camera=camer;s.render.resolution_y=h;s.render.filepath=str(out/fn);bpy.ops.render.render(write_still=True)
(out/'auditoria.json').write_text(json.dumps(dict(locked_meshes=len(foundation),geometry_hash=sig,sphere_diameter=2*R,core_origin=list(C),seam_pairs=len(upper_edge),seam_gap=0,claws=4,pipe_face_gap=0,symmetric_crystal_tips=[CZ-.78,CZ+.78],triangles_per_outer_hemisphere=112),indent=2))

