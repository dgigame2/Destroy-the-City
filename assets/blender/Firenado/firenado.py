# Firenado (High-Tier): tornado de fogo com cinzas. Funil em S, 3 fitas de fogo com labaredas,
# miolo vermelho escuro com boca incandescente, coroa de chamas, redemoinho de cinza no pe, fumaca e brasas.
# Roda dentro do Blender; cria so a cena "Firenado" e nao mexe nas outras. Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\Firenado"
NAME, H = "Firenado", 5.4
rnd = random.Random(9)
COL = ["30282B", "5C4D4F", "4E130F", "821F18", "CB3514", "FF761A", "FFBC3E", "FFF1AB", "FFFBE0"]
SMOKE, ASH, EMBER, DEEP, VERM, ORANGE, GOLD, PALE, HOT = range(len(COL))

PROFILE = [(0, .03), (.05, .22), (.12, .38), (.22, .58), (.35, .92), (.5, 1.45), (.65, 2.08), (.8, 2.72), (.92, 3.12), (1, 3.28)]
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

def flame(g, base, along, up, length, width, cols, seg=4, curl=.55):
    # labareda: sai de base, vai no sentido do giro (along) e vira para cima, afinando ate a ponta
    along, up = along.normalized(), up.normalized()
    # sobe, deita no sentido do giro e levanta a ponta em gancho
    P = [base, base + along * length * .05 + up * length * curl * 1.1, base + along * length * .95 + up * length * curl * .25,
         base + along * length * .92 + up * length * curl * 1.45]
    rings = [[]] * 0
    for i in range(seg + 1):
        u = i / seg; p = bez(P, u)
        if i == seg: rings.append([p]); continue
        d = (bez(P, min(u + .05, 1)) - bez(P, max(u - .05, 0))).normalized()
        side = along.cross(up).normalized(); n = d.cross(side).normalized()
        w = width * (1 - u) ** .8 * (.85 + .6 * math.sin(math.pi * min(u * 1.8, 1)))
        rings.append([p + n * w, p + side * w * .32, p - n * w * .8, p - side * w * .32])
    g.loft(rings, lambda j, s: cols[min(j, len(cols) - 1)] if s % 3 else cols[min(j + 1, len(cols) - 1)])

tangent = lambda a: Vector((-math.sin(a), math.cos(a), 0))
radial = lambda a: Vector((math.cos(a), math.sin(a), 0))

# 3 fitas de fogo largas + labaredas escapando da borda de cima
W = lambda t: .06 + .165 * radius(t)
T = lambda t: .03 + .06 * radius(t)
for b, (t0, t1, turns) in enumerate(((.0, .96, 1.9), (.04, .92, 1.75), (.07, .98, 1.8))):
    a0, span = b * 2.0944 + .7, turns * math.tau
    c = ((GOLD, ORANGE, VERM, DEEP, DEEP, ORANGE), (ORANGE, VERM, DEEP, EMBER, EMBER, VERM), (GOLD, ORANGE, VERM, EMBER, DEEP, ORANGE))[b]
    G["Outer"].band(t0, t1, a0, span, 1.0, W, T, int(turns * 10), lambda j, s, c=c: c[s], power=.34)
    for i, u in enumerate((.26, .44, .60, .74, .86)):
        t = t0 + (t1 - t0) * u; a = a0 + span * u
        p = funnel(t, a, 1.0, T(t) * .4); p.z += W(t) * .62
        L = (.65 + .46 * radius(t)) * (1.15 if i % 2 else .85)
        flame(G["Outer"], p, tangent(a) + radial(a) * .5, Vector((0, 0, 1)), L, W(t) * .75, (ORANGE, ORANGE, GOLD) if (i + b) % 3 else (VERM, ORANGE, ORANGE), seg=3, curl=.5)

# coroa de chamas: alturas desiguais, mais altas atras e a esquerda
for i in range(9):  # baixas e deitadas, para a coroa nao roubar a cena
    a = i * math.tau / 9 + .15
    big = .5 * max(0, math.cos(a - 2.4)) + (.25 if i % 3 == 0 else 0) + .25 * max(0, math.cos(a + .2))
    flame(G["Outer"], funnel(.94, a, .97) - Vector((0, 0, .14)), tangent(a) + radial(a) * .2, Vector((0, 0, 1)), 1.3 + big * .5, .27 + big * .06,
          (DEEP, VERM, VERM, ORANGE, ORANGE, GOLD), seg=6, curl=.34)

# borda grossa da boca
G["Outer"].band(.93, .97, -.6, 6.9, 1.0, lambda t: .19, lambda t: .13, 18, lambda j, s: (ORANGE, VERM, DEEP, DEEP, VERM, GOLD)[s], power=.3)

# miolo: taca fechada, sobe por fora e desce por dentro ate o olho incandescente
N = 10
heart = [[Vector((0, 0, 0))]]
path = [(.035, .8), (.1, .8), (.2, .78), (.32, .76), (.45, .76), (.58, .77), (.72, .79), (.84, .82), (.93, .88),
        (.935, .78), (.875, .64), (.80, .50), (.71, .36), (.61, .2)]
for t, k in path:
    heart.append([funnel(t, i * math.tau / N + t * 6.5, k * (1.08 if i % 3 == 0 else .95)) for i in range(N)])
heart.append([spine(.52) + Vector((0, 0, .52 * H))])
def heartcol(j, s):
    if j == 0: return GOLD
    if j == 1: return ORANGE
    if j <= 8: return (DEEP, EMBER, VERM, EMBER)[(s + j // 3) % 4]
    ring = (GOLD, VERM, DEEP, EMBER, EMBER, SMOKE, SMOKE)
    return ring[min(j - 9, 6)] if s % 5 else (ORANGE if j < 12 else VERM)
G["Inner"].loft(heart, heartcol)
for k in range(2):  # riscos de fogo girando para dentro da boca
    G["Inner"].band(.74, .90, k * math.pi + .6, 3.0, .66, lambda t: .09, lambda t: .03, 9, lambda j, s: (GOLD, ORANGE, VERM)[s], sides=3, power=.7, off=.10, lift=0)

# pe: redemoinho de cinza (linguas baixas e onduladas) e bolotas de cinza
for a0, r0, r1, span, w, up in ((.2, .45, 2.0, 3.9, .30, .30), (2.3, .6, 2.45, 3.4, .27, .18), (4.4, .4, 1.9, 3.8, .24, .42)):
    rings = []
    for i in range(12):
        u = i / 11; a = a0 + span * u; tp = math.sin(math.pi * u) ** .6 * (1 + .35 * math.sin(u * math.pi * 5)) if 0 < u < 1 else 0
        e = radial(a); p = e * (r0 + (r1 - r0) * u) + Vector((0, 0, .06 + up * u * u))
        if tp == 0: rings.append([p]); continue
        rings.append([p + e * (w * tp * x) + Vector((0, 0, w * tp * h)) for x, h in ((1, 0), (.1, .8), (-.65, .3), (.1, -.08))])
    G["Base"].loft(rings, lambda j, s, a0=a0: (ASH, ASH, SMOKE, SMOKE)[s])
for i in range(7):
    a = i * 2.4; r = .55 + .2 * i; s = .24 - .016 * i
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), s * .75)), s, SMOKE, ASH, squash=(1.3, 1.3, .6), jit=.16)
for i in range(5):  # labaredas lambendo o pe
    a = i * math.tau / 5 + .4
    flame(G["Base"], radial(a) * .22 + Vector((0, 0, .12)), tangent(a) + radial(a) * .5, Vector((0, 0, 1)), .72, .15, (GOLD, ORANGE, VERM), seg=3, curl=.5)

# fumaca: 4 mechas escuras subindo em volta, cada uma terminando em bolotas
for t0, t1, a0, span, off, w in ((.18, .42, .9, 2.4, .60, .12), (.45, .70, 3.5, 2.3, .70, .17), (.72, .99, 1.7, 2.2, .75, .22), (.80, 1.08, 4.6, 2.0, .60, .20)):
    G["Smoke"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t, w=w: w * .35, 8, lambda j, s: (ASH, SMOKE, SMOKE, ASH)[s], sides=4, power=.65, off=off)
    for i in range(2):
        u = .88 + .14 * i
        G["Smoke"].rock(funnel(t0 + (t1 - t0) * u, a0 + span * u, 1.0, off + .09 * i), w * (.85 - .2 * i), SMOKE, ASH, jit=.2)

# brasas e cinzas em orbita: 10 pedras escuras com face em brasa
for i, (t, a, off, s) in enumerate(((.12, .5, .70, .12), (.22, 3.6, .80, .17), (.31, -1.0, .85, .13), (.40, 1.9, .75, .10), (.49, -.1, .95, .21),
                                    (.58, 3.2, .90, .15), (.66, 5.4, .85, .11), (.74, .3, .80, .18))):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, SMOKE if i % 3 else ASH, VERM if i % 2 else ORANGE, jit=.3)

# brilhos emissivos: faiscas alongadas subindo e 3 veios de fogo
for i in range(10):
    t = .1 + .095 * i; a = i * 2.55 + .8
    p = funnel(t, a, 1.0, .55 + .25 * (i % 3))
    d = tangent(a) * .12 + Vector((0, 0, .09))
    G["Sparks"].loft([[p - d], [p + radial(a) * .035, p + Vector((0, 0, .035)), p - radial(a) * .035, p - Vector((0, 0, .035))], [p + d]], lambda j, s: GOLD if i % 2 else PALE)
for t0, t1, a0, span in ((.60, .74, -2.4, 1.7), (.30, .42, -1.4, 1.8), (.82, .88, -2.9, 1.5)):
    G["Sparks"].band(t0, t1, a0, span, 1.0, lambda t: .04, lambda t: .018, 7, lambda j, s: (HOT, PALE, GOLD)[s], sides=3, power=.8, off=.28)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("Firenado_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("Firenado_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "Firenado_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.9
    return m
MAT, GLOW = material("Firenado_Mat", False), material("Firenado_Glow", True)

root = bpy.data.objects.new("Firenado", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("Firenado_" + name); me.from_pydata(g.v, [], g.f)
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
    o = bpy.data.objects.new("Firenado_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
