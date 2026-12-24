import sys, json
from pathlib import Path
from PIL import Image, ImageDraw
root=Path(sys.argv[1]); out=root/'v04'
exec((root/'compare_vortex_machine.py').read_text(encoding='utf-8-sig').split("sheet=Image.new('RGB',(1516,1550)")[0].replace("root=Path(sys.argv[1]); out=Path(sys.argv[2]); src=root/'source'","src=root/'source'"))
N=Image.new('RGB',(1240,990),DARK);d=ImageDraw.Draw(N)
d.text((28,24),'MÁQUINA DE TORNADO | ANTES E DEPOIS',font=font(36,True),fill=P)
d.text((30,76),'Quatro rodadas: funil mais baixo e inclinado, anéis ciano mais claros e bem separados.',font=font(20),fill=BLUE)
orig=root/'v03'; final=root/'v04'
for row,(n,name) in enumerate([('assembled-front','Frente do duto'),('assembled-oblique','Vista oblíqua')]):
 out=orig
 a,old=pair(n)
 out=final
 b,new=pair(n)
 y=120+row*417
 d.text((30,y),name+f"  ·  {old['iou']*100:.1f}% → {new['iou']*100:.1f}% de sobreposição",font=font(22,True),fill=GOLD)
 for col,(label,im) in enumerate([('Referência',a[0]),('Versão anterior',a[1]),('Versão refinada',b[1])]):
  x=29+col*402
  d.text((x,y+40),label,font=font(19,True),fill=P)
  d.rounded_rectangle((x,y+68,x+387,y+397),radius=12,fill=PANEL)
  panel(N,im,x,y+68,387,329)
N.save(final/'Maquina_Tornado_Antes_Depois.png',optimize=True)

