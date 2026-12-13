# Redemoinho de agua (whirlpool) v1 - ataque do Maelstrom. Low-poly estilizado, visto de cima.
# Forma: funil raso. Disco ~40 studs de diametro, borda em Z~0, centro afundado ~3.6 studs.
#   Origem no centro do disco na altura da borda. Plano XY, cima = +Z (glTF: +Y up).
# Espiral: a grade polar e TORCIDA ao longo de espirais logaritmicas (theta = theta0 - W*ln(r/R)),
#   entao cada "raio" da grade segue um braco e as faixas de cor ficam limpas. N_ARMS bracos iguais
#   -> o disco pode girar em Z no jogo sem parecer errado (so as poucas gotas quebram a simetria).
# Relevo: crista assimetrica em cada braco (sobe rapido, desce devagar), altura cresce para a borda.
# Cor: UV de cada triangulo aponta para um pixel chapado de Whirlpool_v1_Palette.png.
# Uso: blender --background --python build_whirlpool_v1.py   (WHIRL_PREVIEW=0 pula os renders)
import bpy, bmesh, math, os, random
from mathutils import Vector, noise

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Whirlpool_v1_Palette.png")
GLB = os.path.join(DIR, "Whirlpool_v1.glb")
PREV = os.path.join(DIR, "preview")
PREVIEW = os.environ.get("WHIRL_PREVIEW", "1") == "1"

R = 20.0          # raio da borda (studs)
DEPTH = 3.6       # fundo do funil abaixo da borda
N_ARMS = 6
W = 1.15          # enrolamento da espiral (rad por unidade de ln r)
NR = 22           # aneis
NS = 72           # colunas (12 por braco)
R_MIN = 0.7
RIDGE = 0.85      # altura maxima da crista
ANG_SHARP = 50.0

rnd = random.Random(7)

# ---------------- paleta ----------------
PAL = [
    (4, 16, 46),      # 0 fundo do buraco
    (6, 34, 86),      # 1 azul-marinho
    (11, 79, 168),    # 2 azul escuro #0B4FA8
    (19, 108, 196),   # 3 azul medio-escuro
    (26, 134, 216),   # 4 azul medio #1A86D8
    (53, 201, 240),   # 5 ciano #35C9F0
    (140, 226, 248),  # 6 ciano muito claro
    (234, 246, 255),  # 7 espuma #EAF6FF
]
PX = 4
PW = len(PAL) * PX
FOAM = 7


def uv_of(ci):
    return ((ci * PX + PX * 0.5) / PW, 0.5)


def clampc(c):
    return max(0, min(len(PAL) - 1, c))


# ---------------- cena limpa ----------------
if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)

img = bpy.data.images.get("Whirlpool_v1_Palette") or bpy.data.images.new("Whirlpool_v1_Palette", PW, PX, alpha=False)
px = []
for x in range(PW):
    c = PAL[x // PX]
    px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = px * PX
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()

MAT = bpy.data.materials.new("Whirlpool_v1_Mat")
MAT.use_nodes = True
_bsdf = MAT.node_tree.nodes.get("Principled BSDF")
_tex = MAT.node_tree.nodes.new("ShaderNodeTexImage")
_tex.image = img
_tex.interpolation = "Closest"
MAT.node_tree.links.new(_tex.outputs["Color"], _bsdf.inputs["Base Color"])
_bsdf.inputs["Roughness"].default_value = 0.75


# ---------------- construtor ----------------
class MB:
    def __init__(s):
        s.v, s.f, s.c = [], [], []

    def vert(s, p):
        s.v.append((p[0], p[1], p[2]))
        return len(s.v) - 1

    def tri(s, a, b, c, col):
        s.f.append((a, b, c))
        s.c.append(col)


def smooth(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def ridge(q):
    """q em [0,1) dentro de um braco. Pico em q~0.06; frente ingreme (q->1), costas longas."""
    if q > 0.86:
        return smooth(0.86, 1.0, q) * 0.92
    if q < 0.06:
        return 0.92 + 0.08 * q / 0.06
    return (1.0 - smooth(0.06, 0.62, q)) ** 1.4


def bowl(t):
    """altura do funil (t = r/R): fundo -DEPTH, borda 0, quase plano na borda."""
    return -DEPTH * (1.0 - t ** 0.5) ** 1.35


def ring_r(i):
    u = i / (NR - 1)
    return R_MIN + (R - R_MIN) * (u ** 1.25)


def arm_q(j):
    return (j * N_ARMS / NS) % 1.0


def height(t, q):
    amp = RIDGE * smooth(0.12, 0.75, t) * (1.0 - 0.35 * smooth(0.93, 1.0, t))
    return bowl(t) + amp * ridge(q)


def color(t, q, arm, j, tq=None):
    """cor de uma face. Faixas so em espiral (pela coluna q do braco): crista clara -> ciano -> azul
    medio -> azul escuro. As faixas claras afinam para o centro, entao o escuro domina perto do buraco.
    Espuma na crista dos bracos (manchas alongadas por ruido ao longo do braco) e na borda."""
    if t < 0.13:
        return 0
    la = 0.05 + 0.30 * smooth(0.15, 0.9, t)          # braco claro (afina para o centro)
    lm = la + 0.06 + 0.22 * smooth(0.2, 0.9, t)      # azul medio
    lt = lm + 0.06 + 0.12 * smooth(0.3, 0.9, t)      # transicao
    n = noise.noise(Vector((arm * 3.7, t * 5.0, 0.5)))
    if (tq or t) > 0.92 and q < 0.75 and n > -0.35:  # espuma da borda (por quad: sem dentes)
        return FOAM
    if q < la or q > 0.985:
        if t > 0.55 and q < la * 0.5 and n > 0.2 - 1.1 * smooth(0.55, 1.0, t):
            return FOAM
        if t < 0.3:
            return 4
        return 6 if (q < la * 0.35 and t > 0.45) else 5
    if q < lm:
        return 4 if t > 0.22 else 2
    if q < lt:
        return 3 if t > 0.25 else 2
    return 2 if t > 0.24 else 1


mb = MB()
# ----- grade polar torcida -----
grid = []
for i in range(NR):
    r = ring_r(i)
    t = r / R
    twist = -W * math.log(r / R)
    row = []
    for j in range(NS):
        q = arm_q(j)
        th = 2 * math.pi * j / NS + twist
        rr = r
        if i == NR - 1:  # borda recortada: crista empurra para fora, vale recua
            rr = r * (0.965 + 0.05 * ridge(q)) + rnd.uniform(-0.15, 0.15)
        z = height(t, q)
        row.append(mb.vert((rr * math.cos(th), rr * math.sin(th), z)))
    grid.append(row)

for i in range(NR - 1):
    tq = (ring_r(i) + ring_r(i + 1)) * 0.5 / R
    ti = (ring_r(i) * 2 / 3 + ring_r(i + 1) / 3) / R
    to = (ring_r(i) / 3 + ring_r(i + 1) * 2 / 3) / R
    for j in range(NS):
        j2 = (j + 1) % NS
        a, b = grid[i][j], grid[i][j2]
        c, d = grid[i + 1][j2], grid[i + 1][j]
        arm = (j * N_ARMS) // NS
        # cor pelo centro de cada triangulo: degraus da faixa viram diagonais
        mb.tri(a, b, c, color(ti, ((j + 2 / 3) * N_ARMS / NS) % 1.0, arm, j, tq))
        mb.tri(a, c, d, color(to, ((j + 1 / 3) * N_ARMS / NS) % 1.0, arm, j, tq))

# fundo do funil: leque ate um ponto central um pouco mais fundo
ctr = mb.vert((0.0, 0.0, -DEPTH))
for j in range(NS):
    mb.tri(ctr, grid[0][(j + 1) % NS], grid[0][j], 0)

# saia da borda: desce 0.7 stud (lado nao fica fino como papel)
skirt = []
for j in range(NS):
    x, y, z = mb.v[grid[-1][j]]
    k = 1.01
    skirt.append(mb.vert((x * k, y * k, -0.7)))
for j in range(NS):
    j2 = (j + 1) % NS
    q = arm_q(j)
    col = FOAM if (q < 0.3 or q > 0.95) else 4
    mb.tri(grid[-1][j], grid[-1][j2], skirt[j2], col)
    mb.tri(grid[-1][j], skirt[j2], skirt[j], col)


# ----- gotas (poucas): icosfera baixa esticada em gota -----
def drop(center, size, direction):
    phi = (1 + 5 ** 0.5) / 2
    vs = [(-1, phi, 0), (1, phi, 0), (-1, -phi, 0), (1, -phi, 0), (0, -1, phi), (0, 1, phi), (0, -1, -phi),
          (0, 1, -phi), (phi, 0, -1), (phi, 0, 1), (-phi, 0, -1), (-phi, 0, 1)]
    fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2),
          (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11),
          (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    d = direction.normalized()
    ids = []
    for v in vs:
        p = Vector(v).normalized()
        along = p.dot(d)
        s = size * (1.0 + 1.1 * max(0.0, along))  # cauda pontuda para tras
        q = p * size * 0.85 + d * (s - size) * 1.0
        ids.append(mb.vert(center + q))
    for f in fs:
        mb.tri(ids[f[0]], ids[f[1]], ids[f[2]], FOAM)


for k in range(6):
    ang = 2 * math.pi * (k + rnd.uniform(0.15, 0.6)) / 6
    rr = R + rnd.uniform(0.6, 1.8)
    c = Vector((rr * math.cos(ang), rr * math.sin(ang), rnd.uniform(0.3, 0.9)))
    tang = Vector((-math.sin(ang), math.cos(ang), 0.0))  # cauda contra o giro
    drop(c, rnd.uniform(0.32, 0.5), -tang + Vector((0, 0, -0.2)))

# ---------------- objeto ----------------
me = bpy.data.meshes.new("WhirlpoolV1")
me.from_pydata(mb.v, [], mb.f)
me.update()
uvl = me.uv_layers.new(name="UVMap")
for poly, ci in zip(me.polygons, mb.c):
    uv = uv_of(ci)
    for li in poly.loop_indices:
        uvl.data[li].uv = uv
me.materials.append(MAT)
body = bpy.data.objects.new("WhirlpoolV1", me)
bpy.context.scene.collection.objects.link(body)
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
for f in bm.faces:
    f.smooth = True
lim = math.radians(ANG_SHARP)
for e in bm.edges:
    if len(e.link_faces) != 2 or e.calc_face_angle(0.0) > lim:
        e.smooth = False
bm.to_mesh(me)
bm.free()
me.update()
bpy.context.view_layer.update()
tris = len(me.polygons)
dims = tuple(round(d, 2) for d in body.dimensions)
zs = [v.co.z for v in me.vertices]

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
    scene.render.resolution_x, scene.render.resolution_y = 900, 900
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("WhirlWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.86, 0.87, 0.9, 1.0)
    bg.inputs[1].default_value = 1.0
    scene.world = world
    sun_d = bpy.data.lights.new("WhirlSun", "SUN")
    sun_d.energy = 2.0
    sun_d.angle = math.radians(8)
    sun = bpy.data.objects.new("WhirlSun", sun_d)
    sun.rotation_euler = (math.radians(30), math.radians(-15), math.radians(150))
    scene.collection.objects.link(sun)
    cam_d = bpy.data.cameras.new("WhirlCam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("WhirlCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, -1.0))
    VIEWS = {"cima": (Vector((0, -0.001, 1)), 46.0), "tres_quartos": (Vector((0.6, -0.8, 0.75)), 46.0),
             "lado": (Vector((0, -1, 0.06)), 46.0)}
    for name, (dv, sc) in VIEWS.items():
        cam_d.ortho_scale = sc
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, "redemoinho_v1_%s.png" % name)
        bpy.ops.render.render(write_still=True)

print({"tris_total": tris, "dims": dims, "zmin": round(min(zs), 2), "zmax": round(max(zs), 2), "glb": GLB})
