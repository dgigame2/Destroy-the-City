import bpy,bmesh,math,sys,json,hashlib,struct
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,tau,radians
root=Path(sys.argv[-1]);out=root/'fase04-conjunto-superior';out.mkdir(exist_ok=True)
source=root/'fase03-core'/'F03_05_Core_Completo.blend'
bpy.ops.wm.open_mainfile(filepath=str(source))
s=bpy.context.scene;bpy.context.view_layer.update()
foundation=[o for o in s.objects if o.type=='MESH']
prev=(root/'build_fase02_dutos_r02.py').read_text(encoding='utf-8-sig')
def extract(a,b):
    q=prev.index(a);exec(prev[q:prev.index(b,q)],globals())
extract('def fingerprint():','sig=fingerprint()')
extract('def material(','orange=material')
extract('def group(','c0=group')
extract('def camera(','cam=camera')
extract('def bmcheck(','def save')
initial=fingerprint()
input_sha=hashlib.sha256(source.read_bytes()).hexdigest()
core=json.loads((root/'fase03-core'/'auditoria.json').read_text())
Z=Vector((0,0,1)); X=Vector((1,0,0)); O=Vector((0,0,0)); topz=core['core_origin'][2]+core['sphere_diameter']/2
M=lambda n,c,r=.71:material('F04 '+n,c,r)
steel=M('Aco medio fosco',(.29,.35,.424)); steelEdge=M('Aco medio | aresta',(.42,.49,.57))
light=M('Aco claro fosco',(.52,.58,.64)); lightEdge=M('Aco claro | aresta',(.66,.72,.77))
blue=M('Azul marinho fosco',(.049,.106,.205)); blueEdge=M('Azul marinho | aresta',(.101,.18,.292))
recess=M('Fundo azul de encaixe',(.023,.047,.084)); dark=M('Borda de rebaixo',(.063,.099,.144))
amber=M('Laranja fosco',(.76,.263,.048)); amberEdge=M('Laranja | aresta',(.94,.44,.095)); amberDark=M('Laranja | lateral',(.48,.131,.025))
def emiss(n,c,k):
    m=M(n,c,.32);p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Emission Color'].default_value=(*c,1);p.inputs['Emission Strength'].default_value=k
    return m
cyan=emiss('Ciano emissivo',(.032,.67,.91),1.22)
cyanEdge=emiss('Lente ciano facetada',(.05,.43,.63),.62)
cyanCenter=emiss('Lente | face central',(.14,.83,.97),1.18)
def mist(n,col,a,k):
    m=M(n,col,.38);ns=m.node_tree.nodes;ls=m.node_tree.links;p=ns.get('Principled BSDF')
    p.inputs['Emission Color'].default_value=(*col,1);p.inputs['Emission Strength'].default_value=k
    t=ns.new('ShaderNodeBsdfTransparent');mx=ns.new('ShaderNodeMixShader');mx.inputs[0].default_value=a
    ls.new(t.outputs[0],mx.inputs[1]);ls.new(p.outputs[0],mx.inputs[2]);ls.new(mx.outputs[0],ns.get('Material Output').inputs[0])
    return m
wind=mist('Vento cinza-ciano',(.21,.52,.60),.34,.19);windEdge=mist('Vento | chanfro luminoso',(.26,.67,.74),.57,.38)
def rr(n,c,a,u,p,m,i,col,N=8):return revolution(n,c,a,u,p,m,i,col,N)
def corners(w,h,c):
    return [(-w+c,-h),(w-c,-h),(w,-h+c),(w,h-c),(w-c,h),(-w+c,h),(-w,h-c),(-w,-h+c)]
def loft(n,C,A,U,V,p,m,ids,c,hollow=False,ends=(0,0)):
    verts=[tuple(C+A*z+U*u+V*v) for z,w,h,b in p for u,v in corners(w,h,b)]
    faces=[];mi=[]
    for j in range(len(p) if hollow else len(p)-1):
        q=(j+1)%len(p)
        for i in range(8):
            k=(i+1)%8;faces.append((8*j+i,8*j+k,8*q+k,8*q+i));mi.append(ids[j] if not isinstance(ids[j],tuple) else ids[j][i%2])
    if not hollow:
        faces.extend([tuple(range(8)),tuple(range(len(verts)-8,len(verts)))]);mi.extend(ends)
    return build(n,verts,faces,m,mi,c)
def plate(n,C,A,U,V,w,h,bevel,depth,m,c):
    b=min(bevel,w*.4,h*.4);d=min(.014,depth*.42)
    return loft(n,C,A,U,V,[(0,w,h,b),(depth-d,w,h,b),(depth,w-d,h-d,max(.004,b-d*.5))],m,[0,1],c,ends=(0,0))
def pivot_to(o,p):
    for v in o.data.vertices:v.co-=p
    o.location=p
c0=group('90d | Cameras da Fase 04')
cam=camera('F04 | Vista tres quartos',(5.4,-10.7,8.3),(0,0,2.94),9.55)
front=camera('F04 | Frente',(0,-12,2.92),(0,0,2.99),7.85)
top=camera('F04 | Topo',(0,-.0001,12),(0,0,0),7.35)
close=camera('F04 | Conjunto superior',(2.5,-10,10.1),(0,0,4.72),6.15)
s.render.resolution_x=780;s.render.resolution_y=632;s.render.resolution_percentage=100
s.cycles.samples=18;s.cycles.use_denoising=True
bpy.context.preferences.filepaths.save_version=0
stages=[]
def save(k,name):
    bpy.context.view_layer.update();assert fingerprint()==initial
    s.camera=cam;s.render.filepath='//F04_Passo_%02d.png'%k
    p=out/(f'F04_{k:02d}_'+name+'.blend')
    bpy.ops.wm.save_as_mainfile(filepath=str(p));stages.append(p.name)
def at(z):return Z*z
c=group('F04.01 | Hub interno')
hub=rr('01 Hub octogonal oco',at(topz),Z,X,
    [(.410,-.118),(.494,-.118),(.617,-.027),(.617,.124),(.578,.159),(.427,.159),(.389,.119),(.389,-.072)],
    [steel,steelEdge,dark],[0,1,0,1,1,2,2,2],c)
rr('01 Aro azul interno rebaixado',at(topz),Z,X,
    [(.346,-.048),(.392,-.048),(.426,.092),(.426,.124),(.371,.124),(.346,.088)],
    [blue,blueEdge,recess],[2,0,0,1,1,2],c)
save(1,'Hub_Interno')
c=group('F04.02 | Colar central')
cz=topz+.121
rr('02 Colar octogonal baixo',at(cz),Z,X,
   [(.503,-.029),(.776,-.029),(.979,.052),(.995,.144),(.952,.304),(.851,.413),(.552,.413),(.500,.353),(.492,.035)],
   [light,lightEdge,steel,dark],[2,2,2,0,1,0,1,3,3],c)
rr('02 Faixa superior do vao central',at(cz),Z,X,
   [(.417,.319),(.510,.319),(.565,.384),(.565,.440),(.537,.476),(.426,.476),(.402,.444),(.402,.350)],
   [blue,blueEdge,recess],[2,0,0,1,1,1,2,2],c)
for i,card in enumerate('LE,NO,OE,SU'.split(',')):
    theta=i*pi/2;r=Vector((cos(theta),sin(theta),0));t=Z.cross(r)
    for step in (-1,1):
        plate('02 Faixa laranja '+card+str(step),r*.886+at(cz+.185)+t*.147*step,r,t,Z,.142,.073,.035,.064,[amber,amberEdge],c)
diag=[]
pitch=radians(44)
for i,name in enumerate(('NE','NO','SO','SE')):
    theta=pi/4+i*pi/2;r=Vector((cos(theta),sin(theta),0));t=Z.cross(r)
    axis=r*cos(pitch)+Z*sin(pitch); u=t;v=axis.cross(u)
    p=r*.754+at(cz+.155)
    diag.append((name,p,axis,u,v))
    loft('02 Moldura de porta '+name,p,axis,u,v,
        [(-.08,.348,.311,.079),(.012,.418,.369,.111),(.213,.405,.352,.103),(.256,.366,.311,.094),
         (.256,.294,.247,.063),(.213,.264,.221,.060),(.040,.263,.220,.060),(.025,.283,.240,.075)],
        [steel,light,lightEdge,blue,recess],[0,1,2,1,3,4,4,0],c,True)
    plate('02 Fundo da porta '+name,p+axis*.078,axis,u,v,.272,.233,.062,.051,[recess,dark],c)
save(2,'Colar_Central')
c=group('F04.03 | Carcacas dos emissores')
for name,p,a,u,v in diag:
    o=loft('03 Carcaca azul '+name,p,a,u,v,
         [(.130,.286,.243,.066),(.222,.319,.267,.084),(.322,.335,.281,.093),
          (.973,.335,.281,.093),(1.048,.297,.246,.073),(1.048,.216,.167,.056),(.868,.211,.161,.052),(.840,.228,.185,.059)],
         [blue,blueEdge,recess],[(0,1),1,(0,1),1,0,2,2,2],c,True)
    pivot_to(o,p)
    plate('03 Fundo rebaixado do bocal '+name,p+a*.837,a,u,v,.232,.191,.060,.028,[recess,dark],c)
    for side in [-1,1]:
        sidepos=p+u*(.334*side)+a*.638
        plate('03 Canal das ranhuras '+name+str(side),sidepos,u*side,a,v,.278,.130,.037,.029,[recess,blueEdge],c)
        for j in range(4):
            # Inlaid color on an octagonal face; no geometry behind the light strip.
            center=sidepos+a*((j-1.5)*.110)+u*(side*.031)
            q=[tuple(center+a*x+v*y) for x,y in corners(.028,.074,.012)]
            if side<0:q.reverse()
            n='03 Ranhura ciano '+name+f' {side}:{j+1}'
            mesh=bpy.data.meshes.new(n);mesh.from_pydata(q,[],[tuple(range(8))]);mesh.update()
            mesh.materials.append(cyan);ob=bpy.data.objects.new(n,mesh);c.objects.link(ob);pivot_to(ob,center)
save(3,'Carcacas_Emissoras')
c=group('F04.04 | Aneis e lentes')
for name,p,a,u,v in diag:
    o=rr('04 Aro laranja octogonal '+name,p,a,u,
       [(.237,.981),(.357,.981),(.428,1.029),(.431,1.165),(.382,1.219),(.255,1.219),(.226,1.180),(.224,1.030)],
       [amber,amberEdge,amberDark],[2,2,0,1,0,1,2,2],c)
    pivot_to(o,p)
    def ring(z,r):return [tuple(p+a*z+r*(cos((j+.5)*tau/8)*u+sin((j+.5)*tau/8)*v)) for j in range(8)]
    V=ring(1.068,.207)+ring(1.182,.241)+ring(1.227,.204)+ring(1.247,.110)
    F=[tuple(range(8)),tuple(range(24,32))];mi=[0,2]
    for k in range(3):
        for i in range(8):
            j=(i+1)%8;F.append((8*k+i,8*k+j,8*(k+1)+j,8*(k+1)+i));mi.append((0,1,2)[k])
    pivot_to(build('04 Lente ciano facetada '+name,V,F,[cyanEdge,cyan,cyanCenter],mi,c),p)
save(4,'Aneis_e_Lentes')
c=group('F04.05 | Aneis de vento')
wind_centers=[]
for name,p,a,u,v in diag:
    for j,(offset,R,b) in enumerate([(1.407,.275,.045),(1.641,.327,.050),(1.895,.388,.054)],1):
        C=p+a*offset
        profile=[(R+b*cos((i+.5)*tau/4),b*.86*sin((i+.5)*tau/4)) for i in range(4)]
        o=rr(f'05 Vento {name} {j}',C,a,u,profile,[wind,windEdge],[1,0,1,0],c,10)
        pivot_to(o,C);wind_centers.append((a,p,C))
save(5,'Conjunto_Superior_Completo')
assert len(wind_centers)==12 and max((C-p).cross(a).length for a,p,C in wind_centers)<1e-6
assert fingerprint()==initial and input_sha==hashlib.sha256(source.read_bytes()).hexdigest()
new=[o for o in s.objects if o.type=='MESH' and o not in foundation]
for o in new:o.data.calc_loop_triangles()
(out/'auditoria.json').write_text(json.dumps(dict(locked_meshes=len(foundation),geometry_hash=initial,source_sha256=input_sha,stages=stages,emitters=4,azimuths=[45,135,225,315],pitch=44,wind_rings=12,mesh_objects_added=len(new),triangles_added=sum(len(o.data.loop_triangles) for o in new),no_studio=True),indent=2))
def render(cam,fn,wx,hy):
    s.camera=cam;s.render.resolution_x=wx;s.render.resolution_y=hy;s.render.filepath=str(out/fn);bpy.ops.render.render(write_still=True)
for j in [5,1,2,3,4]:
    for i in range(1,6):next(g for g in s.collection.children if g.name.startswith(f'F04.{i:02d}')).hide_render=(i>j)
    render(cam,f'F04_Passo_{j:02d}.png',780,657)
for i in range(1,6):next(g for g in s.collection.children if g.name.startswith(f'F04.{i:02d}')).hide_render=False
for c_,n_,w,h in [(front,'Frente',780,700),(top,'Topo',680,680),(close,'Detalhe',828,560)]:
    render(c_,f'F04_{n_}.png',w,h)

