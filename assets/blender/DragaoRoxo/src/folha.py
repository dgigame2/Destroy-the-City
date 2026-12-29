import sys,glob
from PIL import Image,ImageDraw
d,A=sys.argv[1],sys.argv[2].split(','); o=Image.new('RGB',(360*6,300*len(A)))
for r,a in enumerate(A):
    f=sorted(glob.glob(f'{d}/{a}/*.png'))
    for i in range(6):
        im=Image.open(f[i*len(f)//6]).convert('RGB'); ImageDraw.Draw(im).text((5,5),f'{a} {i}',fill=(0,0,0)); o.paste(im,(360*i,300*r))
o.save(d+'/folha.jpg',quality=90)
