"""blender -b --factory-startup -P cenas_ref.py -- <cena> <saida.png> [largura] [amostras]   (gera também <saida>_mask.png)"""
import sys
from pathlib import Path
RAIZ = Path(__file__).resolve().parent
sys.path.insert(0, str(RAIZ.parent / "cinco_apostas"))
from cenas import *


def dia(): ceu("#0866f0", "#8fdcff", .45); sol((48, -10, 32), 3.6)


def nuvem(x, y, z, t, seed=1):
    r = random.Random(seed)
    for i in range(6):
        d = t * (.5 + .5 * math.sin(math.pi * (i + .7) / 6.4)) * r.uniform(.85, 1.1)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=d, location=(x + (i - 2.5) * t * .62, y, z + d * .55))
        o = bpy.context.object; o.name = "Nuvem"; bpy.ops.object.shade_smooth(); o.data.materials.append(mat("nuvem", "#ffffff", .35))


def bairro(y0=30, n=6, abre=34, esc=1.4, passo=36):
    for lado in (-1, 1):
        for k in range(n): por(("Cottage", "Bungalow")[(k + (lado > 0)) % 2], (lado * (abre + k * 7), y0 + k * passo, 0), rot=(0, 0, 180 + lado * 60), esc=esc)


def chao(cor="#4cc23a"): cubo("Ground", (0, 0, -1), (6000, 6000, 2), mat("chao" + cor, cor)).visible_diffuse = False  # sem rebater verde na pele


def eixo(nome, base, boca, grupo="Hero", giro=0, fino=1):
    """Tornado deitado: do pé (base) até a boca."""
    me, d = lib(nome); v = Vector(boca) - Vector(base); o = objeto(f"{grupo}_{nome}", me)
    o.matrix_world = Matrix.Translation(base) @ v.to_track_quat("Z", "X").to_matrix().to_4x4() @ Matrix.Rotation(math.radians(giro), 4, "Z") @ Matrix.Diagonal((fino, fino, 1, 1)) @ Matrix.Scale(v.length / d[2], 4)
    return o


def rua(y0=-200, larg=22):
    cubo("Rua", (0, 1500 + y0, .1), (larg, 3000, .4), mat("rua4", "#7d7f8c"))
    for x in (-1, 1): cubo("Calcada", (x * (larg / 2 + 1.4), 1500 + y0, .3), (2.8, 3000, .9), mat("calc4", "#e9e4da"))
    for k in range(40): cubo("Faixa", (0, y0 + k * 18, .35), (1.4, 8, .2), mat("faixa4", "#ffffff"))


def torrao(centro, raio, n=26, seed=3, nome="Hero_Torrao"):
    """Terra e asfalto presos ao que foi arrancado."""
    cacos(centro, (raio, raio, raio * .45), n, ["#6d4630", "#8b5a3c", "#5f616e"], (raio * .25, raio * .6), seed, nome)


def _palco():
    dia(); chao(); nuvem(150, 330, 128, 20, 5); bairro(110, 3, 74, 1.6)
    tingir(por("hurricane", (-19, 6, 0), 47, (0, 6, 60), "Hero"), "#0b49b5", "#8fe0ff"); luz((-4, -50, 40), 20000, "#ffffff", 8)


def torre():
    """Ref 1, lógica: ação a um segundo de acabar. O tornado inteiro quebra a torre ao meio e já vai engolir o topo."""
    dia(); chao(); nuvem(150, 330, 128, 20, 5); bairro(110, 3, 74, 1.6)
    tingir(por("hurricane", (-19, 6, 0), 47, (0, 6, 60), "Hero"), "#0b49b5", "#8fe0ff"); luz((-4, -50, 40), 20000, "#ffffff", 8); luz((-19, -10, 40), 9000, "#7fe6ff", 5)
    me, d = lib("ClockTower"); e = 40 / d[2]; w, t = fatiar("ClockTower", d[2] * .45); R = lambda *a: Euler([math.radians(v) for v in a]).to_matrix().to_4x4()
    objeto("Hero_Base", w).matrix_world = Matrix.Translation((24, -2, 0)) @ R(0, 0, 14) @ Matrix.Scale(e, 4)
    objeto("Hero_Topo", t).matrix_world = Matrix.Translation((19.5, -4, 8.5)) @ R(4, -30, 14) @ Matrix.Scale(e, 4)
    tj = ["#e3262d", "#c41f27", "#fff4e0"]; cacos((24, -2, 18.4), (4.6, 4.2, 1), 34, tj, (1.4, 3), 3, "Hero_Base")  # quebra irregular nas duas metades
    cacos((11.6, -4, 23.6), (3.2, 3.6, 1.2), 20, tj, (1.2, 2.6), 9, "Hero_Topo")
    r = random.Random(7)
    for i in range(34):  # tijolos sugados em arco até a boca do tornado
        k = i / 33; x = 21 - 34 * k; z = 21 - 8 * math.sin(math.pi * k) + 7 * k; t2 = r.uniform(.7, 2) * (1 - .45 * k)
        cubo("Tijolo", (x + r.uniform(-1.6, 1.6), -9 - 3 * math.sin(math.pi * k) + r.uniform(-1.5, 1.5), z + r.uniform(-1.8, 1.8)), (t2 * 1.5, t2 * .8, t2 * .8), mat("caco" + tj[i % 3], tj[i % 3]), [r.uniform(0, 360) for _ in range(3)])
    camera((0, -84, 13), (0, 0, 22), 36)


def _rua_igual(): dia(); chao(); rua(); bairro(70, 5, 30, 1.2, 34); luz((-6, -60, 30), 16000, "#ffffff", 8); nuvem(-62, 330, 92, 15, 3); nuvem(66, 330, 70, 11, 6)


def acender(o, forca):
    """As faixas amarelas da textura viram lava acesa; o vermelho e a pedra ficam como no jogo."""
    o.data = o.data.copy()
    for i, m in enumerate(o.data.materials):
        m = m.copy(); o.data.materials[i] = m; n, l = m.node_tree.nodes, m.node_tree.links; b = next(x for x in n if x.type == "BSDF_PRINCIPLED"); c = b.inputs["Base Color"]
        if not c.links: continue
        sp, mr = n.new("ShaderNodeSeparateColor"), n.new("ShaderNodeMapRange"); mr.inputs[1].default_value, mr.inputs[2].default_value, mr.inputs[4].default_value = .1, .4, forca
        l.new(c.links[0].from_socket, sp.inputs[0]); l.new(sp.outputs[1], mr.inputs[0]); l.new(c.links[0].from_socket, b.inputs["Emission Color"]); l.new(mr.outputs[0], b.inputs["Emission Strength"])


def nivel1():
    """Ref 2, lógica: duas metades iguais e uma só diferença. Aqui: você no nível 1, menor que a casa."""
    _rua_igual(); vento_branco(por("breeze", (0, -10, 0), 13, (0, 0, 20), "Hero")); por("Cottage", (-15, 14, 0), 19, (0, 0, 205)); por("Doghouse", (8, -14, 4), 5.6, (14, 20, 200), "Hero")
    cacos((1, -12, 5), (8, 3, 4), 7, ["#39a845", "#fff4e0"], (.5, 1), 4); camera((0, -66, 13), (0, 0, 19), 48)


def nivel24():
    """A mesma rua e a mesma câmera: agora você não cabe no quadro."""
    _rua_igual(); t = por("magma", (3, 22, 0), 50, (0, 0, 20), "Hero"); acender(t, 1.6); torrao((1, 2, 0), 8, 18, 5, "Debris")
    por("Cottage", (-13, -12, 17), 13, (18, 32, 205), "Hero"); por("GlassTower", (14, 0, 4), 25, (10, 38, 20), "Hero")
    luz((2, 6, 26), 15000, "#ff8a2a", 5); luz((1, -5, 6), 5000, "#ff7a1a", 3)
    cacos((0, -8, 14), (18, 6, 12), 12, ["#e3262d", "#fff4e0", "#6d4630"], (.8, 2.2), 6)
    r = random.Random(4)
    for i in range(34): d = r.uniform(.12, .32); cubo("Brasa", (r.uniform(-19, 19), r.uniform(-20, 14), r.uniform(1, 40)), (d, d, d * 1.8), mat("brasa", "#ff8412", 4), (r.uniform(0, 90), r.uniform(0, 90), 0))
    camera((0, -66, 13), (0, 0, 19), 48)


def engole():
    """Ref 3, lógica: a graça está em quem não esperava. Você, em pé no meio, suga casa, vaca e casinha de cachorro."""
    dia(); chao(); rua(); bairro(120, 4, 60, 1.5); nuvem(-150, 330, 110, 20, 3); nuvem(150, 330, 80, 18, 6)
    por("fire", (0, 14, 0), 40, (0, 0, 40), "Hero"); luz((0, -16, 30), 9000, "#ffb04a", 5); luz((0, -60, 40), 16000, "#ffffff", 8)
    por("Cow", (-19, -14, 13), 10, (16, 34, 205), "Hero"); por("Cottage", (18, -10, 17), 15, (-16, -26, 165), "Hero"); por("Doghouse", (13, -24, 4), 6, (14, 24, 190), "Hero")
    por("Bungalow", (-27, 6, 28), 11, (24, 30, 200), "Hero"); torrao((18, -10, 15), 4, 14, 3); torrao((0, 10, 0), 9, 26, 5, "Debris")
    cacos((0, -10, 20), (28, 8, 16), 18, ["#6d4630", "#e3262d", "#fff4e0"], (.8, 2), 4); camera((0, -84, 13), (0, 0, 21), 36)


def arremesso():
    """Ref 4, lógica: algo atravessa a tela na direção de quem olha. Você jogou uma casa na câmera."""
    dia(); chao(); rua(-60); bairro(50, 5, 44, 1.5); nuvem(150, 330, 130, 24, 3)
    por("void", (-13, 34, 0), 62, (0, 0, 30), "Hero")
    w, t = fatiar("Cottage", 7.6); R = lambda *a: Euler([math.radians(v) for v in a]).to_matrix().to_4x4()
    objeto("Hero_Casa", w).matrix_world = Matrix.Translation((9.5, -38, 8)) @ R(-24, -20, 168) @ Matrix.Scale(1.4, 4); objeto("Hero_Telhado", t).matrix_world = Matrix.Translation((12, -34, 11.5)) @ R(-30, -40, 160) @ Matrix.Scale(1.3, 4)
    por("Bungalow", (-20, 4, 30), 12, (20, 30, 200), "Hero")
    cacos((8, -36, 14), (14, 8, 10), 20, ["#fff4e0", "#e3262d", "#6d4630"], (.5, 1.8), 9); cacos((-4, -54, 11), (9, 3, 6), 5, ["#6d4630", "#e3262d"], (.8, 1.3), 12)
    luz((4, -62, 20), 9000, "#ffffff", 6); camera((0, -66, 7), (0, 0, 21), 24, -7)


def caminho():
    """Ref 5, lógica: um quadro mostra a jornada inteira. Escada da esquerda para a direita, cada forma maior que a anterior."""
    dia(); chao(); nuvem(-128, 330, 172, 22, 3); nuvem(-52, 340, 118, 13, 6); bairro(120, 6, 60, 1.5)
    vento_branco(por("breeze", (-32.5, -8, 0), 12, (0, 0, 20), "Hero"))
    for n, x, y, h in (("dust", -20, -4, 16.5), ("hurricane", -5, 2, 23), ("void", 12, 16, 34)): por(n, (x, y, 0), h, (0, 0, 30), "Hero")
    tingir(bpy.data.objects["Hero_hurricane"], "#0b49b5", "#8fe0ff"); acender(por("magma", (41, 40, 0), 58, (0, 0, 10), "Hero"), 1.6)
    luz((-18, -66, 26), 20000, "#ffffff", 8); luz((44, 8, 34), 16000, "#ff8a2a", 5); luz((17, -8, 22), 6000, "#c77bff", 5)
    camera((0, -84, 9), (0, 0, 20.5), 36)


def icone_boca():
    """Ícone A: a casa entalada na boca do tornado, que aparece inteiro."""
    ceu("#ff2f86", "#ffb878", .5); sol((50, -16, 34), 3.6, "#ffe6c0"); chao(); bairro(70, 2, 50, 1.4)
    tingir(por("hurricane", (0, 0, 0), 33, (0, 0, 60), "Hero"), "#0b49b5", "#8fe0ff"); luz((0, -60, 44), 20000, "#ffffff", 8)
    por("Cottage", (0, -5, 28.5), 18, (-4, 17, 196), "Hero"); torrao((0, 0, 0), 9, 22, 5, "Debris"); cacos((0, -8, 32), (16, 5, 9), 10, ["#e3262d", "#fff4e0", "#8b5a3c"], (.9, 2), 5)
    camera((0, -84, 25), (0, 0, 21.5), 60)


def icone_mordida():
    """Ícone B: tornado de fogo em pé, arrancando a casa do chão."""
    dia(); chao(); rua(-300, 24); bairro(70, 3, 46, 1.4)
    por("fire", (-7, 6, 0), 42, (0, 7, 40), "Hero"); luz((0, -14, 28), 9000, "#ffb04a", 5); luz((0, -60, 34), 14000, "#ffffff", 8)
    por("Cottage", (11, -14, 8), 21, (-10, -24, 168), "Hero"); torrao((12, -14, 6), 5, 20, 3); torrao((-6, 2, 0), 8, 22, 5, "Debris")
    camera((0, -84, 12), (0, 0, 20.5), 64)


def icone_torre():
    """Ícone C: a torre quebrada ao meio, em quadro quadrado."""
    ceu("#ff2f86", "#ffb878", .55); sol((50, -16, 34), 3.6, "#ffe6c0"); chao(); bairro(90, 2, 50, 1.5)
    tingir(por("hurricane", (-8, 8, 0), 44, (0, 6, 60), "Hero"), "#0b49b5", "#8fe0ff"); luz((0, -60, 40), 20000, "#ffffff", 8)
    me, d = lib("ClockTower"); e = 36 / d[2]; w, t = fatiar("ClockTower", d[2] * .45); R = lambda *a: Euler([math.radians(v) for v in a]).to_matrix().to_4x4()
    objeto("Hero_Base", w).matrix_world = Matrix.Translation((14, -8, 0)) @ R(0, 0, 14) @ Matrix.Scale(e, 4)
    objeto("Hero_Topo", t).matrix_world = Matrix.Translation((14, -10, 5)) @ R(4, -24, 14) @ Matrix.Scale(e, 4)
    cacos((12, -10, 19), (6, 4, 4), 16, ["#e3262d", "#fff4e0"], (1, 2.4), 8); camera((0, -84, 14), (0, 0, 21), 58)


def icone_vaca():
    """Ícone D: a vaca rodando na frente do tornado."""
    dia(); chao(); rua(-300, 24); bairro(80, 3, 48, 1.4)
    tingir(por("hurricane", (-4, 10, 0), 43, (0, 5, 60), "Hero"), "#0b49b5", "#8fe0ff"); luz((0, -60, 36), 18000, "#ffffff", 8)
    por("Cow", (10, -20, 13), 11.5, (16, 26, 205), "Hero"); torrao((-4, 6, 0), 8, 22, 5, "Debris"); cacos((0, -10, 18), (16, 6, 12), 10, ["#39a845", "#8b5a3c"], (.8, 1.8), 6)
    camera((0, -84, 13), (0, 0, 21), 62)


def icone_arremesso():
    """Ícone E: o tornado roxo joga a casa na câmera."""
    dia(); chao(); rua(-60, 24); bairro(60, 5, 44, 1.4)
    por("void", (-8, 22, 0), 53, (0, 0, 30), "Hero"); por("Cottage", (8, -36, 5), 17, (-22, -20, 168), "Hero")
    luz((-6, 10, 30), 14000, "#d86bff", 6); luz((0, -76, 34), 14000, "#ffffff", 8); cacos((4, -16, 16), (12, 10, 9), 14, ["#8b5a3c", "#e3262d", "#fff4e0"], (.7, 1.7), 4)
    camera((0, -84, 11), (0, 0, 19.5), 56, 5)


def icone_evolucao():
    """Ícone F: você pequeno na frente, o que você vira atrás."""
    ceu("#0866f0", "#a6e6ff", .3); sol((48, -10, 32), 3.6); chao(); bairro(60, 5, 44, 1.4)
    por("magma", (5, 26, 0), 54, (0, 0, 20), "Hero"); luz((5, 6, 30), 16000, "#ff9a3c", 6); torrao((5, 18, 0), 9, 22, 5, "Debris")
    vento_branco(por("breeze", (-10, -20, 0), 15, (0, 0, 20), "Hero")); luz((-14, -70, 26), 12000, "#ffffff", 8)
    camera((0, -84, 12), (0, 0, 20.5), 58)


def ids(p, go):
    """Cinza = número do assunto (1 = mais longe da câmera), para contornar cada um separado e na ordem certa."""
    s = bpy.context.scene; cam = s.camera.matrix_world.translation; g = lambda o: o.name.split("_")[1].split(".")[0]; d = {}; bpy.context.view_layer.update()
    T = [o for o in s.objects if o.type in ("MESH", "CURVE")]
    for o in T:
        if o.name.startswith("Hero"): d[g(o)] = min(d.get(g(o), 1e9), (o.matrix_world.translation - cam).length)
    n = {k: i + 1 for i, k in enumerate(sorted(d, key=lambda k: -d[k]))}; ms = {}
    for o in T:
        i = n[g(o)] if o.name.startswith("Hero") else 0
        if i not in ms:
            m = ms[i] = bpy.data.materials.new(f"id{i}"); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); e, w = t.nodes.new("ShaderNodeEmission"), t.nodes.new("ShaderNodeOutputMaterial")
            e.inputs[0].default_value = (i * 12 / 255,) * 3 + (1,); t.links.new(e.outputs[0], w.inputs[0])
        o.data = o.data.copy(); o.data.materials.clear(); o.data.materials.append(ms[i])
        if o.type == "MESH": o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))
    w, s.world = s.world, None; go(p); s.world = w; return n


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; larg, am = int(a[2]) if len(a) > 2 else 768, int(a[3]) if len(a) > 3 else 16
    reset(); globals()[a[0]](); s = bpy.context.scene; sai = Path(a[1]).resolve(); meia = a[0] in ("nivel1", "nivel24")
    go = lambda p, n, cru=False: render(p, larg, n, quadrado=a[0].startswith("icone"), meia=meia, cru=cru)
    if am: go(sai, am)
    ids(sai.with_name(sai.stem + "_id.png"), lambda p: go(p, 1, True))
    if am and a[0].startswith("icone"):  # editar_icones.py ainda usa o recorte único
        for o in s.objects:
            if o.type in ("MESH", "CURVE") and not o.name.startswith("Hero"): o.is_holdout = True
        s.render.film_transparent = True; s.render.image_settings.color_mode = "RGBA"; go(sai.with_name(sai.stem + "_mask.png"), 4)
