# Twin Vortex (High-Tier, nivel 21): tornado duplo de tempestade oceanica. Funil principal largo cinza-escuro, vortice secundario menor,
# mais fino e claro, inclinado ao lado; arcos de relampago azul ligando os dois; ondas turquesa, espuma e destrocos na base.
# Roda dentro do Blender; cria so a cena "TwinVortex". Pivo em (0,0,0) na ponta do funil principal.
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\TwinVortex"
NAME, H = "TwinVortex", 6.4
rnd = random.Random(21)
COL = ["2B3640", "4A5663", "7A8793", "7C8892", "A9B4BD", "1E2832", "EAF3F6", "29D3D9", "1C8FA0", "7A5A3C", "2F6B3A", "2F9BFF", "D8F1FF"]
MAIND, MAINM, MAINH, SECD, SECL, CORE, FOAM, TURQ, TURQD, WOOD, LEAF, BOLT, BOLTH = range(len(COL))

PROFILE = [(0, .05), (.05, .28), (.12, .5), (.25, .8), (.4, 1.1), (.55, 1.45), (.7, 1.85), (.82, 2.2), (.92, 2.45), (1, 2.6)]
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

# --- funil principal: 3 fitas largas cinza-escuro ---
W = lambda t: .14 + .24 * radius(t)
T = lambda t: .07 + .11 * radius(t)
for b, (t0, t1, turns) in enumerate(((.0, .97, 1.9), (.04, .93, 1.75), (.07, .99, 1.8))):
    a0, span = b * 2.0944 + .7, turns * math.tau
    c = ((MAINH, MAINM, MAIND, MAIND, MAIND, MAINM), (MAINM, MAIND, CORE, CORE, CORE, MAIND), (MAINH, MAINH, MAINM, MAIND, MAIND, MAINM))[b]
    G["Outer"].band(t0, t1, a0, span, 1.0, W, T, int(turns * 10), lambda j, s, c=c: c[s], power=.34)
G["Outer"].band(.9, 1.0, -.4, 2 * math.tau, 1.04, lambda t: .45, lambda t: .2, 28, lambda j, s: (MAINH, MAINM, MAIND, MAIND, MAINM, MAINH)[s], power=.28)

# miolo do principal
N = 10
heart = [[Vector((0, 0, 0))]]
path = [(.035, .8), (.1, .8), (.2, .78), (.32, .76), (.45, .76), (.58, .77), (.72, .79), (.84, .82), (.93, .88),
        (.935, .78), (.875, .64), (.80, .50), (.71, .36), (.61, .2)]
for t, k in path:
    heart.append([funnel(t, i * math.tau / N + t * 6.5, k * (1.08 if i % 3 == 0 else .95)) for i in range(N)])
heart.append([spine(.52) + Vector((0, 0, .52 * H))])
def heartcol(j, s):
    if j <= 1: return CORE
    if j <= 8: return (CORE, MAIND, CORE, MAINM)[(s + j // 3) % 4]
    return (CORE, MAIND, CORE, MAINM, CORE, CORE, CORE)[min(j - 9, 6)]
G["Inner"].loft(heart, heartcol)

# --- vortice secundario: menor (0,6x), mais fino, cinza-claro, inclinado para fora; mesma geometria transformada ---
TILT, SC, OFF = .3, .6, Vector((4.4, 1.0, 0))
def place(v):
    v = v * SC
    return Vector((v.x * math.cos(TILT) + v.z * math.sin(TILT), v.y, -v.x * math.sin(TILT) + v.z * math.cos(TILT))) + OFF
tmp = Geo()
for b, (t0, t1, turns) in enumerate(((.0, .97, 1.9), (.05, .94, 1.7))):
    c = ((SECL, SECD, SECD, MAINM, SECD, SECL), (SECD, MAINM, MAINM, MAINM, MAINM, SECD))[b]
    tmp.band(t0, t1, b * 3.1 + .3, turns * math.tau, 1.0, W, T, int(turns * 10), lambda j, s, c=c: c[s], power=.34)
tmp.band(.9, 1.0, 1.0, 1.6 * math.tau, 1.04, lambda t: .45, lambda t: .2, 22, lambda j, s: (SECL, SECD, MAINM, MAINM, SECD, SECL)[s], power=.28)
tmp.loft(heart, lambda j, s: MAINM if j <= 1 else (MAINM, SECD)[(s + j) % 2])
G["Smoke"].add([place(v) for v in tmp.v], tmp.f, tmp.c)

# --- agua turquesa na base: lamina fina e clara + ondinhas em espiral em volta de cada ponta + espuma ---
rings = [[Vector((0, 0, .06))]]
for r in (2.0, 4.0, 5.6, 6.4):
    rings.append([Vector((2.2 + r * math.cos(i * math.tau / 24), .5 + r * math.sin(i * math.tau / 24), .07 + .03 * math.sin(3 * (i * math.tau / 24) - r))) for i in range(24)])
rings[0] = [Vector((2.2, .5, .06))]
rings.append([Vector((2.2 + 6.4 * math.cos(i * math.tau / 24), .5 + 6.4 * math.sin(i * math.tau / 24), 0)) for i in range(24)])
rings.append([Vector((2.2, .5, 0))])
G["Base"].loft(rings, lambda j, s: (TURQD, TURQ, TURQD, TURQ, TURQD, TURQD)[min(j, 5)])

def wave(cx, cy, a0, r0, r1, span, w, up, h, n, cols):
    ring = []
    for i in range(n):
        u = i / (n - 1); a = a0 + span * u
        tp = math.sin(math.pi * u) ** .6 * (1 + .3 * math.sin(u * math.pi * 4)) if 0 < u < 1 else 0
        e = radial(a); p = Vector((cx, cy, 0)) + e * (r0 + (r1 - r0) * u) + Vector((0, 0, .09 + up * u * u))
        if tp == 0: ring.append([p]); continue
        ring.append([p + e * (w * tp * x) + Vector((0, 0, h * tp * y)) for x, y in ((1, 0), (.15, 1), (-.7, .35), (.1, -.1))])
    G["Base"].loft(ring, lambda j, s: cols[s])
for a0, r0, r1, span in ((.2, .6, 3.4, 4.4), (2.3, .7, 3.7, 4.2), (4.4, .6, 3.1, 4.4)):
    wave(0, 0, a0, r0, r1, span, .3, .4, .7, 16, (TURQ, FOAM, TURQD, TURQD))
for a0, r0, r1, span in ((.5, .4, 2.2, 4.0), (3.2, .5, 2.4, 3.8)):
    wave(OFF.x, OFF.y, a0, r0, r1, span, .22, .3, .5, 14, (TURQ, FOAM, TURQD, TURQD))
for i in range(6):  # espuma: abas em volta das duas pontas
    a = i * math.tau / 6 + .3
    G["Base"].lens(radial(a) * (.8 + .2 * (i % 2)) + Vector((0, 0, .25)), radial(a) * .3 + Vector((0, 0, 1)), tangent(a), 1.3 + .4 * (i % 3) / 2, .2, .08, (FOAM, TURQ, FOAM, TURQD), bend=.3, stations=3)

# --- destrocos flutuando: tabuas e folhas de palmeira ---
for i, (cx, cy, z, a) in enumerate(((2.6, -2.2, .5, .6), (-3.0, 1.8, .6, 2.1), (7.2, -1.4, .55, 1.0), (4.0, 3.8, .5, 2.6))):
    G["Debris"].rock(Vector((cx, cy, z)), .5, WOOD, MAINM, squash=(2.4, .5, .6), jit=.12)
for i, (t, a, off) in enumerate(((.25, .5, .8), (.45, 3.6, .9), (.62, 2.0, .85), (.38, 5.4, .95))):
    G["Debris"].lens(funnel(t, a, 1.0, off), tangent(a) + Vector((0, 0, .5)), radial(a), .6, .13, .05, (LEAF, LEAF, MAIND, LEAF))

# --- relampagos azuis entre os dois vortices ---
BOLTS = []
def bolt(p0, p1, segs, amp):
    f0 = len(G["Sparks"].f)
    pts = [p0]
    for k in range(1, segs):
        u = k / segs
        base = p0 + (p1 - p0) * u
        pts.append(base + Vector((rnd.uniform(-amp, amp), rnd.uniform(-amp, amp), rnd.uniform(-amp, amp))))
    pts.append(p1)
    for a, b in zip(pts, pts[1:]):
        G["Sparks"].stick(a, b, .09, .09, BOLT if rnd.random() < .85 else BOLTH)
    BOLTS.append((f0, len(G["Sparks"].f)))
# raios em arco entre os dois funis (eixo central a eixo central, visiveis no vao) + alguns saindo das pontas pela base
for z in (1.1, 1.9, 2.7, 3.4):
    bolt(Vector((0, 0, z)), place(Vector((0, 0, z / (SC * math.cos(TILT))))), 5, .3)
for c0, angs, rs in ((Vector((0, 0, 0)), (3.6, 5.2), (3.8, 4.4)), (place(Vector((0, 0, 0))), (1.0, 5.6), (3.0, 3.2))):
    for ang, rr in zip(angs, rs):
        bolt(c0 + Vector((0, 0, .3)), c0 + Vector((math.cos(ang) * rr, math.sin(ang) * rr, .12)), 3, .3)

import json
json.dump(BOLTS, open(os.path.join(DIR, "bolts.json"), "w"))

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("TwinVortex_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("TwinVortex_Palette", 8 * len(COL), 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(8 * len(COL)) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "TwinVortex_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.9
    return m
MAT, GLOW = material("TwinVortex_Mat", False), material("TwinVortex_Glow", True)

root = bpy.data.objects.new("TwinVortex", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("TwinVortex_" + name); me.from_pydata(g.v, [], g.f)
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
    o = bpy.data.objects.new("TwinVortex_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
