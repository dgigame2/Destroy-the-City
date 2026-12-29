"""Ajusta as câmeras das vistas (frente, lado, 3/4) a partir de pontos marcados na referência.
Pixels em escala 2.5x (724x543 -> 1810x1358). Mundo: dragão olha para -Y, X+ = esquerda dele, Z = cima, 1 un = 100 px."""
import numpy as np, json, sys
from scipy.optimize import least_squares
W,H=1810,1357.5
# F, S, Q, Qm (Qm = ponto espelhado em X visto na 3/4); '0' no nome = ponto no centro (x=0)
P={
'0crease':((917,255),(337,235),(480,258),None),'0muz':((917,452),(295,417),(447,453),None),
'0nose':((917,480),(213,445),(455,482),None),'0chin':((917,725),(283,677),None,None),
'E':((1240,552),(455,515),(770,552),(232,550)),'J':((1213,683),(500,637),(765,683),(277,683)),
'M1':((1018,463),(320,425),(537,463),(370,465)),
'eartip':((1387,248),(918,243),(1107,250),(255,260)),'earlow':((1270,472),(720,452),(935,485),None),
'earfr':((1243,362),(645,332),(880,360),None),
'wtip':((1513,857),(1303,470),(1333,713),(275,885)),'wf2':((1283,903),(1062,625),(1110,847),None),
'wc2':((1393,642),(1080,313),(1160,525),None),'wc3':((1490,750),(1250,400),(1300,632),None),
'welb':((1315,597),(975,312),(1045,508),None),
'0tail':(None,(1555,463),(1352,543),None),'0sp3':(None,(1305,665),(1215,772),None),'0sp1':(None,(965,610),(925,655),None),
'0crest':((915,80),None,(685,85),None),
'0pl1':((917,857),(470,800),None,None),'pl1':((1045,828),(560,770),(663,830),(475,835)),
'0pl2':((917,965),(488,902),None,None),'pl2':((1065,930),(595,870),(700,935),(472,935)),
'cl3':((1185,1202),(628,1163),(800,1207),None),'cl2':((1120,1197),(573,1157),(735,1203),None),
'rcl2':(None,(1118,1160),(1113,1200),None),'rcl3':(None,(1173,1165),(1180,1202),None),
'fback':(None,(820,1225),(918,1270),None),'rback':(None,(1325,1222),(1265,1255),None),
'0belly':((915,1135),(853,1065),None,None),'gb1':((1055,1268),(562,1227),None,None),'gb2':((1185,1268),(610,1227),None,None),'0chinb':((917,748),(330,688),None,None),'hornt':((1180,50),(720,43),None,None),
'pef':((1237,1257),(700,1226),None,None),'nk':((1090,745),(800,640),None,None),
'horn':(None,(852,50),(975,48),(563,50)),
}
def project(c,X):
    az,el,d,f,cu,cv=c   # az: 0 = frente (câmera em -Y), +90° = câmera em +X
    fw=-np.array([np.sin(az)*np.cos(el),-np.cos(az)*np.cos(el),np.sin(el)])
    r=np.array([np.cos(az),np.sin(az),0]); u=np.cross(r,fw)
    q=X-np.array([0,0,6.]); z=q@fw+d
    return np.stack([W/2+cu+100*f*(q@r)/z*d/1, H/2+cv-100*f*(q@u)/z*d],-1)
if __name__=='__main__':
    names=list(P); names=[k for k in names if k[0]!='w']; n=len(names)
    x0=np.r_[0,.05,45,1,0,0, np.pi/2,.05,250,1,0,0, np.radians(40),.05,45,1,0,0]
    X0=[]
    for k in names:
        F,Sd,Q,Qm=P[k]; X0.append([0 if k[0]=='0' else (F[0]-917)/100 if F else 2, ((Sd[0] if Sd else 750)-905)/100, (1225-(Sd[1] if Sd else F[1]))/100])
    X0=np.array(X0)
    def res(p,full=False):
        C=p[:18].reshape(3,6); X=p[18:].reshape(n,3).copy(); X[[i for i,k in enumerate(names) if k[0]=='0'],0]=0
        M=X*[-1,1,1]; pr=[project(C[0],X),project(C[1],X),project(C[2],X),project(C[2],M)]
        out=[];lab=[]
        for i,k in enumerate(names):
            for j in range(4 if '--q' in sys.argv else 2):
                if P[k][j]: e=pr[j][i]-P[k][j]; out+=list(e); lab.append((k,'FSQq'[j],*np.round(e,1)))
        if full: return lab
        pri=[(C[0,2]-60)/15,(C[1,2]-250)/2,(C[2,2]-60)/15]+[(C[1,0]-np.radians(90))/.003,C[0,0]/.003,(C[1,3]-1)*2000]+list(C[:,4:].ravel()/30)+list((C[:,1]-[.06,.004,.05])/[.08,.001,.08])+list((p[18:]-np.array(X0).ravel())*.1)
        o=np.array(out)/8; o=np.sign(o)*np.sqrt(2*(np.sqrt(1+o*o)-1)); return np.r_[o,pri]
    s=least_squares(res,np.r_[x0,X0.ravel()],max_nfev=80)
    C=s.x[:18].reshape(3,6)
    for v,c in zip('FSQ',C): print(v,'az %.1f el %.1f d %.1f f %.3f c %.0f %.0f'%(np.degrees(c[0]),np.degrees(c[1]),*c[2:]))
    lab=res(s.x,True); e=np.array([l[2:] for l in lab],float); print('rms',np.sqrt((e**2).mean()))
    for l in lab:
        if max(abs(l[2]),abs(l[3]))>12: print(l)
    X=s.x[18:].reshape(n,3)
    for k,x in zip(names,X): print(k,np.round(x,2))
    json.dump({v:list(c) for v,c in zip('FSQ',C)},open(sys.argv[1]+'/src/cameras.json','w'))
