# Tornado de areia (dust devil): funil em S, fitas externas + internas, coroa inclinada,
# nuvem de areia no chao, fitas de vento, pedras, galhos secos e faiscas.
# Roda dentro do Blender; cria so a cena "SandTornado" e nao mexe nas outras. Pivo em (0,0,0).
import bpy, bmesh, math, random, os
from mathutils import Vector

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\SandTornado"
SCENE, H = "SandTornado", 5.2
rnd = random.Random(7)
COL = ["B56F32", "D4974A", "F2C76E", "7A4522", "4E2E1C", "625B59", "FFE5A3", "FFF6D6"]
DARK, MID, LIGHT, INNER, BROWN, GREY, PALE, HOT = range(8)

PROFILE = [(0, .02), (.07, .17), (.16, .25), (.3, .33), (.45, .52), (.6, .80), (.74, 1.12), (.87, 1.45), (1, 1.66)]
def radius(t):
    t = min(max(t, 0), 1)
    for (a, ra), (b, rb) in zip(PROFILE, PROFILE[1:]):
        if t <= b:
            return ra + (rb - ra) * (t - a) / (b - a)

def spine(t):  # S suave, zero no pe; o topo desloca para +X
    t = max(t, 0); k = min(t / .35, 1); k = k * k * (3 - 2 * k)
    return Vector((k * (.40 * math.sin(math.pi * 1.9 * t)) + .42 * t ** 3, .14 * k * math.sin(math.pi * 1.5 * t), 0))

def funnel(t, a, k=1.0, off=0.0):  # ponto na casca do funil; a coroa inclina conforme sobe
    r = radius(t) * k + off; c = spine(t)
    tilt = .22 * max(0, t - .45) / .55 * radius(t) * math.cos(a - .3)
    return Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), t * H + tilt))

for sc in [s for s in bpy.data.scenes if s.name == SCENE]:
    for o in list(sc.objects):
        bpy.data.objects.remove(o, do_unlink=True)
sc = bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)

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

G = {n: Geo() for n in ("Outer", "Inner", "Base", "Wind", "Debris", "Sparks")}
W = lambda t: .045 + .27 * radius(t) ** .75    # meia largura vertical
T = lambda t: .020 + .085 * radius(t)           # espessura radial

# 3 fitas externas, ~2,8 voltas cada: fases e comprimentos diferentes
for b, (t0, t1, turns) in enumerate(((.0, .96, 2.9), (.015, .90, 2.6), (.03, .99, 2.75))):
    hi, mid, low = ((LIGHT, MID, DARK), (MID, DARK, INNER), (PALE, MID, DARK))[b]
    G["Outer"].band(t0, t1, b * 2.0944, turns * math.tau, 1.0, lambda t: W(t) * (1.0, .9, .82)[b], T, int(turns * 13),
                    lambda j, s, c=(hi, mid, low): (c[0], c[1], c[2], INNER, INNER, DARK)[s], power=.38)
# 2 fitas internas, mais escuras e recuadas
for b, (t0, t1, turns) in enumerate(((.02, .95, 2.4), (.08, .91, 2.2))):
    G["Inner"].band(t0, t1, 1.0 + b * math.pi, turns * math.tau, .70, lambda t: W(t) * 1.45, lambda t: T(t) * .6, int(turns * 10),
                    lambda j, s, b=b: (DARK, DARK if b else INNER, BROWN, BROWN)[s], sides=4, power=.35)
# ponta afiada exatamente no pivo
tip = [[Vector((0, 0, 0))]]
for t, k in ((.05, .8), (.11, .62), (.18, .45)):
    tip.append([spine(t) + Vector((radius(t) * k * math.cos(i * math.pi / 3 + t * 20), radius(t) * k * math.sin(i * math.pi / 3 + t * 20), t * H)) for i in range(6)])
tip.append([spine(.25) + Vector((0, 0, .25 * H))])
G["Inner"].loft(tip, lambda j, s: (DARK, INNER)[s % 2])

# coroa: borda grossa aberta + labio interno escuro + cauda que escapa para o lado
G["Outer"].band(.955, 1.0, -2.2, 5.2, 1.03, lambda t: .36, lambda t: .20, 22, lambda j, s: (LIGHT, MID, DARK, INNER, BROWN, DARK)[s], power=.45)
G["Inner"].band(.90, .985, .9, 4.9, .84, lambda t: .38, lambda t: .09, 16, lambda j, s: (DARK, INNER, BROWN, BROWN)[s], sides=4, power=.4)
G["Outer"].band(.84, 1.03, -.9, 2.5, 1.08, lambda t: .17, lambda t: .08, 12, lambda j, s: (PALE, LIGHT, MID, DARK)[s], sides=4, power=.7, off=.12, lift=.12)

# fitas de vento claras em volta: (t0, t1, angulo, arco, afastamento, largura)
for t0, t1, a0, span, off, w in ((.93, 1.04, 2.2, 2.4, .42, .075), (.68, .76, 4.4, 2.3, .38, .065), (.46, .55, 1.0, 2.6, .36, .055),
                                 (.27, .33, 3.6, 2.5, .34, .045), (.11, .15, 5.6, 2.8, .36, .038)):
    G["Wind"].band(t0, t1, a0, span, 1.0, lambda t, w=w: w, lambda t: .022, 10, lambda j, s: (PALE, LIGHT, LIGHT)[s], sides=3, power=.8, off=off)

# base: linguas de areia que sobem em concha + monticulos que afinam para fora
for a0, r, span, w, col, up in ((.2, .85, 3.4, .22, LIGHT, .50), (2.5, .65, 3.0, .20, MID, .72), (4.4, 1.15, 2.7, .17, LIGHT, .34), (5.6, .45, 3.0, .15, PALE, .62)):
    rings = []
    for i in range(13):
        u = i / 12; a = a0 + span * u; tp = math.sin(math.pi * u) ** .6 if 0 < u < 1 else 0
        rr = r * (.75 + .5 * u); e = Vector((math.cos(a), math.sin(a), 0)); p = e * rr + Vector((0, 0, .03 + up * u * u))
        if tp == 0: rings.append([p]); continue
        rings.append([p + e * (w * tp * x) + Vector((0, 0, h * tp)) for x, h in ((1.0, 0), (.15, .30), (-.55, .12), (.15, -.02))])
    G["Base"].loft(rings, lambda j, s, c=col: (c, PALE, MID, DARK)[s])
for i in range(9):
    a = i * 2.4; r = .22 + .12 * i; s = .38 - .027 * i
    G["Base"].rock(Vector((r * math.cos(a), r * math.sin(a), s * .64)), s, MID if i % 2 else LIGHT, LIGHT if i % 2 else PALE, squash=(1.25, 1.25, .55), jit=.14)
# 10 pedras facetadas ao longo da espiral
for i, (t, a, off, s) in enumerate(((.10, .6, .42, .075), (.19, 3.9, .50, .10), (.30, 1.9, .48, .085), (.40, 5.2, .55, .13), (.50, 2.9, .52, .09),
                                    (.59, .2, .55, .15), (.69, 4.2, .46, .11), (.78, 1.7, .50, .16), (.90, 5.6, .55, .12), (1.08, 3.4, .10, .14))):
    G["Debris"].rock(funnel(t, a, 1.0, off), s, GREY if i % 4 else BROWN)
for t, a, off, s in ((.92, -.35, .48, .36), (.63, 3.35, .52, .30), (.37, -.9, .52, .24)):
    G["Debris"].twig(funnel(t, a, 1.0, off), s)
# faiscas de areia (emissivas, poucas)
for i in range(8):
    t = .08 + i * .123; G["Sparks"].rock(funnel(t, i * 2.7 + 1.1, 1.0, rnd.uniform(.3, .65)), rnd.uniform(.028, .045), PALE if i % 2 else HOT, jit=.1)

# paleta PNG 8x1 (um bloco de 8 px por cor) e materiais
os.makedirs(DIR, exist_ok=True)
rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in COL]
old = bpy.data.images.get("SandTornado_Palette")
if old: bpy.data.images.remove(old)
img = bpy.data.images.new("SandTornado_Palette", 64, 8, alpha=True)
img.pixels = [v for y in range(8) for x in range(64) for v in (*rgb[x // 8], 1)]
img.filepath_raw = os.path.join(DIR, "SandTornado_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
def material(name, emit):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tx = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tx.image = img; tx.interpolation = "Closest"
    nt.links.new(tx.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .62
    if emit:
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 2.2
    return m
MAT, GLOW = material("SandTornado_Mat", False), material("SandTornado_Glow", True)

root = bpy.data.objects.new("SandTornado", None); sc.collection.objects.link(root)
report, total = {}, 0
for name, g in G.items():
    me = bpy.data.meshes.new("SandTornado_" + name); me.from_pydata(g.v, [], g.f)
    me.materials.append(GLOW if name == "Sparks" else MAT)
    uv = me.uv_layers.new(name="UVMap")
    for p, c in zip(me.polygons, g.c):
        p.use_smooth = False
        for li in p.loop_indices: uv.data[li].uv = ((c + .5) / 8, .5)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    open_edges = sum(1 for e in bm.edges if not e.is_manifold)
    degenerate = sum(1 for f in bm.faces if f.calc_area() < 1e-7)
    vol = bm.calc_volume(signed=True)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("SandTornado_" + name, me); sc.collection.objects.link(o); o.parent = root
    n = len(me.polygons); total += n
    zmin = min(v.co.z for v in me.vertices)
    report[name] = {"tris": n, "open_edges": open_edges, "degenerate": degenerate, "volume": round(vol, 4), "zmin": round(zmin, 4)}
    assert open_edges == 0 and vol > 0, (name, open_edges, vol)
assert 800 <= total <= 3500, total
pts = [v.co for o in sc.objects if o.type == "MESH" for v in o.data.vertices]
size = [round(max(p[i] for p in pts) - min(p[i] for p in pts), 3) for i in range(3)]
result = {"total_tris": total, "size_xyz": size, "pieces": report}
