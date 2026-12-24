from painel_profundidade import *
import json
cfg=json.loads((root/'arcadas-config.json').read_text(encoding='utf-8-sig'))
img=Image.new('RGB',(1580,762),BG);d=ImageDraw.Draw(img)
d.text((24,14),'TUBARÃO E VACA · REVISÃO',font=font(36,True),fill=INK)
d.text((25,66),'Recortes do Blender. Na última coluna, uma vista nova para conferir cada ajuste.',font=font(19),fill=TEXT)
def show(x,y,title,rel,box=None):
    d.rounded_rectangle((x,y,x+376,y+265),radius=10,fill=PANEL)
    d.text((x+13,y+8),title,font=font(18,True),fill=INK)
    q=Image.open(root/rel).convert('RGBA')
    if box:q=q.crop(box)
    k=min(354/q.width,216/q.height)
    q=q.resize((int(q.width*k),int(q.height*k)),Image.Resampling.LANCZOS)
    a=Image.new('RGBA',q.size,'#3F536C')
    a=Image.alpha_composite(a,q)
    img.paste(a,(x+(376-a.width)//2,y+38+(215-a.height)//2))
for i,key in enumerate(('shark','cow')):
    k=cfg[key];y=107+i*320
    d.text((25,y),k['title'],font=font(24,True),fill=CYAN)
    for j,p in enumerate(('ref','before','after','detail')):
        show(24+j*386,y+34,('Referência','Antes','Revisão',k['detail_label'])[j],k[p], k.get('detail_crop') if p=='detail' else k['crop'])
img.save(out/'10_Arcadas_e_Focinho.png',optimize=True)

