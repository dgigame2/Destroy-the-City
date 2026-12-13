# Redemoinho de agua (whirlpool) v3b (= v3 com as faixas brancas internas mais finas) - ataque do Maelstrom. Baseado na v2, mas RASO com BASE PLANA em Z=0:
#   no jogo fica em cima do chao sem enterrar (v2 tinha funil de -3.6 abaixo da borda). A profundidade do
#   funil vem da TEXTURA (centro quase preto) + leve concavidade (centro Z~0.15, cristas ~0.6-0.9 a 80-90%
#   do raio, labio afinando ate Z=0 na borda, sem parede lateral). Nada abaixo de Z=0.
# (historico v2:) Refeito do zero (v1 parecia guarda-chuva).
# Diferencas da v1: TEXTURA PINTADA 1024x1024 (gerada aqui com numpy) em vez de paleta chapada;
#   grade polar NORMAL (nao torcida) e a espiral vem de um campo continuo e assimetrico (mistura de senos
#   de frequencias diferentes + domain-warp por ruido), usado ao mesmo tempo para a cor e para o relevo;
#   contorno da borda recortado de verdade (linguas de espuma onde as cristas chegam na borda + ruido);
#   espuma elevada; casco FECHADO por baixo (lente lisa, sem ponta de cone).
# Eixos: plano XY, +Z cima (glTF +Y up). Origem no centro da BASE (Z=0). Base plana, topo raso.
# UV: planar de cima, u = x/(2*UVR)+0.5, v = y/(2*UVR)+0.5. Cantos da textura: branco (gotas) e azul (baixo).
# Uso: blender --background --python build_whirlpool_v2.py   (WHIRL_PREVIEW=0 pula os renders)
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Vector

DIR = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(DIR, "Whirlpool_v3b_Texture.png")
GLB = os.path.join(DIR, "Whirlpool_v3b.glb")
PREV = os.path.join(DIR, "preview")
PREVIEW = os.environ.get("WHIRL_PREVIEW", "1") == "1"

R0 = 20.0         # raio de referencia (studs)
DEPTH = 3.6
W = 1.25          # enrolamento da espiral
UVR = 22.5        # meia-largura coberta pela textura (studs)
TS = 1024         # textura
NR, NS = 25, 96   # aneis / colunas da tampa de cima
FOAM_ERODE = 0.26  # v3b: afina as faixas brancas internas (0 = igual a v3)
rnd = random.Random(21)


# ---------------- ruido (numpy) ----------------
def _h(ix, iy, iz):
    n = np.sin(ix * 127.1 + iy * 311.7 + iz * 74.7) * 43758.5453
    return n - np.floor(n)


def vnoise3(x, y, z):
    ix, iy, iz = np.floor(x), np.floor(y), np.floor(z)
    fx, fy, fz = x - ix, y - iy, z - iz
    ux, uy, uz = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy), fz * fz * (3 - 2 * fz)

    def lerp(a, b, t):
        return a + (b - a) * t

    x0 = lerp(_h(ix, iy, iz), _h(ix + 1, iy, iz), ux)
    x1 = lerp(_h(ix, iy + 1, iz), _h(ix + 1, iy + 1, iz), ux)
    x2 = lerp(_h(ix, iy, iz + 1), _h(ix + 1, iy, iz + 1), ux)
    x3 = lerp(_h(ix, iy + 1, iz + 1), _h(ix + 1, iy + 1, iz + 1), ux)
    return lerp(lerp(x0, x1, uy), lerp(x2, x3, uy), uz)


def fbm3(x, y, z, octaves=4):
    tot, amp, norm, f = 0.0, 1.0, 0.0, 1.0
    for o in range(octaves):
        tot = tot + amp * vnoise3(x * f + o * 17.3, y * f - o * 9.1, z * f + o * 5.7)
        norm += amp
        amp *= 0.5
        f *= 2.03
    return tot / norm


def sm(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ---------------- campo da espiral (cor + relevo usam o mesmo) ----------------
def spiral(x, y):
    x = np.asarray(x, dtype=np.float64)
    y = np.asarray(y, dtype=np.float64)
    r = np.hypot(x, y)
    t = r / R0
    lr = np.log(np.maximum(r, 0.25) / R0)
    warp = (fbm3(x * 0.085, y * 0.085, 1.3) - 0.5) * 1.8 * sm(0.04, 0.45, t)
    s = np.arctan2(y, x) + W * lr + warp
    # braços: mistura assimetrica (larguras e forcas diferentes, nada de gomos iguais)
    arms = (0.5 * np.sin(4 * s) + 0.32 * np.sin(6 * s + 1.9) + 0.28 * np.sin(3 * s + 0.7)) / 1.1
    w2 = fbm3(x * 0.2, y * 0.2, 4.1)
    rib = np.sin(13 * s + 3.0 * w2)          # fitas finas claras
    rib2 = np.sin(23 * s + 2.0 * w2 + 1.1)   # fitas ainda mais finas
    # ruido de espuma esticado AO LONGO da espiral (rapido atravessando, lento ao longo)
    fn = fbm3(5.5 * np.cos(s), 5.5 * np.sin(s), 2.2 * lr + 10.0)
    return dict(r=r, t=t, lr=lr, s=s, arms=arms, rib=rib, rib2=rib2, fn=fn)


def rim_radius(theta):
    """raio da borda por angulo: base + ruido + linguas de espuma onde as cristas chegam na borda."""
    theta = np.asarray(theta, dtype=np.float64)
    cx, cy = np.cos(theta), np.sin(theta)
    f = spiral(R0 * cx, R0 * cy)
    n = fbm3(2.4 * cx, 2.4 * cy, 7.7) - 0.5
    tongue = sm(0.2, 0.95, f["arms"]) ** 2 * 2.0
    spike = sm(0.6, 0.78, f["fn"]) * 1.0
    return 19.0 + 1.7 * n + tongue + spike


def bowl(t):
    t = np.asarray(t, dtype=np.float64)
    return -DEPTH * (0.5 * np.exp(-(t / 0.14) ** 1.5) + 0.5 * np.exp(-(t / 0.5) ** 2))


def foam_raw(f, rth):
    """>0.66 = espuma. Borda (faixa recortada pelo ruido) ou crista dos braços (manchas compridas)."""
    t = f["t"]
    # v3b: faixas brancas INTERNAS bem mais finas (so o pico da crista do braco), pontas afinando pelo
    #   ruido; perto da borda (t > ~0.85) volta a crista larga da v3 para a espuma da borda ficar igual.
    fnz = np.clip((f["fn"] - 0.5) * 4.0, -1.0, 1.0)
    edge = sm(0.82, 0.95, t)
    rimband = sm(-2.8, -0.6, f["r"] - rth)
    # mesmo campo da v3 ...
    inner = sm(0.0, 0.5, fnz) * sm(0.2, 0.65, f["arms"]) * sm(0.3, 0.5, t) * (1 - sm(0.82, 0.92, t))
    crest = sm(0.15, 0.7, f["arms"]) * sm(0.38, 0.8, t)
    v3 = np.maximum(np.maximum(rimband * 0.8, crest * 1.05), inner * 0.95) + 0.42 * fnz
    # ... mas "erodido" por dentro: subir o limiar afina as faixas dos dois lados e afina as pontas.
    #   Perto da borda (edge) nao erode: espuma da borda igual a v3.
    return v3 - FOAM_ERODE * (1 - sm(0.9, 0.97, t))


def foam_mask(f, rth):
    return sm(0.62, 0.7, foam_raw(f, rth))


def height(x, y, rth):
    f = spiral(x, y)
    t = f["t"]
    amp = 0.55 * sm(0.12, 0.85, t)                     # relevo cresce ate as cristas de fora
    ridge = 0.6 * sm(-0.2, 0.9, f["arms"]) + 0.15 * sm(0.3, 1.0, f["rib"])
    foam = foam_mask(f, rth)
    lump = foam * (0.3 + 0.35 * f["fn"])
    base = 0.15 + 0.2 * sm(0.08, 0.75, t)               # concavidade rasa: centro 0.15
    return base + amp * (ridge + lump)


# ---------------- textura pintada ----------------
RAMP = [(0.0, (2, 8, 26)), (0.1, (5, 22, 62)), (0.2, (8, 44, 112)), (0.36, (11, 79, 168)),
        (0.58, (22, 118, 206)), (0.78, (30, 150, 224)), (0.92, (53, 201, 240)), (1.1, (110, 222, 246))]


def ramp(v):
    v = np.clip(v, 0.0, 1.1)
    out = np.zeros(v.shape + (3,))
    for (a, ca), (b, cb) in zip(RAMP[:-1], RAMP[1:]):
        m = (v >= a) & (v <= b)
        k = ((v - a) / (b - a))[m][:, None]
        out[m] = np.array(ca) * (1 - k) + np.array(cb) * k
    return out / 255.0


def mix(base, col, k):
    return base * (1 - k[..., None]) + np.array(col) / 255.0 * k[..., None]


u = (np.arange(TS) + 0.5) / TS
X, Y = np.meshgrid((u - 0.5) * 2 * UVR, (u - 0.5) * 2 * UVR)  # linha = v (y), coluna = u (x)
F = spiral(X, Y)
TH = np.arctan2(Y, X)
RTH = rim_radius(TH)
T = F["t"]
te = T + 0.1 * F["arms"] * sm(0.12, 0.4, T) - 0.02
col = ramp(te)
# fitas claras finas (afinam e somem para o centro) e fitas escuras entre os braços
ribk = sm(0.55, 0.97, F["rib"]) * sm(0.18, 0.8, T) * (0.35 + 0.65 * sm(-0.4, 0.6, F["arms"]))
col = mix(col, (120, 218, 246), 0.55 * ribk)
rib2k = sm(0.8, 0.99, F["rib2"]) * sm(0.35, 0.9, T) * sm(0.0, 0.7, F["arms"])
col = mix(col, (170, 232, 250), 0.45 * rib2k)
darkk = sm(0.3, 0.9, -F["arms"]) * sm(0.15, 0.5, T) * (1 - sm(0.85, 1.0, T))
col = mix(col, (9, 58, 140), 0.35 * darkk)
# centro: degrade fundo para quase preto
col = mix(col, (1, 5, 18), sm(0.13, 0.0, T) * 0.85)
# espuma: halo ciano claro e branco por cima
FR = foam_raw(F, RTH)
FM = sm(0.62, 0.7, FR)
col = mix(col, (90, 205, 242), 0.7 * sm(0.4, 0.56, FR) * (1 - FM))   # ciano antes da espuma
col = mix(col, (180, 236, 252), 0.8 * sm(0.54, 0.64, FR) * (1 - FM))  # ciano muito claro (orla)
col = mix(col, (234, 246, 255), FM)
# (v3: sem os pontinhos brancos tipo poeira da v2)
# fora do disco: espuma (as bordas dos triangulos da borda pegam branco)
col = mix(col, (40, 165, 228), sm(-0.1, 0.25, F["r"] - RTH) * (1 - FM))
# cantos reservados: branco (gotas) e azul de agua (casco de baixo)
CW = 24
col[:CW, :CW] = np.array((240, 250, 255)) / 255.0
col[:CW, -CW:] = np.array((14, 74, 160)) / 255.0
UV_WHITE = (CW * 0.5 / TS, CW * 0.5 / TS)
UV_UNDER = (1 - CW * 0.5 / TS, CW * 0.5 / TS)

if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
img = bpy.data.images.new("Whirlpool_v3b_Texture", TS, TS, alpha=False)
rgba = np.ones((TS, TS, 4), dtype=np.float32)
rgba[..., :3] = np.clip(col, 0, 1)  # imagem de 8 bits: valores ja em sRGB
img.pixels.foreach_set(rgba.ravel())
img.filepath_raw = TEX
img.file_format = "PNG"
img.save()
img.reload()

MAT = bpy.data.materials.new("Whirlpool_v3b_Mat")
MAT.use_nodes = True
nt = MAT.node_tree
bsdf = nt.nodes.get("Principled BSDF")
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = img
tex.interpolation = "Linear"
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.6


# ---------------- malha ----------------
verts, uvs, faces = [], [], []


def V(p, uv=None):
    verts.append(tuple(float(c) for c in p))
    uvs.append(uv if uv is not None else (p[0] / (2 * UVR) + 0.5, p[1] / (2 * UVR) + 0.5))
    return len(verts) - 1


def quad(a, b, c, d, flip):
    if flip:
        faces.extend([(a, b, c), (a, c, d)])
    else:
        faces.extend([(a, b, d), (b, c, d)])


thetas = np.array([2 * math.pi * j / NS for j in range(NS)])
RIM = rim_radius(thetas)
ts = [0.03 + 0.97 * math.sin(0.5 * math.pi * i / (NR - 1)) ** 1.1 for i in range(NR)]  # densos na borda
top = []
for i, t in enumerate(ts):
    rr = t * R0 + (RIM - R0) * t ** 4  # so os aneis de fora seguem os lobulos da borda
    xs, ys = rr * np.cos(thetas), rr * np.sin(thetas)
    lip = float(sm(1.0, 0.84, t))  # labio: afina ate Z=0 na borda (toca o chao em angulo raso)
    zs = np.maximum(height(xs, ys, RIM) * lip, 0.0)
    if i == NR - 1:
        zs = zs * 0.0
    top.append([V((xs[j], ys[j], zs[j])) for j in range(NS)])
ctr = V((0.0, 0.0, 0.15))
for j in range(NS):
    faces.append((ctr, top[0][j], top[0][(j + 1) % NS]))
for i in range(NR - 1):
    for j in range(NS):
        j2 = (j + 1) % NS
        quad(top[i][j], top[i][j2], top[i + 1][j2], top[i + 1][j], (i + j) % 2 == 0)

# base plana em Z=0 (fecha a malha; os vertices da borda ja estao em Z=0)
rim_ids = top[-1]
bring = [V((verts[rim_ids[j]][0], verts[rim_ids[j]][1], 0.0), UV_UNDER) for j in range(NS)]
bot = V((0.0, 0.0, 0.0), UV_UNDER)
for j in range(NS):
    faces.append((bot, bring[(j + 1) % NS], bring[j]))


# gotas soltas perto da borda (icosfera baixa esticada em gota), branco do canto reservado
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
        q = p * size + d * size * 1.2 * max(0.0, p.dot(d))
        ids.append(V(tuple(center + q), UV_WHITE))
    faces.extend((ids[a], ids[b], ids[c]) for a, b, c in fs)


for k in range(4):
    a = 2 * math.pi * (k + rnd.uniform(0.1, 0.8)) / 4
    rr = float(rim_radius(np.array([a]))[0]) + rnd.uniform(0.7, 2.0)
    c = Vector((rr * math.cos(a), rr * math.sin(a), rnd.uniform(0.35, 0.6)))
    tang = Vector((-math.sin(a), math.cos(a), 0.0))
    drop(c, rnd.uniform(0.22, 0.42), -tang + Vector((0, 0, -0.15)))

XY_SCALE = 1.045  # diametro ~42 studs (so X/Y; UV ja foi calculada, a textura acompanha)
verts = [(x * XY_SCALE, y * XY_SCALE, z) for (x, y, z) in verts]
me = bpy.data.meshes.new("WhirlpoolV3b")
me.from_pydata(verts, [], faces)
me.update()
uvl = me.uv_layers.new(name="UVMap")
for poly in me.polygons:
    for li in poly.loop_indices:
        uvl.data[li].uv = uvs[me.loops[li].vertex_index]
me.materials.append(MAT)
body = bpy.data.objects.new("WhirlpoolV3b", me)
bpy.context.scene.collection.objects.link(body)
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
for fc in bm.faces:
    fc.smooth = True
for e in bm.edges:
    if len(e.link_faces) != 2 or e.calc_face_angle(0.0) > math.radians(60):
        e.smooth = False
bm.to_mesh(me)
bm.free()
me.update()
bpy.context.view_layer.update()
ntris = len(me.polygons)
dims = tuple(round(d, 2) for d in body.dimensions)
zs_all = [v.co.z for v in me.vertices]
rim_z = [verts[i][2] for i in rim_ids]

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
    bg.inputs[0].default_value = (0.8, 0.82, 0.86, 1.0)
    bg.inputs[1].default_value = 0.6
    scene.world = world
    sun_d = bpy.data.lights.new("WhirlSun", "SUN")
    sun_d.energy = 1.9
    sun_d.angle = math.radians(10)
    sun = bpy.data.objects.new("WhirlSun", sun_d)
    sun.rotation_euler = (math.radians(35), math.radians(-12), math.radians(140))
    scene.collection.objects.link(sun)
    cam_d = bpy.data.cameras.new("WhirlCam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("WhirlCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 0.3))
    VIEWS = {"cima": Vector((0, -0.001, 1)), "tres_quartos": Vector((0.6, -0.8, 0.75)), "lado": Vector((0, -1, 0.03))}
    for name, dv in VIEWS.items():
        cam_d.ortho_scale = 49.0 if name != "lado" else 46.0
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, "redemoinho_v3b_%s.png" % name)
        bpy.ops.render.render(write_still=True)

print({"tris_total": ntris, "dims": dims, "zmin": round(min(zs_all), 2), "zmax": round(max(zs_all), 2),
       "rim_z": (round(min(rim_z), 2), round(max(rim_z), 2)), "glb": GLB})
