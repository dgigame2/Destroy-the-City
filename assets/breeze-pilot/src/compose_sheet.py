"""args: viewdir out.png [grass]   Lays the six views out like T01-CONCEPT."""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
d, out = sys.argv[1:3]
grass = len(sys.argv) > 3
bg = (92, 128, 72) if grass else (148, 148, 148)
im = Image.new('RGBA', (2000, 1125), bg + (255,))
dr = ImageDraw.Draw(im)
f = lambda s: ImageFont.truetype('arialbd.ttf', s)
dr.text((1000, 76), 'T01 BREEZE - BLENDER MODEL', font=f(46), fill='black', anchor='mm')
for n, cx, cy, lab in [('front', 387, 376, 'FRONT VIEW'), ('rear', 1000, 376, 'REAR VIEW'), ('left', 1620, 376, 'LEFT SIDE VIEW'),
                       ('right', 380, 858, 'RIGHT SIDE VIEW'), ('top', 1000, 858, 'TOP VIEW'), ('elev', 1620, 858, 'ELEVATED 3/4 VIEW')]:
    v = Image.open(f'{d}/{n}.png').resize((640, 480), Image.LANCZOS)
    if n != 'top':
        sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
        ry, y = (30, cy + 162) if n == 'elev' else (9, cy + 187)
        rx = 60 if n == 'elev' else 113
        ImageDraw.Draw(sh).ellipse((cx - rx, y - ry, cx + rx, y + ry), fill=(0, 0, 0, 70))
        im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(1)))
    im.alpha_composite(v, (cx - 320, cy - 240))
    dr = ImageDraw.Draw(im)
    dr.text((cx, cy + 223), lab, font=f(26), fill='black', anchor='mm')
im.convert('RGB').save(out)
