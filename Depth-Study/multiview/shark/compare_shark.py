# Manually traced silhouettes on exact pixels of the supplied four-view sheet.
import json,sys
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
P=Path(__file__).parent
D=P/sys.argv[-1]
R=Image.open(P.parent/'source'/'shark-ortho.png').convert('RGB')
polys={
'front':[(278,131),(296,131),(298,198),(342,198),(355,211),(356,287),(448,325),(444,339),(357,316),(342,330),(234,330),(217,315),(132,339),(127,325),(219,286),(220,212),(233,198),(276,198)],
'side':[(555,234),(572,226),(653,208),(669,198),(746,198),(783,145),(828,132),(821,174),(832,199),(862,198),(878,212),(927,225),(950,203),(961,206),(965,230),(1005,242),(1058,180),(1097,170),(1093,197),(1076,200),(1080,215),(1055,258),(1068,303),(1078,306),(1082,331),(1058,329),(1012,284),(984,289),(980,312),(966,308),(950,300),(916,313),(915,322),(873,318),(863,330),(798,330),(799,344),(762,347),(734,330),(671,330),(652,319),(599,314),(592,303),(600,291),(585,293),(573,282)],
'rear':[(278,522),(296,522),(297,588),(342,588),(355,602),(357,675),(447,717),(443,730),(357,699),(341,719),(300,720),(298,729),(277,729),(275,721),(235,721),(219,708),(217,699),(132,731),(127,717),(219,674),(219,603),(232,588),(276,588)],
'top':[(555,597),(609,587),(612,581),(624,577),(638,583),(654,582),(669,569),(716,568),(729,526),(769,484),(803,485),(787,535),(781,568),(861,568),(877,581),(881,583),(902,570),(916,575),(912,592),(1026,622),(1067,621),(1097,623),(1098,644),(1068,647),(1025,646),(914,678),(917,695),(901,700),(880,687),(875,689),(861,702),(781,702),(787,746),(803,785),(768,787),(730,747),(715,702),(669,702),(654,689),(638,687),(633,692),(620,692),(611,687),(609,680),(555,671)]
}
crops={'front':(0,0,528,432),'side':(528,0,1152,432),'rear':(0,432,528,864),'top':(528,432,1152,864)}
out=D/'compare';out.mkdir(exist_ok=True)
scores={}
bkg=(45,65,90)
labels={'front':'FRENTE','side':'PERFIL','rear':'TRASEIRA','top':'SUPERIOR'}
board=Image.new('RGB',(1600,1370),(19,33,53))
dr=ImageDraw.Draw(board)
FONT='C:/Windows/Fonts/segoeuib.ttf'
def txt(n,h,p):dr.text(p,n,fill=(231,238,234),font=ImageFont.truetype(FONT,h))
def flatten(r):
 x=Image.new('RGBA',r.size,(*bkg,255));x.alpha_composite(r.convert('RGBA'));return x.convert('RGB')
txt('TUBARÃO  /  RECONSTRUÇÃO PELAS QUATRO VISTAS',33,(24,12))
for j,(v,crop) in enumerate(crops.items()):
    b=Image.new('L',R.size)
    ImageDraw.Draw(b).polygon(polys[v],fill=255)
    m=b.crop(crop);m.save(out/(v+'-mask.png'))
    ref=R.crop(crop);ref.save(out/(v+'-ref.png'))
    render=Image.open(D/(v+'.png')).convert('RGBA')
    assert ref.size==render.size,(v,ref.size,render.size)
    a=np.asarray(m)>=128;b=np.asarray(render.getchannel('A'))>=128
    shared=a&b;miss=a&~b;extra=b&~a
    iou=float(shared.sum()/(a|b).sum())
    scores[v]={'iou':iou,'shared':int(shared.sum()),'ref_only':int(miss.sum()),'model_only':int(extra.sum()),'reference_bounds':m.getbbox(),'model_bounds':render.getchannel('A').point(lambda x:255 if x>=128 else 0).getbbox()}
    silhouette=np.zeros((*a.shape,3),dtype=np.uint8);silhouette[:]=[19,34,54]
    silhouette[shared]=[149,167,187];silhouette[miss]=[235,80,74];silhouette[extra]=[69,153,245]
    sil=Image.fromarray(silhouette)
    sil.save(out/(v+'-silhouette.png'))
    flat=flatten(render)
    overlay=Image.blend(ref,flat,.5);overlay.save(out/(v+'-overlay.png'))
    y=69+254*j
    txt(labels[v]+'   •   '+f'{100*iou:.1f}%',20,(28,y))
    for i,(title,im) in enumerate(zip(('REFERÊNCIA','BLENDER','SOBREPOSIÇÃO','SILHUETA'),(ref,flat,overlay,sil))):
        x=24+i*394;txt(title,16,(x,y+31))
        im.thumbnail((389,197),Image.Resampling.LANCZOS)
        board.paste(im,(x+(389-im.width)//2,y+54))
txt('Cinza = em comum     Vermelho = só referência     Azul = só modelo',18,(26,1090))
for key,title,x in [('three-quarter','MODELO MONTADO EM 3/4',24),('mouth-front','DETALHE DA BOCA',815)]:
    txt(title,19,(x,1133))
    a=Image.open(D/(key+'.png')).convert('RGBA');a=flatten(a.crop(a.getbbox()))
    a.thumbnail((770,195),Image.Resampling.LANCZOS);board.paste(a,(x+(770-a.width)//2,1164))
board.save(D/'Tubarao_Comparacao_4_Vistas.jpg',quality=94,subsampling=0)
(out/'metrics.json').write_text(json.dumps(scores,indent=2),encoding='utf-8')
im=Image.open(D/'three-quarter.png').convert('RGBA')
cut=im.crop(im.getbbox());cut.thumbnail((92,88),Image.Resampling.LANCZOS)
icon=Image.new('RGBA',(96,96));icon.alpha_composite(cut,((96-cut.width)//2,(96-cut.height)//2))
icon.save(D/'icon-96.png')
art=json.loads((D/'model.json').read_text())
report={'triangles':art['triangles'],'pieces':len(art['pieces']),'components_closed':all(o['nonmanifold']==0 for o in art['pieces']),
        'teeth':len(art['teeth']),'tooth_root_points_buried':sum(z<0 for a in art['teeth'] for z in a['root_margins']),
        'asset_no_background':bool(icon.getpixel((0,0))[3]==0), 'view_iou':{k:v['iou'] for k,v in scores.items()}}
(D/'quality.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print(json.dumps(report,indent=2))

