import math,sys,json
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import numpy as np
root=Path(sys.argv[1]); out=Path(sys.argv[2]); src=root/'source'
fontp=Path("C:/Windows/Fonts")
def font(s,b=False):return ImageFont.truetype(str(fontp/('segoeuib.ttf' if b else 'segoeui.ttf')),s)
BG=(65,85,109); PANEL=(30,50,70); DARK=(17,33,49); P=(239,242,248); BLUE=(182,213,229); GOLD=(255,222,164)
hero_names=('assembled-front','assembled-oblique','assembled-emitter-front')
ref_titles=('Frente do duto','Entre duto e emissor','Frente do emissor')
font_head=font(40,True); font_label=font(20,True); font_small=font(18)
def back(im,rgb=BG):
 bg=Image.new('RGBA',im.size,(*rgb,255))
 return Image.alpha_composite(bg,im.convert('RGBA')).convert('RGB')
def box(mask):
 yy,xx=np.nonzero(mask)
 assert len(xx)>20
 return [int(xx.min()),int(yy.min()),int(xx.max())+1,int(yy.max())+1]
def refmask(im):
 arr=np.array(im.convert('RGB'),dtype=float)
 h,w=arr.shape[:2]
 # Adjacent tiles have a uniform backdrop at each row; ignore the faint ground shadow.
 base=np.median(np.concatenate([arr[:,:16,:],arr[:,w-16:,:]],axis=1),axis=1)
 delta=np.linalg.norm(arr-base[:,None,:],axis=2)
 mask=delta>26
 mask[:33,:]=False;mask[364:,:]=False;mask[:,:24]=False;mask[:,313:]=False
 return mask
def pair(n):
 ref=Image.open(src/(n+'.png')).convert('RGB')
 render=Image.open(out/(n+'.png')).convert('RGBA')
 ref_mask=refmask(ref)
 a=np.array(render.getchannel('A'))
 model_mask=a>=100
 y,x=np.indices(ref_mask.shape);b1=box(ref_mask & (y>=290))
 y2,x2=np.indices(model_mask.shape);edge=box(model_mask);h1=edge[3]-edge[1]
 b2=box(model_mask & (y2>=edge[3]-.22*h1))
 scale=(b1[2]-b1[0])/(b2[2]-b2[0])
 xoff=(b1[0]+b1[2]-scale*(b2[0]+b2[2]))/2
 yoff=b1[3]-scale*b2[3]
 aligned=Image.new('RGBA',ref.size,(0,0,0,0))
 scale_render=render.resize(tuple(round(k*scale) for k in render.size),Image.Resampling.LANCZOS)
 aligned.paste(scale_render,(round(xoff),round(yoff)))
 mm=np.array(aligned.getchannel('A'))>=100
 union=np.count_nonzero(ref_mask|mm); overlap=np.count_nonzero(ref_mask&mm)
 diff=np.zeros((*ref_mask.shape,3),dtype=np.uint8);diff[:]=[20,24,29]
 diff[ref_mask&mm]=[163,174,186];diff[ref_mask&~mm]=[243,83,79];diff[~ref_mask&mm]=[74,153,244]
 raw=back(aligned)
 # 50/50 same-size overlap with original, transforms uniform only.
 return [ref,raw,Image.blend(ref,raw,.50),Image.fromarray(diff)],{'view':n,'ref_area_px':int(ref_mask.sum()),'model_area_px':int(mm.sum()),'intersection':int(overlap),'union':int(union),'iou':overlap/union,'scale':scale}
def panel(sheet,im,x,y,w,h):
 size=(w-12,h-12);im=ImageOps.contain(im,size,Image.Resampling.LANCZOS)
 sheet.paste(im,(x+(w-im.width)//2,y+(h-im.height)//2))
sheet=Image.new('RGB',(1516,1550),DARK); dr=ImageDraw.Draw(sheet)
dr.text((28,23),'MÁQUINA DE TORNADO | COMPARAÇÃO',font=font_head,fill=P)
dr.text((30,77),'Escala uniforme por vista, registrada pela base. Sem esticar a imagem ou o modelo.',font=font_small,fill=BLUE)
row=[]
for j,(n,caption) in enumerate(zip(hero_names,ref_titles)):
 pre,stats=pair(n);row.append(stats)
 Y=117+j*446
 dr.text((30,Y),f"{caption}  ·  {stats['iou']*100:.1f}% de sobreposição aproximada",font=font_label,fill=GOLD)
 for k,(im,lab) in enumerate(zip(pre,('Referência','Modelo Blender','Sobreposição','Silhueta'))):
  x=28+k*369
  dr.text((x,Y+34),lab,font=font_label,fill=P)
  dr.rounded_rectangle((x,Y+66,x+346,Y+433),radius=12,fill=PANEL)
  panel(sheet,im,x,Y+66,346,367)
dr.text((30,1466),'Cinza: comum   •   vermelho: só referência   •   azul: só modelo',font=font_small,fill=P)
dr.text((30,1497),'Máscara estimada por contraste: névoa, brilho translúcido e áreas ocultas não são medidas exatas.',font=font_small,fill=BLUE)
sheet.save(out/'Maquina_Tornado_Comparacao.png',optimize=True)
hero=Image.new('RGB',(1520,1030),DARK);d=ImageDraw.Draw(hero)
d.text((30,23),'MÁQUINA DE TORNADO | MODELO MONTADO',font=font_head,fill=P)
d.text((30,76),'12 partes editáveis. Núcleo facetado, oito placas na base e quatro emissores.',font=font_small,fill=BLUE)
for k,(n,lab) in enumerate(zip(('assembled-oblique','top','side','rear'),('Vista 3/4','Topo','Lateral','Traseira'))):
 x=29+(k%2)*753;y=112+(k//2)*441
 d.rounded_rectangle((x,y,x+720,y+423),radius=14,fill=PANEL)
 d.text((x+17,y+12),lab,font=font_label,fill=GOLD)
 im=Image.open(out/(n+'.png')).convert('RGBA')
 panel(hero,back(im,PANEL),x+10,y+37,700,374)
hero.save(out/'Maquina_Tornado_Preview.png',optimize=True)
(out/'silhouette_qa.json').write_text(json.dumps(row,indent=2),encoding='utf8')
print([(z['view'],round(z['iou'],3)) for z in row],flush=True)

