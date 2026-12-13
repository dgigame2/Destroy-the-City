# Onda do Typhoon v3 - low-poly LIMPO e ARREDONDADO (referencia: 3 vistas Lado/Frente/Costas).
# Mudancas sobre a v2: sem bolhas; perfil suavizado (Catmull-Rom, labio enrolado redondo); silhueta mais
#   compacta (cauda curta, menos largura); garras curvas e grossas (4 segmentos, sombreado suave) no lugar
#   dos espinhos retos; espuma da base em ondinhas que enrolam para cima (nada de dentes retos);
#   tremida de vertice quase zero; normais suaves com quinas marcadas so acima de ANG_SHARP.
# Eixos Blender: X = largura, +Y = FRENTE (lado do tunel, sentido em que a onda anda), Z = altura.
#   glTF (+Y up): Blender +Y vira glTF -Z = LookVector padrao do Roblox (frente = -Z).
# Cor: UV de cada triangulo aponta para um pixel chapado de Wave_v3_Palette.png.
# Uso: blender --background --python build_wave_v3.py   (ou exec dentro do Blender aberto)
#   WAVE_PREVIEW=0 pula os renders.
import bpy, bmesh, math, os, random
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Wave_v3_Palette.png")
GLB = os.path.join(DIR, "Wave_v3.glb")
PREV = os.path.join(DIR, "preview")
PREVIEW = os.environ.get("WAVE_PREVIEW", "1") == "1"
H_TARGET = 14.0  # altura final em studs (1 unidade Blender = 1 stud)
ANG_SHARP = 38.0  # graus: acima disso a aresta fica marcada (faceta), abaixo e suave

rnd = random.Random(11)

# ---------------- paleta (cores chapadas) ----------------
PAL = [
    (3, 32, 48),      # 0 fundo do tunel (tons do tornado Typhoon, mais escuros)
    (5, 52, 68),      # 1 escuro
    (6, 74, 90),      # 2 medio-escuro
    (7, 100, 112),    # 3 medio
    (7, 128, 134),    # 4 medio-claro
    (7, 156, 159),    # 5 claro
    (30, 178, 176),   # 6 bem claro
    (53, 201, 193),   # 7 espuma azulada
    (110, 222, 212),  # 8 espuma
    (190, 244, 236),  # 9 espuma clara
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

img = bpy.data.images.get("Wave_v3_Palette") or bpy.data.images.new("Wave_v3_Palette", PW, PX, alpha=False)
px = []
for x in range(PW):
    c = PAL[x // PX]
    px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = px * PX
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()

MAT = bpy.data.materials.new("Wave_v3_Mat")
MAT.use_nodes = True
_bsdf = MAT.node_tree.nodes.get("Principled BSDF")
_tex = MAT.node_tree.nodes.new("ShaderNodeTexImage")
_tex.image = img
_tex.interpolation = "Closest"
MAT.node_tree.links.new(_tex.outputs["Color"], _bsdf.inputs["Base Color"])
_bsdf.inputs["Roughness"].default_value = 0.5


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


def jitter_col(c, p=0.0):
    r = rnd.random()
    if r < p * 0.5:
        return clampc(c - 1)
    if r < p:
        return clampc(c + 1)
    return c


def loft(mb, rings, colfun, cap_end=None, capcol=None):
    """rings: aneis fechados (mesmo n). colfun(k, zc) -> cor. Tampas: poligono em "C" no plano YZ."""
    n = len(rings[0])
    ids = [[mb.vert(p) for p in r] for r in rings]
    for s in range(len(rings) - 1):
        for k in range(n):
            a, b = ids[s][k], ids[s][(k + 1) % n]
            c, d = ids[s + 1][(k + 1) % n], ids[s + 1][k]
            zc = (rings[s][k][2] + rings[s + 1][(k + 1) % n][2]) * 0.5
            col = jitter_col(colfun(k, zc))  # mesma cor nos 2 triangulos do quad: facetas maiores
            if (s + k) % 2 == 0:
                tris = ((a, b, c), (a, c, d))
            else:
                tris = ((a, b, d), (b, c, d))
            for t in tris:
                mb.tri(*t, col)
    for which in cap_end or ():
        si = 0 if which == "start" else len(rings) - 1
        r = rings[si]
        poly = [Vector((p[1], p[2], 0.0)) for p in r]
        for t in tessellate_polygon([poly]):
            zc = sum(r[i][2] for i in t) / 3.0
            col = capcol(zc, t) if capcol else colfun(t[0], zc)
            mb.tri(ids[si][t[0]], ids[si][t[1]], ids[si][t[2]], jitter_col(col))
    return ids


# ---------------- perfil em "C" (f = frente/tras em Y, z = altura) ----------------
# regioes: B = costas/crista externa, L = labio por dentro, T = tunel, G = chao. ko = indice de controle.
CTRL = [
    (-9.5, 0.0, "B"), (-7.4, 0.8, "B"), (-5.2, 2.2, "B"), (-3.2, 4.4, "B"), (-1.4, 7.2, "B"),
    (0.3, 10.1, "B"), (1.9, 12.4, "B"), (3.6, 13.7, "B"), (5.3, 14.0, "B"), (6.9, 13.4, "B"),
    (8.1, 12.0, "B"), (8.7, 10.3, "B"), (8.4, 8.6, "B"), (7.4, 7.5, "B"),  # 13 = ponta do labio
    (6.6, 8.6, "L"), (6.6, 10.3, "L"), (5.8, 11.6, "L"), (4.5, 12.0, "L"),
    (3.2, 11.3, "T"), (2.4, 9.6, "T"), (2.2, 7.5, "T"), (2.5, 5.4, "T"), (3.3, 3.5, "T"),
    (4.6, 1.9, "T"), (6.4, 0.8, "T"), (8.6, 0.15, "T"),
    (9.6, 0.0, "G"), (0.0, 0.0, "G"),
]


def catmull(p0, p1, p2, p3, t):
    t2, t3 = t * t, t * t * t
    return tuple(0.5 * ((2 * p1[i]) + (-p0[i] + p2[i]) * t + (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t2
                        + (-p0[i] + 3 * p1[i] - 3 * p2[i] + p3[i]) * t3) for i in range(2))


PROFILE = []  # (f, z, reg, ko)
NC = len(CTRL)
for i in range(NC):
    p0, p1, p2, p3 = CTRL[i - 1], CTRL[i], CTRL[(i + 1) % NC], CTRL[(i + 2) % NC]
    PROFILE.append((p1[0], p1[1], p1[2], float(i)))
    # trechos retos no chao ficam sem ponto do meio (economia)
    if p1[2] == "G" and p2[2] in ("G", "B"):
        continue
    f, z = catmull(p0, p1, p2, p3, 0.5)
    PROFILE.append((f, max(0.0, z), p1[2], i + 0.5))
NP = len(PROFILE)
KO = [p[3] for p in PROFILE]
HALF_W = 7.0


def dense_index(ko):
    """indice no perfil denso mais proximo do indice de controle ko (fracionario)."""
    best = min(range(NP), key=lambda j: abs(KO[j] - ko))
    return best


def flare_x(u, z, h):
    """Desloca X para fora: topo das pontas (garra para fora) e base (saia larga)."""
    s = 1.0 if u >= 0 else -1.0
    au = abs(u)
    top = 3.0 * (au ** 4) * max(0.0, (z / h - 0.4) / 0.6) ** 2
    base = 2.0 * (au ** 2) * max(0.0, 1.0 - z / 3.5) ** 2
    return s * (top + base)


def body_point(u, k, jit=True, f_scale=1.0, z_scale=1.0, pivot_f=2.5, own=False):
    """own=True: escala absoluta (laminas laterais), sem a queda de altura das pontas."""
    f, z, reg, ko = PROFILE[k]
    hs = z_scale if own else (1.0 - 0.28 * u * u) * z_scale
    ds = f_scale if own else (1.0 - 0.1 * u * u) * f_scale
    if f < -3.0 and not own:  # cauda mais curta nas pontas (pe arredondado)
        f = -3.0 + (f + 3.0) * (1.0 - 0.4 * u * u)
    ff = pivot_f + (f - pivot_f) * ds
    zz = z * hs
    if reg == "T":  # dobras verticais suaves no tunel
        ff += 0.35 * math.sin(u * math.pi * 5.0 + 0.4) * min(1.0, z / 3.0 + 0.3)
    elif reg == "B" and ko <= 6:  # nervuras verticais suaves nas costas
        ff -= 0.25 * math.sin(u * math.pi * 4.0 + 1.1) * (z / 14.0)
    if 11.5 <= ko <= 14.5:  # ponta do labio ondulada (suave)
        zz += 0.35 * math.sin(u * 9.0 + 0.7)
    x = u * HALF_W + flare_x(u, zz, 14.0 * hs)
    if jit:
        j = 0.05
        x += rnd.uniform(-j, j)
        ff += rnd.uniform(-j, j)
        if reg != "G" and z > 0.3:
            zz += rnd.uniform(-j, j)
    return Vector((x, ff, max(0.0, zz)))


def region_col(k, zc, base_shift=0):
    f, z, reg, ko = PROFILE[k]
    if reg == "G":
        return 3
    if reg == "T":
        c = 1 if 3.0 < zc <= 9.0 else 2
        return clampc(c + base_shift)
    if reg == "L":
        return clampc(2 + base_shift)
    # costas: degrade em faixas pela altura; labio externo perto da ponta quase espuma
    if ko >= 10.5:
        c = 7
    elif zc > 11.0:
        c = 6
    elif zc > 8.0:
        c = 5
    elif zc > 4.0:
        c = 4
    else:
        c = 3
    return clampc(c + base_shift)


mb = MB()

# corpo principal
NS = 22
us = [-1.0 + 2.0 * i / (NS - 1) for i in range(NS)]
rings = [[body_point(u, k) for k in range(NP)] for u in us]
loft(mb, rings, lambda k, zc: region_col(k, zc), cap_end=("start", "end"))


# laminas laterais (camadas curvas vistas de lado): mesmas cores do corpo do meio
def fin_cap_col(zc, t, sh):
    """face lateral da lamina: borda da crista/labio em espuma; resto = degrade por altura das costas do corpo."""
    nf = sum(1 for i in t if 8.0 <= KO[i] <= 15.0)
    if nf == 3:
        return 8
    if nf == 2:
        return 7
    if zc > 11.0:
        c = 6
    elif zc > 8.0:
        c = 5
    elif zc > 4.0:
        c = 4
    else:
        c = 3
    return clampc(c + sh)


FINS = [(0.84, 0.0, 0), (0.71, 1.25, 0), (0.57, 2.5, 0)]
FIN_T = 1.3  # espessura de cada lamina em X
for side in (-1.0, 1.0):
    for sc, off, shift in FINS:
        st = []
        for t, bulge in ((0.0, 0.97), (0.5, 1.0), (1.0, 0.95)):  # borda arredondada
            ring = []
            for k in range(NP):
                p = body_point(side, k, jit=True, f_scale=sc * bulge, z_scale=sc * (0.5 + 0.5 * bulge),
                               pivot_f=5.5, own=True)
                p.x += side * (0.35 + off + t * FIN_T)
                ring.append(p)
            st.append(ring)
        if side < 0:
            st.reverse()
        loft(mb, st, lambda k, zc, sh=shift: region_col(k, zc, sh), cap_end=("start", "end"),
             capcol=lambda zc, t, sh=shift: fin_cap_col(zc, t, sh))


# ---------------- garra curva e grossa (espuma) ----------------
def claw(base, d, length, width, curl, col_lo, col_hi, across, thick=0.45, seg=4):
    """Fita afinando em curva de Bezier: base -> frente (d) -> enrola para 'curl'. Secao em losango."""
    d = d.normalized()
    a = (across - d * across.dot(d)).normalized()
    b = d.cross(a).normalized()
    p0 = base
    p1 = base + d * length * 0.65
    p2 = base + d * length * 0.75 + curl * length * 0.55
    rings_ids = []
    for s in range(seg):
        t = s / seg
        c = p0 * (1 - t) ** 2 + p1 * 2 * (1 - t) * t + p2 * t * t
        tg = ((p1 - p0) * 2 * (1 - t) + (p2 - p1) * 2 * t).normalized()
        aa = (a - tg * a.dot(tg)).normalized()
        bb = tg.cross(aa).normalized()
        w = width * (1.0 - t) ** 0.7
        wt = w * thick
        rings_ids.append([mb.vert(c + aa * w), mb.vert(c + bb * wt), mb.vert(c - aa * w), mb.vert(c - bb * wt)])
    tip = mb.vert(p2)
    r0 = rings_ids[0]
    mb.tri(r0[0], r0[2], r0[1], col_lo)
    mb.tri(r0[0], r0[3], r0[2], col_lo)
    for s in range(seg - 1):
        col = col_lo if s < seg // 2 else col_hi
        ra, rb = rings_ids[s], rings_ids[s + 1]
        for i in range(4):
            j = (i + 1) % 4
            mb.tri(ra[i], ra[j], rb[j], col)
            mb.tri(ra[i], rb[j], rb[i], col)
    rl = rings_ids[-1]
    for i in range(4):
        mb.tri(rl[i], rl[(i + 1) % 4], tip, col_hi)


def prof_frame(u, ko, fin_sc=None):
    """ponto, tangente (costas->ponta) e normal externa no perfil, no indice de controle ko."""
    k0 = dense_index(ko)
    k1 = (k0 + 1) % NP
    if fin_sc is None:
        p0, p1 = body_point(u, k0, jit=False), body_point(u, k1, jit=False)
    else:
        kw = dict(jit=False, f_scale=fin_sc, z_scale=fin_sc, pivot_f=5.5, own=True)
        p0, p1 = body_point(u, k0, **kw), body_point(u, k1, **kw)
        off = {f[0]: f[1] for f in FINS}[fin_sc]
        for q in (p0, p1):
            q.x += u * (0.35 + off + FIN_T * 0.7)
    tan = (p1 - p0).normalized()
    nrm = Vector((0.0, -tan.z, tan.y)).normalized()
    return p0, tan, nrm


XAX = Vector((1, 0, 0))
# garras da crista/labio: grandes, curvas, enrolando para a frente e para baixo junto com o labio
# (ko, meia-largura, comprimento, cor base, cor ponta, quantas)
ROWS = [(8.0, 1.5, 4.0, 6, 9, 6), (9.9, 1.4, 3.4, 7, 9, 6)]
for ri, (ko, w, ln, clo, chi, n) in enumerate(ROWS):
    for i in range(n):
        u = -0.88 + 1.76 * (i + 0.5 * ri + rnd.uniform(0.3, 0.7)) / (n + 0.5 * ri)
        p, tan, nrm = prof_frame(u, ko)
        side_s = 1.0 if u >= 0 else -1.0
        sx = 0.5 * u + rnd.uniform(-0.12, 0.12)
        d = tan * 0.6 + nrm * 0.75 + Vector((sx, 0, 0))  # sai bem da superficie (silhueta em garra)
        # enrola para frente/baixo e para o lado de fora (garra torta, nao "dente")
        curl = -nrm * 0.5 + tan * 0.7 + Vector((side_s * 0.55 + sx * 0.3, 0, 0))
        claw(p - nrm * 0.3, d, ln * rnd.uniform(0.85, 1.15), w * rnd.uniform(0.9, 1.1), curl, clo, chi, XAX)

# garras no topo das laminas laterais: abrem para fora e enrolam para baixo
for side in (-1.0, 1.0):
    out = Vector((side, 0, 0))
    for ko, sc in ((8.5, 0.84), (10.5, 0.71), (12.0, 0.57)):
        p, tan, nrm = prof_frame(side, ko, sc)
        d = nrm * 0.6 + out * 0.8 + tan * 0.2
        claw(p, d, rnd.uniform(2.6, 3.2), 1.1, Vector((0, 0, -1.0)) + out * 0.2, 6, 8, Vector((0, 1, 0)))


# espuma da base: ondinhas deitadas que saem da onda e enrolam para cima
def ripples(points, col_lo, col_hi, lmin, lmax, w):
    for (x, y, out) in points:
        L = rnd.uniform(lmin, lmax)
        ang = rnd.uniform(-0.7, 0.7)  # cada ondinha abre para um lado (sem fileira de dentes)
        side_v = Vector((-out.y, out.x, 0))
        out = (out + side_v * ang).normalized()
        d = out + Vector((0, 0, 0.15))
        curl = Vector((0, 0, 0.6)) - out * 0.2 + side_v * ang * 0.4
        across = Vector((-out.y, out.x, 0))
        claw(Vector((x, y, 0.15)), d, L, w * rnd.uniform(0.85, 1.15), curl, col_lo, col_hi, across, thick=0.5)


EW = HALF_W + 2.2  # meia-largura do pe da onda
front = []
for i in range(11):
    x = -EW + 2 * EW * (i + rnd.uniform(0.35, 0.65)) / 11
    y = 8.6 - 0.02 * x * x
    front.append((x, y, Vector((x * 0.05, 1.0, 0)).normalized()))
ripples(front, 7, 9, 2.0, 2.8, 1.3)
sides = []
for side in (-1.0, 1.0):
    for i in range(4):
        y = 6.0 - 12.0 * (i + rnd.uniform(0.35, 0.65)) / 4
        x = side * (EW - 0.3 + 0.5 * math.cos(y / 8.0))
        sides.append((x, y, Vector((side, 0.1, 0)).normalized()))
# (sem ondinhas nos lados: ficavam como pontinhas na borda de baixo)
back = []
for i in range(7):
    x = -EW * 0.8 + 2 * EW * 0.8 * (i + rnd.uniform(0.35, 0.65)) / 7
    y = -6.2 + 0.035 * x * x
    back.append((x, y, Vector((x * 0.06, -1.0, 0)).normalized()))
# (sem ondinhas atras: ficavam como pontinhas na borda de baixo)

# ---------------- objeto principal ----------------
me = bpy.data.meshes.new("WaveV3")
me.from_pydata(mb.v, [], mb.f)
me.update()
uvl = me.uv_layers.new(name="UVMap")
for poly, ci in zip(me.polygons, mb.c):
    uv = uv_of(ci)
    for li in poly.loop_indices:
        uvl.data[li].uv = uv
me.materials.append(MAT)
body = bpy.data.objects.new("WaveV3", me)
bpy.context.scene.collection.objects.link(body)
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
for f in bm.faces:
    f.smooth = True
lim = math.radians(ANG_SHARP)
for e in bm.edges:
    if len(e.link_faces) != 2 or e.calc_face_angle(0.0) > lim:
        e.smooth = False
bm.to_mesh(me)
bm.free()

# centraliza: origem no centro da base, base em Z=0, altura H_TARGET
xs = [v.co.x for v in me.vertices]
ys = [v.co.y for v in me.vertices]
zs = [v.co.z for v in me.vertices]
cx, cy = (min(xs) + max(xs)) * 0.5, (min(ys) + max(ys)) * 0.5
sc = H_TARGET / (max(zs) - min(zs))
z0 = min(zs)
for v in me.vertices:
    v.co = Vector(((v.co.x - cx) * sc, (v.co.y - cy) * sc, (v.co.z - z0) * sc))
me.update()

bpy.context.view_layer.update()
tris_body = len(me.polygons)
dims = tuple(round(d, 2) for d in body.dimensions)

# ---------------- export GLB ----------------
for o in bpy.context.scene.objects:
    o.select_set(o == body)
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
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("WaveCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 6.5))
    VIEWS = {"lado": Vector((1, 0, 0.16)), "frente": Vector((0, 1, 0.16)), "costas": Vector((0, -1, 0.16)),
             "tres_quartos": Vector((0.7, 0.85, 0.45))}
    SCALES = {"tres_quartos": 40.0}
    for name, dv in VIEWS.items():
        cam_d.ortho_scale = SCALES.get(name, 34.0)
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, "onda_v3_%s.png" % name)
        bpy.ops.render.render(write_still=True)

result = {"tris_total": tris_body, "dims": dims, "glb": GLB, "np": NP}
print(result)
