# Breeze (Starter): redemoinho pequeno de vento azul-esverdeado com folhas na espiral.
# Funil em S, 3 fitas externas + 2 internas, coroa aberta com cauda, folhas e arcos de poeira.
# Roda dentro do Blender; cria so a cena "BreezeLeaf" e nao mexe nas outras. Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\BreezeLeaf"
NAME, H = "BreezeLeaf", 4.7
rnd = random.Random(11)
COL = ["4F7177", "84A5A4", "C3DAD5", "E7F0ED", "FFFFFF", "77944C", "95B25E", "56703A", "9C8566", "C9BCA6", "F2C230"]
DEEP, TEAL, MINT, FOAM, HOT, LEAF, LEAFHI, LEAFLO, DIRT, DUST, YELLOW = range(len(COL))

PROFILE = [(0, .015), (.07, .09), (.18, .21), (.3, .38), (.42, .64), (.55, .96), (.7, 1.32), (.85, 1.68), (1, 1.95)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

SPINE = [(0, 0), (.1, -.27), (.2, -.38), (.32, -.30), (.48, -.08), (.65, .12), (.82, .22), (1, .24), (1.2, .26)]
def spine(t):  # curva em S (Catmull-Rom), zero no pe
    t = min(max(t, 0), 1.2)
    for i in range(len(SPINE) - 1):
        a, b = SPINE[i], SPINE[i + 1]
        if t <= b[0]:
            u = (t - a[0]) / (b[0] - a[0]); p = SPINE[max(i - 1, 0)][1]; q = SPINE[min(i + 2, len(SPINE) - 1)][1]
            x = .5 * (2 * a[1] + (b[1] - p) * u + (2 * p - 5 * a[1] + 4 * b[1] - q) * u * u + (3 * a[1] - p - 3 * b[1] + q) * u ** 3)
            k = min(t / .5, 1); k = k * k * (3 - 2 * k)  # pe reto: a ponta nao orbita ao girar
            return Vector((x, .10 * math.sin(math.pi * 1.6 * t), 0)) * k

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca; a coroa sobe do lado direito
    r = radius(t) * k + off; c = spine(t)
    tilt = .16 * max(0, t - .45) / .55 * radius(t) * math.cos(a + .25)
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

G = {n: Geo() for n in ("Outer", "Inner", "Base", "Wind", "Leaves", "Core")}
W = lambda t: .035 + .14 * radius(t) ** .85     # meia largura da fita
T = lambda t: .016 + .045 * radius(t)           # espessura radial

# 3 fitas externas, ~2,5 voltas, com vaos para ver a camada interna
for b, (t0, t1, turns) in enumerate(((.0, .97, 2.6), (.03, .92, 2.35), (.06, 1.0, 2.45))):
    c = ((FOAM, MINT, TEAL, DEEP, DEEP, MINT), (MINT, TEAL, TEAL, DEEP, DEEP, MINT), (HOT, FOAM, MINT, TEAL, TEAL, FOAM))[b]
    G["Outer"].band(t0, t1, b * 2.0944 + .5, turns * math.tau, 1.0, lambda t, b=b: W(t) * (1.0, .92, .68)[b], T, int(turns * 12),
                    lambda j, s, c=c: c[s], power=.36)
# 2 fitas internas largas e recuadas: dao o miolo escuro do funil
for b, (t0, t1, turns) in enumerate(((.03, .96, 2.2), (.07, .93, 2.05))):
    G["Inner"].band(t0, t1, 1.4 + b * math.pi, turns * math.tau, .72, lambda t: W(t) * 1.75, lambda t: T(t) * .55, int(turns * 11),
                    lambda j, s, b=b: (TEAL if b else DEEP, DEEP, DEEP, DEEP)[s], sides=4, power=.32)
heart = [[Vector((0, 0, 0))]]
for t, k in ((.05, .55), (.13, .62), (.23, .58), (.34, .56), (.46, .56), (.58, .56), (.70, .57), (.80, .58), (.86, .58), (.83, .46), (.74, .36), (.64, .22)):
    heart.append([funnel(t, i * math.tau / 9 + t * 7, k * (1.1 if i % 3 == 0 else .95)) for i in range(9)])
heart.append([spine(.56) + Vector((0, 0, .56 * H))])
G["Inner"].loft(heart, lambda j, s: DEEP if j > 8 or (s + j // 3) % 3 == 0 else TEAL)
# coroa aberta e assimetrica: borda, labio interno e a cauda que escapa para a direita
G["Outer"].band(.93, 1.0, 1.3, 5.3, 1.02, lambda t: .17, lambda t: .10, 22, lambda j, s: (FOAM, MINT, TEAL, DEEP, DEEP, MINT)[s], power=.5)
G["Inner"].band(.86, .96, -1.9, 5.4, .82, lambda t: .30, lambda t: .06, 18, lambda j, s: (TEAL, DEEP, DEEP, DEEP)[s], sides=4, power=.4)
tail = []
P = [funnel(.90, -2.6, 1.05), Vector((.1, -2.25, 4.55)), Vector((2.55, -1.45, 4.75)), Vector((2.75, -.15, 5.55))]
for i in range(16):
    u = i / 15; v = 1 - u
    p = P[0] * v ** 3 + P[1] * 3 * v * v * u + P[2] * 3 * v * u * u + P[3] * u ** 3
    tp = math.sin(math.pi * u) ** .6 if 0 < u < 1 else 0
    if tp == 0: tail.append([p]); continue
    e = Vector((p.x - .24, p.y, 0)).normalized(); w, th = .17 * tp, .07 * tp
    tail.append([p + e * (th * x) + Vector((0, 0, w * y)) for x, y in ((0, 1), (1, .5), (1, -.5), (0, -1), (-.7, -.5), (-.7, .5))])
G["Outer"].loft(tail, lambda j, s: (HOT, FOAM, MINT, TEAL, TEAL, FOAM)[s])

# fitas de vento finas e claras soltas em volta: (t0, t1, angulo, arco, afastamento, largura)
for t0, t1, a0, span, off, w in ((.84, .93, 2.4, 2.5, .36, .050), (.60, .70, -2.9, 2.7, .34, .055), (.45, .50, .3, 2.5, .40, .040),
                                 (.25, .33, 3.3, 2.6, .30, .035)):
    G["Wind"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t: .016, 10, lambda j, s: (FOAM, MINT, MINT)[s], sides=3, power=.8, off=off)

# 8 folhas acompanhando a espiral (a 8a vai na ponta da cauda): (t, angulo, afastamento, comprimento)
for t, a, off, L in ((.62, 3.55, .55, .62), (.40, -.75, .75, .66), (.22, 3.9, .60, .52), (.55, .15, .50, .40),
                     (.80, 2.75, .40, .44), (.33, 1.7, .55, .38), (.92, 1.0, .45, .48)):
    p = funnel(t, a, 1.0, off)
    d = Vector((.8 if math.cos(a) > -.3 else -.8, -.25 * math.sin(a), .45 + rnd.uniform(-.15, .25)))
    G["Leaves"].lens(p, d, Vector((.4, -1, .45)), L * 1.2, L * .25, L * .06, (LEAFHI, LEAF, LEAFLO, LEAFLO))
    G["Leaves"].stick(p - d.normalized() * L * .62, p - d.normalized() * L * .4, .012, .022, LEAFLO)
G["Leaves"].lens(P[3] + Vector((-.06, 0, .06)), Vector((1, -.1, .38)), Vector((0, -1, .3)), .85, .2, .045, (LEAFHI, LEAF, LEAFLO, LEAFLO))

# chao: 2 arcos de poeira
for a0, r, span, w, up in ((2.5, .95, 2.4, .10, .55), (-.9, 1.15, 2.2, .09, .42)):
    rings = []
    for i in range(15):
        u = i / 14; a = a0 + span * u; tp = math.sin(math.pi * u) ** .6 if 0 < u < 1 else 0
        e = Vector((math.cos(a), math.sin(a), 0)); p = e * (r * (.75 + .45 * u)) + Vector((0, 0, .1 + up * u * u))
        if tp == 0: rings.append([p]); continue
        rings.append([p + e * (w * tp * x) + Vector((0, 0, h * tp)) for x, h in ((1, 0), (0, .08), (-.6, 0), (0, -.04))])
    G["Base"].loft(rings, lambda j, s: (DUST, DUST, DIRT, DIRT)[s])
# redemoinho de poeira: linguas largas e onduladas que giram rente ao chao
for a0, r, span, w, up in ((.2, .50, 3.6, .20, .50), (2.3, .70, 3.3, .22, .30), (4.4, .45, 3.8, .17, .62), (5.5, 1.05, 2.8, .17, .22), (1.2, 1.30, 2.0, .11, .18)):
    rings = []
    for i in range(12):
        u = i / 11; a = a0 + span * u; tp = math.sin(math.pi * u) ** .6 * (1 + .35 * math.sin(u * math.pi * 5)) if 0 < u < 1 else 0
        e = Vector((math.cos(a), math.sin(a), 0)); p = e * (r * (.7 + .55 * u)) + Vector((0, 0, .03 + up * u * u))
        if tp == 0: rings.append([p]); continue
        rings.append([p + e * (w * tp * x) + Vector((0, 0, w * tp * h)) for x, h in ((1, 0), (.1, 1.0), (-.65, .35), (.1, -.1))])
    G["Base"].loft(rings, lambda j, s: (DUST, DUST, DIRT, DIRT)[s])
for i in range(4):  # graos soltos
    a = i * 2.4 + 1; r = .55 + .22 * i
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), .12 + .06 * (i % 3))), .055 - .004 * i, DUST if i % 2 else DIRT, jit=.2)

# brilhos emissivos: 3 riscos finos de vento (usar com parcimonia)
for t0, t1, a0, span in ((.76, .84, -2.3, 1.7), (.50, .57, -.9, 1.6), (.27, .31, -2.6, 1.8)):
    G["Core"].band(t0, t1, a0, span, 1.06, lambda t: .022, lambda t: .012, 8, lambda j, s: (HOT, FOAM, FOAM)[s], sides=3, power=.8, off=.07)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("BreezeLeaf_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("BreezeLeaf_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "BreezeLeaf_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.9
    return m
MAT, GLOW = material("BreezeLeaf_Mat", False), material("BreezeLeaf_Glow", True)

root = bpy.data.objects.new("BreezeLeaf", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("BreezeLeaf_" + name); me.from_pydata(g.v, [], g.f)
    me.materials.append(GLOW if name == "Core" else MAT)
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
    o = bpy.data.objects.new("BreezeLeaf_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
