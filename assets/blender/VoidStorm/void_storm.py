# Void Storm (Boss): tornado do vazio, roxo forte e preto. Funil em S, 3 fitas largas com fio de energia,
# miolo com olho negro, coroa aberta, mechas do vazio, poeira escura no pe, pedras em orbita e veios acesos.
# Roda dentro do Blender; cria so a cena "VoidStorm" e nao mexe nas outras. Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\VoidStorm"
NAME, H = "VoidStorm", 5.5
rnd = random.Random(13)
COL = ["0D0718", "2A0E66", "5A17B8", "8A1FFF", "B833FF", "DC78FF", "F6E4FF", "2E1D47", "6B3F94", "453052", "FF2FE6"]
BLACK, NIGHT, PLUM, PURPLE, VIVID, LILAC, PALE, DUSTD, DUST, ROCK, MAGENTA = range(len(COL))

PROFILE = [(0, .03), (.05, .2), (.12, .36), (.22, .6), (.35, .98), (.5, 1.52), (.65, 2.18), (.8, 2.86), (.92, 3.32), (1, 3.5)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

def spine(t):  # S suave; pe reto para a ponta nao orbitar
    t = min(max(t, 0), 1.3); k = min(t / .45, 1); k = k * k * (3 - 2 * k)
    return Vector((k * (-.38 * math.sin(math.pi * 1.7 * (t - .12)) + .24 * t), .12 * k * math.sin(math.pi * 1.5 * t), 0))

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca; a boca sobe do lado direito
    r = radius(t) * k + off; c = spine(t)
    tilt = .15 * max(0, t - .5) / .5 * radius(t) * math.cos(a + .3)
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

G = {n: Geo() for n in ("Outer", "Inner", "Base", "Wisps", "Debris", "Sparks")}
radial = lambda a: Vector((math.cos(a), math.sin(a), 0))

# 3 fitas largas escuras, cada uma com um fio claro de energia na borda de cima
W = lambda t: .055 + .16 * radius(t)
T = lambda t: .028 + .055 * radius(t)
for b, (t0, t1, turns) in enumerate(((.0, .97, 2.0), (.04, .93, 1.85), (.07, .98, 1.9))):
    a0, span = b * 2.0944 + .7, turns * math.tau
    c = ((VIVID, PURPLE, NIGHT, BLACK, BLACK, PURPLE), (PURPLE, NIGHT, BLACK, BLACK, BLACK, PLUM), (VIVID, PLUM, NIGHT, BLACK, BLACK, VIVID))[b]
    G["Outer"].band(t0, t1, a0, span, 1.0, W, T, int(turns * 10), lambda j, s, c=c: c[s], power=.34)
    n = int(turns * 9); rings = []
    for i in range(n + 1):
        u = .04 + .92 * i / n; t = t0 + (t1 - t0) * u; a = a0 + span * u
        p = funnel(t, a, 1.0, T(t) * .95); p.z += W(t) * math.sin(math.pi * u) ** .34 * .8
        if i in (0, n): rings.append([p]); continue
        tp = math.sin(math.pi * u) ** .5; e = radial(a); s = (.025 + .022 * radius(t)) * tp
        rings.append([p + Vector((0, 0, s * 1.5)), p + e * s, p - Vector((0, 0, s)) - e * s * .4])
    G["Sparks"].loft(rings, lambda j, s, b=b: (MAGENTA, VIVID, VIVID)[s] if b != 1 else (VIVID, PURPLE, PURPLE)[s])

# miolo: taca fechada, sobe por fora e desce por dentro ate o olho negro
N = 10
heart = [[Vector((0, 0, 0))]]
path = [(.035, .8), (.1, .8), (.2, .78), (.32, .76), (.45, .76), (.58, .77), (.72, .79), (.84, .82), (.93, .89),
        (.935, .79), (.865, .66), (.775, .52), (.66, .37), (.53, .2)]
for t, k in path:
    heart.append([funnel(t, i * math.tau / N + t * 6.5, k * (1.07 if i % 3 == 0 else .96)) for i in range(N)])
heart.append([spine(.43) + Vector((0, 0, .43 * H))])
def heartcol(j, s):
    if j == 0: return LILAC
    if j == 1: return VIVID
    if j <= 8: return (NIGHT, PLUM, NIGHT, BLACK)[(s + j // 3) % 4]
    ring = (PLUM, NIGHT, BLACK, BLACK, BLACK, BLACK, BLACK)
    return ring[min(j - 9, 6)] if s % 5 else (VIVID if j < 10 else PURPLE if j < 11 else NIGHT if j < 12 else BLACK)
G["Inner"].loft(heart, heartcol)
for k in range(3):  # bracos de espiral caindo para dentro do olho
    G["Inner"].band(.70, .915, k * math.tau / 3 + .4, 2.9, .66, lambda t: .07, lambda t: .025, 9, lambda j, s: (VIVID, PURPLE, PLUM)[s], sides=3, power=.7, off=.09)

# coroa aberta: borda e cauda que escapa para cima e para a direita
G["Outer"].band(.935, .975, -.9, 6.4, 1.01, lambda t: .17, lambda t: .13, 18, lambda j, s: (VIVID, PURPLE, PLUM, NIGHT, BLACK, PURPLE)[s], power=.35)
G["Wisps"].band(.93, 1.14, -2.7, 3.9, 1.04, lambda t: .17, lambda t: .07, 18, lambda j, s: (LILAC, PURPLE, PLUM, NIGHT)[s], sides=4, power=.6, off=.12, lift=.22)
G["Wisps"].band(.98, 1.09, 2.0, 2.9, .96, lambda t: .11, lambda t: .05, 11, lambda j, s: (VIVID, PLUM, NIGHT, PLUM)[s], sides=4, power=.65, off=.1, lift=.15)

# mechas do vazio em volta: (t0, t1, angulo, arco, afastamento, largura, cor)
for t0, t1, a0, span, off, w, c in ((.76, .88, 2.4, 2.8, .55, .13, PURPLE), (.58, .70, -2.8, 2.7, .60, .115, MAGENTA), (.40, .52, .3, 2.8, .55, .095, PURPLE),
                                    (.22, .33, 3.4, 2.7, .48, .08, VIVID), (.66, .74, .9, 2.0, 1.0, .06, LILAC), (.34, .41, -1.9, 2.1, .95, .05, LILAC)):
    G["Wisps"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t: .022, 8, lambda j, s, c=c: (c, PURPLE, c, MAGENTA)[s], sides=4, power=.75, off=off)

# pe: poeira escura em redemoinho
for a0, r0, r1, span, w, up in ((.2, .45, 1.9, 3.9, .26, .28), (2.3, .6, 2.35, 3.4, .23, .16), (4.4, .4, 1.8, 3.8, .21, .40)):
    rings = []
    for i in range(12):
        u = i / 11; a = a0 + span * u; tp = math.sin(math.pi * u) ** .6 * (1 + .35 * math.sin(u * math.pi * 5)) if 0 < u < 1 else 0
        e = radial(a); p = e * (r0 + (r1 - r0) * u) + Vector((0, 0, .06 + up * u * u))
        if tp == 0: rings.append([p]); continue
        rings.append([p + e * (w * tp * x) + Vector((0, 0, w * tp * h)) for x, h in ((1, 0), (.1, .8), (-.65, .3), (.1, -.08))])
    G["Base"].loft(rings, lambda j, s: (DUST, DUSTD, DUSTD, NIGHT)[s])
for i in range(5):
    a = i * 2.4; r = .6 + .28 * i; s = .17 - .012 * i
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), s * .8)), s, DUSTD, DUST, squash=(1.2, 1.2, .65), jit=.2)

# pedras em orbita com face acesa: 2 grandes + 14 seguindo a espiral
G["Debris"].rock(funnel(.80, -.55, 1.0, 1.05), .46, ROCK, VIVID, jit=.32)
G["Debris"].rock(funnel(.52, 3.5, 1.0, 1.15), .36, ROCK, MAGENTA, jit=.32)
for i, (t, a, off, sz) in enumerate(((.13, .5, .70, .14), (.24, -1.1, .85, .19), (.33, -.7, .95, .12), (.45, 2.6, .90, .22), (.55, -.9, .95, .17),
                                     (.62, 2.3, 1.05, .20), (.90, .15, .85, .24), (.99, .65, .75, .18), (.72, 3.9, .95, .15), (.18, 2.9, .90, .16),
                                     (.38, .9, 1.0, .17), (.86, -2.2, .90, .21), (1.05, 3.1, .35, .15), (.66, -1.6, 1.15, .13))):
    G["Debris"].rock(funnel(t, a, 1.0, off), sz, ROCK if i % 3 else DUSTD, (VIVID, MAGENTA, LILAC)[i % 3], jit=.3)
for i in range(7):  # fio de pedriscos subindo na frente
    t = .16 + .105 * i
    G["Debris"].rock(funnel(t, -2.0 + .33 * i, 1.0, .45), .06 + .006 * i, ROCK, MAGENTA if i % 2 else VIVID, jit=.25)

for i, (t, a, off, sz) in enumerate(((.08, 4.2, .75, .15), (.29, -2.4, 1.0, .20), (.50, 1.2, .95, .16), (.67, 5.1, 1.1, .22),
                                     (.78, -1.4, 1.05, .19), (.96, -2.9, .70, .16), (.42, -1.9, 1.25, .14), (.88, 1.4, 1.0, .18))):
    G["Debris"].rock(funnel(t, a, 1.0, off), sz, ROCK, (MAGENTA, VIVID)[i % 2], jit=.34)

def crystal(p, d, r, col):  # cristal alongado de 4 lados
    d = d.normalized(); a = d.orthogonal().normalized(); b = d.cross(a)
    G["Sparks"].loft([[p - d * r * 2.4], [p + a * r, p + b * r, p - a * r, p - b * r], [p + d * r * 2.4]], lambda j, s: col if s % 2 else PALE)
for i in range(10):
    t = .10 + .098 * i; a = i * 2.35 + .6
    crystal(funnel(t, a, 1.0, .55 + .3 * (i % 3)), Vector((-math.sin(a) * .5, math.cos(a) * .5, 1)), .055 + .006 * i, MAGENTA if i % 2 else LILAC)
# raios roxos saltando para fora
for t, a in ((.84, -.2), (.60, 3.1), (.36, -1.7), (.93, 2.0), (.72, .9), (.48, -.5)):
    pts = [funnel(t, a, .98)]
    for k, (off, dz) in enumerate(((.38, .32), (.55, -.08), (.98, .18))):
        pts.append(funnel(t, a + .17 * (k + 1), 1.0, off) + Vector((0, 0, dz)))
    for k in range(3):
        G["Sparks"].stick(pts[k], pts[k + 1], .11 - .027 * k, .083 - .027 * k if k < 2 else 0, PALE if k % 2 else MAGENTA)

# energia: 4 veios acesos
for t0, t1, a0, span in ((.78, .86, -2.5, 1.8), (.56, .66, -1.2, 1.9), (.30, .42, -2.4, 1.9), (.08, .20, -.8, 2.2)):
    G["Sparks"].band(t0, t1, a0, span, 1.0, lambda t: .062, lambda t: .028, 8, lambda j, s: (PALE, MAGENTA, VIVID)[s], sides=3, power=.8, off=.22)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("VoidStorm_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("VoidStorm_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "VoidStorm_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1.6
    return m
MAT, GLOW = material("VoidStorm_Mat", False), material("VoidStorm_Glow", True)

root = bpy.data.objects.new("VoidStorm", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("VoidStorm_" + name); me.from_pydata(g.v, [], g.f)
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
    o = bpy.data.objects.new("VoidStorm_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
