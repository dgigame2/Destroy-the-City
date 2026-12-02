# HurricaneAzul: boca enorme e aberta com tunel escuro em espiral, pe fino, raios, chuva e poeira no chao.
# Roda dentro do Blender; cria so a cena "HurricaneAzul" e nao mexe nas outras. Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\Recolor"
SCENE, H = "HurricaneAzul", 5.6
rnd = random.Random(31)
COL = ['133463', '1D5191', '3A82C8', '0E2650', '6B533C', '4F7A33', 'A9D6F7', 'BBE9FC', 'EAF8FF', 'C4AD8B', '8B7356', '081633']
DARK, MID, LIGHT, INNER, BROWN, LEAF, PALE, GLOW1, HOT, DUST, DUST2, DEEP = range(12)

PROFILE = [(0, .02), (.07, .24), (.16, .36), (.3, .50), (.45, .72), (.6, 1.30), (.74, 2.40), (.87, 3.45), (1, 4.05)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

def spine(t):  # S em volta do eixo (gira bem no jogo); zero no pe
    t = max(t, 0); k = min(t / .3, 1); k = k * k * (3 - 2 * k)
    return Vector((k * .30 * math.sin(math.pi * 1.9 * t) + .34 * t ** 3, .14 * k * math.sin(math.pi * 1.5 * t), 0))

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca do funil; a coroa inclina conforme sobe
    r = radius(t) * k + off; c = spine(t)
    tilt = .24 * max(0, t - .45) / .55 * radius(t) * math.cos(a - 2.13)
    return Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), t * H + tilt))

for sc in [s for s in bpy.data.scenes if s.name == SCENE]:
    for o in list(sc.objects):
        bpy.data.objects.remove(o, do_unlink=True)
sc = bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)

class Geo:
    def __init__(self): self.v, self.f, self.c = [], [], []
    def add(self, verts, faces, cols):
        n = len(self.v); self.v += verts
        self.f += [tuple(i + n for i in f) for f in faces]
        self.c += cols if isinstance(cols, list) else [cols] * len(faces)
    def loft(self, rings, colfn):  # aneis de pontos; anel de 1 ponto = ponta fechada
        verts, idx, faces, cols = [], [], [], []
        for ring in rings:
            idx.append(list(range(len(verts), len(verts) + len(ring)))); verts += ring
        for j, (A, B) in enumerate(zip(idx, idx[1:])):
            n = max(len(A), len(B))
            for s in range(n):
                q = (s + 1) % n
                if len(A) == 1: faces.append((A[0], B[q], B[s]))
                elif len(B) == 1: faces.append((A[s], A[q], B[0]))
                else: faces.append((A[s], A[q], B[q], B[s]))
                cols.append(colfn(j, s))
        for end in (0, -1):  # tampa quando a ponta nao e um ponto
            if len(idx[end]) > 1:
                faces.append(tuple(idx[end])); cols.append(colfn(0, 1))
        self.add(verts, faces, cols)
    def band(self, t0, t1, a0, span, k, width, thick, steps, colfn, sides=6, power=.55, off=0.0, lift=0.0):
        # fita larga chanfrada que segue o funil e afina nas pontas
        rings = []
        for i in range(steps + 1):
            u = i / steps; t = t0 + (t1 - t0) * u; a = a0 + span * u
            kk = k(t) if callable(k) else k
            p = funnel(t, a, kk, off); p.z += lift * u
            tp = math.sin(math.pi * u) ** power if 0 < u < 1 else 0
            if tp == 0: rings.append([p]); continue
            w = width(t) * tp; th = thick(t) * (.35 + .65 * tp)
            e = Vector((math.cos(a), math.sin(a), 0))
            slope = (radius(t + .03) - radius(t - .03)) / (.06 * H) * kk  # a fita deita na parede
            up = Vector((e.x * slope, e.y * slope, 1)).normalized()
            nor = (e - up * e.dot(up)).normalized()
            if sides == 6: sec = [(0, 1), (1, .55), (1, -.5), (0, -1), (-.7, -.5), (-.7, .55)]
            elif sides == 4: sec = [(0, 1), (1, 0), (0, -1), (-.8, 0)]
            else: sec = [(0, 1), (1, -.2), (-.6, -.6)]
            rings.append([p + nor * (th * x) + up * (w * y) for x, y in sec])
        self.loft(rings, colfn)
    def rock(self, p, size, col, col2=None, squash=(1, 1, 1), jit=.28):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=size)
        for v in bm.verts:
            v.co *= 1 + rnd.uniform(-jit, jit)
            v.co = Vector((v.co.x * squash[0], v.co.y * squash[1], v.co.z * squash[2]))
        rot = Vector((rnd.random(), rnd.random(), rnd.random())) * 6
        from mathutils import Euler
        m = Euler(rot).to_matrix() if squash == (1, 1, 1) else Euler((0, 0, rot.z)).to_matrix()
        bm.verts.ensure_lookup_table()
        verts = [m @ v.co + p for v in bm.verts]
        faces = [tuple(v.index for v in f.verts) for f in bm.faces]
        cols = [col if col2 is None or f.normal.z < .35 else col2 for f in bm.faces]
        bm.free(); self.add(verts, faces, cols)
    def stick(self, a, b, r0, r1, col):  # prisma de 3 lados fechado
        d = (b - a).normalized(); s = d.orthogonal().normalized(); q = d.cross(s)
        ring = lambda p, r: [p + (s * math.cos(i * 2.0944) + q * math.sin(i * 2.0944)) * r for i in range(3)]
        self.loft([ring(a, r0), ring(b, r1)] if r1 > .008 else [ring(a, r0), [b]], lambda j, s: col)
    def leaf(self, p, size):  # folha: losango com espessura
        from mathutils import Euler
        m = Euler((rnd.random() * 6, rnd.random() * 6, rnd.random() * 6)).to_matrix()
        v = [(size, 0, 0), (0, size * .55, 0), (-size, 0, 0), (0, -size * .55, 0), (0, 0, size * .16), (0, 0, -size * .16)]
        self.add([m @ Vector(c) + p for c in v], [(i, (i + 1) % 4, 4) for i in range(4)] + [((i + 1) % 4, i, 5) for i in range(4)], LEAF)
    def bolt(self, pts, r, col):  # raio em zigue-zague: prismas fechados que afinam
        n = len(pts) - 1
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            d = (b - a).normalized()
            self.stick(a - d * r * .6, b, r * (1 - i / n * .8), r * (1 - (i + 1) / n), col)

G = {n: Geo() for n in ("Outer", "Inner", "Rain", "Base", "Wind", "Debris", "Sparks")}
W = lambda t: min(.060 + .235 * radius(t) ** .72, .50)   # meia largura vertical, com teto na boca
T = lambda t: .025 + .060 * radius(t)                    # espessura radial

# 3 fitas externas largas do pe ate a beirada
for b, (t0, t1, turns) in enumerate(((.0, .94, 3.0), (.015, .89, 2.7), (.03, .96, 2.85))):
    hi, mid, low = ((LIGHT, MID, DARK), (MID, DARK, INNER), (MID, MID, DARK))[b]
    G["Outer"].band(t0, t1, b * 2.0944, turns * math.tau, 1.0, lambda t: W(t) * (1.0, .92, .84)[b], T, int(turns * 9.4),
                    lambda j, s, c=(hi, mid, low): (c[0], c[1], c[2], INNER, INNER, DARK)[s], power=.34)
# beirada da boca: duas bordas largas defasadas com topo claro (nuvem iluminada)
G["Outer"].band(.955, 1.0, -2.6, 5.7, 1.03, lambda t: .34, lambda t: .30, 22, lambda j, s: (PALE, LIGHT, MID, INNER, DEEP, MID)[s], power=.36)
G["Outer"].band(.885, .955, .4, 5.0, 1.07, lambda t: .26, lambda t: .20, 18, lambda j, s: (LIGHT, MID, DARK, INNER)[s], sides=4, power=.45)
# 2 fitas internas escuras fecham as frestas do funil
for b, (t0, t1, turns) in enumerate(((.02, .86, 2.3), (.08, .84, 2.1))):
    G["Inner"].band(t0, t1, 1.0 + b * math.pi, turns * math.tau, .74, lambda t: min(W(t) * 1.6, .55), lambda t: T(t) * .6, int(turns * 9),
                    lambda j, s, b=b: (DARK if b else INNER, INNER if b else DARK, DEEP, DEEP)[s], sides=4, power=.33)
# tunel da boca: 2 espirais que descem para o centro, cada vez mais escuras
for b, (a0, c0) in enumerate(((.5, INNER), (.5 + math.pi, DARK))):
    G["Inner"].band(.97, .66, a0, 2.1 * math.tau, lambda t: .22 + .70 * (t - .66) / .31, lambda t: .28, lambda t: .07, 14,
                    lambda j, s, c0=c0: ((c0 if j < 10 else INNER if j < 18 else DEEP), DEEP, DEEP, DEEP)[s], sides=4, power=.28)
# parede da boca: casca fechada (tubo grosso) com listras em espiral, para nao ver o chao por dentro
N = 14; rows = ((.60, .22), (.70, .40), (.80, .62), (.88, .78), (.945, .90))
loop = [(t, k, 0) for t, k in rows] + [(t, k - .06, 1) for t, k in reversed(rows)]
verts = [funnel(t, i * math.tau / N + t * 5, k) for t, k, _ in loop for i in range(N)]
faces, cols = [], []
for j in range(len(loop)):
    n = (j + 1) % len(loop)
    for i in range(N):
        q = (i + 1) % N
        faces.append((j * N + i, j * N + q, n * N + q, n * N + i))
        depth = min(j, len(loop) - 2 - j) if j < len(loop) - 1 else 4
        cols.append(DEEP if depth < 1 or (i + 2 * j) % 8 < 4 else (INNER if depth < 3 else DARK))
G["Inner"].add(verts, faces, cols)
# ponta afiada exatamente no pivo
tip = [[Vector((0, 0, 0))]]
for t, k in ((.05, .8), (.11, .64), (.18, .48)):
    tip.append([spine(t) + Vector((radius(t) * k * math.cos(i * math.pi / 3 + t * 20), radius(t) * k * math.sin(i * math.pi / 3 + t * 20), t * H)) for i in range(6)])
tip.append([spine(.26) + Vector((0, 0, .26 * H))])
G["Inner"].loft(tip, lambda j, s: (DARK, INNER)[s % 2])

# fitas de vento claras: (t0, t1, angulo, arco, afastamento, largura)
for t0, t1, a0, span, off, w in ((.98, 1.06, 2.4, 2.4, .40, .085), (.70, .76, 5.0, 2.6, .55, .070), (.50, .57, 1.6, 2.6, .55, .062),
                                 (.30, .36, 3.9, 2.5, .40, .050), (.11, .15, 5.6, 2.8, .40, .042)):
    G["Wind"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t: .022, 8, lambda j, s: (PALE, LIGHT, LIGHT)[s], sides=3, power=.8, off=off)

# poeira: 2 linguas em concha + bolotas em dois andares
for a0, r, span, w, col, up in ((.4, 1.25, 3.2, .26, DUST, .65), (3.4, 1.0, 3.0, .23, DUST2, .85)):
    rings = []
    for i in range(10):
        u = i / 9; a = a0 + span * u; tp = math.sin(math.pi * u) ** .6 if 0 < u < 1 else 0
        rr = r * (.75 + .5 * u); e = Vector((math.cos(a), math.sin(a), 0)); p = e * rr + Vector((0, 0, .03 + up * u * u))
        if tp == 0: rings.append([p]); continue
        rings.append([p + e * (w * tp * x) + Vector((0, 0, h * tp)) for x, h in ((1.0, 0), (.15, .30), (-.55, .12), (.15, -.02))])
    G["Base"].loft(rings, lambda j, s, c=col: (c, DUST, DUST2, DUST2)[s])
def puff(r, a, z, s, i):
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), max(z, s * .88))), s, DUST2 if i % 3 == 0 else DUST, DUST, squash=(1.1, 1.1, .74), jit=.12)
for i in range(6):
    puff(.62 + rnd.uniform(-.1, .12), i * math.tau / 6, .36 + .18 * (i % 2), .40 - .02 * (i % 3), i)
for i in range(6):
    puff(1.35 + rnd.uniform(-.15, .25), i * math.tau / 6 + .35, 0, .27 - .03 * (i % 3), i)

# detritos: 8 pedras + 3 folhas
for t, a, off, s in ((.17, 3.9, .75, .13), (.27, 1.2, .70, .10), (.38, 5.2, .80, .15), (.47, 2.7, .75, .11),
                     (.56, -.2, .75, .17), (.66, 4.3, .65, .13), (.76, -2.2, .55, .18), (.62, 1.0, .85, .12)):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, BROWN)
for t, a, off, s in ((.33, -.8, .85, .15), (.55, 3.7, .90, .18), (.80, .1, .60, .19)):
    G["Debris"].leaf(funnel(t, a, 1.0, off), s)
for i in range(11):
    a = i * math.tau / 11 + .2; t = .93 + .025 * (i % 2)
    G["Outer"].rock(funnel(t - .105, a, 1.02, .12), .66 - .08 * (i % 3), DARK, MID, squash=(1.6, 1.6, .55), jit=.07)
# chuva: riscos finos inclinados caindo por fora do funil, sob a beirada
def drop(p, length, r):
    d = Vector((.28, -.10, -1)).normalized(); s1 = d.orthogonal().normalized(); q = d.cross(s1); m = p + d * length * .65
    v = [p, m + s1 * r, m + q * r, m - s1 * r, m - q * r, p + d * length]
    G["Rain"].add(v, [(0, 1 + (i + 1) % 4, 1 + i) for i in range(4)] + [(5, 1 + i, 1 + (i + 1) % 4) for i in range(4)], PALE)
for i in range(28):
    a = i * 2.39996; t = rnd.uniform(.28, .74); r = rnd.uniform(max(radius(t) + .30, 1.5), 3.9); c = spine(t)
    drop(Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), t * H)), rnd.uniform(.55, .90), .032)
# 4 raios com ramo: 2 descem por dentro da boca, 2 por fora do funil
for t, a, n, k, off, dt in ((.955, 1.7, 5, .80, -.03, .048), (.945, 3.6, 5, .78, -.03, .046), (.80, -1.5, 6, 1.0, .20, .062), (.60, -.2, 5, 1.0, .20, .062)):
    pts = [funnel(t - dt * i, a + .09 * i + (.14 if i % 2 else -.07), k - (.125 * i if k < 1 else 0), off + (.09 if i % 2 else 0)) for i in range(n)]
    G["Sparks"].bolt(pts, .055, GLOW1)
    side = (pts[3] - pts[1]).cross(Vector((0, 0, 1))).normalized()
    G["Sparks"].bolt([pts[2], pts[2].lerp(pts[3], .5) + side * .28, pts[3] + side * .50 + Vector((0, 0, -.22))], .028, HOT)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("HurricaneAzul_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("HurricaneAzul_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "HurricaneAzul_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1.1
    return m
MAT, GLOW = material("HurricaneAzul_Mat", False), material("HurricaneAzul_Glow", True)

root = bpy.data.objects.new("HurricaneAzul", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("HurricaneAzul_" + name); me.from_pydata(g.v, [], g.f)
    me.materials.append(GLOW if name == "Sparks" else MAT)
    uv = me.uv_layers.new(name="UVMap")
    for p, c in zip(me.polygons, g.c):
        p.use_smooth = False
        for li in p.loop_indices: uv.data[li].uv = ((c + .5) / len(COL), .5)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    open_edges = sum(1 for e in bm.edges if not e.is_manifold)
    degenerate = sum(1 for f in bm.faces if f.calc_area() < 1e-7)
    vol = bm.calc_volume(signed=True)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("HurricaneAzul_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
