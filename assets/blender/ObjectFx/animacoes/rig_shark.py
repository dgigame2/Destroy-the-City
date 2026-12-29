# Tubarão com esqueleto. A boca do modelo era só uma faixa pintada: aqui a mandíbula é cortada, ganha interior, dentes e língua.
from base import *
ZM, XH = -1.92, 3.5  # altura do corte da boca e onde fica a dobradiça (tubarão de 15 de comprimento)
BONES = {"Body": (None, (0, 0, 0)), "Head": ("Body", (1.8, 0, -.4)), "Jaw": ("Head", (XH, 0, ZM)), "Tail1": ("Body", (-2, 0, 0)), "Tail2": ("Tail1", (-4.8, 0, .3)), "FinL": ("Body", (1, 2.1, -2.4)), "FinR": ("Body", (1, -2.1, -2.4))}

def shark():
    root, _ = gltf(BL + "/Shark.glb", 15); me = root.children[0].data; skin = root.children[0]; bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    me.materials.append(paint("7d1531")); me.materials.append(paint("ffffff", .5)); me.materials.append(paint("ff6f8d")); dl = bm.verts.layers.deform.verify()
    # corta o corpo (a maior ilha), sem tocar em olhos, guelras e lábio
    body = set(); st = [max(bm.verts, key=lambda v: v.co.z)]
    while st:
        v = st.pop()
        if v not in body: body.add(v); st += [e.other_vert(v) for e in v.link_edges]
    F = lambda: [f for f in bm.faces if f.verts[0] in body]
    def cut(faces, co, no):
        g = set(faces); [g.update(f.edges, f.verts) for f in faces]; r = bmesh.ops.bisect_plane(bm, geom=list(g), plane_co=co, plane_no=no, dist=1e-4); body.update(v for v in r["geom"] + r["geom_cut"] if isinstance(v, bmesh.types.BMVert))
    cut(F(), (XH, 0, 0), (1, 0, 0)); cut([f for f in F() if f.calc_center_median().x > XH], (0, 0, ZM), (0, 0, 1))
    jaw = [f for f in F() if f.calc_center_median().x > XH and f.calc_center_median().z < ZM]
    rim = sorted({(round(v.co.x, 3), round(abs(v.co.y), 3)) for f in jaw for v in f.verts if abs(v.co.z - ZM) < 1e-3 and v.co.x > XH - 1e-3})
    jf = bmesh.ops.split(bm, geom=jaw + list({e for f in jaw for e in f.edges}) + list({v for f in jaw for v in f.verts})); jv = {v for v in jf["geom"] if isinstance(v, bmesh.types.BMVert)}; body -= jv
    open_ = [e for e in bm.edges if e.is_boundary and (e.verts[0] in jv or e.verts[0] in body) and all(abs(v.co.z - ZM) < 2e-3 or abs(v.co.x - XH) < 2e-3 for v in e.verts) and all(v.co.x > XH - .01 and v.co.z < ZM + .01 for v in e.verts)]
    def cap(edges):  # tampa o corte dobrando nas duas faces planas (teto da boca e fundo)
        top = [e for e in edges if all(abs(v.co.z - ZM) < 2e-3 for v in e.verts)]; back = [e for e in edges if e not in top]
        ends = [v for v in {v for e in top for v in e.verts} if sum(v in e.verts for e in top) == 1]
        if len(ends) == 2: h = bm.edges.get(ends) or bm.edges.new(ends); top.append(h); back.append(h)
        for part in (top, back):
            for f in [g for g in bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=False, edges=part)["geom"] if isinstance(g, bmesh.types.BMFace)]: f.material_index = 1; f.smooth = False
    cap([e for e in open_ if e.verts[0] in jv]); cap([e for e in open_ if e.verts[0] in body])
    nose = max(x for x, _ in rim)
    outer = {}
    for x, y in rim: outer[x] = max(y, outer.get(x, 0))
    ox = sorted(outer)
    def half(x):
        for a, b in zip(ox, ox[1:]):
            if a <= x <= b: return outer[a] + (outer[b] - outer[a]) * (x - a) / (b - a)
        return outer[ox[-1]]
    def tooth(x, y, down, s):  # preso na gengiva; com a boca fechada fica escondido dentro da outra metade
        r = bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=.27 * s, radius2=.02, depth=.85 * s)["verts"]; d = -1 if down else 1
        for v in r: v.co = V((x + v.co.x, y + v.co.y * .8, ZM + d * (v.co.z + .85 * s / 2 - .03)))
        for f in {f for v in r for f in v.link_faces}: f.material_index = 2
        return r
    up, low = set(), set()
    for i in range(5):
        x = XH + .8 + i * (nose - XH - 1.6) / 4
        for sgn in (-1, 1): up.update(tooth(x, sgn * (half(x) - .42), True, 1.15)); low.update(tooth(x + .3, sgn * (half(min(nose, x + .3)) - .5), False, 1))
    n = 2; e = half(nose) - .55
    for i in range(n): y = -e + 2 * e * i / (n - 1); up.update(tooth(nose - .75, y * .6, True, .95)); low.update(tooth(nose - .7, y * .35, False, .85))
    tg = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=1)["verts"]
    for v in tg: v.co = V((XH + 1.75 + v.co.x * 1.6, v.co.y * .95, ZM + .02 + v.co.z * .3))
    for f in {f for v in tg for f in v.link_faces}: f.material_index = 3
    low.update(tg); low |= jv
    # pesos: transição suave ao longo do corpo; mandíbula e dentes de baixo rígidos
    idx = {n: i for i, n in enumerate(BONES)}; [skin.vertex_groups.new(name=n) for n in BONES]
    for v in bm.verts:
        x, y, z = v.co; w = {}
        if v in low: w["Jaw"] = 1
        elif v in up: w["Head"] = 1
        else:
            h = smooth((x - .6) / 2.4); a = smooth((-x - .6) / 2.6); b = smooth((-x - 3.6) / 2.2); w = {"Head": h, "Tail1": a * (1 - b), "Tail2": a * b, "Body": max(0, 1 - h - a)}
            if v in body and x < 3.3 and z < -1.2: f = smooth((abs(y) - 1.9) / .9); w = {k: q * (1 - f) for k, q in w.items()}; w["FinL" if y > 0 else "FinR"] = f
        v[dl].clear(); s = sum(w.values())
        for k, q in w.items():
            if q > 1e-4: v[dl][idx[k]] = q / s
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    ar = bpy.data.objects.new("Shark_Rig", bpy.data.armatures.new("Shark_Rig")); C.objects.link(ar); ar.parent = root; bpy.context.view_layer.objects.active = ar; bpy.ops.object.mode_set(mode="EDIT")
    for n, (p, at_) in BONES.items(): b = ar.data.edit_bones.new(n); b.head = at_; b.tail = V(at_) + V((0, 1, 0)); b.parent = ar.data.edit_bones[p] if p else None  # ossos alinhados ao mundo: girar em Y abre a boca
    bpy.ops.object.mode_set(mode="OBJECT"); m = skin.modifiers.new("Rig", "ARMATURE"); m.object = ar; skin.name = "Shark"
    for b in ar.pose.bones: b.rotation_mode = "XYZ"
    ar.hide_render = False; return root, ar

def pose(ar, t, bone, r): b = ar.pose.bones[bone]; b.rotation_euler = [math.radians(v) for v in r]; b.keyframe_insert("rotation_euler", frame=fr(t))
def mouth(ar, t, deg): pose(ar, t, "Jaw", (0, deg, 0))  # 0 = fechada, 45 = escancarada
def swim(ar, dur, bite, power=lambda t: 1):
    """Nado do focinho à cauda; bite(t) de 0 a 1 levanta a cabeça junto com a mandíbula."""
    ph = 0
    for i in range(round(dur * FPS) + 1):
        t = i / FPS; a = power(t); ph += .27 * (.7 + .3 * a); g = bite(t); s = math.sin
        pose(ar, t, "Body", (0, 0, 3 * a * s(ph))); pose(ar, t, "Head", (0, -17 * g, -7 * a * s(ph + .5))); pose(ar, t, "Tail1", (0, 0, 13 * a * s(ph - .9))); pose(ar, t, "Tail2", (0, 0, 22 * a * s(ph - 1.9)))
        for n, k in (("FinL", 1), ("FinR", -1)): pose(ar, t, n, (k * (9 * a * s(ph * .8) + 16 * g), 0, 0))
        mouth(ar, t, 44 * g)
