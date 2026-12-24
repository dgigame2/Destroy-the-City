from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import sys,json
d=Path(sys.argv[-1]);q=json.loads((d/'auditoria.json').read_text())
dark=(17,29,45);bg=(57,77,99);white='#EDF5FC';blue='#B4D1E6'
f=lambda s,b=False:ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),s)
def bgpanel(drw,x,y,w,h):drw.rounded_rectangle((x,y,x+w,y+h),radius=11,fill=bg)
def panel(sheet,pic,x,y,w,h):
    pic=ImageOps.contain(pic,(w-6,h-6),Image.Resampling.LANCZOS)
    sheet.paste(pic,(x+(w-pic.width)//2,y+(h-pic.height)//2),pic if pic.mode=='RGBA' else None)
names=[('01 | Flanges','Quatro rebaixos por flange; centro aberto.'),('02 | Verticais','Quatro tubos retos de oito lados.'),('03 | Joelhos','Curvas de 90° com três segmentos.'),('04 | Horizontais','Pontas na borda do vão do núcleo.'),('05 | Abraçadeiras','Quatro aros com rebaixos laterais.'),('05 | Vista superior','Bocas em cruz, com o centro livre.')]
sheet=Image.new('RGB',(1510,1004),dark);dr=ImageDraw.Draw(sheet)
dr.text((25,19),'MÁQUINA CLIMÁTICA | FASE 02',font=f(38,True),fill=white)
dr.text((26,77),'Flanges, trechos retos, curvas e abraçadeiras montados sobre a base preservada.',font=f(20),fill=blue)
for i,(t,c) in enumerate(names):
    x=25+(i%3)*494;y=123+(i//3)*438
    im=Image.open(d/(f'F02_Passo_{i+1:02}.png' if i<5 else 'F02_Topo.png')).convert('RGBA')
    dr.text((x,y),t,font=f(24,True),fill=white);bgpanel(dr,x,y+42,471,342)
    panel(sheet,im,x,y+42,471,342);dr.text((x,y+397),c,font=f(18),fill=blue)
sheet.save(d/'Fase_02_Passos.png',optimize=True)
refpath=d.parent/'referencia_fase02.png'
if refpath.exists():
    ref=Image.open(refpath).convert('RGB')
    if ref.size==(1344,756):
        p=Image.new('RGB',(1400,935),dark);g=ImageDraw.Draw(p)
        g.text((25,20),'FASE 02 | VISTAS DE CONFERÊNCIA',font=f(36,True),fill=white)
        g.text((26,73),'Os dutos usam os encaixes da sua base, sem alterar a posição de nenhum deles.',font=f(20),fill=blue)
        for i,(label,crop,render) in enumerate([('Frente',(77,452,595,697),'F02_Frente.png'),('Topo',(825,397,1185,742),'F02_Topo.png')]):
            y=133+i*386
            g.text((26,y),label+' · Referência',font=f(22,True),fill=white);g.text((709,y),label+' · Blender',font=f(22,True),fill=white)
            for j,im in enumerate([ref.crop(crop),Image.open(d/render).convert('RGBA')]):
                x=24+j*686;bgpanel(g,x,y+44,663,302)
                panel(p,im,x,y+44,663,302)
        p.save(d/'Fase_02_Vistas.png',optimize=True)
print(q)

