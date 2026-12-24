from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import sys
p=Path(sys.argv[1]); new=p/'v13'; old=p/'v12'
def img(path):return Image.open(path).convert('RGBA')
r=Image.new('RGBA',(316,235));r.paste(img(p/'reference-cutout.png'),(0,0))
out=Image.new('RGB',(1266,983),'#102337');d=ImageDraw.Draw(out)
font=lambda n,b=False:ImageFont.truetype(str(Path('C:/Windows/Fonts')/('segoeuib.ttf' if b else 'segoeui.ttf')),n)
d.text((33,18),'VACA / CAÍDA RETA DO FOCINHO',font=font(41,True),fill='#F9F1DD')
d.text((36,82),'A cabeça desce reta. O focinho rosa fica à frente dela, como no desenho.',font=font(23),fill='#A9CEDD')
def tile(c,r,a,title,box):
    x=35+400*c;y=125+390*r;d.rounded_rectangle((x,y,x+382,y+373),13,fill='#20374B')
    d.text((x+13,y+9),title,font=font(20,True),fill='#FFE1A2')
    a=a.crop(box);q=min(348/a.width,320/a.height)
    a=a.resize((round(a.width*q),round(a.height*q)),Image.Resampling.LANCZOS)
    out.paste(a,(x+(382-a.width)//2,y+45+(320-a.height)//2),a)
cam=(106,4,316,161)
prof=(343,100,636,370)
tile(0,0,r,'01  Referência original',cam)
tile(1,0,img(old/'match-padded.png'),'02  Antes / câmera alinhada',cam)
tile(2,0,img(new/'match-padded.png'),'03  Depois / câmera alinhada',cam)
tile(0,1,img(p/'snout-straight-marked.png'),'04  Desenho do ajuste',(55,84,334,346))
tile(1,1,img(old/'side.png'),'05  Antes / perfil',prof)
tile(2,1,img(new/'side.png'),'06  Depois / perfil',prof)
d.text((36,917),'As bordas do focinho continuam chanfradas; a largura, o queixo e o resto da vaca não mudaram.',font=font(21),fill='#BDD4E1')
out.save(p/'Cow_Focinho_v13_Caida_Reta.png')

