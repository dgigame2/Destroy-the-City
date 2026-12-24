import glob, os
from PIL import Image, ImageDraw
R='qa/renders/'
def sheet(files, out, cell, cols, bg=(150,150,150)):
    rows=-(-len(files)//cols); s=Image.new('RGB',(cell*cols,cell*rows),bg); d=ImageDraw.Draw(s)
    for i,f in enumerate(files):
        im=Image.open(f).convert('RGBA'); im.thumbnail((cell,cell)); x,y=(i%cols)*cell,(i//cols)*cell
        s.paste(im,(x,y),im); d.text((x+4,y+2),os.path.basename(f)[:-4].replace('pose_',''),fill=(0,0,0) if bg[0]>100 else (255,255,0))
    s.save(out)
p=sorted(glob.glob(R+'pose_*.png'))
sheet(p[:len(p)//2], R+'sheet_pose1.png', 360, 5); sheet(p[len(p)//2:], R+'sheet_pose2.png', 360, 5)
th=sorted(glob.glob(R+'th_O*.png')); rt=sorted(glob.glob(R+'th_ref_*.png'))
# 96px reais sobre claro e escuro
for name,bg in (('light',(225,232,240)),('dark',(28,32,42))):
    sheet(th+rt, R+f'sheet_th_{name}.png', 96, 8, bg)
sheet(sorted(glob.glob(R+'ref_*.png')), R+'sheet_ref.png', 360, 4)
print(len(p), len(th), len(rt))
