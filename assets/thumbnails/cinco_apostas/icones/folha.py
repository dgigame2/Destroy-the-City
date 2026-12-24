"""Prova: 512, 150 px, 64 px, cinza e desfocado; inclui o ícone atual."""
import sys
from PIL import Image, ImageFilter
fs = sys.argv[2:]; W = Image.new("RGB", (len(fs) * 400, 740), "#15171c")
for i, f in enumerate(fs):
    im = Image.open(f).convert("RGB"); x = i * 400; p = im.resize((150, 150), Image.LANCZOS)
    W.paste(im.resize((390, 390), Image.LANCZOS), (x, 0)); W.paste(p, (x, 400)); W.paste(p.convert("L").convert("RGB"), (x + 160, 400))
    W.paste(p.filter(ImageFilter.GaussianBlur(5)), (x, 560)); W.paste(im.resize((64, 64), Image.LANCZOS), (x + 160, 560)); W.paste(im.resize((64, 64), Image.LANCZOS).convert("L").convert("RGB"), (x + 235, 560))
W.save(sys.argv[1])
