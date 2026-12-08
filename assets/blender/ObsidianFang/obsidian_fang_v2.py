# Obsidian Fang (High-Tier): tornado de obsidiana. 3 fitas largas pretas com presas e espinhos, miolo vazio, coroa de fumaca cinza-escura,
# fissuras violeta/magenta, cristais em orbita e pontas de obsidiana saindo do chao rachado. Roda dentro do Blender; cria so a cena "ObsidianFang". Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\ObsidianFang"
NAME, H = "ObsidianFang", 6.8
rnd = random.Random(23)
COL = ["0A070D", "14101A", "2A2230", "4A4252", "6B5F6E", "3A2760", "7A3CC8", "B44CFF", "FF4FD8", "22191F", "FF8A3C", "2B1648"]
VOID, DARK, MID, HIGH, ASH, CRYD, CRYS, GLOW, HOT, ROCK, EMBER, PURP = range(len(COL))

PROFILE = [(0, .04), (.05, .3), (.12, .62), (.25, 1.05), (.4, 1.55), (.55, 2.05), (.7, 2.6), (.85, 3.1), (1, 3.5)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

def spine(t):  # S suave; pe reto para a ponta nao orbitar
    t = min(max(t, 0), 1.3); k = min(t / .45, 1); k = k * k * (3 - 2 * k)
    return Vector((k * (-.8 * math.sin(math.pi * 1.6 * (t - .12)) + .55 * t), .3 * k * math.sin(math.pi * 1.5 * t), 0))

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca; a boca sobe do lado esquerdo-fundo
    r = radius(t) * k + off; c = spine(t)
    tilt = .3 * max(0, t - .45) / .55 * radius(t) * math.cos(a - 2.5)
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
    def fang(self, p, d, length, width, col, cols=None):  # presa: piramide de 4 lados fechada, base em p, ponta em p + d*length
        d = d.normalized(); s = d.orthogonal().normalized(); q = d.cross(s)
        ring = [p + (s * math.cos(i * 1.5708) + q * math.sin(i * 1.5708)) * width for i in range(4)]
        self.loft([ring, [p + d * length]], lambda j, k: cols[k] if cols else col)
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
tangent = lambda a: Vector((-math.sin(a), math.cos(a), 0))
radial = lambda a: Vector((math.cos(a), math.sin(a), 0))

# fitas pretas largas (3, ~2 voltas) POR CIMA de faixas de energia violeta: a luz aparece nas frestas
W = lambda t: .13 + .17 * radius(t)
T = lambda t: .08 + .1 * radius(t)
bands = ((.0, .97, 1.9), (.03, .94, 1.8), (.06, .99, 1.85))
for b, (t0, t1, turns) in enumerate(bands):
    a0, span = b * 2.0944 + .5, turns * math.tau
    c = ((HIGH, MID, DARK, VOID, VOID, MID), (MID, DARK, VOID, VOID, DARK, MID), (HIGH, HIGH, MID, DARK, VOID, MID))[b]
    G["Outer"].band(t0, t1, a0, span, 1.07, W, T, int(turns * 8), lambda j, s, c=c: c[s], power=.32)
    # faixa de energia entre as fitas (mesma espiral, deslocada, mais larga e mais por dentro)
    a1 = a0 + 2.0944 / 2
    G["Sparks"].band(t0 + .02, t1 - .02, a1, span, .97, lambda t: W(t) * 1.9, lambda t: T(t) * .6, int(turns * 8), lambda j, s: (HOT, GLOW, GLOW, PURP, PURP, GLOW)[s], power=.3)
    # lascas de obsidiana na crista de cada fita
    for k in range(6):
        u = .1 + .84 * (k + .4 * (b % 2)) / 6; t = t0 + (t1 - t0) * u; a = a0 + span * u
        p = funnel(t, a, 1.08); p.z += W(t) * .8
        G["Outer"].lens(p, radial(a) * .7 + Vector((0, 0, 1)), tangent(a), .9 + .9 * radius(t) * .3, .16 + .08 * radius(t), .06, (HIGH, MID, DARK, MID), bend=.2, stations=3)

# miolo roxo escuro recuado (aparece pelas frestas)
N = 9
heart = [[Vector((0, 0, 0))]]
path = [(.04, .8), (.12, .8), (.24, .78), (.38, .77), (.52, .78), (.66, .8), (.8, .84), (.92, .9), (.935, .8), (.87, .64), (.78, .48), (.66, .3)]
for t, k in path:
    heart.append([funnel(t, i * math.tau / N + t * 6.0, k * (1.1 if i % 3 == 0 else .94)) for i in range(N)])
heart.append([spine(.5) + Vector((0, 0, .5 * H))])
G["Inner"].loft(heart, lambda j, s: PURP if j <= 3 else (VOID, PURP, VOID, DARK)[(s + j // 3) % 4])

# coroa: 3 aneis largos de fumaca escura + 12 laminas grandes de obsidiana abertas em leque
G["Smoke"].band(.88, 1.0, -.4, 2.1 * math.tau, 1.1, lambda t: .36, lambda t: .2, 24, lambda j, s: (HIGH, ASH, MID, DARK, MID, ASH)[s], power=.26)
G["Smoke"].band(.74, .86, 2.2, 1.9 * math.tau, 1.07, lambda t: .3, lambda t: .17, 20, lambda j, s: (ASH, MID, DARK, VOID, DARK, MID)[s], power=.28)
G["Smoke"].band(.58, .70, 4.1, 1.7 * math.tau, 1.06, lambda t: .26, lambda t: .15, 16, lambda j, s: (MID, DARK, VOID, VOID, DARK, ASH)[s], power=.28)
for i in range(10):
    a = i * math.tau / 10 + .15; t = .975 + .02 * (i % 2)
    p = funnel(t, a, 1.1) + Vector((0, 0, .1))
    G["Smoke"].lens(p, radial(a) * (.9 + .3 * (i % 3)) + Vector((0, 0, 1)), tangent(a), 2.0 + 1.1 * (i % 3) / 2, .42, .1, (HIGH, MID, DARK, VOID), bend=.2, stations=4)
# laminas no meio do corpo, inclinadas para fora
for i in range(5):
    t = .3 + .14 * i; a = i * 2.4 + .4
    p = funnel(t, a, 1.1)
    G["Smoke"].lens(p, radial(a) * 1.1 + Vector((0, 0, .5)), tangent(a), 1.5 + .6 * radius(t) * .3, .3, .09, (MID, DARK, VOID, MID), bend=.25, stations=3)

# base: chao rachado (lajes grandes), 14 presas altas e fissuras brilhando
for i in range(11):
    a = i * math.tau / 11 + rnd.uniform(-.15, .15); r = .9 + .7 * (i % 3) + rnd.uniform(0, .4)
    base = radial(a) * r + Vector((0, 0, -.05))
    G["Base"].fang(base, radial(a) * (.5 + .1 * (i % 2)) + Vector((0, 0, 1)), 1.0 + .6 * (i % 3) + rnd.uniform(0, .4), .17 + .04 * (i % 2), DARK, cols=[HIGH, MID, VOID, MID])
for i in range(6):
    a = i * 1.05 + .5; r = 2.0 + .5 * (i % 2)
    G["Base"].rock(radial(a) * r + Vector((0, 0, .12)), .55, ROCK, MID, squash=(1.5, 1.1, .3), jit=.2)
for i in range(6):  # fissuras radiais no chao
    a = i * math.tau / 6 + .2; r0 = .5; ln = 2.0 + .7 * (i % 3)
    G["Sparks"].lens(radial(a) * (r0 + ln / 2) + Vector((0, 0, .06)), radial(a), Vector((0, 0, 1)), ln, .07, .03, (HOT, GLOW, GLOW, PURP), bend=0, stations=4)

# estilhacos em orbita: cristais violeta (lancas) e pedras de obsidiana + brasas
for i, (t, a, off) in enumerate(((.14, 2.4, .9), (.26, -.2, 1.0), (.4, 4.6, 1.0), (.54, 1.0, 1.1), (.66, 3.3, 1.1), (.78, 5.5, 1.0), (.22, 5.0, 1.1), (.46, 2.0, 1.2), (.6, 0.3, 1.2), (.72, 4.0, 1.2))):
    p = funnel(t, a, 1.0, off)
    if i % 3 == 0:
        G["Debris"].rock(p, .2 + .04 * (i % 3), ROCK, MID, jit=.3)
    else:
        G["Debris"].lens(p, tangent(a) * .5 + Vector((0, 0, 1)), radial(a), .9 + .2 * (i % 3), .12, .07, (CRYS, CRYD, CRYS, CRYD), bend=.1, stations=3)
for i in range(7):  # brasas laranja subindo
    t = .08 + .09 * i; a = i * 2.2 + .7
    p = funnel(t, a, 1.0, .9 + .3 * (i % 3))
    G["Sparks"].rock(p, .06, EMBER, HOT, jit=.15)
# veios finos magenta sobre a faixa de energia
for t0, t1, a0, span in ((.42, .66, -2.2, 1.9), (.72, .9, -1.2, 1.7), (.16, .34, 1.3, 1.6)):
    G["Sparks"].band(t0, t1, a0, span, 1.1, lambda t: .04, lambda t: .02, 7, lambda j, s: (HOT, HOT, GLOW)[s], sides=3, power=.8, off=.05)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("ObsidianFang_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("ObsidianFang_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "ObsidianFang_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.9
    return m
MAT, GLOWM = material("ObsidianFang_Mat", False), material("ObsidianFang_Glow", True)

root = bpy.data.objects.new("ObsidianFang", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("ObsidianFang_" + name); me.from_pydata(g.v, [], g.f)
    me.materials.append(GLOWM if name == "Sparks" else MAT)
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
    o = bpy.data.objects.new("ObsidianFang_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
