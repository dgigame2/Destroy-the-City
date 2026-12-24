"""Fit each authored orthographic camera to the exact reference mask, without moving model geometry."""
from PIL import Image,ImageDraw
from pathlib import Path
import sys,json,math
import numpy as np
od=Path(sys.argv[1]);fact=.5
section=[(2.690,-.060),(2.690,.066),(2.642,.115),(2.579,.141),(2.068,.141),
         (2.057,.145),(1.855,.145),(1.811,.109),(1.802,.063),(1.802,-.061),
         (1.832,-.105),(1.864,-.118),(2.627,-.118),(2.672,-.101)]
sph=[(.450,-1.535),(.920,-1.325),(1.331,-.842),(1.563,-.388),(1.573,.365),(1.303,.821),(.921,1.300),(.430,1.520)]
def loft(L,n,phase):
    v=np.array([(r*math.cos(phase+i*math.tau/n),r*math.sin(phase+i*math.tau/n),z) for r,z in L for i in range(n)])
    f=[(j*n+i,j*n+(i+1)%n,k*n+(i+1)%n,k*n+i) for j in range(len(L)-1) for k in (j+1,) for i in range(n)]
    return v,f
ring,rf=loft(section,16,math.tau/16*.04);rf += [((len(section)-1)*16+i,(len(section)-1)*16+(i+1)%16,(i+1)%16,i) for i in range(16)]
c,s=math.cos(math.radians(-22.4)),math.sin(math.radians(-22.4))
ring=ring@np.array([[c,0,s],[0,1,0],[-s,0,c]]).T
def fit(name,start,up,phase):
    orb,of=loft(sph,8,phase);of+=[tuple(range(8)),tuple(range(56,64))]
    v=np.concatenate([ring,orb]);fs=rf+[tuple(k+len(ring) for k in f) for f in of]
    target=np.asarray(Image.open(od/(name+'-mask.png')).resize((int(576*fact),int(432*fact)),Image.Resampling.NEAREST))>0
    def fwd(p):
        az,el,roll,scale,x,y=map(float,p); az,el,roll=np.radians([az,el,roll])
        f=np.array([np.sin(az)*np.cos(el),-np.cos(az)*np.cos(el),np.sin(el)])
        right=np.cross(up,f);right/=np.linalg.norm(right); vv=np.cross(f,right)
        r=right*np.cos(roll)+vv*np.sin(roll);u=vv*np.cos(roll)-right*np.sin(roll)
        return f,r,u,scale,x,y
    def score(p):
        f,r,u,scale,x,y=fwd(p);im=Image.new('L',(int(576*fact),int(432*fact)));d=ImageDraw.Draw(im)
        screen=np.column_stack([(v@r*576/scale+x)*fact,(-v@u*576/scale+y)*fact])
        for ff in fs:
            d.polygon([tuple(screen[i]) for i in ff],255)
        pred=np.asarray(im)>0
        return (pred&target).sum()/(pred|target).sum()
    best=np.array(start,dtype=float)
    z=score(best)
    initial=z
    for step in (1.,.5,.25,.13,.07):
        sizes=np.array([9,9,7,.46,8,8])*step
        for it in range(12):
            old=z
            for order in ((0,1,2,3,4,5),(5,4,3,2,1,0)):
                for j in order:
                    for sign in (-1,1):
                        cand=best.copy();cand[j]+=sign*sizes[j]
                        o=score(cand)
                        if o>z:best,z=cand,o
            if old==z:break
    f,r,u,sc,x,y=fwd(best)
    print(name,initial,z,best.tolist(),flush=True)
    return {'f':f.tolist(),'up':u.tolist(),'scale':sc,'pix':[x,y],'score_proxy':z}
for phase in (math.pi/8,0):
    print('orb phase',phase)
    out={
        'hero':fit('hero',[1.8,24.6,0,6.98,292,218],(0,0,1),phase),
        'profile':fit('profile',[0,1.4,0,7.23,289,217],(0,0,1),phase),
        'top':fit('top',[-90,67.6,0,7.86,288,216],(0,1,0),phase)}
    out['phase']=phase
    (od/('fit'+('8' if phase else '0')+'.json')).write_text(json.dumps(out,indent=2),encoding='utf8')

