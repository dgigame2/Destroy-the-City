"""Forma do dragão: cada vértice é marcado em pixels da referência (escala 2.5x) e triangulado pelas câmeras.
p(fx, sx, sz): fx = x na vista da frente (metade direita), sx/sz = x,y na vista de lado."""
import numpy as np, json, os
W,H=1810,1357.5
AQ=os.path.dirname(os.path.abspath(__file__))
CAM={k:v for k,v in json.load(open(AQ+'/cameras.json')).items()}
CAMG=json.load(open(AQ+'/cameras_forma.json'))   # câmeras congeladas que definem a forma; CAM (vista) pode ser afinada sem mexer na malha
CX=917.
def eixos(c):
    az,el=c[:2]
    fw=-np.array([np.sin(az)*np.cos(el),-np.cos(az)*np.cos(el),np.sin(el)])
    r=np.array([np.cos(az),np.sin(az),0]); return fw,r,np.cross(r,fw)
def proj(v,X,cam=None):
    c=(cam or CAM)[v]; fw,r,u=eixos(c); q=np.asarray(X,float)-[0,0,6.]; z=q@fw+c[2]; k=100*c[3]*c[2]/z
    return np.stack([W/2+c[4]+k*(q@r),H/2+c[5]-k*(q@u)],-1)
def _lin(v,px,py):
    """linhas a.X=b para as coordenadas dadas"""
    c=CAMG[v]; fw,r,u=eixos(c); o=np.array([0,0,6.]); K=100*c[3]*c[2]; L=[]
    if px is not None:
        s=px-W/2-c[4]; a=K*r-s*fw; L.append((a,a@o+s*c[2]))
    if py is not None:
        s=H/2+c[5]-py; a=K*u-s*fw; L.append((a,a@o+s*c[2]))
    return L
def p(fx,sx,sz,fz=None):
    if fz is not None:
        a=p(fx,sx,sz); e=(proj('F',a,CAMG)[1]-fz)/100
        return a+[0,0,e/2]
    if fx==CX: L=[(np.array([1.,0,0]),0.)]+_lin('S',sx,sz)
    else: L=_lin('F',fx+(proj('F',[0,0,6],CAMG)[0]-CX),None)+_lin('S',sx,sz)
    return np.linalg.solve(np.array([l[0] for l in L]),np.array([l[1] for l in L]))
C=CX
class Peca:
    def __init__(s,nome,osso): s.nome,s.osso,s.v,s.f,s.c,s.pesos=nome,osso,[],[],[],{}
    def add(s,x): s.v.append(np.asarray(x,float)); return len(s.v)-1
    def face(s,idx,cor): s.f.append(list(idx)); s.c.append(cor)
    def espelhada(s,nome,osso):
        q=Peca(nome,osso); q.v=[x*[-1,1,1] for x in s.v]; q.f=[f[::-1] for f in s.f]; q.c=list(s.c); return q
def meia(nome,osso,V,F,extra=()):
    """V: nome->ponto (x=0 no centro); F: [(nomes, cor)] só do lado +X; espelha soldando o centro."""
    P=Peca(nome,osso); d={}; m={}
    for k,x in V.items():
        d[k]=P.add(x); m[k]=d[k] if abs(x[0])<1e-9 else P.add(x*np.array([-1,1,1]))
    for n,c in F:
        for i in range(1,len(n)-1): t=(n[0],n[i],n[i+1]); P.face([d[k] for k in t],c); P.face([m[k] for k in t][::-1],c)
    for n,c in extra: P.face([d[k] for k in n]+[m[k] for k in n[::-1] if m[k]!=d[k]],c)
    P.nomes=d; P.esp=m; return P
def tubo(nome,osso,aneis,cor,ponta=None,tampa0=True):
    """aneis: lista de listas de pontos (mesma contagem), sentido anti-horário visto da ponta."""
    P=Peca(nome,osso); I=[[P.add(x) for x in a] for a in aneis]; n=len(I[0]); cf=cor if callable(cor) else (lambda i,j:cor)
    for i in range(len(I)-1):
        for j in range(n): P.face([I[i][j],I[i][(j+1)%n],I[i+1][(j+1)%n],I[i+1][j]],cf(i,j))
    if tampa0: P.face(I[0][::-1],cf(0,0))
    if ponta is not None:
        t=P.add(ponta)
        for j in range(n): P.face([I[-1][j],I[-1][(j+1)%n],t],cf(len(I)-1,j))
    else: P.face(I[-1],cf(len(I)-2,0))
    return P
def orienta(P):
    """vira a peça se o volume sair negativo"""
    vol=0
    for f in P.f:
        a=P.v[f[0]]
        for i in range(1,len(f)-1): vol+=np.dot(a,np.cross(P.v[f[i]],P.v[f[i+1]]))
    if vol<0: P.f=[f[::-1] for f in P.f]
    return P
def raio(P,o,d):
    if not hasattr(P,'tri'):
        T=np.array([[P.v[f[0]],P.v[f[i]],P.v[f[i+1]]] for f in P.f for i in range(1,len(f)-1)]); P.tri=(T[:,0],T[:,1]-T[:,0],T[:,2]-T[:,0])
    a,e1,e2=P.tri; h=np.cross(d,e2); D=(e1*h).sum(1); D=np.where(abs(D)<1e-9,1e-9,D); s=o-a
    u=(s*h).sum(1)/D; q=np.cross(s,e1); w=(q@d)/D; t=(e2*q).sum(1)/D
    ok=np.where((u>-1e-6)&(w>-1e-6)&(u+w<1+1e-6)&(t>0),t,np.inf); k=int(ok.argmin())
    if ok[k]==np.inf: return None
    n=np.cross(e1[k],e2[k]); n/=np.linalg.norm(n); return ok[k],(n if n@d<0 else -n),k
OLHO=np.array([1133.,402.])
def _cor_em(P,o,d):
    b=raio(P,o,d)
    if b is None: return None
    if not hasattr(P,'tcor'): P.tcor=[c for f,c in zip(P.f,P.c) for _ in range(len(f)-2)]
    return P.tcor[b[2]]
def recorta(alvo,q,cor='roxo'):
    """puxa o ponto para o centro do olho até cair em face roxa"""
    c=CAM['F']; fw,r,u=eixos(c); o=np.array([0,0,6.])-fw*c[2]; dx=proj('F',[0,0,6])[0]-CX; q=np.array(q,float)
    for _ in range(60):
        d=fw+r*(q[0]+dx-W/2-c[4])/(100*c[3]*c[2])-u*(q[1]-H/2-c[5])/(100*c[3]*c[2])
        if _cor_em(alvo,o,d)==cor: return q
        q=q+(OLHO-q)*.015
    return q
def decalque(alvo,nome,osso,vista,contorno,cor,alt,passos=3):
    """cola um polígono 2D (pixels da vista) na superfície, em leque com anéis internos"""
    c=CAM[vista]; fw,r,u=eixos(c); o=np.array([0,0,6.])-fw*c[2]
    cont=np.array(contorno,float); 
    if vista=='F': cont=cont+[proj('F',[0,0,6])[0]-CX,0]
    m=cont.mean(0); P=Peca(nome,osso)
    def cola(q):
        d=fw+r*(q[0]-W/2-c[4])/(100*c[3]*c[2])-u*(q[1]-H/2-c[5])/(100*c[3]*c[2])
        b=raio(alvo,o,d)
        if b is None: raise ValueError(f'{nome}: ponto {q} fora do alvo')
        return P.add(o+d*b[0]+b[1]*alt)
    I=[[cola(m+(q-m)*(k/passos)) for q in cont] for k in range(1,passos+1)]; ce=cola(m); n=len(cont)
    area=sum(cont[i][0]*cont[(i+1)%n][1]-cont[(i+1)%n][0]*cont[i][1] for i in range(n))
    F=[[ce,I[0][j],I[0][(j+1)%n]] for j in range(n)]+[[I[k][j],I[k+1][j],I[k+1][(j+1)%n],I[k][(j+1)%n]] for k in range(passos-1) for j in range(n)]
    for f in F: P.face(f[::-1] if area>0 else f,cor)
    return P
def fita(alvo,nome,osso,vista,linha,cor,alt):
    """linha: [(topo),(baixo)] pares de pontos 2D formando uma fita"""
    c=CAM[vista]; fw,r,u=eixos(c); o=np.array([0,0,6.])-fw*c[2]; P=Peca(nome,osso); dx=proj('F',[0,0,6])[0]-CX if vista=='F' else 0
    def cola(q):
        d=fw+r*(q[0]+dx-W/2-c[4])/(100*c[3]*c[2])-u*(q[1]-H/2-c[5])/(100*c[3]*c[2]); b=raio(alvo,o,d); return P.add(o+d*b[0]+b[1]*alt)
    I=[(cola(a),cola(b)) for a,b in linha]
    for i in range(len(I)-1): P.face([I[i][0],I[i][1],I[i+1][1],I[i+1][0]],cor)
    return P
def elipse(cx,cy,rx,ry,n=24,a0=0,rot=0):
    t=a0+np.arange(n)*2*np.pi/n; x,y=rx*np.cos(t),ry*np.sin(t); return np.stack([cx+x*np.cos(rot)-y*np.sin(rot),cy+x*np.sin(rot)+y*np.cos(rot)],1)

def dragao():
    R=[]
    # ---------------- cabeça + focinho (uma malha só, cor por face)
    V=dict(
     a0=p(C,495,131),a1=p(1035,560,142),a2=p(1060,690,144),a3=p(C,720,134),
     b0=p(C,337,235),b1=p(1110,412,238),b2=p(1212,522,258),G=p(1252,530,425),b3=p(1235,740,250),b4=p(1130,805,270),b5=p(C,808,270),
     M0=p(C,295,417),M1=p(1018,320,425),M2=p(1125,385,484),E=p(1240,455,515),
     c3=p(1283,640,517),c4=p(1200,800,520),c5=p(C,817,522),
     J=p(1213,500,637),d3=p(1215,655,640),d4=p(1130,780,598),d5=p(C,790,598),
     N0=p(C,213,445),N1=p(1015,240,447),K0=p(C,203,517),K1=p(1060,262,517),
     T0=p(C,220,577),T1=p(1060,276,546),U0=p(C,280,677),U1=p(1080,345,668),
     V0=p(C,315,694),V1=p(1080,365,683),V2=p(1110,465,688),
     e3=p(1090,560,685),e4=p(1010,665,650),e5=p(C,700,640))
    r,k='roxo','rosa'
    # lateral do focinho num plano só (K1, E, J)
    nn=np.cross(V['E']-V['K1'],V['J']-V['K1'])
    for q,(fx,sz) in dict(T1=(1060,546),U1=(1080,660)).items():
        a,b=p(fx,200,sz),p(fx,500,sz); s=((V['K1']-a)@nn)/((b-a)@nn); V[q]=a+(b-a)*s
    nn=np.cross(V['K1']-V['K0'],V['N0']-V['K0']); a,b=p(1015,200,447),p(1015,500,447); V['N1']=a+(b-a)*(((V['K0']-a)@nn)/((b-a)@nn))
    F=[('b0 b1 M1 M0',r),('b1 M2 M1',r),('b1 b2 G',r),('b1 G M2',r),('M2 G E',r),('b2 c3 G',r),('G c3 E',r),('b2 b3 c3',r),('b3 b4 c4 c3',r),('b4 b5 c5 c4',r),
       ('E c3 d3 J',r),('c3 c4 d4 d3',r),('c4 c5 d5 d4',r),('J d3 e3 V2',r),('d3 d4 e4 e3',r),('d4 d5 e5 e4',r),
       ('b0 a0 a1 b1',r),('b1 a1 a2 b2',r),('b2 a2 b3',r),('b3 a2 b4',r),('b4 a2 a3 b5',r),
       ('M0 M1 N1 N0',k),('M1 M2 N1',k),('M2 E K1 N1',k),('N0 N1 K1 K0',k),('K0 K1 T1 T0',k),('K1 E J T1',k),('T0 T1 U1 U0',k),('T1 J U1',k),
       ('U0 U1 V1 V0',k),('U1 J V2 V1',k)]
    cab=orienta(meia('Cabeca','Head',V,[(a.split(),c) for a,c in F],[('a0 a1 a2 a3'.split(),r),('V0 V1 V2 e3 e4 e5'.split(),r)]))
    # cab (inteira) só serve de alvo para colar olhos e boca; no modelo ela sai partida em crânio + mandíbula, com o corte na linha da boca
    baixo={'T0 T1 U1 U0','T1 J U1','U0 U1 V1 V0','U1 J V2 V1'}
    R.append(orienta(meia('Cabeca','Head',V,[(a.split(),c) for a,c in F if a not in baixo],[('a0 a1 a2 a3'.split(),r),('T0 T1 J'.split(),'roxo_escuro'),(['J','V2'],'roxo_escuro'),('V2 e3 e4 e5'.split(),r)])))
    R.append(orienta(meia('Mandibula','Jaw',V,[(a.split(),c) for a,c in F if a in baixo],[('J T1 T0'.split(),'roxo_escuro'),(['V2','J'],'roxo_escuro'),('V0 V1 V2'.split(),r)])))
    # língua deitada na mandíbula: segue a linha T0 (ponta) -> J (canto); some dentro do crânio com a boca fechada
    q=lambda k,x,h:np.array([x,V['T0'][1]+(V['J'][1]-V['T0'][1])*k,V['T0'][2]+(V['J'][2]-V['T0'][2])*k+h]); LT=[(.24,.2),(.5,.38),(.95,.36)]
    lg=[q(k,sx*w,.05) for sx in(1,-1) for k,w in LT]; lb=[x-[0,0,.14] for x in lg]
    P=Peca('Lingua','Jaw'); a=[P.add(x) for x in lg]; b=[P.add(x) for x in lb]; o_=[0,1,2,5,4,3]
    P.face([a[i] for i in o_],'pele'); P.face([b[i] for i in o_][::-1],'pele')
    for i in range(6): P.face([a[o_[(i+1)%6]],a[o_[i]],b[o_[i]],b[o_[(i+1)%6]]],'pele')
    R.append(orienta(P))
    # goela: cortina escura do crânio à mandíbula, fecha o fundo e as bochechas da boca aberta (dupla face: o Roblox não desenha o verso)
    P=Peca('Goela','Head'); pts=[]
    for k_,e in((.42,.92),(-.02,.94)): x=V['J']+(V['T1']-V['J'])*k_; pts.append(x*[e,1,1])
    pts+= [x*[-1,1,1] for x in pts[::-1]]
    for lado in(0,1):
        s=[P.add(x+[0,.0,.16]) for x in pts]; m=[P.add(x-[0,0,.16]) for x in pts]
        for i in range(3): f=[s[i],s[i+1],m[i+1],m[i]]; P.face(f if lado else f[::-1],'roxo_escuro')
    R.append(P)
    # rosto
    def esp(q): return [(2*C-x,y) for x,y in q]
    def par(nome,pts,cor,alt,passos=3):
        R.append(decalque(cab,nome+'_L','Head','F',pts,cor,alt,passos)); R.append(R[-1].espelhada(nome+'_R','Head'))
    rc=lambda L:[recorta(cab,(x,y-5)) for x,y in L]
    par('Olho',rc(elipse(1133,407,88,110,24)),'olho',.03,4)
    def faixa(nome,A,B,cor,alt):
        f=lambda L,n=13:np.c_[tuple(np.interp(np.linspace(0,1,n),np.linspace(0,1,len(L)),np.array(L,float)[:,k]) for k in(0,1))]
        R.append(fita(cab,nome+'_L','Head','F',list(zip(rc(f(A)),rc(f(B)))),cor,alt)); R.append(R[-1].espelhada(nome+'_R','Head'))
    faixa('OlhoBranco',[(1211,412),(1215,445),(1208,474),(1194,498),(1174,512),(1148,514)],[(1210,412),(1203,448),(1194,474),(1178,495),(1160,507),(1146,511)],'branco',.045)
    faixa('OlhoIris',[(1184,371),(1202,405),(1207,440),(1198,474),(1180,498),(1152,511),(1120,509),(1096,498),(1080,481)],[(1183,371),(1188,403),(1183,434),(1168,460),(1147,477),(1124,484),(1105,484),(1091,480),(1080,479)],'iris',.05)
    par('OlhoBrilho',rc(elipse(1098,358,32,34,10)),'branco',.05,2)
    par('OlhoPonto',rc(elipse(1168,434,7,8,8)),'brilho2',.055,1)
    par('Narina',[(985,499),(1006,518),(981,541),(963,532),(966,512)],'roxo_escuro',.025,1)
    mt=[(765,569),(776,578),(808,590),(850,601),(C,613)]; mb=[(761,574),(774,589),(808,602),(850,613),(C,626)]
    A=mt+esp(mt[:-1])[::-1]; B=mb+esp(mb[:-1])[::-1]
    R.append(fita(cab,'Boca','Head','F',list(zip(A,B)),'roxo_escuro',.025))
    c=CAM['F']; fw,rr,uu=eixos(c); o0=np.array([0,0,6.])-fw*c[2]; dx=proj('F',[0,0,6])[0]-CX
    def sup(x,y,alt):
        d=fw+rr*(x+dx-W/2-c[4])/(100*c[3]*c[2])-uu*(y-H/2-c[5])/(100*c[3]*c[2]); b=raio(cab,o0,d); return o0+d*b[0]+b[1]*alt
    q0=[sup(1017,597,-.10),sup(1027,594,.08),sup(1046,590,.08),sup(1057,587,-.10)]; ce=np.mean(q0,0); ds=lambda e,z,y=0.:[ce+(a-ce)*e+np.array([0,y,z]) for a in q0]
    dente=tubo('Dente_L','Head',[q0,ds(1.05,-.28,-.02),ds(.62,-.5,-.01)],'marfim',ce+np.array([-.02,0,-.70]))
    R+= [orienta(dente),dente.espelhada('Dente_R','Head')]
    # ---------------- chifres
    ch=tubo('Chifre_L','Head',[
      [p(1040,532,172),p(1115,556,220),p(1188,645,240),p(1212,730,232),p(1165,754,185),p(1068,690,160)],
      [p(1084,583,95),p(1150,604,114),p(1232,665,142),p(1238,726,150),p(1185,752,152),p(1098,720,130)],
      [p(1139,655,55),p(1196,700,45),p(1246,708,75),p(1254,730,112),p(1205,762,138),p(1145,758,105)],
      [p(1155,795,57),p(1175,797,56),p(1194,800,80),p(1196,806,110),p(1180,818,131),p(1160,811,100)],
      [p(1165,835,52),p(1172,836,52),p(1178,838,62),p(1178,840,74),p(1172,843,83),p(1166,842,70)]],'amarelo',p(1170,857,49))
    R+=[orienta(ch),ch.espelhada('Chifre_R','Head')]
    # crista da cabeça
    def espinho(nome,osso,tip,a,b,m,lw):
        P=Peca(nome,osso); t,x,y=P.add(p(C,*tip)),P.add(p(C,*a)),P.add(p(C,*b)); mm=p(C,*m); l,q=P.add(mm+[lw,0,0]),P.add(mm-[lw,0,0])
        for f in ([t,x,l],[t,l,y],[t,q,x],[t,y,q],[x,q,y,l]): P.face(f,'roxo_escuro' if nome!='Crista' else 'roxo')
        return orienta(P)
    R.append(espinho('Crista','Head',(724,68),(630,170),(778,238),(710,190),.72))
    R.append(espinho('Espinho1','Chest',(965,610),(860,680),(1002,700),(935,690),.32))
    R.append(espinho('Espinho2','Hips',(1135,597),(1008,700),(1182,735),(1100,718),.36))
    R.append(espinho('Espinho3','Hips',(1305,665),(1185,740),(1340,790),(1265,765),.32))
    # ---------------- orelhas
    P=Peca('Orelha_L','Ear.L')
    o={k:P.add(x) for k,x in dict(A=p(1235,645,332),B=p(1262,715,272),T=p(1387,918,243,248),Cc=p(1318,858,360,430),D=p(1262,720,454,472),
       a=p(1252,682,332),b=p(1290,715,292),t=p(1362,838,262),c=p(1312,785,395),d=p(1262,722,442),
       X=p(1195,650,262),Y=p(1225,775,230),Z=p(1215,800,420),W=p(1170,700,340)).items()}
    for f,c in [('A B b a',r),('B T t b',r),('T Cc c t',r),('Cc D d c',r),('D A a d',r),('a b t c d',k),('A X B',r),('X Y B',r),('Y T B',r),('Y Z Cc T',r),('Z D Cc',r),('X W Z Y',r),('W X A',r),('W A D',r),('W D Z',r)]:
        P.face([o[i] for i in f.split()],c)
    ctr=np.mean([P.v[o[i]] for i in 'abtcd'],0); n=np.cross(P.v[o['t']]-P.v[o['a']],P.v[o['d']]-P.v[o['a']]); n/=np.linalg.norm(n); n*=np.sign(n@np.array([1,-1,0.]))
    for i in 'abtcd': P.v[o[i]]=P.v[o[i]]-n*.10+(ctr-P.v[o[i]])*.03
    R+=[orienta(P),P.espelhada('Orelha_R','Ear.R')]
    # ---------------- corpo + cauda (estações: baixo, borda rosa, lado, alto, dorso)
    E=[[(C,463,680),(985,472,680),(1020,543,680),(1075,650,650),(1010,770,590),(C,802,585)],
       [(C,477,806),(985,496,788),(1045,566,778),(1100,690,770),(1055,800,680),(C,850,636)],
       [(C,498,908),(990,520,890),(1065,595,878),(1112,745,862),(1075,850,728),(C,930,665)],
       [(C,560,1006),(990,580,988),(1060,618,972),(1112,800,867),(1080,930,742),(C,1000,680)],
       [(C,735,1103),(1022,738,1062),(1052,735,1012),(1112,880,868),(1080,1000,752),(C,1060,694)],
       [(C,853,1066),(1005,853,1058),(1080,853,960),(1112,960,870),(1080,1070,765),(C,1125,709)],
       [(C,1020,1054),(1005,1020,1048),(1080,1020,962),(1110,1085,876),(1075,1165,785),(C,1213,731)],
       [(C,1170,1035),(1000,1170,1032),(1070,1165,965),(1095,1210,880),(1050,1275,805),(C,1318,770)],
       [(C,1318,1004),(985,1315,1002),(1045,1300,967),(1055,1335,882),(1005,1385,805),(C,1415,757)],
       [(C,1475,908),(955,1473,907),(990,1465,900),(1000,1455,830),(970,1470,760),(C,1480,722)],
       [(C,1562,805),(945,1560,804),(970,1550,795),(980,1530,745),(955,1512,700),(C,1500,690)],
       [(C,1592,655),(938,1590,655),(955,1587,655),(965,1562,645),(950,1540,640),(C,1524,640)]]
    V={};F=[]
    for i,e in enumerate(E):
        for j,q in enumerate(e): V[f'{i}_{j}']=p(*q)
        if i:
            for j in range(5): F.append(([f'{i-1}_{j}',f'{i}_{j}',f'{i}_{j+1}',f'{i-1}_{j+1}'],'rosa' if j<2 and i<10 else 'roxo'))
    cor=orienta(meia('Corpo','*',V,F,[([f'0_{j}' for j in range(6)],r),([f'11_{j}' for j in range(5,-1,-1)],r)])); cor.est=len(E)
    R.append(cor)
    # placas da barriga: degraus finos por cima do peito
    for i in range(3):
        a,b=E[i],E[i+1]; o3=np.array([0,-.13,-.02]); V={}
        for n,q in enumerate('cql'):
            tt=p(*a[n]); bb=p(*b[n]); f=1. if n<2 else .75
            V['t'+q]=tt+np.array([0,-.02,0]); V['b'+q]=bb+o3*f*(.35 if q=='l' else .8); V['i'+q]=bb+np.array([0,.02,-.085])
        P=meia(f'Placa{i+1}','Chest',V,[('tc bc bq tq'.split(),k),('tq bq bl tl'.split(),k),('bc ic iq bq'.split(),'rosa_escuro'),('bq iq il bl'.split(),'rosa_escuro')])
        nn=np.cross(P.v[P.f[0][1]]-P.v[P.f[0][0]],P.v[P.f[0][2]]-P.v[P.f[0][0]])
        if nn@np.array([0,-1,0.])<0: P.f=[f[::-1] for f in P.f]
        R.append(P)
    # ponta da cauda
    P=Peca('PontaCauda','Tail4'); t=P.add(p(C,1555,463)); q=[P.add(x) for x in (p(C,1478,602),p(1005,1560,603),p(C,1642,600),p(2*C-1005,1560,603))]
    b=[P.add(x) for x in (p(C,1518,662),p(958,1558,664),p(C,1597,668),p(2*C-958,1558,664))]
    for j in range(4): P.face([q[j],q[(j+1)%4],t],r); P.face([b[j],b[(j+1)%4],q[(j+1)%4],q[j]],r)
    P.face(b[::-1],r); R.append(orienta(P))
    # ---------------- pernas
    def perna(nome,osso,an): 
        an=[[p(*x) for x in l] for l in an]; an.insert(3,[(q+u)/2 for q,u in zip(an[2],an[3])])   # anel a mais no joelho: dobra redonda
        a=tubo(nome+'_L',osso+'.L',an,r); a.f=[x for f in a.f for x in([[f[0],f[1],f[2]],[f[0],f[2],f[3]]] if len(f)==4 else [f])]; a.c=[r]*len(a.f); orienta(a); R.extend([a,a.espelhada(nome+'_R',osso+'.R')])
    perna('PernaF','LegF',[
      [(1040,680,755),(1096,692,748),(1112,742,738),(1104,798,748),(1040,790,752)],
      [(1050,640,835),(1135,625,825),(1182,740,832),(1160,830,812),(1050,825,815)],
      [(1045,618,905),(1172,612,895),(1210,740,925),(1194,851,880),(1050,845,900)],
      [(1022,632,1030),(1165,622,1030),(1210,730,1040),(1198,850,1040),(1035,845,1045)],
      [(1012,605,1135),(1165,595,1130),(1234,690,1145),(1220,838,1140),(1014,834,1150)],
      [(1010,600,1221),(1165,612,1222),(1238,715,1224),(1226,822,1227),(1012,818,1227)]])
    perna('PernaT','LegB',[
      [(1050,1088,796),(1122,1078,786),(1134,1130,780),(1128,1187,786),(1050,1195,796)],
      [(1060,1012,888),(1150,1022,884),(1182,1132,860),(1168,1250,857),(1055,1250,872)],
      [(1040,1030,1000),(1160,1062,990),(1178,1190,960),(1160,1302,962),(1030,1300,975)],
      [(1010,1098,1078),(1122,1125,1081),(1174,1217,1026),(1156,1319,1045),(1000,1315,1062)],
      [(980,1085,1135),(1115,1110,1130),(1172,1215,1140),(1160,1322,1140),(978,1320,1140)],
      [(976,1115,1224),(1085,1150,1226),(1172,1270,1226),(1160,1326,1224),(980,1322,1224)]])
    def garra(nome,osso,fx,sx,tz=1160,w=31):
        # sx = x da ponta na vista de lado
        g=tubo(nome+'_L',osso+'.L',[[p(fx-w,sx+22,1222),p(fx-w*.55,sx-28,1222),p(fx+w*.55,sx-28,1222),p(fx+w,sx+22,1222),p(fx,sx+75,1222)],
          [p(fx-w*.85,sx+22,1190),p(fx-w*.45,sx-18,1190),p(fx+w*.45,sx-18,1190),p(fx+w*.85,sx+22,1190),p(fx,sx+60,1190)]],'marfim',p(fx,sx+6,tz))
        R.extend([orienta(g),g.espelhada(nome+'_R',osso+'.R')])
    for i,(fx,sx) in enumerate([(1055,562),(1120,570),(1185,622)]): garra(f'GarraF{i+1}','FootF',fx,sx)
    for i,(fx,sx) in enumerate([(1013,1098),(1072,1106),(1134,1163)]): garra(f'GarraT{i+1}','FootB',fx,sx)
    # ---------------- asas (pose de repouso = vista de lado)
    def ripa(P,ext,ce,inn,esp):
        """osso da asa: borda externa, crista central levantada dos dois lados, borda interna"""
        n=len(ext); N=[]
        for i in range(n):
            t=ce[min(i+1,n-1)]-ce[max(i-1,0)]; w=ext[i]-inn[i]; x=np.cross(t,w); N.append(x/max(np.linalg.norm(x),1e-9))
        e=[P.add(x) for x in ext]; i_=[P.add(x) for x in inn]; a=[P.add(c+m*esp*g) for c,m,g in zip(ce,N,g_)]; b=[P.add(c-m*esp*g) for c,m,g in zip(ce,N,g_)]
        for k in range(n-1):
            for f in ([e[k],e[k+1],a[k+1],a[k]],[a[k],a[k+1],i_[k+1],i_[k]],[b[k],b[k+1],e[k+1],e[k]],[i_[k],i_[k+1],b[k+1],b[k]]): P.face(f,r)
        P.face([e[0],a[0],i_[0],b[0]],r); P.face([b[-1],i_[-1],a[-1],e[-1]],r)
    P=Peca('AsaOssos_L','Wing.L')
    ext=[p(1035,778,712),p(1092,775,680),p(1150,806,620),p(1215,868,515),p(1262,915,340),p(1315,975,312),p(1393,1080,313),p(1490,1250,400),p(1513,1303,470)]
    inn=[p(1040,820,712),p(1125,828,706),p(1180,870,625),p(1240,915,520),p(1280,950,420),p(1300,970,380),p(1375,1070,372),p(1470,1215,425),p(1511,1300,472)]
    ce=[(a+b)/2 for a,b in zip(ext,inn)]; g_=[1,1,1,1,1,1,1,.7,.1]; ripa(P,ext,ce,inn,.32)
    fe=[p(1272,925,365),p(1272,985,500),p(1279,1055,622)]; fi=[p(1304,965,345),p(1296,1022,500),p(1286,1066,628)]
    g_=[1,.8,.1]; ripa(P,fe,[(a+b)/2 for a,b in zip(fe,fi)],fi,.13); orienta(P)
    R+=[P,P.espelhada('AsaOssos_R','Wing.R')]
    P=Peca('AsaPele_L','Wing.L')
    m1=[p(1125,828,706),p(1165,890,650),p(1195,945,615),p(1230,1000,607),p(1258,1035,612),p(1283,1062,625),p(1284,1015,520),p(1284,952,395),p(1238,910,520),p(1176,866,628)]
    m2=[p(1284,1062,625),p(1300,1082,570),p(1330,1105,535),p(1360,1140,495),p(1395,1200,465),p(1455,1255,460),p(1511,1300,470),p(1480,1225,415),p(1385,1075,345),p(1307,955,335),p(1284,1015,520)]
    m1f=[(0,1,9),(1,2,8,9),(2,3,8),(3,4,6,8),(4,5,6),(6,7,8)]; m2f=[(0,1,10),(1,2,10),(2,3,8,9,10),(3,4,8),(4,5,7,8),(5,6,7)]
    for m,fs in((m1,m1f),(m2,m2f)):
        nn=np.cross(m[len(m)//2]-m[0],m[-2]-m[0]); nn/=np.linalg.norm(nn)
        a=[P.add(x+nn*.03) for x in m]; b=[P.add(x-nn*.03) for x in m]; n=len(m)
        for f in fs: P.face([a[i] for i in f],'pele'); P.face([b[i] for i in f][::-1],'pele')
        for i in range(n): P.face([a[i],b[i],b[(i+1)%n],a[(i+1)%n]],'pele')
    R+=[P,P.espelhada('AsaPele_R','Wing.R')]
    return R
def ossos():
    """nome -> (pivô, pai). Mesma tabela usada no Blender."""
    O=dict(Root=(p(C,1000,1226),None),Hips=(p(C,1200,860),'Root'),Chest=(p(C,960,860),'Hips'),Head=(p(C,680,650),'Chest'),Jaw=(p(C,485,650),'Head'),
      Tail1=(p(C,1330,870),'Hips'),Tail2=(p(C,1455,815),'Tail1'),Tail3=(p(C,1530,745),'Tail2'),Tail4=(p(C,1557,665),'Tail3'))
    L=dict(Ear=(p(1235,700,350),'Head'),LegF=(p(1120,745,820),'Chest'),ShinF=(np.array([2.05,-1.5,3.1]),'LegF'),FootF=(np.array([2.0,-1.7,1.5]),'ShinF'),LegB=(p(1115,1180,850),'Hips'),ShinB=(np.array([1.95,2.45,2.95]),'LegB'),FootB=(np.array([1.8,3.15,1.5]),'ShinB'),
      Wing=(p(1108,800,690),'Chest'),WingTip=(p(1290,960,360),'Wing'),WingFinger=(p(1290,960,360),'Wing'))
    for s,m in(('.L',1),('.R',-1)):
        for k,(v,pa) in L.items(): O[k+s]=(v*[m,1,1],pa+s if pa in L else pa)
    return O
def pesos(P):
    if P.nome=='Goela': return [{'Head':1.} if (i//4)%2==0 else {'Jaw':1.} for i in range(len(P.v))]
    """lista de {osso:peso} por vértice"""
    s=P.osso[-2:] if P.osso[-2:] in('.L','.R') else ''; n=len(P.v); y=lambda sx:p(C,sx,800)[1]
    if P.nome=='Corpo':
        W=[None]*n; T={8:{'Hips':.6,'Tail1':.4},9:{'Tail1':.5,'Tail2':.5},10:{'Tail2':.5,'Tail3':.5},11:{'Tail3':.4,'Tail4':.6}}
        for k,i in list(P.nomes.items())+list(P.esp.items()):
            e=int(k.split('_')[0]); h=float(np.clip((P.v[i][1]-y(860))/(y(1180)-y(860)),0,1))
            W[i]=T.get(e) or ({'Head':.6,'Chest':.4} if e==0 else {'Chest':1-h,'Hips':h})
        return W
    if P.nome.startswith('Perna'):
        f=P.osso; pe=f.replace('Leg','Foot'); c=f.replace('Leg','Shin'); b='Chest' if 'LegF' in f else 'Hips'
        A=[{b:.55,f:.45},{f:1.},{f:.8,c:.2},{f:.35,c:.65},{c:.92,pe:.08},{c:.42,pe:.58},{pe:1.}] if 'LegF' in f else [{b:.55,f:.45},{f:1.},{f:.62,c:.38},{f:.2,c:.8},{c:.9,pe:.1},{c:.4,pe:.6},{pe:1.}]; return [A[i//5] for i in range(n)]
    if P.nome.startswith('AsaOssos'):
        a,t,g='Wing'+s,'WingTip'+s,'WingFinger'+s
        ext={0:{'Chest':1.},1:{a:1.},2:{a:1.},3:{a:1.},4:{a:1.},5:{a:.5,t:.5},6:{t:1.},7:{t:1.},8:{t:1.}}
        return [ext[i%9] if i<36 else ({a:1.} if (i-36)%3==0 else {g:1.}) for i in range(n)]
    if P.nome.startswith('AsaPele'):
        a,t,g='Wing'+s,'WingTip'+s,'WingFinger'+s; r1,r2={a:1.},{t:1.}
        m1=[r1,{a:.55,g:.45},{a:.35,g:.65},{a:.3,g:.7},{g:.9,a:.1},{g:1.},{g:1.},r1,r1,r1]
        m2=[{g:1.},{g:.8,t:.2},{g:.6,t:.4},{g:.4,t:.6},{g:.2,t:.8},r2,r2,r2,r2,r1,{g:1.}]
        return m1+m1+m2+m2
    return [{P.osso:1.}]*n
def matrizes(rot):
    """rot: osso -> vetor de rotação (eixos do mundo na pose de repouso)"""
    from math import sin,cos
    O=ossos(); M={}
    for k,(pv,pa) in O.items():
        v=np.array(rot.get(k,(0,0,0)),float); a=np.linalg.norm(v); K=np.zeros((3,3))
        if a>1e-9: x,yy,z=v/a; K=np.array([[0,-z,yy],[z,0,-x],[-yy,x,0]])
        R=np.eye(3)+sin(a)*K+(1-cos(a))*K@K; m=np.eye(4); m[:3,:3]=R; m[:3,3]=pv-R@pv; M[k]=m if pa is None else M[pa]@m
    return M
def posar(X,W,M):
    X=np.c_[np.asarray(X,float),np.ones(len(X))]; r=np.zeros((len(X),3))
    for o in {k for d in W for k in d}: r+=np.array([d.get(o,0.) for d in W])[:,None]*(X@M[o][:3].T)
    return r
if __name__=='__main__':
    R=dragao(); print(len(R),'peças',sum(len(f)-2 for P in R for f in P.f),'triângulos'); X=np.vstack([P.v for P in R]); print(X.min(0),X.max(0))
