# Onda do Typhoon v2 - low-poly facetado (referencia: 3 vistas Lado/Frente/Costas).
# Eixos Blender: X = largura, +Y = FRENTE (lado do tunel, sentido em que a onda anda), Z = altura.
#   glTF (+Y up): Blender +Y vira glTF -Z = LookVector padrao do Roblox (frente = -Z).
# Forma: um perfil em "C" (cauda -> costas -> crista -> labio enrolado -> tunel -> base) no plano YZ,
#   varrido ao longo de X (mais alto no meio, flare na base e no topo das pontas). Nas pontas, 3 "laminas"
#   (copias menores do perfil, mais claras) formam as camadas curvas vistas de lado.
#   Espuma = espinhos curvos (garra) na crista/labio, dentes na base; bolhas = icoesferas separadas.
# Cor: UV de cada triangulo aponta para um pixel chapado de Wave_v2_Palette.png (sem textura pesada).
# Uso: blender --background --python build_wave_v2.py   (ou exec dentro do Blender aberto)
#   WAVE_PREVIEW=0 pula os renders.
import bpy, bmesh, math, os, random
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Wave_v2_Palette.png")
GLB = os.path.join(DIR, "Wave_v2.glb")
PREV = os.path.join(DIR, "preview")
PREVIEW = os.environ.get("WAVE_PREVIEW", "1") == "1"
H_TARGET = 14.0  # altura final em studs (1 unidade Blender = 1 stud)

rnd = random.Random(7)

# ---------------- paleta (cores chapadas) ----------------
PAL = [
    (10, 78, 158),    # 0 fundo do tunel
    (16, 104, 182),   # 1 escuro
    (24, 132, 202),   # 2 medio-escuro
    (34, 158, 218),   # 3 medio
    (52, 182, 230),   # 4 medio-claro
    (82, 204, 240),   # 5 claro
    (128, 223, 248),  # 6 bem claro
    (178, 238, 252),  # 7 espuma azulada
    (226, 248, 255),  # 8 espuma
    (250, 253, 255),  # 9 branco
    (150, 225, 248),  # 10 bolha
]
PX = 4
PW = len(PAL) * PX


def uv_of(ci):
    return ((ci * PX + PX * 0.5) / PW, 0.5)


def clampc(c):
    return max(0, min(9, c))


# ---------------- cena limpa ----------------
if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights, bpy.data.images):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)

img = bpy.data.images.get("Wave_v2_Palette") or bpy.data.images.new("Wave_v2_Palette", PW, PX, alpha=False)
px = []
for x in range(PW):
    c = PAL[x // PX]
    px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = px * PX
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()


def make_mat(name, smooth_rough=0.55):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = smooth_rough
    return m


MAT = make_mat("Wave_v2_Mat")


# ---------------- construtor de malha (triangulos + cor por triangulo) ----------------
class MB:
    def __init__(s):
        s.v, s.f, s.c = [], [], []

    def vert(s, p):
        s.v.append((p[0], p[1], p[2]))
        return len(s.v) - 1

    def tri(s, a, b, c, col):
        s.f.append((a, b, c))
        s.c.append(col)


def jitter_col(c, p=0.25):
    r = rnd.random()
    if r < p * 0.5:
        return clampc(c - 1)
    if r < p:
        return clampc(c + 1)
    return c


def loft(mb, rings, colfun, cap_end=None, capcol=None):
    """rings: lista de aneis fechados (mesmo n de pontos). colfun(s, k, zc) -> indice de cor.
    Tampas: triangulacao do poligono em "C" no plano YZ (nao tapa o buraco do tunel)."""
    n = len(rings[0])
    ids = [[mb.vert(p) for p in r] for r in rings]
    for s in range(len(rings) - 1):
        for k in range(n):
            a, b = ids[s][k], ids[s][(k + 1) % n]
            c, d = ids[s + 1][(k + 1) % n], ids[s + 1][k]
            zc = (rings[s][k][2] + rings[s + 1][(k + 1) % n][2]) * 0.5
            if (s + k) % 2 == 0:
                tris = ((a, b, c), (a, c, d))
            else:
                tris = ((a, b, d), (b, c, d))
            for t in tris:
                mb.tri(*t, jitter_col(colfun(s, k, zc)))
    for which in cap_end or ():
        si = 0 if which == "start" else len(rings) - 1
        r = rings[si]
        poly = [Vector((p[1], p[2], 0.0)) for p in r]
        for t in tessellate_polygon([poly]):
            zc = sum(r[i][2] for i in t) / 3.0
            col = capcol(zc, t) if capcol else colfun(si, t[0], zc)
            mb.tri(ids[si][t[0]], ids[si][t[1]], ids[si][t[2]], jitter_col(col, 0.25))
    return ids


# ---------------- perfil em "C" (f = frente/tras em Y, z = altura) ----------------
# regioes: B = costas/crista externa, L = labio por dentro, T = tunel, G = chao
PROFILE = [
    (-13.0, 0.0, "B"), (-10.0, 0.6, "B"), (-7.0, 1.9, "B"), (-4.2, 4.2, "B"), (-1.8, 7.2, "B"),
    (0.3, 10.2, "B"), (1.9, 12.4, "B"), (3.6, 13.7, "B"), (5.3, 14.0, "B"), (6.9, 13.4, "B"),
    (8.1, 12.0, "B"), (8.7, 10.3, "B"), (8.4, 8.7, "B"), (7.5, 7.6, "B"),  # 13 = ponta do labio
    (7.0, 8.9, "L"), (6.8, 10.5, "L"), (5.9, 11.7, "L"), (4.5, 12.1, "L"),
    (3.2, 11.3, "T"), (2.4, 9.6, "T"), (2.2, 7.5, "T"), (2.5, 5.4, "T"), (3.3, 3.5, "T"),
    (4.6, 1.9, "T"), (6.4, 0.8, "T"), (8.6, 0.15, "T"),
    (9.6, 0.0, "G"), (0.0, 0.0, "G"),
]
NP = len(PROFILE)
TIP = 13
HALF_W = 9.0
VJIT = 0.16  # tremida dos vertices (facetado)


def flare_x(u, z, h):
    """Desloca X para fora: topo das pontas (garra para fora) e base (saia larga)."""
    s = 1.0 if u >= 0 else -1.0
    au = abs(u)
    top = 3.6 * (au ** 4) * max(0.0, (z / h - 0.4) / 0.6) ** 2
    base = 2.4 * (au ** 2) * max(0.0, 1.0 - z / 3.5) ** 2
    return s * (top + base)


def body_point(u, k, jit=True, f_scale=1.0, z_scale=1.0, pivot_f=2.5, own=False):
    """own=True: escala absoluta (laminas laterais), sem a queda de altura das pontas."""
    f, z, reg = PROFILE[k]
    hs = z_scale if own else (1.0 - 0.3 * u * u) * z_scale
    ds = f_scale if own else (1.0 - 0.12 * u * u) * f_scale
    if f < -4.0 and not own:  # cauda mais curta nas pontas (pe arredondado, sem "tapete" quadrado)
        f = -4.0 + (f + 4.0) * (1.0 - 0.45 * u * u)
    ff = pivot_f + (f - pivot_f) * ds
    zz = z * hs
    if reg == "T":  # dobras verticais no tunel (colunas)
        ff += 0.45 * math.sin(u * math.pi * 6.0 + 0.4) * min(1.0, z / 3.0 + 0.3)
    elif reg == "B" and k <= 6:  # nervuras verticais nas costas
        ff -= 0.3 * math.sin(u * math.pi * 5.0 + 1.1) * (z / 14.0)
    if k in (12, 13, 14):  # ponta do labio irregular
        zz += 0.5 * math.sin(u * 17.0 + 0.7)
    x = u * HALF_W + flare_x(u, zz, 14.0 * hs)
    if jit:
        j = VJIT
        x += rnd.uniform(-j, j)
        ff += rnd.uniform(-j, j)
        if reg != "G" and z > 0.3:
            zz += rnd.uniform(-j, j)
    return Vector((x, ff, max(0.0, zz)))


def region_col(k, zc, base_shift=0):
    f, z, reg = PROFILE[k]
    if reg == "G":
        return 3
    if reg == "T":
        c = 1 if zc > 3.0 else 2
        if zc > 9.0:
            c = 2
        return clampc(c + base_shift)
    if reg == "L":
        return clampc(2 + base_shift)
    # costas / crista
    if k >= 9:
        c = 6
    elif k >= 7:
        c = 5
    elif zc > 6.0:
        c = 4
    else:
        c = 3
    return clampc(c + base_shift)


mb = MB()

# corpo principal
NS = 22
us = [-1.0 + 2.0 * i / (NS - 1) for i in range(NS)]
rings = [[body_point(u, k) for k in range(NP)] for u in us]
loft(mb, rings, lambda s, k, zc: region_col(k, zc), cap_end=("start", "end"))

# laminas laterais (camadas curvas vistas de lado): menores e mais claras para fora
FOAM_K = set(range(8, 16))
FOOT_K = {0, 1, 2, 25, 26, 27}


def fin_cap_col(zc, t, sh):
    """cor da face lateral da lamina: borda da crista/labio em espuma, pe claro, resto azul."""
    nf = sum(1 for i in t if i in FOAM_K)
    if nf == 3:
        return 8
    if nf == 2:
        return 7
    if all(i in FOOT_K for i in t):
        return 4
    return clampc(3 + sh + (1 if zc > 8.0 else 0))


FINS =[(0.82, 0.0, 1), (0.7, 1.2, 2), (0.56, 2.4, 3)]
FIN_T = 1.2  # espessura de cada lamina em X
for side in (-1.0, 1.0):
    for sc, off, shift in FINS:
        cap_c = lambda zc, t, sh=shift: fin_cap_col(zc, t, sh)
        st = []
        for j, t in enumerate((0.0, 0.5, 1.0)):
            ring = []
            for k in range(NP):
                p = body_point(side, k, jit=True, f_scale=sc * (0.96 + 0.04 * (j == 1)),
                               z_scale=sc * (0.97 + 0.03 * (j == 1)), pivot_f=5.5, own=True)
                p.x += side * (0.35 + off + t * FIN_T)
                ring.append(p)
            st.append(ring)
        if side < 0:
            st.reverse()
        loft(mb, st, lambda s, k, zc, sh=shift: region_col(k, zc, sh), cap_end=("start", "end"), capcol=cap_c)


# ---------------- espinhos de espuma (garra curva achatada, 2 segmentos) ----------------
def spike(base, d, length, width, bend, col_lo, col_hi, across=None, thick=0.35):
    d = d.normalized()
    if across is None:
        a = d.orthogonal().normalized()
    else:
        a = (across - d * across.dot(d)).normalized()
    b = d.cross(a).normalized()
    wt = width * thick
    bt = [base + a * width - b * wt * 0.5, base - a * width - b * wt * 0.5, base + b * wt]
    mid_c = base + d * length * 0.5 + bend * 0.3
    mt = [mid_c + (p - base) * 0.5 for p in bt]
    tip = base + d * length + bend
    ib = [mb.vert(p) for p in bt]
    im = [mb.vert(p) for p in mt]
    it = mb.vert(tip)
    mb.tri(ib[0], ib[2], ib[1], col_lo)
    for i in range(3):
        j = (i + 1) % 3
        mb.tri(ib[i], ib[j], im[j], col_lo)
        mb.tri(ib[i], im[j], im[i], col_lo)
        mb.tri(im[i], im[j], it, col_hi)


def prof_frame(u, kf, fin_sc=None):
    """ponto, tangente (sentido costas->ponta) e normal externa no perfil em k fracionario.
    fin_sc: ponto na lamina lateral dessa escala (lado de fora dela)."""
    k0 = int(kf)
    t = kf - k0
    if fin_sc is None:
        p0, p1 = body_point(u, k0, jit=False), body_point(u, k0 + 1, jit=False)
    else:
        kw = dict(jit=False, f_scale=fin_sc, z_scale=fin_sc, pivot_f=5.5, own=True)
        p0, p1 = body_point(u, k0, **kw), body_point(u, k0 + 1, **kw)
        off = {f[0]: f[1] for f in FINS}[fin_sc]
        for q in (p0, p1):
            q.x += u * (0.35 + off + FIN_T * 0.7)
    p = p0.lerp(p1, t)
    tan = (p1 - p0).normalized()
    nrm = Vector((0.0, -tan.z, tan.y)).normalized()
    return p, tan, nrm


# garras da crista e do labio: seguem o enrolar da onda
# (k no perfil, meia-largura, comprimento, cor base, cor ponta, quantos)
ROWS = [(7.2, 0.9, 2.4, 6, 8, 9), (9.4, 1.0, 2.8, 7, 9, 10), (11.6, 0.95, 2.6, 7, 9, 10),
        (12.9, 0.7, 1.5, 7, 9, 7)]
XAX = Vector((1, 0, 0))
for kf, w, ln, clo, chi, n in ROWS:
    for i in range(n):
        u = -0.95 + 1.9 * (i + rnd.uniform(0.2, 0.8)) / n
        p, tan, nrm = prof_frame(u, kf)
        sx = rnd.uniform(-0.45, 0.45) + 0.35 * u  # garras abrem para os lados perto das pontas
        d = tan * 0.8 + nrm * (0.6 if kf < 12 else 0.3) + Vector((sx, 0, 0))
        bend = -nrm * 0.7 + tan * 0.3 + Vector((sx * 0.6, 0, 0))
        L = ln * rnd.uniform(0.7, 1.3)
        spike(p - nrm * 0.2, d, L, w * rnd.uniform(0.85, 1.15), bend, clo, chi, across=XAX, thick=0.6)

# garras nas pontas laterais (topo das laminas), curvando para fora e para baixo
for side in (-1.0, 1.0):
    out = Vector((side, 0, 0))
    for kf, sc in ((8.0, 0.82), (10.5, 0.7), (12.0, 0.56)):
        p, tan, nrm = prof_frame(side, kf, sc)
        d = nrm * 0.5 + out * 0.9 + tan * 0.3
        spike(p, d, rnd.uniform(2.2, 2.8), 1.0, out * 0.2 + Vector((0, 0, -1.4)), 5, 8,
              across=Vector((0, 1, 0)))


# dentes de espuma na base: frente branca, costas/lados em agua
def base_teeth(points, col_lo, col_hi, hmin, hmax, w, outward_k):
    for (x, y, out) in points:
        h = rnd.uniform(hmin, hmax)
        d = Vector((out.x * outward_k, out.y * outward_k, 1.0))
        bend = out * rnd.uniform(0.4, 1.0)
        across = Vector((-out.y, out.x, 0))
        spike(Vector((x, y, 0.05)), d, h, w * rnd.uniform(0.8, 1.3), bend, col_lo, col_hi, across=across,
              thick=0.5)


EW = HALF_W + 2.6  # meia-largura do pe da onda
front = []
for i in range(15):
    x = -EW + 2 * EW * (i + rnd.uniform(0.2, 0.8)) / 15
    y = 9.2 - 0.02 * x * x + rnd.uniform(-0.5, 0.5)
    front.append((x, y, Vector((x * 0.05, 1.0, 0)).normalized()))
base_teeth(front, 7, 9, 1.3, 2.8, 1.1, 1.1)
front2 = []
for i in range(11):
    x = -EW * 0.85 + 2 * EW * 0.85 * (i + rnd.uniform(0.2, 0.8)) / 11
    y = 7.8 - 0.015 * x * x + rnd.uniform(-0.3, 0.3)
    front2.append((x, y, Vector((0, 1.0, 0))))
base_teeth(front2, 6, 8, 1.2, 2.4, 1.0, 0.8)
sides = []
for side in (-1.0, 1.0):
    for i in range(6):
        y = 7.0 - 15.0 * (i + rnd.uniform(0.2, 0.8)) / 6
        x = side * (EW + 0.6 * math.cos(y / 9.0) + rnd.uniform(-0.3, 0.3))
        sides.append((x, y, Vector((side, 0.1, 0)).normalized()))
base_teeth(sides, 5, 7, 1.0, 2.2, 1.1, 1.2)
back = []
for i in range(9):
    x = -EW * 0.85 + 2 * EW * 0.85 * (i + rnd.uniform(0.2, 0.8)) / 9
    y = -7.5 + 0.03 * x * x + rnd.uniform(-0.3, 0.3)
    back.append((x, y, Vector((x * 0.06, -1.0, 0)).normalized()))
base_teeth(back, 3, 5, 1.0, 2.0, 1.6, 1.4)

# ---------------- objeto principal ----------------
me = bpy.data.meshes.new("WaveV2")
me.from_pydata(mb.v, [], mb.f)
me.update()
uvl = me.uv_layers.new(name="UVMap")
for poly, ci in zip(me.polygons, mb.c):
    uv = uv_of(ci)
    for li in poly.loop_indices:
        uvl.data[li].uv = uv
    poly.use_smooth = False
me.materials.append(MAT)
body = bpy.data.objects.new("WaveV2", me)
bpy.context.scene.collection.objects.link(body)
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bm.to_mesh(me)
bm.free()

# centraliza: origem no centro da base, base em Z=0, altura H_TARGET
xs = [v.co.x for v in me.vertices]
ys = [v.co.y for v in me.vertices]
zs = [v.co.z for v in me.vertices]
cx, cy = (min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5
sc = H_TARGET / (max(zs) - min(zs))
for v in me.vertices:
    v.co = Vector(((v.co.x - cx) * sc, (v.co.y - cy) * sc, (v.co.z - min(zs)) * sc))
me.update()

# ---------------- bolhas (pecas separadas, baratas) ----------------
# bolhas em fracoes da caixa do corpo: (x/meia-largura, y/meia-prof, z/altura, raio)
xs = [v.co.x for v in me.vertices]
ys = [v.co.y for v in me.vertices]
HW, HD = max(xs), max(ys)
BUBBLE_F = [(-1.08, -0.3, 0.72, 0.55), (1.1, 0.1, 0.55, 0.45), (-1.12, 0.4, 0.3, 0.42), (1.13, -0.2, 0.22, 0.32),
            (0.3, 0.95, 0.45, 0.42), (-0.4, 0.92, 0.25, 0.3), (0.62, 0.8, 0.78, 0.3), (-0.55, -1.08, 0.55, 0.45),
            (0.2, -1.05, 0.85, 0.36), (0.9, 1.0, 0.12, 0.35), (-0.92, 1.0, 0.16, 0.28), (0.42, 0.2, 1.12, 0.5),
            (-0.32, 0.1, 1.08, 0.36)]
BUBBLES = [(fx * HW, fy * HD, fz * H_TARGET, r) for fx, fy, fz, r in BUBBLE_F]
bub_me = bpy.data.meshes.new("WaveV2_Bubble")
bm = bmesh.new()
bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0, calc_uvs=False)
bm.to_mesh(bub_me)
bm.free()
buv = bub_me.uv_layers.new(name="UVMap")
for li in range(len(bub_me.loops)):
    buv.data[li].uv = uv_of(10)
for poly in bub_me.polygons:
    poly.use_smooth = True
bub_me.materials.append(MAT)
bubbles = []
for i, (x, y, z, r) in enumerate(BUBBLES):
    ob = bpy.data.objects.new("WaveV2_Bubble_%02d" % (i + 1), bub_me)
    ob.location = (x, y, z)
    ob.scale = (r, r, r)
    bpy.context.scene.collection.objects.link(ob)
    bubbles.append(ob)

tris_body = len(me.polygons)
tris_bub = len(bub_me.polygons) * len(bubbles)
bpy.context.view_layer.update()
dims = tuple(round(d, 2) for d in body.dimensions)

# ---------------- export GLB ----------------
for o in bpy.context.scene.objects:
    o.select_set(o == body or o in bubbles)
bpy.context.view_layer.objects.active = body
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_yup=True,
                          export_apply=True)

# ---------------- previas ----------------
scene = bpy.context.scene
if PREVIEW:
    os.makedirs(PREV, exist_ok=True)
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    scene.render.resolution_x, scene.render.resolution_y = 1000, 760
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.get("WaveWorld") or bpy.data.worlds.new("WaveWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.86, 0.87, 0.9, 1.0)
    bg.inputs[1].default_value = 1.0
    scene.world = world
    sun_d = bpy.data.lights.new("WaveSun", "SUN")
    sun_d.energy = 2.6
    sun_d.angle = math.radians(8)
    sun = bpy.data.objects.new("WaveSun", sun_d)
    sun.rotation_euler = (math.radians(40), math.radians(-20), math.radians(150))
    scene.collection.objects.link(sun)
    # chao claro que recebe sombra
    gme = bpy.data.meshes.new("WaveFloor")
    gme.from_pydata([(-200, -200, 0), (200, -200, 0), (200, 200, 0), (-200, 200, 0)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("WaveFloorMat")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.6, 0.61, 0.64, 1)
    gm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    gme.materials.append(gm)
    floor = bpy.data.objects.new("WaveFloor", gme)
    scene.collection.objects.link(floor)

    cam_d = bpy.data.cameras.new("WaveCam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 36.0
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("WaveCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 6.5))
    VIEWS = {"lado": Vector((1, 0, 0.16)), "frente": Vector((0, 1, 0.16)), "costas": Vector((0, -1, 0.16)),
             "tres_quartos": Vector((0.7, 0.85, 0.45))}
    SCALES = {"tres_quartos": 42.0}
    for name, dv in VIEWS.items():
        cam_d.ortho_scale = SCALES.get(name, 36.0)
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, "onda_v2_%s.png" % name)
        bpy.ops.render.render(write_still=True)

result = {"tris_body": tris_body, "tris_bubbles": tris_bub, "tris_total": tris_body + tris_bub, "dims": dims,
          "glb": GLB}
print(result)
