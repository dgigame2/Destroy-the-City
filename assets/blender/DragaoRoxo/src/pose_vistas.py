"""A folha foi desenhada com asas, pernas e cabeça em pose um pouco diferente em cada vista.
Aqui o esqueleto real do modelo é posado (só rotações, com freio) para cada vista. A malha é sempre a mesma."""
import json, sys, numpy as np
c=json.load(open('cameras.json')); c['F'][0]=0.; c['S'][0]=np.pi/2; c['D']=[-c['S'][0]]+c['S'][1:4]+[-c['S'][4],c['S'][5]]
c['Q']=[0,0,60,1,0,0]; json.dump(c,open('cameras.json','w'),indent=1)
import forma; from forma import p,C
from scipy.optimize import least_squares
e=np.array([-1,1,1]); O=forma.ossos()
PT=[('Chest',p(1045,560,770),(663,830)),('Chest',p(1045,560,770)*e,(475,835)),('Chest',p(1065,595,870),(700,935)),('Chest',p(1065,595,870)*e,(472,935)),
 ('FootF.L',p(1185,628,1163),(800,1207)),('FootF.L',p(1120,573,1157),(735,1203)),('FootF.L',p(1238,820,1225),(918,1270)),('FootF.R',p(1120,573,1157)*e,(475,1197)),('FootF.R',p(1185,628,1163)*e,(425,1193)),
 ('FootF.R',p(1010,815,1225)*e,(632,1255)),('FootB.L',p(1070,1118,1160),(1113,1200)),('FootB.L',p(1125,1173,1165),(1180,1202)),('FootB.L',p(1160,1325,1222),(1265,1255)),
 ('Hips',p(C,1305,665),(1215,772)),('Chest',p(C,965,610),(925,655)),('Hips',p(C,1335,778),(1235,870)),
 ('Head',p(C,337,235),(480,258)),('Head',p(C,295,417),(447,453)),('Head',p(C,213,445),(455,482)),('Head',p(1240,455,515),(770,552)),('Head',p(1240,455,515)*e,(232,550)),('Head',p(1213,500,637),(765,683)),('Head',p(1213,500,637)*e,(277,683)),
 ('Ear.L',p(1387,918,243),(1107,250)),('Ear.R',p(1387,918,243)*e,(255,260)),('Ear.L',p(1262,720,454),(935,485)),('Head',p(1170,857,49),(975,48)),('Head',p(1170,857,49)*e,(563,50)),('Head',p(C,745,82),(685,85)),
 ('Tail4',p(C,1555,463),(1352,543)),('Tail4',p(C,1642,600),(1500,665)),('Tail4',p(C,1525,657),(1375,755)),('Tail4',p(C,1590,668),(1450,740)),('Tail2',p(C,1480,722),(1305,850)),('Tail2',p(C,1475,908),(1345,990)),
 ('WingTip.L',p(1513,1303,470),(1333,713)),('WingFinger.L',p(1281,1062,625),(1110,847)),('WingTip.L',p(1393,1080,313),(1160,525)),('WingTip.L',p(1490,1250,400),(1300,632)),('Wing.L',p(1315,975,312),(1045,508)),('Wing.L',p(1262,915,340),(1015,518)),
 ('WingTip.R',p(1513,1303,470)*e,(275,885)),('WingTip.R',p(1490,1250,400)*e,(280,795)),('WingFinger.R',p(1281,1062,625)*e,(455,840))]
W=dict(PTf=[('WingTip.L',p(1513,1303,470),(1513,857)),('WingFinger.L',p(1281,1062,625),(1283,903)),('WingTip.L',p(1393,1080,313),(1393,642)),('WingTip.L',p(1490,1250,400),(1490,750)),('Wing.L',p(1315,975,312),(1315,597)),('Wing.L',p(1262,915,340),(1255,597))])['PTf']
S_=[('FootF.R',p(1120,573,1157)*e,(525,1150)),('FootF.R',p(1185,575,1226)*e,(540,1210)),('FootB.R',p(1070,1118,1160)*e,(1062,1152))]
def ajusta(v,PT,B,cam0=None,forca=1.,ini={}):
    nc=6 if cam0 is not None else 0
    def fk(q):
        if nc: forma.CAM[v]=list(q[:6])
        M=forma.matrizes({b:q[nc+3*i:nc+3*i+3] for i,(b,_) in enumerate(B)}); return np.array([(M[o]@np.r_[x,1])[:3] for o,x,_ in PT])
    dx=[forma.proj('F',[0,0,6])[0]-C,0] if v=='F' else [0,0]
    def err(q): return forma.proj(v,fk(q))-np.array([t for *_,t in PT])-dx
    def res(q):
        E=err(q)/10; n=np.linalg.norm(E,axis=1); E=E*(np.sqrt(2*(np.sqrt(1+n*n)-1))/np.maximum(n,1e-6))[:,None]
        r=[E.ravel()]+[q[nc+3*i:nc+3*i+3]*w*forca for i,(_,w) in enumerate(B)]
        if nc: r.append((q[:6]-cam0)/[.03,.02,8,.03,50,50])
        return np.concatenate(r)
    x0=np.r_[cam0 if nc else [],np.concatenate([ini.get(b,[0,0,0]) for b,_ in B])]; lim=np.r_[[np.inf]*nc,[1.2]*(3*len(B))]
    s=least_squares(res,np.clip(x0,-lim*.99,lim*.99),bounds=(-lim,lim),max_nfev=40); fk(s.x)
    print(v,'erro médio px',np.round(np.linalg.norm(err(s.x),axis=1).mean()/2.5,1), 'cam',np.round(s.x[:nc],2)); 
    for i,(b,_) in enumerate(B): print('  ',b,np.round(np.degrees(s.x[nc+3*i:nc+3*i+3]),0).astype(int))
    return {b:list(s.x[nc+3*i:nc+3*i+3]) for i,(b,_) in enumerate(B)}
esp=lambda P:{(k[:-2]+('.R' if k[-1]=='L' else '.L') if k[-2:] in('.L','.R') else k):[a[0],-a[1],-a[2]] for k,a in P.items()}
f=ajusta('F',W,[('Wing.L',1),('WingTip.L',1.5),('WingFinger.L',1)]); f|=esp(f)
g=np.radians(1); s={'LegF.R':[-11*g,0,0],'FootF.R':[11*g,0,0],'LegB.R':[-13*g,0,0],'FootB.R':[13*g,0,0]}   # pata de longe adiantada, sola plana
B=[('Head',3),('Ear.L',15),('Ear.R',15),('Tail1',2),('Tail2',2),('Tail3',2),('Tail4',2),('Wing.L',1.5),('WingTip.L',4),('WingFinger.L',4),('Wing.R',1.5),('WingTip.R',4),('WingFinger.R',4)]
q=ajusta('Q',PT,B,np.array([.70,.05,60,1,0,0]),ini=f)
c['Q']=[float(x) for x in forma.CAM['Q']]; json.dump(c,open('cameras.json','w'),indent=1)
json.dump({k:{b:[float(x) for x in a] for b,a in P.items()} for k,P in dict(F=f,S=s,D=esp(s),Q=q).items()},open('poses.json','w'),indent=1)
