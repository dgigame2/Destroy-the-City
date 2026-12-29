# Rodado de dentro do rig.py com VIDEO=<pasta>: filma o sopro como no jogo, com as partículas de fogo do jogo
# (ObjectFx/jogo/Fogo_4x4.png e os números das 3 camadas do BabyDragon em src/client/City/ObjectFx.luau).
import random
D=os.environ['VIDEO']; os.makedirs(D,exist_ok=True); qs=[int(x) for x in os.environ['QUADROS'].split(',')]
INI,FIM_,TOTAL=.45,2.1,2.9; U=1/1.7   # segundos; U = unidade do jogo -> daqui
def clipe(a):   # igual a src/shared/Logic/BoneClip.breath
    if a<=INI: return max(.35-(INI-a),0)
    if a>=FIM_: return min(.85+a-FIM_,1.35)
    if a<INI+.05: return .35+a-INI
    m=FIM_-INI-.05; n=max(round(m/.45),1); return .4+((a-INI-.05)/m*n)%1*.45
s=sc; s.render.resolution_x,s.render.resolution_y=1280,720; s.render.film_transparent=False; s.world.node_tree.nodes['Background'].inputs[0].default_value=(.42,.62,.88,1); s.eevee.taa_render_samples=16
ACAO=os.environ.get('ACAO','FireBreath'); rg.animation_data.action=bpy.data.actions[ACAO]
def poe(a): x=clipe(a)/1.35*42; sc.frame_set(int(x),subframe=x%1)
def boca():
    m=rg.matrix_world@rg.pose.bones['Head'].matrix@ar.bones['Head'].matrix_local.inverted()@Matrix.Translation(tr(fogo.BOCA))@Matrix.Rotation(math.radians(fogo.CAI),4,'X'); return m.translation.copy(),(m.to_3x3()@Vector((0,-1,0))).normalized()
tr_=[]
for i in range(int(TOTAL*30)+1): poe(i/30); tr_.append(boca())
def em(a): i=min(a*30,len(tr_)-1.001); k=int(i); u=i-k; return tr_[k][0].lerp(tr_[k+1][0],u),tr_[k][1].lerp(tr_[k+1][1],u).normalized()
random.seed(4); FAR=14*U; B_=[]
for taxa,tam,cres,vida,abre in((45,2.2,1.6,.4,3),(65,3.8,2.2,.55,7),(35,5,2.1,.72,11)):
    for i in range(int(taxa*(FIM_-INI))):
        n=INI+i/taxa; p0,d=em(n); vi=vida*random.uniform(.9,1.1); d=d.copy(); d.rotate(Matrix.Rotation(math.radians(random.uniform(-abre,abre)),3,'X')@Matrix.Rotation(math.radians(random.uniform(-abre,abre)),3,'Z'))
        B_.append((n,vi,p0,d*(FAR/vida*random.uniform(1.05,1.25)),tam*U,cres,random.uniform(0,6.28),math.radians(random.uniform(-90,90))))
im=bpy.data.images.load(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../ObjectFx/jogo/Fogo_4x4.png'))
m=bpy.data.materials.new('FogoDoJogo'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=im; tx.extension='CLIP'; e=nt.nodes.new('ShaderNodeEmission'); tp=nt.nodes.new('ShaderNodeBsdfTransparent'); mx=nt.nodes.new('ShaderNodeMixShader'); o=nt.nodes.new('ShaderNodeOutputMaterial')
nt.links.new(tx.outputs[0],e.inputs[0]); nt.links.new(tx.outputs[1],mx.inputs[0]); nt.links.new(tp.outputs[0],mx.inputs[1]); nt.links.new(e.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],o.inputs[0]); m.surface_render_method='DITHERED'
fo=bpy.data.objects.new('Fogo',bpy.data.meshes.new('Fogo')); fo.data.materials.append(m); sc.collection.objects.link(fo); fo.visible_shadow=False
def fogo_em(a,cam):
    R_=cam.matrix_world.to_3x3(); V=[];F_=[];UV=[]
    for n,vi,p0,v,t0,cr,ro,rs in B_:
        g=a-n
        if not 0<=g<vi: continue
        u=g/vi; q=p0+v*g; h=t0*(1+(cr-1)*u)/2; an=ro+rs*g; c=int(u*16); b=len(V)
        for x,y in((-1,-1),(1,-1),(1,1),(-1,1)): V.append(q+R_@Vector(((x*math.cos(an)-y*math.sin(an))*h,(x*math.sin(an)+y*math.cos(an))*h,0))); UV.append(((c%4+(x+1)/2)/4,1-(c//4+1-(y+1)/2)/4))
        F_.append((b,b+1,b+2,b+3))
    me=bpy.data.meshes.new('f'); me.from_pydata(V,[],F_); me.materials.append(m)
    uv=me.uv_layers.new(name='u')
    for i,x in enumerate(UV): uv.data[i].uv=x
    fo.data=me
def camera(nome,loc,alvo,lente=None,orto=None):
    cd=bpy.data.cameras.new(nome); co=bpy.data.objects.new(nome,cd); sc.collection.objects.link(co); co.location=loc; co.rotation_euler=(Vector(alvo)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    if orto: cd.type='ORTHO'; cd.ortho_scale=orto
    else: cd.lens=lente
    return co
CAMS=dict(perto=camera('perto',(-17,-17,8),(0,-4.6,5),42),lado=camera('lado',(-30,-4.2,4.6),(0,-4.2,4.6),orto=19),pernas=camera('pernas',(-17,-11,4.6),(0,-.4,3.6 if ACAO in('Run','Walk') else 5),40)); bpy.context.view_layer.update()
co=CAMS[os.environ['CAM']]
if ACAO!='FireBreath':
    for i in qs: sc.frame_set(i); montar.render(co,f'{D}/{ACAO}_{i:03d}.png')
    sys.exit(0)
for i in qs: poe(i/30); fogo_em(i/30,co); montar.render(co,f'{D}/{os.environ["CAM"]}_{i:03d}.png')
sys.exit(0)
