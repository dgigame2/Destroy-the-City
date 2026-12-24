from PIL import Image,ImageOps,ImageDraw,ImageFont
from pathlib import Path
import sys,json
d=Path(sys.argv[-1]); q=json.loads((d/'auditoria.json').read_text())
font=lambda sz,b=False:ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),sz)
ink='#EDF5FC';hint='#B7CDDF'
def canvas(w,h,title,note):
    a=Image.new('RGB',(w,h),'#132134');g=ImageDraw.Draw(a);g.text((25,16),title,font=font(38,True),fill=ink);g.text((27,70),note,font=font(22),fill=hint)
    return a,g
def panel(a,g,img,x,y,w,h,label):
    g.text((x,y),label,font=font(26,True),fill=ink)
    g.rounded_rectangle((x,y+42,x+w,y+42+h),radius=10,fill='#344A61')
    p=ImageOps.contain(img,(w,h),Image.Resampling.LANCZOS).convert('RGBA')
    back=Image.new('RGBA',p.size,'#344A61');back.alpha_composite(p);p=back.convert('RGB')
    a.paste(p,(x+(w-p.width)//2,y+42+(h-p.height)//2))
a,g=canvas(1560,1080,'MÁQUINA CLIMÁTICA  |  FASE 05','Bocal, funil, faixas e partículas. As quatro fases anteriores ficaram intactas.')
names=['01  Bocal octogonal','02  Funil interno','03  Faixas espirais','04  Vórtice completo','04  Detalhe do vórtice','04  Vista de cima']
for j,n in enumerate(names):
    f=f'F05_Passo_{j+1:02}.png' if j<4 else ('F05_Detalhe.png' if j==4 else 'F05_Topo.png')
    panel(a,g,Image.open(d/f),25+(j%3)*510,120+(j//3)*469,490,413,n)
a.save(d/'Fase_05_Passos.png',optimize=True)
a,g=canvas(1440,1110,'FASE 05  |  COMPARAÇÃO VISUAL','Vórtice vertical, três faixas facetadas e doze partículas em órbita.')
ref=Image.open(d/'referencia_fase05.png')
for j,(n,crop,f) in enumerate([('Frente',(108,392,581,741),'Frente'),('Topo',(797,398,1214,746),'Topo')]):
    panel(a,g,ref.crop(crop),25,118+j*484,677,426,n+' | Referência')
    panel(a,g,Image.open(d/f'F05_{f}.png'),736,118+j*484,677,426,n+' | Blender')
a.save(d/'Fase_05_Comparacao.png',optimize=True)
assert all((d/f).stat().st_size>0 for f in q['stages'])
print(q)

