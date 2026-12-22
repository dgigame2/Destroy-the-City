# Onda que QUEBRA (Typhoon 16): sequência de malhas (swell -> parede -> lábio -> tubo -> impacto -> espuma).
# Estudo de vídeos reais (20/12): o lábio se projeta e cai à frente fechando um tubo, um lado quebra antes,
# e depois do impacto sobra um monte de água branca que se espalha e achata.
# Eixos: X = largura, +Y = frente, Z = altura (mesma convenção da v3). Todos os quadros usam a mesma origem.
# Uso: blender --background --python build_wave_break.py  -> Wave_Break.glb, Wave_Break.json, preview/quebra_*.png
# Reusa a paleta Wave_v3_Palette.png (mesma textura já no Roblox).
import bpy, json, math, os, random
from mathutils import Vector, noise
from mathutils.geometry import tessellate_polygon

DIR = os.path.dirname(os.path.abspath(__file__))
FRAMES = 12
HALF_W = 10.0
NS = 34  # fatias na largura
SUB = 3  # subdivisões por trecho do perfil
NCOL = 10  # cores na paleta

# Perfil fechado (f = frente, z = altura), 13 pontos sempre na mesma ordem:
# 0 pé de trás, 1 costas baixas, 2 costas altas, 3 crista, 4 ombro do lábio, 5 ponta do lábio,
# 6 lábio por baixo, 7 teto do tubo, 8 fundo do tubo, 9 face baixa, 10 pé da face, 11 chão à frente, 12 chão no meio
KEYS = [
    # marola
    [(-11, 0), (-7, 1.6), (-3.5, 4.2), (-0.5, 5.8), (1.5, 5.6), (2.8, 4.9), (2.9, 4.6), (2.9, 4.4), (3.2, 3.6), (4.4, 2.0), (6.0, 0.6), (7.5, 0), (0, 0)],
    # parede: face quase vertical
    [(-11, 0), (-7, 2.4), (-3.5, 7.0), (0.2, 12.0), (2.6, 12.4), (4.0, 11.4), (3.6, 10.8), (3.0, 10.2), (2.4, 7.6), (3.0, 3.6), (4.8, 0.9), (7.0, 0), (0, 0)],
    # lábio começa a se projetar
    [(-10.5, 0), (-6, 3.0), (-2.5, 9.0), (1.8, 13.6), (5.6, 13.8), (8.4, 11.6), (7.2, 11.6), (4.8, 11.4), (2.6, 8.0), (3.0, 3.8), (5.0, 1.0), (7.5, 0), (0, 0)],
    # tubo aberto: lábio caindo
    [(-10, 0), (-5.5, 3.2), (-2, 9.0), (3.0, 13.6), (8.4, 12.6), (11.0, 6.8), (9.6, 7.6), (6.8, 10.8), (3.0, 8.4), (3.2, 4.0), (5.4, 1.1), (8.5, 0), (0, 0)],
    # impacto: ponta toca o chão, tubo fechado
    [(-9.5, 0), (-5, 3.0), (-1.5, 8.2), (3.8, 12.0), (10.0, 9.6), (12.6, 0.4), (10.6, 1.6), (7.6, 7.8), (3.8, 7.2), (4.0, 3.6), (6.0, 1.0), (13.5, 0), (0, 0)],
    # colapso: monte de água branca
    [(-9.5, 0), (-5, 2.2), (-0.5, 5.4), (4.5, 8.2), (10.5, 8.6), (15.5, 3.4), (14.6, 1.6), (13.0, 2.2), (11.0, 2.4), (9.0, 1.6), (8.0, 0.8), (16.5, 0), (0, 0)],
    # espuma se espalhando
    [(-10, 0), (-5, 1.0), (0, 2.2), (6, 3.4), (12, 3.8), (18.0, 1.4), (17.2, 0.8), (16, 1.0), (14, 1.0), (12, 0.8), (10, 0.5), (19.0, 0), (0, 0)],
    # lâmina fina
    [(-11, 0), (-6, 0.3), (0, 0.7), (7, 1.1), (14, 1.2), (20.0, 0.5), (19.4, 0.3), (18, 0.35), (16, 0.35), (13, 0.3), (10, 0.2), (21.0, 0), (0, 0)],
]


def catmull(p0, p1, p2, p3, t):
    return 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)


def key_pts(s):
    """perfil interpolado no instante s (0..1) da quebra."""
    x = max(0.0, min(1.0, s)) * (len(KEYS) - 1)
    i = min(int(x), len(KEYS) - 2)
    t = x - i
    out = []
    for k in range(len(KEYS[0])):
        p = [Vector(KEYS[max(0, min(len(KEYS) - 1, i + d))][k]) for d in (-1, 0, 1, 2)]
        v = catmull(*p, t)
        out.append(Vector((v.x, max(0.0, v.y))))
    return out


def dense(pts):
    n, out = len(pts), []
    for i in range(n):
        for j in range(SUB):
            t = j / SUB
            if i >= 10:  # chão reto
                v = pts[i].lerp(pts[(i + 1) % n], t)
            else:
                v = catmull(pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n], t)
            out.append((v.x, max(0.0, v.y), i + t))
    return out


class MB:
    def __init__(s):
        s.v, s.f, s.c = [], [], []

    def vert(s, p):
        s.v.append(p)
        return len(s.v) - 1

    def tri(s, a, b, c, col):
        s.f.append((a, b, c))
        s.c.append(col)


def blob(mb, c, r, col, rnd):
    """bolota de espuma low-poly (icosaedro achatado e torto)."""
    g = (1 + 5 ** 0.5) / 2
    base = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]
    faces = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
             (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    ids = []
    for p in base:
        d = Vector(p).normalized() * r * rnd.uniform(0.7, 1.25)
        ids.append(mb.vert((c[0] + d.x, c[1] + d.y, max(0.0, c[2] + d.z * 0.75))))
    for f in faces:
        mb.tri(ids[f[0]], ids[f[1]], ids[f[2]], col)


def frame_mesh(fi):
    s = fi / (FRAMES - 1)
    rnd = random.Random(7)  # mesma semente em todos os quadros: cores e bolotas não "piscam"
    mb = MB()
    rings = []
    for si in range(NS):
        u = -1 + 2 * si / (NS - 1)
        local = s + 0.09 * u * math.sin(math.pi * s)  # um lado quebra antes do outro
        prof = dense(key_pts(local))
        taper = 1.0 - 0.45 * abs(u) ** 3  # pontas mais baixas
        ring = []
        for f, z, k in prof:
            ripple = 0.25 * math.sin(u * 14 + k * 1.3 + s * 6) * min(1.0, z / 4)
            ring.append((u * HALF_W * (1 + 0.12 * s), f - 2.2 * u * u + ripple, z * taper))
        rings.append(ring)
    prof_k = [p[2] for p in dense(key_pts(s))]
    n = len(prof_k)
    ids = [[mb.vert(p) for p in r] for r in rings]
    white = max(0.0, (s - 0.5) / 0.35)  # quanto o corpo já virou água branca
    for si in range(NS - 1):
        streak = rnd.random()  # fios de espuma verticais na face
        for k in range(n):
            a, b, c, d = ids[si][k], ids[si][(k + 1) % n], ids[si + 1][(k + 1) % n], ids[si + 1][k]
            z = (rings[si][k][2] + rings[si + 1][(k + 1) % n][2]) / 2
            ko = prof_k[k]
            if 3.6 <= ko <= 6.0:
                col = 9 if s > 0.1 else 6  # crista e lábio em espuma
            elif 6.0 < ko < 9.5:
                col = 1 if z > 3 else 2  # dentro do tubo
            else:
                col = 3 + min(3, int(z / 3.4))
                if streak < 0.22 and ko < 4 and z > 2:
                    col = 8
            p = rings[si][k]
            # manchas de espuma grandes e contínuas (ruído), não quadradinhos soltos
            m = noise.noise(Vector((p[0] * 0.22, p[1] * 0.16, p[2] * 0.3))) * 0.9 + 0.5
            if white > 0 and m < white * 0.85:
                col = 9 if m < white - 0.18 else 8
            mb.tri(a, b, c, col)
            mb.tri(a, c, d, col)
    for si, flip in ((0, True), (NS - 1, False)):  # tampas laterais: o perfil em "C" (não fecha o tubo)
        poly = [Vector((p[1], p[2], 0)) for p in rings[si]]
        for t in tessellate_polygon([poly]):
            a, b, c = (ids[si][i] for i in t)
            pa, pb, pc = (poly[i] for i in t)
            ccw = (pb - pa).cross(pc - pa).z > 0
            mb.tri(a, c, b, 4) if ccw == flip else mb.tri(a, b, c, 4)
    # espuma: gotas na ponta do lábio e a explosão no ponto de impacto
    lip = min(1.0, max(0.0, (s - 0.15) / 0.2)) * max(0.0, 1 - max(0.0, s - 0.6) / 0.3)
    boom = math.sin(math.pi * max(0.0, min(1.0, (s - 0.45) / 0.55)))
    for i in range(22):
        u = -0.95 + 1.9 * (i + rnd.random()) / 22
        si = int((u + 1) / 2 * (NS - 1))
        tip = rings[si][5 * SUB]
        rr, jf, jz = rnd.random(), rnd.random(), rnd.random()
        blob(mb, (tip[0], tip[1] + jf, tip[2] - jz), 0.05 + lip * (0.35 + 0.6 * rr), 9, rnd)
        blob(mb, (u * HALF_W, tip[1] + 1.5 * jf + 2 * s, 0.4 + boom * (1 + 5 * jz * jz)), 0.05 + boom * (0.6 + 1.6 * rr), 9 if i % 3 else 8, rnd)
    return mb


if bpy.app.background:
    bpy.ops.wm.read_factory_settings(use_empty=True)
else:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)

img = bpy.data.images.load(os.path.join(DIR, "Wave_v3_Palette.png"))
mat = bpy.data.materials.new("Wave_Break_Mat")
mat.use_nodes = True
tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
tex.image, tex.interpolation = img, "Closest"
mat.node_tree.links.new(tex.outputs["Color"], mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])

scene = bpy.context.scene
objs, info = [], []
for fi in range(FRAMES):
    mb = frame_mesh(fi)
    me = bpy.data.meshes.new("Wave_B%02d" % fi)
    me.from_pydata(mb.v, [], mb.f)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly, ci in zip(me.polygons, mb.c):
        for li in poly.loop_indices:
            uvl.data[li].uv = ((ci + 0.5) / NCOL, 0.5)
    me.materials.append(mat)
    ob = bpy.data.objects.new(me.name, me)
    scene.collection.objects.link(ob)
    objs.append(ob)
    lo = [min(v[i] for v in mb.v) for i in range(3)]
    hi = [max(v[i] for v in mb.v) for i in range(3)]
    c = [(lo[i] + hi[i]) / 2 for i in range(3)]
    # Blender (x, frente, altura) -> local da MeshPart no Studio (-x, altura, frente), como na v3
    info.append({"name": me.name, "center": [round(-c[0], 3), round(c[2], 3), round(c[1], 3)],
                 "size": [round(hi[i] - lo[i], 3) for i in (0, 2, 1)], "tris": len(mb.f)})

with open(os.path.join(DIR, "Wave_Break.json"), "w") as fh:
    json.dump(info, fh, indent=1)
for o in objs:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, "Wave_Break.glb"), export_format="GLB", use_selection=True, export_yup=True)

# prévias: lado e três quartos de cada quadro
for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        scene.render.engine = eng
        break
    except TypeError:
        pass
scene.render.resolution_x, scene.render.resolution_y = 480, 300
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.8, 0.82, 0.86, 1)
scene.world = world
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 2.2
sun.rotation_euler = (math.radians(40), math.radians(-20), math.radians(150))
scene.collection.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
cam.data.type = "ORTHO"
scene.collection.objects.link(cam)
scene.camera = cam
os.makedirs(os.path.join(DIR, "preview"), exist_ok=True)
for name, dv, sc, tgt in (("lado", (1, 0, 0.1), 36.0, (0, 4, 6)), ("tq", (0.75, 0.8, 0.45), 42.0, (0, 4, 4))):
    cam.data.ortho_scale = sc
    cam.location = Vector(tgt) + Vector(dv).normalized() * 90
    cam.rotation_euler = (Vector(tgt) - cam.location).to_track_quat("-Z", "Y").to_euler()
    for i, ob in enumerate(objs):
        for o in objs:
            o.hide_render = o != ob
        scene.render.filepath = os.path.join(DIR, "preview", "quebra_%s_%02d.png" % (name, i))
        bpy.ops.render.render(write_still=True)
print("OK", [i["tris"] for i in info])
