# Disaster Evolution - malhas de VFX das skills 09-14 (low poly, flat, 1 material).
# Rodar dentro do Blender: exec(open(r"...\skillvfx.py").read())
# Gera 7 pecas, exporta GLB (Y-up), previews PNG e pieces.json na pasta deste script.
import bpy, bmesh, math, random, json, os
from mathutils import Vector, Matrix

OUT = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\SkillVfx"
PREV = os.path.join(OUT, "preview")
os.makedirs(PREV, exist_ok=True)


def hex_rgba(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]  # sRGB -> linear
    return (c[0], c[1], c[2], 1.0)


# ---------- helpers ----------
def frame(tangent, up_ref):
    t = tangent.normalized()
    side = t.cross(up_ref)
    if side.length < 1e-6:
        side = t.cross(Vector((0, 1, 0)))
    side.normalize()
    up = side.cross(t).normalized()
    return side, up


def ring_at(p, tangent, up_ref, shape, roll=0.0):
    """shape: lista de (s, u) no plano da secao; roll gira a secao."""
    side, up = frame(tangent, up_ref)
    c, s = math.cos(roll), math.sin(roll)
    out = []
    for a, b in shape:
        x, y = a * c - b * s, a * s + b * c
        out.append(p + side * x + up * y)
    return out


def loft(bm, rings, cap_start=True, tip=None, cap_end=False):
    vrings = [[bm.verts.new(v) for v in r] for r in rings]
    n = len(rings[0])
    for r0, r1 in zip(vrings, vrings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    if cap_start:
        bm.faces.new(list(reversed(vrings[0])))
    if tip is not None:
        tv = bm.verts.new(tip)
        last = vrings[-1]
        for i in range(n):
            bm.faces.new((last[i], last[(i + 1) % n], tv))
    elif cap_end:
        bm.faces.new(vrings[-1])


def path_loft(bm, pts, shapes, up_ref, tip=None, rolls=None, cap_start=True):
    rings = []
    for i, p in enumerate(pts):
        a = pts[max(i - 1, 0)]
        b = pts[min(i + 1, len(pts) - 1)]
        rings.append(ring_at(p, b - a, up_ref, shapes[i], rolls[i] if rolls else 0.0))
    loft(bm, rings, cap_start=cap_start, tip=tip)


def ngon(n, r, sy=1.0, jitter=0.0, rng=None, phase=0.0):
    out = []
    for k in range(n):
        a = phase + 2 * math.pi * k / n
        rr = r * (1 + (rng.uniform(-jitter, jitter) if rng else 0))
        out.append((math.cos(a) * rr, math.sin(a) * rr * sy))
    return out


def rect(w, h, z0=0.0):
    return [(-w / 2, z0), (w / 2, z0), (w / 2, z0 + h), (-w / 2, z0 + h)]


def hull_rock(bm, center, size, npts, rng, rmin=0.8):
    pts = []
    for _ in range(npts):
        v = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        v *= rng.uniform(rmin, 1.0)
        pts.append(bm.verts.new(center + Vector((v.x * size[0], v.y * size[1], v.z * size[2]))))
    res = bmesh.ops.convex_hull(bm, input=pts)
    for g in res.get("geom_interior", []) + res.get("geom_unused", []):
        if isinstance(g, bmesh.types.BMVert) and g.is_valid:
            bm.verts.remove(g)


def finish(name, bm, color, origin="base", smooth=False):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]; zs = [v.co.z for v in bm.verts]
    if origin == "base":  # centro XY, chao em z=0
        off = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, min(zs)))
        for v in bm.verts:
            v.co -= off
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    mat = bpy.data.materials.get(name + "_Mat") or bpy.data.materials.new(name + "_Mat")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_rgba(color)
    bsdf.inputs["Roughness"].default_value = 0.9
    mat.diffuse_color = hex_rgba(color)
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# ---------- pecas ----------
def ash_cloud():
    rng = random.Random(9)
    bm = bmesh.new()
    # (centro, raio, escala xyz, subdiv): camada de baixo larga e achatada + bolotas no topo, bem sobrepostas
    wide, puff = (1.2, 1.1, 0.75), (1.0, 1.0, 0.9)
    lobes = [((x, y, 0.7), r, wide, 2) for x, y, r in  # fileira de baixo, larga
             [(-1.7, 0.1, 0.72), (-0.85, -0.15, 0.85), (0.0, 0.1, 0.9), (0.85, -0.1, 0.85), (1.7, 0.15, 0.72)]]
    lobes += [((x, y, 1.25), r, puff, 2) for x, y, r in  # meio
              [(-1.15, 0.25, 0.7), (-0.35, -0.25, 0.8), (0.45, 0.25, 0.8), (1.2, -0.2, 0.68)]]
    lobes += [((-0.5, 0.0, 1.75), 0.58, puff, 2), ((0.45, -0.05, 1.8), 0.55, puff, 2)]  # topo
    floor = 0.3
    for (c, r, s, sub) in lobes:
        res = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        for v in res["verts"]:
            co = v.co * rng.uniform(0.97, 1.03)
            co = Vector((co.x * s[0], co.y * s[1], co.z * s[2]))
            co += Vector(c)
            co.z = max(co.z, floor)  # base plana comum a todos os lobos
            v.co = co
    # funde os lobos numa casca so (voxel remesh) e reduz para ~880 tris: sem bolas soltas visiveis
    me = bpy.data.meshes.new("_ash_tmp")
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("_ash_tmp", me)
    bpy.context.scene.collection.objects.link(ob)
    rm = ob.modifiers.new("remesh", "REMESH")
    rm.mode, rm.voxel_size = "VOXEL", 0.08
    dg = bpy.context.evaluated_depsgraph_get()
    tris = 2 * len(ob.evaluated_get(dg).data.polygons)  # remesh gera quads
    dc = ob.modifiers.new("decimate", "DECIMATE")
    dc.ratio = 880 / tris
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    bm = bmesh.new()
    bm.from_mesh(ev.to_mesh())
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(me)
    zmin = min(v.co.z for v in bm.verts)
    for v in bm.verts:
        v.co.z = max(v.co.z, zmin + 0.04)  # decimate entorta a base; aplaina de novo
    return finish("AshCloud", bm, "#5C5C5E", smooth=True)


def maelstrom_spiral():
    bm = bmesh.new()
    N = 64
    pts, shapes = [], []
    for i in range(N):
        t = i / (N - 1)
        ang = t * 2 * 2 * math.pi
        r = 2.5 - 2.25 * t
        z = 0.06 + 0.05 * math.sin(t * 9 * math.pi)  # leve ondulacao
        pts.append(Vector((math.cos(ang) * r, math.sin(ang) * r, z)))
        w = 0.75 * (1 - t) ** 0.7 + 0.04
        h = 0.08 + 0.12 * (1 - t)
        shapes.append(rect(w, h, -h / 2))
    tip = pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.25
    path_loft(bm, pts, shapes, Vector((0, 0, 1)), tip=tip)
    return finish("MaelstromSpiral", bm, "#00A896")


def coral_cluster():
    rng = random.Random(11)
    bm = bmesh.new()
    up = Vector((1, 0, 0))
    S = 5  # lados de cada galho

    def grow(p, d, L, r, depth):
        """galho com 3 aneis; bifurca ate depth=0, onde a ponta engrossa e fecha."""
        d = d.normalized()
        side, _ = frame(d, up)
        mid = p + d * (L * 0.5) + side * (L * rng.uniform(-0.08, 0.08))
        end = p + d * L
        ph = rng.uniform(0, 1)
        if depth == 0:  # ponta: bulbo mais grosso + bico curto (arredondado/afiado)
            shapes = [ngon(S, r, phase=ph), ngon(S, r * 0.9, phase=ph), ngon(S, r * 1.25, phase=ph)]
            path_loft(bm, [p, mid, end], shapes, up, tip=end + d * r * rng.uniform(1.2, 2.2), cap_start=False)
            return
        rings = [ring_at(q, d, up, ngon(S, rr, phase=ph)) for q, rr in ((p, r), (mid, r * 0.88), (end, r * 0.8))]
        loft(bm, rings, cap_start=False, cap_end=True)
        n = 3 if (depth >= 2 and rng.random() < 0.35) else 2
        a0 = rng.uniform(0, 2 * math.pi)
        for k in range(n):
            a = a0 + 2 * math.pi * k / n
            spread = rng.uniform(0.45, 0.7)
            cd = d + Vector((math.cos(a), math.sin(a), 0)) * spread
            cd.z = max(cd.z, 0.45)  # sempre crescendo para cima
            grow(end - d * r * 0.3, cd, L * rng.uniform(0.72, 0.85), r * 0.72, depth - 1)

    # (x, y, comprimento, raio, profundidade): tronco principal + 2 menores
    for (x, y, L, r, dep) in [(0.0, 0.0, 1.35, 0.34, 3), (0.95, 0.55, 1.0, 0.26, 2), (-0.9, -0.45, 1.05, 0.27, 2)]:
        d = Vector((x * 0.25 + rng.uniform(-0.1, 0.1), y * 0.25 + rng.uniform(-0.1, 0.1), 1))
        grow(Vector((x, y, -0.15)), d, L, r, dep)
    # rochas escuras: lasca alta, laje chata, bloco robusto (poucos pontos = facetas grandes)
    for (c, s, n) in [((1.3, -0.8, 0.5), (0.5, 0.45, 0.8), 12), ((-1.4, 0.7, 0.2), (0.9, 0.7, 0.4), 13),
                      ((0.3, 1.3, 0.35), (0.7, 0.62, 0.6), 14)]:
        hull_rock(bm, Vector(c), s, n, rng, rmin=0.85)
    return finish("CoralCluster", bm, "#E75436")


def wind_ribbon():
    bm = bmesh.new()
    N = 26
    for band, (dy, dz, ph, sc) in enumerate([(0.45, 0.35, 0.0, 1.0), (-0.45, 0.0, 0.35, 0.92)]):
        pts, shapes, rolls = [], [], []
        for i in range(N):
            t = i / (N - 1)
            x = (t - 0.5) * 5.0 * sc
            y = 0.7 * math.sin(2 * math.pi * t + ph) * (0.6 + 0.4 * t) + dy
            z = 0.9 * math.sin(math.pi * t) + dz
            pts.append(Vector((x, y, z)))
            w = 0.62 * math.sin(math.pi * t) ** 0.8 + 0.02
            shapes.append(rect(w, 0.06, -0.03))
            rolls.append(0.7 * math.sin(2 * math.pi * t + ph))
        tip = pts[-1] + (pts[-1] - pts[-2]) * 0.6
        path_loft(bm, pts, shapes, Vector((0, 0, 1)), tip=tip, rolls=rolls)
    return finish("WindRibbon", bm, "#80DEEA")


def obsidian_fang():
    bm = bmesh.new()
    rng = random.Random(13)
    # cristal: 9 lados irregulares; cada anel gira meio passo (losangos) e varia o raio = facetas grandes,
    # cada uma com normal bem diferente da vizinha
    # secao de cristal: hexagono com aresta em cima e embaixo (a = Z, b = Y); lados chatos e largos
    sec = [(1.0, 0.0), (0.45, 0.85), (-0.4, 0.8), (-1.0, 0.0), (-0.45, -0.8), (0.4, -0.85)]
    HZ, WY = 0.95, 0.62  # altura (Z) x largura (Y): lamina larga e robusta
    L = 4.6

    def center(t):  # corpo quase reto que curva para cima/tras; a ponta recurva mais forte
        return Vector((L * t * (1 - 0.1 * t ** 3), 0, 0.55 * t ** 2.2 + 0.75 * t ** 6))

    # poucos aneis = facetas longas; cada anel com leve deslocamento/escala = cada faceta com normal propria
    ts = [0.0, 0.12, 0.27, 0.43, 0.59, 0.74, 0.87]
    pts, shapes, rolls = [], [], []
    for t in ts:
        pts.append(center(t))
        r = (0.55 + 0.45 * min(t / 0.27, 1) ** 0.6) * (1 - max(t - 0.27, 0) / 0.73) ** 0.7  # base grossa
        shapes.append([(a * r * HZ * rng.uniform(0.88, 1.1), b * r * WY * rng.uniform(0.88, 1.1)) for a, b in sec])
        rolls.append(0.35 * t + rng.uniform(-0.08, 0.08))  # leve torcao de cristal
    path_loft(bm, pts, shapes, Vector((0, 1, 0)), tip=center(1.0), rolls=rolls)
    # fundo lapidado em ponta (gema): a tampa vira piramide
    n = len(sec)
    cap = [f for f in bm.faces if len(f.verts) == n][0]
    back = bmesh.ops.poke(bm, faces=[cap])["verts"][0]
    back.co = center(0.0) + Vector((-0.55, 0, -0.05))
    # chanfro nas arestas longas do cristal: filete fino que pega luz (o "brilho de aresta" do concept)
    bm.verts.index_update()
    ridge = [e for e in bm.edges if all(v.index < n * len(ts) for v in e.verts)
             and e.verts[0].index // n != e.verts[1].index // n]
    bmesh.ops.bevel(bm, geom=ridge, offset=0.05, segments=1, affect="EDGES", profile=0.5)
    return finish("ObsidianFang", bm, "#2C1A3D", origin="keep")


def magma_fissure():
    rng = random.Random(14)
    bm = bmesh.new()
    H = 0.05
    up = Vector((0, 0, 1))
    loft(bm, [[Vector((math.cos(a) * 0.45, math.sin(a) * 0.45, z)) for a in [2 * math.pi * k / 8 for k in range(8)]] for z in (0, H)],
         cap_start=True, cap_end=True)

    def crack(start, ang, length, w0, segs):
        pts, shapes = [], []
        p = start.copy()
        for i in range(segs):
            t = i / segs
            pts.append(p.copy())
            shapes.append(rect(w0 * (1 - 0.8 * t), H, 0))
            a = ang + rng.uniform(-0.35, 0.35)
            p += Vector((math.cos(a), math.sin(a), 0)) * (length / segs)
        path_loft(bm, pts, shapes, up, tip=Vector((p.x, p.y, H / 2)))
        return pts

    for k in range(8):
        ang = 2 * math.pi * k / 8 + rng.uniform(-0.15, 0.15)
        L = rng.uniform(2.1, 2.7)
        pts = crack(Vector((math.cos(ang) * 0.3, math.sin(ang) * 0.3, 0)), ang, L, 0.28, 5)
        bp = pts[rng.choice([2, 3])]
        crack(bp, ang + rng.choice([-1, 1]) * rng.uniform(0.5, 0.9), L * 0.4, 0.14, 2)
    return finish("MagmaFissure", bm, "#FF4500")


def magma_rock():
    rng = random.Random(15)
    bm = bmesh.new()
    hull_rock(bm, Vector((0, 0, 0)), (2.0, 1.6, 1.3), 110, rng, rmin=0.93)
    # cortes planos = facetas grandes de pedra lascada
    for _ in range(5):
        n = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        d = rng.uniform(0.75, 1.0)
        for v in bm.verts:
            k = Vector((v.co.x / 2.0, v.co.y / 1.6, v.co.z / 1.3)).dot(n)
            if k > d:
                v.co -= Vector((n.x * 2.0, n.y * 1.6, n.z * 1.3)) * (k - d)
    return finish("MagmaRock", bm, "#57534E")


# ---------- skill 01: Breeze - Wind Burst ----------
def cup(w, th, c):
    """secao de fita levemente concava (borda levantada): le melhor como vento que 'enrola'."""
    return [(-w / 2, c + th), (0, th), (w / 2, c + th), (w / 2, c), (0, 0), (-w / 2, c)]


def wind_burst_arc():
    bm = bmesh.new()

    # gancho: integra a direcao; atras curva leve para -Y (S), na frente vira forte para +Y e recurva (crista)
    K = 200
    path = [Vector((0, 0, 0))]
    for k in range(K):
        t = (k + 0.5) / K
        a = -0.35 + 0.25 * t + 2.3 * t ** 3.2
        path.append(path[-1] + Vector((math.cos(a), math.sin(a), 0)) * (5.6 / K))

    def center(t):
        return path[min(int(round(t * K)), K)].copy()

    # (t0, t1, desvio lateral, z, largura max, espessura, aneis, torcao): meio grosso/longo, fora finas/curtas
    for (t0, t1, off, z0, wm, th, n, tw) in [(0.0, 1.0, 0.0, 0.25, 0.95, 0.07, 24, 0.25),
                                              (0.18, 0.93, 0.55, 0.36, 0.42, 0.04, 14, 0.6),
                                              (0.06, 0.78, -0.5, 0.1, 0.36, 0.04, 14, -0.5)]:
        pts, shapes, rolls = [], [], []
        for i in range(n):
            u = i / (n - 1)
            t = t0 + (t1 - t0) * u
            p, q = center(t), center(min(t + 0.01, 1.0) if t < 1.0 else t)
            d = (q - p) if t < 1.0 else (p - center(t - 0.01))
            nrm = Vector((-d.y, d.x, 0)).normalized()
            p = p + nrm * off * (0.6 + 0.4 * math.sin(math.pi * u))  # fitas se abrem no meio
            p.z = z0 + 0.12 * math.sin(math.pi * u)
            w = wm * math.sin(math.pi * u ** 1.5) ** 0.75 + 0.03  # mais larga a ~60%: corpo na frente, rabo fino
            shapes.append(cup(w, th, 0.12 * w))
            rolls.append(tw * math.sin(math.pi * u))
            pts.append(p)
        tip = pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.3
        path_loft(bm, pts, shapes, Vector((0, 0, 1)), tip=tip, rolls=rolls)
    return finish("WindBurstArc", bm, "#B2EBF2")


def wind_leaf():
    bm = bmesh.new()
    # estacoes ao longo de X: (x, meia largura); nervura central (y=0) mais alta que as bordas = folha dobrada
    st = [(-0.3, 0.0), (-0.17, 0.1), (-0.04, 0.14), (0.09, 0.12), (0.2, 0.07), (0.3, 0.0)]

    def z(x, y):
        return 0.04 * (x / 0.3) ** 2 - 0.035 * abs(y) / 0.14  # curva leve + dobra da nervura

    rows = []
    for x, h in st:
        if h == 0:
            rows.append([bm.verts.new((x, 0, z(x, 0)))])
        else:
            rows.append([bm.verts.new((x, y, z(x, y))) for y in (-h, 0, h)])
    for a, b in zip(rows, rows[1:]):
        if len(a) == 1:
            bm.faces.new((a[0], b[0], b[1])); bm.faces.new((a[0], b[1], b[2]))
        elif len(b) == 1:
            bm.faces.new((a[0], b[0], a[1])); bm.faces.new((a[1], b[0], a[2]))
        else:
            bm.faces.new((a[0], b[0], b[1], a[1])); bm.faces.new((a[1], b[1], b[2], a[2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.018)
    for v in bm.verts:  # cabinho curto atras
        if v.co.x < -0.29:
            v.co.x -= 0.06
    vs = [v.co for v in bm.verts]
    ctr = Vector([(min(c[k] for c in vs) + max(c[k] for c in vs)) / 2 for k in range(3)])
    for v in bm.verts:
        v.co -= ctr
    return finish("WindLeaf", bm, "#AED581", origin="keep")


def wind_swirl_ring():
    bm = bmesh.new()
    N = 38
    pts, shapes = [], []
    for i in range(N):
        t = i / (N - 1)
        ang = t * 1.3 * 2 * math.pi
        r = 2.0 - 0.55 * t
        pts.append(Vector((math.cos(ang) * r, math.sin(ang) * r, 0.03 + 0.06 * t)))  # sobe para passar por cima
        w = 0.5 * math.sin(math.pi * min(t / 0.25, 1) * 0.5) * (1 - 0.75 * t) + 0.03
        shapes.append(rect(w, 0.06, -0.03))
    tip = pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.3
    path_loft(bm, pts, shapes, Vector((0, 0, 1)), tip=tip)
    return finish("WindSwirlRing", bm, "#80DEEA")


BUILDERS = [ash_cloud, maelstrom_spiral, coral_cluster, wind_ribbon, obsidian_fang, magma_fissure, magma_rock,
            wind_burst_arc, wind_leaf, wind_swirl_ring]


# ---------- export + preview ----------
def setup_render():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "MATERIAL"
    sc.display.shading.show_object_outline = True
    sc.render.resolution_x = sc.render.resolution_y = 640
    sc.render.film_transparent = False
    if sc.world is None:
        sc.world = bpy.data.worlds.new("World")
    sc.world.color = (0.35, 0.35, 0.35)
    cam = bpy.data.objects.get("PreviewCam")
    if cam is None:
        cam = bpy.data.objects.new("PreviewCam", bpy.data.cameras.new("PreviewCam"))
        sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def preview(ob, cam, top=False):
    bb = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    ctr = sum(bb, Vector()) / 8
    rad = max((c - ctr).length for c in bb)
    d = Vector((0.5, -0.7, 1.4)) if top else Vector((1.0, -1.3, 0.8))
    cam.location = ctr + d.normalized() * rad * 2.6
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = 50
    sc = bpy.context.scene
    sc.render.filepath = os.path.join(PREV, ob.name + ".png")
    bpy.ops.render.render(write_still=True)


def run():
    for o in list(bpy.data.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0:
            bpy.data.meshes.remove(m)  # evita nomes ".001" no GLB ao rodar de novo
    cam = setup_render()
    info = {}
    objs = [b() for b in BUILDERS]
    for ob in objs:
        for o in objs:
            o.hide_render = o is not ob
            o.hide_set(o is not ob)
            o.select_set(o is ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, ob.name + ".glb"), export_format="GLB",
                                  use_selection=True, export_yup=True, export_apply=True)
        preview(ob, cam, top=ob.name in ("MaelstromSpiral", "MagmaFissure", "WindBurstArc", "WindSwirlRing"))
        info[ob.name] = {"tris": len(ob.data.polygons), "size_m": [round(x, 3) for x in ob.dimensions]}
    for o in objs:
        o.hide_set(False); o.hide_render = False
    with open(os.path.join(OUT, "pieces.json"), "w") as f:
        json.dump(info, f, indent=2)
    return info


result = run()
