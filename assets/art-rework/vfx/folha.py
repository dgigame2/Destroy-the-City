"""python vfx/folha.py [Qxx ...]  (python do sistema, com PIL): cola os quadros em previews/vfx/Qxx_Nome.png.
Linhas: 3/4 em chao escuro, 3/4 em chao claro (como o jogador ve), topo com o contorno real (Q vai para a direita). Amarelo = zona ativa; vermelho = explosao final / fogo restante."""
import json, os, sys, tempfile
from PIL import Image, ImageDraw, ImageFont
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); src = os.path.join(tempfile.gettempdir(), "da_vfx_frames")
out = os.path.join(root, "previews", "vfx"); os.makedirs(out, exist_ok=True)
font, big = ImageFont.truetype("arial.ttf", 20), ImageFont.truetype("arialbd.ttf", 24)
for name in sorted(os.listdir(src)):
    if sys.argv[1:] and name[:3] not in sys.argv[1:]: continue
    m = json.load(open(os.path.join(src, name, "meta.json"), encoding="utf-8")); n = len(m["moments"])
    ims = {v: [Image.open(os.path.join(src, name, f"{v}{k}.png")).convert("RGB") for k in range(n)] for v in "acb"}
    w, ha, hb = ims["a"][0].width, ims["a"][0].height, ims["b"][0].height; cols = 4; hr = 30 + 2 * ha + hb; rows = -(-n // cols)
    s = Image.new("RGB", (w * cols, 40 + hr * rows), (38, 38, 38)); d = ImageDraw.Draw(s); c = m["cost"]
    d.text((10, 8), f"{name}   duracao {m['T']:.3g} s   pico {c['pico_tris']} tris / {c['pico_partes']} partes   Low {c['low_pico_tris']} / {c['low_pico_partes']}", font=big, fill="white")
    for k, (t, txt) in enumerate(m["moments"]):
        x, y = k % cols * w, 40 + k // cols * hr
        d.text((x + 10, y + 5), f"{t:.2f} s  {txt}", font=font, fill=(255, 220, 120)); s.paste(ims["a"][k], (x, y + 30)); s.paste(ims["c"][k], (x, y + 30 + ha)); s.paste(ims["b"][k], (x, y + 30 + 2 * ha))
        [d.line([(x, y + 30 + q * ha), (x + w, y + 30 + q * ha)], fill=(38, 38, 38), width=3) for q in (1, 2)]
        if x: d.line([(x, y), (x, y + hr)], fill=(38, 38, 38), width=3)
    s.save(os.path.join(out, name + ".png")); print(name, s.size)

tiles = [(n, Image.open(os.path.join(src, n, "g.png")).convert("RGB")) for n in sorted(os.listdir(src)) if os.path.exists(os.path.join(src, n, "g.png"))]
if len(tiles) == 14:  # Galaxy: mesma malha, paleta _Palette_Galaxy.png
    s = Image.new("RGB", (640 * 4, 542 * 4), (38, 38, 38)); d = ImageDraw.Draw(s)
    for k, (n, im) in enumerate(tiles): s.paste(im, (k % 4 * 640, k // 4 * 542 + 28)); d.text((k % 4 * 640 + 8, k // 4 * 542 + 3), n + " (Galaxy)", font=font, fill="white")
    s.save(os.path.join(out, "_galaxy.png"))
