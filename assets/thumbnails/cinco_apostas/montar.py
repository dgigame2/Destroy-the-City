import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
src, dst = Path(sys.argv[1]), Path(sys.argv[2])
N = ["1 FIRST BITE", "2 GROW", "3 CLEAR THE BLOCK", "4 SWALLOW", "5 CLASH"]
f = ImageFont.truetype("../../../tools/video/out/Montserrat-Black.ttf", 30)
for v, n in enumerate(N):
    ims = [Image.open(src / f"v{v}_c{c}_g{g}.png").convert("RGB") for g in (0, 1) for c in (1, 0)]
    w, h = ims[0].size; W = Image.new("RGB", (w * 4, h + 60), "#15171c"); d = ImageDraw.Draw(W)
    for i, (im, t) in enumerate(zip(ims, ["ATUAL", n, "ATUAL (cinza)", n + " (cinza)"])):
        W.paste(im, (i * w, 60)); d.text((i * w + w // 2, 30), t, fill="#fff", font=f, anchor="mm")
    W.resize((W.width // 2, W.height // 2), Image.LANCZOS).save(dst / f"celular_{v+1}.png")
