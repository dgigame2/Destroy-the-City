# Maelstrom (High-Tier, nivel 20): tornado aquatico. Funil em S de 3 fitas de agua, miolo azul-marinho, anel de espuma na boca,
# poca com ondas em espiral na base (o diferencial), folhas e respingos em orbita e veios de brilho.
# Roda dentro do Blender; cria so a cena "Maelstrom". Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\Maelstrom"
NAME, H = "Maelstrom", 7.4
rnd = random.Random(20)
COL = ["0F2A4A", "163F6E", "1F5A93", "2F7BB8", "5FA6D6", "EAF6FB", "2F6B3A", "B5D9EA", "7FE0FF", "E0FBFF"]
NAVY, DEEP, DARK, MID, SEA, FOAM, LEAF, CAP, GLOW, HOT = range(len(COL))

PROFILE = [(0, .05), (.05, .36), (.12, .7), (.25, 1.1), (.4, 1.55), (.55, 2.1), (.7, 2.8), (.82, 3.5), (.92, 4.1), (1, 4.4)]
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

# 3 fitas largas de agua: azul fundo na borda de baixo, azul medio no meio, espuma no alto
W = lambda t: .14 + .24 * radius(t)
T = lambda t: .07 + .11 * radius(t)
for b, (t0, t1, turns) in enumerate(((.0, .97, 1.9), (.04, .93, 1.75), (.07, .99, 1.8))):
    a0, span = b * 2.0944 + .7, turns * math.tau
    c = ((SEA, MID, DARK, DEEP, DEEP, MID), (MID, DARK, DEEP, NAVY, NAVY, DARK), (FOAM, SEA, MID, DARK, DEEP, SEA))[b]
    G["Outer"].band(t0, t1, a0, span, 1.0, W, T, int(turns * 10), lambda j, s, c=c: c[s], power=.34)

# miolo: taca de agua escura, sobe por fora e desce por dentro (a boca vira uma bacia funda)
N = 10
heart = [[Vector((0, 0, 0))]]
path = [(.035, .8), (.1, .8), (.2, .78), (.32, .76), (.45, .76), (.58, .77), (.72, .79), (.84, .82), (.93, .88),
        (.935, .78), (.875, .64), (.80, .50), (.71, .36), (.61, .2)]
for t, k in path:
    heart.append([funnel(t, i * math.tau / N + t * 6.5, k * (1.08 if i % 3 == 0 else .95)) for i in range(N)])
heart.append([spine(.52) + Vector((0, 0, .52 * H))])
def heartcol(j, s):
    if j <= 1: return DEEP
    if j <= 8: return (DEEP, NAVY, DEEP, DARK)[(s + j // 3) % 4]
    return (NAVY, DEEP, NAVY, DARK, NAVY, NAVY, NAVY)[min(j - 9, 6)]
G["Inner"].loft(heart, heartcol)

# coroa: dois aneis de espuma em espiral na boca (a agua transbordando), em vez de nuvem
G["Smoke"].band(.88, 1.0, -.4, 2 * math.tau, 1.03, lambda t: .55, lambda t: .26, 30, lambda j, s: (FOAM, SEA, MID, MID, SEA, FOAM)[s], power=.28)
G["Smoke"].band(.80, .90, 2.2, 1.6 * math.tau, 1.0, lambda t: .3, lambda t: .15, 22, lambda j, s: (SEA, MID, DEEP, DEEP, MID, SEA)[s], power=.3)

# cristas de onda: abas de espuma que saem da parede do funil, viradas para fora (agua curvando)
for i in range(10):
    t = .16 + .08 * i; a = i * 2.4 + .3
    p = funnel(t, a, 1.04)
    out = radial(a) * 1.0
    G["Smoke"].lens(p, tangent(a) * .8 + Vector((0, 0, .45)), out, .75 + .6 * radius(t), .26 + .09 * radius(t), .1, (FOAM, SEA, MID, SEA), bend=.28, stations=3)

# base: pouca agua, bem fluida. Lamina fina e baixa + 2 ondas em espiral esguias + 2 arcos de marola, sem blocos
rings = [[Vector((0, 0, .06))]]
for r in (1.0, 2.0, 3.0, 3.7):
    rings.append([Vector((r * math.cos(i * math.tau / 24), r * math.sin(i * math.tau / 24), .07 + .035 * math.sin(3 * (i * math.tau / 24) - r * 1.5))) for i in range(24)])
rings.append([Vector((3.7 * math.cos(i * math.tau / 24), 3.7 * math.sin(i * math.tau / 24), 0)) for i in range(24)])
rings.append([Vector((0, 0, 0))])
G["Base"].loft(rings, lambda j, s: (DEEP, DARK, MID, DARK, DEEP, DEEP)[min(j, 5)])

def wave(a0, r0, r1, span, w, up, h, n, cols):
    ring = []
    for i in range(n):
        u = i / (n - 1); a = a0 + span * u
        tp = math.sin(math.pi * u) ** .6 * (1 + .3 * math.sin(u * math.pi * 4)) if 0 < u < 1 else 0
        e = radial(a); p = e * (r0 + (r1 - r0) * u) + Vector((0, 0, .08 + up * u * u))
        if tp == 0: ring.append([p]); continue
        ring.append([p + e * (w * tp * x) + Vector((0, 0, h * tp * y)) for x, y in ((1, 0), (.15, 1), (-.7, .35), (.1, -.1))])
    G["Base"].loft(ring, lambda j, s: cols[s])
for a0, r0, r1, span in ((.3, .6, 3.2, 4.4), (3.4, .7, 3.4, 4.2)):
    wave(a0, r0, r1, span, .26, .35, .6, 16, (MID, FOAM, SEA, DEEP))
for a0, r, span in ((.0, 2.3, 2.6), (3.3, 3.0, 2.6)):
    wave(a0, r, r + .1, span, .18, 0, .3, 10, (SEA, FOAM, MID, DEEP))
# respingo fino em volta da ponta
for i in range(6):
    a = i * math.tau / 6 + .3
    p = radial(a) * (.8 + .2 * (i % 2)) + Vector((0, 0, .25))
    G["Base"].lens(p, radial(a) * .3 + Vector((0, 0, 1)), tangent(a), 1.4 + .4 * (i % 3) / 2, .18, .08, (FOAM, SEA, CAP, SEA), bend=.3, stations=3)
for i in range(2):
    a = i * 2.9 + .5; r = 1.5 + .9 * i
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), .9 + .5 * i)), .14, FOAM, CAP, squash=(1, 1, 1.1), jit=.2)

# mechas de agua ao redor
for t0, t1, a0, span, off, w in ((.18, .42, .9, 2.4, .60, .12), (.45, .70, 3.5, 2.3, .70, .17), (.72, .99, 1.7, 2.2, .75, .22)):
    G["Debris"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t, w=w: w * .35, 8, lambda j, s: (SEA, MID, DARK, SEA)[s], sides=4, power=.65, off=off)

# orbitando: 4 folhas (palmeira) e 4 bolas de espuma
for i, (t, a, off) in enumerate(((.20, .5, .75), (.36, 3.6, .85), (.52, -1.0, .90), (.68, 1.9, .85))):
    p = funnel(t, a, 1.0, off)
    G["Debris"].lens(p, tangent(a) + Vector((0, 0, .5)), radial(a), .62, .13, .05, (LEAF, LEAF, DEEP, LEAF))
for i, (t, a, off, s) in enumerate(((.14, 2.4, .8, .12), (.30, -.2, .9, .15), (.46, 4.6, .85, .13), (.60, 1.0, .95, .17))):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, FOAM, CAP, jit=.25)

# brilho: 6 gotas/faiscas e 2 veios finos de agua iluminada (so aqui o brilho)
for i in range(6):
    t = .14 + .13 * i; a = i * 2.55 + .8
    p = funnel(t, a, 1.0, .55 + .25 * (i % 3))
    d = tangent(a) * .1 + Vector((0, 0, .08))
    G["Sparks"].loft([[p - d], [p + radial(a) * .035, p + Vector((0, 0, .035)), p - radial(a) * .035, p - Vector((0, 0, .035))], [p + d]], lambda j, s: HOT if i % 2 else GLOW)
for t0, t1, a0, span in ((.45, .62, -2.4, 1.7), (.74, .84, -1.4, 1.6)):
    G["Sparks"].band(t0, t1, a0, span, 1.0, lambda t: .04, lambda t: .018, 7, lambda j, s: (HOT, GLOW, GLOW)[s], sides=3, power=.8, off=.28)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("Maelstrom_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("Maelstrom_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "Maelstrom_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.9
    return m
MAT, GLOW = material("Maelstrom_Mat", False), material("Maelstrom_Glow", True)

root = bpy.data.objects.new("Maelstrom", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("Maelstrom_" + name); me.from_pydata(g.v, [], g.f)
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
    o = bpy.data.objects.new("Maelstrom_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
