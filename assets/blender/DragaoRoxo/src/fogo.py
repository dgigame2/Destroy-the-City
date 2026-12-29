"""Sopro de fogo: movimento medido quadro a quadro na referência (EMBER, "8 Dragons", PinkHoRNet, itch.io: 20 fps, quadros 46-73)
e passado para o nosso esqueleto. Nenhum desenho da referência é usado no modelo, só ângulos e tempo."""
import numpy as np, math
from forma import p,C,ossos
# asa perto: braço (ombro->punho) e mão (punho->ponta), em px da referência, x para a frente, y para baixo
ASA={46:((-4,-73),(-70,-55)),48:((-20,-58),(-73,-27)),49:((-36,-36),(-67,1)),50:((-70,110),None),51:((-65,112),None),52:((-39,-69),(-28,86)),53:((-24,-77),(-33,83)),
 54:((3,-74),(-70,-55)),56:((-3,-73),(-70,-55)),57:((-4,-61),(-68,-39)),58:((-19,-44),(-67,-10)),59:((-75,100),None),60:((-70,105),None),61:((-34,-75),(-31,84)),62:((-26,-77),(-33,83)),
 63:((3,-74),(-70,-55)),66:((-3,-73),(-70,-55)),67:((-4,-61),(-68,-39)),68:((-19,-44),(-67,-6)),69:((-75,102),None),70:((-68,108),None),71:((-38,-72),(-29,85)),72:((-34,-75),(-34,84)),73:((-4,-73),(-70,-55))}
K=dict(
 corpo={46:0,48:-5,49:-13,50:-16,51:-13,52:-6,53:4,54:8,57:5,59:1,60:1,61:4,63:8,66:6,67:2,69:-3,70:-3,72:-1,73:0},
 cabeca={46:8,48:-12,49:-20,50:-22,51:-14,52:-20,53:0,54:4,57:-4,58:-5,59:-3,60:2,61:4,63:5,65:5,66:4,67:0,69:8,70:9,72:9,73:8},
 boca={46:0,48:0,50:0,51:0,52:38,53:48,54:50,65:50,66:44,67:30,68:18,69:0,73:0},
 frente={46:0,48:-10,49:-17,50:-19,51:-11,52:-2,53:4,54:12,65:12,66:8,67:4,69:0,73:0},
 alto={46:0,48:12,49:20,50:19,51:12,52:6,53:-7,54:-6,57:0,58:3,59:7,60:7,61:3,63:-5,66:-3,67:2,69:5,70:8,72:4,73:0},
 cauda={46:290,48:310,49:319,50:319,51:314,52:302,53:292,54:288,57:298,58:305,59:304,60:296,61:290,63:288,66:290,67:297,69:305,70:299,72:291,73:290},
 sobe={46:0,50:1.35,52:.5,54:-.45,57:.2,59:.9,61:.2,63:-.3,67:.2,70:1.05,73:0},
 asa_alta={46:.45,51:.45,52:.7,53:.7,54:.45,60:.45,61:.7,62:.7,63:.45,70:.45,71:.7,72:.7,73:.45},
 asa_fora={46:1,48:.6,50:0,51:0,53:1,56:1,58:.5,59:0,60:0,61:1,66:1,68:.5,69:0,70:0,71:1,73:1},
 chama={46:0,52:0,53:.5,54:1,65:1,66:.45,67:.08,68:0,73:0})
BOCA=p(C,430,632); CAI=22.   # ponto de saída do fogo (repouso) e quanto a chama desce em relação à cabeça
def valor(nome,f):
    k=K[nome]; return float(np.interp(f,list(k),list(k.values())))
def _asa(f):
    A=[]
    for q in ASA: 
        a,h=ASA[q]
        if h is None:   # braço e mão alinhados na referência: divide o vetor e deixa um cotovelo de 44 graus para a membrana não virar linha
            v=1.25*np.array(a,float); L=np.linalg.norm(v); g=math.atan2(v[1],v[0]); a=(.47*L*math.cos(g+.18),.47*L*math.sin(g+.18)); h=(.53*L*math.cos(g-.16),.53*L*math.sin(g-.16))
        A.append([*a,*h])
    A=np.array(A,float); ks=list(ASA); w=[np.interp(f,ks,A[:,j]) for j in range(4)]; return np.array(w[:2]),np.array(w[2:])
LA,LH=80.,92.   # comprimento cheio do braço e da mão na referência
def alvo(f):
    """direções 3D do braço e da mão da asa esquerda (o que falta no plano lateral vai para fora)"""
    r=[]
    for v,L,mn in zip(_asa(f),(LA,LH),(.30,.22)):
        q=v/L; n=np.linalg.norm(q); fora=max(mn,math.sqrt(max(0,1-n*n))); u=np.array([fora,-q[0],-q[1]]); r.append(u/np.linalg.norm(u))
    return r
def _rx(g): c,s=math.cos(math.radians(g)),math.sin(math.radians(g)); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def _base(a,b): x=a/np.linalg.norm(a); n=np.cross(a,b); n/=np.linalg.norm(n); return np.stack([x,np.cross(n,x),n],1)
def _min(a,b):
    a=a/np.linalg.norm(a); b=b/np.linalg.norm(b); v=np.cross(a,b); c=a@b; Kx=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+Kx+Kx@Kx/(1+c)
_O=ossos(); _s=_O['Wing.L'][0]; _w=_O['WingTip.L'][0]; A0=_w-_s; H0=p(1513,1303,470)-_w; F0=p(1281,1062,625)-_w
E_=np.diag([-1.,1,1])
def _asa3(f):
    v=lambda n:valor(n,f); c=v('corpo'); pai=(_rx(c*.6-3)@_rx(c*.4)).T; a1,h1=[pai@x for x in alvo(f)]
    Rw=_base(a1,h1)@_base(A0,H0).T; Rt=_min(H0,Rw.T@h1); co=np.linalg.lstsq(np.stack([A0,H0],1),F0,rcond=None)[0]; f1=co[0]*a1*np.linalg.norm(A0)+co[1]*h1*np.linalg.norm(H0); return np.stack([Rw,Rt,_min(F0,Rw.T@f1)])
SUAVE=1.1   # quadros da referência: a asa do desenho 2D vira de uma vez; aqui o giro se espalha e não dá tranco
def asa_suave(f):
    volta=lambda x:46+(x-46)%27   # começo e fim são a mesma pose
    o=np.linspace(-SUAVE,SUAVE,9); w=1-(o/SUAVE/1.15)**2; u,_,vt=np.linalg.svd(sum(b*_asa3(volta(f+a)) for a,b in zip(o,w))); s=np.sign(np.linalg.det(u@vt)); u[:,:,2]*=s[:,None]; return u@vt
def pose(t):
    f=46+27*t; v=lambda n,at=0:valor(n,max(46,min(73,f-at))); d={}; c=v('corpo'); q=v('cabeca')
    d['Hips']=(c*.6-3,0,0); d['Chest']=(c*.4,0,0); d['Head']=(q-c+3,0,0); d['Jaw']=(v('boca'),0,0)
    Rw,Rt,Rf=asa_suave(f)
    for s,m in(('.L',np.eye(3)),('.R',E_)): d['Wing'+s],d['WingTip'+s],d['WingFinger'+s]=[m@x@m for x in(Rw,Rt,Rf)]
    for i in range(4): d[f'Tail{i+1}']=((295-v('cauda',.7*i))/25*12-(20,35,50,50)[i],0,0)
    ar=max(0,-c)/9
    bal=7*(v('sobe',1.5)-v('sobe',.2))*min(1,(73-f)/3)   # as pernas atrasam em relação ao corpo
    for lado,cx,ca,pt in(('F.R',-20,-28,40),('F.L',-42,-30,46),('B.R',-46,52,18),('B.L',-28,46,24)):
        k=1 if lado[0]=='F' else -.5; d['Leg'+lado]=(cx-12*ar*k+bal,0,0); d['Shin'+lado]=(ca+8*ar*(1 if k==1 else -1)+1.5*bal,0,0); d['Foot'+lado]=(pt+2*bal,0,0)
    e=v('boca')/50; d['Ear.L']=(-6*e,0,14*e); d['Ear.R']=(-6*e,0,-14*e)
    w=v('asa_fora'); asa=(0,.8*w,v('asa_alta')*w)
    return d,{'Root':(0,0,4.4+v('sobe')),'Head':(0,-.030*v('frente'),-.004*v('alto')),'Wing.L':asa,'Wing.R':asa}
def chama_malha(bpy):
    """chama só para a prévia (no jogo o fogo é partícula)"""
    n=10; V=[];F=[];mi=[]; ms=[]
    for k,(cor,e,L) in enumerate((((255,110,20),1.,7.2),((255,205,40),.62,5.9))):
        m=bpy.data.materials.new(f'chama{k}'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); em=nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value=(*[(x/255)**2.2 for x in cor],1); o=nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(em.outputs[0],o.inputs[0]); ms.append(m)
        an=[(0,.22),(.18,.42),(.45,.62),(.68,1.0),(.85,.85),(1,.28)]; b=len(V)
        for y,r in an:
            for j in range(n): g=2*math.pi*j/n; w=1+.18*math.sin(3*g+y*9); V.append((r*e*w*math.cos(g)-k*.75*r,-y*L-(.05 if k else 0),r*e*w*math.sin(g)))
        for i in range(len(an)-1):
            for j in range(n): F.append((b+i*n+j,b+i*n+(j+1)%n,b+(i+1)*n+(j+1)%n,b+(i+1)*n+j)); mi.append(k)
        F.append(tuple(b+(len(an)-1)*n+j for j in range(n))); mi.append(k)
    me=bpy.data.meshes.new('Chama'); me.from_pydata(V,[],F); [me.materials.append(m) for m in ms]
    for q,k in zip(me.polygons,mi): q.material_index=k
    return bpy.data.objects.new('Chama',me)
