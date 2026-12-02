# Arranha-céu (Skyscraper): torre corporativa branca com vidro azul-petróleo; gera Skyscraper.glb, uma mesh por papel de cor.
# Rodar: blender --background --factory-startup --python assets/blender/build_skyscraper.py -- <pasta de saída> [export] [vistas]
# Mesmas medidas do template em blocos (Templates.luau): 42 x 42 de base, 183 de altura, frente para -Y.
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import kit as k
from kit import box

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [os.environ.get("TEMP", ".")]
OUT = ARGS[0]
k.setup({
    "Garage": (214, 218, 228), "Trim": (250, 250, 252), "OfficeGlass": (14, 138, 150), "OfficeGlassLight": (40, 206, 212),
    "Glass": (150, 220, 255), "Light": (255, 236, 160), "Leaves": (84, 200, 40),
})
glass = k.mats["OfficeGlass"].node_tree.nodes["Principled BSDF"]
glass.inputs["Roughness"].default_value = .12
lamp = k.mats["Light"].node_tree.nodes["Principled BSDF"]
lamp.inputs["Emission Color"].default_value = (1, .85, .55, 1)
lamp.inputs["Emission Strength"].default_value = 2.0


# bloco colado numa fachada. face 0 = frente (-Y), 1 = +X, 2 = +Y, 3 = -X.
# u = posição ao longo dela, n = distância do centro até a face de fora do bloco, wu = largura, th = espessura
def on_face(role, face, u, wu, z, h, n, th, **kw):
    c = n - th / 2
    if face == 0:
        return box(role, u, -c, z, wu, th, h, **kw)
    if face == 1:
        return box(role, c, u, z, th, wu, h, **kw)
    if face == 2:
        return box(role, -u, c, z, wu, th, h, **kw)
    return box(role, -c, -u, z, th, wu, h, **kw)


k.begin()
box("Garage", 0, 0, 0, 42, 42, 2, bevel=.15, seg=2)  # calçada

FLOOR = 4.4
TIERS = ((34, 2, 70, 38), (28, 74, 34, 32), (22, 110, 28, 26), (16, 140, 20, 20))  # largura, base, altura, laje
for t, (w, z0, h, slab) in enumerate(TIERS):
    half = w / 2
    floors = max(int(h // FLOOR), 1)
    fh = h / floors
    # vidro recuado dentro da moldura
    box("OfficeGlass", 0, 0, z0, w - 1.0, w - 1.0, h, bevel=0)
    # lajes dos andares (saem 0.3 do prédio) e meia-linha fina no meio de cada andar
    for i in range(floors + 1):
        box("Trim", 0, 0, z0 + i * fh - .3, w + .6, w + .6, .6, bevel=.05)
    for i in range(floors):
        box("Trim", 0, 0, z0 + (i + .5) * fh - .1, w + .2, w + .2, .2, bevel=0)
    # colunas dos cantos
    for sx in (1, -1):
        for sy in (1, -1):
            box("Trim", sx * (half - .5), sy * (half - .5), z0, 1.5, 1.5, h, bevel=.08)
    # divisórias grossas (2 por fachada) e finas (uma no meio de cada vão)
    bay = (w - 2 * 1.5) / 3
    for face in range(4):
        for u in (-w / 6, w / 6):
            on_face("Trim", face, u, .9, z0, h, half + .45, .9, bevel=0)
        for i in range(3):
            on_face("Trim", face, -w / 3 + i * w / 3, .22, z0, h, half + .25, .5, bevel=0)
        # painel claro no último andar do vão da direita
        on_face("OfficeGlassLight", face, w / 3, bay - .6, z0 + h - fh + .3, fh - .6, half - .35, .3, bevel=0)
    if t < 3:
        # laje do recuo e guarda-corpo de vidro com postes
        box("Trim", 0, 0, z0 + h, slab, slab, 2, bevel=.12)
        e = slab / 2 - .2
        zt = z0 + h + 2
        for face in range(4):
            on_face("Glass", face, 0, slab - 1.4, zt, 1.4, e + .2, .4, bevel=0)
            for u in (-slab / 2 + .5, 0, slab / 2 - .5):
                on_face("Trim", face, u, .8, zt, 1.8, e + .4, .8, bevel=.04)
    else:
        # coroa: dois capitéis e o feixe de luz
        box("Trim", 0, 0, z0 + h, slab, slab, 1.6, bevel=.12, seg=2)
        box("Trim", 0, 0, z0 + h + 1.6, 12, 12, 1.2, bevel=.1)
        box("Light", 0, 0, z0 + h + 2.8, 1.4, 1.4, 20.4, bevel=.1)

# ---- entrada (frente, -Y)
box("Garage", 0, -18.4, 2, 12, 2, .8, bevel=.06)  # degrau
for x in (-2.375, 2.375):
    box("OfficeGlassLight", x, -17.0, 2, 4.25, .4, 6.4, bevel=0)  # porta de vidro
box("Trim", 0, -17.0, 2, .5, .4, 6.4, bevel=0)
box("Trim", 0, -17.1, 8.4, 9.6, .5, .4, bevel=0)  # verga
for x in (-4.9, 4.9):
    box("Trim", x, -17.0, 2, .6, .5, 6.8, bevel=0)
box("Trim", 0, -19, 8.5, 10, 4, 1, bevel=.1, seg=2)  # marquise
for x in (-3, 0, 3):
    box("Light", x, -19, 8.1, 1, 1, .4, bevel=.05)
for x in (-10, 10):
    box("Garage", x, -19.5, 2, 3, 3, 1.6, bevel=.1)
    box("Leaves", x, -19.5, 3.6, 2.2, 2.2, 1.6, bevel=.35, seg=2)

meshes = k.finish("Skyscraper")
if "export" in ARGS:
    k.export(meshes, os.path.join(HERE, "Skyscraper.glb"))

k.stage((90, 226, 60), (800, 1200))
which = [a for a in ARGS[1:] if a != "export"] or ["frente"]
VIEWS = {"frente": ((120, -250, 120), (0, 0, 88)), "lado": ((260, -90, 110), (0, 0, 88)), "perto": ((40, -70, 22), (0, -10, 12))}
for w in which:
    k.shot(OUT + f"/skyscraper_{w}.png", *VIEWS[w])
