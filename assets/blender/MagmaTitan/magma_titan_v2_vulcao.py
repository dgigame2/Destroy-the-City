# Magma Titan (Boss, nivel 24) v2: vulcao em pe. Barriga larga de placas de crosta escura rachada com magma vivo nas frestas, cratera aberta com fonte de lava,
# fumaca em bolas e poca de magma na base. Silhueta rechonchuda (nao espiral). Roda dentro do Blender; cria so a cena MagmaTitan. Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\MagmaTitan"
NAME, H = "MagmaTitan", 7.0
rnd = random.Random(24)
COL = ["4A0A0F", "7A0F14", "B3141B", "E8261F", "FF5A2A", "FF8A1F", "FFE066", "2A2626", "4A4040", "2B1A18", "6B2A1E"]
CORE, CRIM, RED, BRIGHT, HI, ORANGE, YELLOW, SMOKE, SMOKE2, ROCK, ROCK2 = range(len(COL))


PROFILE = [(0, .35), (.08, .8), (.25, 1.5), (.45, 2.2), (.65, 2.8), (.82, 3.4), (.94, 3.9), (1, 3.5)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)
def spine(t): return Vector((0, 0, 0))
def funnel(t, a, k=1.0, off=0.0):
    r = radius(t) * k + off
    return Vector((r * math.cos(a), r * math.sin(a), t * H))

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


tangent = lambda a: Vector((-math.sin(a), math.cos(a), 0))
radial = lambda a: Vector((math.cos(a), math.sin(a), 0))
UP = Vector((0, 0, 1))

# miolo de magma vivo (anel de 10 lados, faixas alternando) com cratera aberta em cima
N = 10
core = [[Vector((0, 0, 0))]]
for t, k in [(.03, .8), (.12, .9), (.25, .92), (.4, .9), (.55, .86), (.7, .9), (.85, .94), (.97, .96)]:
    core.append([funnel(t, i * math.tau / N + t * 2, k) for i in range(N)])
core.append([funnel(.97, i * math.tau / N + 2, .55) + Vector((0, 0, -.6)) for i in range(N)])  # poca da cratera afundada
core.append([funnel(.97, 0, 0) + Vector((0, 0, -.5))])
G["Inner"].loft(core, lambda j, s: (ORANGE, RED, BRIGHT, CRIM, ORANGE, HI)[(j + s) % 6] if j < 8 else (CRIM, CORE, RED)[s % 3])

# 6 andares de placas grossas de crosta (basalto escuro) com frestas de magma; cada andar gira um pouco
tiers = [(.1, 4, 1.0), (.24, 5, 1.0), (.38, 6, 1.0), (.52, 7, 1.0), (.66, 7, 1.0), (.8, 8, 1.0), (.93, 8, 1.0)]
for ti, (t, n, f) in enumerate(tiers):
    for i in range(n):
        a = i * math.tau / n + ti * .55
        r = radius(t); L = math.tau * r / n * .8 * f; Wd = .55 + .3 * (r / 3.2)
        p = funnel(t, a, 1.0, .08)
        slope = (radius(t + .03) - radius(t - .03)) / (.06 * H)
        up = Vector((radial(a).x * slope, radial(a).y * slope, 1)).normalized()
        out = (radial(a) - up * radial(a).dot(up)).normalized()
        G["Outer"].lens(p, tangent(a), out, L, Wd, .24 + .06 * (ti % 2), (ROCK2, ROCK, ROCK2, CORE), bend=.1, stations=3)
        if (i + ti) % 3 == 0:  # lasca clara de rocha quente no topo da placa
            G["Outer"].lens(p + up * (Wd * .5) + out * .12, tangent(a), out, L * .7, Wd * .35, .1, (ROCK, ROCK2, ROCK, CORE), bend=.05, stations=2)

# veios de lava escorrendo entre as placas (brilhando)
for i in range(9):
    a = i * math.tau / 9 + .3; t = .22 + .5 * ((i * 5) % 9) / 9
    p = funnel(t, a, 1.0, .22)
    G["Sparks"].lens(p, UP * .9 - radial(a) * .15, radial(a), 2.0 + .8 * (i % 3), .1, .07, (YELLOW, ORANGE, ORANGE, RED), bend=.05, stations=3)

# fonte de lava: arcos saindo da cratera para fora e caindo, cacho de gotas incandescentes
rim = lambda a, k=.7: funnel(.99, a, k) + Vector((0, 0, .1))
for i in range(8):
    a = i * math.tau / 8 + .25
    G["Sparks"].lens(rim(a, .35) + radial(a) * 1.7 + UP * 1.4, radial(a) * 1.2 + UP * .3, UP, 3.8 + .8 * (i % 3), .55, .26, (YELLOW, ORANGE, HI, RED), bend=.55, stations=4)
for i in range(5):  # jatos altos para cima
    a = i * 2.5 + .6
    G["Sparks"].lens(rim(a, .2) + UP * 1.9 + radial(a) * .3, UP + radial(a) * .35, tangent(a), 3.2 + .5 * (i % 2), .5, .25, (YELLOW, ORANGE, HI, RED), bend=.2, stations=4)
for i in range(7):  # gotas grandes caindo ao redor
    a = i * 2.1 + .4; r = 4.2 + .8 * (i % 3); z = 1.6 + 1.1 * (i % 4)
    G["Debris"].rock(Vector((r * math.cos(a), r * math.sin(a), z)), .36 + .08 * (i % 3), ORANGE if i % 2 else RED, YELLOW, jit=.25)
for i in range(6):
    a = i * 1.7 + 1.0; r = 3.6 + .7 * (i % 2)
    G["Debris"].rock(Vector((r * math.cos(a), r * math.sin(a), 4.2 + 1.0 * (i % 3))), .3, ROCK2, ROCK, jit=.3)

# fumaca escura em bolas sobre a cratera
for i, (dx, dy, z, s) in enumerate(((.0, .0, 8.3, 1.5), (-1.2, .8, 7.6, 1.1), (1.3, -.6, 8.0, 1.2), (.5, 1.3, 9.0, 1.0), (-.6, -1.1, 9.1, .95), (.2, .1, 9.9, .8))):
    G["Smoke"].rock(Vector((dx, dy, z)), s, SMOKE if i % 2 else SMOKE2, SMOKE2 if i % 2 else SMOKE, squash=(1.2, 1.2, .8), jit=.22)

# base: poca de magma larga (solido), borda de blocos e respingos
disc = [[Vector((0, 0, .22))]]
for r, z in [(1.2, .2), (2.4, .13), (3.3, .07), (3.7, 0)]:
    disc.append([Vector((r * (1 + .1 * math.sin(i * 3 + r)) * math.cos(i * math.tau / 14), r * (1 + .1 * math.sin(i * 3 + r)) * math.sin(i * math.tau / 14), z)) for i in range(14)])
G["Base"].loft(disc, lambda j, s: (ORANGE, RED, BRIGHT, CRIM)[(j + s) % 4] if j < 4 else CORE)
for i in range(7):
    a = i * math.tau / 7 + .4; G["Base"].rock(radial(a) * (3.3 + .5 * (i % 2)) + Vector((0, 0, .25)), .55, ROCK, ROCK2, squash=(1.4, 1.1, .6), jit=.2)
for i in range(8):
    a = i * math.tau / 8 + .15
    G["Base"].lens(radial(a) * (2.4 + .4 * (i % 3)) + Vector((0, 0, .3)), radial(a) * .4 + UP, tangent(a), 1.1 + .5 * (i % 3), .2, .09, (YELLOW, ORANGE, RED, ORANGE), bend=.3, stations=3)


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
