from painel_profundidade import *
import json
only_black='--blackhole' in sys.argv
cfg={} if only_black else json.loads((root/'revisoes.json').read_text(encoding='utf-8-sig'))
def card(img,x,y,label,src,w=410,h=300,mat='#3B506A'):
    draw=ImageDraw.Draw(img)
    draw.rounded_rectangle((x,y,x+w,y+h),12,fill=PANEL)
    draw.text((x+12,y+8),label,font=font(19,True),fill=INK)
    place(img,src,(x+10,y+42,w-20,h-52),mat)
def crop(src,box,temp):
    Image.open(src).crop(box).save(temp);return temp
def animal(key,name,prev,ref,bounds,fn):
    row=cfg[key]
    img=Image.new('RGB',(1699,731),BG);d=ImageDraw.Draw(img)
    d.text((22,14),name,font=font(37,True),fill=INK)
    d.text((24,65),row['nota'],font=font(17),fill=TEXT)
    cur=root/row['match']
    render=Image.open(cur); refsrc=root/'source'/ref
    assert render.size==Image.open(refsrc).size
    mats=['#3F516A','#3F516A','#3F516A','#191919']
    files=[refsrc,root/prev,cur,root/('depth1' if key=='shark' else 'depth3')/'depth.png']
    for i,src in enumerate(files):
        card(img,22+416*i,98,['Referência · detalhe','Antes · detalhe','Revisão · detalhe','Profundidade · detalhe'][i],crop(src,bounds,out/f'_{key}_{i}.png'),h=278,mat=mats[i])
    for i,(label,src) in enumerate([('Revisão · câmera alinhada',row['match']),('Sobreposição · 50%',row['overlay']),('Diferenças de silhueta',str(Path(row['overlay']).with_name('silhouette-diff.png'))),('Vista traseira' if key=='cow' else 'Vista lateral',row['other'])]):
        card(img,22+416*i,393,label,root/src,h=294)
    d.text((25,701), 'Mesmo recorte no detalhe. Silhueta: cinza coincide, vermelho só na referência, azul só no modelo.',font=font(16),fill=TEXT)
    img.save(out/fn,optimize=True)
    for i in range(4):(out/f'_{key}_{i}.png').unlink()
if not only_black: animal('shark','Tubarão · boca','shark/r3/aligned.png','ref1.png',(141,447,485,659),'06_Tubarao_Revisao.png')
if not only_black: animal('cow','Vaca · cabeça, orelhas e rabo','cow/v04/match.png','ref3.png',(110,0,284,167),'07_Vaca_Revisao.png')
img=Image.new('RGB',(1284,420),BG);d=ImageDraw.Draw(img)
d.text((22,14),'Mini buraco negro · esfera e um anel',font=font(37,True),fill=INK)
d.text((24,65),'Duas peças editáveis, concêntricas: uma esfera lisa e um único anel violeta.',font=font(17),fill=TEXT)
for i,(label,f) in enumerate([('Vista 3/4','three-quarter.png'),('Vista lateral','side.png'),('Vista traseira','rear.png')]):
    card(img,22+416*i,98,label,root/'blackhole'/'v03'/f)
img.save(out/'08_Mini_Buraco_Negro_Revisao.png',optimize=True)

