# Folhas de contato so com o que o revisor aprovou. Uso: python previews/aprovados/montar.py
import glob, os
from PIL import Image, ImageDraw
def folha(files, out, cols, w):
    ims = []
    for f in files:
        im = Image.open(f).convert("RGB"); im = im.resize((w, round(im.height * w / im.width)))
        ImageDraw.Draw(im).text((6, 4), os.path.basename(f)[:-4], fill=(255, 255, 255))
        ims.append(im)
    h = max(i.height for i in ims); rows = (len(ims) + cols - 1) // cols
    s = Image.new("RGB", (cols * w, rows * h), (40, 40, 40))
    for n, i in enumerate(ims): s.paste(i, ((n % cols) * w, (n // cols) * h))
    s.save(out); print(out, len(ims), s.size)
def pick(folder, ids): return [sorted(glob.glob(f"previews/{folder}/{i}_*.png"))[0] for i in ids]
folha(pick("tornados", [f"T{n:02}" for n in (1,2,3,4,5,6,8,10,11,12,13,14)] + ["G01","G02","G03","G10"]), "previews/aprovados/tornados_skins.png", 4, 480)
folha(pick("vfx", ["Q01","Q02","Q03","Q08","Q10","Q13"]), "previews/aprovados/vfx.png", 2, 1100)
