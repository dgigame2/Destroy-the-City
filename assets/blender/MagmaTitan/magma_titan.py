# Magma Titan v5 (Boss, nivel 24): tornado de magma. 3 fitas grossas de lava vermelha/carmesim, nucleos incandescentes laranja/amarelo nas frestas,
# coroa de fumaca escura inclinada, respingos de lava e fragmentos incandescentes no chao rachado. Roda dentro do Blender; cria so a cena "MagmaTitan". Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\MagmaTitan"
NAME, H = "MagmaTitan", 9.0
rnd = random.Random(24)
COL = ["4A0A0F", "7A0F14", "B3141B", "E8261F", "FF5A2A", "FF8A1F", "FFE066", "2A2626", "4A4040", "2B1A18", "6B2A1E"]
CORE, CRIM, RED, BRIGHT, HI, ORANGE, YELLOW, SMOKE, SMOKE2, ROCK, ROCK2 = range(len(COL))

PROFILE = [(0, .06), (.05, .4), (.12, .7), (.25, 1.1), (.4, 1.6), (.55, 2.4), (.7, 3.2), (.85, 4.2), (1, 5.3)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

def spine(t):  # S moderada: balanca bem, mas o pe fica no eixo e gira perto dele
    k = min(t / .45, 1); k = k * k * (3 - 2 * k)
    return Vector((k * 1.0 * (1 - t) ** 1.3 * math.sin(math.tau * t), k * .5 * (1 - t) ** 1.3 * math.sin(3 * math.pi * t), 0))

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca; a boca sobe do lado esquerdo-fundo
    r = radius(t) * k + off; c = spine(t)
    tilt = 0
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

# v5: 5 fitas grossas de lava soltas (vao entre elas mostra o miolo incandescente), fitas finas de chama por fora, base simetrica
UP = Vector((0, 0, 1))
NR = 5
Wd = lambda t: .12 + .07 * radius(t)
Th = lambda t: .1 + .05 * radius(t)
for b in range(NR):
    a0 = b * math.tau / NR; steps = 11
    def col(j, s, steps=steps, b=b):
        u = j / steps
        dark = (ROCK2, ROCK, ROCK, CORE, ROCK, ROCK2) if b % 2 == 0 else (ROCK, ROCK, ROCK2, CORE, CORE, ROCK)
        mid = (CRIM, RED, CRIM, CORE, CRIM, RED)
        hot = (HI, BRIGHT, RED, CRIM, CRIM, BRIGHT)
        return (dark if u < .42 else (mid if u < .66 else hot))[s]
    G["Outer"].band(.0, .98, a0, 1.6 * math.tau, 1.06, Wd, Th, steps, col, power=.38)

# fitas finas de chama (amarelo/laranja) girando por fora, contra o sentido das grossas
for b in range(4):
    G["Sparks"].band(.1 + .02 * b, .92, b * 1.5708 + .4, 1.9 * math.tau, 1.2, lambda t: .07 + .03 * radius(t), lambda t: .04, 12, lambda jj, s: (YELLOW, ORANGE, ORANGE, RED, RED, ORANGE)[s], power=.5)

# miolo de magma incandescente
N = 9
heart = [[Vector((0, 0, 0))]]
path = [(.0, 1.0), (.05, 1.05), (.12, 1.0), (.24, .86), (.38, .86), (.52, .86), (.66, .86), (.8, .84), (.92, .8), (.95, .62), (.9, .44), (.82, .28), (.74, .14)]
for t, k in path:
    heart.append([funnel(t, i * math.tau / N + t * 6.0, k * (1.08 if i % 3 == 0 else .94)) for i in range(N)])
heart.append([spine(.5) + Vector((0, 0, .5 * H))])
G["Inner"].loft(heart, lambda j, s: (ORANGE, HI, RED, BRIGHT)[(s + j) % 4] if j > 2 else (CRIM, RED)[s % 2])

# coroa: 3 fitas finas de fumaca em volta da boca + 5 linguas de lava dobrando para fora
G["Smoke"].band(.84, 1.0, -.4, 2.0 * math.tau, 1.12, lambda t: .3, lambda t: .14, 16, lambda j, s: (SMOKE2, SMOKE, SMOKE, CORE, SMOKE, SMOKE2)[s], power=.28)
G["Smoke"].band(.7, .86, 2.2, 1.8 * math.tau, 1.08, lambda t: .26, lambda t: .12, 12, lambda j, s: (SMOKE, SMOKE2, SMOKE, CORE, SMOKE, SMOKE)[s], power=.3)
for i in range(5):
    a = i * math.tau / 5 + .3; p = funnel(.99, a, 1.0)
    G["Sparks"].lens(p + radial(a) * 1.0 + UP * .9, radial(a) * 1.0 + UP * .5, UP, 2.4 + .4 * (i % 2), .3, .13, (YELLOW, ORANGE, HI, RED), bend=.5, stations=3)

# base pequena (guia VFX: emissor curto na base; o resto do chao vem do GroundFx do jogo): anel de lava + 5 pedras + respingos
import random
rnd = random.Random(7)
NB = 12
rj = [1 + .1 * rnd.uniform(-1, 1) for _ in range(NB)]
disc = [[Vector((0, 0, .3))]]
for r, z in [(.6, .26), (1.2, .18), (1.7, .08), (1.9, 0)]:
    disc.append([Vector((r * rj[i] * math.cos(i * math.tau / NB), r * rj[i] * math.sin(i * math.tau / NB), z)) for i in range(NB)])
G["Base"].loft(disc, lambda j, s: (HI, ORANGE, RED, ROCK2)[min(j, 3)] if j < 4 else CORE)
for i in range(5):
    a = i * math.tau / 5 + .3
    G["Base"].rock(radial(a) * 1.9 + Vector((0, 0, .25)), .38, ROCK, ROCK2, squash=(.9, .9, 1.4), jit=.25)
for i in range(5):
    a = i * math.tau / 5 + .9
    G["Base"].lens(radial(a) * 1.3 + Vector((0, 0, .3)), radial(a) * .5 + UP * .9, tangent(a), 1.0, .16, .07, (YELLOW, ORANGE, RED, ORANGE), bend=.3, stations=3)

# pedras de magma em orbita (6, igualmente espacadas) e brasas
for i in range(6):
    a = i * math.tau / 6; t = .2 + .1 * (i % 3) * 2
    G["Debris"].rock(funnel(t, a, 1.0, 1.0), .26, ROCK2 if i % 2 else ROCK, ORANGE if i % 2 else RED, jit=.3)
for i in range(6):
    G["Sparks"].rock(funnel(.1 + .14 * i, i * 2.1 + .7, 1.0, 1.0 + .3 * (i % 3)), .07, YELLOW if i % 2 else ORANGE, YELLOW, jit=.15)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("MagmaTitan_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("MagmaTitan_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "MagmaTitan_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.9
    return m
MAT, GLOWM = material("MagmaTitan_Mat", False), material("MagmaTitan_Glow", True)

root = bpy.data.objects.new("MagmaTitan", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("MagmaTitan_" + name); me.from_pydata(g.v, [], g.f)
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
    o = bpy.data.objects.new("MagmaTitan_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
