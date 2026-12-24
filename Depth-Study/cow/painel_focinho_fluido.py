from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import sys,json
p=Path(sys.argv[1]); prev=p/'v10'; tag=sys.argv[2]; current=p/tag
review=p/f'review-{tag}'
W,H=1266,1026
im=Image.new('RGB',(W,H),'#102337'); d=ImageDraw.Draw(im)
font=lambda n,b=False:ImageFont.truetype(str(Path('C:/Windows/Fonts')/('segoeuib.ttf' if b else 'segoeui.ttf')),n)
d.text((33,18),'VACA / ENCAIXE DO FOCINHO',font=font(41,True),fill='#F9F1DD')
d.text((36,80),'A parte creme desce em curva suave até o topo do focinho rosa.',font=font(23),fill='#A9CEDD')
def render_cell(c,r,file,title,box,size,anchor=None):
    x=35+400*c;y=125+390*r
    d.rounded_rectangle((x,y,x+382,y+373),13,fill='#20374B')
    d.text((x+13,y+9),title,font=font(20,True),fill='#FFE1A2')
    a=Image.open(file).convert('RGBA')
    if box:a=a.crop(box)
    a.thumbnail(size,Image.Resampling.LANCZOS) if a.width>size[0] or a.height>size[1] else None
    if a.width<size[0] and a.height<size[1]:
        q=min(size[0]/a.width,size[1]/a.height);a=a.resize((round(a.width*q),round(a.height*q)),Image.Resampling.LANCZOS)
    im.paste(a,(x+(382-a.width)//2,y+45+(320-a.height)//2),a)
b=(106,4,284,161)
render_cell(0,0,p/'reference-cutout.png','01  Referência',b,(348,320))
render_cell(1,0,prev/'match.png','02  Antes / câmera alinhada',b,(348,320))
render_cell(2,0,current/'match.png','03  Depois / câmera alinhada',b,(348,320))
b=(298,55,550,325)
render_cell(0,1,prev/'side.png','04  Antes / perfil',b,(348,320))
render_cell(1,1,current/'side.png','05  Depois / perfil',b,(348,320))
render_cell(2,1,review/'overlay.png','06  Sobreposição 50%',(106,4,284,161),(348,320))
d.text((36,920),'Orelhas, olhos, queixo, peça rosa e rabo mantidos. A alteração foi só na ponte do focinho.',font=font(22),fill='#BDD4E1')
im.save(p/f'Cow_Focinho_{tag}_Antes_Depois.png')


