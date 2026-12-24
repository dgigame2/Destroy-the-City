import glob, os
from PIL import Image, ImageDraw
ids=[os.path.basename(glob.glob(f'previews/objects/O{i}_*.png')[0])[:-4] for i in "01 07 08 09 11".split()]
def fit(p,w,h):
    im=Image.open(p).convert('RGB'); im.thumbnail((w,h)); c=Image.new('RGB',(w,h),(40,40,40)); c.paste(im,((w-im.width)//2,(h-im.height)//2)); return c
for k,i in enumerate(ids):
    s=Image.new('RGB',(1950,650),'black')
    s.paste(fit(f'refs/{i[:3]}-CONCEPT.jpg',650,650),(0,0))
    s.paste(fit(f'versions/r2/previews/objects/{i}.png' if os.path.exists(f'versions/r2/previews/objects/{i}.png') else f'versions/r2/previews/{i}.png',650,650),(650,0))
    s.paste(fit(f'previews/objects/{i}.png',650,650),(1300,0))
    d=ImageDraw.Draw(s); d.text((655,4),i+' R2',fill='yellow'); d.text((1305,4),i+' R3',fill='yellow')
    s.save(f'qa/renders/r3/c_{i[:3]}.jpg',quality=90)
for n in range(0,5,3):
    g=Image.new('RGB',(1950,1960),'black')
    for j,i in enumerate(ids[n:n+3]): g.paste(Image.open(f'qa/renders/r3/c_{i[:3]}.jpg'),(0,j*655))
    g.save(f'qa/renders/r3/c_group{n//3}.jpg',quality=90)
