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
    g.rounded_rectangle((x,y+42,x+w,y+42+h),radius=10,fill='#273B51')
    p=ImageOps.contain(img,(w,h),Image.Resampling.LANCZOS).convert('RGBA')
    back=Image.new('RGBA',p.size,'#344A61');back.alpha_composite(p);p=back.convert('RGB')
    a.paste(p,(x+(w-p.width)//2,y+42+(h-p.height)//2))
a,g=canvas(1560,1050,'MÁQUINA CLIMÁTICA  |  FASE 04','Cinco etapas independentes no Blender. Base, dutos e núcleo preservados.')
names=['01  Hub interno','02  Colar central','03  Carcaças azuis','04  Aros e lentes','05  Anéis de vento','05  Detalhe do conjunto']
for j,n in enumerate(names):
    f=f'F04_Passo_{j+1:02}.png' if j<5 else 'F04_Detalhe.png'
    panel(a,g,Image.open(d/f),25+(j%3)*510,120+(j//3)*453,490,390,n)
a.save(d/'Fase_04_Passos.png',optimize=True)
a,g=canvas(1440,1080,'FASE 04  |  COMPARAÇÃO VISUAL','Quatro eixos diagonais e três anéis de vento por emissor.')
ref=Image.open(d/'referencia_fase04.png')
for j,(n,crop,f) in enumerate([('Frente',(122,414,568,732),'Frente'),('Topo',(798,398,1210,749),'Topo')]):
    panel(a,g,ref.crop(crop),25,119+j*469,677,412,n+' | Referência')
    panel(a,g,Image.open(d/f'F04_{f}.png'),736,119+j*469,677,412,n+' | Blender')
a.save(d/'Fase_04_Comparacao.png',optimize=True)
for f in q['stages']:assert (d/f).stat().st_size>0
print(q)

