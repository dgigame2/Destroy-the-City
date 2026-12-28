# Junta as fotos em paginas 1024 (malhas opacas) e paginas com recorte (PNG reto), e troca as UVs para a pagina.
# Uso: python assets/lod/juntar.py <pasta do gerar.py>
import sys, json, os, glob
from PIL import Image, ImageFilter
SRC = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__)); S, PAD = 1024, 5
D = {}
for f in sorted(glob.glob(f"{SRC}/*.json")):
    if not f.endswith("_orig.json"): e = json.load(open(f)); D[e["k"]] = e
def bleed(im, n):
    for _ in range(n):
        b = im.convert("RGBa").filter(ImageFilter.BoxBlur(1)).convert("RGBA"); b.putalpha(b.getchannel("A").point(lambda p: 255 if p else 0)); b.alpha_composite(im); im = b
    return im
def fill(im):  # a borda escorre ate cobrir a foto inteira: a malha pode passar um pouco do contorno
    n = 0
    while im.getchannel("A").getextrema()[0] == 0 and n < 200: im = bleed(im, 4); n += 1
    return im
def pack(items):  # prateleiras; um modelo nunca se divide entre paginas
    pages, x, y, tall = [[]], PAD, PAD, 0
    for group in sorted(items, key=lambda g: -max(i[1].height for i in g)):
        trial = [x, y, tall]; put = []
        def place():
            nonlocal trial, put
            put = []; cx, cy, ct = trial
            for key, im in group:
                if cx + im.width + PAD > S: cx, cy, ct = PAD, cy + ct + 2 * PAD, 0
                if cy + im.height + PAD > S: return False
                put.append((key, im, cx, cy)); cx += im.width + 2 * PAD; ct = max(ct, im.height)
            trial = [cx, cy, ct]; return True
        if not place(): pages.append([]); trial = [PAD, PAD, 0]; assert place(), group[0][0]
        x, y, tall = trial; pages[-1] += put
    return pages
mesh, card, cut = [], [], {}
for k, e in D.items():
    g = []
    for v in "FBRLT":
        im = Image.open(f"{SRC}/{k}_{v}.png").convert("RGBA"); im = im.resize((max(4, im.width // 2), max(4, im.height // 2)), Image.BOX); g.append(((k, v), im))
        if v in "FR": cut[(k, v)] = im
        g[-1] = ((k, v), fill(im))
    cols = sorted({tuple(f[1]) for l in e["lv"].values() for f in l["F"] if isinstance(f[1], list)})
    e["cols"] = cols
    if cols:
        sw = Image.new("RGBA", (6 * len(cols), 6))
        for i, c in enumerate(cols): sw.paste(tuple(c) + (255,), (6 * i, 0, 6 * i + 6, 6))
        g.append(((k, "S"), sw))
    mesh.append(g); card.append([((k, "F"), cut[(k, "F")]), ((k, "R"), cut[(k, "R")])])
at = {}
for kind, items in (("malha", mesh), ("placa", card)):
    for f in glob.glob(os.path.join(HERE, f"{kind}_*.png")): os.remove(f)
    for n, page in enumerate(pack(items)):
        im = Image.new("RGBA", (S, S))
        for key, i, x, y in page: im.alpha_composite(i, (x, y)); at[(kind,) + key] = (n, x, y, i.width, i.height)
        b = bleed(im, 6 if kind == "malha" else 4)
        bg = Image.new("RGBA", (S, S), (200, 205, 215, 255)); bg.alpha_composite(b)
        if kind == "placa": bg.putalpha(im.getchannel("A"))
        else: bg = bg.convert("RGB")
        bg.save(os.path.join(HERE, f"{kind}_{n}.png"), optimize=True)
    print(kind, n + 1, "paginas")
out = {}
for k, e in D.items():
    lo, hi = e["lo"], e["hi"]; z = [hi[i] - lo[i] for i in range(3)]
    def uv(v, p):
        n, x, y, w, h = at[("malha", k, v)]; t = [(p[i] - lo[i]) / z[i] for i in range(3)]
        a, b = {"F": (1 - t[0], t[2]), "B": (t[0], t[2]), "R": (t[1], t[2]), "L": (1 - t[1], t[2]), "T": (t[0], t[1])}[v]
        return [(x + min(max(a * w, .7), w - .7)) / S, 1 - (y + min(max((1 - b) * h, .7), h - .7)) / S]
    o = {"tri": {"src": e["src"]}, "page": at[("malha", k, "F")][0], "card": at[("placa", k, "F")][0], "lv": {}, "lo": lo, "hi": hi}
    for lv, l in e["lv"].items():
        U = []
        for idx, c in l["F"]:
            if isinstance(c, list):
                n, x, y, w, h = at[("malha", k, "S")]; i = e["cols"].index(tuple(c)); U.append([[(x + 6 * i + 3) / S, 1 - (y + 3) / S]] * len(idx))
            else: U.append([uv(c, l["V"][i]) for i in idx])
        o["lv"][lv] = {"V": l["V"], "F": [f[0] for f in l["F"]], "U": U}; o["tri"][lv] = l["tri"]
    for v, ax in (("F", 0), ("R", 1)):  # PNG reto: de frente (+Y) e de lado (+X)
        n, x, y, w, h = at[("placa", k, v)]; c = [(lo[i] + hi[i]) / 2 for i in range(3)]; V = []
        for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
            p = [c[0], c[1], lo[2] + b * z[2]]; p[ax] = lo[ax] + z[ax] * ((1 - a) if v == "F" else a); V.append(p)
        u0, u1, v0, v1 = x / S, (x + w) / S, 1 - (y + h) / S, 1 - y / S
        o["lv"]["Png" + v] = {"V": V, "F": [[0, 1, 2, 3]], "U": [[[u0, v0], [u1, v0], [u1, v1], [u0, v1]]]}
    out[k] = o
json.dump(out, open(f"{SRC}/../final.json", "w")); print(len(out), "modelos")
