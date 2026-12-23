"""args: ref.png sheet.png out.png   Reference and model next to each other, same scale."""
import sys
from PIL import Image
r, s = (Image.open(p).convert('RGB') for p in sys.argv[1:3])
W, H = 440, 430
im = Image.new('RGB', (W * 4 + 10, H * 3 + 10), 'white')
for i, (cx, cy) in enumerate([(387, 376), (1000, 376), (1620, 376), (380, 858), (1000, 858), (1620, 858)]):
    b = (cx - W // 2, cy - 205, cx + W // 2, cy + 225)
    x, y = (i % 2) * (2 * W + 10), (i // 2) * (H + 5)
    im.paste(r.crop(b), (x, y))
    im.paste(s.crop(b), (x + W, y))
im.save(sys.argv[3])
