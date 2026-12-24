from painel_profundidade import *
tag=sys.argv[2]
p=root/'shark'/tag
img=Image.new('RGB',(1410,687),BG); d=ImageDraw.Draw(img)
d.text((26,15),'TUBARÃO · ARCADA COMPLETA',font=font(38,True),fill=INK)
d.text((28,73),'Triângulos pequenos nas duas fileiras, inclusive no centro da boca.',font=font(21),fill=TEXT)
def card(x,y,w,h,label,src,box=None):
    d.rounded_rectangle((x,y,x+w,y+h),12,fill=PANEL)
    d.text((x+17,y+10),label,font=font(22,True),fill=INK)
    q=Image.open(src).convert('RGBA')
    if box:q=q.crop(box)
    k=min((w-27)/q.width,(h-57)/q.height)
    q=q.resize((round(q.width*k),round(q.height*k)),Image.Resampling.LANCZOS)
    q=Image.alpha_composite(Image.new('RGBA',q.size,'#465A71'),q)
    img.paste(q,(x+(w-q.width)//2,y+44+(h-57-q.height)//2))
card(26,123,824,535,'Vista de frente · dentes até o centro',p/'mouth-front.png')
box=(161,505,420,644)
card(866,123,517,255,'Antes · câmera alinhada',root/'shark'/'r7'/'aligned.png',box)
card(866,396,517,262,'Revisão · câmera alinhada',p/'aligned.png',box)
img.save(out/'10_Tubarao_Arcada_Completa.png',optimize=True)

