from pathlib import Path
import sys,json
from PIL import Image, ImageDraw, ImageFont
d=Path(sys.argv[-1]);out=d/'v03'
def panel(filepath):
    im=Image.open(filepath).convert('RGBA')
    bg=Image.new('RGBA',im.size,(58,75,100,255));bg.alpha_composite(im);return bg.convert('RGB')
imgs=[(panel(d.parent/'depth2'/'reference.png'),'REFERENCIA ORIGINAL'),(panel(d.parent/'depth2'/'depth.png'),'PROFUNDIDADE: CLARO = PERTO'),(panel(out/'match.png'),'RENDER - CAMERA ALINHADA'),(panel(d/'review-v03'/'overlay.png'),'SOBREPOSICAO 50%'),(panel(d/'review-v03'/'silhouette-diff.png'),'SILHUETA: CINZA = COINCIDE'),(panel(out/'side.png'),'LATERAL'),(panel(out/'rear.png'),'TRASEIRA'),(panel(out/'rear-3quarter.png'),'TRASEIRA 3/4')]
fontp=Path('C:/Windows/Fonts/segoeui.ttf')
bold=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',27)
small=ImageFont.truetype(str(fontp),16)
tiny=ImageFont.truetype(str(fontp),15)
width=1610;tilew=382;tileh=287;margin=18
sheet=Image.new('RGB',(width,752),(19,34,50));draw=ImageDraw.Draw(sheet)
draw.text((23,15),'DRAGAO BEBE  /  DEPTH METHOD',font=bold,fill=(246,233,212))
metrics=json.loads((d/'review-v03'/'metrics.json').read_text());iou=metrics['silhouette_iou']
draw.text((25,51),f'Silhueta, IoU: {iou:.1%}    |    Vermelho: ausente no modelo   Azul: excedente no modelo    |    Versao 03',font=small,fill=(168,196,221))
for i,(im,lbl) in enumerate(imgs):
    x=margin+(i%4)*(tilew+14);y=80+(i//4)*(tileh+42)
    res=im.resize((tilew,tileh),Image.Resampling.LANCZOS);sheet.paste(res,(x,y));draw.text((x+5,y+tileh+5),lbl,font=tiny,fill=(225,231,237))
sheet.save(d/'DRAGAO_Pranchas.png')

