# Modelos de PERTO com o minimo de triangulos sem mudar o desenho.
# Cada peca solta vira a forma mais simples cujo desvio da original fica abaixo de uma tolerancia (studs);
# depois saem as faces que ninguem ve (enterradas em outra peca). Uma malha por cor, como hoje.
# Uso: blender -b --factory-startup -P assets/perto/otimizar.py -- <saida> <fatia> <fatias> [modelos...]
import bpy, bmesh, sys, os, json, math, re, traceback
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
OUT, PART, PARTS, *ONLY = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__)); LOD = os.path.join(HERE, "..", "lod")
code = open(os.path.join(LOD, "gerar.py"), encoding="utf8").read()
sys.argv = sys.argv[:sys.argv.index("--") + 1] + [OUT, "0", "1"]
G = {"__file__": os.path.join(LOD, "gerar.py"), "__name__": "gerar"}
exec(compile(code[:code.index("def dec(")], "gerar", "exec"), G)   # load, pieces, bm_from, mesh_of, world_mesh
G["SHARED"].append("bank-event/DisasterEvolution_BankEvents.blend")
CENA = json.load(open(os.path.join(HERE, "cena.json"))); LODGAME = G["GAME"]
cfg = open(os.path.join(HERE, "..", "..", "src/shared/Config/MeshModelsConfig.luau"), encoding="utf8").read().replace("\r", "")
MODELS = {m.group(1): m.group(2) for m in re.finditer(r"\n\t(\w+) = \{(.*?)\n\t\},", cfg, re.S)}
nums = lambda t: [float(x) for x in t.split(",") if x.strip()]
FINE = {"Barrel": .3, "MegaStadium": .25}  # detalhe colado na parede: tolerancia menor
CLEAR = {"Water", "Ice", "TowerGlass"}
TOL = lambda size: min(max(size * .0045, .018), .06)

# world_mesh que guarda o sombreado: um vertice por canto e, em NORM, as normais na mesma ordem
from mathutils import Matrix
from mathutils.interpolate import poly_3d_calc
NORM = []
def world_mesh(o):
    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh(); M = o.matrix_world; T = M.to_3x3().inverted_safe().transposed()
    V, F, by = [], [], {}
    for p in me.polygons:
        n = len(V); V += [M @ me.vertices[i].co for i in p.vertices]; F.append((tuple(range(n, len(V)))[::-1 if M.determinant() < 0 else 1], p.material_index))
        by.setdefault(p.material_index, []).extend((T @ me.corner_normals[l].vector).normalized() for l in p.loop_indices)
    ev.to_mesh_clear(); NORM.append(list(by.values())); return V, F
plain_mesh = G["world_mesh"]; G["world_mesh"] = world_mesh

def load(k, e):
    """[(rotulo, V, F, normais por vertice ou None)] no espaco (x, -z do jogo, y do jogo)"""
    NORM.clear()
    if e[0] == "M":
        want = {m.group(1): (nums(m.group(2)), nums(m.group(3))) for m in re.finditer(r'Role = "(\w+)".*?Size = \{(.*?)\}.*?Center = \{(.*?)\}', MODELS[e[1]], re.S)}
        src = re.search(r'Mesh = "M_([A-Za-z0-9]+)_', MODELS[e[1]]).group(1)
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", "blender", src + ".glb"))
        got = {}
        for o in bpy.context.scene.objects:
            if o.type == "MESH":
                V, F = G["world_mesh"](o); got[o.name.split("_", 2)[2].split(".")[0]] = (np.array(V), [f for f, _ in F], [n for g in NORM.pop() for n in g])
        extra, falta = set(got) - set(want), set(want) - set(got)
        ext = lambda P: np.sort(P.max(0) - P.min(0))
        for r in sorted(extra):     # cor renomeada no jogo depois do GLB: casa pelo tamanho
            if falta: q = min(falta, key=lambda q: np.abs(ext(got[r][0]) - np.sort(want[q][0])).sum()); falta.discard(q); got[q] = got.pop(r)
        assert set(got) == set(want), ("papeis", set(got) ^ set(want))
        best = None
        for s in (1, -1):
            err = 0
            for r, (S, C) in want.items():
                P = got[r][0] * (s, s, 1); lo = np.array([C[0] - S[0] / 2, -C[2] - S[2] / 2, C[1] - S[1] / 2]); err += np.abs(P.min(0) - lo).sum() + np.abs(P.max(0) - lo - (S[0], S[2], S[1])).sum()
            if best is None or err < best[0]: best = (err, s)
        out = []
        for r, (S, C) in want.items():      # encaixa na caixa exata do jogo
            P = got[r][0] * (best[1], best[1], 1); lo, hi = P.min(0), P.max(0); s = np.array([S[0], S[2], S[1]]); c = np.array([C[0], -C[2], C[1]])
            out.append((r, [Vector(v) for v in (P - (lo + hi) / 2) / np.maximum(hi - lo, 1e-6) * s + c], got[r][1], [Vector((n.x * best[1], n.y * best[1], n.z)) for n in got[r][2]]))
        return out, round(best[0] / len(want), 3)
    if e[0] == "P":
        parts, info = G["load"]({"src": "P", "k": k, "parts": [[p[0], p[1], p[2], p[3]] for p in e[2]]}); lab = lambda c: "%02x%02x%02x" % tuple(round(x * 255) for x in c)
        R = Matrix.Rotation(info[1] * math.pi / 2, 3, "Z"); ns = [[R @ n for n in g] for o in NORM for g in o]; assert [len(n) for n in ns] == [len(V) for _, V, _ in parts], "normais"
    else:
        L = LODGAME[k]; first = {}
        for p in L["parts"]: first.setdefault(p[1] if isinstance(p[1], str) else p[1][0], p[0])
        L = dict(L, parts=[[p[0], p[1] if isinstance(p[1], str) else p[1][0], *p[2:]] for p in L["parts"]])
        parts, info = G["load"](L); parts = [(p[0], V, F) for p, (c, V, F) in zip(L["parts"], parts)]; lab = lambda c: c; ns = [None] * len(parts)
    by = {}
    for (c, V, F), N in zip(parts, ns):
        a = by.setdefault(lab(c), ([], [], [])); n = len(a[0]); a[0].extend(V); a[1].extend(tuple(i + n for i in f) for f in F); a[2].extend(N or [])
    return [(c, V, F, N or None) for c, (V, F, N) in by.items()], info

tris = lambda F: sum(len(f) - 2 for f in F)
def cloud(V, F):
    P = list(V)
    for f in F:
        c = sum((V[i] for i in f), Vector()) / len(f); P.append(c); P += [(V[a] + V[b]) / 2 for a, b in zip(f, f[1:] + f[:1])]
    return P
def far(V, F, W, H, tol):
    """maior distancia entre as duas superficies; para assim que passa de tol"""
    for A, B, X, Y in ((V, F, W, H), (W, H, V, F)):
        t = BVHTree.FromPolygons(X, Y)
        for p in cloud(A, B):
            d = t.find_nearest(p)[3]
            if d is None or d > tol: return False
    return True
def clean(bm, ang=1.):
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(ang), verts=bm.verts, edges=bm.edges); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS"); bm.verts.index_update()
def take(bm):
    bm.verts.index_update(); r = [v.co.copy() for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free(); return r

def convex_simpler(V, F, tol, top):
    """interseccao dos K maiores planos com a caixa da peca"""
    A = np.array(V); lo, hi = A.min(0), A.max(0); bm = G["bm_from"](V, F); clean(bm, 3)
    pl = sorted(((f.calc_area(), f.normal.copy(), f.verts[0].co.copy()) for f in bm.faces), key=lambda t: -t[0]); bm.free()
    pl = [p for p in pl if max(abs(x) for x in p[1]) < .9999]
    for K in [0, 1, 2, 3, 4, 5, 6, 8, 10, 12, 16, 20]:
        if K > len(pl): break
        if 0 < K < len(pl) and pl[K][0] > pl[K - 1][0] * .97: continue   # so corta chanfros aos pares/quartetos: metade deles entorta a peca
        b = bmesh.new(); bmesh.ops.create_cube(b, size=1)
        for v in b.verts: v.co = Vector([(v.co[i] + .5) * max(hi[i] - lo[i], 1e-4) + lo[i] for i in range(3)])
        for _, n, p in pl[:K]:
            r = bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], plane_co=p, plane_no=n, clear_outer=True, dist=1e-5)
            es = [x for x in r["geom_cut"] if isinstance(x, bmesh.types.BMEdge) and x.is_boundary]
            if es: bmesh.ops.edgenet_fill(b, edges=es)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-4); b.normal_update(); bmesh.ops.recalc_face_normals(b, faces=b.faces)
        if len(b.faces) < 4: b.free(); continue
        W, H = take(b)
        if tris(H) >= top: return None
        if far(V, F, W, H, tol): return W, H
    return None

def unit(V, F):
    N = np.array([fnormal([V[i] for i in f]) for f in F]); l = np.linalg.norm(N, axis=1); return N[l > 1e-7] / l[l > 1e-7][:, None]
def same_slopes(O, W, H):   # nenhuma face nova pode ter uma inclinacao que a peca nao tinha
    return len(H) and (unit(W, H) @ O.T).max(1).min() > .98
def decimate(V, F, n):
    ob = bpy.data.objects.new("d", G["mesh_of"]("d", V, F)); bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("d", "DECIMATE"); m.ratio = min(1, n / tris(F)); m.use_collapse_triangulate = True
    W, H = plain_mesh(ob); me = ob.data; bpy.data.objects.remove(ob); bpy.data.meshes.remove(me); return W, [f for f, _ in H]

memo = {}
def simpler(V, F, tol):
    A = np.array(V); c = (A.min(0) + A.max(0)) / 2; key = (len(V), round(tol, 3), tuple(np.round(np.sort((A - c).ravel()), 2)[::3]))
    # peca igual em outro lugar: reaproveita
    if key in memo:
        A0, W, H = memo[key]
        if A0.shape == A.shape and np.abs((A - c) - A0).max() < .002: return [w + Vector(c) for w in W], H
    bm = G["bm_from"](V, F); vol = abs(bm.calc_volume()); closed = all(e.is_manifold for e in bm.edges)
    h = bm.copy(); r = bmesh.ops.convex_hull(h, input=h.verts); bmesh.ops.delete(h, geom=[f for f in h.faces if f not in set(x for x in r["geom"] if isinstance(x, bmesh.types.BMFace))], context="FACES"); hv = abs(h.calc_volume()); h.free()
    clean(bm); base = take(bm); best = base if tris(base[1]) <= tris(F) and far(V, F, *base, tol) else (V, F)
    if closed and hv > 0 and vol / hv > .985:
        w = convex_simpler(V, F, tol, tris(best[1]))
        if w: best = w
    if tris(best[1]) > 12:
        lo, hi, B, O = 4, tris(best[1]), best, unit(V, F)
        for _ in range(7):
            if hi - lo < 2: break
            mid = (lo + hi) // 2; W, H = decimate(*B, mid)
            if len(H) >= 4 and far(V, F, W, H, tol) and same_slopes(O, W, H):
                hi = min(mid, tris(H)); best = (W, H) if tris(H) < tris(best[1]) else best
            else: lo = mid
    memo[key] = (A - c, [w - Vector(c) for w in best[0]], best[1]); return best

DIRS = []
for i in range(48):
    z = 1 - (i + .5) / 24; a = i * 2.39996; DIRS.append(Vector((math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z)))
def triangles(V, F):
    bm = G["bm_from"](V, F); bmesh.ops.triangulate(bm, faces=bm.faces); return take(bm)
def drop_hidden(groups, size):
    groups = [(c, *triangles(V, F)) for c, V, F in groups]      # face grande ou torta: cada triangulo e testado sozinho
    AV, AF = [], []
    for c, V, F in groups:
        if c in CLEAR: continue
        n = len(AV); AV += V; AF += [tuple(i + n for i in f) for f in F]
    tree = BVHTree.FromPolygons(AV, AF); out = []
    for c, V, F in groups:
        keep = []
        for f in F:
            P = [V[i] for i in f]; n = Vector()
            for a, b in zip(P, P[1:] + P[:1]): n += a.cross(b)
            if n.length < 1e-9: continue
            n.normalize(); m = sum(P, Vector()) / len(P)
            k = max(4, min(14, math.ceil(max((a - b).length for a, b in zip(P, P[1:] + P[:1])) / .5)))
            S = [m] + [m.lerp((P[0] * i + P[1] * j + P[2] * (k - i - j)) / k, .97) for i in range(k + 1) for j in range(k + 1 - i)]
            for n, g in ((n, f), (-n, f[::-1])):    # so o verso aparece = a fonte veio com a face virada
                if any(d.dot(n) > .05 and tree.ray_cast(p + n * .004, d, size * 3)[0] is None for p in S for d in DIRS): keep.append(g); break
        used = sorted({i for f in keep for i in f}); ix = {v: i for i, v in enumerate(used)}
        out.append((c, [V[i] for i in used], [tuple(ix[i] for i in f) for f in keep]))
    return [g for g in out if g[2]]

def fnormal(P):
    n = Vector()
    for a, b in zip(P, P[1:] + P[:1]): n += a.cross(b)
    return n
class Shade:
    """sombreado original em qualquer ponto da superficie"""
    def __init__(s, V, F, N):
        s.V, s.F, s.N = V, F, N; s.t = BVHTree.FromPolygons(V, F); s.D = [sum((N[i] for i in f), Vector()).normalized() for f in F]
    def at(s, p, n, tol):
        d = s.t.find_nearest(p)[3]; best = None
        for q, _, i, e in s.t.find_nearest_range(p, d + tol):
            k = s.D[i].dot(n) - (e - d) / tol * .15
            if best is None or k > best[0]: best = (k, i, q)
        f = s.F[best[1]]
        if s.D[best[1]].dot(n) < .5: return n
        w = poly_3d_calc([s.V[i] for i in f], best[2]); m = sum((s.N[i] * x for i, x in zip(f, w)), Vector())
        return m.normalized() if m.length > 1e-6 and m.normalized().dot(n) > .2 else n

def run(k):
    e = CENA[k]; raw, info = load(k, e); A = np.array([v for _, V, _, _ in raw for v in V]); size = float((A.max(0) - A.min(0)).max()); tol = TOL(size) * FINE.get(k, 1); memo.clear()
    t0 = sum(tris(F) for _, _, F, _ in raw); new, shade = [], {}
    for c, V, F, N in raw:
        W, H = [], []; sh = shade[c] = N and Shade(V, F, N)
        for p in G["pieces"]([(c, V, F)]):
            v, f = simpler(p["V"], p["F"], tol)
            if not sh:
                bm = G["bm_from"](v, f); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); v, f = take(bm)
            n = len(W); W += v; H += [tuple(i + n for i in q) for q in f]
        new.append((c, W, H))
    t1 = sum(tris(F) for _, _, F in new); new = drop_hidden(new, size); t2 = sum(tris(F) for _, _, F in new); full = []
    for c, V, F in new:
        L = []
        for f in F:
            P = [V[i] for i in f]; n = fnormal(P).normalized(); m = sum(P, Vector()) / len(P)
            # face que por dentro ja era lisa fica lisa (o chanfro que saiu nao pode arredondar a caixa)
            flat = not shade[c] or all(shade[c].at(p.lerp(m, t), n, tol).dot(n) > .9995 for p in P for t in (.55, .8))
            L.append([n if flat else shade[c].at(p.lerp(m, .03), n, tol) for p in P])
        full.append((c, V, F, L))
    old = [(c, V, F, [[N[i] for i in f] for f in F] if N else [[fnormal([V[i] for i in f]).normalized()] * len(f) for f in F]) for c, V, F, N in raw]
    dump = lambda gs: [[c, [[round(x, 4) for x in v] for v in V], [list(f) for f in F], [[[round(x, 3) for x in n] for n in l] for l in L]] for c, V, F, L in gs]
    json.dump({"k": k, "src": e[0], "tol": tol, "tri": [t0, t1, t2], "old": dump(old), "new": dump(full)}, open(f"{OUT}/{k}.json", "w")); print("OK", k, t0, t1, t2, info, flush=True)

done = set(); todo = []
for k in sorted(CENA):
    n = CENA[k][1] if CENA[k][0] == "M" else k
    if n in done: continue
    done.add(n); todo.append(n if n in CENA else k)
for i, k in enumerate(todo):
    if (ONLY and k not in ONLY) or (not ONLY and i % int(PARTS) != int(PART)) or (not ONLY and os.path.exists(f"{OUT}/{k}.json")): continue
    try: run(k)
    except Exception as x: print("ERRO", k, repr(x)[:200], traceback.format_exc()[-300:].replace("\n", " / "), flush=True)
