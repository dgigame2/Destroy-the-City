from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import sys
p=Path(__file__).parent;D=p/sys.argv[-1]
board=Image.new('RGB',(1280,920),(21,36,54));d=ImageDraw.Draw(board)
def panel(rect,path,t,whole=False):
 x,y,w,h=rect
 d.text((x+1,y),t,fill=(242,240,226),font=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',23))
 im=Image.open(path).convert('RGBA')
 if whole:
  bbox=im.getbbox()
  if bbox: im=im.crop(bbox)
 a=Image.new('RGBA',im.size,(58,78,102,255));a.alpha_composite(im)
 a=a.convert('RGB');a.thumbnail((w,h-38),Image.Resampling.LANCZOS)
 d.rounded_rectangle((x,y+31,x+w,y+h),radius=12,fill=(58,78,102))
 board.paste(a,(x+(w-a.width)//2,y+34+(h-35-a.height)//2))
d.text((25,17),'TUBARÃO   /   BOCA ABERTA',fill=(241,239,215),font=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',32))
panel((24,69,603,383),p/'r12'/'mouth-front.png','Antes • vista frontal')
panel((653,69,603,383),D/'mouth-front.png','Agora • vista frontal')
panel((24,476,1232,416),D/'three-quarter.png','Modelo completo • vista em 3/4',True)
board.save(D/'Previa_Boca_Aberta.jpg',quality=94,subsampling=0)

