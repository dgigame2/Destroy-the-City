import json,sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
p=Path(__file__).parent
d=p/sys.argv[-1]
ref=Image.open(p.parent/'depth1'/'reference.png').convert('RGBA')
r6=Image.open(p/'r6'/'aligned.png').convert('RGBA')
r7=Image.open(d/'aligned.png').convert('RGBA')
crop=(181,530,410,645)
alpha6=np.array(r6.getchannel('A'))>=128
alpha7=np.array(r7.getchannel('A'))>=128
ys,xs=np.where(alpha6!=alpha7)
Q=json.loads((d/'model_audit.json').read_text())
assert all(x<0 for x in Q['tooth_root_margin'].values()),Q
assert len(xs)==0 or (xs.min()>=crop[0] and xs.max()<crop[2] and ys.min()>=crop[1] and ys.max()<crop[3])
alltip=Q['tip_pixels']
assert all(210<x<383 and 570<y<612 for n,(x,y) in alltip.items() if ' D ' in n), alltip
Q.update(only_mouth_alpha_changed=True,changed_alpha_pixels=len(xs),closed_wedges=Q['tooth_count'])
(d/'dentition_qa.json').write_text(json.dumps(Q,indent=2),encoding='utf-8')
plate=Image.new('RGB',(1374,780),(18,34,51))
dr=ImageDraw.Draw(plate)
def font(size,bold=False):
 return ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if bold else 'segoeui.ttf'),size)
def text(x,y,t,s=18):dr.text((x,y),t,fill=(227,235,234),font=font(s,True))
def flat(a):
 b=Image.new('RGBA',a.size,(56,76,99,255));b.alpha_composite(a.convert('RGBA'));return b.convert('RGB')
text(18,12,'TUBARÃO  /  DENTES TRIANGULARES',30)
for i,(t,img) in enumerate([('Referência',ref),('Antes',r6),('Revisado',r7)]):
 text(9+i*458,58,t)
 plate.paste(flat(img).crop(crop).resize((452,226),Image.Resampling.LANCZOS),(i*458+3,89))
for i,(t,n) in enumerate([('Close frontal baixo','mouth-underside.png'),('Close alinhado','mouth-close.png')]):
 text(9+i*687,340,t)
 a=flat(Image.open(d/n));a.thumbnail((676,400),Image.Resampling.LANCZOS)
 plate.paste(a,(i*687+(687-a.width)//2,372))
plate.save(d/'Denticao_Comparacao.jpg',quality=94,subsampling=0)
print(json.dumps(Q))

