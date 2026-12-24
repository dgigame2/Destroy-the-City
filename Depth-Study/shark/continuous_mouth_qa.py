import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
p=Path(__file__).parent
D=p/sys.argv[-1]
A=json.loads((D/'model_audit.json').read_text())
A['root_samples_inside']=sum(x<0 for x in A['tooth_root_margin'].values())
A['root_samples_total']=len(A['tooth_root_margin'])
A['arch_counts']={k:sum(x['row']==k for x in A['front_row']) for k in ('Upper','Lower')}
base=np.asarray(Image.open(p/'r12'/'aligned.png').getchannel('A'))>=128
now=np.asarray(Image.open(D/'aligned.png').getchannel('A'))>=128
ym,xm=np.where(base!=now)
A['silhouette_delta_px']=len(xm)
A['silhouette_delta_box']=[int(xm.min()),int(ym.min()),int(xm.max()),int(ym.max())] if len(xm) else None
A['outside_mouth_alpha_unchanged']=bool(not len(xm) or (xm.min()>=160 and xm.max()<=468 and ym.min()>=510 and ym.max()<=677))
assert A['root_samples_inside']==A['root_samples_total'],A['tooth_root_margin']
assert A['outside_mouth_alpha_unchanged'],A['silhouette_delta_box']
(D/'boca_qa.json').write_text(json.dumps(A,indent=2),encoding='utf-8')
bg=(20,35,52)
def prepare(im,bounds=None):
 im=im.convert('RGBA')
 if bounds:im=im.crop(bounds)
 canvas=Image.new('RGBA',im.size,(55,75,99,255));canvas.alpha_composite(im);return canvas.convert('RGB')
def fit(im,size):
 sc=min(size[0]/im.width,size[1]/im.height)
 return im.resize((int(im.width*sc),int(im.height*sc)),Image.Resampling.LANCZOS)
early=p/'r12'/'mouth-front.png'
C=Image.new('RGB',(1492,1070),bg);d=ImageDraw.Draw(C)
Segoe='C:/Windows/Fonts/segoeuib.ttf'
def label(x,y,t,s=21):d.text((x,y),t,font=ImageFont.truetype(Segoe,s),fill=(234,240,239))
def panel(x,y,w,h,t,I):
 label(x,y,t)
 I=fit(I,(w,h))
 C.paste(I,(x+(w-I.width)//2,y+35+(h-I.height)//2))
label(24,12,'TUBARÃO / BOCA ABERTA CONTÍNUA',31)
panel(22,61,703,435,'Antes • vista frontal',prepare(Image.open(early)))
panel(768,61,703,435,'Agora • vista frontal',prepare(Image.open(D/'mouth-front.png')))
panel(22,549,703,453,'Boca em 3/4',prepare(Image.open(D/'mouth-close.png')))
panel(768,549,703,453,'Perfil',prepare(Image.open(D/'side.png')))
C.save(D/'Boca_Aberta_Comparacao.jpg',quality=94,subsampling=0)
print({k:A[k] for k in ['arch_counts','root_samples_inside','root_samples_total','silhouette_delta_px','silhouette_delta_box','outside_mouth_alpha_unchanged']})

