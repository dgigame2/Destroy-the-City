"""base/ -> para_flow/ (acabada, sem texto) e final/ (com texto). Se flow/<nome>.png existir (volta do Google Flow), ele vira a arte do final."""
import os
from PIL import Image, ImageDraw, ImageFont
from acabamento import acabar
F = "../../../tools/video/out/Montserrat-Black.ttf"
def palavra(q, w, x, y, tam): ImageDraw.Draw(q).text((x, y), w, font=ImageFont.truetype(F, tam), anchor="mm", fill="#fff", stroke_width=tam // 8, stroke_fill="#14101c")
A = {f"{i}_{n}": acabar(n) for i, n in ((1, "torre"), (3, "engole"), (4, "arremesso"), (5, "caminho"))}
d = Image.new("RGB", (1920, 1080)); d.paste(acabar("nivel1"), (0, 0)); d.paste(acabar("nivel24"), (960, 0)); ImageDraw.Draw(d).rectangle((952, 0, 967, 1080), fill="#fff"); A["2_mesma_rua"] = d
T = {n: Image.new("RGBA", (1920, 1080)) for n in ("2_mesma_rua", "5_caminho")}
palavra(T["2_mesma_rua"], "LVL 1", 480, 130, 170); palavra(T["2_mesma_rua"], "LVL 24", 1440, 130, 170)
palavra(T["5_caminho"], "YOU", 215, 520, 140); q = ImageDraw.Draw(T["5_caminho"]); q.polygon([(120, 618), (220, 618), (170, 690)], fill="#fff", outline="#14101c", width=10)
for n, c in T.items(): c.save(f"final/{n}_so_texto.png")
for n, im in A.items():
    im.save(f"para_flow/{n}.png"); v = f"flow/{n}.png"
    if os.path.exists(v): im = Image.open(v).convert("RGB").resize((1920, 1080), Image.LANCZOS)
    if n in T: im = Image.alpha_composite(im.convert("RGBA"), T[n]).convert("RGB")
    im.save(f"final/{n}.jpg", quality=93, subsampling=0)
ns = sorted(A); W = Image.new("RGB", (5 * 400, 700), "#15171c")
for i, n in enumerate(ns):
    for y, g in ((0, f"refs/ref{i+1}.png"), (350, f"final/{n}.jpg")):
        im = Image.open(g).convert("RGB"); p = im.resize((176, 99), Image.LANCZOS); W.paste(im.resize((390, 219), Image.LANCZOS), (i * 400, y)); W.paste(p, (i * 400, y + 228)); W.paste(p.convert("L").convert("RGB"), (i * 400 + 190, y + 228))
W.save("rascunho/_ref_x_nosso.png")
