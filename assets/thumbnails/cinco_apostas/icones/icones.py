"""blender -b --factory-startup -P icones/icones.py -- <icone> <saida.png> [lado] [amostras]"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from cenas import *


def pessoa(M, bracos=((0, 150, 14), (0, -150, -14))):
    bacon(M, bracos, None)
    img = bpy.data.images.load(str(AQUI / "icones/rosto2.png"), check_existing=True)
    for o in bpy.data.objects:
        if o.name.startswith("People_"):
            for m in o.data.materials:
                for n in m.node_tree.nodes:
                    if n.type == "TEX_IMAGE": n.image = img


def buraco():
    """Thumb do Black Hole: o buraco vira um alvo atrás do rosto; branco sobre preto lê em qualquer tamanho."""
    ceu("#200a63", "#ff4fa0", .25, ("#cdbcff", .7)); sol((40, -14, 28), 2.4)
    h = por("BlackHole", (0, 60, 57), esc=8.6, rot=(62, 12, 0), grupo="Hero")
    for m in h.data.materials:
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Specular IOR Level"].default_value = 0; b.inputs["Roughness"].default_value = 1
        if b.inputs["Base Color"].links:
            m.node_tree.links.new(b.inputs["Base Color"].links[0].from_socket, b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .35
    luz((-30, 10, 62), 30000, "#d06bff", 8); luz((30, 10, 40), 30000, "#ff5fd0", 8); luz((0, -100, 50), 30000, "#ffffff", 10)
    pessoa(corpo((0, -34, 15), (8, 0, 182), 14))
    por("Cottage", (-33, -10, 68), 15, (24, 34, 25), "Debris"); por("Bungalow", (36, -8, 60), 14, (-20, -30, 160), "Debris")
    cacos((0, 0, 50), (46, 10, 34), 24, ["#7a3cff", "#ff7ad9", "#2a1450"], (1.2, 3.4), 9)
    camera((0, -146, 34), (0, 0, 38), 55)


def briga():
    """Thumb do Clash: a pessoa no meio dos dois tornados."""
    ceu("#1a1466", "#b04be0", .3, ("#dcd6ff", .7)); sol((44, -10, 20), 2.6)
    cubo("Ground", (0, 200, -1), (1200, 700, 2), mat("grama5", "#2c9440"))
    por("fire", (-33, 24, 0), 70, (0, 8, 60), "Hero"); t = por("hurricane", (34, 26, 0), 68, (0, -8, 40), "Rival"); tingir(t, "#0a7f8f", "#a4fff0")
    estrela((0, 10, 72), 25, 13, "#ff8a00", 1.2, 5); estrela((0, 9, 72), 18, 13, "#ffe14a", 1.4, 2); estrela((0, 8, 72), 11, 13, "#ffffff", 1.8, 3)
    luz((-40, -30, 40), 60000, "#ff9a3c", 8); luz((42, -30, 40), 50000, "#5ffbe8", 8); luz((0, -100, 45), 30000, "#ffffff", 10)
    pessoa(corpo((0, -34, 13), (8, 0, 182), 15))
    camera((0, -146, 32), (0, 0, 36), 55)


def funil():
    """Cenário próprio do ícone: funil inteiro no quadrado, pessoa grande na boca, bairro em arco em volta."""
    ceu("#ff2f86", "#ffb878", .78); sol((50, -16, 34), 3.6, "#ffe6c0")
    cubo("Ground", (0, 0, -1), (3000, 3000, 2), mat("grama6", "#43b03c"))
    # rua reta que leva o olho até o pé do funil
    cubo("Rua", (0, 0, .1), (30, 3000, .4), mat("rua4", "#7d7f8c"))
    for x in (-16.5, 16.5): cubo("Calcada", (x, 0, .3), (3, 3000, .9), mat("calc4", "#e9e4da"))
    for k in range(-6, 40): cubo("Faixa", (0, k * 22, .35), (1.6, 10, .2), mat("faixa4", "#ffffff"))
    # buraco rachado no asfalto
    r = random.Random(7)
    for i in range(22):
        a = math.tau * i / 22; d = r.uniform(13, 17); h = r.uniform(3, 7)
        cubo("Debris_Asfalto", (d * math.cos(a), d * math.sin(a), h * .3), (h, h * .8, h * .5), mat("asf%d" % (i % 2), ("#5f616e", "#8b5a3c")[i % 2]), [r.uniform(-40, 40) for _ in range(3)])
    t = por("hurricane", (0, 0, 0), 62, (0, 0, 60), "Hero"); tingir(t, "#0b49b5", "#8fe0ff")
    t.matrix_world = Matrix.Diagonal((1.08, 1.08, .76, 1)) @ t.matrix_world  # atarracado: cabe inteiro e deixa a pessoa maior
    luz((0, -4, 40), 26000, "#dff6ff", 6); luz((16, -90, 74), 60000, "#ffffff", 10)
    pessoa(corpo((-1, -2, 45), (14, 0, 186), 14.6))
    me = bpy.data.meshes.new("Fundo"); me.from_pydata([(21 * math.cos(math.tau * i / 24), 21 * math.sin(math.tau * i / 24), 34) for i in range(24)], [], [tuple(range(24))])
    me.materials.append(mat("fundo_funil", "#0a2f86")); objeto("Hero_Fundo", me)  # tampa o vão atrás do corpo
    # bairro: duas fileiras que abrem para os lados, menores ao longe
    casas = ["Cottage", "Bungalow", "Cottage", "Bakery"]  # telhado quente perto: o azul fica só no funil
    for lado in (-1, 1):
        for k in range(5):
            por(casas[(k + (lado > 0)) % 2], (lado * (47 + k * 5), 6 + k * 46, 0), rot=(0, 0, 180 + lado * 62), esc=1.5)
    por("Cottage", (-37, -18, 66), 17, (22, 34, 20), "Debris"); por("Bungalow", (37, -16, 60), 16, (-18, -30, 165), "Debris")
    cacos((0, -14, 26), (34, 8, 16), 14, ["#ff9a1f", "#e3262d", "#fff4e0", "#8b5a3c"], (1, 2.8), 5)
    arco((0, 0, 0), 41, 38, 19, 27, -165, -30, .45, "#e6f8ff"); arco((0, 0, 0), 22, 28, 8, 13, 170, 330, .4, "#e6f8ff")
    # árvores de bloco e cidade no horizonte
    for lado in (-1, 1):
        for k in range(6):
            x, y = lado * (74 + k * 8), 20 + k * 46; h = r.uniform(5, 7)
            cubo("Tronco", (x, y, h / 2), (2.4, 2.4, h), mat("tronco", "#8a5a34"))
            cubo("Copa", (x, y, h + 3), (10, 10, 8), mat("copa", "#1f8f3a")); cubo("Copa2", (x, y, h + 9), (7, 7, 5), mat("copa2", "#2fae48"))
    for i, (n, x, h) in enumerate([("ClockTower", -118, 62), ("Skyscraper", -160, 84), ("Office", 112, 52), ("Skyscraper", 158, 88)]):
        por(n, (x, 330 + (i % 2) * 30, 0), h, (0, 0, 15 - i * 8), "Skyline")
    # névoa pela distância da câmera em todo material: o fundo perde contraste, o céu fica intacto
    for m in list(bpy.data.materials):
        if not m.node_tree: continue
        n, l = m.node_tree.nodes, m.node_tree.links
        o = next((x for x in n if x.type == "OUTPUT_MATERIAL"), None)
        if not o or not o.inputs[0].links: continue
        velho = o.inputs[0].links[0].from_socket
        cd, mr, mx, em = [n.new(k) for k in ("ShaderNodeCameraData", "ShaderNodeMapRange", "ShaderNodeMixShader", "ShaderNodeEmission")]
        mr.inputs[1].default_value, mr.inputs[2].default_value, mr.inputs[4].default_value = 165, 520, .88
        em.inputs[0].default_value = srgb("#ffb878")
        l.new(cd.outputs["View Z Depth"], mr.inputs[0]); l.new(mr.outputs[0], mx.inputs[0]); l.new(velho, mx.inputs[1]); l.new(em.outputs[0], mx.inputs[2]); l.new(mx.outputs[0], o.inputs[0])
    camera((0, -130, 58), (0, 0, 38.5), 47)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    reset(); globals()[a[0]]()
    render(Path(a[1]).resolve(), int(a[2]) if len(a) > 2 else 512, int(a[3]) if len(a) > 3 else 16, True)
    if a[0] == "funil":  # cena editável, com texturas embutidas
        bpy.ops.file.pack_all(); bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(AQUI / "icones/cenario_funil.blend"), check_existing=False)
