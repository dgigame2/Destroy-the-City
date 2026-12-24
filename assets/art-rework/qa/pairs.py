import glob, os
from PIL import Image, ImageDraw
ids = [os.path.basename(p)[:-4] for p in sorted(glob.glob('previews/objects/O*.png'))][:16]
def fit(p, w, h):
    im = Image.open(p).convert('RGB'); im.thumbnail((w, h)); c = Image.new('RGB', (w, h), (40, 40, 40))
    c.paste(im, ((w-im.width)//2, (h-im.height)//2)); return c
for k in range(0, 16, 2):
    sheet = Image.new('RGB', (1960, 1320), 'black')
    for j, i in enumerate(ids[k:k+2]):
        sheet.paste(fit(f'refs/{i[:3]}-CONCEPT.jpg', 980, 655), (0, j*665))
        sheet.paste(fit(f'previews/objects/{i}.png', 970, 655), (990, j*665))
        ImageDraw.Draw(sheet).text((995, j*665+4), i, fill='yellow')
    sheet.save(f'qa/renders/pair_{k//2}.jpg', quality=90)
print(ids)
