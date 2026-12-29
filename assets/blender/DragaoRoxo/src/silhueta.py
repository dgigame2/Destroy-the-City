"""Ajuste fino de câmera e pose (só rotações) direto pela silhueta. A malha não muda aqui."""
import json, sys, time, numpy as np
from PIL import Image, ImageDraw
import forma
NOME=dict(F='frente',S='esq',Q='tresq'); J=json.load(open('poses.json')); R=forma.dragao()
X=np.vstack([P.v for P in R]); W=[w for P in R for w in forma.pesos(P)]; F=[];k=0
for P in R:
    F+=[[i+k for i in f] for f in P.f]; k+=len(P.v)
OS=list(forma.ossos()); WM=np.array([[w.get(o,0.) for o in OS] for w in W]); X1=np.c_[X,np.ones(len(X))]
def pose(rot):
    M=forma.matrizes(rot); A=np.stack([M[o][:3] for o in OS]); return np.einsum('vo,oij,vj->vi',WM,A,X1)
def masc(v,Y):
    u=forma.proj(v,Y)/2.5; im=Image.new('1',(724,543)); d=ImageDraw.Draw(im)
    for f in F: d.polygon([(u[i,0]-.5,u[i,1]-.5) for i in f],fill=1)
    return np.asarray(im)
def iou(v,Y,T): m=masc(v,Y); return (m&T).sum()/(m|T).sum()
from forma import p,C
e_=np.array([-1,1,1]); MARC=[('Head',p(C,337,235),(480,258)),('Head',p(C,295,417),(447,453)),('Head',p(C,213,445),(455,482)),('Head',p(1240,455,515),(770,552)),('Head',p(1240,455,515)*e_,(232,550)),('Head',p(1213,500,637),(765,683)),('Head',p(1213,500,637)*e_,(277,683)),
 ('Chest',p(1045,560,770),(663,830)),('Chest',p(1045,560,770)*e_,(475,835)),('Chest',p(1065,595,870),(700,935)),('FootF.L',p(1120,573,1157),(735,1203)),('FootB.L',p(1072,1112,1160),(1113,1200)),('Hips',p(C,1305,665),(1215,772)),('Tail4',p(C,1555,463),(1352,543)),('Tail4',p(C,1555,463),(1352,543)),('Tail4',p(C,1642,600),(1500,665)),('Tail4',p(C,1642,600),(1500,665)),('Tail2',p(C,1475,908),(1345,990)),('Tail3',p(C,1560,805),(1430,870))]
def erro_marcos(rot):
    M=forma.matrizes(rot); E=np.array([np.linalg.norm(forma.proj('Q',(M[o]@np.r_[x,1])[:3])-t) for o,x,t in MARC]); return np.minimum(E,90).mean()
if __name__=='__main__':
    v=sys.argv[1]; T=np.asarray(Image.open(f'../ref/{NOME[v]}_mask.png').convert('L'))>127; seg=float(sys.argv[2])
    par=v=='F'; ossos=[o for o in J.get(v,{}) if not(par and o.endswith('.R'))]
    c0=np.array(forma.CAM[v]); q0=np.r_[c0,np.concatenate([J[v][o] for o in ossos])] if ossos else c0
    st=np.r_[[.01 if v=='Q' else 0,.006,1.5,.004,3,3],np.full(3*len(ossos),.03)]
    def rot(q):
        d={o:q[6+3*i:9+3*i] for i,o in enumerate(ossos)}
        if par: d|={o[:-2]+'.R':[a[0],-a[1],-a[2]] for o,a in d.items()}
        return d
    def f(q):
        forma.CAM[v]=list(q[:6]); D=(q-q0)[6:]; return iou(v,pose(rot(q)),T)-(.0018*erro_marcos(rot(q)) if v=='Q' else 0)-.02*(D**2).sum()-.15*((q[:2]-q0[:2])**2).sum()*10
    q=q0.copy(); b=f(q); print(v,'antes %.4f'%b); t0=time.time(); rng=np.random.default_rng(1)
    while time.time()-t0<seg:
        for i in rng.permutation(np.flatnonzero(st)):
            for s in(1,-1):
                z=q.copy(); z[i]+=s*st[i]; e=f(z)
                if e>b: q,b=z,e; st[i]*=1.3; break
            else: st[i]*=.6
            if time.time()-t0>seg: break
    forma.CAM[v]=list(q[:6]); print(v,'depois IoU %.4f'%iou(v,pose(rot(q)),T),'marcos px %.1f'%(erro_marcos(rot(q))/2.5 if v=='Q' else 0)); print({o:np.round(np.degrees(a)).tolist() for o,a in rot(q).items()},np.round(q[:6],3))
    json.dump(dict(cam=[float(x) for x in q[:6]],rot={o:[float(x) for x in a] for o,a in rot(q).items()}),open(f'aj_{v}.json','w'))
