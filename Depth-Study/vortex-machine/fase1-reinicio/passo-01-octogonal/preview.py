from PIL import Image,ImageDraw,ImageFont,ImageOps
from pathlib import Path
import sys,json
d=Path(sys.argv[-1]);q=json.loads((d/'auditoria.json').read_text())
ref=Image.open(d/'Referencia_Ortografica.png').convert('RGB')
assert ref.size==(1344,756)
o=Image.new('RGB',(1400,1080),(17,30,46));g=ImageDraw.Draw(o)
font=lambda n,b=False:ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),n)
g.text((26,19),'PASSO 01 | LAJE OCTOGONAL',font=font(39,True),fill='#EEF5FD')
g.text((28,76),'Uma malha, oito lados, faces planas e chanfro superior de 45°.',font=font(23),fill='#B7D1E5')
for i,(title,crop,f,ht) in enumerate([
    ('Perspectiva',(83,126,626,465),'Perspectiva.png',344),
    ('Vista superior',(738,61,1240,542),'Topo.png',355),
    ('Vista frontal',(114,616,607,685),'Frente.png',102),
]):
    y=(125,535,958)[i]
    g.text((28,y-24),title,font=font(20,True),fill='#F2F7FE')
    a=ref.crop(crop)
    m=Image.open(d/f).convert('RGBA')
    box=m.getchannel('A').getbbox()
    m=m.crop(box)
    for k,(label,im) in enumerate([('Referência',a),('Blender',m)]):
        x=27+k*682
        if i==0:g.text((x,y+4),label,font=font(21,True),fill='#B7D1E5')
        dy=y+(36 if i==0 else 7); h=ht-28 if i<2 else 73
        g.rounded_rectangle((x,dy,x+663,dy+h),radius=12,fill=(55,74,97))
        im=ImageOps.contain(im,(640,h-10),Image.Resampling.LANCZOS)
        pt=(x+(663-im.width)//2,dy+(h-im.height)//2)
        o.paste(im,pt,im if im.mode=='RGBA' else None)
g.text((30,1044),f"Largura: {q['width']:.2f}  |  Espessura: {q['height']:.2f}  |  {q['triangles']} triângulos",font=font(18),fill='#B7D1E5')
o.save(d/'Passo_01_Vistas.png',optimize=True)

