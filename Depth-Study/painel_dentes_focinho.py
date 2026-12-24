from painel_profundidade import *
import json
cfg=json.loads((root/'ajustes-anatomia.json').read_text(encoding='utf-8-sig'))
img=Image.new('RGB',(1572,758),BG);d=ImageDraw.Draw(img)
d.text((24,12),'TUBARÃO E VACA · AJUSTES FINAIS',font=font(34,True),fill=INK)
d.text((25,60),'O mesmo enquadramento nos recortes de referência, antes e depois.',font=font(18),fill=TEXT)
def card(x,y,label,imgsrc,box=None):
    d.rounded_rectangle((x,y,x+371,y+274),radius=12,fill=PANEL)
    d.text((x+14,y+9),label,font=font(19,True),fill=INK)
    im=Image.open(root/imgsrc).convert('RGBA')
    if box:im=im.crop(box)
    w,h=im.size;k=min(347/w,219/h)
    im=im.resize((round(w*k),round(h*k)),Image.Resampling.LANCZOS)
    backing=Image.new('RGBA',im.size,'#3D526B')
    im=Image.alpha_composite(backing,im)
    img.paste(im,(x+(371-im.width)//2,y+42+(219-im.height)//2))
for j,(key,name) in enumerate((('shark','DENTES DO TUBARÃO'),('cow','FOCINHO DA VACA'))):
    row=cfg[key];y=95+324*j
    d.text((25,y),name,font=font(22,True),fill=CYAN)
    ref,c0,c1,detail=[row[x] for x in ('reference','before','after','detail')]
    paths=(ref,c0,c1,detail)
    bbox=row['crop']
    sz=Image.open(root/ref).size
    assert all(Image.open(root/p).size==sz for p in (c0,c1)),key
    for i,label in enumerate(('Referência','Antes','Ajuste',row['detail_label'])):
        card(24+387*i,y+31,label,paths[i],bbox if i<3 else row.get('detail_crop'))
img.save(out/'09_Dentes_e_Focinho.png',optimize=True)

