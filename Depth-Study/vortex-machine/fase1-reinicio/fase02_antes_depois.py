from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import json,sys
d=Path(sys.argv[-1]);ref=Image.open(d.parent/'referencia_fase02.png').convert('RGB'); old=d.parent/'fase02-dutos'; q=json.loads((d/'auditoria.json').read_text())
sheet=Image.new('RGB',(1470,880),(17,30,46));g=ImageDraw.Draw(sheet)
font=lambda s,b=False:ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),s)
g.text((24,21),'FASE 02 | DUTOS MAIS ROBUSTOS',font=font(38,True),fill='#EDF5FC')
g.text((27,78),f"+{q['diameter_increase_pct']}% no diâmetro. As quatro pontas avançaram 0,17 unidade, sem subir os joelhos.",font=font(21),fill='#BAD3E9')
for j,(label,crop,render) in enumerate([('Frente',(77,452,595,697),'F02_Frente.png'),('Topo',(825,397,1185,742),'F02_Topo.png')]):
    y=125+j*351
    g.text((25,y),label,font=font(22,True),fill='#EDF5FC')
    for i,(name,pic) in enumerate([('Referência',ref.crop(crop)),('Versão anterior',Image.open(old/render).convert('RGBA')),('Versão revisada',Image.open(d/render).convert('RGBA'))]):
        x=25+i*478;g.text((x,y+38),name,font=font(19,True),fill='#BAD3E9')
        g.rounded_rectangle((x,y+72,x+460,y+321),radius=11,fill=(56,76,99))
        p=ImageOps.contain(pic,(453,243),Image.Resampling.LANCZOS)
        sheet.paste(p,(x+(460-p.width)//2,y+72+(249-p.height)//2),p if p.mode=='RGBA' else None)
g.text((25,829),'Mesma câmera nas duas versões do Blender. Encaixes e base permaneceram nas posições originais.',font=font(18),fill='#BAD3E9')
sheet.save(d/'Fase_02_Antes_Depois.png',optimize=True)

