from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import numpy as np,json,sys
r=Path(sys.argv[-1]);d=r/'fase-01-r02';src=Image.open(r/'referencia_fase1.png').convert('RGB')
assert src.size==(1344,756)
names=['Laje','Chassi interno','Blindagem','Cunhas','Anel intermediário','Base concluída']
coords=[(52,164,421,391),(489,166,855,394),(916,156,1298,394),(53,479,429,713),(493,472,855,712),(907,472,1306,714)]
srcs=[src.crop(c) for c in coords]
for i,ref in enumerate(srcs): ref.save(d/f'Referencia_{i+1:02}.png')
dark=(16,27,42);bg=(54,73,97);pale='#EAF3FA';light='#AEC9DD'
def font(n,b=False):return ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),n)
def back(im):return Image.alpha_composite(Image.new('RGBA',im.size,(*bg,255)),im.convert('RGBA')).convert('RGB')
def panel(im,x,y,w,h,sheet):
    im=ImageOps.contain(im,(w-4,h-4),Image.Resampling.LANCZOS)
    sheet.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2))
ims=[Image.open(r/'passo-01'/'Render_01.png').convert('RGBA')]+[Image.open(d/f'Passo_{i:02}.png').convert('RGBA') for i in range(2,7)]
sheet=Image.new('RGB',(1520,1612),dark); dr=ImageDraw.Draw(sheet)
dr.text((24,17),'MÁQUINA CLIMÁTICA | FASE 01',font=font(38,True),fill=pale)
dr.text((26,70),'Seis passos, da laje ao anel de montagem. As referências 3 e 5 mostram peças antes do encaixe.',font=font(20),fill=light)
for k,(title,ref,im) in enumerate(zip(names,srcs,ims)):
    y=110+(k//2)*496;x=24+(k%2)*744
    dr.text((x,y),f'{k+1:02}  {title}',font=font(25,True),fill=pale)
    for j,(tag,pic) in enumerate([('Referência',ref),('Blender',back(im))]):
        xx=x+j*363
        dr.text((xx,y+53),tag,font=font(18,True),fill=light)
        panel(pic,xx,y+82,357,285,sheet)
sheet=sheet.crop((0,0,1520,1488));sheet.save(d/'Fase_01_Montagem.png',optimize=True)
masks={
2:[(520,278),(540,260),(553,253),(558,218),(572,211),(618,188),(631,182),(711,182),(723,190),(767,213),(781,220),(785,254),(801,262),(821,275),(824,313),(795,333),(751,356),(695,380),(651,380),(591,353),(546,329),(520,311)],
6:[(915,592),(929,562),(948,541),(980,530),(1006,509),(1043,516),(1066,507),(1080,504),(1085,494),(1126,496),(1132,507),(1162,513),(1183,507),(1212,522),(1227,544),(1242,552),(1254,572),(1278,592),(1287,614),(1287,643),(1252,669),(1207,688),(1140,701),(1075,702),(1015,691),(970,674),(946,662),(915,624)]}
def bounds(a):
    y,x=np.where(a);return x.min(),x.max()+1,y.min(),y.max()+1
b=Image.new('RGB',(1430,944),dark);bd=ImageDraw.Draw(b)
bd.text((25,17),'BASE | PROFUNDIDADE E SILHUETA',font=font(37,True),fill=pale)
bd.text((27,69),'Comparação do chassi e da base montada. Contorno estimado sem setas, rótulos ou sombra.',font=font(19),fill=light)
scores={}
for j,i in enumerate([2,6]):
    pad=23;ref=ImageOps.expand(srcs[i-1],border=pad,fill=bg);w,h=ref.size
    inf=Image.new('L',ref.size)
    x0,y0=coords[i-1][:2];x0-=pad;y0-=pad
    trace=ImageDraw.Draw(inf)
    trace.polygon([(x-x0,y-y0) for x,y in masks[i]],fill=255)
    if i==2:
        for hole in [[(640,199),(704,199),(704,219),(640,219)],[(574,225),(625,200),(625,222),(574,249)],[(720,200),(770,226),(770,249),(720,222)]]:
            trace.polygon([(x-x0,y-y0) for x,y in hole],fill=0)
    a=np.asarray(inf)>127
    im=ims[i-1];bm=np.asarray(im.getchannel('A'))>127
    x1,x2,yt,yb=bounds(a);a1,a2,at,ab=bounds(bm)
    def bottom_mask(m,n):return m&(np.indices(m.shape)[0]>=n)
    wa=bounds(bottom_mask(a,yb-round((yb-yt)*.31)))
    wb=bounds(bottom_mask(bm,ab-round((ab-at)*.31)))
    scale=(wa[1]-wa[0])/(wb[1]-wb[0])
    align=Image.new('RGBA',ref.size,(0,0,0,0))
    align.paste(im.resize(tuple(round(t*scale) for t in im.size),Image.Resampling.LANCZOS),(round((wa[0]+wa[1]-(wb[0]+wb[1])*scale)/2),round(yb-ab*scale)))
    mm=np.asarray(align.getchannel('A'))>127
    q=float((a&mm).sum()/(a|mm).sum());scores[str(i)]=q
    rgb=np.broadcast_to((20,31,45),(h,w,3)).copy().astype('uint8'); rgb[a&mm]=(173,182,194);rgb[a&~mm]=(241,82,85);rgb[~a&mm]=(74,153,244)
    depth=d/f'Profundidade_{i:02}.png'
    images=[ref,back(align),ImageOps.expand(Image.open(depth),border=pad,fill=20),Image.fromarray(rgb)]
    y=114+j*390
    bd.text((25,y),f'{i:02}  {names[i-1]}',font=font(24,True),fill=pale)
    for k,(name,im) in enumerate(zip(['Referência','Blender','Profundidade relativa','Silhuetas sobrepostas'],images)):
        x=25+k*350;bd.text((x,y+41),name,font=font(19,True),fill=light);panel(im,x,y+75,338,287,b)
bd.text((26,910),'Cinza: comum. Vermelho: só referência. Azul: só modelo. No mapa, claro indica mais perto.',font=font(19),fill=light)
b.save(d/'Fase_01_Profundidade_Silhueta.png',optimize=True)
(d/'silhueta_qa.json').write_text(json.dumps(scores,indent=2));print('approx silhouette',scores)



