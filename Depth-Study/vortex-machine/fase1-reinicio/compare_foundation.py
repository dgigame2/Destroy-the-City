from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import sys,numpy as np,json
p=Path(sys.argv[-1]); refs=Image.open(p/'Referencia_01.png').convert('RGB')
ob=Image.open(p/'Render_01.png').convert('RGBA')
w,h=ob.size
refs=refs.resize((w,h),Image.Resampling.LANCZOS)
bg=Image.new('RGBA',(w,h),(58,75,99,255))
render=Image.alpha_composite(bg,ob).convert('RGB')
a=np.asarray(Image.open(p/'Silhueta_Referencia.png').resize((w,h),Image.Resampling.NEAREST))>127
b=np.asarray(ob.getchannel('A'))>127
sc=float((a&b).sum()/(a|b).sum())
depth=Image.open(p/'Mapa_Profundidade_01.png').resize((w,h),Image.Resampling.BILINEAR)
d=np.broadcast_to(np.array([19,30,44],dtype='uint8'),(h,w,3)).copy()
d[a&b]=(165,176,184);d[a&~b]=(246,87,85);d[~a&b]=(72,156,255)
diff=Image.fromarray(d)
img=Image.new('RGB',(1486,1130),(17,29,44));draw=ImageDraw.Draw(img)
font=lambda n,b=False: ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),n)
draw.text((24,18),'MÁQUINA CLIMÁTICA | 01. FUNDAÇÃO',font=font(38,True),fill='#F2F6FB')
draw.text((26,75),f'Sobreposição de silhueta: {sc*100:.1f}% nesta vista. Laje octogonal com cantos chanfrados.',font=font(21),fill='#B9D5EA')
for k,(lab,ximg) in enumerate([('Referência',refs),('Laje no Blender',render),('Profundidade relativa',depth),('Silhuetas sobrepostas',diff)]):
    x=22+(k%2)*736;y=128+(k//2)*460
    draw.text((x,y),lab,font=font(23,True),fill='#E9F1F9');img.paste(ximg,(x,y+34))
draw.text((25,1060),'Cinza: área comum. Vermelho: só referência. Azul: só modelo.',font=font(20),fill='#E9F1F9')
draw.text((25,1090),'Contorno da referência traçado sem a sombra. No mapa de profundidade, claro indica mais perto.',font=font(19),fill='#B9D5EA')
img.save(p/'Passo_01_Comparacao.png',optimize=True)
(p/'silhueta_qa.json').write_text(json.dumps(dict(intersection_over_union=sc,reference='contorno manual sem sombra',model='alpha Blender',size_px=[w,h]),indent=2))
print('Silhouette IoU',sc)

