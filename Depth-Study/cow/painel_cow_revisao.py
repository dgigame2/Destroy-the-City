from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys,json
p=Path(sys.argv[1]);tag=sys.argv[2]
rend=p/tag;rev=p/('review-'+tag)
fit=json.loads((rev/'metrics.json').read_text())['silhouette_iou']
im=Image.new('RGB',(1116,908),'#102337');d=ImageDraw.Draw(im)
font=lambda n,b=False:ImageFont.truetype(str(Path('C:/Windows/Fonts')/('segoeuib.ttf' if b else 'segoeui.ttf')),n)
d.text((29,18),'VACA  /  REVISÃO',font=font(38,True),fill='#F9F1DD')
d.text((31,75),f'{100*fit:.1f}% IoU do contorno na câmera original'.replace('.',','),font=font(21),fill='#A9CEDD')
def cell(n,file,title,square=False):
    col=n%3;row=n//3;x=31+col*354;y=122+row*366
    d.rounded_rectangle((x,y,x+344,y+353),radius=12,fill='#20374B')
    d.text((x+13,y+8),title,font=font(20,True),fill='#FFE1A2')
    img=Image.open(file).convert('RGBA')
    sc=294 if square else 315
    img=img.resize((sc,round(img.height*sc/img.width)),Image.Resampling.LANCZOS)
    im.paste(img,(x+(344-img.width)//2,y+46+(294-img.height)//2),img)
for n,(f,title,sq) in enumerate([
    (rend/'match.png','01  Câmera alinhada',False),
    (rev/'overlay.png','02  Sobreposição 50%',False),
    (rev/'silhouette-diff.png','03  Diferença de silhueta',False),
    (rend/'front-square.png','04  Frente: orelhas iguais',True),
    (rend/'rear-square.png','05  Traseira: rabo no centro',True),
    (rend/'side.png','06  Perfil da cabeça',True)]):cell(n,f,title,sq)
d.text((32,865),'CINZA: coincide     VERMELHO: só na referência     AZUL: só no modelo',font=font(19),fill='#C8DEE6')
im.save(p/f'Cow_Revisao_{tag}_Comparacao.png')

