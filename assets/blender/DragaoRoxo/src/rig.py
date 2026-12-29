"""blender -b --factory-startup --python rig.py -- <pasta_saida> <pasta_previa>
Malha única com textura-paleta, esqueleto, pesos, animações em loop, exporta .blend, .glb e .fbx."""
import bpy, sys, os, math, numpy as np
from mathutils import Matrix, Vector, Quaternion
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import forma, montar
S,PREV=sys.argv[sys.argv.index('--')+1:][:2]; os.makedirs(S,exist_ok=True); os.makedirs(PREV,exist_ok=True)
FPS=30; ESC=.5   # 12 un. -> ~6 studs de altura
montar.limpar(); montar.cena(); sc=bpy.context.scene; sc.render.fps=FPS
R=forma.dragao(); O=forma.ossos(); chao=min(v[2] for P in R if P.nome.startswith('Garra') for v in P.v)
tr=lambda x:Vector((np.asarray(x)-[0,0,chao])*ESC)
# ---- textura-paleta
nomes=list(montar.CORES); px=np.ones((32,32*len(nomes),4),np.float32)
for i,n in enumerate(nomes): px[:,32*i:32*i+32,:3]=np.array(montar.CORES[n])/255
im=bpy.data.images.new('DragaoRoxo_Paleta',px.shape[1],32); im.pixels[:]=px.ravel(); im.filepath_raw=S+'/DragaoRoxo_Paleta.png'; im.file_format='PNG'; im.save()
mt=bpy.data.materials.new('DragaoRoxo'); mt.use_nodes=True; nt=mt.node_tree; b=nt.nodes['Principled BSDF']; tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=im; tx.interpolation='Closest'
nt.links.new(tx.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.85; b.inputs['Specular IOR Level'].default_value=.15
# ---- malha única
V=[];F=[];Cc=[];W=[]
for P in R:
    k=len(V); V+=[tr(x) for x in P.v]; F+=[[i+k for i in f] for f in P.f]; Cc+=P.c; W+=forma.pesos(P)
me=bpy.data.meshes.new('DragaoRoxo'); me.from_pydata(V,[],F); me.materials.append(mt); uv=me.uv_layers.new(name='UVMap')
for f,c in zip(me.polygons,Cc):
    for l in f.loop_indices: uv.data[l].uv=((nomes.index(c)+.5)/len(nomes),.5)
montar.planos(me); ob=bpy.data.objects.new('DragaoRoxo',me); sc.collection.objects.link(ob)
# ---- esqueleto
ar=bpy.data.armatures.new('Esqueleto'); rg=bpy.data.objects.new('DragaoRoxo_Rig',ar); sc.collection.objects.link(rg)
bpy.context.view_layer.objects.active=rg; bpy.ops.object.mode_set(mode='EDIT'); p,C=forma.p,forma.C
FIM=dict(Root=p(C,1000,1100),Hips=p(C,1330,870),Chest=p(C,680,700),Head=p(C,400,350),Jaw=p(C,280,660),Tail1=O['Tail2'][0],Tail2=O['Tail3'][0],Tail3=O['Tail4'][0],Tail4=p(C,1555,463))
fl={'Ear':p(1387,918,243),'LegF':O['ShinF.L'][0],'ShinF':O['FootF.L'][0],'FootF':p(1120,690,1210),'LegB':O['ShinB.L'][0],'ShinB':O['FootB.L'][0],'FootB':p(1080,1180,1210),'Wing':O['WingTip.L'][0],'WingTip':p(1513,1303,470),'WingFinger':p(1281,1062,625)}
for k,v in fl.items(): FIM[k+'.L']=v; FIM[k+'.R']=v*[-1,1,1]
for k,(pv,pa) in O.items():
    e=ar.edit_bones.new(k); e.head=tr(pv); e.tail=tr(FIM[k]); e.use_deform=True
    if pa: e.parent=ar.edit_bones[pa]
bpy.ops.object.mode_set(mode='OBJECT')
for k in O: ob.vertex_groups.new(name=k)
for i,w in enumerate(W):
    for k,x in w.items(): ob.vertex_groups[k].add([i],x,'REPLACE')
ob.parent=rg; m=ob.modifiers.new('Esqueleto','ARMATURE'); m.object=rg
# ---- animação: rot em graus nos eixos do mundo (x+ = abaixa o focinho / leva a perna para trás; y+ = baixa a asa esquerda)
REST={k:ar.bones[k].matrix_local.to_3x3() for k in O}
def rot(v,asa=False):
    if isinstance(v,Matrix): return v
    x,y,z=[math.radians(a) for a in v]; X,Y,Z=[Matrix.Rotation(a,3,e) for a,e in((x,'X'),(y,'Y'),(z,'Z'))]
    return Y@X@Z if asa else X@Y@Z   # asa: abre para o lado (z), deita (x), bate (y)
def ld(d,k,v,mi=1): d[k+'.L']=v; d[k+'.R']=(v[0],-v[1]*mi,-v[2]*mi)
sen=lambda t,f=0:math.sin(2*math.pi*(t+f)); suave=lambda a:a*a*(3-2*a)
def chave(t,ks):
    """interpola suave entre [(tempo, valor)]"""
    for (a,x),(b_,y) in zip(ks,ks[1:]):
        if a<=t<=b_: u=suave((t-a)/(b_-a)); return tuple(np.array(x)*(1-u)+np.array(y)*u) if hasattr(x,'__len__') else x*(1-u)+y*u
    return ks[-1][1]
def cauda(d,am,t,f=0,sobe=0,at=.12):
    for i in range(4): d[f'Tail{i+1}']=(sobe,0,am*sen(t,f-at*i))
def parado(t):
    d={}; r=sen(t); d['Chest']=(1.2*r,0,0); d['Head']=(-1.5*r+1.5*sen(t,.1),2*sen(t,.2),3*sen(t,.05)); cauda(d,7,t)
    o=max(0,1-abs(t-.55)/.06); ld(d,'Ear',(3*r,0,4*r+16*o)); ld(d,'Wing',(3*r,5+3*r,0)); ld(d,'WingTip',(0,3*sen(t,-.1),0)); L={'Hips':(0,0,.05*r)}
    for k in('LegF.L','LegF.R','LegB.L','LegB.R'): L[k]=(0,0,-.05*r)
    d['LegF.L']=d['LegF.R']=(-1.2*r,0,0); return d,L,False
def passo(am,db,amC):
    def f(t):
        d={}
        for k,fa in(('LegF.L',0),('LegB.R',.05),('LegF.R',.5),('LegB.L',.55)):
            d[k]=(am*sen(t,fa),0,0); d[k.replace('Leg','Foot')]=(max(0,sen(t,fa+.72))*db,0,0)
        d['Hips']=(0,2*sen(t),0); d['Chest']=(1.5*sen(2*t),-1.5*sen(t),0); d['Head']=(-2*sen(2*t,.1),0,2*sen(t)); cauda(d,amC,t,.1,0); ld(d,'Ear',(5*sen(2*t,-.15),0,6)); ld(d,'Wing',(4*sen(2*t),6+4*sen(2*t,.1),0)); return d,{},True
    return f
def corrida(t):
    d={}
    for k,fa in(('LegF.L',0),('LegF.R',.1),('LegB.L',.5),('LegB.R',.6)):
        d[k]=(40*sen(t,fa),0,0); d[k.replace('Leg','Foot')]=(max(0,sen(t,fa+.72))*55,0,0)
    d['Hips']=(7*sen(t,.2),0,0); d['Chest']=(-8*sen(t,.2),0,0); d['Head']=(5*sen(t,.45)-3,0,0); cauda(d,3,t); 
    for i in range(4): d[f'Tail{i+1}']=(6*sen(t,.1-.1*i),0,3*sen(t,-.1*i))
    ld(d,'Ear',(-6+6*sen(t),0,18)); ld(d,'Wing',(-12,4+8*sen(t),6)); return d,{'Root':(0,0,.28*max(0,sen(t,.1)))},'pulo'
def voo(am,base,corpo,sobe,pern):
    def f(t):
        d={}; w=sen(t); w2=sen(t,-.13); d['Hips']=(corpo-3*w,0,0); d['Chest']=(3*w,0,0); d['Head']=(-corpo*.8-3*w,0,2*sen(t,.2))
        ld(d,'Wing',(48,base+am*w,-38)); ld(d,'WingTip',(0,am*.55*w2,-14)); ld(d,'WingFinger',(0,am*.3*w2,-6))
        ld(d,'LegF',(pern+5*w2,0,0)); ld(d,'FootF',(pern*.9,0,0)); ld(d,'LegB',(pern*1.1+6*w2,0,0)); ld(d,'FootB',(pern*.6,0,0))
        for i in range(4): d[f'Tail{i+1}']=(-4+6*sen(t,-.15-.1*i),0,2*sen(t,.3-.1*i))
        ld(d,'Ear',(-4+5*w2,0,12)); return d,{'Root':(0,0,2.2+sobe*-sen(t,-.02))},'ar'
    return f
def planar(t):
    d={}; r=sen(t); d['Hips']=(8,5*r,0); d['Head']=(-7,0,4*r); ld(d,'LegF',(38,0,0)); ld(d,'FootF',(40,0,0)); ld(d,'LegB',(42,0,0)); ld(d,'FootB',(25,0,0))
    d['Wing.L']=(52,2+4*r,-38); d['Wing.R']=(52,-2+4*r,38); ld(d,'WingTip',(0,3*sen(t,.2),-14)); cauda(d,6,t,0,-3); ld(d,'Ear',(-4+3*sen(3*t),0,16)); return d,{'Root':(0,0,2.2+.12*sen(t,.25))},'ar'
def mordida(t):
    d={}; a=chave(t,[(0,0),(.28,-1),(.45,1),(.6,.9),(1,0)]); d['Hips']=(-3*a,0,0); d['Chest']=(7*a,0,0); d['Head']=(chave(t,[(0,0),(.28,-22),(.45,20),(.6,14),(1,0)]),0,0)
    ld(d,'Ear',(0,0,chave(t,[(0,0),(.28,22),(.5,-6),(1,0)]))); ld(d,'Wing',(0,chave(t,[(0,0),(.28,-14),(.45,34),(1,0)]),chave(t,[(0,0),(.3,0),(.45,-20),(1,0)]))); cauda(d,8*math.sin(math.pi*t),t)
    ld(d,'LegF',(chave(t,[(0,0),(.28,6),(.45,-10),(.6,-8),(1,0)]),0,0)); ld(d,'LegB',(chave(t,[(0,0),(.28,-4),(.45,10),(.6,8),(1,0)]),0,0)); return d,{'Root':(0,chave(t,[(0,0),(.28,.25),(.45,-.7),(.6,-.6),(1,0)]),0)},True
def alegre(t):
    d={}; h=chave(t,[(0,0),(.18,-1),(.45,1),(.72,-.8),(1,0)]); ar_=max(0,math.sin(math.pi*min(1,max(0,(t-.22)/.44)))); d['Hips']=(-9*ar_,0,0); d['Head']=(-10*ar_+6*max(0,-h),0,8*sen(2*t)*ar_)
    ld(d,'LegF',(-25*ar_-4*max(0,-h),0,0)); ld(d,'FootF',(40*ar_,0,0)); ld(d,'LegB',(20*ar_,0,0)); ld(d,'FootB',(20*ar_,0,0)); ld(d,'Wing',(0,30*ar_+14*math.sin(6*math.pi*t)*ar_,-40*ar_)); cauda(d,16*math.sin(math.pi*t),2*t); ld(d,'Ear',(0,0,-14*ar_+8*max(0,-h)))
    return d,{'Root':(0,0,1.3*ar_)},'pulo'
def dormir(t):
    r=sen(t); d={}; d['Head']=(14+1.5*r,10,18); d['Chest']=(1.5*r,0,0); ld(d,'LegF',(-72,0,0)); ld(d,'FootF',(-14,0,0)); ld(d,'LegB',(-62,0,0)); ld(d,'FootB',(-24,0,0))
    for i in range(4): d[f'Tail{i+1}']=(5 if i<2 else 0,0,-24+1.5*sen(t,-.1*i))
    ld(d,'Ear',(0,0,22+2*r)); ld(d,'Wing',(-34,16+2*r,8)); ld(d,'WingTip',(16,0,0)); return d,{},True
import fogo
def sopro(t):
    d,L=fogo.pose(t); return {k:(Matrix(v.tolist()) if getattr(v,'ndim',1)==2 else v) for k,v in d.items()},{k:tuple(np.array(v)*ESC) for k,v in L.items()},'ar'
ANIM=dict(FireBreath=(sopro,42),Idle=(parado,72),Walk=(passo(24,30,8),30),Run=(corrida,16),Fly=(voo(36,6,10,.3,34),24),Hover=(voo(32,4,-20,.18,26),22),Glide=(planar,72),Bite=(mordida,26),HappyJump=(alegre,34),LieDown=(dormir,90))
VV=np.array([list(v) for v in V]); BX={k:np.array(ar.bones[k].matrix_local) for k in O}
pes=[i for i,w in enumerate(W) if any(k.startswith('Foot') for k in w)]
def pernas(d,ch):
    """as animações dizem coxa e quanto a pata dobra; aqui a dobra vira joelho + tornozelo, e no chão a sola fica paralela ao piso"""
    if any(k.startswith('Shin') for k in d): return d
    for q in('F.L','F.R','B.L','B.R'):
        c=d.get('Leg'+q,(0,0,0))[0]; b_=d.get('Foot'+q,(0,0,0))[0]; s=.7*b_
        if ch in(True,'pulo') and abs(c)<60: f=.45*b_-.8*c-.35*s
        else: f=.45*b_
        d['Shin'+q]=(s,0,0); d['Foot'+q]=(f,0,0)
    return d
def menor_z(d,L):
    """altura do ponto mais baixo com a pose (mesma conta do esqueleto)"""
    M={}
    for k,(pv,pa) in O.items():
        pv=np.array(tr(pv)); Rr=np.array(rot(d.get(k,(0,0,0)),k[:5]=='Wing.')); m=np.eye(4); m[:3,:3]=Rr; m[:3,3]=pv-Rr@pv+np.array(L.get(k,(0,0,0))); M[k]=m if pa is None else M[pa]@m
    A=np.c_[VV,np.ones(len(VV))]; Z=np.zeros(len(VV))
    for k in O:
        w=np.array([x.get(k,0) for x in W]); q=w>0; Z[q]+=w[q]*(A[q]@M[k][2])
    return Z.min()
rg.animation_data_create(); rel=[]
for n,(f,N) in ANIM.items():
    ac=bpy.data.actions.new(n); ac.use_fake_user=True; rg.animation_data.action=ac; ult={}
    for fr in range(N+1):
        d,L,ch=f((fr%N)/N if n not in('Bite','HappyJump','FireBreath') else fr/N); L=dict(L); d=pernas(d,ch)
        if ch in(True,'pulo'):
            z=menor_z(d,{k:v for k,v in L.items() if k!='Root'}); r=L.get('Root',(0,0,0)); L['Root']=(r[0],r[1],r[2]-z)
        for k in O:
            pb=rg.pose.bones[k]; pb.rotation_mode='QUATERNION'; q=(REST[k].inverted()@rot(d.get(k,(0,0,0)),k[:5]=='Wing.')@REST[k]).to_quaternion()
            if k in ult and ult[k].dot(q)<0: q.negate()
            ult[k]=q; pb.rotation_quaternion=q; pb.location=REST[k].inverted()@Vector(L.get(k,(0,0,0)))
            pb.keyframe_insert('rotation_quaternion',frame=fr); pb.keyframe_insert('location',frame=fr)
    ac.frame_range=(0,N); ac.use_cyclic=n not in('Bite','HappyJump','FireBreath'); rel.append((n,N))
# confere: laço fecha e nenhum vértice atravessa o chão nas animações de solo
dg=bpy.context.evaluated_depsgraph_get
for n,N in rel:
    rg.animation_data.action=bpy.data.actions[n]; Zs=[];P0=None
    for fr in sorted({0,N//4,N//2,3*N//4,N}):
        sc.frame_set(fr); e=ob.evaluated_get(dg()); X=np.array([v.co for v in e.data.vertices]); Zs.append(X[:,2].min()); P0=X if fr==0 else P0
    print('ANIM',n,N,'quadros; laço',round(float(abs(X-P0).max()),4),'z mín',np.round(Zs,2).tolist())
def solta():
    rg.animation_data.action=None
    for pb in rg.pose.bones: pb.rotation_quaternion=(1,0,0,0); pb.location=(0,0,0)
if os.environ.get('JOGO'): exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'jogo.py'),encoding='utf8').read(),'jogo.py','exec'))
if os.environ.get('VIDEO'): exec(compile(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'video.py'),encoding='utf8').read(),'video.py','exec'))
# ---- silhuetas do sopro: câmera ortográfica de lado, nos mesmos 28 instantes da referência
if os.environ.get('FOGO'):
    rg.animation_data.action=bpy.data.actions['FireBreath']; s=sc; s.render.resolution_x,s.render.resolution_y=560,480; s.render.film_transparent=True
    cd=bpy.data.cameras.new('Lado'); cd.type='ORTHO'; cd.ortho_scale=14; co=bpy.data.objects.new('Lado',cd); sc.collection.objects.link(co); co.location=(-30,-1.6,5.2); co.rotation_euler=(math.pi/2,0,-math.pi/2)
    ch=fogo.chama_malha(bpy); sc.collection.objects.link(ch); saida=os.environ['FOGO']; os.makedirs(saida,exist_ok=True); qs=[int(x) for x in os.environ.get('QUADROS','').split(',') if x] or range(46,74)
    for f in qs:
        x=(f-46)*42/27; sc.frame_set(int(x),subframe=x%1); c_=fogo.valor('chama',f); ch.hide_render=c_<.03
        ch.matrix_world=rg.matrix_world@rg.pose.bones['Head'].matrix@ar.bones['Head'].matrix_local.inverted()@Matrix.Translation(tr(fogo.BOCA))@Matrix.Rotation(math.radians(fogo.CAI),4,'X')@Matrix.Scale(ESC,4)@Matrix.Diagonal((.35+.65*c_,max(c_,.01),.35+.65*c_,1))
        montar.render(co,f'{saida}/{f}.png')
    sys.exit(0)
# ---- prévia
vis=sys.argv[-1].startswith('previa'); so=sys.argv[-1].split('=')[1].split(',') if '=' in sys.argv[-1] else list(ANIM)
if vis:
    s=sc; s.render.resolution_x,s.render.resolution_y=360,300; s.render.film_transparent=False; s.world.node_tree.nodes['Background'].inputs[0].default_value=(.68,.62,.6,1)
    c=[math.radians(52),.16,34,1.55*34*1810/360/100*.0+1.,0,0]
    cd=bpy.data.cameras.new('Previa'); co=bpy.data.objects.new('Previa',cd); sc.collection.objects.link(co); cd.lens=60; co.location=(12.5,-15,7.6); co.rotation_euler=(Vector((0,.3,3.9))-co.location).to_track_quat('-Z','Y').to_euler()
    pl=bpy.data.meshes.new('Chao'); pl.from_pydata([(-30,-30,0),(30,-30,0),(30,30,0),(-30,30,0)],[],[(0,1,2,3)]); po=bpy.data.objects.new('Chao',pl); pl.materials.append(bpy.data.materials.new('chao')); pl.materials[0].diffuse_color=(.6,.55,.53,1); sc.collection.objects.link(po)
    for n,N in [x for x in rel if x[0] in so]:
        rg.animation_data.action=bpy.data.actions[n]; os.makedirs(f'{PREV}/{n}',exist_ok=True)
        for i,fr in enumerate(range(0,N,2)): sc.frame_set(fr); montar.render(co,f'{PREV}/{n}/{i:03d}.png')
    for o in (po,co): bpy.data.objects.remove(o)
# ---- exporta
solta(); sc.frame_set(0)
for o in list(bpy.data.objects):
    o.select_set(o in(ob,rg))
bpy.context.view_layer.objects.active=rg
bpy.ops.export_scene.gltf(filepath=S+'/DragaoRoxo.glb',use_selection=True,export_animations=True,export_animation_mode='ACTIONS')
FB=dict(use_selection=True,object_types={'ARMATURE','MESH'},add_leaf_bones=False,path_mode='COPY',embed_textures=True,mesh_smooth_type='FACE',bake_anim_simplify_factor=0,bake_anim_use_nla_strips=False)
bpy.ops.export_scene.fbx(filepath=S+'/DragaoRoxo_Rig.fbx',bake_anim=False,**FB)
os.makedirs(S+'/animacoes_fbx',exist_ok=True)
for n,N in rel:
    rg.animation_data.action=bpy.data.actions[n]; sc.frame_start,sc.frame_end=0,N
    bpy.ops.export_scene.fbx(filepath=f'{S}/animacoes_fbx/DragaoRoxo_{n}.fbx',bake_anim=True,bake_anim_use_all_actions=False,**FB)
rg.animation_data.action=bpy.data.actions['Idle']; sc.frame_start,sc.frame_end=0,72; bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=S+'/DragaoRoxo_Rig.blend'); print('TRI',sum(len(f)-2 for f in F),'OSSOS',len(O),'VERT',len(V))
