from pathlib import Path
import sys,json
import numpy as np
from PIL import Image,ImageDraw,ImageFont
root=Path(sys.argv[1]);d=root/sys.argv[2]
raw=Image.open(root/'source'/'reference-ortho.png').convert('RGBA')
D={
'front':(0,0,[(142,116),(146,110),(180,109),(201,119),(206,111),(217,103),(217,82),(220,63),(224,60),(235,59),(244,73),(250,97),(326,97),(333,70),(339,59),(351,60),(357,66),(360,103),(371,111),(374,118),(391,110),(428,110),(434,116),(434,140),(411,157),(392,164),(375,165),(375,189),(381,202),(385,283),(380,298),(373,301),(373,358),(375,365),(374,394),(370,402),(326,402),(320,398),(319,370),(321,358),(322,302),(306,302),(308,310),(301,319),(270,319),(265,312),(268,302),(253,302),(253,357),(256,366),(254,397),(251,403),(205,403),(201,399),(200,368),(202,360),(202,302),(195,297),(190,282),(192,204),(199,189),(198,165),(170,165),(142,145)]),
'side':(576,0,[(611,289),(617,258),(624,257),(625,230),(693,175),(695,149),(708,136),(747,136),(756,132),(841,135),(848,139),(907,140),(909,109),(918,100),(938,96),(941,65),(944,58),(958,58),(966,70),(972,95),(980,96),(992,93),(1017,96),(1027,107),(1038,119),(1043,140),(1043,154),(1069,161),(1077,173),(1075,230),(1067,239),(1025,241),(1016,246),(922,243),(921,292),(912,302),(911,359),(914,366),(913,396),(906,403),(862,403),(855,398),(855,367),(857,358),(857,305),(761,305),(761,357),(763,365),(762,397),(756,403),(709,403),(705,398),(704,366),(706,358),(705,302),(695,293),(691,275),(691,198),(648,237),(646,259),(651,269),(651,294),(645,301),(617,297)]),
'rear':(0,432,[(142,539),(148,535),(184,534),(202,546),(205,535),(218,528),(216,512),(219,489),(229,484),(237,485),(248,510),(251,523),(326,524),(332,503),(339,483),(350,484),(357,487),(359,527),(371,536),(372,546),(388,535),(426,534),(433,539),(434,563),(421,576),(401,586),(382,588),(381,611),(385,706),(380,720),(373,727),(373,785),(376,790),(374,819),(368,826),(326,826),(321,821),(319,789),(322,783),(322,728),(309,726),(305,737),(300,743),(272,743),(265,736),(266,726),(253,727),(253,785),(255,791),(254,821),(250,826),(207,826),(201,820),(201,789),(203,783),(202,725),(195,721),(190,704),(191,613),(195,587),(169,587),(143,572)]),
'top':(576,432,[(611,633),(617,628),(646,627),(655,636),(691,636),(691,601),(695,569),(705,558),(726,554),(842,554),(893,555),(908,559),(914,567),(925,567),(921,549),(925,527),(933,506),(947,505),(954,510),(962,548),(963,566),(999,570),(1024,573),(1038,580),(1065,581),(1074,588),(1077,600),(1077,701),(1070,714),(1040,716),(1025,726),(995,729),(964,729),(959,763),(954,788),(947,793),(934,792),(928,780),(920,759),(922,735),(913,734),(902,740),(885,744),(727,744),(708,739),(698,730),(694,680),(689,660),(654,660),(649,670),(616,670),(611,663)])
}
score={};panels={}
for n,(x,y,points) in D.items():
    ref=raw.crop((x,y,x+576,y+432))
    current=Image.open(d/(n+'.png')).convert('RGBA')
    M=Image.new('L',ref.size);ImageDraw.Draw(M).polygon([(u-x,v-y) for u,v in points],fill=255)
    M.save(d/(n+'-reference-mask.png'))
    t=np.asarray(M)>=128;a=np.asarray(current)[:,:,3]>=128
    rgb=np.full((432,576,3),24,np.uint8);rgb[t&a]=[143,152,156];rgb[t&~a]=[239,127,114];rgb[a&~t]=[76,159,239]
    diff=Image.fromarray(rgb)
    bbox=lambda z:[int(v) for v in [np.where(z)[1].min(),np.where(z)[0].min(),np.where(z)[1].max(),np.where(z)[0].max()]]
    score[n]={'iou':float((t&a).sum()/(t|a).sum()),'reference_bounds_px':bbox(t),'model_bounds_px':bbox(a)}
    bg=Image.new('RGBA',ref.size,'#263B57')
    ref.putalpha(M)
    over=Image.blend(Image.alpha_composite(bg,ref),Image.alpha_composite(bg,current),.5)
    over.save(d/(n+'-overlay.png'));diff.save(d/(n+'-diff.png'))
    panels[n]=(ref,current,diff)
report={'method':'Hand-traced silhouette in each source panel, constant 100 pixels per Blender unit, no row-specific scaling or morphing. Per-view reference floor/origin translation only. Source panels differ slightly in upper muzzle z.',
        'views':score}
(d/'ortho-qa.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print(json.dumps(report))
W,H=1236,1524
out=Image.new('RGB',(W,H),'#102337'); dr=ImageDraw.Draw(out)
ft=lambda n,b=False:ImageFont.truetype(str(Path('C:/Windows/Fonts')/('segoeuib.ttf' if b else 'segoeui.ttf')),n)
dr.text((28,18),'VACA / RECONSTRUÇÃO EM QUATRO VISTAS',font=ft(38,True),fill='#F8EDD7')
dr.text((31,75),'Referência ortográfica, modelo montado e contorno registrado na mesma escala.',font=ft(22),fill='#B9D9E6')
for k,t in enumerate(['REFERÊNCIA','BLENDER','DIFERENÇA DE SILHUETA']):
    dr.text((32+k*402,119),t,font=ft(20,True),fill='#FFD083')
for j,(n,label) in enumerate([('front','FRENTE'),('side','LATERAL'),('rear','TRASEIRA'),('top','TOPO')]):
    y=151+j*281
    for k,i in enumerate(panels[n]):
        x=29+k*402
        dr.rounded_rectangle((x,y,x+387,y+266),13,fill='#20364B')
        v=i.convert('RGBA');v=v.resize((333,250),Image.Resampling.LANCZOS)
        out.paste(v,(x+24,y+10),v)
    dr.text((43,y+13),label,font=ft(15,True),fill='#FFE1A5')
    dr.text((853,y+13),f"{100*score[n]['iou']:.1f}% IoU".replace('.',','),font=ft(15,True),fill='#FFE1A5')
q=Image.open(d/'three-quarter.png').convert('RGBA');q.thumbnail((443,220),Image.Resampling.LANCZOS)
dr.rounded_rectangle((29,1275,1203,1471),13,fill='#20364B');out.paste(q,(51,1261),q)
dr.text((442,1310),'MODELO MONTADO · 3/4',font=ft(26,True),fill='#FFE1A5')
dr.text((443,1355),'Peças separadas no Blender; encaixes ocultos.',font=ft(21),fill='#C8DAE6')
dr.text((443,1388),'Proporções medidas nas quatro vistas.',font=ft(21),fill='#C8DAE6')
dr.text((31,1483),'Cinza: coincide   •   Vermelho: só na referência   •   Azul: só no modelo',font=ft(20),fill='#BCD3E0')
out.save(root/f'Cow_Multiview_Comparacao_{d.name}.png')

