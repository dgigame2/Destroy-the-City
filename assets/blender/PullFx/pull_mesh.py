"""Malhas do PULL: curva Bezier + perfil achatado (losango) + espessura por ponto -> malha limpa com UV."""
import bpy, bmesh, math, os
from mathutils import Vector
from pull_core import CFG

HERE = os.path.dirname(os.path.abspath(__file__))
LEAF = lambda u: (math.sin(math.pi * min(u, 1) ** 0.85)) ** 1.35  # afilada nas pontas, mais grossa perto do meio


def bezier(name, fn, n, res, width, coll, tilt=(35, 70), taper=LEAF, thick=0.16):
    prof = bpy.data.objects.get("Perfil_Fita")
    if not prof:
        c = bpy.data.curves.new("Perfil_Fita", "CURVE")
        s = c.splines.new("POLY"); s.points.add(3); s.use_cyclic_u = True
        for p, co in zip(s.points, ((0.5, 0), (0, thick / 2), (-0.5, 0), (0, -thick / 2))):
            p.co = (*co, 0, 1)
        prof = bpy.data.objects.new("Perfil_Fita", c); coll.objects.link(prof)
    cu = bpy.data.curves.new("Curva_" + name, "CURVE")
    cu.dimensions, cu.resolution_u, cu.twist_mode = "3D", res, "Z_UP"
    cu.bevel_mode, cu.bevel_object = "OBJECT", prof
    s = cu.splines.new("BEZIER"); s.bezier_points.add(n - 1)
    s.radius_interpolation = s.tilt_interpolation = "CARDINAL"
    for i, p in enumerate(s.bezier_points):
        u, d = i / (n - 1), 1e-4
        co = Vector(fn(u)); tan = (Vector(fn(u + d)) - Vector(fn(u - d))) / (2 * d) / (n - 1) / 3
        p.co, p.handle_left, p.handle_right = co, co - tan, co + tan
        p.radius, p.tilt = max(taper(u), 0) * width, math.radians(tilt[0] + (tilt[1] - tilt[0]) * u)
    ob = bpy.data.objects.new("Curva_" + name, cu); coll.objects.link(ob)
    return ob


def rings_of(curve_ob):
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    ev = curve_ob.evaluated_get(dg); me = ev.to_mesh()
    vs = [v.co.copy() for v in me.vertices]; ev.to_mesh_clear()
    cu = curve_ob.data
    n = (len(cu.splines[0].bezier_points) - 1) * cu.resolution_u + 1
    assert len(vs) == n * 4, (curve_ob.name, len(vs), n)
    return [vs[i * 4:i * 4 + 4] for i in range(n)]


def ribbon_mesh(name, curves, mat):
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
    for c in curves:
        R = rings_of(c); n = len(R); rows = []
        for i, ring in enumerate(R):
            if i in (0, n - 1):
                rows.append([bm.verts.new(sum(ring, Vector()) / 4)] * 4)
            else:
                rows.append([bm.verts.new(p) for p in ring])
        for i in range(n - 1):
            for k in range(4):
                j = (k + 1) % 4
                cor = [(rows[i][k], i, k), (rows[i][j], i, j), (rows[i + 1][j], i + 1, j), (rows[i + 1][k], i + 1, k)]
                seen, uniq = set(), []
                for v in cor:
                    if v[0] not in seen:
                        seen.add(v[0]); uniq.append(v)
                f = bm.faces.new([v[0] for v in uniq])
                for loop, (_, ri, kk) in zip(f.loops, uniq):
                    loop[uvl].uv = (0.02 + 0.96 * ri / (n - 1), 0.96 if kk % 2 else 0.04)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    return me


def save_png(name, w, h, fn):
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.pixels = [c for y in range(h) for x in range(w) for c in fn(x / (w - 1), y / (h - 1))]
    img.filepath_raw = os.path.join(HERE, name + ".png"); img.file_format = "PNG"; img.save(); img.pack()
    return img


EDGE, WIND = ([c / 255 for c in CFG["colors"][k]] for k in ("burst", "wind"))
step = lambda x, a, b: min(max((x - a) / (b - a), 0), 1)


def ribbon_px(u, v):
    """u = ao longo da fita (0 = ponta de fora), v = 0 borda azul-clara, 1 = miolo branco."""
    from pull_core import curve
    a = curve([[0, 0.3], [0.25, 0.85], [0.5, 1], [0.85, 1], [1, 0.8]], u) * (0.72 + 0.28 * min(v * 2, 1))
    k, m = step(v, 0.12, 0.32), step(v, 0.55, 0.75) * math.sin(math.pi * u)
    return *(e + (d - e) * k + (1 - d) * m for e, d in zip(EDGE, WIND)), a


def shock_px(u, v):
    """u = volta do anel (0 e 1 = atras, 0.5 = frente), v = 0 borda solta (transparente), 1 = crista branca."""
    front = math.sin(math.pi * u)
    a = (0.52 * v ** 1.4 + 0.5 * step(v, 0.80, 0.94)) * (0.5 + 0.5 * front ** 1.3)
    k = step(v, 0.80, 0.94)
    return *(e + (1 - e) * k for e in EDGE), a


def shock_mesh(name, mat, n=32):
    """Frente de pressao: faixa em V deitado (crista para fora), larga na frente (+X) e afilando ate sumir atras. Dois lados."""
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap"); rows = []
    for i in range(n + 1):
        u = i / n; a = 2 * math.pi * (u - 0.5); w = math.sin(math.pi * u) ** 0.5
        wob = 1 + 0.02 * math.sin(5 * a) * w  # leve irregularidade: ar, nao anel perfeito
        rows.append([((wob - 0.13 * w * abs(z)) * math.cos(a), (wob - 0.13 * w * abs(z)) * math.sin(a), 0.21 * w * z) for z in (-1, 0, 1)])
    for side in (0, 1):
        vs = [[bm.verts.new(p) for p in r] for r in rows]
        for i in range(n):
            for k in range(2):
                c = [(i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1)]
                f = bm.faces.new([vs[a][b] for a, b in (c[::-1] if side else c)])
                for lp, (a, b) in zip(f.loops, c[::-1] if side else c):
                    lp[uvl].uv = (a / n, 0.98 if b == 1 else 0.02)
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if v.co.x < -0.9 and abs(v.co.y) < 1e-4], dist=1e-5)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    return me


def material(name, img):
    """Sem luz (como Neon/emissivo). ObjectColor.a = opacidade; ObjectColor.r = flash 0..1."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    m.surface_render_method, m.use_backface_culling = "BLENDED", True
    if hasattr(m, "show_transparent_back"): m.show_transparent_back = False
    nt = m.node_tree; nt.nodes.clear(); N, L = nt.nodes.new, nt.links.new
    out, mix, tr, em, oi = (N("ShaderNode" + x) for x in ("OutputMaterial", "MixShader", "BsdfTransparent", "Emission", "ObjectInfo"))
    sep, mul, white = N("ShaderNodeSeparateColor"), N("ShaderNodeMath"), N("ShaderNodeMix")
    mul.operation = "MULTIPLY"; white.data_type = "RGBA"
    L(oi.outputs["Color"], sep.inputs[0]); fk = N("ShaderNodeMath"); fk.operation = "MULTIPLY"; fk.inputs[1].default_value = 0.6
    L(sep.outputs[0], fk.inputs[0]); L(fk.outputs[0], white.inputs["Factor"])
    ca, cb, cr = white.inputs[6], white.inputs[7], white.outputs[2]
    cb.default_value = (1, 1, 1, 1)
    tx = N("ShaderNodeTexImage"); tx.image = img; tx.extension = "EXTEND"
    L(tx.outputs["Color"], ca); L(tx.outputs["Alpha"], mul.inputs[0])
    st = N("ShaderNodeMath"); st.operation = "ADD"; st.inputs[1].default_value = 1.0
    st.operation = "MULTIPLY_ADD"; st.inputs[1].default_value = 0.35; st.inputs[2].default_value = 1.0
    L(sep.outputs[0], st.inputs[0]); L(st.outputs[0], em.inputs["Strength"])
    L(oi.outputs["Alpha"], mul.inputs[1]); L(mul.outputs[0], mix.inputs[0])
    L(cr, em.inputs["Color"]); L(tr.outputs[0], mix.inputs[1]); L(em.outputs[0], mix.inputs[2]); L(mix.outputs[0], out.inputs[0])
    return m


def build(coll):
    """Retorna {nome: mesh}. As curvas editaveis ficam em `coll`."""
    wind = material("PullWind", save_png("WindRibbon_Color", 128, 32, ribbon_px))
    front = material("PullShock", save_png("ShockWave_Color", 128, 32, shock_px))
    spiral = lambda b, deg, rise=0.0: (lambda u: (math.exp(-b * math.radians(deg) * u) * math.cos(math.radians(deg) * u),
                                                 math.exp(-b * math.radians(deg) * u) * math.sin(math.radians(deg) * u), rise * u))
    out = {}
    out["WindRibbon_Short"] = ribbon_mesh("WindRibbon_Short", [bezier("WindRibbon_Short", spiral(CFG["pitch"]["WindRibbon_Short"], 85), 5, 3, 0.085, coll, (62, 88))], wind)
    out["WindRibbon_Long"] = ribbon_mesh("WindRibbon_Long", [bezier("WindRibbon_Long", spiral(CFG["pitch"]["WindRibbon_Long"], 140), 7, 3, 0.115, coll, (62, 88))], wind)
    out["ChargeSpiral"] = ribbon_mesh("ChargeSpiral", [bezier("ChargeSpiral", spiral(0.12, 230, 0.16), 8, 3, 0.115, coll, (50, 65))], wind)
    out["ReleaseSpiral"] = ribbon_mesh("ReleaseSpiral", [bezier("ReleaseSpiral", spiral(0.05, 290, 1.0), 9, 3, 0.12, coll, (60, 75))], wind)

    # fios que correm junto com a onda, afilados, concentrados na frente
    threads = []
    for i, (z, yaw, deg, r1) in enumerate(((0.20, -75, 105, 1.06), (-0.16, -20, 100, 1.05), (0.05, 50, 85, 1.02), (0.02, -150, 80, 0.98))):
        def arc(u, z=z, yaw=yaw, deg=deg, r1=r1):
            a, r = math.radians(yaw + deg * u), 0.94 + (r1 - 0.94) * u
            return (r * math.cos(a), r * math.sin(a), z * (1 - 0.6 * u))
        threads.append(bezier(f"ShockThread{i}", arc, 4, 3, 0.075, coll, (75, 75)))
    out["ShockWave"] = shock_mesh("ShockWave", front)
    out["ShockWave_Threads"] = ribbon_mesh("ShockWave_Threads", threads, wind)
    return out


def apply(objs, pieces, coll, meshes):
    """Cria/atualiza um objeto por peca com a pose calculada."""
    for p in pieces:
        o = objs.get(p["name"])
        if not o:
            o = objs[p["name"]] = bpy.data.objects.new(p["name"], meshes[p["mesh"]]); coll.objects.link(o); o.visible_shadow = False
        o.matrix_world = p["m"]; o.color = (p["flash"], 0, 0, p["alpha"]); o.hide_render = p["alpha"] <= 0.001
