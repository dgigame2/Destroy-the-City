# Gera as reducoes (LOD) de um modelo sozinho, a partir do modelo real.
#   Det (~250 tri) -> Mid (~60) -> Far (~24) -> PNG reto (2 triangulos)
# Cada peca solta do modelo vira caixa, casco convexo ou malha decimada; entram primeiro as que mais mudam a silhueta.
# A cor vem da foto do modelo (5 lados) projetada na malha.
# Uso: blender -b --factory-startup -P assets/lod/gerar.py -- <saida> <fatia> <fatias> [modelos...]
import bpy, bmesh, sys, os, json, math, re, traceback
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
OUT, PART, PARTS, *ONLY = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, "..", "..")
ART = os.path.join(ROOT, ".work", "model-art", "approved-props")
GAME = json.load(open(os.path.join(HERE, "jogo.json")))
BUDGET = {"Det": (250, 44, .0012, .95), "Mid": (90, 28, .007, .86), "Far": (56, 16, .012, .84)}  # triangulos, por peca, ganho minimo, quanto a juncao precisa ser cheia
GRID = 48
# modelos vazados, conferidos a olho: sem encher o miolo e com grade mais fina; THIN tambem repete a versao Det nos degraus Mid e Far
OPEN = {"Oak", "NuclearPlant", "BentTree", "IceCreamStand"}; THIN = {"BentTree", "IceCreamStand"}; NOW = ""
lin = lambda c: (c / 12.92) if c <= .04045 else ((c + .055) / 1.055) ** 2.4
rgb = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
SHARED = ["nature/GardenVillage_Natureza_13.blend", "leisure/DisasterEvolution_Leisure.blend", "street/DisasterEvolution_Props_Rua_Blend.blend"]

def world_mesh(o):
    dg = bpy.context.evaluated_depsgraph_get(); ev = o.evaluated_get(dg); me = ev.to_mesh()
    V = [o.matrix_world @ v.co for v in me.vertices]
    F = [(tuple(p.vertices), p.material_index) for p in me.polygons]
    ev.to_mesh_clear(); return V, F

def mat_hex(m):
    f = re.search(r"#?([0-9A-Fa-f]{6})\s*$", re.sub(r"\.\d+$", "", m.name))
    if f: return rgb(f.group(1))
    b = m.node_tree and next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
    c = b.inputs[0].default_value if b else m.diffuse_color
    return tuple(12.92 * x if x <= .0031308 else 1.055 * x ** (1 / 2.4) - .055 for x in c[:3])

def load(e):
    """[(cor, vertices, faces)] em studs do jogo: x = x, y = -z do jogo, z = altura"""
    k, out = e["k"], []
    if e["src"] == "B":
        for role, hexc, p, s, sh in e["parts"]:
            bm = bmesh.new(); c = Vector((p[0], -p[2], p[1]))
            if sh.startswith("Cyl"):
                ax = {"CylinderX": 0, "CylinderZ": 1}.get(sh, 0 if sh == "Cylinder" else 2)
                bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=.5, radius2=.5, depth=1)
                if ax == 0: bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
                if ax == 1: bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.pi / 2, 3, "X"))
            elif sh in ("Ball", "Sphere"): bmesh.ops.create_icosphere(bm, subdivisions=1, radius=.5)
            else: bmesh.ops.create_cube(bm, size=1)
            if sh == "Wedge": bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > 0 and v.co.y > 0], context="VERTS"); bmesh.ops.holes_fill(bm, edges=bm.edges)
            out.append((rgb(hexc), [Vector((v.co.x * s[0], v.co.y * s[2], v.co.z * s[1])) + c for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces]))
            bm.free()
        return out, 0
    cols = {}
    if e["src"] == "M":
        key = e["key"]
        src = next(iter({m for m in re.findall(r'Mesh = "M_([A-Za-z0-9]+)_', MODELS[key])}))
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", "blender", src + ".glb"))
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        cent = lambda V: np.concatenate([np.min(V, 0), np.max(V, 0)])
        mine = {o.name: cent([o.matrix_world @ v.co for v in o.data.vertices]) for o in objs}
        a = np.array(list(mine.values())); a = (a[:, :3].min(0), a[:, 3:].max(0))
        theirs = [(rgb(p[1][0]), np.array([p[2][0] - p[3][0] / 2, -p[2][2] - p[3][2] / 2, p[2][1] - p[3][1] / 2, p[2][0] + p[3][0] / 2, -p[2][2] + p[3][2] / 2, p[2][1] + p[3][1] / 2])) for p in e["parts"]]
        b = np.array([t[1] for t in theirs]); b = (b[:, :3].min(0), b[:, 3:].max(0)); sc = (b[1] - b[0]) / (a[1] - a[0])
        for n, q in mine.items():
            q = np.concatenate([(q[:3] - a[0]) * sc + b[0], (q[3:] - a[0]) * sc + b[0]]); cols[n] = min(theirs, key=lambda t: np.abs(t[1] - q).sum())[0]
    else:
        objs = None
        for f in [f"landmarks/blends/{k}.blend", f"industrial/models/{k}.blend"] + SHARED:
            if not os.path.exists(os.path.join(ART, f)): continue
            bpy.ops.wm.open_mainfile(filepath=os.path.join(ART, f))
            col = next((c for c in bpy.data.collections if c.name in (k, k + " | Modelo", "ART \u2022 " + k)), None)
            if col:
                objs = [o for o in col.all_objects if o.type == "MESH"]; break
        assert objs, "sem fonte: " + k
        for c in bpy.data.collections: c.hide_viewport = False
        for o in objs: o.hide_viewport = False; o.hide_set(False) if o.name in bpy.context.view_layer.objects else None
        bpy.context.view_layer.update()
    pal = [rgb(p[1]) for p in e["parts"]] if e["src"] == "P" else None
    for o in objs:
        V, F = world_mesh(o)
        by = {}
        for f, mi in F: by.setdefault(mi, []).append(f)
        for mi, fs in by.items():
            m = o.data.materials[mi] if mi < len(o.data.materials) else None
            if pal:
                c = mat_hex(m) if m else (.8, .8, .8); c = min(pal, key=lambda q: sum((a - b) ** 2 for a, b in zip(q, c)))
            else: c = cols[o.name]
            used = sorted({i for f in fs for i in f}); ix = {v: i for i, v in enumerate(used)}
            out.append((c, [V[i].copy() for i in used], [tuple(ix[i] for i in f) for f in fs]))
    # confere direcao: centro de cada cor contra o centro da mesma cor no jogo, nas 4 rotacoes
    want = {}
    for p in e["parts"]:
        c = rgb(p[1] if pal else p[1][0]); want.setdefault(c, []).append((p[2], p[3]))
    def box(ps): return np.array([[min(c[i] - s[i] / 2 for c, s in ps) for i in range(3)], [max(c[i] + s[i] / 2 for c, s in ps) for i in range(3)]])
    full = box([x for v in want.values() for x in v]); glo, ghi = [full[0][0], -full[1][2], full[0][1]], [full[1][0], -full[0][2], full[1][1]]
    best = None
    for r in range(4):
        R = Matrix.Rotation(r * math.pi / 2, 3, "Z"); P = np.array([R @ v for _, vs, _ in out for v in vs]); lo, hi = P.min(0), P.max(0)
        sc = [(ghi[i] - glo[i]) / max(hi[i] - lo[i], 1e-6) for i in range(3)]
        err = sum(abs(math.log(max(x, 1e-6))) for x in sc) * 3
        for c, ps in want.items():
            mine = [R @ v for q, vs, _ in out if q == c for v in vs]
            if not mine: err += .5; continue
            A = (np.array(mine) - lo) * sc + glo; g = box(ps); g = np.array([[g[0][0], -g[1][2], g[0][1]], [g[1][0], -g[0][2], g[1][1]]])
            err += np.abs(np.array([A.min(0), A.max(0)]) - g).sum() / sum(ghi[i] - glo[i] for i in range(3))
        if best is None or err < best[0] - 1e-4: best = (err, R, lo, sc, r)
    err, R, lo, sc, r = best
    out = [(c, [Vector([((R @ v)[i] - lo[i]) * sc[i] + glo[i] for i in range(3)]) for v in vs], f) for c, vs, f in out]
    return out, (round(err, 2), r, [round(x, 2) for x in sc])

def mesh_of(name, V, F):
    me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); me.update(); return me

def photos(parts, name, lo, hi, px):
    for c, V, F in parts:
        o = bpy.data.objects.new("p", mesh_of("p", V, F)); bpy.context.scene.collection.objects.link(o)
        m = bpy.data.materials.new("m"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
        em = nt.nodes.new("ShaderNodeEmission"); ou = nt.nodes.new("ShaderNodeOutputMaterial"); em.inputs[0].default_value = [lin(x) for x in c] + [1]
        nt.links.new(em.outputs[0], ou.inputs[0]); o.data.materials.append(m)
    sc = bpy.context.scene; mid = (Vector(lo) + Vector(hi)) / 2
    sc.render.engine = "BLENDER_EEVEE"; sc.eevee.taa_render_samples = 8; sc.view_settings.view_transform = "Standard"; sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"; sc.world = bpy.data.worlds.new("w")
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.clip_end = 3000
    for v, (rot, d, u, w) in {"F": ((90, 0, 180), (0, 1, 0), 0, 2), "B": ((90, 0, 0), (0, -1, 0), 0, 2), "R": ((90, 0, 90), (1, 0, 0), 1, 2),
                              "L": ((90, 0, -90), (-1, 0, 0), 1, 2), "T": ((0, 0, 0), (0, 0, 1), 0, 1)}.items():
        sw, sh = hi[u] - lo[u], hi[w] - lo[w]
        sc.render.resolution_x, sc.render.resolution_y = max(8, round(sw * px * 2)), max(8, round(sh * px * 2))
        cam.data.ortho_scale = max(sw, sh); cam.rotation_euler = [math.radians(a) for a in rot]; cam.location = mid + Vector(d) * 1000
        sc.render.filepath = f"{OUT}/{name}_{v}.png"; bpy.ops.render.render(write_still=True)

def pieces(parts):
    out = []
    for c, V, F in parts:
        bm = bmesh.new(); vs = [bm.verts.new(v) for v in V]
        for f in F:
            try: bm.faces.new([vs[i] for i in f])
            except ValueError: pass
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bm.verts.ensure_lookup_table(); seen = set()
        for v0 in bm.verts:
            if v0.index in seen: continue
            st, comp = [v0], []; seen.add(v0.index)
            while st:
                v = st.pop(); comp.append(v)
                for ed in v.link_edges:
                    w = ed.other_vert(v)
                    if w.index not in seen: seen.add(w.index); st.append(w)
            if len(comp) < 3: continue
            ix = {v.index: i for i, v in enumerate(comp)}
            fs = {f for v in comp for f in v.link_faces}
            out.append({"c": c, "V": [v.co.copy() for v in comp], "F": [tuple(ix[v.index] for v in f.verts) for f in fs]})
        bm.free()
    return out

def bm_from(V, F):
    bm = bmesh.new(); vs = [bm.verts.new(v) for v in V]
    for f in F:
        try: bm.faces.new([vs[i] for i in f])
        except ValueError: pass
    bm.normal_update(); return bm

def dec(V, F, n):  # malha com no maximo ~n triangulos
    ob = bpy.data.objects.new("d", mesh_of("d", V, F)); bpy.context.scene.collection.objects.link(ob)
    bm = bm_from(V, F); bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(6), verts=bm.verts, edges=bm.edges); bmesh.ops.triangulate(bm, faces=bm.faces)
    t = len(bm.faces); bm.to_mesh(ob.data); bm.free()
    if t > n:
        m = ob.modifiers.new("d", "DECIMATE"); m.ratio = n / t; m.use_collapse_triangulate = True
    V2, F2 = world_mesh(ob); bpy.data.objects.remove(ob); return V2, [f for f, _ in F2]

SUP = np.array([(x, y, z) for x in (-1, 0, 1) for y in (-1, 0, 1) for z in (-1, 0, 1) if x or y or z], float); SUP /= np.linalg.norm(SUP, axis=1)[:, None]
def hull_of(P):
    h = bmesh.new(); vs = [h.verts.new(v) for v in P]; bmesh.ops.convex_hull(h, input=vs)
    bmesh.ops.delete(h, geom=[v for v in h.verts if not v.link_faces], context="VERTS"); h.normal_update(); h.verts.index_update()
    V, F, vol = [v.co.copy() for v in h.verts], [tuple(v.index for v in f.verts) for f in h.faces], abs(h.calc_volume(signed=True))
    pl = np.array([list(f.normal) + [-f.normal.dot(f.verts[0].co)] for f in h.faces]); h.free(); return V, F, vol, pl

def frustum(P, k):  # anel de k lados embaixo e em cima: serve para tanque, torre redonda e copa
    A = np.array(P); lo, hi = A.min(0), A.max(0); out = []
    for z, band in ((lo[2], A[A[:, 2] <= lo[2] + .12 * (hi[2] - lo[2])]), (hi[2], A[A[:, 2] >= hi[2] - .12 * (hi[2] - lo[2])])):
        c = (band.min(0) + band.max(0)) / 2; h = np.maximum((band.max(0) - band.min(0)) / 2, .02)
        for i in range(k):
            a = math.tau * (i + .5) / k; m = max(abs(math.cos(math.tau * (j + .5) / k)) for j in range(k)); ms = max(abs(math.sin(math.tau * (j + .5) / k)) for j in range(k))
            out.append(Vector((c[0] + h[0] * math.cos(a) / m, c[1] + h[1] * math.sin(a) / ms, z)))
    return out

def shape(p, n, ground):
    """forma simples da peca com ate n triangulos"""
    A = np.array(p["V"]); lo, hi = A.min(0), A.max(0); d = np.maximum(hi - lo, .02); hi = lo + d
    if p["kind"] == "box":
        v = [Vector((x, y, z)) for z in (lo[2], hi[2]) for x, y in ((lo[0], lo[1]), (hi[0], lo[1]), (hi[0], hi[1]), (lo[0], hi[1]))]
        f = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)] + ([] if lo[2] < ground + .3 else [(3, 2, 1, 0)])
        return v, f
    if p["kind"] == "hull":  # o casco continua convexo: decimar sozinho amassa
        op = [hull_of(dec(p["HV"], p["HF"], max(n, 12))[0])[:3]]
        for k in (4, 6, 8):
            if 4 * k - 4 <= max(n, 12): op.append(hull_of(frustum(p["HV"], k))[:3])
        H = np.array(p["HV"]) / d; want = (H @ SUP.T).max(0)
        def err(o): return np.abs((np.array(o[0]) / d @ SUP.T).max(0) - want).mean() * 4 + abs(o[2] - p["hv"]) / p["hv"] + .002 * sum(len(f) - 2 for f in o[1])
        c = [Vector((x, y, z)) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]; op.append(hull_of(c)[:3])
        V, F, _ = min(op, key=err if NOW not in THIN else (lambda o: abs(o[2] - p["hv"]) / p["hv"] + .004 * sum(len(f) - 2 for f in o[1]))); return V, F
    return dec(p["V"], p["F"], n)

def classify(p):
    A = np.array(p["V"]); d = np.maximum(A.max(0) - A.min(0), .02); bm = bm_from(p["V"], p["F"]); vol = abs(bm.calc_volume(signed=True))
    p["area"] = sum(f.calc_area() for f in bm.faces); opened = sum(e.is_boundary for e in bm.edges) > 2; bm.free(); hv = 0
    try: p["HV"], p["HF"], hv, p["planes"] = hull_of(p["V"])
    except Exception: pass
    p["hv"] = max(hv, 1e-6); tall = d[2] > .55 * max(d[0], d[1])
    if d.min() < .06 or hv < 1e-6: p["kind"] = "box" if hv >= .8 * d.prod() or d.min() < .06 else "mesh"
    elif hv > .93 * d.prod() and (vol > .7 * hv or opened): p["kind"] = "box"
    elif vol > .6 * hv or opened and hv > .45 * d.prod() or tall and min(d[0], d[1]) > .5 * max(d[0], d[1]) and hv > .5 * d.prod(): p["kind"] = "hull"
    else: p["kind"] = "mesh"

def join(ps, occ, lo, hi, G, need):
    """junta pecas vizinhas quando a caixa (ou casco) das duas ja e quase toda cheia no modelo real: andares viram uma torre so"""
    out = []; pool = []
    for p in ps[:60]:  # peca oca (arco, galpao) entra como casco quando o miolo dela e fechado
        if p["kind"] == "mesh" and "planes" in p:
            p = {**p, "kind": "hull"}; p.pop("sil", None); p["vox"] = voxels(p, lo, hi, G)
            if (p["vox"] & occ).sum() < need * p["vox"].sum(): continue
            out.append(p)
        if p["kind"] != "mesh": pool.append(p)
    one = (hi - lo) / (np.array(DIM) - 1); SAT = np.pad(occ.reshape(DIM).cumsum(0).cumsum(1).cumsum(2), ((1, 0),) * 3); tries = 0; st = (hi - lo) / (np.array(DIM) - 1) * 1.5
    bb = lambda p: (np.min(p["V"], 0), np.max(p["V"], 0))
    while pool:
        cur = pool.pop(0); grew = False; go = True
        while go:
            go = False; a, b = bb(cur)
            for q in list(pool):
                c, d = bb(q)
                if (c > b + st).any() or (d < a - st).any(): continue
                e, f = np.minimum(a, c), np.maximum(b, d)
                n = {"c": cur["c"], "V": [Vector((x, y, z)) for x in (e[0], f[0]) for y in (e[1], f[1]) for z in (e[2], f[2])], "F": [], "kind": "box", "area": cur["area"] + q["area"]}
                (x, y, z), (X, Y, Z) = span(e, f, lo, one)
                fill = (SAT[X,Y,Z] - SAT[x,Y,Z] - SAT[X,y,Z] - SAT[X,Y,z] + SAT[x,y,Z] + SAT[x,Y,z] + SAT[X,y,z] - SAT[x,y,z]) / ((X - x) * (Y - y) * (Z - z))
                if fill < max(need, .94):
                    if fill < .35 or tries > 90: continue
                    tries += 1
                    try: V, F, hv, pl = hull_of(list(cur["V"]) + list(q["V"]))
                    except Exception: continue
                    n.update(V=V, F=F, HV=V, HF=F, hv=max(hv, 1e-6), planes=pl, kind="hull"); n["vox"] = voxels(n, lo, hi, G)
                    if (n["vox"] & occ).sum() < need * n["vox"].sum() or hv > (cur.get("hv") or 1e9) + (q.get("hv") or 1e9) * 1.0 + .25 * np.prod(f - e): continue
                pool = [x for x in pool if x is not q]; cur = n; grew = go = True; break
        if grew:
            if "vox" not in cur: cur["vox"] = voxels(cur, lo, hi, G)
            out.append(cur)
    return out

def span(a, b, lo, st):
    i0 = np.clip(np.ceil((a - lo) / st - .5 - 1e-6).astype(int), 0, np.array(DIM) - 1); return i0, np.maximum(np.clip(np.floor((b - lo) / st + .5 + 1e-6).astype(int) + 1, 0, DIM), i0 + 1)

def voxels(p, lo, hi, G):
    A = np.array(p["V"]); a, b = A.min(0), A.max(0)
    if p["kind"] == "mesh":  # peca vazada: conta so a casca
        m = np.zeros(len(G), bool); st = (hi - lo) / (np.array(DIM) - 1)
        pts = []
        for f in p["F"]:
            q = [np.array(p["V"][i]) for i in f]
            for i in range(1, len(q) - 1):
                n = int(min(24, max(1, math.ceil(max(np.linalg.norm(q[i] - q[0]), np.linalg.norm(q[i + 1] - q[0])) / st.min()))))
                pts += [q[0] + (q[i] - q[0]) * s / n + (q[i + 1] - q[0]) * t / n for s in range(n + 1) for t in range(n + 1 - s)]
        ijk = np.clip(np.round((np.array(pts) - lo) / st).astype(int), 0, np.array(DIM) - 1); m[np.ravel_multi_index(ijk.T, DIM)] = True; return m
    st = (hi - lo) / (np.array(DIM) - 1); pad = st / 2; i0, i1 = span(a, b, lo, st)
    m = np.zeros(DIM, bool); m[i0[0]:i1[0], i0[1]:i1[1], i0[2]:i1[2]] = True; m = m.reshape(-1)
    if p["kind"] == "hull" and len(p["planes"]):
        i = np.flatnonzero(m); m[i] = (G[i] @ p["planes"][:, :3].T + p["planes"][:, 3] <= pad.min()).all(1)
    return m

def view(n):
    if n.z > .35: return "T"
    if n.z < -.6: return None
    if abs(n.y) >= abs(n.x): return "F" if n.y > 0 else "B"
    return "R" if n.x > 0 else "L"
DIR = {"F": Vector((0, 1, 0)), "B": Vector((0, -1, 0)), "R": Vector((1, 0, 0)), "L": Vector((-1, 0, 0)), "T": Vector((0, 0, 1))}

def run(k):
    global DIM, NOW
    NOW = k
    e = GAME[k]; parts, info = load(e)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    P = np.array([v for _, V, _ in parts for v in V]); lo, hi = P.min(0), P.max(0); size = hi - lo
    photos(parts, k, [float(x) for x in lo], [float(x) for x in hi], min(256, max(96, 34 * math.sqrt(size.max()))) / size.max())
    json.dump([[c, [[round(x, 3) for x in v] for v in V], F] for c, V, F in parts], open(f"{OUT}/{k}_orig.json", "w"))
    ps = pieces(parts)
    for p in ps: classify(p)
    DIM = tuple(int(max(6, round((56 if k in OPEN else GRID) * s / size.max()))) for s in size)
    G = np.stack(np.meshgrid(*[np.linspace(lo[i], hi[i], DIM[i]) for i in range(3)], indexing="ij"), -1).reshape(-1, 3)
    ps.sort(key=lambda p: -p["area"]); ps = ps[:160]
    for p in ps: p["vox"] = voxels(p, lo, hi, G)
    occ = np.logical_or.reduce([p["vox"] for p in ps]); shp = lambda m: m.reshape(DIM)
    # miolo fechado (tampado em cima e em 3 dos 4 lados) conta como cheio
    q = shp(occ); seen = lambda ax, up: (np.flip(np.cumsum(np.flip(q, ax), ax), ax) if up else np.cumsum(q, ax)) > 0
    solid = (q | (seen(2, True) & (seen(0, True).astype(int) + seen(0, False) + seen(1, True) + seen(1, False) >= 3))).reshape(-1)
    if k in OPEN: solid = occ
    sil = lambda m: [shp(m).any(1), shp(m).any(0), shp(m).any(2)]
    FS = sil(occ); full = [x.sum() for x in FS]; W = (.35, .3, .12); total = solid.sum()
    allV, allF = [], []
    for _, V, F in parts: b = len(allV); allV += V; allF += [tuple(i + b for i in f) for f in F]
    res = {"k": k, "lo": [float(x) for x in lo], "hi": [float(x) for x in hi], "src": sum(len(f) - 2 for f in allF), "err": info, "lv": {}}
    for lv, (bud, per, mn, need) in BUDGET.items():
        if lv != "Det" and k in THIN: res["lv"][lv] = res["lv"]["Det"]; continue
        got = np.zeros(len(G), bool); left = ps + join(ps, solid, lo, hi, G, need); used = 0; V, F = [], []; pick = []
        while left:
            now = sil(got)
            def gain(p):
                m = p["vox"]; new = (m & ~got).sum()
                if not new: return 0
                over = sum(w * (x & ~f & ~y).sum() / t for w, x, y, f, t in zip(W, p["sil"], now, FS, full))
                return sum(w * (x & ~y & f).sum() / t for w, x, y, f, t in zip(W, p["sil"], now, FS, full)) + .23 * (m & ~got & solid).sum() / total - 2.5 * over
            for p in left:
                if "sil" not in p: p["sil"] = sil(p["vox"])
            best = max(left, key=gain)
            if gain(best) < mn: break
            left = [p for p in left if p is not best]
            v, f = shape(best, per if best["kind"] != "mesh" else max(per, int(bud * .7)), lo[2])
            t = sum(len(q) - 2 for q in f)
            if used and used + t > bud * 1.15: continue
            got |= best["vox"]; used += t; pick.append((best, v, f))
        # so conta como tampa o que ficou na versao simples: o que sumiu (telha, toldo) continua pintado na foto
        TV, TF = [], []
        for _, v, f in pick: b = len(TV); TV += v; TF += [tuple(i + b for i in q) for q in f]
        tree = BVHTree.FromPolygons(TV, TF); size3 = size.max()
        for best, v, f in pick:
            b = len(V); V += [list(x) for x in v]
            for q in f:
                a = [Vector(v[i]) for i in q]; n = (a[1] - a[0]).cross(a[2] - a[0])
                if n.length < 1e-9: continue
                n.normalize(); w = view(n)
                if w:
                    mid = sum(a, Vector()) / len(a); pts = [mid] + [mid.lerp(x, .7) for x in a]
                    hid = sum(tree.ray_cast(x + DIR[w] * max(.05, size3 * .004), DIR[w])[0] is not None for x in pts)
                    if hid * 2 > len(pts) if w == "T" else hid == len(pts): w = None
                F.append([[i + b for i in q], w or [round(x * 255) for x in best["c"]]])
        res["lv"][lv] = {"V": V, "F": F, "tri": used, "cob": round(float((got & occ).sum() / total), 2)}
    json.dump(res, open(f"{OUT}/{k}.json", "w"))
    print("OK", k, res["src"], {l: (x["tri"], x["cob"]) for l, x in res["lv"].items()}, info, flush=True)

s = open(os.path.join(ROOT, "src/shared/Config/MeshModelsConfig.luau"), encoding="utf8").read()
MODELS = {m.group(1): m.group(2) for m in re.finditer(r"\n\t(\w+) = \{(.*?)\n\t\},", s, re.S)}
for i, k in enumerate(sorted(x for x in GAME if not x.endswith("Slim") or x == "ConventionCenterSlim")):
    if (ONLY and k not in ONLY) or (not ONLY and i % int(PARTS) != int(PART)): continue
    try: run(k)
    except Exception: print("ERRO", k, traceback.format_exc().splitlines()[-3:], flush=True)
