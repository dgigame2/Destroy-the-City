"""Generate source-aligned crops/masks and a preview card from exact assembled refs."""
import sys, subprocess, json
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
root=Path(sys.argv[1]); mode=sys.argv[2]
out=root/'v02'; qa=out/'review';qa.mkdir(exist_ok=True)
src=root.parent/'source'
p=Image.open(src/'blackhole-ortho.png').convert('RGB')
boxes={'hero':(0,0,576,432),'profile':(576,0,1152,432),'top':(576,432,1152,864)}
if mode=='setup':
    for n,b in boxes.items():
        I=p.crop(b);I.save(qa/(n+'-ref.png')); a=np.array(I).astype(np.int16)
        # Subject surfaces, including the near-black core, are violet-biased; blue slate background is green-biased.
        v=(a[:,:,0]-a[:,:,1]>=-3)
        if n=='hero':v[374:]=False
        elif n=='profile':v[359:]=False
        m=Image.fromarray(np.asarray(v,dtype=np.uint8)*255).filter(ImageFilter.MedianFilter(3))
        m.save(qa/(n+'-mask.png'))
    sys.exit(0)
cmp=Path(sys.argv[3]); audits={}
for n in boxes:
    d=qa/n
    if not d.exists():
        subprocess.run([sys.executable,str(cmp),str(qa/(n+'-ref.png')),str(out/(n+'.png')),
                        '--reference-mask',str(qa/(n+'-mask.png')),'--out',str(d)],check=True)
    audits[n]=json.loads((d/'metrics.json').read_text())
def flat(I):
    I=I.convert('RGBA');B=Image.new('RGBA',I.size,(61,80,112,255));B.alpha_composite(I);return B.convert('RGB')
def pic(name,variant):
    return flat(Image.open(qa/(name+'-ref.png') if variant=='ref' else
          (qa/name/'silhouette-diff.png' if variant=='sil' else
          (qa/name/'overlay.png' if variant=='over' else out/(name+'.png')))))
# Large card keeps the full render at its native pixel dimensions for useful feedback.
W,H=1704,1260
sheet=Image.new('RGB',(W,H),(17,26,43));D=ImageDraw.Draw(sheet)
big=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',38)
sm=ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf',17)
med=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',23)
D.text((25,15),'BLACK HOLE / RECONSTRUÇÃO',font=big,fill=(250,232,255))
D.text((28,64),'Núcleo arredondado + anel violeta único. Faixa magenta embutida na própria malha.',font=sm,fill=(219,199,242))
rows=[('hero','Perspectiva'),('profile','Perfil'),('top','Normal ao anel')]
for k,(n,label) in enumerate(rows):
    y=100+k*350
    for j,v in enumerate(('ref','model','over','sil')):
        x=24+j*420
        tile=pic(n,v).resize((404,303),Image.Resampling.LANCZOS)
        sheet.paste(tile,(x,y))
        t={'ref':label+' | referência','model':'Modelo Blender','over':'Sobreposição 50%','sil':f"Silhueta | IoU {audits[n]['silhouette_iou']:.1%}"}[v]
        D.text((x+5,y+310),t,font=med,fill=(230,220,240))
D.text((28,1171),'Diferença de silhueta: vermelho = só referência; azul = só modelo; cinza = coincidente.',font=sm,fill=(208,193,222))
D.text((28,1201),'Comparação por ângulo; as referências não são desenhos técnicos. Prévia local, sem importar ou publicar no Roblox.',font=sm,fill=(208,193,222))
sheet.save(out/'BlackHole_Comparacao.png')
off=Image.new('RGB',(1768,493),(17,26,43));od=ImageDraw.Draw(off)
for i,(f,t) in enumerate([('hero','Montado 3/4'),('profile','Perfil inclinado'),('rear-3quarter','Traseira 3/4')]):
    x=10+i*586; im=flat(Image.open(out/(f+'.png')))
    off.paste(im,(x,10));od.text((x+13,451),t,font=med,fill=(241,227,247))
off.save(out/'BlackHole_Preview.png')
(qa/'metrics.json').write_text(json.dumps(audits,indent=2),encoding='utf-8')

