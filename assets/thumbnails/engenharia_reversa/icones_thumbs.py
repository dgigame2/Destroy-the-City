"""Um ícone quadrado para cada thumb pronta (o do funil é o ícone atual). Cena própria, não recorte.
blender -b --factory-startup -P icones_thumbs.py -- <saida/> <lado> <amostras> <cena> [cena...]"""
import json, sys
from pathlib import Path
R0 = Path(__file__).resolve().parent
sys.path.insert(0, str(R0)); sys.path.insert(0, str(R0.parent / "cinco_apostas"))
from cenas_ref import *
ROT = lambda *a: Euler([math.radians(v) for v in a]).to_matrix().to_4x4()
SEM = {"hurricane", "void", "magma", "fire", "breeze", "dust", "Base", "Topo", "BlackHole", "GlassTower"}  # sem linha: ela treme


def azul(x, y, h, rot=(0, 0, 60)): tingir(por("hurricane", (x, y, 0), h, rot, "Hero"), "#0b49b5", "#8fe0ff")


def pessoa(loc, rot, esc, bracos=((0, 150, 14), (0, -150, -14)), pernas=((0, 0, 0), (0, 0, 0))):
    bacon(corpo(loc, rot, esc), bracos, pernas); img = bpy.data.images.load(str(AQUI / "icones/rosto2.png"), check_existing=True)
    for o in list(bpy.data.objects):
        if o.name.startswith("People_"):
            o.name = "Hero_Pessoa"
            for m in o.data.materials:
                for n in m.node_tree.nodes:
                    if n.type == "TEX_IMAGE": n.image = img


def quadro(lente=60, alt=13, alvo=20.5, rolar=0): camera((0, -84, alt), (0, 0, alvo), lente, rolar); luz((0, -70, 40), 20000, "#ffffff", 8)


def torre():
    dia(); chao(); bairro(100, 3, 44, 1.6); azul(-8, 8, 35); luz((-8, -10, 34), 8000, "#7fe6ff", 5)
    d = lib("ClockTower")[1]; e = 31 / d[2]; w, t = fatiar("ClockTower", d[2] * .42)
    objeto("Hero_Base", w).matrix_world = Matrix.Translation((14.5, -8, 0)) @ ROT(0, 0, 14) @ Matrix.Scale(e * 1.05, 4)
    objeto("Hero_Relogio", t).matrix_world = Matrix.Translation((14.5, -12, 6)) @ ROT(4, -24, 14) @ Matrix.Scale(e * 1.12, 4)
    cacos((14, -12, 15), (5, 3, 2.5), 24, ["#e3262d", "#fff4e0"], (.9, 2.2), 8); quadro()


def mesma_rua(lado):
    dia(); chao(); rua(-300, 20); bairro(70, 3, 26, 1.3)
    if lado == 1:
        vento_branco(por("breeze", (4, -12, 0), 11, (0, 0, 20), "Hero")); por("Cottage", (-6, 14, 0), 20, (0, 0, 205))
    else:
        acender(por("magma", (0, 14, 0), 36, (0, 0, 20), "Hero"), 1.6); luz((0, -4, 24), 12000, "#ff8a2a", 5)
        por("Cottage", (3.6, -26, 1.5), 9, (14, 24, 190), "Hero"); cacos((0, 0, 1), (8, 5, 2), 30, ["#6d4630", "#5f616e"], (.8, 2.4), 5)
    quadro()


def rua_a(): mesma_rua(1)
def rua_b(): mesma_rua(2)


def caminho():
    dia(); chao(); bairro(110, 4, 54, 1.5)
    acender(por("magma", (7, 34, 0), 55, (0, 0, 10), "Hero"), 1.6); luz((7, 6, 34), 14000, "#ff8a2a", 5)
    azul(0, -8, 18); vento_branco(por("breeze", (-13, -20, 0), 12, (0, 0, 20), "Hero")); quadro(58, 14, 21)


def engole():
    dia(); chao(); rua(-300, 24); bairro(100, 3, 46, 1.5)
    por("fire", (0, 14, 0), 37, (0, 0, 40), "Hero"); luz((0, -14, 28), 9000, "#ffb04a", 5)
    por("Cow", (-8.4, -28, 6.5), 8.6, (14, 24, 205), "Hero"); por("Cottage", (9.6, -20, 16), 10.5, (-14, -24, 165), "Hero")
    cacos((0, 6, 1), (8, 6, 2), 34, ["#6d4630", "#5f616e"], (.8, 2.6), 5); quadro()


def arremesso():
    dia(); chao(); rua(-60, 24); bairro(70, 3, 44, 1.5)
    por("void", (-9, 34, 0), 48, (0, 0, 30), "Hero"); luz((-6, 10, 30), 14000, "#d86bff", 6)
    w, t = fatiar("Cottage", 7.6)
    objeto("Hero_Casa", w).matrix_world = Matrix.Translation((4.4, -36, 4)) @ ROT(-20, -18, 168) @ Matrix.Scale(1.22, 4)
    objeto("Hero_Telhado", t).matrix_world = Matrix.Translation((7, -33, 7.5)) @ ROT(-26, -38, 160) @ Matrix.Scale(1.15, 4)
    cacos((5, -34, 15), (7, 5, 3), 18, ["#fff4e0", "#e3262d", "#6d4630"], (.4, 1.3), 9); quadro(56, 11, 19.5, -5)


def casa_partida():
    ceu("#ff5a1f", "#ffd36b", .5); sol((50, -16, 34), 3.6, "#ffe6c0"); chao("#5fae34"); bairro(100, 3, 44, 1.5)
    azul(-7.5, 12, 36); w, t = fatiar("Cottage", 7.6)
    objeto("Hero_Casa", w).matrix_world = Matrix.Translation((8, -20, 3)) @ ROT(-8, 14, 168) @ Matrix.Scale(1.25, 4)
    objeto("Hero_Telhado", t).matrix_world = Matrix.Translation((5.5, -20, 13.5)) @ ROT(-6, -26, 164) @ Matrix.Scale(1.25, 4)
    cacos((8.5, -20, 17), (7, 3, 2.5), 26, ["#fff4e0", "#e3262d", "#8b5a3c"], (.6, 1.8), 6); quadro()


def you():
    dia(); chao(); rua(-300, 24); por("void", (0, 24, 0), 45, (0, 0, 30), "Hero"); luz((0, -4, 30), 14000, "#d86bff", 6)
    por("Hotel", (-34, 60, 0), 46, (0, 0, 10)); por("GlassTower", (24, 10, 3), 40, (4, -22, 14), "Hero")
    cacos((20, -4, 20), (6, 5, 14), 18, ["#36c6e8", "#f4f7fa", "#ffc928"], (.9, 2.4), 4)
    pessoa((0, -44, 8.6), (6, 0, 182), 3.4, pernas=((34, 0, 0), (-28, 0, 0))); quadro()


def lvl999():
    dia(); chao(); bairro(90, 3, 50, 1.5); acender(por("magma", (5, 26, 0), 47, (0, 0, 20), "Hero"), 1.6); luz((5, 0, 28), 14000, "#ff8a2a", 5)
    pessoa((7.6, -40, 6.9), (6, 0, 186), 2.75, pernas=((34, 0, 0), (-28, 0, 0)))
    vento_branco(por("breeze", (-10.5, -30, 0), 14, (0, 0, 20), "Hero")); quadro()


def buraco():
    ceu("#1c0b5e", "#ff4fa0", .3, ("#cdbcff", .7)); sol((40, -14, 28), 2.6); chao("#2f8f46"); rua(-300, 24)
    h = por("BlackHole", (0, 40, 30), esc=4.4, rot=(66, 10, 0), grupo="Hero")
    for m in h.data.materials:
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Specular IOR Level"].default_value = 0
        if b.inputs["Base Color"].links: m.node_tree.links.new(b.inputs["Base Color"].links[0].from_socket, b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .4
    luz((-16, 10, 34), 9000, "#d06bff", 6); luz((16, 6, 24), 9000, "#ff5fd0", 6)
    por("Cottage", (-15, -10, 30), 9, (24, 34, 25), "Hero"); por("Bungalow", (16, -8, 27), 8.5, (-20, -30, 160), "Hero")
    cacos((0, 0, 24), (22, 8, 16), 20, ["#7a3cff", "#ff7ad9", "#2a1450"], (.6, 1.8), 9)
    pessoa((0, -40, 9.5), (-12, 20, 184), 3.5, pernas=((20, 0, -16), (-16, 0, 20))); quadro()


def batalha():
    ceu("#1a1466", "#b04be0", .3, ("#dcd6ff", .7)); sol((44, -10, 20), 2.8); chao("#2c9440"); rua(-300, 20)
    por("fire", (-12, 12, 0), 31, (0, 8, 60), "Hero"); t = por("hurricane", (12.5, 14, 0), 30, (0, -8, 40), "Hero"); tingir(t, "#0a7f8f", "#a4fff0")
    estrela((0, -10, 27), 11, 13, "#ff8a00", 1.2, 5); estrela((0, -10.5, 27), 8, 13, "#ffe14a", 1.4, 2); estrela((0, -11, 27), 4.8, 13, "#ffffff", 1.8, 3)
    luz((-14, -16, 18), 12000, "#ff9a3c", 6); luz((14, -16, 18), 12000, "#5ffbe8", 6)
    for x, n in ((-30, "Hotel"), (30, "Hotel")): por(n, (x, 90, 0), 38, (0, 0, x))
    cacos((0, -8, 14), (18, 6, 8), 20, ["#ffc928", "#a4fff0", "#ff7a1f"], (.5, 1.5), 7); cacos((0, 8, 1), (18, 5, 1.6), 30, ["#6d4630", "#5f616e"], (.7, 2), 5); quadro(60, 13, 19.5)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; pasta, lado, am = Path(a[0]).resolve(), int(a[1]), int(a[2])
    for c in a[3:]:
        reset(); globals()[c](); meia = c in ("rua_a", "rua_b")
        go = lambda p, n, cru=False: render(p, lado, n, quadrado=True, meia=meia, cru=cru)
        go(pasta / f"{c}.png", am); n = ids(pasta / f"{c}_id.png", lambda p: go(p, 1, True))
        (pasta / f"{c}.json").write_text(json.dumps([i - 1 for k, i in n.items() if k in SEM]))
