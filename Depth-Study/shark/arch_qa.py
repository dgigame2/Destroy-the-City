import json, math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
p=Path(__file__).parent
import sys
P=p/sys.argv[-1]
r=json.loads((P/'model_audit.json').read_text())
R=r['front_row']; Z=r['tooth_root_margin']
im0=Image.open(p/'r7'/'aligned.png').convert('RGBA')
im1=Image.open(P/'aligned.png').convert('RGBA')
ys,xs=np.where((np.asarray(im0.getchannel('A'))>=128)!=(np.asarray(im1.getchannel('A'))>=128))
r['silhouette_delta_count']=len(xs)
r['silhouette_delta_bounds']=list(map(int,[xs.min(),ys.min(),xs.max(),ys.max()])) if len(xs) else []
r['silhouette_outside_mouth_identical']=bool(not len(xs) or (xs.min()>175 and xs.max()<414 and ys.min()>540 and ys.max()<650))
r['upper_teeth']=sum(t['row']=='Upper' for t in R)
r['lower_teeth']=sum(t['row']=='Lower' for t in R)
r['max_crown_height']=max(t['crown_height'] for t in R)
r['max_crown_width']=max(t['width'] for t in R)
r['root_endpoints_buried']=sum(z<0 for z in Z.values())
r['root_endpoints_total']=len(Z)
assert r['silhouette_outside_mouth_identical'],r['silhouette_delta_bounds']
assert r['upper_teeth']==19 and r['lower_teeth']==18
(P/'arcada_qa.json').write_text(json.dumps(r,indent=2),encoding='utf-8')
def flat(a):
 b=Image.new('RGBA',a.size,(56,76,99,255));b.alpha_composite(a.convert('RGBA'));return b.convert('RGB')
C=Image.new('RGB',(1536,950),(17,31,47));d=ImageDraw.Draw(C)
def font(k,b=False):
 return ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),k)
def tag(x,y,t,k): d.text((x,y),t,fill=(239,238,217),font=font(k,True))
tag(24,14,'TUBARÃO / ARCADAS COMPLETAS',29)
tag(26,61,'Frente: triângulos pequenos nas duas fileiras',22)
a=flat(Image.open(P/'mouth-front.png'));a.thumbnail((930,535),Image.Resampling.LANCZOS)
C.paste(a,(26,98))
tag(906,61,'Vista de 3/4',22)
a=flat(im1);a.thumbnail((602,452),Image.Resampling.LANCZOS);C.paste(a,(906,98))
tag(26,649,'Detalhe de um canto',22)
tag(775,649,'Detalhe do outro canto',22)
for i,k in enumerate(('mouth-close.png','mouth-left.png')):
 a=flat(Image.open(P/k));a.thumbnail((720,255),Image.Resampling.LANCZOS);C.paste(a,(26+750*i+(720-a.width)//2,687))
C.save(P/'Arcadas_Comparacao.jpg',quality=94,subsampling=0)
print({k:r[k] for k in ('upper_teeth','lower_teeth','max_crown_height','max_crown_width','root_endpoints_buried','root_endpoints_total','silhouette_delta_count','silhouette_delta_bounds','silhouette_outside_mouth_identical')})

