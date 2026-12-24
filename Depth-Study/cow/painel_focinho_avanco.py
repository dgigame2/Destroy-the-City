from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import sys
p=Path(sys.argv[1]);new=p/'v12';old=p/'v11'
def image(path):return Image.open(path).convert('RGBA')
def pad(im,size,pos=(0,0)):
    a=Image.new('RGBA',size);a.paste(im,pos);return a
past=pad(image(old/'side.png'),(640,640),(45,45))
after=image(new/'side.png')
before_cam=pad(image(old/'match.png'),(316,235))
after_cam=image(new/'match-padded.png')
ref=pad(image(p/'reference-cutout.png'),(316,235))
overlay=Image.blend(past,after,.5)
out=Image.new('RGB',(1266,1026),'#102337');d=ImageDraw.Draw(out)
font=lambda n,b=False:ImageFont.truetype(str(Path('C:/Windows/Fonts')/('segoeuib.ttf' if b else 'segoeui.ttf')),n)
d.text((33,18),'VACA / FOCINHO MAIS À FRENTE',font=font(40,True),fill='#F9F1DD')
d.text((36,80),'Avancei só a frente rosa. A curva creme e a altura do focinho foram mantidas.',font=font(23),fill='#A9CEDD')
def tile(c,r,img,title,box):
    x=35+400*c;y=125+390*r; d.rounded_rectangle((x,y,x+382,y+373),13,fill='#20374B')
    d.text((x+13,y+9),title,font=font(20,True),fill='#FFE1A2')
    a=img.crop(box)
    q=min(348/a.width,320/a.height);a=a.resize((round(a.width*q),round(a.height*q)),Image.Resampling.LANCZOS)
    out.paste(a,(x+(382-a.width)//2,y+45+(320-a.height)//2),a)
b=(106,4,310,161)
for j,(i,t) in enumerate([(ref,'01  Referência'),(before_cam,'02  Antes / câmera alinhada'),(after_cam,'03  Depois / câmera alinhada')]):tile(j,0,i,t,b)
b=(343,100,623,370)
for j,(i,t) in enumerate([(past,'04  Antes / perfil'),(after,'05  Depois / perfil'),(overlay,'06  Sobreposição dos perfis')]):tile(j,1,i,t,b)
d.text((36,919),'A face frontal avançou 0,12 unidade no Blender; o encaixe na cabeça ficou no mesmo lugar.',font=font(21),fill='#BDD4E1')
out.save(p/'Cow_Focinho_v12_Avanco.png')

