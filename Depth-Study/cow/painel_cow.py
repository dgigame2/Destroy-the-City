from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys,json
p=Path(sys.argv[1])
tag=sys.argv[2]
rend=p/tag
review=p/('review-'+tag)
fit=json.loads((review/'metrics.json').read_text())['silhouette_iou']
W,H=1146,950
im=Image.new('RGB',(W,H),'#102337');d=ImageDraw.Draw(im)
font=lambda n,b=False:ImageFont.truetype(str(Path('C:/Windows/Fonts')/('segoeuib.ttf' if b else 'segoeui.ttf')),n)
d.text((32,19),'VACA  /  DEPTH METHOD',font=font(38,True),fill='#F9F1DD')
d.text((33,75),f'{100*fit:.1f}% IoU do contorno nesta camera  |  referencia de 284 x 235 px'.replace('.',','),font=font(23),fill='#A9CEDD')
def cell(col,row,file,title):
    x=33+col*364;y=130+row*370
    d.rounded_rectangle((x,y,x+352,y+352),radius=13,fill='#20374B')
    d.text((x+15,y+8),title,font=font(20,True),fill='#FFE1A2')
    img=Image.open(file).convert('RGBA')
    img.thumbnail((326,298),Image.Resampling.LANCZOS)
    if img.width<270:
        img=img.resize((326,round(img.height*326/img.width)),Image.Resampling.LANCZOS)
    im.paste(img,(x+(352-img.width)//2,y+47+(298-img.height)//2),img)
cell(0,0,p/'reference-cutout.png','01  Referência')
cell(1,0,rend/'match.png','02  Câmera alinhada')
cell(2,0,review/'overlay.png','03  Sobreposição 50%')
cell(0,1,review/'silhouette-diff.png','04  Diferença de silhueta')
cell(1,1,rend/'side.png','05  Vista lateral')
cell(2,1,rend/'rear.png','06  Vista traseira')
d.text((34,878),'CINZA: coincide     VERMELHO: só na referência     AZUL: só no modelo',font=font(20),fill='#C8DEE6')
d.text((34,910),'As superfícies ocultas foram reconstruídas, não medidas pela imagem.',font=font(20),fill='#9EB9C8')
im.save(p/'Cow_Comparacao_e_Vistas.png')

