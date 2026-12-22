# As 9 orbs do Disaster Evolution: gera Orbs.blend, Orb_<nome>.fbx (orb inteira), Symbol_<nome>.fbx (so o desenho),
# Orbs_Palette.png e orbs_motion.json.
# Rodar: blender -b --factory-startup --python build_orbs.py     (depois: render_orbs.py e prancha.py)
# Modelagem em unidades do raio da orb (esfera = 1), frente = -Y, Z para cima; exporta com a Common em 4 studs
# e a frente em -Z do Roblox.
import bpy, bmesh, json, math, os, random
from math import cos, sin, pi, radians
from mathutils import Matrix, Vector
from mathutils.geometry import tessellate_polygon

DIR = os.path.dirname(os.path.abspath(__file__))
STUDS = 4.0      # diametro da Common (= OrbConfig.Tiers[1].Size)
LOOP = 96        # quadros a 24 fps: 4 s
INSIDE = .94     # nada do simbolo/texto passa disto (raio da casca = 1)
ATLAS = 512
TAU = 2 * pi

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 24; sc.frame_start = 1; sc.frame_end = LOOP

# ---------------------------------------------------------------- atlas: 8 vidros em cima, cores chapadas embaixo
# orb nova entra SEMPRE no fim de ORBS: assim as cores/vidros antigos nao mudam de lugar e os FBX ja enviados seguem valendo
def rgb(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
def mix(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))
def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t)

cells = {}
def tile(i):  # x, y e lado do vidro i no atlas; o 9o (64 px) ocupa o canto livre da area das cores
    return (i % 4 * 128, 256 + i // 4 * 128, 128) if i < 8 else (448, 192, 64)
def cell_uv(h):
    i = cells.setdefault(h.upper(), len(cells))
    assert i < 128 and not (i // 16 > 5 and i % 16 > 13), "cor em cima do 9o vidro"
    return ((i % 16 * 32 + 16) / ATLAS, (i // 16 * 32 + 16) / ATLAS)
def glass_uv(i, x, z):  # projecao de frente: a casca sempre olha para a camera
    a, b, l = tile(i); return ((a + l * (.5 + x * 60 / 128)) / ATLAS, (b + l * (.5 + z * 60 / 128)) / ATLAS)

def write_atlas(glass):
    px = [0.0] * (ATLAS * ATLAS * 4)
    flat = {i: rgb(h) for h, i in cells.items()}
    for y in range(ATLAS):
        for x in range(ATLAS):
            g = next((i for i in range(len(glass)) if 0 <= x - tile(i)[0] < tile(i)[2] and 0 <= y - tile(i)[1] < tile(i)[2]), None)
            if g is None:
                c = flat.get(y // 32 * 16 + x // 32, (1, 1, 1))
            else:
                glow, body, deep, rim = glass[g]
                a, b, l = tile(g); u, v = (((q - o + .5) / l - .5) * 128 / 60 for q, o in ((x, a), (y, b)))
                r = math.hypot(u, v)
                c = mix(glow, body, smooth(.25, .72, r))
                c = mix(c, deep, smooth(.45, .9, r) * (.55 - .45 * v))
                c = mix(c, rim, smooth(.88, .97, r))
            k = (y * ATLAS + x) * 4
            px[k:k + 4] = (*c, 1)
    im = bpy.data.images.new("Orbs_Palette", ATLAS, ATLAS); im.pixels = px
    im.filepath_raw = os.path.join(DIR, "Orbs_Palette.png"); im.file_format = "PNG"; im.save()
    return im

# ---------------------------------------------------------------- malha
class Mesh:
    def __init__(s): s.v, s.f, s.c = [], [], []
    def add(s, verts, faces, color, facing=None):
        """color: hex ou funcao(normal, centro, i). facing: +1 vira as faces para fora do centro da orb, -1 para dentro."""
        n = len(s.v); verts = [Vector(p) for p in verts]; s.v += verts
        for i, f in enumerate(faces):
            f = list(f); p = [verts[k] for k in f]
            nor = (p[1] - p[0]).cross(p[2] - p[0]).normalized(); mid = sum(p, Vector()) / len(p)
            if facing and nor.dot(mid) * facing < 0: f.reverse(); nor = -nor
            s.f.append([n + k for k in f]); s.c.append(color(nor, mid, i) if callable(color) else color)
        return s
    def hull(s, pts, color):
        bm = bmesh.new()
        for p in pts: bm.verts.new(p)
        g = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=list({e for e in g["geom_interior"] + g["geom_unused"] if isinstance(e, bmesh.types.BMVert)}), context="VERTS")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.verts.index_update()
        s.add([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], color); bm.free()
        return s
    def move(s, m):
        s.v = [m @ p for p in s.v]; return s

def shade(top, mid, low):
    """facetas claras/medias/escuras pela direcao (luz de cima a esquerda)"""
    L = Vector((-.45, -.55, .7)).normalized()
    return lambda n, c, i: top if n.dot(L) > .45 else mid if n.dot(L) > -.15 else low

def ico(m, c, r, color, sub=2, squash=(1, 1, 1), keep=None):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); bm.verts.index_update()
    vs = [Vector(c) + Vector([a * b * r for a, b in zip(v.co, squash)]) for v in bm.verts]
    fs = [[v.index for v in f.verts] for f in bm.faces if not keep or keep([vs[v.index] for v in f.verts])]
    bm.free(); return m.add(vs, fs, color)

def octa(m, c, r, color, stretch=None):
    """pontinho luminoso; com stretch vira faisca/raio alongado nessa direcao"""
    c = Vector(c); d = Vector(stretch) if stretch else Vector((0, 0, r))
    q = d.to_track_quat("Z", "Y"); a, b = q @ Vector((r, 0, 0)), q @ Vector((0, r, 0))
    return m.hull([c + d, c - d, c + a, c - a, c + b, c - b], color)

def cbox(m, c, s, color, ch=.05, rot=None):
    """caixa chanfrada"""
    h = [x / 2 for x in s]; pts = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                for k in range(3):
                    p = [h[j] - (0 if j == k else ch) for j in range(3)]
                    pts.append(Vector((p[0] * sx, p[1] * sy, p[2] * sz)))
    r = rot or Matrix.Identity(3)
    return m.hull([r @ p + Vector(c) for p in pts], color)

def offset_poly(poly, o):
    out = []; n = len(poly)
    for i in range(n):
        a, b, c = (Vector(poly[(i + k) % n]) for k in (-1, 0, 1))
        d1, d2 = (b - a).normalized(), (c - b).normalized()
        n1, n2 = Vector((d1.y, -d1.x)), Vector((d2.y, -d2.x))
        h = (n1 + n2).normalized(); out.append(b + h * (o / max(.55, h.dot(n1))))
    return out

def prism(m, poly, front, back, cf, cs, bevel=0, close=False):
    """poligono (x, z) anti-horario visto da frente, extrudado em Y; bevel = chanfro na face da frente"""
    n = len(poly); tris = []
    for t in tessellate_polygon([[Vector((p[0], p[1], 0)) for p in poly]]):
        a, b, c = (Vector(poly[k]) for k in t)
        area = (b - a).cross(c - a)
        if abs(area) > 1e-9: tris.append(t if area > 0 else t[::-1])
    rings = [(offset_poly(poly, -bevel), front)] if bevel else []
    rings += [(poly, front + bevel), (poly, back)]
    vs = [(p[0], y, p[1]) for r, y in rings for p in r]; fs, col = [list(t) for t in tris], [cf] * len(tris)
    for k in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n; fs.append([k * n + i, k * n + n + i, k * n + n + j, k * n + j]); col.append(cs)
    if close:
        k = (len(rings) - 1) * n; fs += [[k + x for x in t[::-1]] for t in tris]; col += [cs] * len(tris)
    return m.add(vs, fs, lambda no, c, i: col[i](no, c, i) if callable(col[i]) else col[i])

# ---------------------------------------------------------------- pecas comuns
def shell():
    """Casca: UMA camada translucida (fundo do vidro, faces para dentro) + brilhos na frente. O miolo da frente
    fica livre: simbolo e nucleo nitidos, sem empilhar transparencia. Contorno de 32 lados: silhueta redonda."""
    m = Mesh(); rows = [(90, 32), (66, 32), (42, 16), (20, 8), (0, 1)]
    for side in (-1, 1):
        vs, idx = [], []
        for ang, n in rows:
            a = radians(ang); idx.append(range(len(vs), len(vs) + n))
            vs += [(sin(a) * cos(TAU * k / n), side * cos(a), sin(a) * sin(TAU * k / n)) for k in range(n)]
        fs = []
        for A, B in zip(idx, idx[1:]):
            n, q = len(A), len(B)
            for k in range(n):
                a, b = A[k], A[(k + 1) % n]
                if q == n: fs += [[a, b, B[(k + 1) % n]], [a, B[(k + 1) % n], B[k]]]
                elif q == 1: fs.append([a, b, B[0]])
                else:
                    fs.append([a, b, B[(k + 1) // 2 % q]])
                    if k % 2 == 1: fs.append([a, B[(k + 1) // 2 % q], B[k // 2]])
        m.add(vs, fs, "GLASS", facing=-1)
    def patch(a0, a1, r0, r1, col, segs, lay=2):
        """lua crescente na frente da casca; duas camadas = mais opaca com a mesma transparencia"""
        for l in range(lay):
            R = .985 + l * .008; vs = []
            for k in range(segs + 1):
                t = k / segs; a = radians(a0 + (a1 - a0) * t); w = sin(pi * t) ** .7 * (r1 - r0) / 2 if 0 < k < segs else 0
                for r in ((r0 + r1) / 2 - w, (r0 + r1) / 2 + w):
                    vs.append((r * cos(a) * R, -math.sqrt(1 - r * r) * R, r * sin(a) * R))
            fs = []
            for q in range(0, 2 * segs, 2):   # nas pontas a largura e 0: so um triangulo
                if q > 0: fs.append([q, q + 1, q + 3])
                if q < 2 * segs - 2: fs.append([q, q + 3, q + 2])
            m.add(vs, fs, col, facing=1)
    patch(112, 164, .77, .92, "#FFFFFF", 8)      # brilho grande no topo
    patch(97, 107, .81, .91, "#FFFFFF", 3)      # pontinho ao lado
    patch(-72, -18, .87, .94, "RIM", 6, 1)      # luz de volta embaixo
    return m

def tilt(x, y): return Matrix.Rotation(radians(y), 3, "Y") @ Matrix.Rotation(radians(x), 3, "X")

def swoosh(m, R, a0, span, wr, wz, T, light, dark, segs=22, drift=0, comet=False, rough=0):
    """fita de vento: secao em losango, espessura variavel, pontas afiladas"""
    vs = []; rnd = random.Random(int(R * 1000 + a0))
    for k in range(segs + 1):
        t = k / segs; a = radians(a0 + span * t)
        s = 0 if k in (0, segs) else t ** .8 * min(1, (1 - t) * 9) if comet else sin(pi * t) ** .75
        j = 1 + rough * rnd.uniform(-1, 1); rr = R + drift * (t - .5) + (rough * .16 * rnd.uniform(-1, 1) if s else 0)
        for dr, dz in ((wr, 0), (0, wz), (-wr, 0), (0, -wz)):
            q = rr + dr * s * j; vs.append(T @ Vector((q * cos(a), q * sin(a), dz * s * j)))
    fs, col = [], []
    for k in range(segs):
        for i in range(4):
            a, b, c, d = 4 * k + i, 4 * k + (i + 1) % 4, 4 * k + 4 + (i + 1) % 4, 4 * k + 4 + i
            tri = [[a, d, c]] if k == 0 else [[a, d, b]] if k == segs - 1 else [[a, d, c], [a, c, b]]
            fs += tri; col += [light if i in (0, 1) else dark] * len(tri)
    return m.add(vs, fs, lambda n, c, i: col[i])

def star(m, n, ro, ri, t, cols, edge=.04, table=0, blunt=0, c=(0, 0, 0), gem=None):
    """estrela-joia: cada ponta tem uma metade clara e uma escura; table = mesa lapidada no meio (gem = cores dela); blunt = ponta cortada"""
    lit, mid, dark, side = cols; rim, tag = [], []
    for k in range(2 * n):
        a = pi / 2 + pi * k / n
        if k % 2 == 0 and blunt:
            for d in (-blunt, blunt): rim.append((ro * cos(a + d), ro * sin(a + d))); tag.append(k)
        else:
            r = ri if k % 2 else ro; rim.append((r * cos(a), r * sin(a))); tag.append(k)
    N = len(rim); cx, cy, cz = c
    for s in (-1, 1):
        inner = [(x * table, z * table) for x, z in rim] if table else [(0, 0)]
        vs = [(cx + x, cy + s * edge, cz + z) for x, z in rim] + [(cx + x, cy + s * t, cz + z) for x, z in inner]
        fs, col = [], []
        if table: vs.append((cx, cy + s * t * 1.12, cz))
        for k in range(N):
            j = (k + 1) % N; same = tag[k] == tag[j]
            tone = mid if same else lit if tag[k] % 2 else dark   # um lado de cada ponta claro, o outro escuro
            if table:
                fs += [[k, j, N + j], [k, N + j, N + k], [N + k, N + j, 2 * N]]; col += [tone, tone, (gem or (lit, mid))[tone == lit]]
            else: fs.append([k, j, N]); col.append(tone)
        if s == 1: fs = [f[::-1] for f in fs]
        m.add(vs, fs, lambda no, ce, i, col=col: col[i])
    vs = [(cx + x, cy + s * edge, cz + z) for s in (-1, 1) for x, z in rim]
    m.add(vs, [f for k in range(N) for f in ([k, N + k, N + (k + 1) % N], [k, N + (k + 1) % N, (k + 1) % N])], side)
    return m

GLYPH = {
    "2": (.78, [(0, 0), (.78, 0), (.78, .24), (.40, .24), (.78, .56), (.78, .82), (.60, 1), (.18, 1), (0, .82), (0, .62), (.27, .62), (.27, .70), (.33, .76), (.45, .76), (.51, .70), (.51, .64), (0, .21)]),
    "3": (.78, [(0, .18), (.18, 0), (.60, 0), (.78, .18), (.78, .42), (.70, .51), (.78, .60), (.78, .82), (.60, 1), (.18, 1), (0, .82), (0, .68), (.27, .68), (.32, .76), (.46, .76), (.51, .71), (.51, .66), (.46, .61), (.30, .61), (.30, .40), (.46, .40), (.51, .35), (.51, .29), (.46, .24), (.32, .24), (.27, .32), (0, .32)]),
    "x": (.76, [(0, 0), (.28, 0), (.38, .17), (.48, 0), (.76, 0), (.53, .35), (.76, .70), (.48, .70), (.38, .53), (.28, .70), (0, .70), (.23, .35)]),
    "1": (.42, [(.14, 0), (.42, 0), (.42, 1), (.18, 1), (-.04, .84), (-.04, .60), (.14, .70)]),
    ".": (.25, [(0, 0), (.25, 0), (.25, .25), (0, .25)]),
    "5": (.74, [(0, .18), (.16, 0), (.56, 0), (.74, .18), (.74, .48), (.58, .64), (.27, .64), (.27, .77), (.70, .77), (.70, 1), (0, 1), (0, .43), (.41, .43), (.47, .38), (.47, .29), (.41, .23), (.31, .23), (.26, .30), (0, .30)]),
}
def text(word, h, z, outline, side, out=.055):
    """2x / 1.5x: letra branca chanfrada na frente de uma placa de contorno mais escura; o mais a frente que cabe na esfera"""
    m = Mesh(); gap = .13; W = sum(GLYPH[c][0] for c in word) + gap * (len(word) - 1); x = -W * h / 2; letters = []
    for c in word:
        w, poly = GLYPH[c]; p = [(x + a * h, z - h / 2 + b * h) for a, b in poly]
        letters.append((p, offset_poly(p, out))); x += (w + gap) * h
    fit = lambda k: math.sqrt((INSIDE - .005) ** 2 - max(Vector(q).length_squared for l in letters for q in l[k]))
    y = -min(fit(0), fit(1) + .045)
    for p, plate in letters:
        prism(m, plate, y + .045, y + .17, outline, side)
        prism(m, p, y, y + .05, "#FFFFFF", shade("#FFFFFF", "#E4EDF0", "#BFD0D4"), bevel=.018)
    return m

def ticks(m, R, n, T, size, color, big):
    """marcacoes de relogio em volta da orb; a cada `big` uma maior"""
    for k in range(n):
        s = [q * (1.5 if k % big == 0 else 1) for q in size]; r = T @ Matrix.Rotation(TAU * k / n, 3, "Z")
        m.hull([r @ Vector((R + sx * s[0] / 2, sy * s[1] / 2 * (1 if sx > 0 else .6), sz * s[2] / 2)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)], color)
    return m

def jag(m, pts, w, color):
    """rachadura/raio: prisma triangular afilado por uma linha quebrada"""
    pts = [Vector(p) for p in pts]; vs = []; n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized(); up = p.normalized()
        s = d.cross(up).normalized(); k = w * (1 - .92 * i / (n - 1))
        vs += [p + s * k, p - s * k, p + up * k * .8]
    fs = [[0, 1, 2], [3 * n - 3, 3 * n - 1, 3 * n - 2]]
    for i in range(n - 1):
        for a in range(3):
            b = (a + 1) % 3; q = 3 * i; fs += [[q + a, q + 3 + a, q + 3 + b], [q + a, q + 3 + b, q + b]]
    tmp = bmesh.new(); bv = [tmp.verts.new(v) for v in vs]
    for f in fs: tmp.faces.new([bv[k] for k in f])
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces); tmp.verts.index_update()
    m.add(vs, [[v.index for v in f.verts] for f in tmp.faces], color); tmp.free(); return m

def on_shell(x, z, side=-1): return Vector((x, side * math.sqrt(max(0, 1 - x * x - z * z)), z)) * .985

BOLT = [(-.06, -1), (.62, .18), (.16, .18), (.46, 1), (-.22, 1), (-.52, -.12), (-.08, -.12)]
def bolt(m, c, s, y, cf, cs, rot=0, depth=.16):
    r = Matrix.Rotation(rot, 2)
    return prism(m, [tuple(r @ Vector((a * s, b * s)) + Vector(c)) for a, b in BOLT], y, y + depth, cf, cs, bevel=.025, close=True)

# ---------------------------------------------------------------- movimento (voltas por loop de 4 s)
def spin(T, turns): return {"mode": "Spin", "axis": T @ Vector((0, 0, 1)), "turns": turns}
YSPIN = lambda n: spin(Matrix.Identity(3), n)
FACE = {"mode": "FaceCamera"}
SWAY = {"mode": "FaceCamera", "swayDegrees": 10, "swaySeconds": 4}
SWING = {**SWAY, "swayDegrees": 42}   # estrela chata: volta inteira a deixaria de lado (ilegivel) metade do tempo
PULSE = lambda a, s=2, face=False: {"mode": "Pulse", "scale": a, "seconds": s, "faceCamera": face}
SP = "SmoothPlastic"

# ---------------------------------------------------------------- as 8 orbs: peca -> (malha, material, movimento)
def common():
    core = Mesh()   # brilho de 8 raios nas diagonais: aparece entre as pontas da estrela de qualquer lado
    for x, z in ((1, 1), (1, -1), (-1, 1), (-1, -1)): octa(core, (0, 0, 0), .15, "#8CFF4D", Vector((x, 1, z)) * .37)
    s = Mesh(); R, D, k = .80, .60, .20   # 6 pontas (frente/tras mais curtas): 4 pontas vistas de qualquer lado
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                A, B, C = Vector((sx * R, 0, 0)), Vector((0, sy * D, 0)), Vector((0, 0, sz * R))
                ab, bc, ca = Vector((sx, sy, 0)) * k, Vector((0, sy, sz)) * k, Vector((sx, 0, sz)) * k
                s.add([A, B, C, ab, bc, ca], [[0, 3, 5], [3, 1, 4], [5, 4, 2], [3, 4, 5]],
                      lambda n, c, i, q=sx * sz: ("#FFFFFF" if (i % 2 == 0) == (q < 0) else "#CDEFB4") if i < 3 else "#F4FFEA", facing=1)
    T = tilt(14, 25); r = swoosh(Mesh(), 1.17, -60, 318, .035, .055, T, "#FFFFFF", "#D3F7BD", 30, .05)
    return {"EnergyCore": (core, "Neon", PULSE(.05)), "MainSymbol": (s, SP, YSPIN(1)), "WindRing_01": (r, SP, spin(T, 1))}

def rare():
    core = ico(Mesh(), (0, 0, 0), .27, "#38F5A8")
    for k in range(8):   # pontinhos luminosos internos
        a = 2.4 * k; z = .62 * sin(1.9 * k + .5); q = math.sqrt(.60 - z * z)
        octa(core, (q * cos(a), q * sin(a), z), .035 + .012 * (k % 3), "#D9FFEF")
    s = star(Mesh(), 5, .80, .37, .30, ("#E6FFF5", "#7DF5C6", "#12B87A", "#0A9464"), .05, .42)
    r = {}
    for i, (T, d) in enumerate(((tilt(16, 32), 2), (tilt(16, -38), -2)), 1):
        m = swoosh(Mesh(), 1.07 + .08 * i, 0, 235, .042, .065, T, "#D9FFEF", "#5CEDB4", 22, .04)
        swoosh(m, 1.25 + .06 * i, 60, 92, .022, .036, T, "#D9FFEF", "#4FEBAE", 9, .07)   # rastro de vento
        r["WindRing_0%d" % i] = (m, SP, spin(T, d))
    return {"EnergyCore": (core, "Neon", PULSE(.06, 2, True)), "MainSymbol": (s, SP, SWING), **r}

def epic():
    core = ico(Mesh(), (0, 0, 0), .33, "#FFD84A")
    for k in range(5):   # raios curtos entre as pontas + faiscas
        a = pi / 2 + pi / 5 + TAU * k / 5; d = Vector((cos(a), 0, sin(a)))
        octa(core, d * .68, .04, "#FFF27A", d * .15)
        octa(core, Vector((cos(a + .32) * .80, -.12, sin(a + .32) * .80)), .035, "#FFF7BC")
    s = star(Mesh(), 5, .82, .47, .40, ("#FFF7BC", "#FFE257", "#F59A12", "#D97708"), .10, .50, .10, gem=("#FFFFFF", "#FFC928"))   # joia dourada no meio
    rim = Mesh(); n = 36; prof = [(1.045, -.045), (1.075, 0), (1.045, .045), (.985, .045)]
    vs = [(r * cos(TAU * k / n), r * sin(TAU * k / n), z) for k in range(n) for r, z in prof]; fs, col = [], []
    for k in range(n):
        for i in range(3):   # sem as faces encostadas na casca
            a, b = 4 * k + i, 4 * k + i + 1; c, d = 4 * ((k + 1) % n) + i + 1, 4 * ((k + 1) % n) + i
            fs += [[a, d, c], [a, c, b]]; col += [("#D98A0C", "#FFC928", "#FFEE9A")[i]] * 2
    rim.add(vs, fs, lambda no, c, i: col[i])
    r = {}
    for i, (T, d, R) in enumerate(((tilt(20, 38), 2, 1.19), (tilt(16, -42), -2, 1.27), (tilt(68, 14), 3, 1.35)), 1):
        r["WindRing_0%d" % i] = (swoosh(Mesh(), R, 100 * i, 262, .030, .048, T, "#F6FF9C", ("#C4FF00", "#FFD84A", "#C4FF00")[i - 1], 22, .05), SP, spin(T, d))
    return {"EnergyCore": (core, "Neon", PULSE(.08, 2, True)), "MainSymbol": (s, SP, SWING), "EquatorRim": (rim, SP, {"mode": "Static"}), **r}

def xp15():
    core = ico(Mesh(), (0, .36, .16), .47, "#4BFF6E")
    s = star(Mesh(), 5, .70, .35, .22, ("#8DFF9E", "#38E654", "#12A63C", "#008D42"), .06, c=(0, .05, .17))
    bolt(s, (.02, .22), .50, -.36, "#FFFFFF", shade("#FFFFFF", "#D5F5DB", "#9FD9AE"), radians(-24), .20)
    t = text("2x", .47, -.33, "#00562A", "#003D1E")
    T = tilt(42, 20); m = Mesh()
    for k in range(4):   # curto e segmentado: tracos + pontos (buff rapido)
        swoosh(m, 1.18, 90 * k, 54, .045, .070, T, "#FFFFFF", "#7DF591", 7)
        a = radians(90 * k + 72); octa(m, T @ Vector((1.18 * cos(a), 1.18 * sin(a), 0)), .062, "#FFFFFF")
    return {"EnergyCore": (core, "Neon", PULSE(.08, 1, True)), "MainSymbol": (s, SP, SWAY), "MultiplierText": (t, SP, FACE), "WindRing_01": (m, SP, spin(T, 3))}

def xp30x15():
    core = ico(Mesh(), (0, .30, .28), .44, "#4DF5D6")
    s = star(Mesh(), 5, .56, .27, .24, ("#E0FFFA", "#7DF7E1", "#14B8AE", "#008FA3"), .05, .42, c=(0, 0, .30))
    t = text("1.5x", .45, -.27, "#00505E", "#00363F", .05)
    T = tilt(74, 8)      # quase de frente: le como mostrador de relogio em volta da orb
    d = ticks(Mesh(), 1.17, 12, T, (.12, .055, .07), shade("#FFFFFF", "#B4FFF1", "#5CD9CC"), 3)
    l = swoosh(Mesh(), 1.17, -20, 112, .060, .085, T, "#FFFFFF", "#2DE6BF", 12, 0, True)
    return {"EnergyCore": (core, "Neon", PULSE(.05, 2, True)), "MainSymbol": (s, SP, SWAY), "MultiplierText": (t, SP, FACE),
            "WindRing_01": (d, SP, FACE), "WindRing_02": (l, "Neon", {**spin(T, 1), "faceCamera": True})}

def xp30():
    core = ico(Mesh(), (0, .43, .16), .44, "#5CFF46")
    s = star(Mesh(), 5, .74, .40, .28, ("#C2FFB3", "#43F52B", "#14A83A", "#098D43"), .08, .45, .07, (0, .02, .17))
    for sx in (-1, 1):   # asinhas de 3 penas atras da estrela
        for k, (ang, L, w) in enumerate(((50, .58, .135), (22, .58, .13), (-7, .47, .115))):
            a = radians(ang); d = Vector((cos(a), sin(a))); p = Vector((-d.y, d.x)); o = Vector((.31, .13 - .05 * k))
            poly = [o - p * w * .5, o + d * L * .55 - p * w, o + d * L * .9 - p * w * .55, o + d * L, o + d * L * .75 + p * w * .75, o + d * L * .35 + p * w, o + p * w * .6]
            poly = [(sx * q.x, q.y) for q in poly][::sx]
            prism(s, poly, .10 + .035 * k, .20 + .035 * k, "#FFFFFF" if k != 1 else "#E8F7EA", "#A9D6B4", bevel=.02, close=True)
    t = text("2x", .60, -.27, "#04582A", "#033D1D", .06)
    r = {}
    for i, (T, n) in enumerate(((tilt(50, 32), 1), (tilt(50, -36), -1)), 1):   # dois mostradores cruzados
        R = 1.05 + .10 * i; m = ticks(Mesh(), R, 12, T, (.10, .05, .06), shade("#FFFFFF", "#D9FFD0", "#7BD98A"), 3)
        swoosh(m, R, 0, 130, .035, .05, T, "#FFFFFF", "#43F52B", 11, 0, True)
        r["WindRing_0%d" % i] = (m, SP, {**spin(T, n), "faceCamera": True})
    return {"EnergyCore": (core, "Neon", PULSE(.07, 2, True)), "MainSymbol": (s, SP, SWAY), "MultiplierText": (t, SP, FACE), **r}

def build():
    core = ico(Mesh(), (0, .36, .12), .42, "#FF7A2A")
    s = Mesh(); skin = shade("#FFC766", "#FF9F32", "#C9541A")
    cbox(s, (0, .06, .10), (.92, .42, .62), skin, .10)                                              # palma
    for k, h in enumerate((.40, .46, .46, .40)):                                                    # dedos dobrados
        cbox(s, (-.345 + .23 * k, -.20, .30 + h * .12), (.215, .34, h), skin, .055)
    cbox(s, (-.06, -.40, .00), (.60, .22, .21), skin, .06, Matrix.Rotation(radians(12), 3, "Y"))    # polegar por cima
    cbox(s, (.36, -.20, -.02), (.26, .36, .34), skin, .08)                                          # base do polegar
    cbox(s, (0, .06, -.36), (.56, .36, .34), skin, .07)                                             # pulso
    cbox(s, (0, .06, -.53), (.70, .46, .17), shade("#FF6B5E", "#D9243A", "#8E0F22"), .06)           # manga
    s.move(Matrix.Translation((0, 0, .15)) @ Matrix.Rotation(radians(-10), 4, "Y"))
    t = text("2x", .45, -.38, "#7A0A1C", "#4F0512")
    cr = Mesh()                                                                                     # rachaduras saindo do impacto
    for line in ([(.50, .62), (.62, .48), (.60, .34), (.76, .20), (.74, .04), (.86, -.10)], [(.50, .62), (.34, .72), (.30, .82), (.12, .86), (.06, .94)],
                 [(.62, .48), (.74, .46), (.82, .36)], [(.34, .72), (.22, .68), (.14, .74)],
                 [(-.90, .05), (-.80, -.08), (-.84, -.22), (-.70, -.34), (-.72, -.50), (-.60, -.60)], [(-.80, -.08), (-.68, -.12)]):
        jag(cr, [on_shell(*p) for p in line], .042 if len(line) > 4 else .028, "#FFC247")
    for line in ([(-.5, .4), (-.3, .5), (-.2, .3), (.1, .4), (.2, .2)], [(.5, -.1), (.3, -.2), (.35, -.4), (.1, -.5)]):   # atras
        jag(cr, [on_shell(*p, 1) for p in line], .036, "#FFC247")
    T = tilt(44, -18); ring = Mesh()                                                                # onda de choque irregular
    swoosh(ring, 1.16, 10, 196, .075, .050, T, "#FFE0A3", "#FF7A2A", 15, .10, False, .55)
    swoosh(ring, 1.20, 222, 128, .065, .045, T, "#FFE0A3", "#FF7A2A", 10, -.08, False, .55)
    B = tilt(50, 24); br = Mesh()
    for k in range(4):                                                                              # tijolos com a quina quebrada
        a = TAU * k / 4 + .5 + .12 * (k % 2); p = B @ Vector((1.36 * cos(a), 1.36 * sin(a), .07 * (-1) ** k)); z0 = 1 + .16 * (k % 3)
        rot = Matrix.Rotation(1.3 * k + .4, 3, Vector((.4, .5, .8)).normalized())
        pts = [Vector((x * .15, y * .075, z * .085)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)][:-1]
        pts += [Vector((.05, .075, .085)), Vector((.15, .01, .085)), Vector((.15, .075, .01))]
        br.hull([p + rot @ q * z0 for q in pts], shade("#FF8A5C", "#D9452B", "#8E1F1A"))
    return {"EnergyCore": (core, "Neon", PULSE(.10, 1, True)), "MainSymbol": (s, SP, {**SWAY, "punchStuds": .25, "punchSeconds": 1}), "MultiplierText": (t, SP, FACE),
            "ShellCracks": (cr, "Neon", FACE), "WindRing_01": (ring, SP, spin(T, 2)), "WindRing_02": (br, SP, spin(B, -1))}

def storm():
    core = ico(Mesh(), (0, .30, .02), .40, "#7FD8FF")
    puffs = [((-.40, .02, .20), .30), ((-.10, -.04, .38), .36), ((.27, .02, .30), .33), ((.52, .04, .14), .23), ((.06, -.20, .15), .30), ((-.62, .04, .10), .17), ((.10, .24, .18), .28)]
    cl = Mesh(); sq = (1, .92, .86)
    inside = lambda p, c, r: sum(((p[i] - c[i]) / (r * sq[i])) ** 2 for i in range(3)) < .85
    col = lambda n, m, k: "#A9BBD8" if n.z > .72 else "#6F84A8" if n.z > .3 else "#3D4E69" if n.z > -.35 else "#26324A"
    for i, (c, r) in enumerate(puffs):   # so as faces de fora: os gomos viram uma nuvem unica
        ico(cl, c, r, col, 2, sq, lambda ps, i=i: not any(all(inside(p, *q) for p in ps) for j, q in enumerate(puffs) if j != i))
    cl.v = [Vector((p.x, p.y, max(p.z, .02 + .05 * abs(p.x)))) for p in cl.v]   # base achatada de nuvem de tempestade
    b = bolt(Mesh(), (-.02, -.33), .52, -.30, "#FFE14B", shade("#FFF6B0", "#FFB81F", "#E08A00"), radians(-6), .24)
    arcs = Mesh()                        # raios azulados da nuvem ate a casca
    for pts in ([(-.55, -.1, .02), (-.62, -.22, -.14), (-.52, -.3, -.24), (-.66, -.36, -.40), (-.60, -.42, -.55)],
                [(.50, -.1, .05), (.62, -.2, -.10), (.55, -.3, -.22), (.72, -.34, -.32), (.68, -.40, -.48)],
                [(.22, -.1, .55), (.36, -.2, .62), (.40, -.18, .74), (.54, -.2, .73)], [(-.35, -.1, .45), (-.44, -.2, .56), (-.56, -.2, .58), (-.60, -.22, .67)],
                [(.0, .4, .1), (.15, .55, -.1), (0, .65, -.25), (.1, .75, -.5)]):
        jag(arcs, pts, .065, "#E6F7FF")
    r = {}
    for i, (T, d, R) in enumerate(((tilt(44, 26), 4, 1.16), (tilt(40, -44), -4, 1.25), (tilt(72, 10), 5, 1.35)), 1):
        m = swoosh(Mesh(), R, 130 * i, 250, .045, .070, T, "#D6F1FF", ("#00A7FF", "#5CC8FF", "#00A7FF")[i - 1], 20, .07)
        for k in range(2):               # faiscas correndo junto
            a = radians(130 * i + 285 + 32 * k); octa(m, T @ Vector((R * cos(a), R * sin(a), 0)), .045, "#FFE14B")
        r["WindRing_0%d" % i] = (m, SP, spin(T, d))
    return {"EnergyCore": (core, "Neon", PULSE(.10, 1, True)), "MainSymbol": (cl, SP, {**SWAY, "swayDegrees": 6}), "StormBolt": (b, "Neon", {**FACE, "flashEvery": [1.3, 2.6], "flashSeconds": .12}),
            "ShellArcs": (arcs, "Neon", {**FACE, "flashEvery": [.5, 1.2], "flashSeconds": .18}), **r}

def xp3x60():
    """a premium (paga) da familia XP: verde com ouro, coroa e mostradores dourados"""
    core = ico(Mesh(), (0, .43, .12), .44, "#C8FF3A")
    s = star(Mesh(), 5, .72, .40, .28, ("#D6FF9E", "#5CFF2E", "#12B52E", "#0A8A2A"), .08, .45, .07, (0, 0, .06), gem=("#FFF7BC", "#FFC928"))
    star(s, 5, .81, .47, .10, ("#FFE25A", "#FFC928", "#F0A010", "#B86E00"), .05, 0, .07, (0, .10, .06))   # contorno de ouro
    gold = shade("#FFF3A6", "#FFC928", "#D98A0C")
    prism(s, [(-.25, .49), (.25, .49), (.33, .79), (.15, .67), (0, .87), (-.15, .67), (-.33, .79)], -.27, -.06, "#FFD93B", gold, bevel=.022, close=True)
    for x, z, c in ((-.14, .57, "#FFFFFF"), (0, .59, "#1FD13A"), (.14, .57, "#FFFFFF")): octa(s, (x, -.275, z), .046, c)
    t = text("3x", .60, -.30, "#04582A", "#033D1D", .06)
    r = {}
    for i, (T, n) in enumerate(((tilt(50, 32), 1), (tilt(50, -36), -1)), 1):
        R = 1.05 + .10 * i; m = ticks(Mesh(), R, 12, T, (.14, .075, .09), shade("#FFE25A", "#FFC01F", "#D98A0C"), 3)
        swoosh(m, R, 0, 150, .055, .075, T, "#FFD93B", "#F0A010", 11, 0, True)
        r["WindRing_0%d" % i] = (m, SP, {**spin(T, n), "faceCamera": True})
    return {"EnergyCore": (core, "Neon", PULSE(.08, 1, True)), "MainSymbol": (s, SP, SWAY), "MultiplierText": (t, SP, FACE), **r}

# nome, escala, construtor, vidro (brilho do meio, corpo, fundo, borda), transparencia da casca, halo, orcamento
ORBS = [
    ("Common", 1.00, common, ("#4DCB36", "#3DB52C", "#1C7A1E", "#D9FFC2"), .30, "#9AF45A", 1500),
    ("Rare", 1.10, rare, ("#00B874", "#00936A", "#00523F", "#B9FFE0"), .28, "#00DA85", 1500),
    ("Epic", 1.20, epic, ("#5FB80E", "#36860F", "#1C5210", "#ECFF7A"), .28, "#E4FF3C", 1500),
    ("BuffXp15", 1.15, xp15, ("#1FB040", "#0B8A3C", "#00502A", "#C4FFD0"), .28, "#38E654", 2500),
    ("BuffXp30x15", 1.17, xp30x15, ("#0FAFA8", "#008FA3", "#00505E", "#B4FFF1"), .28, "#2DE6BF", 2500),
    ("BuffXp30", 1.22, xp30, ("#22B52E", "#098D43", "#044F28", "#D9FFC9"), .28, "#43F52B", 2500),
    ("BuffBuild30", 1.22, build, ("#E0302F", "#A51427", "#5C0A1A", "#FFB09A"), .28, "#FF3838", 2500),
    ("Storm", 1.35, storm, ("#35B8FF", "#0F7FDB", "#153B7A", "#E6F7FF"), .30, "#00A7FF", 2500),
    ("BuffXp3x60", 1.28, xp3x60, ("#3FD01F", "#16A52B", "#07602A", "#FFD84A"), .28, "#FFC928", 2500),
]

def material(name, im, kind, alpha=1):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    N, L = nt.nodes.new, nt.links.new
    out, tex = N("ShaderNodeOutputMaterial"), N("ShaderNodeTexImage"); tex.image = im
    if kind == "Neon":
        s = N("ShaderNodeEmission"); s.inputs[1].default_value = 1.15; L(tex.outputs[0], s.inputs[0])
    else:
        s = N("ShaderNodeBsdfPrincipled"); s.inputs["Roughness"].default_value = .45; L(tex.outputs[0], s.inputs["Base Color"])
        L(tex.outputs[0], s.inputs["Emission Color"]); s.inputs["Emission Strength"].default_value = .55 if kind == "Glass" else .22
        s.inputs["Specular IOR Level"].default_value = 0 if kind == "Glass" else .4
    if kind == "Glass":   # como no Roblox: face de costas nao desenha
        t, mx, g, mt = N("ShaderNodeBsdfTransparent"), N("ShaderNodeMixShader"), N("ShaderNodeNewGeometry"), N("ShaderNodeMath")
        mt.operation = "SUBTRACT"; mt.inputs[0].default_value = alpha; mt.use_clamp = True
        L(g.outputs["Backfacing"], mt.inputs[1]); L(mt.outputs[0], mx.inputs[0]); L(t.outputs[0], mx.inputs[1]); L(s.outputs[0], mx.inputs[2]); s = mx
    L(s.outputs[0], out.inputs[0]); return m

def rbx(v): return [round(-v.x, 4), round(v.z, 4), round(v.y, 4)]   # Blender -> Roblox (Y para cima; frente = -Z)

# 1) geometria; 2) atlas (so depois de saber as cores); 3) objetos
geo = [{"GlassShell": (shell(), "Glass", FACE), **o[2]()} for o in ORBS]
for o, parts in zip(ORBS, geo):
    cell_uv(o[3][3])
    for m, _, _ in parts.values():
        for c in m.c:
            if c[0] == "#": cell_uv(c)
print("cores", len(cells))
image = write_atlas([[rgb(h) for h in o[3]] for o in ORBS])
MATS = {k: material("Orb_" + k, image, k) for k in (SP, "Neon")}
info = {"_leia": {
    "unidade": "studs, com Common = 4 de diametro. Escala final = OrbConfig.Size / Diameter",
    "eixos": "Roblox, Y para cima. Frente (simbolo/texto) = -Z local da orb",
    "Offset": "centro da caixa da MeshPart em relacao ao centro da orb: part.CFrame = orb * movimento * CFrame.new(Offset)",
    "Spin": "CFrame.fromAxisAngle(Axis, RadPerSec * t); com FaceCamera=true aplicar depois de virar para a camera",
    "FaceCamera": "vira -Z para a camera (GlassShell sempre: borda clara e brilho sao pintados para essa vista)",
    "materiais": "SmoothPlastic/Neon + TextureID Orbs_Palette (uma imagem para as 9). GlassShell: SmoothPlastic com Transparency. Tudo sem colisao e sem sombra",
    "OrbRoot": "sobe e desce BobStuds a cada BobSeconds (seno)"}}
for i, ((name, scale, _, glass, transp, halo, budget), parts) in enumerate(zip(ORBS, geo)):
    col = bpy.data.collections.new("Orb_" + name); sc.collection.children.link(col)
    S = scale * STUDS / 2
    root = bpy.data.objects.new(name + "_OrbRoot", None); root.empty_display_size = .3; col.objects.link(root)
    root["halo"] = halo; root["orb_scale"] = scale
    fx = bpy.data.objects.new(name + "_VFXAttachments", None); fx.empty_display_size = .2; fx.parent = root; col.objects.link(fx)
    rec = {}; total = 0
    glassmat = material("Orb_Glass_" + name, image, "Glass", 1 - transp)
    for pn, (m, kind, mo) in parts.items():
        far = max(p.length for p in m.v)
        if pn in ("MainSymbol", "MultiplierText", "EnergyCore", "StormBolt", "ShellArcs"): assert far <= INSIDE, (name, pn, round(far, 3))
        me = bpy.data.meshes.new(name + "_" + pn); me.from_pydata([p * S for p in m.v], [], m.f)
        uv = me.uv_layers.new(name="UVMap")
        for poly, c in zip(me.polygons, m.c):
            poly.use_smooth = c == "GLASS"
            for li in poly.loop_indices:
                p = m.v[me.loops[li].vertex_index]
                uv.data[li].uv = glass_uv(i, p.x, p.z) if c == "GLASS" else cell_uv(glass[3] if c == "RIM" else c)
        me.materials.append(glassmat if kind == "Glass" else MATS[kind])
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=bm.faces)
        loose = [v for v in bm.verts if not v.link_faces]; bmesh.ops.delete(bm, geom=loose, context="VERTS"); bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(name + "_" + pn, me); ob.parent = root; col.objects.link(ob)
        lo, hi = (Vector([f(v.co[a] for v in me.vertices) for a in range(3)]) for f in (min, max))
        tris = len(me.polygons); total += tris; size = hi - lo
        r = {"Tris": tris, "Size": [round(size.x, 4), round(size.z, 4), round(size.y, 4)], "Offset": rbx((lo + hi) / 2),
             "Material": SP if kind == "Glass" else kind, "Mode": mo["mode"]}
        if kind == "Glass": r["Transparency"] = transp
        if mo.get("faceCamera"): r["FaceCamera"] = True
        ob.rotation_mode = "AXIS_ANGLE"
        if mo["mode"] == "Spin":
            ax = mo["axis"]; r["Axis"] = rbx(ax); r["RadPerSec"] = round(mo["turns"] * TAU * 24 / LOOP, 4)
            for f, a in ((1, 0), (LOOP + 1, mo["turns"] * TAU)):
                ob.rotation_axis_angle = (a, *ax); ob.keyframe_insert("rotation_axis_angle", frame=f)
            for l in ob.animation_data.action.layers:
                for fc in l.strips[0].channelbags[0].fcurves:
                    for k in fc.keyframe_points: k.interpolation = "LINEAR"
        elif mo["mode"] == "Pulse":
            r.update(PulseScale=mo["scale"], PulseSeconds=mo["seconds"])
            for f in range(1, LOOP + 2, 6):
                ob.scale = [1 + mo["scale"] * sin(TAU * (f - 1) / 24 / mo["seconds"])] * 3; ob.keyframe_insert("scale", frame=f)
        elif "swayDegrees" in mo:
            r.update(SwayDegrees=mo["swayDegrees"], SwaySeconds=mo["swaySeconds"])
            for f in range(1, LOOP + 2, 6):
                ob.rotation_axis_angle = (radians(mo["swayDegrees"]) * sin(TAU * (f - 1) / 24 / mo["swaySeconds"]), 0, 0, 1); ob.keyframe_insert("rotation_axis_angle", frame=f)
        if "punchStuds" in mo:   # soco: vai rapido, volta devagar
            r.update(PunchStuds=mo["punchStuds"], PunchSeconds=mo["punchSeconds"])
            for f in range(1, LOOP + 2, 24):
                for df, y in ((0, 0), (4, -mo["punchStuds"])):
                    if f + df <= LOOP + 1: ob.location = (0, y, 0); ob.keyframe_insert("location", frame=f + df)
            ob.location = (0, 0, 0)
        if "flashEvery" in mo:   # no jogo: clarao (Color/Transparency) em intervalos sorteados; aqui, um tranco de escala
            r.update(FlashEvery=mo["flashEvery"], FlashSeconds=mo["flashSeconds"])
            for f in (1, 30, 33, 36, 39, 70, 73, LOOP + 1):
                ob.scale = [1.05 if f in (33, 73) else .97 if f == 36 else 1] * 3; ob.keyframe_insert("scale", frame=f)
        rec[pn] = r
    assert total <= budget, (name, total)
    for f in range(1, LOOP + 2, 6):
        root.location = (0, 0, .12 * scale * sin(TAU * (f - 1) / LOOP)); root.keyframe_insert("location", frame=f)
    info[name] = {"Scale": scale, "Diameter": round(scale * STUDS, 3), "Tris": total, "MeshParts": len(rec), "Halo": halo, "BobStuds": round(.12 * scale, 3), "BobSeconds": 4, "Parts": rec}
    print("ORB", name, total, "tris", len(rec), "parts", {k: v["Tris"] for k, v in rec.items()})
with open(os.path.join(DIR, "orbs_motion.json"), "w", encoding="utf-8") as f: json.dump(info, f, indent=1, ensure_ascii=False)

# ---------------------------------------------------------------- export
SYMBOL = ("MainSymbol", "StormBolt")   # Symbol_<nome>.fbx: so o desenho, sem esfera
sc.frame_set(1)
def export(path, obs):
    for ob in bpy.data.objects: ob.select_set(ob in obs)
    bpy.ops.export_scene.fbx(filepath=os.path.join(DIR, path), use_selection=True, object_types={"EMPTY", "MESH"}, axis_forward="Z", axis_up="Y", bake_space_transform=True,
                             apply_scale_options="FBX_SCALE_UNITS", mesh_smooth_type="FACE", path_mode="COPY", embed_textures=True, bake_anim=False)
for o in ORBS:
    keep = {ob: ob.name for ob in bpy.data.collections["Orb_" + o[0]].objects}
    for ob, n in keep.items():   # nomes limpos no FBX: GlassShell, EnergyCore... (sem o prefixo da orb)
        ob.name = n.split("_", 1)[1]
        if ob.data: ob.data.name = ob.name
    export("Orb_%s.fbx" % o[0], list(keep))
    export("Symbol_%s.fbx" % o[0], [ob for ob in keep if ob.name in SYMBOL])
    for ob, n in keep.items():
        ob.name = n
        if ob.data: ob.data.name = n
image.pack()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DIR, "Orbs.blend"))

# autoconferencia: le os FBX crus e confere pecas, triangulos, caixa e a frente em -Z
from io_scene_fbx import parse_fbx
for o in ORBS:
    for kind in ("Orb", "Symbol"):
        root, _ = parse_fbx.parse(os.path.join(DIR, "%s_%s.fbx" % (kind, o[0])))
        geos = [g for e in root.elems if e.id == b"Objects" for g in e.elems if g.id == b"Geometry"]
        want = {k: v for k, v in info[o[0]]["Parts"].items() if kind == "Orb" or k in SYMBOL}
        assert len(geos) == len(want), (o[0], kind, len(geos))
        for g in geos:
            w = want[g.props[1].split(b"\x00")[0].decode()]; d = {e.id: e.props[0] for e in g.elems if e.props}
            v = d[b"Vertices"]; axes = [v[a::3] for a in range(3)]
            k = max(w["Size"]) / max(max(a) - min(a) for a in axes)          # unidade do arquivo
            assert len(d[b"PolygonVertexIndex"]) == 3 * w["Tris"], (o[0], g.props[1])
            for a in range(3): assert abs((max(axes[a]) + min(axes[a])) / 2 * k - w["Offset"][a]) < 1e-3, (o[0], g.props[1], a)
print("FBX OK")
