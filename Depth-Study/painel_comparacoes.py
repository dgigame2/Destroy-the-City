from painel_profundidade import *
import json
config=json.loads((root/'versoes.json').read_text(encoding='utf-8-sig'))
for i,row in enumerate(config):
    name=row['nome']; model=root/row['modelo']; review=root/row['compare']; view=root/row['vistas']
    raw=json.loads((review/'metrics.json').read_text(encoding='utf-8-sig'))
    match=view/row['match']
    assert model.is_file() and model.stat().st_size>16384
    assert Image.open(match).size==Image.open(root/f'depth{i+1}'/'reference.png').size
    score=raw['silhouette_iou']
    img=Image.new('RGB',(1500,904),BG); d=ImageDraw.Draw(img)
    d.text((33,20),name,font=font(39,True),fill=INK)
    d.text((34,74),row['nota'],font=font(21),fill=TEXT)
    d.text((1104,30),f"{score*100:.1f}% DE SOBREPOSIÇÃO".replace('.',','),font=font(23,True),fill=CYAN)
    cards=[('Referência',root/f'depth{i+1}'/'reference.png','#3F516A'),
           ('Modelo · câmera alinhada',match,'#3F516A'),
           ('Sobreposição · 50%',review/'overlay.png','#535F6B'),
           ('Silhueta · diferenças',review/'silhouette-diff.png','#181818'),
           ('Vista lateral',view/'side.png','#3F516A'),
           ('Vista traseira',view/'rear.png','#3F516A')]
    for j,(label,file,mat) in enumerate(cards):
        x=32+481*(j%3);y=120+365*(j//3)
        d.rounded_rectangle((x,y,x+467,y+352),radius=12,fill=PANEL)
        d.text((x+15,y+10),label,font=font(22,True),fill=INK)
        place(img,file,(x+13,y+45,441,294),mat)
    d.text((37,863),'Cinza: coincide   ·   Vermelho: só na referência   ·   Azul: só no modelo',font=font(20),fill=TEXT)
    img.save(out/(row['prancha']+'.png'),optimize=True)
    print(name,round(score,4), model.relative_to(root))

