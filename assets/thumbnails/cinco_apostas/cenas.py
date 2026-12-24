"""blender -b --factory-startup -P cenas.py -- <cena> <saida.png> [largura] [amostras]"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *

GRAMA, RUA, CALCADA, LOTE = "#3fae3a", "#8d8a86", "#e6e8ea", "#9aa0ab"


def tingir(o, escuro, claro):
    """Recolore por luminância (o jogo tinge as formas do mesmo jeito; ver 2a_evolve.mp4)."""
    o.data = o.data.copy()
    for i, m in enumerate(o.data.materials):
        m = m.copy(); o.data.materials[i] = m
        n, l = m.node_tree.nodes, m.node_tree.links
        b = next(x for x in n if x.type == "BSDF_PRINCIPLED")
        r = n.new("ShaderNodeValToRGB")
        r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = srgb(escuro), srgb(claro)
        r.color_ramp.elements[1].position = .32
        s = b.inputs["Base Color"]
        if s.links:
            l.new(s.links[0].from_socket, r.inputs[0])
            l.new(r.outputs[0], s)


def vento_branco(o):
    o.data = o.data.copy()
    m = bpy.data.materials.new("Breeze_branco"); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]; g = n.new("ShaderNodeNewGeometry"); sp = n.new("ShaderNodeSeparateXYZ"); r = n.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = srgb("#4db4f5"), srgb("#ffffff")
    r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = .25, .55
    mp = n.new("ShaderNodeMapRange"); mp.inputs[1].default_value = -1
    l.new(g.outputs["Normal"], sp.inputs[0]); l.new(sp.outputs[2], mp.inputs[0]); l.new(mp.outputs[0], r.inputs[0])
    l.new(r.outputs[0], b.inputs["Base Color"]); l.new(r.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .35
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index = 0


def fatiar(nome, z):
    """Separa a casa em paredes e telhado (altura em studs)."""
    import bmesh
    me, _ = lib(nome)
    saida = []
    for cima in (False, True):
        c = me.copy(); bm = bmesh.new(); bm.from_mesh(c)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z), plane_no=(0, 0, 1),
                               clear_inner=cima, clear_outer=not cima)
        bm.to_mesh(c); bm.free(); saida.append(c)
    return saida


def bacon(M, bracos=((0, 0, 0), (0, 0, 0)), pernas=((0, 0, 0), (0, 0, 0))):
    # pernas=None: escondidas (corpo já dentro do funil)
    sem = pernas is None; pernas = pernas or ((0, 0, 0), (0, 0, 0))
    """Bacon Hair exportado pelo dono. Gira braços e pernas inteiros, como o R6 do jogo. M = matriz do corpo."""
    antes = set(bpy.data.objects)
    bpy.ops.wm.obj_import(filepath=str(AQUI.parent / "personagem/bacon.obj"), use_split_groups=True)
    c = Vector((-.88, 14.4, 6.07))
    pivo = {"BaconHairBoy3": ((-.05, 14.45, 6.5), bracos[1]), "BaconHairBoy5": ((-1.7, 14.45, 6.5), bracos[0]),
            "BaconHairBoy2": ((-.49, 14.4, 5.2), pernas[1]), "BaconHairBoy4": ((-1.27, 14.4, 5.2), pernas[0])}
    for o in [o for o in bpy.data.objects if o not in antes]:
        base = o.name.split(".")[0]
        mw = o.matrix_world.copy()
        if base in pivo:
            p, r = pivo[base]
            mw = Matrix.Translation(p) @ Euler([math.radians(v) for v in r]).to_matrix().to_4x4() @ Matrix.Translation([-v for v in p]) @ mw
        o.matrix_world = M @ Matrix.Translation(-c) @ mw
        o.name = "People_" + base
        if sem and base in ("BaconHairBoy2", "BaconHairBoy4"): o.hide_render = True
        for m in o.data.materials:
            b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            for n in m.node_tree.nodes:
                if n.type == "TEX_IMAGE":
                    n.image = bpy.data.images.load(str(AQUI / "rosto_grito.png"), check_existing=True)
            for k in list(b.inputs["Alpha"].links): m.node_tree.links.remove(k)
            b.inputs["Alpha"].default_value = 1; b.inputs["Roughness"].default_value = .7


def corpo(loc, rot, esc):
    return Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Scale(esc, 4)


def arco(c, r0, r1, z0, z1, a0, a1, larg, cor="#ffffff", n=14, emit=.6):
    p = []
    for i in range(n):
        t = i / (n - 1); a = math.radians(a0 + (a1 - a0) * t); r = r0 + (r1 - r0) * t
        p.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + z0 + (z1 - z0) * t))
    fita(p, larg, mat("vento" + cor, cor, emit))


def bite():
    ceu("#0a3fb8", "#3fa4f5", .3); sol((48, -8, 35), 3.4)
    cubo("Ground", (0, 200, -1), (900, 900, 2), mat("grama", GRAMA))
    cubo("Pad", (10, 0, .1), (15, 13, .5), mat("lote", "#6d5444")); cubo("Pad2", (10, 0, .15), (12, 10, .6), mat("terra", "#3b2a22"))
    vento_branco(por("breeze", (-10.5, 2, 0), 24, (0, 6, 20), "Hero")); luz((14, -34, 14), 9000, "#fff4e4", 8)
    walls, roof = fatiar("Cottage", 7.6)
    R = lambda *a: Euler([math.radians(v) for v in a]).to_matrix().to_4x4()
    objeto("Target_Walls", walls).matrix_world = Matrix.Translation((9, -3, 5.2)) @ R(-8, -20, 158) @ Matrix.Scale(1.12, 4)
    objeto("Target_Roof", roof).matrix_world = Matrix.Translation((1.2, -3, 11.5)) @ R(-14, -44, 158) @ Matrix.Scale(1.12, 4)
    cacos((5, -2, 14.5), (5, 3, 3), 16, ["#fff4e0", "#e3262d", "#e3262d"], (.4, 1.2), 3)
    cacos((9, -1, 3), (6, 4, 2.4), 14, ["#fff4e0", "#7a5a45"], (.4, 1.2), 6)
    arco((-10.5, 2, 0), 17, 9, 14, 20, -110, 30, .17); arco((-10.5, 2, 0), 9, 6, 3, 9, -170, 0, .15)
    for i, (n, x, y) in enumerate([("House", -52, 72), ("Bungalow", -28, 110), ("House", 70, 92), ("Bungalow", 4, 120)]):
        por(n, (x, y, 0), rot=(0, 0, 20 - i * 9))
    camera((0, -41, 3.6), (.4, 0, 12.2), 30.5)


def grow():
    ceu("#ffad12", "#fff3b4", .35); sol((52, 0, -30), 4)
    cubo("Ground", (0, 200, -1), (1200, 700, 2), mat("grama", "#2f9a35"))
    vento_branco(por("breeze", (-46, 0, 0), 13, grupo="Hero"))
    por("dust", (-30, 2, 0), 21, grupo="Hero"); por("fire", (-8, 6, 0), 33, (0, 0, 40), "Hero")
    por("void", (44, 18, 0), 60, (0, 0, 10), "Hero")
    por("Cottage", (-57, 16, 0), 8); por("GlassTower", (73, 30, 0), 34); por("GlassTower", (22, 60, 0), 22)
    camera((-1, -100, 12), (-1, 0, 25.5), 31)


def clear():
    ceu("#5cc4ff", "#e9f8ff", .55); sol((44, 10, -35), 3.8)
    cubo("Ground", (0, 0, -1), (420, 420, 2), mat("rua", CALCADA)); cubo("Longe", (0, 0, -3), (4000, 4000, 2), mat("grama3", "#6fd14a"))
    r = random.Random(4); casas = ["Bungalow", "Bungalow", "Cottage", "Bungalow"]; L = 21
    for i in range(-13, 14):
        for j in range(-4, 16):
            x, y = i * L, j * L
            limpo = i >= 0
            cubo("Lote", (x, y, 0), (L - 2.6, L - 2.6, .8), mat("grama2", "#79d843") if limpo else mat("grama", "#2c8f33"))
            if limpo: cubo("Pad", (x, y, .3), (10, 8, .7), mat("lote", "#b9bec8"))
            elif not (i == -1 and 0 <= j <= 1): por(r.choice(casas), (x, y, .4), esc=1.2, rot=(0, 0, r.choice((0, 180))))
    t = por("super", (4, 1 * L, 0), 66, (0, -4, 30), "Hero"); tingir(t, "#24097e", "#8d63ff")
    for k, (n, p, q) in enumerate([("Bungalow", (-30, 4, 34), (20, 38, 10)), ("Cottage", (-22, -4, 56), (-30, 60, 150)), ("Bungalow", (40, -2, 42), (-24, 28, 20))]):
        por(n, p, 14, q, "Debris")
    cacos((-16, 6, 26), (22, 10, 18), 20, ["#ff9a1f", "#e3262d", "#fff4e0"], (2, 4.5), 5)
    camera((8, -128, 62), (5, 24, 29), 32)


def swallow():
    ceu("#ff4f86", "#ffb27a", .6); sol((38, -14, 28), 3.6)
    cubo("Ground", (0, 0, -1), (3000, 3000, 2), mat("grama5", "#2c9440")); cubo("Rua", (0, 0, .1), (26, 3000, .4), mat("rua3", "#a9a5a0"))
    t = por("hurricane", (0, 0, 0), 62, (0, 0, 60), "Hero"); tingir(t, "#0b49b5", "#8fe0ff")
    luz((0, -4, 50), 26000, "#dff6ff", 6); luz((20, -80, 95), 60000, "#ffffff", 10)
    bacon(corpo((-2, -2, 53), (16, 0, 188), 9.2), ((0, 150, 14), (0, -150, -14)), None)
    for n, x, y, g in [("Cottage", -56, 60, 20), ("House", 56, 60, -20), ("Bungalow", -74, 150, 0), ("Bungalow", 74, 150, 0)]:
        por(n, (x, y, 0), rot=(0, 0, g), esc=1.3)
    por("Bungalow", (-45, -6, 50), 15, (24, 30, 25), "Debris"); por("Cottage", (46, -4, 58), 15, (-20, -30, 160), "Debris")
    camera((0, -146, 70), (0, 0, 48), 47)


def estrela(loc, r, pontas, cor, emit, seed=2):
    rr = random.Random(seed); v = [(0, 0, 0)]
    for i in range(pontas * 2):
        a = math.pi * i / pontas; d = r * (rr.uniform(.8, 1.15) if i % 2 == 0 else .48)
        v.append((d * math.cos(a), 0, d * math.sin(a)))
    me = bpy.data.meshes.new("Spark"); n = pontas * 2
    me.from_pydata(v, [], [(0, i + 1, (i + 1) % n + 1) for i in range(n)]); me.materials.append(mat("sp" + cor, cor, emit))
    objeto("Spark_Burst", me).location = loc


def clash():
    ceu("#ffd53a", "#fff0a0", .3); sol((50, 0, 20), 3.4)
    # cartaz de luta: fundo claro atrás do roxo escuro, fundo escuro atrás do laranja claro
    w = bpy.context.scene.world.node_tree; n, l = w.nodes, w.links
    bg = [x for x in n if x.type == "BACKGROUND" and x.inputs[0].links][0]
    velho = bg.inputs[0].links[0].from_socket
    sep = next(x for x in n if x.type == "SEPXYZ"); m = n.new("ShaderNodeMath"); m.operation = "MULTIPLY_ADD"; m.inputs[1].default_value = -.16
    l.new(sep.outputs[1], m.inputs[0]); l.new(sep.outputs[0], m.inputs[2])
    r = n.new("ShaderNodeValToRGB"); r.color_ramp.interpolation = "CONSTANT"
    r.color_ramp.elements[0].color = (0, 0, 0, 1); r.color_ramp.elements[1].position = .43; r.color_ramp.elements[1].color = (1, 1, 1, 1)
    mix = n.new("ShaderNodeMix"); mix.data_type = "RGBA"; l.new(m.outputs[0], r.inputs[0]); l.new(r.outputs[0], mix.inputs[0])
    l.new(velho, mix.inputs[6]); mix.inputs[7].default_value = srgb("#1b1147"); l.new(mix.outputs[2], bg.inputs[0])
    cubo("Ground", (0, 200, -1), (1200, 700, 2), mat("grama", "#2f9a35"))
    por("void", (-26, 0, 0), 42, (0, 12, 0), "Hero"); por("fire", (24, 2, 0), 36, (0, -14, 60), "Rival")
    luz((30, -45, 26), 45000, "#ffb347", 8); estrela((3, -16, 31), 11, 11, "#ff7a00", 1.2, 5); estrela((3, -16.5, 31), 8, 11, "#ffe14a", 1.4, 2); estrela((3, -17, 31), 4.6, 11, "#ffffff", 2, 3)
    camera((0, -84, 7), (0, 0, 21.5), 31)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    reset(); globals()[a[0]]()
    render(Path(a[1]).resolve(), int(a[2]) if len(a) > 2 else 640, int(a[3]) if len(a) > 3 else 16)
