# Buraco negro low-poly da skill Q "Black Hole" (Void Storm).
# Referencia: esfera preta com aro lilas, disco de acrecao roxo em espiral atravessando a esfera, fitas curvas
#   por fora, pedras flutuando (pontinhos brilhando = ParticleEmitter no Roblox, nao malha).
# PECAS SEPARADAS (objetos distintos no GLB, todos com origem em (0,0,0) = centro do buraco):
#   BlackHole_Esfera, BlackHole_Rim, BlackHole_Disco, BlackHole_Fitas, BlackHole_Pedra_01..06
# Eixos Blender: Z = cima, +Y = frente. glTF (+Y up): Blender Z vira Roblox Y; +Y Blender vira -Z Roblox.
#   O disco fica PLANO (no plano XY do Blender = XZ do Roblox); o cliente inclina/gira.
# Cor: UV de cada triangulo aponta para o centro de um bloco chapado de BlackHole_Palette.png (blocos largos,
#   8 px, para o filtro bilinear do Roblox nao misturar vizinhos).
# Uso: blender --background --python build_blackhole.py   (ou exec dentro do Blender aberto)
#   BH_PREVIEW=0 pula os renders.
import bpy, bmesh, math, os, random
from mathutils import Vector

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "BlackHole_Palette.png")
GLB = os.path.join(DIR, "BlackHole.glb")
PREV = os.path.join(DIR, "preview")
PREVIEW = os.environ.get("BH_PREVIEW", "1") == "1"

rnd = random.Random(7)

# ---------------- medidas (1 unidade = 1 stud) ----------------
R_SPHERE = 3.0      # esfera ~6 studs
R_RIM = 3.2         # raio maior do aro (toro)
R_RIM_TUBE = 0.24   # raio do tubo do aro
R_DISC_IN = 3.3     # furo do disco (fica escondido pelo aro)
R_DISC_OUT = 8.0    # raio externo medio do disco (+- lobos)
ARMS = 3            # bracos da espiral

# ---------------- paleta ----------------
PAL = [
    (12, 6, 24),      # 0 esfera preto-roxo
    (28, 12, 54),     # 1 roxo escuro (reserva: variacao da esfera)
    (238, 224, 255),  # 2 rim lilas quase branco
    (192, 164, 255),  # 3 disco interno lilas claro
    (146, 98, 250),   # 4 disco violeta claro
    (118, 56, 222),   # 5 disco roxo
    (76, 42, 176),    # 6 disco externo violeta-azulado escuro
    (150, 104, 255),  # 7 fita clara
    (88, 54, 206),    # 8 fita escura
    (66, 56, 90),     # 9 pedra
    (42, 36, 62),     # 10 pedra escura
]
PX = 8
PW = len(PAL) * PX


def uv_of(ci):
    return ((ci * PX + PX * 0.5) / PW, 0.5)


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

img = bpy.data.images.get("BlackHole_Palette") or bpy.data.images.new("BlackHole_Palette", PW, PX, alpha=False)
px = []
for x in range(PW):
    c = PAL[x // PX]
    px += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = px * PX
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()

MAT = bpy.data.materials.new("BlackHole_Mat")
MAT.use_nodes = True
_bsdf = MAT.node_tree.nodes.get("Principled BSDF")
_tex = MAT.node_tree.nodes.new("ShaderNodeTexImage")
_tex.image = img
_tex.interpolation = "Closest"
MAT.node_tree.links.new(_tex.outputs["Color"], _bsdf.inputs["Base Color"])
_bsdf.inputs["Roughness"].default_value = 0.6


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

    def quad(s, a, b, c, d, col):
        s.tri(a, b, c, col)
        s.tri(a, c, d, col)


def make_obj(name, mb, sharp_deg=180.0, all_flat=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata(mb.v, [], mb.f)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly, ci in zip(me.polygons, mb.c):
        uv = uv_of(ci)
        for li in poly.loop_indices:
            uvl.data[li].uv = uv
    me.materials.append(MAT)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    lim = math.radians(sharp_deg)
    for f in bm.faces:
        f.smooth = not all_flat
    for e in bm.edges:
        if all_flat or len(e.link_faces) != 2 or e.calc_face_angle(0.0) > lim:
            e.smooth = False
    bm.to_mesh(me)
    bm.free()
    return ob


# ================= ESFERA (UV sphere 16x10, lisa) =================
mb = MB()
NU, NV = 16, 10
top = mb.vert((0, 0, R_SPHERE))
bot = mb.vert((0, 0, -R_SPHERE))
ring = []
for j in range(1, NV):
    ph = math.pi * j / NV
    ring.append([mb.vert((R_SPHERE * math.sin(ph) * math.cos(2 * math.pi * i / NU),
                          R_SPHERE * math.sin(ph) * math.sin(2 * math.pi * i / NU),
                          R_SPHERE * math.cos(ph))) for i in range(NU)])
for i in range(NU):
    i2 = (i + 1) % NU
    mb.tri(top, ring[0][i], ring[0][i2], 0)
    mb.tri(bot, ring[-1][i2], ring[-1][i], 0)
    for j in range(len(ring) - 1):
        mb.quad(ring[j][i], ring[j + 1][i], ring[j + 1][i2], ring[j][i2], 0)
o_esfera = make_obj("BlackHole_Esfera", mb)

# ================= RIM (toro fino no plano do disco) =================
# Por que toro e nao casca: sem fresnel no Roblox, uma casca Neon transparente tinge a esfera inteira.
# Visto de cima (camera do jogo) o contorno da esfera e o equador -> toro no plano do disco = aro perfeito.
# De 3/4 e de lado o cliente pode girar SO o Rim para encarar a camera (CFrame.lookAt) e ele vira o aro da silhueta.
mb = MB()
NMA, NMI = 24, 6
rr = []
for i in range(NMA):
    a = 2 * math.pi * i / NMA
    ca, sa = math.cos(a), math.sin(a)
    rr.append([mb.vert(((R_RIM + R_RIM_TUBE * math.cos(2 * math.pi * k / NMI)) * ca,
                        (R_RIM + R_RIM_TUBE * math.cos(2 * math.pi * k / NMI)) * sa,
                        R_RIM_TUBE * 1.25 * math.sin(2 * math.pi * k / NMI))) for k in range(NMI)])
for i in range(NMA):
    i2 = (i + 1) % NMA
    for k in range(NMI):
        k2 = (k + 1) % NMI
        mb.quad(rr[i][k], rr[i2][k], rr[i2][k2], rr[i][k2], 2)
o_rim = make_obj("BlackHole_Rim", mb)


# ================= DISCO (anel com espiral em 3 bracos) =================
def spiral(r, th):
    """-1..1: fase da espiral logaritmica (bracos girando para fora)."""
    return math.sin(ARMS * (th - TWIST * (r - R_DISC_IN) / (R_DISC_OUT - R_DISC_IN)))


def r_out(th):
    # bordas em lobos de espiral (silhueta girando, nao circulo perfeito)
    return R_DISC_OUT + 0.6 * math.sin(ARMS * (th - TWIST) + 1.2)


NA = 40
TWIST = 2.2  # rad: cada coluna de quads gira para fora -> faixas seguem a espiral (sem "escadinha")
TS = [0.0, 0.1, 0.24, 0.42, 0.62, 0.82, 1.0]  # mais aneis perto do centro (faixa clara fina)


def disc_col(t, s):
    c = 3 if t < 0.16 else 4 if t < 0.4 else 5 if t < 0.7 else 6
    if s > 0.45:
        c -= 1
    elif s < -0.45:
        c += 1
    return max(3, min(6, c))


mb = MB()
topg, botg = [], []
for k, t in enumerate(TS):
    rowt, rowb = [], []
    for i in range(NA):
        th = 2 * math.pi * i / NA + TWIST * t
        r = R_DISC_IN + (r_out(th) - R_DISC_IN) * t
        s = spiral(r, th)
        half = 0.42 * (1 - t) ** 1.3 + 0.05  # mais grosso perto da esfera, fino na borda
        wob = 0.22 * s * (1 - 0.5 * t)  # bracos sobem um pouco: relevo nas faixas
        x, y = r * math.cos(th), r * math.sin(th)
        rowt.append(mb.vert((x, y, half + wob)))
        rowb.append(mb.vert((x, y, -half + wob * 0.5)))
    topg.append(rowt)
    botg.append(rowb)
for k in range(len(TS) - 1):
    tm = (TS[k] + TS[k + 1]) * 0.5
    for i in range(NA):
        i2 = (i + 1) % NA
        # cor por coluna (fase do braco) e por anel: faixas espirais limpas
        ph = math.sin(ARMS * 2 * math.pi * (i + 0.5) / NA)
        col = disc_col(tm, ph)
        mb.quad(topg[k][i], topg[k][i2], topg[k + 1][i2], topg[k + 1][i], col)
        mb.quad(botg[k][i], botg[k + 1][i], botg[k + 1][i2], botg[k][i2], min(6, col + 1))
for i in range(NA):
    i2 = (i + 1) % NA
    mb.quad(topg[0][i], botg[0][i], botg[0][i2], topg[0][i2], 3)    # parede do furo
    mb.quad(topg[-1][i], topg[-1][i2], botg[-1][i2], botg[-1][i], 6)  # borda externa
o_disco = make_obj("BlackHole_Disco", mb, sharp_deg=50.0)


# ================= FITAS (laminas em crescente, girando por fora) =================
def blade(mb, th0, sweep, r0, r1, z0, z1, wmax, thick, seg=10):
    """Lamina chata em arco espiral: afina nas duas pontas (mais na ponta final). Secao em losango."""
    rings = []
    for s in range(seg + 1):
        t = s / seg
        th = th0 + sweep * t
        r = r0 + (r1 - r0) * t
        z = z0 + (z1 - z0) * t
        w = wmax * math.sin(math.pi * (t ** 0.75)) + 0.02
        h = thick * (w / wmax) + 0.02
        c = Vector((r * math.cos(th), r * math.sin(th), z))
        out = Vector((math.cos(th), math.sin(th), 0.0))
        rings.append([mb.vert(c + out * w), mb.vert(c + Vector((0, 0, h))),
                      mb.vert(c - out * w * 0.6), mb.vert(c - Vector((0, 0, h)))])
    for s in range(seg):
        a, b = rings[s], rings[s + 1]
        for q in range(4):
            q2 = (q + 1) % 4
            col = 7 if q in (0, 1) else 8  # cima/fora claro, baixo/dentro escuro
            mb.quad(a[q], b[q], b[q2], a[q2], col)
    for r_, flip in ((rings[0], False), (rings[-1], True)):
        if flip:
            mb.quad(r_[0], r_[1], r_[2], r_[3], 8)
        else:
            mb.quad(r_[3], r_[2], r_[1], r_[0], 8)


mb = MB()
# (angulo inicial, varredura, r0, r1, z0, z1, largura, espessura)
BLADES = [
    (0.25, 1.35, 8.2, 9.9, 0.3, 0.9, 0.75, 0.16),
    (1.55, 1.05, 8.6, 10.0, -0.2, 0.5, 0.55, 0.14),
    (2.55, 1.30, 8.0, 9.8, 0.6, 1.3, 0.70, 0.16),
    (3.85, 1.15, 8.4, 10.0, -0.4, 0.2, 0.60, 0.14),
    (4.95, 1.25, 8.1, 9.7, 0.2, -0.5, 0.72, 0.16),
]
for b in BLADES:
    blade(mb, *b)
o_fitas = make_obj("BlackHole_Fitas", mb, sharp_deg=85.0)

# ================= PEDRAS (6 objetos, origem no centro do buraco) =================
# Objetos separados: o cliente orbita cada uma com velocidade/altura propria girando o pivo (0,0,0).
pedras = []
for n in range(6):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=0, radius=1.0)
    ang = 2 * math.pi * n / 6 + rnd.uniform(-0.3, 0.3)
    rad = rnd.uniform(9.0, 10.6)
    z = rnd.uniform(-1.4, 2.0)
    sz = rnd.uniform(0.45, 0.75)
    sx, sy, sz2 = rnd.uniform(0.8, 1.3), rnd.uniform(0.8, 1.2), rnd.uniform(0.55, 0.8)
    rot = Vector((rnd.uniform(0, 6.3), rnd.uniform(0, 6.3), rnd.uniform(0, 6.3)))
    from mathutils import Euler
    rm = Euler(rot).to_matrix()
    m2 = MB()
    vid = {}
    for v in bm.verts:
        p = Vector((v.co.x * sx, v.co.y * sy, v.co.z * sz2)) * sz
        p += Vector((rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08)))
        p = rm @ p + Vector((rad * math.cos(ang), rad * math.sin(ang), z))
        vid[v.index] = m2.vert(p)
    for f in bm.faces:
        ids = [vid[v.index] for v in f.verts]
        m2.tri(ids[0], ids[1], ids[2], 9 if f.normal.z + rnd.uniform(-0.6, 0.6) > 0 else 10)
    bm.free()
    pedras.append(make_obj("BlackHole_Pedra_%02d" % (n + 1), m2, all_flat=True))

parts = [o_esfera, o_rim, o_disco, o_fitas] + pedras
bpy.context.view_layer.update()
tris = {o.name: len(o.data.polygons) for o in parts}
total = sum(tris.values())
xs = [(o.matrix_world @ v.co) for o in parts for v in o.data.vertices]
width = max(p.x for p in xs) - min(p.x for p in xs)
depth = max(p.y for p in xs) - min(p.y for p in xs)
height = max(p.z for p in xs) - min(p.z for p in xs)

# ---------------- export GLB ----------------
for o in bpy.context.scene.objects:
    o.select_set(o in parts)
bpy.context.view_layer.objects.active = o_esfera
bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_yup=True,
                          export_apply=True)

# ---------------- previas (so visual: emissao simula o Neon; o GLB ja saiu sem isso) ----------------
scene = bpy.context.scene
if PREVIEW:
    os.makedirs(PREV, exist_ok=True)
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    scene.render.resolution_x, scene.render.resolution_y = 1100, 760
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = False

    def prev_mat(name, emit, alpha=1.0):
        m = MAT.copy()
        m.name = name
        nt = m.node_tree
        b = nt.nodes.get("Principled BSDF")
        tx = [n for n in nt.nodes if n.type == "TEX_IMAGE"][0]
        nt.links.new(tx.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emit
        if emit == 0.0:
            b.inputs["Specular IOR Level"].default_value = 0.1
            b.inputs["Roughness"].default_value = 0.9
        if alpha < 1.0:
            b.inputs["Alpha"].default_value = alpha
            m.use_backface_culling = True  # sem isso o EEVEE mostra as faces de tras em listras
            try:
                m.surface_render_method = "BLENDED"
            except AttributeError:
                m.blend_method = "BLEND"
        return m

    EMIT = {"BlackHole_Esfera": (0.0, 1.0), "BlackHole_Rim": (5.0, 1.0), "BlackHole_Disco": (1.1, 0.88),
            "BlackHole_Fitas": (1.3, 0.85)}
    for o in parts:
        e, a = EMIT.get(o.name, (0.0, 1.0))
        o.data.materials[0] = prev_mat("Prev_" + o.name, e, a)

    world = bpy.data.worlds.get("BHWorld") or bpy.data.worlds.new("BHWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.035, 0.038, 0.07, 1.0)
    bg.inputs[1].default_value = 1.0
    scene.world = world
    sun_d = bpy.data.lights.new("BHSun", "SUN")
    sun_d.energy = 1.4
    sun_d.color = (0.75, 0.7, 1.0)
    sun_d.use_shadow = False
    sun = bpy.data.objects.new("BHSun", sun_d)
    sun.rotation_euler = (math.radians(35), math.radians(-15), math.radians(140))
    scene.collection.objects.link(sun)
    pl_d = bpy.data.lights.new("BHGlow", "POINT")
    pl_d.energy = 2500
    pl_d.color = (0.6, 0.35, 1.0)
    pl = bpy.data.objects.new("BHGlow", pl_d)
    pl.location = (0, 0, 0.0)  # dentro da esfera: ilumina o disco, nao a esfera
    pl_d.use_shadow = False
    scene.collection.objects.link(pl)
    gme = bpy.data.meshes.new("BHFloor")
    gme.from_pydata([(-200, -200, -5), (200, -200, -5), (200, 200, -5), (-200, 200, -5)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("BHFloorMat")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0.055, 0.1, 1)
    gm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    gme.materials.append(gm)
    floor = bpy.data.objects.new("BHFloor", gme)
    scene.collection.objects.link(floor)

    # bloom pelo compositor (API do Blender 5: node group de compositor); se falhar, segue sem bloom
    try:
        ng = bpy.data.node_groups.new("BH_Comp", "CompositorNodeTree")
        ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        rl = ng.nodes.new("CompositorNodeRLayers")
        gl = ng.nodes.new("CompositorNodeGlare")
        out = ng.nodes.new("NodeGroupOutput")
        try:
            gl.inputs["Type"].default_value = "Bloom"
        except Exception:
            gl.glare_type = "BLOOM"
        for nm, val in (("Threshold", 0.6), ("Size", 0.6), ("Strength", 0.8)):
            if nm in gl.inputs:
                gl.inputs[nm].default_value = val
        ng.links.new(rl.outputs["Image"], gl.inputs["Image"])
        ng.links.new(gl.outputs["Image"], out.inputs[0])
        scene.compositing_node_group = ng
        scene.render.use_compositing = True
    except Exception as ex:
        print("sem bloom:", ex)

    cam_d = bpy.data.cameras.new("BHCam")
    cam_d.type = "ORTHO"
    cam_d.clip_end = 400.0
    cam = bpy.data.objects.new("BHCam", cam_d)
    scene.collection.objects.link(cam)
    scene.camera = cam
    target = Vector((0, 0, 0.3))
    VIEWS = {"frente": Vector((0, 1, 0.32)), "lado": Vector((1, 0, 0.32)),
             "tres_quartos": Vector((0.75, 0.9, 0.75)), "cima": Vector((0.0, 0.02, 1.0))}
    for name, dv in VIEWS.items():
        cam_d.ortho_scale = 25.0 if name != "cima" else 31.0
        cam.location = target + dv.normalized() * 80
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(PREV, "buraco_negro_%s.png" % name)
        bpy.ops.render.render(write_still=True)

result = {"tris": tris, "tris_total": total, "largura": round(width, 2), "profundidade": round(depth, 2),
          "altura": round(height, 2), "glb": GLB}
print("RESULT", result)
