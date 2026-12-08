# Ash Twister (High-Tier, nivel 22): tornado de cinza e poeira, nao de vento. Funil em S de 3 fitas largas cinza,
# miolo escuro de fumaca, nuvem de cinza no topo, redemoinho de poeira no pe, pedras em orbita e veios de brasa.
# Roda dentro do Blender; cria so a cena "AshTwister". Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\AshTwister"
NAME, H = "AshTwister", 5.4
rnd = random.Random(22)
COL = ["14161A", "2E3A3F", "55595E", "8E9194", "D4D6D8", "ECEDEE", "8C7B6A", "4B4540", "FF8C00", "FFD27A", "B3261E"]
BLACK, SMOKE, DARK, MID, LIGHT, PALE, DUST, ROCK, EMBER, HOT, MAGMA = range(len(COL))

PROFILE = [(0, .03), (.05, .20), (.12, .34), (.22, .52), (.35, .82), (.5, 1.28), (.65, 1.85), (.8, 2.42), (.92, 2.8), (1, 2.95)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

def spine(t):  # S suave; pe reto para a ponta nao orbitar
    t = min(max(t, 0), 1.3); k = min(t / .45, 1); k = k * k * (3 - 2 * k)
    return Vector((k * (-.36 * math.sin(math.pi * 1.7 * (t - .12)) + .20 * t), .12 * k * math.sin(math.pi * 1.5 * t), 0))

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca; a boca sobe do lado esquerdo-fundo
    r = radius(t) * k + off; c = spine(t)
    tilt = .13 * max(0, t - .5) / .5 * radius(t) * math.cos(a - 2.5)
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

G = {n: Geo() for n in ("Outer", "Inner", "Base", "Smoke", "Debris", "Sparks")}
bez = lambda P, u: P[0] * (1 - u) ** 3 + P[1] * 3 * (1 - u) ** 2 * u + P[2] * 3 * (1 - u) * u * u + P[3] * u ** 3

tangent = lambda a: Vector((-math.sin(a), math.cos(a), 0))
radial = lambda a: Vector((math.cos(a), math.sin(a), 0))

# 3 fitas largas de cinza: escura na borda de baixo, cinza no meio, clara no alto (facetas bem separadas)
W = lambda t: .07 + .17 * radius(t)
T = lambda t: .03 + .06 * radius(t)
for b, (t0, t1, turns) in enumerate(((.0, .97, 1.9), (.04, .93, 1.75), (.07, .99, 1.8))):
    a0, span = b * 2.0944 + .7, turns * math.tau
    c = ((LIGHT, MID, DARK, SMOKE, SMOKE, MID), (MID, DARK, SMOKE, ROCK, ROCK, DARK), (PALE, LIGHT, MID, DARK, SMOKE, LIGHT))[b]
    G["Outer"].band(t0, t1, a0, span, 1.0, W, T, int(turns * 10), lambda j, s, c=c: c[s], power=.34)

# borda grossa da boca
G["Outer"].band(.93, .97, -.6, 6.9, 1.0, lambda t: .19, lambda t: .13, 18, lambda j, s: (LIGHT, MID, DARK, DARK, MID, PALE)[s], power=.3)

# miolo: taca de fumaca escura, sobe por fora e desce por dentro
N = 10
heart = [[Vector((0, 0, 0))]]
path = [(.035, .8), (.1, .8), (.2, .78), (.32, .76), (.45, .76), (.58, .77), (.72, .79), (.84, .82), (.93, .88),
        (.935, .78), (.875, .64), (.80, .50), (.71, .36), (.61, .2)]
for t, k in path:
    heart.append([funnel(t, i * math.tau / N + t * 6.5, k * (1.08 if i % 3 == 0 else .95)) for i in range(N)])
heart.append([spine(.52) + Vector((0, 0, .52 * H))])
def heartcol(j, s):
    if j <= 1: return ROCK
    if j <= 8: return (SMOKE, BLACK, SMOKE, DARK)[(s + j // 3) % 4]
    return (BLACK, SMOKE, BLACK, DARK, BLACK, BLACK, BLACK)[min(j - 9, 6)]
G["Inner"].loft(heart, heartcol)

# nuvem de cinza no topo: blocos faceted escuros, mais altos atras e a esquerda (boca inclinada)
for i in range(9):
    a = i * math.tau / 9 + .2
    lean = max(0, math.cos(a - 2.5))
    p = funnel(.96, a, .92 + .05 * (i % 2), .1) + Vector((0, 0, .02 + .22 * lean + .06 * (i % 3)))
    G["Smoke"].rock(p, .8 + .2 * lean + .06 * (i % 2), BLACK if i % 3 else SMOKE, DARK, squash=(1.35, 1.35, .6), jit=.2)
for i in range(4):
    a = i * 1.6 + 2.0
    G["Smoke"].rock(funnel(1.0, a, .5, 0) + Vector((0, 0, .3 + .2 * i)), .72 - .08 * i, SMOKE, DARK, squash=(1.3, 1.3, .6), jit=.18)

# pe: redemoinho de poeira (linguas baixas) e pedras no chao
for a0, r0, r1, span, w, up in ((.2, .45, 2.0, 3.9, .30, .30), (2.3, .6, 2.45, 3.4, .27, .18), (4.4, .4, 1.9, 3.8, .24, .42)):
    rings = []
    for i in range(12):
        u = i / 11; a = a0 + span * u; tp = math.sin(math.pi * u) ** .6 * (1 + .35 * math.sin(u * math.pi * 5)) if 0 < u < 1 else 0
        e = radial(a); p = e * (r0 + (r1 - r0) * u) + Vector((0, 0, .06 + up * u * u))
        if tp == 0: rings.append([p]); continue
        rings.append([p + e * (w * tp * x) + Vector((0, 0, w * tp * h)) for x, h in ((1, 0), (.1, .8), (-.65, .3), (.1, -.08))])
    G["Base"].loft(rings, lambda j, s, a0=a0: (DUST, DUST, MID, DUST)[s])
for i in range(7):
    a = i * 2.4; r = .55 + .2 * i; s = .24 - .016 * i
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), s * .75)), s, ROCK, DUST, squash=(1.3, 1.3, .6), jit=.16)

# mechas de fumaca ao redor
for t0, t1, a0, span, off, w in ((.18, .42, .9, 2.4, .60, .12), (.45, .70, 3.5, 2.3, .70, .17), (.72, .99, 1.7, 2.2, .75, .22)):
    G["Debris"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t, w=w: w * .35, 8, lambda j, s: (MID, DARK, SMOKE, MID)[s], sides=4, power=.65, off=off)

# pedras e entulho em orbita: 8 blocos, alguns com face em brasa
for i, (t, a, off, s) in enumerate(((.12, .5, .70, .12), (.22, 3.6, .80, .17), (.31, -1.0, .85, .13), (.40, 1.9, .75, .10), (.49, -.1, .95, .21),
                                    (.58, 3.2, .90, .15), (.66, 5.4, .85, .11), (.74, .3, .80, .18))):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, ROCK if i % 3 else DARK, MAGMA if i % 4 == 0 else MID, jit=.3)

# brasas: 6 faiscas pequenas e 2 veios de brasa (so aqui o brilho)
for i in range(6):
    t = .14 + .13 * i; a = i * 2.55 + .8
    p = funnel(t, a, 1.0, .55 + .25 * (i % 3))
    d = tangent(a) * .12 + Vector((0, 0, .09))
    G["Sparks"].loft([[p - d], [p + radial(a) * .035, p + Vector((0, 0, .035)), p - radial(a) * .035, p - Vector((0, 0, .035))], [p + d]], lambda j, s: HOT if i % 2 else EMBER)
for t0, t1, a0, span in ((.45, .62, -2.4, 1.7), (.74, .84, -1.4, 1.6)):
    G["Sparks"].band(t0, t1, a0, span, 1.0, lambda t: .04, lambda t: .018, 7, lambda j, s: (HOT, EMBER, EMBER)[s], sides=3, power=.8, off=.28)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("AshTwister_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("AshTwister_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "AshTwister_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.9
    return m
MAT, GLOW = material("AshTwister_Mat", False), material("AshTwister_Glow", True)

root = bpy.data.objects.new("AshTwister", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("AshTwister_" + name); me.from_pydata(g.v, [], g.f)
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
    o = bpy.data.objects.new("AshTwister_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
