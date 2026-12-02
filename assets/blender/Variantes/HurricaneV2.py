# Variante gerada por make_variants.py. Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\Variantes"
SCENE, H = "HurricaneV2", 4.0
rnd = random.Random(13)
COL = ['0F3A47', '18596B', '2D8696', '0A2530', '6B533C', '4F7A33', 'E9F6F8', 'BBE9FC', 'EAF8FF', 'BCA684', '86704F', '051218']
DARK, MID, LIGHT, INNER, BROWN, LEAF, PALE, GLOW1, HOT, DUST, DUST2, DEEP = range(12)

PROFILE = [(0, 0.02), (0.1, 0.28), (0.3, 0.42), (0.5, 0.55), (0.65, 0.75), (0.8, 1.2), (1, 2.0)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

def spine(t):
    t = max(t, 0); k = min(t / .3, 1); k = k * k * (3 - 2 * k)
    return Vector((k * .18 * math.sin(math.pi * 1.6 * t), .08 * k * math.sin(math.pi * 1.3 * t), 0))

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca do funil; a coroa inclina conforme sobe
    r = radius(t) * k + off; c = spine(t)
    tilt = .05 * max(0, t - .45) / .55 * radius(t) * math.cos(a - .3)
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
            p = funnel(t, a, k, off); p.z += lift * u
            tp = math.sin(math.pi * u) ** power if 0 < u < 1 else 0
            if tp == 0: rings.append([p]); continue
            w = width(t) * tp; th = thick(t) * (.35 + .65 * tp)
            e = Vector((math.cos(a), math.sin(a), 0))
            slope = (radius(t + .03) - radius(t - .03)) / (.06 * H) * k  # a fita deita na parede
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
BASE_R, BASE_S = 1.05, .85
def arm(a0, sweep, r0, r1, z0, z1, w, th, steps, colfn, power=.55):  # braco em espiral deitado
    rings = []
    c = spine(.9)
    for i in range(steps + 1):
        u = i / steps; r = r0 * (r1 / r0) ** u; a = a0 - sweep * u
        e = Vector((math.cos(a), math.sin(a), 0)); p = Vector((c.x, c.y, z0 + (z1 - z0) * u)) + e * r
        tp = math.sin(math.pi * min(max(u * .94 + .03, 0), 1)) ** power if 0 < u < 1 else 0
        if tp == 0: rings.append([p]); continue
        ww, hh = w * tp * (.55 + .75 * u), th * (.4 + .6 * tp)
        rings.append([p + e * (ww * x) + Vector((0, 0, hh * y)) for x, y in ((1, 0), (.55, 1), (-.55, 1), (-1, 0), (-.55, -.7), (.55, -.7))])
    G["Outer"].loft(rings, colfn)
# 4 bracos largos: topo claro, laterais azul-petroleo
for b in range(4):
    arm(b * math.pi / 2, 3.9, .95, 4.5, H * .93, H * .99, .55, .20, 20, lambda j, s: (LIGHT, PALE, LIGHT, DARK, DEEP, MID)[s])
# 4 bracos de baixo, mais escuros, fechando o disco
for b in range(4):
    arm(b * math.pi / 2 + .78, 3.2, .90, 3.7, H * .80, H * .90, .62, .14, 15, lambda j, s: (MID, DARK, MID, INNER, DEEP, INNER)[s], power=.4)
# parede do olho e fundo do disco: casca fechada
N = 16; c = spine(.9)
sec = ((.62, 1.02), (.95, .99), (2.0, .86), (3.0, .86), (2.9, .81), (1.9, .74), (.55, .70), (.28, .80))
verts = [Vector((c.x + r * math.cos(i * math.tau / N + r), c.y + r * math.sin(i * math.tau / N + r), z * H)) for r, z in sec for i in range(N)]
faces, cc = [], []
for j in range(len(sec)):
    n = (j + 1) % len(sec)
    for i in range(N):
        q = (i + 1) % N
        faces.append((j * N + i, j * N + q, n * N + q, n * N + i))
        cc.append(PALE if j == 0 and i % 4 < 2 else DEEP if j >= 6 else (INNER if (i + j) % 4 < 2 else DARK))
G["Inner"].add(verts, faces, cc)
# pe curto e grosso embaixo do disco
W = lambda t: .08 + .26 * radius(t) ** .7
for b in range(3):
    G["Outer"].band(.0 + .015 * b, .80, b * 2.0944, 2.1 * math.tau, 1.0, W, lambda t: .04 + .08 * radius(t), 18,
                    lambda j, s: (LIGHT, MID, DARK, INNER, INNER, DARK)[s], power=.36)
G["Inner"].band(.02, .78, 1.0, 1.8 * math.tau, .65, lambda t: W(t) * 1.6, lambda t: .05, 15, lambda j, s: (DARK, INNER, DEEP, DEEP)[s], sides=4, power=.3)
# cortina de chuva sob o disco
RAIN = []
for i in range(30):
    a = i * 2.39996; r = rnd.uniform(1.5, 4.0); z = rnd.uniform(.28, .70) * H
    RAIN.append((Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), z)), rnd.uniform(.45, .75)))
for t, a, n in ((.74, -1.5, 5), (.70, .2, 5)):
    pts = [funnel(t - .09 * i, a + .12 * i + (.2 if i % 2 else -.1), 1.0, .55 + (.22 if i % 2 else 0)) for i in range(n)]
    G["Sparks"].bolt(pts, .06, GLOW1)
for t, a, off, s in ((.22, 3.9, 1.1, .15), (.35, 1.2, 1.3, .12), (.48, 5.2, 1.4, .17), (.30, -.5, 1.5, .13), (.55, 2.7, 1.5, .14), (.15, .8, 1.2, .11)):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, BROWN)

tip = [[Vector((0, 0, 0))]]
for t, k in ((.05, .8), (.11, .64), (.18, .48)):
    tip.append([spine(t) + Vector((radius(t) * k * math.cos(i * math.pi / 3 + t * 20), radius(t) * k * math.sin(i * math.pi / 3 + t * 20), t * H)) for i in range(6)])
tip.append([spine(.26) + Vector((0, 0, .26 * H))])
G["Inner"].loft(tip, lambda j, s: (DARK, INNER)[s % 2])
def puff(r, a, z, s, i):
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), max(z, s * .88))), s, DUST2 if i % 3 == 0 else DUST, DUST, squash=(1.1, 1.1, .74), jit=.12)
for i in range(8):
    puff(BASE_R * (.55 + rnd.uniform(-.08, .1)), i * math.tau / 8, BASE_S * (.30 + .15 * (i % 2)), BASE_S * (.38 - .02 * (i % 3)), i)
for i in range(8):
    puff(BASE_R * (1.15 + rnd.uniform(-.12, .2)), i * math.tau / 8 + .35, 0, BASE_S * (.26 - .03 * (i % 3)), i)
def drop(p, length, r):
    d = Vector((.28, -.10, -1)).normalized(); s1 = d.orthogonal().normalized(); q = d.cross(s1); m = p + d * length * .65
    v = [p, m + s1 * r, m + q * r, m - s1 * r, m - q * r, p + d * length]
    G["Rain"].add(v, [(0, 1 + (i + 1) % 4, 1 + i) for i in range(4)] + [(5, 1 + i, 1 + (i + 1) % 4) for i in range(4)], PALE)
for p, length in RAIN:
    drop(p, length, .022)
# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("HurricaneV2_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("HurricaneV2_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "HurricaneV2_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1.1
    return m
MAT, GLOW = material("HurricaneV2_Mat", False), material("HurricaneV2_Glow", True)

root = bpy.data.objects.new("HurricaneV2", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    if not g.f: continue
    me = bpy.data.meshes.new("HurricaneV2_" + name); me.from_pydata(g.v, [], g.f)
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
    o = bpy.data.objects.new("HurricaneV2_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
