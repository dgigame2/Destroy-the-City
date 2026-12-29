"""Mede o erro de tirar quadros-chave: maior desvio de qualquer vértice, em % do comprimento do dragão."""
import numpy as np, fogo, forma, collections, math
R=forma.dragao(); X=np.vstack([P.v for P in R]); W=[w for P in R for w in forma.pesos(P)]; O=forma.ossos(); L_=np.ptp(X[:,1]); ks=list(O); H=np.c_[X,np.ones(len(X))]
WM=np.array([[w.get(k,0) for k in ks] for w in W])
def R3(v):
    v=np.asarray(v,float)
    if v.ndim==2: return v
    x,y,z=np.radians(v); c,s=np.cos,np.sin; return np.array([[1,0,0],[0,c(x),-s(x)],[0,s(x),c(x)]])@np.array([[c(y),0,s(y)],[0,1,0],[-s(y),0,c(y)]])@np.array([[c(z),-s(z),0],[s(z),c(z),0],[0,0,1]])
def voo(t):   # mesma conta do rig.py: voo(36,6,10,.3,34)
    sen=lambda t,f=0:math.sin(2*math.pi*(t+f)); w,w2=sen(t),sen(t,-.13); d={'Hips':(10-3*w,0,0),'Chest':(3*w,0,0),'Head':(-8-3*w,0,2*sen(t,.2))}
    def ld(k,v,asa=False):
        for s,m in(('.L',1),('.R',-1)):
            u=(v[0],v[1]*m,v[2]*m); x,y,z=u; d[k+s]=R3((0,y,0))@R3((x,0,0))@R3((0,0,z)) if asa else u
    ld('Wing',(48,6+36*w,-38),True); ld('WingTip',(0,36*.55*w2,-14)); ld('WingFinger',(0,36*.3*w2,-6)); ld('LegF',(34+5*w2,0,0)); ld('ShinF',(21.42,0,0)); ld('FootF',(13.77,0,0)); ld('LegB',(37.4+6*w2,0,0)); ld('ShinB',(14.28,0,0)); ld('FootB',(9.18,0,0))
    for i in range(4): d[f'Tail{i+1}']=(-4+6*sen(t,-.15-.1*i),0,2*sen(t,.3-.1*i))
    ld('Ear',(-4+5*w2,0,12)); return d,{'Root':(0,0,-.6*sen(t,-.02))}
from scipy.spatial.transform import Rotation as Q, Slerp
def tab(f,ts):
    P=[f(t) for t in ts]; return np.array([[Q.from_matrix(R3(d.get(k,(0,0,0)))).as_quat() for k in ks] for d,_ in P]),np.array([[L.get(k,(0,0,0)) for k in ks] for _,L in P],float)
def malha(q,l):
    """q: (T,ossos,4), l: (T,ossos,3) -> vértices (T,V,3)"""
    T=len(q); M={}; r=np.zeros((T,len(X),3)); RR=Q.from_quat(q.reshape(-1,4)).as_matrix().reshape(T,len(ks),3,3)
    for j,k in enumerate(ks):
        pv,pa=O[k]; m=np.tile(np.eye(4),(T,1,1)); m[:,:3,:3]=RR[:,j]; m[:,:3,3]=pv-RR[:,j]@pv+l[:,j]; M[k]=m if pa is None else M[pa]@m
        i=np.nonzero(WM[:,j])[0]; r[:,i]+=WM[i,j][None,:,None]*(H[i]@M[k][:,:3].transpose(0,2,1))
    return r
def erro(chaves,q,l,fino,V):
    i=np.clip(np.searchsorted(chaves,fino,'right')-1,0,len(chaves)-2); u=((fino-chaves[i])/(chaves[i+1]-chaves[i]))[:,None,None]; a,b=q[i],q[i+1]
    m=a*(1-u)+np.where((a*b).sum(-1,keepdims=True)<0,-1,1)*b*u; m/=np.linalg.norm(m,axis=-1,keepdims=True)
    return np.linalg.norm(malha(m,l[i]*(1-u)+l[i+1]*u)-V,axis=-1).max(1)/L_*100
if __name__=='__main__':
    print('peças',collections.Counter({P.nome:sum(len(f)-2 for f in P.f) for P in R}).most_common(16))
    fino=np.linspace(0,1,49); V=malha(*tab(voo,fino))
    for n in(12,8,6): c=np.linspace(0,1,n+1); e=erro(c,*tab(voo,c),fino,V); print('Fly',n,'quadros: máx %.2f%%'%e.max())
    fino=np.linspace(0,1,163); V=malha(*tab(fogo.pose,fino))
    for n in(41,27,20,16): c=np.linspace(0,1,n+1); e=erro(c,*tab(fogo.pose,c),fino,V); print('Fogo',n+1,'quadros: máx %.2f%% médio %.2f%%'%(e.max(),e.mean()))
