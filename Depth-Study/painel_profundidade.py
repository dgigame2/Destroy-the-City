from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
root=Path(sys.argv[1]); out=root/'previews';out.mkdir(exist_ok=True)
FONT=Path("C:/Windows/Fonts")
def font(size,bold=False):
    return ImageFont.truetype(str(FONT/('segoeuib.ttf' if bold else 'segoeui.ttf')),size)
BG='#0F1E30'; PANEL='#1A2D43'; INK='#F2F5FA'; TEXT='#A8C1D3'; CYAN='#72E5DF'
def place(dst,path,box,mat='#3F516A',up=True):
    im=Image.open(path).convert('RGBA')
    l,t,w,h=box
    k=min(w/im.width,h/im.height)
    if not up:k=min(1,k)
    im=im.resize((round(im.width*k),round(im.height*k)),Image.Resampling.LANCZOS)
    bg=Image.new('RGBA',im.size,mat)
    bg=Image.alpha_composite(bg,im)
    dst.paste(bg,(l+(w-bg.width)//2,t+(h-bg.height)//2))
def depth():
    img=Image.new('RGB',(1410,831),BG); d=ImageDraw.Draw(img)
    d.text((28,18),'PROFUNDIDADE DAS REFERÊNCIAS',font=font(34,True),fill=INK)
    d.text((30,68),'Depth Anything V2 Small · profundidade relativa, calculada separadamente por imagem',font=font(18),fill=TEXT)
    for j,x in enumerate(range(1240,1370)):
        v=42+int((x-1240)/129*210);d.line((x,37,x,54),fill=(v,v,v))
    d.text((1172,31),'Longe',font=font(15),fill=TEXT)
    d.text((1313,58),'Perto',font=font(15),fill=TEXT)
    for i,name in enumerate(('TUBARÃO','DRAGÃO BEBÊ','VACA','MINI BURACO NEGRO')):
        x=28+(i%2)*685;y=107+(i//2)*354
        d.rounded_rectangle((x,y,x+665,y+335),radius=12,fill=PANEL)
        d.text((x+15,y+9),name,font=font(21,True),fill=CYAN)
        p=root/f'depth{i+1}'
        place(img,p/'reference.png',(x+12,y+45,313,244))
        place(img,p/'depth.png',(x+340,y+45,313,244))
        d.text((x+15,y+300),'Referência',font=font(17),fill=INK)
        d.text((x+343,y+300),'Mapa de profundidade',font=font(17),fill=INK)
    img.save(out/'01_Mapas_de_profundidade.png',optimize=True)
if __name__=='__main__': depth()

