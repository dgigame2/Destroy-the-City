"""Junta referência | modelo | sobreposição | silhueta para cada vista e mede IoU (mesma conta do compare.py do depth-method)."""
import sys, numpy as np
from PIL import Image
D,r=sys.argv[1],sys.argv[2]; vs=sys.argv[3].split(',') if len(sys.argv)>3 else ['frente','esq','dir','tresq']
L=[]
for v in vs:
    ref=Image.open(f'{D}/ref/{v}.png').convert('RGB'); m=np.asarray(Image.open(f'{D}/ref/{v}_mask.png').convert('L'))>127
    im=Image.open(f'{r}/{v}.png').convert('RGBA'); a=np.asarray(im.getchannel('A'))>127
    fl=Image.alpha_composite(Image.new('RGBA',im.size,(215,206,202,255)),im).convert('RGB')
    d=np.full((*m.shape,3),24,np.uint8); d[m&a]=146; d[m&~a]=(239,79,75); d[a&~m]=(73,141,247)
    print(v,'IoU %.3f falta %d sobra %d'%((m&a).sum()/(m|a).sum(),(m&~a).sum(),(a&~m).sum()))
    s=Image.new('RGB',(724*4,543))
    for i,x in enumerate([ref,fl,Image.blend(ref,fl,.5),Image.fromarray(d)]): s.paste(x,(724*i,0))
    L.append(s)
o=Image.new('RGB',(2896,543*len(L)))
for i,s in enumerate(L): o.paste(s,(0,543*i))
o.save(r+'/comparacao.png')
