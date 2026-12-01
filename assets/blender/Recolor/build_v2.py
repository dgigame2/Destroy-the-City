# Versoes ajustadas dos 3 modelos originais: Tornado cinza (mesma forma), Supertornado roxo e mais gordo,
# Hurricane azul com a cabeca maior, nuvens na beirada e mais chuva. Nao altera os scripts nem as cenas originais.
import bpy, math, os
from mathutils import Vector

ROOT = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender"
DIR = os.path.join(ROOT, "Recolor")

def build(src_name, script, new_name, edits):
    s = open(os.path.join(ROOT, src_name, script), encoding="utf-8").read()
    s = s.replace(r'assets\blender\%s"' % src_name, r'assets\blender\Recolor"').replace(src_name, new_name)
    for a, b in edits:
        assert a in s, (new_name, a)
        s = s.replace(a, b, 1)
    open(os.path.join(DIR, new_name + ".py"), "w", encoding="utf-8", newline="\n").write(s)
    g = {}
    exec(s, g)
    return g["result"]

def colors(s_name, script, new):  # (linha COL antiga, nova), na ordem DARK MID LIGHT INNER BROWN LEAF PALE GLOW1 HOT DUST DUST2 DEEP
    s = open(os.path.join(ROOT, s_name, script), encoding="utf-8").read()
    i = s.index("COL = ["); j = s.index("]", i) + 1
    return (s[i:j], "COL = %r" % new.split())

out = {}
out["TornadoCinza"] = build("StormTornado", "storm_tornado.py", "TornadoCinza", [
    colors("StormTornado", "storm_tornado.py", "8A949C B4BEC4 DCE3E6 6C7780 7A5C40 6FA03C F4F7F8 9FD4FF EAF8FF C8B596 A08A6A 505A63"),
])
out["SuperRoxo"] = build("SuperTornado", "super_tornado.py", "SuperRoxo", [
    colors("SuperTornado", "super_tornado.py", "3A2266 58378F 8355C2 281748 7A5C40 5E8F3A BC9BEA 45D6FF E2FAFF C8B596 A08A6A 180D30"),
    # mais gordo: pe e meio bem mais cheios, boca quase igual
    ("(0, .02), (.07, .28), (.16, .44), (.3, .54), (.45, .72), (.6, 1.05), (.74, 1.55), (.87, 2.15), (1, 2.60)",
     "(0, .02), (.07, .44), (.16, .74), (.3, .98), (.45, 1.24), (.6, 1.55), (.74, 1.95), (.87, 2.36), (1, 2.70)"),
    ("W = lambda t: .060 + .275 * radius(t) ** .72", "W = lambda t: min(.075 + .295 * radius(t) ** .70, .58)"),
    ("puff(.65 + rnd", "puff(.92 + rnd"),
    ("puff(1.35 + rnd", "puff(1.70 + rnd"),
])
out["HurricaneAzul"] = build("Hurricane", "hurricane.py", "HurricaneAzul", [
    colors("Hurricane", "hurricane.py", "133463 1D5191 3A82C8 0E2650 6B533C 4F7A33 A9D6F7 BBE9FC EAF8FF C4AD8B 8B7356 081633"),
    # cabeca maior em relacao ao corpo
    ("(.45, .78), (.6, 1.28), (.74, 2.02), (.87, 2.80), (1, 3.35)", "(.45, .72), (.6, 1.30), (.74, 2.40), (.87, 3.45), (1, 4.05)"),
    ("W = lambda t: min(.060 + .235 * radius(t) ** .72, .44)", "W = lambda t: min(.060 + .235 * radius(t) ** .72, .50)"),
    ("int(turns * 10.5),", "int(turns * 9.4),"),
    ("lambda t: .26, lambda t: .07, 18,", "lambda t: .28, lambda t: .07, 14,"),
    ("N = 16; rows", "N = 14; rows"),
    ("for i in range(8):\n    puff(.62", "for i in range(6):\n    puff(.62"),
    ("i * math.tau / 8, .36", "i * math.tau / 6, .36"),
    ("for i in range(8):\n    puff(1.35", "for i in range(6):\n    puff(1.35"),
    ("i * math.tau / 8 + .35", "i * math.tau / 6 + .35"),
    # nuvens facetadas na beirada + chuva densa caindo da cabeca
    ("# chuva: riscos", """for i in range(11):
    a = i * math.tau / 11 + .2; t = .93 + .025 * (i % 2)
    G["Outer"].rock(funnel(t - .105, a, 1.02, .12), .66 - .08 * (i % 3), DARK, MID, squash=(1.6, 1.6, .55), jit=.07)
# chuva: riscos"""),
    ("rnd.uniform(.42, .70), .017)", "rnd.uniform(.55, .90), .032)"),
    ("""for i in range(14):
    a = i * 2.39996; t = rnd.uniform(.38, .80); r = rnd.uniform(max(radius(t) + .30, 1.5), 3.2); c = spine(t)""",
     """for i in range(28):
    a = i * 2.39996; t = rnd.uniform(.28, .74); r = rnd.uniform(max(radius(t) + .30, 1.5), 3.9); c = spine(t)"""),
])

# comparativo lado a lado, nas alturas do jogo
studio = open(os.path.join(ROOT, "SuperTornado", "studio_render.py"), encoding="utf-8").read()
studio = studio[studio.index("import bpy"):studio.index('for args in (("hero_34"')]
studio = studio.replace(r"assets\blender\SuperTornado", r"assets\blender\Recolor").replace('bpy.data.scenes["SuperTornado"]', 'bpy.data.scenes["Comparativo"]')
comp = bpy.data.scenes.get("Comparativo") or bpy.data.scenes.new("Comparativo")
for o in list(comp.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for name, x, game_h in (("TornadoCinza", -8.6, 4.5), ("SuperRoxo", -1.3, 6.7), ("HurricaneAzul", 7.6, 5.1)):
    parts = [o for o in bpy.data.scenes[name].objects if o.type == "MESH" and not o.name.startswith("Studio_")]
    k = game_h / max(v.co.z for o in parts for v in o.data.vertices)
    for o in parts:
        c = o.copy(); c.parent = None; c.location = (x, 0, 0); c.scale = (k, k, k); comp.collection.objects.link(c)
g = {}
exec(studio, g)
sc, cam = g["sc"], g["cam"]
sc.render.resolution_x, sc.render.resolution_y = 1800, 900
for layer in sc.view_layers:
    layer.update()
pts = [o.matrix_world @ v.co for o in sc.objects if o.type == "MESH" and not o.name.startswith("Studio_") for v in o.data.vertices]
for fname, el in (("v2_frente", 9), ("v2_jogo", 24)):
    e = math.radians(el); d = Vector((0, -math.cos(e), math.sin(e)))
    q = (-d).to_track_quat("-Z", "Y"); R, U = q @ Vector((1, 0, 0)), q @ Vector((0, 1, 0))
    target = Vector((0, 0, 3)); hx = 18 / cam.data.lens * .92; hy = hx / 2
    for _ in range(4):
        dist = max((p - target).dot(d) + max(abs((p - target).dot(R)) / hx, abs((p - target).dot(U)) / hy) for p in pts)
        xs = [(p - target).dot(R) / (dist - (p - target).dot(d)) for p in pts]; ys = [(p - target).dot(U) / (dist - (p - target).dot(d)) for p in pts]
        target += R * (max(xs) + min(xs)) / 2 * dist + U * (max(ys) + min(ys)) / 2 * dist
    cam.location = target + d * dist; cam.rotation_euler = q.to_euler()
    sc.render.filepath = os.path.join(DIR, "preview", fname + ".png")
    bpy.ops.render.render(write_still=True, scene=sc.name)
result = {"tris": {n: r["total_tris"] for n, r in out.items()}, "active": bpy.context.window.scene.name}
