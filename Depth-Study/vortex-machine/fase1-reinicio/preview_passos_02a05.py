from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import sys,json
r=Path(sys.argv[-1]);q=json.loads((r/'auditoria.json').read_text())
scene=Image.new('RGB',(1456,1100),(16,29,45));dr=ImageDraw.Draw(scene)
font=lambda s,b=False:ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),s)
dr.text((25,20),'MÁQUINA CLIMÁTICA | PASSOS 02 A 05',font=font(38,True),fill='#EEF4FA')
dr.text((26,75),'Montagem sobre a laje octogonal do Passo 01. Cada etapa tem seu próprio arquivo Blender.',font=font(19),fill='#ACCCE3')
def panel(n,x,y,w,h,title,caption):
    a=Image.open(r/n).convert('RGBA')
    z=ImageOps.contain(a,(w-6,h-8),Image.Resampling.LANCZOS)
    dr.text((x,y),title,font=font(24,True),fill='#EEF4FA')
    dr.rounded_rectangle((x,y+44,x+w,y+h+44),radius=10,fill=(56,77,99))
    scene.paste(z,(x+(w-z.width)//2,y+44+(h-z.height)//2),z)
    dr.text((x,y+h+58),caption,font=font(18),fill='#B9D1E2')
for i,(t,c) in enumerate([('02 | Chassi interno','Oito pilares e centro vazado.'),('03 | Blindagem','Oito placas; cantos ainda abertos.'),('04 | Cunhas','Oito junções fecham o perímetro.')]):
    panel(f'Passo_{i+2:02}.png',24+i*475,132,453,338,t,c)
panel('Passo_05.png',24,590,694,384,'05 | Anel intermediário','Faixa laranja e quatro travas em azul-escuro.')
panel('Passo_05_Topo.png',745,590,686,384,'05 | Vista superior','Quatro encaixes em cruz; centro livre e sem tubos.')
scene.save(r/'Passos_02_a_05.png',optimize=True)
print(q)

