import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
A=Path(__file__).parent
D=A/sys.argv[-1]
ref=Image.open(A.parent/'depth1'/'reference.png').convert('RGBA')
mask=Image.open(A/'reference-mask.png').convert('L')
old=Image.open(A/'r3'/'aligned.png').convert('RGBA')
new=Image.open(D/'aligned.png').convert('RGBA')
overlay=Image.open(D/'review'/'overlay.png').convert('RGB')
sil=Image.open(D/'review'/'silhouette-diff.png').convert('RGB')
roi=(170,515,450,655)
def flat(im):
    t=Image.new('RGBA',im.size,(56,76,99,255));t.alpha_composite(im.convert('RGBA'));return t.convert('RGB')
F=Image.new('RGB',(1680,716),(18,33,49))
dr=ImageDraw.Draw(F)
def font(i,b=False):
    return ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),i)
dr.text((24,10),'TUBARÃO  /  REVISÃO DA BOCA',fill=(242,240,222),font=font(30,True))
titles=['Referência','Modelo anterior','Modelo com cavidade','Sobreposição 50%','Diferença de silhueta','Vista lateral: boca']
local_side=Image.open(D/'side.png').convert('RGBA')
lbox=local_side.getbbox()
# Leftmost 41% of the visible length encloses the head.
local_side=local_side.crop((lbox[0]-3,lbox[1]+int(.44*(lbox[3]-lbox[1])),lbox[0]+int(.41*(lbox[2]-lbox[0])),lbox[3]+8))
pics=[flat(ref).crop(roi),flat(old).crop(roi),flat(new).crop(roi),overlay.crop(roi),sil.crop(roi),flat(local_side)]
for i,(t,p) in enumerate(zip(titles,pics)):
    a=(i%3)*560;b=59+(i//3)*321
    dr.text((a+8,b),t,fill=(202,218,220),font=font(20,True))
    p.thumbnail((554,280),Image.Resampling.LANCZOS)
    if i<5:p=p.resize((554,277),Image.Resampling.LANCZOS)
    F.paste(p,(a+3+(554-p.width)//2,b+30+(277-p.height)//2))
F.save(D/'mouth-review.jpg',quality=94,subsampling=0)
r=np.asarray(mask.crop(roi))>=128
def score(im):
    j=np.asarray(im.getchannel('A').crop(roi))>=128
    return dict(IoU=float((j&r).sum()/(j|r).sum()),reference_only=int((r&~j).sum()),render_only=int((j&~r).sum()))
def dark_surface(im):
    # Deliberate separate interior metric: red/pink pixels within the seam.
    rgb=np.asarray(im)[570:620,230:386,:3].astype(np.int16)
    return (rgb[:,:,0]-rgb[:,:,1]>=21)&(rgb[:,:,0]-rgb[:,:,2]>=16)
d0,d1,d2=[dark_surface(i) for i in (ref,old,new)]
def interior(a):
    return dict(IoU=float((a&d0).sum()/(a|d0).sum()),red_pixels=int(a.sum()))
report=dict(roi_px=roi,r3=score(old),current=score(new),red_mouth_roi_px=(230,570,386,620),red_ref_pixels=int(d0.sum()),red_r3=interior(d1),red_current=interior(d2))
(D/'mouth_metrics.json').write_text(json.dumps(report,indent=2))
print(json.dumps(report))

