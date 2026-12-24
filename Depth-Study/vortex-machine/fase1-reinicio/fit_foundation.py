from pathlib import Path
from PIL import Image,ImageDraw
import json, math, numpy as np,random,sys
out=Path(sys.argv[-1]); full=Image.open(out.parent/'referencia_original.png').convert('RGB')
assert full.size==(1344,756)
crop=(54,151,411,358)
ref=full.crop(crop);ref.save(out/'Referencia_01.png')
w,h=ref.size
top=[(74,251),(94,212),(148,185),(216,170),(298,179),(357,202),(390,240),(378,283),(328,314),(247,331),(161,321),(104,296)]
outer=[*top[:7],(378,295),(329,326),(247,342),(162,332),(103,307),(74,262)]
def mask(a):
    im=Image.new('L',(w,h));ImageDraw.Draw(im).polygon([tuple(p) for p in a],fill=255);return np.asarray(im)>0
top0=np.array(top)-crop[:2];outer0=np.array(outer)-crop[:2]
tar=mask(top0);sil=mask(outer0)
Image.fromarray(sil.astype('uint8')*255).save(out/'Silhueta_Referencia.png')
def outline(c):
    th=np.arange(8)*(math.pi/4)
    v=np.column_stack((np.cos(th),np.sin(th)))
    return np.stack(((1-c)*v+c*np.roll(v,1,axis=0),(1-c)*v+c*np.roll(v,-1,axis=0)),1).reshape(16,2)
def project(p):
    phase,elev,cut,sc,cx,cy,t=p
    poly=outline(cut)
    c,s=math.cos(phase),math.sin(phase)
    x,y=(poly@np.array(((c,s),(-s,c)))).T
    top=np.stack((cx+sc*x,cy-sc*math.sin(elev)*y),1)
    low=top+[0,sc*t*math.cos(elev)]
    return top,low
def iou(a,b):
    return float((a&b).sum()/(a|b).sum())
def score(p):
    a,b=project(p);ma=mask(a);mb=mask(b)|ma
    for i in range(len(a)):
        j=(i+1)%len(a);mb|=mask([a[i],a[j],b[j],b[i]])
    return .61*iou(ma,tar)+.39*iou(mb,sil)
lim=[(-.3,.7),(.36,.74),(.014,.30),(148,177),(166,188),(90,111),(.045,.103)]
steps=[.12,.075,.07,4.0,4.0,4.0,.018]
best=(0,None)
for phase in [0,.13,.24,.40,.56]:
    p=[phase,.53,.115,162,178,100,.079]
    z=score(p)
    for s in [1,.55,.25,.12,.06]:
        for rep in range(2):
            for i,d in enumerate(steps):
                lo,hi=lim[i]
                for inc in (-1,1):
                    q=p.copy();q[i]=min(hi,max(lo,q[i]+inc*s*d))
                    r=score(q)
                    if r>z:z,p=r,q
    if z>best[0]:best=(z,p)
p=best[1]
report=dict(score=best[0],phase=p[0],elev=p[1],cut=p[2],scale=p[3],cx=p[4],cy=p[5],ratio=p[6],outline=outline(p[2]).tolist(),crop_size=[w,h],reference_face_px=int(tar.sum()),ref_sil_px=int(sil.sum()))
(out/'ajuste_01.json').write_text(json.dumps(report,indent=2))
print(report,flush=True)

