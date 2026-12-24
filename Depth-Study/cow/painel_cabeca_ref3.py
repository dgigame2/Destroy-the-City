from pathlib import Path
import numpy as np,sys,json
from PIL import Image,ImageDraw,ImageFont
p=Path(sys.argv[1]);tag=sys.argv[2];d=p/tag
prev=p/'v13'
def read(x):return Image.open(x).convert('RGBA')
ref=read(p.parent/'source'/'ref3.png')
full=read(d/'match.png');head=read(d/'head-aligned.png')
target=Image.new('L',ref.size);g=ImageDraw.Draw(target)
g.polygon([(122,59),(137,53),(152,48),(165,43),(176,39),(187,36),(203,31),(218,28),(229,34),(248,32),(257,30),(269,35),(270,42),(266,53),(262,62),(267,75),(270,86),(279,93),(283,103),(282,119),(279,131),(270,137),(229,151),(221,153),(203,148),(193,146),(156,136),(147,132),(145,123),(145,92),(132,89),(123,81)],fill=255)
g.polygon([(162,45),(164,32),(166,24),(174,19),(182,23),(188,34),(190,46),(177,54)],fill=255)
g.polygon([(205,29),(209,19),(215,7),(222,5),(229,8),(233,17),(237,30),(233,38),(224,42)],fill=255)
t=np.asarray(target)>127; q=np.asarray(head)[...,3]>127
iou=(t&q).sum()/(t|q).sum()
t_img=ref.copy();t_img.putalpha(target)
bg=Image.new('RGBA',ref.size,'#32455F')
overlay=Image.blend(Image.alpha_composite(bg,t_img),Image.alpha_composite(bg,head),.5)
diff=np.full((235,284,3),24,np.uint8);diff[t&q]=[146,146,146];diff[t&~q]=[239,79,75];diff[q&~t]=[73,141,247]
target.save(d/'head-reference-mask.png')
overlay.save(d/'head-overlay.png')
Image.fromarray(diff).save(d/'head-diff.png')
depth=np.load(p.parent/'depth3'/'depth.npy')
reg={'focinho rosa':(238,111,263,123),'bochecha creme':(170,87,180,101),'chifre longe':(217,15,225,27),'flanco':(103,102,121,121)}
patch={n:round(float(np.median(depth[y0:y1,x0:x1])),4) for n,(x0,y0,x1,y1) in reg.items()}
yy,xx=np.indices(t.shape)
def muzzle(img):
    A=np.asarray(img).astype(int)
    return (xx>199)&(yy>83)&(yy<156)&(A[...,0]>A[...,1]+30)&(A[...,2]>A[...,1]+20)&(A[...,0]>A[...,2]+6)&(A[...,3]>127)
a,b=muzzle(t_img),muzzle(head)
def bounds(m):
    yy,xx=np.where(m)
    return [int(xx.min()),int(yy.min()),int(xx.max()),int(yy.max())]
r=dict(head_iou=float(iou),target_area=int(t.sum()),model_area=int(q.sum()),muzzle_iou=float((a&b).sum()/(a|b).sum()),muzzle_reference_bbox_px=bounds(a),muzzle_model_bbox_px=bounds(b),relative_depth_samples=patch,method='Original ref3 284x235 manual head silhouette, new head only alpha. Muzzle is a color threshold restricted to snout ROI; score sensitive to lighting. Body excluded.')
(d/'head-qa.json').write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8')
print(json.dumps(r,ensure_ascii=False))
out=Image.new('RGB',(1270,1192),'#102337');dr=ImageDraw.Draw(out)
font=lambda k,b=False:ImageFont.truetype(str(Path('C:/Windows/Fonts')/('segoeuib.ttf' if b else 'segoeui.ttf')),k)
dr.text((35,20),'CABEÇA DA VACA / RECONSTRUÇÃO DA REFERÊNCIA',font=font(37,True),fill='#F9F1DD')
dr.text((37,76),f'{iou*100:.1f}% de sobreposição da silhueta da cabeça na câmera original'.replace('.',','),font=font(23),fill='#A9CEDD')
def tile(c,r,im,title,box=None):
    x=36+401*c;y=123+345*r;dr.rounded_rectangle((x,y,x+380,y+331),13,fill='#20374B')
    dr.text((x+14,y+11),title,font=font(21,True),fill='#FFE1A2')
    im=im.convert('RGBA')
    if box:im=im.crop(box)
    z=min(350/im.width,281/im.height);im=im.resize((round(im.width*z),round(im.height*z)),Image.Resampling.LANCZOS)
    out.paste(im,(x+(380-im.width)//2,y+44+(281-im.height)//2),im)
crop=(110,0,284,164)
tile(0,0,ref,'01  Referência original',crop)
tile(1,0,full,'02  Cabeça nova / encaixe',crop)
tile(2,0,overlay,'03  Sobreposição da cabeça',crop)
tile(0,1,Image.fromarray(diff),'04  Silhueta da cabeça',crop)
tile(1,1,read(d/'front-square.png'),'05  Frente')
tile(2,1,read(d/'side.png'),'06  Perfil')
tile(0,2,read(d/'rear.png'),'07  Traseira')
tile(1,2,read(d/'match-padded.png'),'08  Modelo completo')
tile(2,2,read(prev/'match-padded.png'),'09  Versão anterior')
dr.text((38,1166),'Cinza: coincidência  •  Vermelho: só na referência  •  Azul: só no modelo  |  Lados ocultos reconstruídos.',font=font(17),fill='#BACEDC')
out.save(p/f'Cow_Cabeca_Ref3_{tag}_Comparacao.png')

