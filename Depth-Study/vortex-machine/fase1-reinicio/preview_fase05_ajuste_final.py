from PIL import Image,ImageOps,ImageDraw,ImageFont
from pathlib import Path
import sys
d=Path(sys.argv[-1]);a=Image.new('RGB',(1540,1200),'#132134');g=ImageDraw.Draw(a)
font=lambda s,b=False:ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),s)
g.text((26,18),'MÁQUINA CLIMÁTICA  |  VALIDAÇÃO FINAL',font=font(42,True),fill='#EDF5FC')
g.text((27,80),'12 partículas maiores e mais emissivas. 12 anéis mais espessos, nos mesmos eixos.',font=font(23),fill='#B7CDDF')
for i,(t,f) in enumerate([('Detalhe  |  Antes','Detalhe_antes'),('Detalhe  |  Ajustado','Detalhe_depois'),('Vista de cima  |  Antes','Topo_antes'),('Vista de cima  |  Ajustada','Topo_depois')]):
    x=24+755*(i%2);y=129+530*(i//2)
    g.text((x,y),t,font=font(28,True),fill='#EDF5FC')
    g.rounded_rectangle((x,y+44,x+733,y+44+467),radius=10,fill='#344A61')
    im=ImageOps.contain(Image.open(d/(f+'.png')).convert('RGBA'),(728,466),Image.Resampling.LANCZOS)
    panel=Image.new('RGBA',im.size,'#344A61');panel.alpha_composite(im)
    a.paste(panel.convert('RGB'),(x+(733-im.width)//2,y+44+(467-im.height)//2))
a.save(d/'Fase_05_Validacao_Final.png',optimize=True)
im=Image.open(d/'Vista_final.png').convert('RGBA');bg=Image.new('RGBA',im.size,'#344A61');bg.alpha_composite(im);bg.convert('RGB').save(d/'Maquina_Climatica_Vista_Final.png',optimize=True)

