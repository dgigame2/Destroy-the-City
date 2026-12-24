from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import sys,json
d=Path(sys.argv[-1]);q=json.loads((d/'auditoria.json').read_text())
dark=(17,29,45);bg=(55,76,98);P='#EDF4FC';B='#B6D0E6'
font=lambda s,b=False:ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),s)
def panel(sheet,draw,pic,x,y,w,h):
    draw.rounded_rectangle((x,y,x+w,y+h),radius=12,fill=bg)
    pic=ImageOps.contain(pic,(w-8,h-8),Image.Resampling.LANCZOS)
    sheet.paste(pic,(x+(w-pic.width)//2,y+(h-pic.height)//2),pic if pic.mode=='RGBA' else None)
a=Image.new('RGB',(1480,1000),dark);g=ImageDraw.Draw(a)
g.text((24,20),'MÁQUINA CLIMÁTICA | FASE 03',font=font(39,True),fill=P)
g.text((26,75),'Do assento ao núcleo fechado. Base e dutos mantidos na mesma posição.',font=font(21),fill=B)
labels=[('01 | Anel de assento','Anel octogonal oco e quatro rebaixos.'),('02 | Garras de retenção','Quatro presilhas chanfradas com placas azuis.'),('03 | Cúpula inferior','Tigela ciano triangulada e translúcida.'),('04 | Cristal de plasma','Diamante alongado, emissivo e centralizado.'),('05 | Cúpula superior','Duas metades casadas no mesmo equador.'),('05 | Detalhe do núcleo','Cristal visível através da esfera.')]
for i,(t,label) in enumerate(labels):
    x=24+(i%3)*482;y=128+(i//3)*429
    g.text((x,y),t,font=font(24,True),fill=P)
    fn=f'F03_Passo_{i+1:02}.png' if i<5 else 'F03_Detalhe.png'
    panel(a,g,Image.open(d/fn),x,y+39,460,343)
    g.text((x,y+393),label,font=font(18),fill=B)
a.save(d/'Fase_03_Passos.png',optimize=True)
r=d.parent/'referencia_fase03.png'
if r.exists():
    ref=Image.open(r).convert('RGB')
    assert ref.size==(1344,756)
    p=Image.new('RGB',(1375,1010),dark);g=ImageDraw.Draw(p)
    g.text((23,20),'FASE 03 | CONFERÊNCIA DO NÚCLEO',font=font(37,True),fill=P)
    g.text((25,75),'A emenda do núcleo coincide com o centro das quatro abraçadeiras.',font=font(20),fill=B)
    for j,(name,crop,fn) in enumerate([('Frente',(110,420,598,723),'F03_Frente.png'),('Topo',(814,405,1166,729),'F03_Topo.png')]):
        y=128+j*426
        g.text((25,y),name+' · Referência',font=font(20,True),fill=P)
        g.text((698,y),name+' · Blender',font=font(20,True),fill=P)
        panel(p,g,ref.crop(crop),25,y+38,650,348)
        panel(p,g,Image.open(d/fn),698,y+38,650,348)
    p.save(d/'Fase_03_Vistas.png',optimize=True)
print(q)

