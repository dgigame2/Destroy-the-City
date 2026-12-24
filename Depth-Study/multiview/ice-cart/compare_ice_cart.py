from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import numpy as np,sys,json 
P=Path(sys.argv[1]); D=P/'r01'
R=Image.open(P/'source'/'ortho.png').convert('RGBA')
K={
'front':(0,0,[(214,106),(224,83),(236,61),(263,44),(285,41),(312,44),(336,56),(348,75),(360,106),(362,133),(351,147),(343,152),(342,165),(338,174),(360,174),(365,180),(365,213),(382,213),(392,224),(393,254),(384,263),(386,291),(379,299),(380,315),(389,309),(400,310),(409,320),(410,346),(414,356),(414,371),(410,376),(410,396),(402,407),(385,407),(377,398),(376,373),(198,373),(198,398),(190,408),(174,408),(165,397),(166,374),(162,372),(162,352),(165,347),(166,320),(174,311),(188,309),(196,318),(196,298),(189,294),(190,263),(182,254),(181,227),(193,213),(210,213),(210,180),(215,174),(238,174),(231,153),(221,145),(214,133)]),
'side':(576,0,[(664,181),(670,173),(720,173),(726,177),(760,213),(832,213),(813,165),(808,148),(794,143),(786,128),(790,101),(796,94),(804,88),(813,69),(823,55),(838,45),(862,41),(886,44),(910,58),(919,73),(928,90),(940,95),(945,124),(942,135),(926,149),(918,164),(899,213),(999,212),(1011,223),(1012,252),(1009,260),(1000,265),(999,348),(992,352),(994,363),(984,388),(978,397),(948,407),(920,394),(901,363),(904,353),(827,354),(826,368),(812,396),(780,407),(749,395),(732,367),(732,350),(725,349),(725,264),(717,262),(713,255),(713,224),(726,213),(712,198),(664,198)]),
'rear':(0,432,[(214,526),(227,508),(236,491),(263,476),(291,473),(314,475),(339,488),(350,513),(362,522),(366,549),(358,567),(343,578),(341,595),(336,606),(360,607),(365,612),(365,645),(381,645),(392,656),(392,687),(384,695),(384,723),(377,728),(378,750),(387,741),(401,741),(410,751),(410,774),(414,781),(414,804),(410,809),(410,827),(403,838),(386,839),(378,831),(377,803),(199,803),(199,829),(190,839),(174,839),(166,828),(166,811),(162,806),(162,779),(166,774),(166,751),(174,742),(189,741),(196,749),(196,728),(190,725),(189,697),(181,685),(182,658),(193,645),(209,645),(210,614),(215,608),(238,608),(233,593),(230,580),(219,572),(209,555)]),
'top':(576,432,[(663,578),(669,573),(713,573),(713,553),(724,540),(734,540),(733,529),(739,522),(765,520),(765,516),(794,516),(794,520),(813,521),(825,530),(825,540),(902,540),(902,528),(912,522),(935,520),(935,516),(962,516),(962,520),(986,522),(995,530),(996,540),(1001,543),(1012,552),(1012,739),(1000,751),(995,752),(994,765),(983,773),(969,775),(966,777),(934,778),(934,775),(915,775),(902,767),(902,751),(825,751),(825,767),(814,775),(796,775),(793,778),(766,777),(765,775),(742,775),(734,768),(732,751),(725,751),(713,739),(713,720),(670,720),(663,715)])}
PICS={}; scores={}
for name,(x,y,pts) in K.items():
 ref=R.crop((x,y,x+576,y+432))
 M=Image.new('L',(576,432));ImageDraw.Draw(M).polygon([(a-x,b-y) for a,b in pts],fill=255)
 model=Image.open(D/(name+'.png')).convert('RGBA')
 holes = {
   'front':[[(229,183),(241,183),(251,212),(229,212)],[(346,183),(335,183),(324,212),(346,212)]],
   'rear':[[(231,628),(247,628),(252,644),(231,644)],[(346,628),(333,628),(325,644),(346,644)]],
   'top':[[(685,595),(713,595),(713,698),(685,698)]]}
 for H in holes.get(name,[]):ImageDraw.Draw(M).polygon([(u-x,v-y) for u,v in H],fill=0)
 tgt=np.asarray(M)>127;actual=np.asarray(model.getchannel('A'))>127
 V=np.full((432,576,3),24,np.uint8);V[tgt&actual]=[143,152,156];V[tgt&~actual]=[240,122,109];V[actual&~tgt]=[76,156,240]
 Diff=Image.fromarray(V)
 scene=Image.new('RGBA',ref.size,'#203B56')
 ref.putalpha(M)
 over=Image.blend(Image.alpha_composite(scene,ref),Image.alpha_composite(scene,model),.5)
 over.save(D/(name+'-overlay.png'));Diff.save(D/(name+'-silhouette-diff.png'));M.save(D/(name+'-reference-mask.png'))
 scores[name]=float((tgt&actual).sum()/(tgt|actual).sum());PICS[name]=(ref,model,Diff)
Q=Image.open(D/'three-quarter.png').convert('RGBA')
b=Q.getchannel('A').getbbox()
ic=ImageOps.contain(Q.crop(b),(86,86),Image.Resampling.LANCZOS);ico=Image.new('RGBA',(96,96));ico.paste(ic,((96-ic.width)//2,(96-ic.height)//2));ico.save(D/'icon-96.png')
payload={'unitRegistration':'100 px / unit, full four ortho views; center/ground translation only and common scale','silhouetteIOU':scores,'geometry':'Hand traced opaque assembled references. Shadows excluded.'}
dep=P.parent/'depth'/'ice-cart-exploded'/'depth.npy'
if dep.exists():
 a=np.load(dep)
 areas={'scoop':(296,61,326,83),'cone':(295,137,321,159),'turquoise_lid':(299,183,331,199),'cart_body':(290,286,323,310),'near_wheel':(311,358,340,383)}
 payload['relativeDepthOneExplodedView']={name:round(float(np.median(a[y:t,x:v])),4) for name,(x,y,v,t) in areas.items()}
 payload['depthNote']='Relative depth for piece cues only. Ignored artificial exploded separation when assembling.'
(D/'ortho-qa.json').write_text(json.dumps(payload,indent=2),encoding='utf-8')
print(json.dumps(payload))
W,H=1236,1524
out=Image.new('RGB',(W,H),'#102337');dr=ImageDraw.Draw(out)
font=lambda k,b=False:ImageFont.truetype(str(Path('C:/Windows/Fonts')/('segoeuib.ttf' if b else 'segoeui.ttf')),k)
dr.text((28,18),'CARRINHO DE SORVETE / QUATRO VISTAS',font=font(37,True),fill='#F9F0DD')
dr.text((30,75),'Objeto orbital • montado no Blender com a referência na mesma escala.',font=font(22),fill='#B9D8EA')
for k,l in enumerate(['REFERÊNCIA','BLENDER','DIFERENÇA DE SILHUETA']):
 dr.text((31+k*402,119),l,font=font(20,True),fill='#FFE1A5')
for j,(n,label) in enumerate([('front','FRENTE'),('side','LATERAL'),('rear','TRASEIRA'),('top','TOPO')]):
 y=148+j*280
 for k,i in enumerate(PICS[n]):
  x=29+k*402
  dr.rounded_rectangle((x,y,x+387,y+268),13,fill='#20364B')
  a=i.convert('RGBA').resize((334,251),Image.Resampling.LANCZOS);out.paste(a,(x+23,y+11),a)
 dr.text((43,y+13),label,font=font(15,True),fill='#FFE1A5')
 dr.text((854,y+13),f'{scores[n]*100:.1f}% IoU'.replace('.',','),font=font(15,True),fill='#FFE1A5')
dr.rounded_rectangle((29,1271,1211,1472),13,fill='#20364B')
Q.thumbnail((365,203),Image.Resampling.LANCZOS);out.paste(Q,(42,1268),Q)
dr.text((399,1298),'MODELO MONTADO · 3/4',font=font(23,True),fill='#FFE1A5')
dr.text((402,1340),'4 rodas, alça em U e uma única bola sobre a casquinha.',font=font(19),fill='#C8DAE6')
dr.text((402,1381),'Conjunto editável, sem pegs ou folgas expostas.',font=font(19),fill='#C8DAE6')
dr.text((1061,1284),'96 px',font=font(18,True),fill='#FFE1A5');out.paste(ico,(1056,1326),ico)
dr.text((33,1480),'Cinza: coincide   •   Vermelho: só na referência   •   Azul: só no modelo',font=font(20),fill='#BCD3E0')
out.save(P/'IceCreamStand_Multiview_Comparacao.png')

