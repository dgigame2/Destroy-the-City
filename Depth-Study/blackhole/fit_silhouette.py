from pathlib import Path
from PIL import Image, ImageDraw
import numpy as np,json,math,sys
p=Path(sys.argv[1])/'blackhole'
H,W=398,548
reach=2
target=np.asarray(Image.open(p/'reference-mask.png').resize((W//reach,H//reach)))>127
N=10
angles=np.arange(N)*2*np.pi/N+np.deg2rad(18)
fac=np.array([1.0,.98,1.045,.97,.98,1.01,1.045,.96,1,1.025])
Z=[(-.56,.76,.10),(-.32,1.17,.08),(.46,1.47,.04),(1.28,1.30,.06),(1.77,.85,.11),(2.05,.48,.11)]
base=[]
for i,(z,r,x0) in enumerate(Z):
    base.append(np.stack((x0+fac*r*np.cos(angles), .04+fac*r*np.sin(angles), z+(.025*np.sin(3*angles) if i not in (0,5) else np.zeros(N))),axis=1))
base=np.array(base)
profile=[(2.86,-.232),(2.96,-.169),(2.96,-.008),(2.89,.043),(2.21,.043),(2.11,.036),(2.035,.014),(2.012,-.042),(2.012,-.119),(2.070,-.192)]
a=np.arange(48)*2*np.pi/48
def ringloop(r,z):return np.stack((r*np.cos(a),r*np.sin(a),np.full(48,z)),axis=1)
rb=np.array([ringloop(r,z) for r,z in profile])
def score(v,ret=False):
    e,ro,scale,ax,az,rx,cx,cy,cz,ox,oz,sl,oy=v
    ax,ay,az=ax,0,az
    c,s=np.cos(np.deg2rad(e)),np.sin(np.deg2rad(e)); cr,sr=np.cos(np.deg2rad(ro)),np.sin(np.deg2rad(ro))
    ri=rb*np.array([rx,rx,1])
    co=base*np.array([cx,cy,cz])+np.array([ox,oy,oz])
    co[:,:,0]+=sl*np.maximum(np.array(Z)[:,0:1],0)
    def coords(v):
        u=v[:,:,0]-ax
        up=(v[:,:,1]-ay)*s+(v[:,:,2]-az)*c
        return np.stack(((W/2+(cr*u+sr*up)*W/scale)/reach,(H/2+(sr*u-cr*up)*W/scale)/reach),axis=2)
    ri,co=coords(ri),coords(co)
    m=Image.new('1',(W//reach,H//reach))
    d=ImageDraw.Draw(m)
    # Render silhouette by drawing projected surfaces; annular hole preserved.
    for k,o in enumerate(ri):
        j=(k+1)%len(ri)
        for t in range(o.shape[0]):
            n=(t+1)%o.shape[0]
            d.polygon([tuple(z) for z in (ri[k,t],ri[k,n],ri[j,n],ri[j,t])],1)
    for k in range(len(co)-1):
        for t in range(N):
            n=(t+1)%N
            d.polygon([tuple(z) for z in (co[k,t],co[k,n],co[k+1,n],co[k+1,t])],1)
    d.polygon([tuple(z) for z in co[-1]],1);d.polygon([tuple(z) for z in co[0]],1)
    q=np.asarray(m)
    iou=(q&target).sum()/(q|target).sum()
    if ret:m.convert('L').save(p/'fit-preview.png')
    return iou
x=np.array([23.,-18.,6.05,0,-.20,1.,1.03,1.12,.92,-.03,-.12,.12,-.15])
step=np.array([1.,1.,.085,.055,.07,.03,.07,.12,.06,.06,.09,.10,.10])
bounds=np.array([[16,36],[-31,-10],[5.6,6.55],[-.23,.23],[-.75,.25],[.87,1.13],[.82,1.30],[.78,1.5],[.78,1.25],[-.55,.20],[-.50,.25],[-.15,.5],[-.55,.4]])
q=score(x)
for fac in (1.8,1.2,.8,.5,.32,.18):
    for cycle in range(3):
        for i,st in enumerate(step*fac):
            for delta in (-st,st):
                v=x.copy();v[i]=np.clip(v[i]+delta,*bounds[i]);s=score(v)
                if s>q:q=s;x=v
e,ro,scale,ax,az,rx,cx,cy,cz,ox,oz,sl,oy=x
print('approximate fit',score(x,True),x)
(p/'fit.json').write_text(json.dumps(dict(elevation=e,roll=ro,ortho=scale,aim=[ax,0,az],ring_scale=rx,core_size=[cx,cy,cz],core_offset=[ox,oy,oz],core_slant=sl)))

