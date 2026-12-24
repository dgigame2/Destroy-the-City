import bpy,bmesh,math,sys,json,hashlib,struct
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,tau,sqrt
root=Path(sys.argv[-1]);out=root/'fase05-vortice';out.mkdir(exist_ok=True)
source=root/'fase04-conjunto-superior'/'F04_05_Conjunto_Superior_Completo.blend'
bpy.ops.wm.open_mainfile(filepath=str(source))
s=bpy.context.scene;bpy.context.view_layer.update()
foundation=[o for o in s.objects if o.type=='MESH']
prev=(root/'build_fase02_dutos_r02.py').read_text(encoding='utf-8-sig')
p4=(root/'build_fase04_superior.py').read_text(encoding='utf-8-sig')
def extract(src,a,b):
    q=src.index(a);exec(src[q:src.index(b,q)],globals())
extract(prev,'def fingerprint():','sig=fingerprint()')
extract(prev,'def material(','orange=material')
extract(prev,'def group(','c0=group')
extract(prev,'def camera(','cam=camera')
extract(prev,'def bmcheck(','def save')
extract(p4,'def emiss(','cyan=emiss')
extract(p4,'def mist(','wind=mist')
extract(p4,'def rr(','c0=group')
initial=fingerprint();source_sha=hashlib.sha256(source.read_bytes()).hexdigest()
Z=Vector((0,0,1));X=Vector((1,0,0));O=Vector()
f4=next(o for o in foundation if o.name=='02 Faixa superior do vao central')
rim=max((f4.matrix_world@v.co).z for v in f4.data.vertices)
Z0=rim+.008
M=lambda n,c,r=.68:material('F05 '+n,c,r)
blue=M('Azul marinho fosco',(.044,.097,.185)); blueEdge=M('Chanfro azul-aco',(.087,.152,.241))
deep=M('Parede interna azul profunda',(.015,.038,.078)); gray=M('Cinza claro fosco',(.54,.61,.67)); grayEdge=M('Chanfro cinza claro',(.69,.75,.80))
orange=M('Laranja fosco',(.80,.276,.055));orangeEdge=M('Chanfro laranja',(.94,.428,.104))
c0=group('90e | Cameras da Fase 05')
cam=camera('F05 | Tres quartos',(2.0,-11.0,9.0),(0,0,3.52),10.1)
front=camera('F05 | Frente',(0,-12,3.82),(0,0,3.82),8.85)
top=camera('F05 | Topo',(0,-.0001,14),(0,0,0),7.9)
detail=camera('F05 | Tornado',(2,-11,10.9),(0,0,5.83),6.1)
s.render.resolution_x=800;s.render.resolution_y=715;s.render.resolution_percentage=100;s.cycles.samples=24
s.cycles.use_denoising=True;s.cycles.transparent_max_bounces=24
s.render.fps=24;s.frame_start=1;s.frame_end=144
bpy.context.preferences.filepaths.save_version=0
stages=[]
def save(k,name):
    s.frame_set(30)
    bpy.context.view_layer.update();assert fingerprint()==initial
    s.camera=cam;s.render.filepath='//F05_Passo_%02d.png'%k
    p=out/(f'F05_{k:02d}_'+name+'.blend')
    bpy.ops.wm.save_as_mainfile(filepath=str(p));stages.append(p.name)
c=group('F05.01 | Bocal central')
nozzle=rr('01 Corpo octogonal oco',Z*Z0,Z,X,
    [(.286,-.127),(.378,-.127),(.378,-.023),(.531,-.023),(.535,.035),(.494,.074),(.445,.088),
    (.426,.209),(.461,.298),(.523,.330),(.561,.370),(.561,.432),(.529,.472),(.412,.472),
    (.369,.426),(.348,.358),(.316,.235),(.295,.094)],
    [blue,blueEdge,deep,gray,grayEdge,orange,orangeEdge],
    [2,0,3,3,4,5,0,0,6,4,5,4,3,1,0,2,2,2],c)
for i in range(4):
    r=Vector((cos(i*pi/2),sin(i*pi/2),0));t=Z.cross(r)
    plate('01 Presilha de apoio '+str(i+1),r*.386+Z*(Z0+.181),r,t,Z,.070,.125,.032,.056,[gray,grayEdge],c)
assert abs(max(v.co.z for v in nozzle.data.vertices)-(Z0+.472))<1e-6
save(1,'Bocal_Central')
def veil(n,col,opa,emit,wire=0):
    m=mist(n,col,opa,emit)
    if wire:
        nt=m.node_tree;N=nt.nodes;L=nt.links
        w=N.new('ShaderNodeWireframe');w.inputs[0].default_value=.007
        e=N.new('ShaderNodeEmission');e.inputs[0].default_value=(.17,.68,.81,1);e.inputs[1].default_value=.52
        out=N.get('Material Output');base=out.inputs[0].links[0].from_socket
        mx=N.new('ShaderNodeMixShader');L.new(w.outputs[0],mx.inputs[0]);L.new(base,mx.inputs[1])
        L.new(e.outputs[0],mx.inputs[2]);L.new(mx.outputs[0],out.inputs[0])
    return m
vat=[veil('Funil | petroleo translúcido',(.075,.37,.52),.22,.31,1),
     veil('Funil | ciano medio translúcido',(.105,.52,.65),.28,.37,1),
     veil('Funil | face clara translúcida',(.168,.67,.77),.34,.44,1),
     veil('Funil | face interna leve',(.06,.39,.54),.15,.29),
     veil('Funil | borda branca ciano',(.35,.76,.82),.53,.46,1)]
def spin(name,c,turns,phase):
    ob=bpy.data.objects.new(name,None);c.objects.link(ob);ob.empty_display_size=.17
    ob['frames_loop']=144
    for f in (1,145):
        ob.rotation_euler.z=phase+turns*tau*(f-1)/144
        ob.keyframe_insert(data_path='rotation_euler',index=2,frame=f)
    for lay in ob.animation_data.action.layers:
      for strip in lay.strips:
        bag=strip.channelbag(ob.animation_data.action_slot)
        if bag:
            for fc in bag.fcurves:
                for k in fc.keyframe_points:k.interpolation='LINEAR'
                fc.modifiers.new('CYCLES')
    return ob
c=group('F05.02 | Funil interno')
origin=Z*(Z0+.287);H=1.83
levels=[(0,.208),(.083,.213),(.205,.246),(.339,.286),(.483,.352),(.618,.448),(.748,.563),(.865,.681),(.951,.780),(1,.826)]
def rho(t):
    for (a,r),(b,s) in zip(levels,levels[1:]):
        if t<=b:return r+(s-r)*(t-a)/(b-a)
    return levels[-1][1]
n=12;N=len(levels);V=[];F=[];I=[]
for f in (0,1):
    for j,(t,r) in enumerate(levels):
        for i in range(n):
            a=i*tau/n+t*2.65
            r0=(r-.028*f)*(1+.052*sin(3*a-3.0*t)+.020*cos(5*a+1.1*t))
            V.append((r0*cos(a),r0*sin(a),H*t))
for side in (0,1):
    for j in range(N-1):
        for i in range(n):
            nxt=(i+1)%n;a=side*N*n+j*n
            F.extend([(a+i,a+nxt,a+n+i),(a+nxt,a+n+nxt,a+n+i)])
            ix=(0,1,1,2,1,0,1,2,1,0,1,2)[(i+j//3)%12]
            I.extend([3 if side else ix,3 if side else (ix+1)%3])
for j in (0,N-1):
    a=j*n;b=N*n+a
    for i in range(n):
        k=(i+1)%n;F.append((a+i,a+k,b+k,b+i));I.append(4)
fun=build('02 Funil de vento | casca triangulada',V,F,vat,I,c)
fun.parent=spin('02 Eixo vertical do funil',c,1,.23)
fun.parent.location=origin
assert max(Vector(V[i]).xy.length for i in range(n))<.315
assert origin.z<Z0+.472
save(2,'Funil_Interno')
c=group('F05.03 | Faixas de vento')
wp=[veil('Faixa branca ciano',(.44,.75,.82),.42,.47),veil('Faixa | bordas claras',(.60,.88,.92),.62,.64),veil('Faixa | verso',(.19,.54,.65),.30,.32)]
carrier=spin('03 Rotacao das faixas',c,1,.19);carrier.location=origin
def ribbon(k,t0,t1,turns,phase,wmax,m):
    V=[];F=[];I=[]
    P=[(-1,-.20),(-.73,-.5),(.65,-.5),(1,-.22),(1,.22),(.73,.5),(-.65,.5),(-1,.22)]
    for i in range(m+1):
        u=i/m;a=phase+tau*turns*u;t=t0+(t1-t0)*u
        taper=.13+.87*sin(pi*u)**.46
        r=rho(min(t,1))+.057+.095*t
        for wz,dr in P:
            width=wmax*taper*(.51+.49*t)
            rr_=r+dr*(.097+.050*t)*taper
            V.append((rr_*cos(a),rr_*sin(a),H*t+wz*width))
    for j in range(m):
        for i in range(8):
            nx=(i+1)%8;a=j*8;F.append((a+i,a+nx,a+8+nx,a+8+i));I.append((1,2,1,1,1,0,1,1)[i])
    F.extend([tuple(range(8)),tuple(range(m*8,(m+1)*8))]);I.extend([1,1])
    o=build('03 Faixa helicoidal '+str(k),V,F,wp,I,c);o.parent=carrier
ribbon(1,.11,1.032,2.12,2.2,.093,37)
ribbon(2,.30,.944,1.52,-.70,.080,27)
ribbon(3,.64,1.079,.85,2.65,.075,16)
save(3,'Faixas_Espirais')
c=group('F05.04 | Particulas ionizadas')
cols=[(.85,.035,.39),(.07,.70,.96),(.44,.075,.89),(.09,.78,.90)]
pm=[[emiss('Particula %d | cor'%i,col,.93),emiss('Particula %d | face clara'%i,tuple(min(1,ch*.68+.18) for ch in col),1.7),emiss('Particula %d | sombra'%i,tuple(ch*.63 for ch in col),.65)] for i,col in enumerate(cols)]
particle_carriers=[spin('04 Orbita media',c,1,.68),spin('04 Orbita superior',c,2,.39)]
for k,ob in enumerate(particle_carriers):ob.location=origin
sizes=(.051,.038,.071,.041,.034,.058,.044,.063,.037,.058,.035,.049)
particles=[]
for j in range(12):
    ia=j%6;lev=j//6;t=(.47 if lev==0 else .75)+(.032,-.045,.052,-.025,.078,-.014)[ia]
    a=ia*tau/6+(0 if lev==0 else .51)+(.018,-.11,.045,.006,.086,-.12)[ia]
    r=rho(t)+(.27,.31,.43,.22,.35,.27)[ia]
    d=sizes[j];k=j%3
    if k<2:
        elong=(1.55 if k==0 else 1)
        vv=[(d,0,0),(0,d,0),(-d,0,0),(0,-d,0),(0,0,d*elong),(0,0,-d*elong)]
        ff=[(i,(i+1)%4,h) for h in [4,5] for i in range(4)]
    else:
        rr_=d*.88
        ring=corners(rr_,rr_,rr_*.31)
        vv=[(x,y,z) for z in (-rr_,rr_) for x,y in ring]
        ff=[tuple(range(8)),tuple(range(8,16))]+[(i,(i+1)%8,8+(i+1)%8,8+i) for i in range(8)]
    ob=build(f'04 Particula {j+1:02d}',vv,ff,pm[j%4],[(0,1,0,2)[i%4] for i in range(len(ff))],c)
    ob.parent=particle_carriers[lev];ob.location=(r*cos(a),r*sin(a),H*t);ob.rotation_euler=(.34*j,.21*j,.65*j)
    particles.append(ob)
save(4,'Vortice_Completo')
anim=[fun,carrier,*particles];positions=[]
for f in (1,145):
    s.frame_set(f);positions.append([ob.matrix_world.copy() for ob in anim])
err=max(abs(a[r][c]-b[r][c]) for a,b in zip(*positions) for r in range(4) for c in range(4))
assert err<5e-6,err
assert len(particles)==12 and fingerprint()==initial and source_sha==hashlib.sha256(source.read_bytes()).hexdigest()
s.frame_set(30)
new=[o for o in s.objects if o.type=='MESH' and o not in foundation]
for o in new:o.data.calc_loop_triangles()
(out/'auditoria.json').write_text(json.dumps(dict(locked_meshes=len(foundation),geometry_hash=initial,source_sha256=source_sha,stages=stages,nozzle_center=[0,0,Z0],funnel_axis=[0,0,1],funnel_height=H,funnel_top_diameter=2*rho(1),ribbons=3,particles=12,triangles_added=sum(len(o.data.loop_triangles) for o in new),loop_frames=144,loop_seconds=6,loop_matrix_error=err,no_studio=True),indent=2))
def render(cam,fn,wx,hy):
    s.camera=cam;s.render.resolution_x=wx;s.render.resolution_y=hy;s.render.filepath=str(out/fn);bpy.ops.render.render(write_still=True)
for j in [4,1,2,3]:
    for i in range(1,5):next(g for g in s.collection.children if g.name.startswith(f'F05.{i:02d}')).hide_render=(i>j)
    render(cam,f'F05_Passo_{j:02d}.png',800,760)
for i in range(1,5):next(g for g in s.collection.children if g.name.startswith(f'F05.{i:02d}')).hide_render=False
for c_,n_,ww,hh in [(front,'Frente',810,820),(top,'Topo',690,690),(detail,'Detalhe',870,690)]:
    render(c_,f'F05_{n_}.png',ww,hh)



