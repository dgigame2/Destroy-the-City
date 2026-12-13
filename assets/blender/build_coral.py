# Coral do Coral Crush (ataque Q do Reefbreaker) - low-poly facetado, cor chapada.
# Referencia: coral vermelho-rosado de galhos grossos em "Y" saindo de um monte de rochas roxas; no pe
#   estrela-do-mar, cracas, tufo de esponjas-tubo e discos/cogumelos de coral nas laterais.
# Eixos Blender: X = largura, +Y = FRENTE (lado das cracas/estrela/esponjas), Z = altura. 1 unidade = 1 stud.
#   glTF (+Y up): Blender +Y vira glTF -Z = LookVector padrao do Roblox (frente = -Z).
# Escala unitaria: rochas cobrem raio ~20 (largura ~40), coral central ~36 de altura. O cliente escala por R/20.
# Pecas separadas (todas com origem 0,0,0 = centro da base, base em Z=0 ou um pouco abaixo):
#   Coral_Rochas, Coral_Galhos_Central, Coral_Galhos_Lados, Coral_Discos, Coral_Detalhes.
# Cor: UV de cada triangulo aponta para o centro de um bloco chapado de 8 px em Coral_Palette.png.
# Uso: "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python build_coral.py
#   CORAL_PREVIEW=0 pula os renders.
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Coral_Palette.png")
GLB = os.path.join(DIR, "Coral.glb")
PREV = os.path.join(DIR, "preview")
REF = os.environ.get("CORAL_REF", "")
PREVIEW = os.environ.get("CORAL_PREVIEW", "1") == "1"
H_CENTRAL = 36.0  # altura do coral central (studs)

rnd = random.Random(7)

# ---------------- paleta (blocos chapados de 8 px) ----------------
PAL = [
    (222, 36, 72),    # 0 galho base (magenta-escuro)
    (250, 70, 88),    # 1 galho meio
    (252, 96, 112),   # 2 galho alto
    (255, 150, 138),  # 3 ponta clara
    (190, 28, 92),    # 4 galho sombra (magenta, pe e embaixo dos galhos)
    (112, 72, 150),   # 5 rocha
    (90, 58, 128),    # 6 rocha escura
    (134, 94, 172),   # 7 rocha clara (topo)
    (255, 106, 44),   # 8 estrela laranja
    (226, 190, 168),  # 9 craca bege
    (178, 44, 196),   # 10 esponja roxa
    (92, 18, 110),    # 11 boca escura da esponja
    (214, 60, 120),   # 12 disco rosa
    (236, 96, 146),   # 13 disco rosa claro (topo)
]
C_BASE, C_MEIO, C_ALTO, C_PONTA, C_SOMBRA = 0, 1, 2, 3, 4
C_ROCHA, C_ROCHA_E, C_ROCHA_C = 5, 6, 7
C_ESTRELA, C_CRACA, C_ESPONJA, C_BOCA, C_DISCO, C_DISCO_C = 8, 9, 10, 11, 12, 13
PX = 8
PW = len(PAL) * PX


def uv_of(ci):
    return ((ci * PX + PX * 0.5) / PW, 0.5)


# ---------------- cena limpa ----------------
if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)

img = bpy.data.images.get("Coral_Palette") or bpy.data.images.new("Coral_Palette", PW, PX, alpha=False)
px = []
for x in range(PW):
    c = PAL[x // PX]
    px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = px * PX
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()

MAT = bpy.data.materials.new("Coral_Mat")
MAT.use_nodes = True
_bsdf = MAT.node_tree.nodes.get("Principled BSDF")
_tex = MAT.node_tree.nodes.new("ShaderNodeTexImage")
_tex.image = img
_tex.interpolation = "Closest"
MAT.node_tree.links.new(_tex.outputs["Color"], _bsdf.inputs["Base Color"])
_bsdf.inputs["Roughness"].default_value = 0.7


# ---------------- construtor ----------------
class MB:
    def __init__(s):
        s.v, s.f, s.c = [], [], []

    def vert(s, p):
        s.v.append((p[0], p[1], p[2]))
        return len(s.v) - 1

    def tri(s, a, b, c, col):
        s.f.append((a, b, c))
        s.c.append(col)

    def quad(s, a, b, c, d, col):
        s.tri(a, b, c, col)
        s.tri(a, c, d, col)

    def tnorm(s, a, b, c):
        pa, pb, pc = Vector(s.v[a]), Vector(s.v[b]), Vector(s.v[c])
        return (pb - pa).cross(pc - pa).normalized()


def make_obj(name, mb):
    me = bpy.data.meshes.new(name)
    me.from_pydata(mb.v, [], mb.f)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly, ci in zip(me.polygons, mb.c):
        uv = uv_of(ci)
        for li in poly.loop_indices:
            uvl.data[li].uv = uv
    me.materials.append(MAT)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    # tira triangulos degenerados (area ~0)
    bad = [f for f in bm.faces if f.calc_area() < 1e-6]
    if bad:
        bmesh.ops.delete(bm, geom=bad, context="FACES")
    for f in bm.faces:
        f.smooth = False  # normais flat (facetado)
    bm.to_mesh(me)
    bm.free()
    return ob


def frame(t):
    """dois vetores perpendiculares a t (estaveis para galhos quase verticais)."""
    ref = Vector((1, 0, 0)) if abs(t.x) < 0.9 else Vector((0, 1, 0))
    a = (ref - t * ref.dot(t)).normalized()
    b = t.cross(a).normalized()
    return a, b


def ring(c, t, r, n, rot=0.0, squash=1.0, a=None):
    if a is None:
        a, b = frame(t)
    else:
        a = (a - t * a.dot(t)).normalized()  # transporte paralelo: anel nao torce
        b = t.cross(a).normalized()
    out = []
    for i in range(n):
        th = rot + 2 * math.pi * i / n
        out.append(c + a * (math.cos(th) * r) + b * (math.sin(th) * r * squash))
    return out


def fan(mb, ids, center_id, col, flip=False):
    n = len(ids)
    for i in range(n):
        a, b = ids[i], ids[(i + 1) % n]
        if flip:
            mb.tri(center_id, b, a, col)
        else:
            mb.tri(center_id, a, b, col)


def bridge(mb, ra, rb, colfun):
    """liga dois aneis (mesmo n); colfun(normal) -> cor (mesma cor nos 2 tris do quad)."""
    n = len(ra)
    for i in range(n):
        j = (i + 1) % n
        nrm = mb.tnorm(ra[i], ra[j], rb[j])
        col = colfun(nrm)
        mb.quad(ra[i], ra[j], rb[j], rb[i], col)


# ================= GALHOS =================
def branch_col(f):
    if f < 0.16:
        return C_SOMBRA
    if f < 0.42:
        return C_BASE
    if f < 0.72:
        return C_MEIO
    return C_ALTO


def shade(c, nrm):
    """faces viradas para baixo (embaixo do galho / forquilha) ficam um tom mais escuras."""
    if nrm.z < -0.3:
        return {C_ALTO: C_MEIO, C_MEIO: C_BASE, C_BASE: C_SOMBRA}.get(c, c)
    return c


class Tree:
    """nos: nome -> (pos, raio); arestas pai->filho. Cada aresta vira um prisma facetado curvo."""

    def __init__(s, sides=6):
        s.pos, s.rad, s.parent, s.kids = {}, {}, {}, {}
        s.sides = sides
        s.order = []

    def node(s, name, p, r, parent=None):
        s.pos[name] = Vector(p)
        s.rad[name] = r
        s.parent[name] = parent
        s.kids.setdefault(name, [])
        if parent is not None:
            s.kids[parent].append(name)
        s.order.append(name)

    def build(s, mb):
        # distancia ao longo do caminho (para o degrade por faixa)
        dist = {}
        for n in s.order:
            p = s.parent[n]
            dist[n] = 0.0 if p is None else dist[p] + (s.pos[n] - s.pos[p]).length
        dmax = max(dist.values())
        root = s.order[0]
        for n in s.order:
            p = s.parent[n]
            if p is None:
                continue
            gp = s.parent[p]
            p0, p1 = s.pos[p], s.pos[n]
            pdir = Vector((0, 0, 1)) if gp is None else (p0 - s.pos[gp]).normalized()
            seg = p1 - p0
            L = seg.length
            if gp is None:
                r0 = s.rad[p]
            elif len(s.kids[p]) == 1:
                r0 = s.rad[p] * 0.97  # continuacao: mesmo raio (sem degrau)
            else:
                r0 = min(s.rad[n] * 1.12, s.rad[p] * 0.9)
            r1 = s.rad[n]
            # filho comeca enterrado no pai (sem fresta na forquilha)
            start = p0 - pdir * (s.rad[p] * (0.75 if len(s.kids[p]) > 1 else 0.3)) if gp is not None else p0
            ctrl = p0 + pdir * (L * 0.38)
            tip = not s.kids[n]
            nside = s.sides if r1 > 1.0 else 5
            rot = 0.0
            rings_ids = []
            NR = 3
            av = None
            for k in range(NR):
                t = k / (NR - 1)
                c = start * (1 - t) ** 2 + ctrl * 2 * (1 - t) * t + p1 * t * t
                tg = ((ctrl - start) * 2 * (1 - t) + (p1 - ctrl) * 2 * t).normalized()
                r = r0 + (r1 - r0) * t
                if av is None:
                    av = frame(tg)[0]
                av = (av - tg * av.dot(tg)).normalized()
                rings_ids.append(([mb.vert(q) for q in ring(c, tg, r, nside, rot, a=av)], c, tg, r))
            # base do tronco: plana, um pouco abaixo de Z=0
            if gp is None:
                ids0 = rings_ids[0][0]
                ctr = mb.vert(rings_ids[0][1])
                fan(mb, ids0, ctr, C_SOMBRA, flip=True)
            for k in range(NR - 1):
                fa = dist[p] + (dist[n] - dist[p]) * (k + 0.5) / (NR - 1)
                base_c = branch_col(fa / dmax)
                if tip and k == NR - 2:
                    base_c = C_ALTO
                bridge(mb, rings_ids[k][0], rings_ids[k + 1][0], lambda nr, bc=base_c: shade(bc, nr))
            last, c, tg, r = rings_ids[-1]
            if tip:
                # ponta facetada: chanfro girado meio passo + topo levemente abaulado (tudo cor clara)
                ch = [mb.vert(q) for q in ring(c + tg * (r * 0.42), tg, r * 0.66, nside, rot + math.pi / nside, a=av)]
                n_ = len(last)
                for i in range(n_):
                    j = (i + 1) % n_
                    mb.tri(last[i], last[j], ch[i], C_PONTA)
                    mb.tri(last[j], ch[j], ch[i], C_PONTA)
                top = mb.vert(c + tg * (r * 0.58))
                fan(mb, ch, top, C_PONTA)
            else:
                # forquilha: ponta curta em piramide (fica quase toda dentro dos filhos)
                top = mb.vert(c + tg * (r * 0.45))
                fan(mb, last, top, branch_col(dist[n] / dmax))
        return dmax


def S(sx, near, z):
    """coordenada de tela (vista de frente, camera em +Y): sx para a direita, near para a camera."""
    return (-sx, near, z)


# ---------- coral central (desenhado a mao a partir da referencia, em studs) ----------
TC = Tree(6)
TC.node("t0", S(0.0, 0.0, -0.6), 2.9)
TC.node("t1", S(-0.7, 0.3, 7.0), 2.55, "t0")
TC.node("t2", S(0.7, 0.0, 14.0), 2.3, "t1")
# galho baixo para a esquerda (curto, ponta para cima)
TC.node("b1", S(-3.6, 1.2, 11.6), 1.35, "t1")
TC.node("b2", S(-5.4, 1.8, 15.2), 1.2, "b1")
# centro alto: sobe e abre em Y no topo
TC.node("c1", S(-0.4, -0.6, 22.5), 1.95, "t2")
TC.node("c2", S(0.8, -0.8, 29.0), 1.6, "c1")
TC.node("ca", S(-0.6, -0.2, 34.2), 1.3, "c2")
TC.node("cb", S(4.2, -1.4, 35.4), 1.3, "c2")
# galho esquerdo: sai, abre em Y, e o braco de fora abre de novo
TC.node("l1", S(-4.6, 1.0, 19.2), 1.75, "t2")
TC.node("l2", S(-6.6, 1.6, 23.8), 1.5, "l1")
TC.node("la", S(-9.6, 2.4, 29.4), 1.25, "l2")
TC.node("lb", S(-5.6, 1.4, 27.6), 1.2, "l2")
TC.node("l3", S(-8.6, 3.0, 20.4), 1.3, "l1")
TC.node("lc", S(-11.4, 3.8, 23.6), 1.15, "l3")
# galho direito: sai, solta um galho curto e abre em Y
TC.node("r1", S(4.6, -0.8, 19.0), 1.75, "t2")
TC.node("rs", S(4.0, -0.4, 24.4), 1.25, "r1")
TC.node("r2", S(8.6, -1.6, 23.2), 1.5, "r1")
TC.node("ra", S(8.4, -1.4, 28.4), 1.25, "r2")
TC.node("rb", S(13.2, -2.2, 29.0), 1.25, "r2")
# galho de tras (da volume visto de lado / de cima)
TC.node("k1", S(-1.0, -4.4, 18.6), 1.6, "t2")
TC.node("k2", S(-1.6, -7.4, 23.4), 1.35, "k1")
TC.node("ka", S(-3.6, -8.6, 27.4), 1.15, "k2")
TC.node("kb", S(0.8, -9.4, 26.0), 1.15, "k2")


# ---------- corais menores (gerados: tronco + Y + Y) ----------
def gen_coral(tree, base, height, fan_yaw, seed, r0=1.7, extra=True):
    """leque de forquilhas em Y no plano vertical de angulo fan_yaw; pontas viradas para cima."""
    g = random.Random(seed)
    fan_dir = Vector((math.cos(fan_yaw), math.sin(fan_yaw), 0))
    up = Vector((0, 0, 1))
    tag = "s%d_" % seed
    tree.node(tag + "0", (base[0], base[1], -0.6), r0)
    L0 = height * 0.36
    p1 = Vector((base[0], base[1], L0)) + fan_dir * g.uniform(-0.6, 0.6)
    tree.node(tag + "1", p1, r0 * 0.88, tag + "0")
    cnt = [0]

    def grow(parent, p, d, L, r, lvl):
        for sgn in (-1, 1):
            ang = math.radians(g.uniform(26, 36)) * sgn
            dd = (d * math.cos(ang) + fan_dir * math.sin(ang)).normalized()
            dd = (dd + up * 0.35 + Vector((0, 0, 0)) + Vector((g.uniform(-.15, .15), g.uniform(-.15, .15), 0))).normalized()
            LL = L * g.uniform(0.85, 1.05)
            q = p + dd * LL
            cnt[0] += 1
            nm = tag + "n%d" % cnt[0]
            tree.node(nm, q, r * 0.82, parent)
            if lvl > 1:
                grow(nm, q, dd, L * 0.78, r * 0.82, lvl - 1)
            elif extra and sgn == 1 and g.random() < 0.5:
                pass

    grow(tag + "1", p1, up, height * 0.3, r0 * 0.88, 2)


TS = Tree(6)
gen_coral(TS, (14.5, -6.5), 20.0, math.radians(-20), 11, r0=1.75)
gen_coral(TS, (-7.0, -5.5), 17.0, math.radians(18), 12, r0=1.55)
gen_coral(TS, (-13.0, 0.5), 18.0, math.radians(12), 13, r0=1.6)
gen_coral(TS, (3.5, -12.0), 15.0, math.radians(80), 14, r0=1.45)

mb_c = MB()
TC.build(mb_c)
o_central = make_obj("Coral_Galhos_Central", mb_c)
mb_s = MB()
TS.build(mb_s)
o_lados = make_obj("Coral_Galhos_Lados", mb_s)


# ================= ROCHAS (casco convexo facetado, topo achatado) =================
def rock(mb, cx, cy, rx, ry, h, yaw, seed):
    g = random.Random(seed)
    pts = []
    n = g.choice((5, 6))
    layers = ((-0.35, 1.0, 0.0), (0.5, 1.04, 0.5), (1.0, 0.66, 0.15)) if h > 4.5 else ((-0.35, 1.0, 0.0), (1.0, 0.7, 0.5))
    for zf, rf, off in layers:
        for i in range(n):
            th = 2 * math.pi * (i + off + g.uniform(-0.18, 0.18)) / n
            k = rf * g.uniform(0.86, 1.12)
            z = h * zf if zf > 0 else zf
            if zf == 1.0:
                z = h * g.uniform(0.9, 1.0)
            elif zf == 0.5:
                z = h * g.uniform(0.45, 0.62)
            pts.append(Vector((math.cos(th) * rx * k, math.sin(th) * ry * k, z)))
    bm = bmesh.new()
    for p in pts:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    rotm = Matrix.Rotation(yaw, 3, "Z")
    base = len(mb.v)
    idx = {}
    for v in bm.verts:
        p = rotm @ v.co
        idx[v] = mb.vert((p.x + cx, p.y + cy, p.z))
    for f in bm.faces:
        vs = [idx[v] for v in f.verts]
        nz = (rotm @ f.normal).z
        zc = sum(v.co.z for v in f.verts) / 3
        if nz > 0.75:
            col = C_ROCHA_C
        elif nz < -0.2 or zc < h * 0.22:
            col = C_ROCHA_E
        else:
            col = C_ROCHA
        # garante normal para fora (o BVH usa isso para saber "dentro/fora" da rocha)
        ctr = (Vector(mb.v[vs[0]]) + Vector(mb.v[vs[1]]) + Vector(mb.v[vs[2]])) / 3
        if mb.tnorm(*vs).dot(ctr - Vector((cx, cy, h * 0.4))) < 0:
            vs = [vs[0], vs[2], vs[1]]
        mb.tri(vs[0], vs[1], vs[2], col)
    bm.free()


# (x, y, raio_x, raio_y, altura, yaw)  -- frente = +Y; vista de frente: x positivo fica na ESQUERDA da tela
ROCKS = [
    (-4.5, -1.0, 5.6, 4.6, 10.5, 0.3),    # rocha grande (direita da tela), atras do tronco
    (5.5, 1.5, 5.0, 4.2, 8.0, -0.4),      # rocha esquerda da tela (estrela)
    (0.5, 6.0, 5.2, 4.0, 6.8, 0.1),       # rocha da frente-meio (cracas)
    (-8.5, 6.5, 3.6, 3.0, 4.2, 0.7),      # frente-direita (esponjas)
    (9.5, 6.5, 3.4, 2.8, 3.6, -0.2),      # frente-esquerda baixa
    (12.0, -4.0, 4.0, 3.6, 5.2, 0.9),     # esquerda atras
    (-12.5, -1.0, 4.2, 3.4, 4.8, -0.6),   # direita
    (-2.5, -9.5, 5.0, 4.0, 7.0, 0.5),     # atras
    (7.0, -10.5, 4.0, 3.4, 4.6, -0.8),    # atras-esquerda
    (-10.5, -10.0, 3.6, 3.0, 3.6, 0.2),   # atras-direita
    (15.5, 2.5, 3.0, 2.6, 2.6, 0.4),      # borda esquerda
    (-16.0, 4.5, 2.8, 2.4, 2.4, 1.1),     # borda direita
    (-3.5, 13.0, 3.2, 2.6, 2.4, 0.3),     # borda frente
    (6.0, 13.5, 2.6, 2.2, 2.0, -0.5),     # borda frente-esquerda
    (14.0, -12.0, 2.8, 2.4, 2.2, 0.6),    # borda tras-esquerda
    (-15.0, -12.5, 2.6, 2.2, 2.0, -0.3),  # borda tras-direita
    (1.0, -16.5, 2.8, 2.4, 2.2, 0.9),     # borda tras
]
mb_r = MB()
for i, (x, y, rx, ry, h, yaw) in enumerate(ROCKS):
    rock(mb_r, x, y, rx, ry, h, yaw, 100 + i)
o_rochas = make_obj("Coral_Rochas", mb_r)
ROCK_BVH = BVHTree.FromPolygons([Vector(v) for v in mb_r.v], mb_r.f)


def on_rock(x, z, near_from=30.0, y0=None):
    """acha ponto na superficie das rochas vista de frente (raio de +Y para -Y) em (x, z)."""
    hit = ROCK_BVH.ray_cast(Vector((x, near_from, z)), Vector((0, -1, 0)))
    return hit[0], hit[1]


def surf_z(x, y):
    """altura da superficie (topo das rochas ou chao Z=0) no ponto (x, y), por raycast de cima."""
    hit = ROCK_BVH.ray_cast(Vector((x, y, 60.0)), Vector((0, 0, -1)))
    return max(0.0, hit[0].z) if hit[0] is not None else 0.0


def surf_along(q, n):
    """ponto da superficie (rocha ou chao) projetando q ao longo de -n (q perto da superficie)."""
    o = q + n * 3.0
    hit = ROCK_BVH.ray_cast(o, -n)
    best = hit[0] if hit[0] is not None else None
    if n.z > 1e-3:  # chao Z=0
        t = o.z / n.z
        g = o - n * t
        if best is None or (g - o).length < (best - o).length:
            best = g
    return best if best is not None else q


def signed_dist(p):
    """distancia ate a superficie mais proxima (rocha ou chao): >0 fora (flutuando), <0 dentro."""
    loc, nrm, _i, d = ROCK_BVH.find_nearest(p)
    dr = d if (p - loc).dot(nrm) >= 0 else -d
    return min(dr, p.z) if dr > 0 else dr


def orient(n):
    """matriz que leva Z local para a normal n."""
    n = n.normalized()
    a, b = frame(n)
    return Matrix((a, b, n)).transposed()


BASES = []  # (nome, ids dos vertices que devem estar enterrados) -> checagem numerica


def sink_ring(mb, ids, margin=0.25):
    """desce os vertices de base ate ficarem 'margin' abaixo da superficie (rocha/chao) logo embaixo."""
    for i in ids:
        x, y, z = mb.v[i]
        lim = surf_z(x, y) - margin
        if z > lim:
            mb.v[i] = (x, y, lim)


# ================= DISCOS (cogumelos de coral) =================
def disc(mb, base, top_c, rad, tilt_dir, tilt, thick=0.7, stem_r=0.75):
    top_c = Vector(top_c)
    base = Vector(base)
    # haste pentagonal da base ate o disco
    base = Vector((base.x, base.y, surf_z(base.x, base.y) - 0.5))
    t = (top_c - base).normalized()
    r0 = [mb.vert(q) for q in ring(base, t, stem_r * 1.2, 5)]
    sink_ring(mb, r0)
    r1 = [mb.vert(q) for q in ring(top_c - t * thick * 0.5, t, stem_r, 5)]
    bridge(mb, r0, r1, lambda nr: C_DISCO)
    BASES.append(("disco haste", r0))
    # disco octogonal inclinado, topo levemente abaulado
    n = Vector((0, 0, 1))
    n = (n + Vector(tilt_dir) * math.tan(math.radians(tilt))).normalized()
    m = orient(n)
    N = 8
    rot = rnd.uniform(0, 1)
    bot = [mb.vert(top_c + m @ Vector((math.cos(rot + 2 * math.pi * i / N) * rad * 0.92,
                                         math.sin(rot + 2 * math.pi * i / N) * rad * 0.92, -thick * 0.5)))
           for i in range(N)]
    topr = [mb.vert(top_c + m @ Vector((math.cos(rot + 2 * math.pi * i / N) * rad,
                                          math.sin(rot + 2 * math.pi * i / N) * rad, thick * 0.5)))
            for i in range(N)]
    bridge(mb, bot, topr, lambda nr: C_DISCO)
    fan(mb, topr, mb.vert(top_c + m @ Vector((0, 0, thick * 0.5 + rad * 0.12))), C_DISCO_C)
    fan(mb, bot, mb.vert(top_c + m @ Vector((0, 0, -thick * 0.5))), C_DISCO, flip=True)


mb_d = MB()
# esquerda da tela (x positivo): dois discos empilhados, saindo de tras da rocha
disc(mb_d, (12.5, 1.0, -0.5), (13.5, 1.5, 9.6), 3.4, (0.4, 0.2, 0), 10)
disc(mb_d, (12.5, 1.0, -0.5), (16.2, 2.2, 7.4), 3.0, (0.6, 0.3, 0), 14)
# direita da tela, baixo (atras das esponjas)
disc(mb_d, (-12.0, 3.0, -0.5), (-13.6, 3.6, 5.2), 2.9, (-0.5, 0.3, 0), 12)
disc(mb_d, (-13.0, -6.0, -0.5), (-15.4, -6.6, 6.6), 2.7, (-0.5, -0.4, 0), 10)
o_discos = make_obj("Coral_Discos", mb_d)


# ================= DETALHES (estrela, cracas, esponjas-tubo) =================
mb_x = MB()


def drape(mb, p, n, m, lx, ly, lz):
    """vertice no ponto local (lx, ly) projetado na superficie, a lz acima (lz<0 = enterrado)."""
    s = surf_along(p + m @ Vector((lx, ly, 0.0)), n)
    return mb.vert(s + n * lz)


def starfish(mb, p, n, R=2.4, r=0.95, th=0.5, spin=0.3):
    m = orient(n)
    p = Vector(p)
    top, bot = [], []
    for i in range(10):
        a = spin + math.pi * i / 5
        rr = R if i % 2 == 0 else r
        lift = 0.0 if i % 2 == 0 else 0.08
        top.append(drape(mb, p, n, m, math.cos(a) * rr, math.sin(a) * rr, th * (0.55 if i % 2 == 0 else 0.85) + lift))
        bot.append(drape(mb, p, n, m, math.cos(a) * rr * 0.95, math.sin(a) * rr * 0.95, -0.18))
    bridge(mb, bot, top, lambda nr: C_ESTRELA)
    fan(mb, top, drape(mb, p, n, m, 0, 0, th * 1.35), C_ESTRELA)
    fan(mb, bot, drape(mb, p, n, m, 0, 0, -0.18), C_ESTRELA, flip=True)
    BASES.append(("estrela", bot))


def barnacle(mb, p, n, r=0.8, h=0.6):
    m = orient(n)
    p = Vector(p)
    N = 6

    def rr(rad, z):
        return [drape(mb, p, n, m, math.cos(2 * math.pi * i / N) * rad, math.sin(2 * math.pi * i / N) * rad, z)
                for i in range(N)]
    o0 = rr(r, -0.15)
    o1 = rr(r * 0.82, h)
    i1 = rr(r * 0.48, h)
    i0 = rr(r * 0.42, h * 0.45)
    bridge(mb, o0, o1, lambda nr: C_CRACA)
    bridge(mb, o1, i1, lambda nr: C_CRACA)
    bridge(mb, i1, i0, lambda nr: C_ROCHA_E)
    fan(mb, i0, drape(mb, p, n, m, 0, 0, h * 0.4), C_ROCHA_E)
    BASES.append(("craca", o0))


def sponge(mb, base, d, length, r):
    d = Vector(d).normalized()
    base = Vector(base)
    N = 6
    rot = rnd.uniform(0, 1)
    base = Vector((base.x, base.y, surf_z(base.x, base.y) - 0.3))
    o0 = [mb.vert(q) for q in ring(base, d, r * 1.08, N, rot)]
    sink_ring(mb, o0, 0.3)
    BASES.append(("esponja", o0))
    o1 = [mb.vert(q) for q in ring(base + d * length, d, r, N, rot)]
    i1 = [mb.vert(q) for q in ring(base + d * length, d, r * 0.6, N, rot)]
    i0 = [mb.vert(q) for q in ring(base + d * (length - min(1.2, length * 0.45)), d, r * 0.55, N, rot)]
    bridge(mb, o0, o1, lambda nr: C_ESPONJA)
    bridge(mb, o1, i1, lambda nr: C_ESPONJA)
    bridge(mb, i1, i0, lambda nr: C_BOCA)
    fan(mb, i0, mb.vert(base + d * (length - min(1.2, length * 0.45))), C_BOCA)


# estrela na rocha da esquerda da tela
p, n = on_rock(6.2, 5.6)
starfish(mb_x, p, n)
# cracas: duas na rocha grande, duas na rocha da frente, uma na de tras-esquerda
for (x, z) in ((-2.8, 7.6), (-4.4, 8.3), (1.6, 2.2), (0.2, 2.9), (10.2, 1.6)):
    p, n = on_rock(x, z)
    if p is not None:
        barnacle(mb_x, p, n, r=rnd.uniform(0.72, 0.88))
# tufo de esponjas-tubo na frente-direita (x negativo), sobre a rocha baixa
# (em cima da rocha (-8.5, 6.5): cada tubo nasce na altura real da superficie naquele ponto)
sp_c = Vector((-8.3, 7.0, 0.0))
for (dx, dy, ln, r, lean) in ((0.0, 0.0, 4.6, 0.82, (0.05, 0.1)), (-1.3, 0.4, 3.2, 0.7, (-0.45, 0.25)),
                              (1.2, 0.6, 2.7, 0.66, (0.45, 0.3)), (-0.4, 1.3, 2.0, 0.6, (-0.2, 0.6)),
                              (0.8, -0.8, 3.4, 0.66, (0.25, -0.2)), (-1.9, -0.5, 2.1, 0.56, (-0.6, 0.0))):
    sponge(mb_x, sp_c + Vector((dx, dy, 0.0)), (lean[0], lean[1], 1.0), ln + 0.3, r * 1.15)
o_det = make_obj("Coral_Detalhes", mb_x)

# checagem: distancia de cada base a superficie (>0 = flutuando). Tudo deve sair <= 0.
CHECK = []
for nome, ids in BASES:
    src = mb_d if nome.startswith("disco") else mb_x
    ds = [signed_dist(Vector(src.v[i])) for i in ids]
    CHECK.append((nome, round(max(ds), 2), round(min(ds), 2)))
# pecas de disco: vertices do disco (nao a haste) dentro de rocha?
disc_in = sum(1 for v in mb_d.v if Vector(v).z > 1.5 and signed_dist(Vector(v)) < -0.05)
print("CORAL_CHECK", CHECK, "disc_verts_inside_rock", disc_in)

parts = [o_rochas, o_central, o_lados, o_discos, o_det]
bpy.context.view_layer.update()
tris = {o.name: len(o.data.polygons) for o in parts}
total = sum(tris.values())
allp = [(o.matrix_world @ v.co) for o in parts for v in o.data.vertices]
dims = {
    "largura_x": round(max(p.x for p in allp) - min(p.x for p in allp), 2),
    "profund_y": round(max(p.y for p in allp) - min(p.y for p in allp), 2),
    "altura": round(max(p.z for p in allp), 2),
    "z_min": round(min(p.z for p in allp), 2),
    "central_altura": round(max(v.co.z for v in o_central.data.vertices), 2),
    "rochas_raio": round(max(math.hypot(v.co.x, v.co.y) for v in o_rochas.data.vertices), 2),
}

# ---------------- export GLB ----------------
for o in bpy.context.scene.objects:
    o.select_set(o in parts)
bpy.context.view_layer.objects.active = o_rochas
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_yup=True,
                          export_apply=True)

# ---------------- previas ----------------
scene = bpy.context.scene


def save_np(arr, path):
    h, w = arr.shape[:2]
    im = bpy.data.images.new("tmp_out", w, h, alpha=True)
    im.pixels.foreach_set(arr.astype(np.float32).ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def load_np(path):
    im = bpy.data.images.load(path)
    w, h = im.size
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)


if PREVIEW:
    os.makedirs(PREV, exist_ok=True)
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    scene.render.resolution_x, scene.render.resolution_y = 1200, 1000
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("CoralWorld")
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    bg.inputs[0].default_value = (0.75, 0.75, 0.8, 1.0)  # luz ambiente
    bg.inputs[1].default_value = 0.6
    bg2 = nt.nodes.new("ShaderNodeBackground")
    bg2.inputs[0].default_value = (0.03, 0.035, 0.07, 1.0)  # fundo azul-marinho (como a referencia)
    lp = nt.nodes.new("ShaderNodeLightPath")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
    nt.links.new(bg.outputs[0], mix.inputs[1])
    nt.links.new(bg2.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], nt.nodes.get("World Output").inputs[0])
    scene.world = world
    sun_d = bpy.data.lights.new("CoralSun", "SUN")
    sun_d.energy = 2.2
    sun_d.angle = math.radians(10)
    sun = bpy.data.objects.new("CoralSun", sun_d)
    sun.rotation_euler = (math.radians(42), math.radians(18), math.radians(160))
    scene.collection.objects.link(sun)

    cam_d = bpy.data.cameras.new("CoralCam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 600.0
    cam = bpy.data.objects.new("CoralCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shot(path, dv, target, scale, rx=1200, ry=1000):
        scene.render.resolution_x, scene.render.resolution_y = rx, ry
        cam_d.ortho_scale = scale
        cam.location = target + dv.normalized() * 150
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)

    tgt = Vector((0, 0, 15.5))
    VIEWS = {"frente": Vector((0, 1, 0.12)), "lado": Vector((1, 0, 0.12)),
             "tres_quartos": Vector((-0.55, 1, 0.42)), "cima": Vector((0.0, 0.0001, 1))}
    for name, dv in VIEWS.items():
        shot(os.path.join(PREV, "coral_%s.png" % name), dv, Vector((0, 0, 0)) if name == "cima" else tgt,
             50.0 if name == "cima" else 52.0)

    # crescimento: 25%, 50%, 100% da escala a partir do chao (mesma camera)
    frames = []
    for s in (0.25, 0.5, 1.0):
        for o in parts:
            o.scale = (s, s, s)
        bpy.context.view_layer.update()
        fp = os.path.join(PREV, "_tmp_cresc_%d.png" % int(s * 100))
        shot(fp, Vector((-0.55, 1, 0.42)), Vector((0, 0, 13.0)), 60.0, 640, 760)
        frames.append(load_np(fp))
        os.remove(fp)
    for o in parts:
        o.scale = (1, 1, 1)
    save_np(np.concatenate(frames, axis=1), os.path.join(PREV, "coral_crescimento.png"))

    # comparacao: referencia ao lado do render (angulo parecido: de frente, um pouco de cima)
    if REF and os.path.exists(REF):
        fp = os.path.join(PREV, "_tmp_cmp.png")
        shot(fp, Vector((-0.12, 1, 0.3)), Vector((0, 0, 16.0)), 64.0, 1536, 1024)
        mine = load_np(fp)
        os.remove(fp)
        ref = load_np(REF)
        if ref.shape[:2] != mine.shape[:2]:
            h = min(ref.shape[0], mine.shape[0])
            ref, mine = ref[:h], mine[:h]
        save_np(np.concatenate([ref, mine], axis=1), os.path.join(PREV, "coral_comparacao.png"))

print("CORAL_RESULT", {"tris": tris, "total": total, "dims": dims, "glb": GLB})
