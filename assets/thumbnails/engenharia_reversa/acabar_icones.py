"""icones_thumbs/base/*.png -> icones_thumbs/<n>.png (1024): brilho, luz de borda e contorno; tornado e prédio sem linha."""
import json, sys
from PIL import Image, ImageDraw
from acabamento import acabar
for n in sys.argv[1:]:
    L = [acabar(k, "icones_thumbs/base", 4, 6, tuple(json.load(open(f"icones_thumbs/base/{k}.json")))) for k in (("rua_a", "rua_b") if n == "mesma_rua" else (n,))]
    im = L[0]
    if len(L) == 2:
        im = Image.new("RGB", (1024, 1024)); im.paste(L[0], (0, 0)); im.paste(L[1], (512, 0)); ImageDraw.Draw(im).rectangle((505, 0, 518, 1024), fill="#ffffff")
    im.save(f"icones_thumbs/{n}.png")
