# Typhoon (High-Tier): tufao de agua e vento. Funil em S, 3 ondas espirais com crista de espuma,
# miolo escuro com boca de redemoinho, disco d'agua, gotas e muito vento.
# Roda dentro do Blender; cria so a cena "Typhoon" e nao mexe nas outras. Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\Typhoon"
NAME, H = "Typhoon", 5.4
rnd = random.Random(5)
COL = ["063D52", "086575", "079C9F", "35C9C1", "A4EEE4", "EFFCF9", "B33A32", "6E221F", "FF6A55", "FFFFFF"]
ABYSS, DEEP, SEA, AQUA, MINT, FOAM, RED, REDLO, LAMP, HOT = range(len(COL))

PROFILE = [(0, .03), (.05, .34), (.12, .58), (.22, .82), (.35, 1.18), (.5, 1.72), (.65, 2.38), (.8, 3.0), (.92, 3.38), (1, 3.52)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

def spine(t):  # S suave; pe reto para a ponta nao orbitar
    t = min(max(t, 0), 1.3); k = min(t / .45, 1); k = k * k * (3 - 2 * k)
    return Vector((k * (.34 * math.sin(math.pi * 1.7 * (t - .12)) * -1 + .22 * t), .12 * k * math.sin(math.pi * 1.5 * t), 0))

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca; a boca sobe do lado direito
    r = radius(t) * k + off; c = spine(t)
    tilt = .14 * max(0, t - .5) / .5 * radius(t) * math.cos(a + .35)
    return Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), t * H + tilt))

for sc in [s for s in bpy.data.scenes if s.name == NAME]:
    for o in list(sc.objects):
        bpy.data.objects.remove(o, do_unlink=True)
sc = bpy.data.scenes.get(NAME) or bpy.data.scenes.new(NAME)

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
        cols = [col if col2 is None or f.normal.z < .45 else col2 for f in bm.faces]
        bm.free(); self.add(verts, faces, cols)
    def stick(self, a, b, r0, r1, col):  # prisma de 3 lados fechado
        d = (b - a).normalized(); s = d.orthogonal().normalized(); q = d.cross(s)
        ring = lambda p, r: [p + (s * math.cos(i * 2.0944) + q * math.sin(i * 2.0944)) * r for i in range(3)]
        self.loft([ring(a, r0), ring(b, r1)] if r1 > .008 else [ring(a, r0), [b]], lambda j, s: col)
    def twig(self, p, size):  # galho seco: bolinha de ramos
        for i in range(6):
            d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized()
            m = p + d * size * .6
            self.stick(p - d * size * .12, m, size * .085, size * .045, BROWN)
            d2 = (d + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * .9).normalized()
            self.stick(m - d * size * .05, m + d2 * size * .5, size * .045, 0, BROWN)
    def lens(self, p, d, n, length, width, thick, cols, bend=.12, stations=5):
        # folha/petala solida: losango curvo com nervura; d = comprimento, n = face
        d = d.normalized(); n = (n - d * n.dot(d)).normalized(); s = d.cross(n)
        rings = []
        for i in range(stations + 1):
            u = i / stations; c = p + d * (length * (u - .5)) + n * (length * bend * math.sin(math.pi * u))
            tp = math.sin(math.pi * u) ** 1.05 * (1.25 - .55 * u) if 0 < u < 1 else 0
            if tp == 0: rings.append([c]); continue
            rings.append([c + s * (width * tp), c + n * (thick * tp), c - s * (width * tp), c - n * (thick * tp * .4)])
        self.loft(rings, lambda j, s: cols[s])

G = {n: Geo() for n in ("Outer", "Inner", "Base", "Wind", "Debris", "Sparks")}
bez = lambda P, u: P[0] * (1 - u) ** 3 + P[1] * 3 * (1 - u) ** 2 * u + P[2] * 3 * (1 - u) * u * u + P[3] * u ** 3

def foam(g, pts, size, lumps, cols=(FOAM, HOT, FOAM, MINT)):
    # cordao de espuma: bolotas em sequencia (raio ondulado), pontas fechadas
    rings, n = [], len(pts) - 1
    for i, p in enumerate(pts):
        u = i / n
        if i in (0, n): rings.append([p]); continue
        tp = math.sin(math.pi * u) ** .45 * (.45 + .9 * abs(math.sin(u * math.pi * lumps)))
        d = (pts[i + 1] - pts[i - 1]).normalized(); a = d.orthogonal().normalized()
        out = Vector((p.x, p.y, 0)).normalized() if p.xy.length > .01 else a
        a = (out - d * out.dot(d)).normalized(); b = d.cross(a)
        r = size * tp
        rings.append([p + a * r * 1.15, p + b * r, p - a * r * .55, p - b * r])
    g.loft(rings, lambda j, s: cols[(s + (j % 3 == 0)) % 4])

# 3 ondas espirais largas, cada uma com crista de espuma na borda de cima
W = lambda t: .06 + .17 * radius(t)       # meia altura da onda
T = lambda t: .03 + .075 * radius(t)      # espessura
for b, (t0, t1, turns) in enumerate(((.02, .97, 1.9), (.05, .93, 1.75), (.08, .98, 1.8))):
    a0, span = b * 2.0944 + .7, turns * math.tau
    c = ((SEA, SEA, DEEP, ABYSS, ABYSS, SEA), (DEEP, DEEP, ABYSS, ABYSS, ABYSS, DEEP), (AQUA, SEA, DEEP, ABYSS, ABYSS, SEA))[b]
    G["Outer"].band(t0, t1, a0, span, 1.0, W, T, int(turns * 10), lambda j, s, c=c: c[s], power=.34)
    n = int(turns * 10); pts = []
    for i in range(n + 1):
        u = .05 + .9 * i / n; t = t0 + (t1 - t0) * u
        p = funnel(t, a0 + span * u, 1.0, T(t) * .9); p.z += W(t) * math.sin(math.pi * u) ** .34 * .86
        pts.append(p)
    foam(G["Outer"], pts, .10 + .045 * (b != 1), turns * 6)

# miolo: taca fechada, sobe por fora e desce por dentro ate o olho do redemoinho
N = 10
heart = [[Vector((0, 0, 0))]]
path = [(.035, .8), (.1, .8), (.2, .78), (.32, .76), (.45, .76), (.58, .77), (.72, .79), (.84, .82), (.93, .86),
        (.935, .76), (.875, .64), (.80, .50), (.71, .36), (.61, .2)]
for t, k in path:
    heart.append([funnel(t, i * math.tau / N + t * 6.5, k * (1.07 if i % 3 == 0 else .96)) for i in range(N)])
heart.append([spine(.52) + Vector((0, 0, .52 * H))])
def heartcol(j, s):
    if j <= 8: return (DEEP, SEA, DEEP)[(s + j // 4) % 3]
    ring = (SEA, DEEP, DEEP, ABYSS, ABYSS, ABYSS, ABYSS)
    return ring[min(j - 9 + (s % 5 == 0) * -1 if j > 9 else 0, 6)]
G["Inner"].loft(heart, heartcol)


for k in range(2):  # riscos de espuma descendo pela boca
    pts = [funnel(.925 - .2 * i / 9, k * math.pi + 2.9 * i / 9, .80 - .46 * i / 9) + Vector((0, 0, .09)) for i in range(10)]
    foam(G["Inner"], pts, .085, 3, (MINT, FOAM, AQUA, AQUA))

# borda de espuma da boca
foam(G["Outer"], [funnel(.94 + .035 * math.sin(math.pi * i / 18), .2 + 6.1 * i / 18, .93) for i in range(19)], .22, 9)

# disco d'agua: mancha serrilhada + 4 ondas em redemoinho com crista
def disc(n=20):
    ring = lambda r, z, j: [Vector((r * (1 + j * rnd.uniform(-.07, .07)) * math.cos(i * math.tau / n), r * (1 + j * rnd.uniform(-.07, .07)) * math.sin(i * math.tau / n), z)) for i in range(n)]
    G["Base"].loft([ring(1.9, .006, 1), ring(1.35, .06, .5), ring(.8, .09, .5), [Vector((0, 0, .06))]], lambda j, s: (DEEP, SEA, MINT)[min(j, 2)])
disc()
for a0, r0, r1, span, w, up in ((.1, .5, 1.8, 3.9, .22, .30), (3.35, .5, 1.9, 3.8, .22, .34)):
    rings, lip = [], []
    for i in range(11):
        u = i / 10; a = a0 + span * u; tp = math.sin(math.pi * u) ** .6 if 0 < u < 1 else 0
        e = Vector((math.cos(a), math.sin(a), 0)); p = e * (r0 + (r1 - r0) * u) + Vector((0, 0, .05))
        h = up * tp * (1 - .55 * u)
        lip.append(p + e * (w * tp * .25) + Vector((0, 0, h + .11)))
        if tp == 0: rings.append([p]); continue
        rings.append([p + e * (w * tp), p + e * (w * tp * .25) + Vector((0, 0, h)), p - e * (w * tp), p + Vector((0, 0, -.02))])
    G["Base"].loft(rings, lambda j, s: (AQUA, SEA, DEEP, DEEP)[s])
    foam(G["Base"], lip, .085, 6)
# respingos subindo em volta do pe
for i in range(4):
    a = i * 2.4; e = Vector((math.cos(a), math.sin(a), 0)); r = .55 + .09 * (i % 3); h = .75 - .12 * (i % 3)
    G["Base"].stick(e * r + Vector((0, 0, .12)), e * (r + .42) + Vector((-e.y * .3, e.x * .3, h)), .13, 0, FOAM if i % 2 else MINT)
# vento: 3 faixas grandes que abracam o funil, coroa de vento sobre a boca, anel no chao e riscos soltos
for t0, t1, a0, span, off, w, up in ((.08, .62, .4, 6.6, .62, .17, 0), (.34, .90, 2.9, 6.0, .78, .21, 0), (.62, 1.04, 5.0, 5.4, .72, .22, .25),
                                     (.99, 1.12, -.6, 3.9, .10, .20, .35), (1.03, 1.19, 2.7, 3.4, -.45, .15, .30),
                                     (.045, .075, 1.9, 4.6, 1.5, .11, .25), (.06, .09, 5.1, 3.6, 1.3, .09, .20)):
    G["Wind"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t: .035, int(span * 2.85), lambda j, s: (HOT, FOAM, MINT, FOAM)[s], sides=4, power=.75, off=off, lift=up)
for t0, t1, a0, span, off, w in ((.78, .86, 1.2, 2.2, 1.25, .07), (.52, .60, -2.2, 2.2, 1.20, .065), (.24, .31, .6, 2.4, 1.10, .055)):
    G["Wind"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t: .02, 7, lambda j, s: (HOT, FOAM, MINT)[s], sides=3, power=.8, off=off)

# 8 gotas facetadas em forma de lagrima: (t, angulo, afastamento, raio)
def drop(p, r, tail):
    tail = tail.normalized(); a = tail.orthogonal().normalized(); b = tail.cross(a)
    ring = lambda z, k: [p + tail * (z * r) + (a * math.cos(i * math.tau / 6) + b * math.sin(i * math.tau / 6)) * (k * r) for i in range(6)]
    G["Debris"].loft([[p - tail * r], ring(-.62, .78), ring(.1, 1.0), ring(.95, .52), [p + tail * (2.3 * r)]],
                     lambda j, s: HOT if (j, s % 6) in ((1, 1), (2, 1)) else (MINT, MINT, AQUA)[(s + j) % 3])
for t, a, off, r in ((.55, 3.35, .95, .25), (.20, 3.7, .75, .15), (.52, -.15, .85, .20), (.30, -.7, 1.0, .17),
                     (.78, 2.7, .65, .13), (.70, -.35, .75, .14), (.95, 3.6, .70, .18), (.42, 1.6, .85, .15)):
    p = funnel(t, a, 1.0, off)
    drop(p, r, Vector((math.sin(a) * .6, -math.cos(a) * .6, .85)))

# brilhos emissivos (com parcimonia): 3 veios de luz na agua
for t0, t1, a0, span in ((.62, .76, -2.4, 1.7), (.34, .45, -1.4, 1.8), (.87, .90, -2.9, 1.5)):
    G["Sparks"].band(t0, t1, a0, span, 1.0, lambda t: .03, lambda t: .015, 7, lambda j, s: (HOT, MINT, MINT)[s], sides=3, power=.8, off=.28)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("Typhoon_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("Typhoon_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "Typhoon_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.9
    return m
MAT, GLOW = material("Typhoon_Mat", False), material("Typhoon_Glow", True)

root = bpy.data.objects.new("Typhoon", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("Typhoon_" + name); me.from_pydata(g.v, [], g.f)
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
    o = bpy.data.objects.new("Typhoon_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
