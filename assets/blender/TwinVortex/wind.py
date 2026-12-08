# Vento do chao: uma varredura larga em volta do par (frente, vista da camera do estudio) + uma curta atras do funil menor.
# Substitui as rajadas de gusts.py. Rodar DEPOIS de twinvortex.py, studio_render.py, anim.py e gusts.py (ou so depois de anim.py).
import bpy, bmesh, math
from mathutils import Vector

sc = bpy.data.scenes["TwinVortex"]
bpy.context.window.scene = sc
sc.frame_set(1)  # a matriz do Orbit muda com o frame: construir tudo no 1
for o in [o for o in sc.objects if o.name.startswith(("Gust_", "Wind_")) or o.name == "GroundSpinSec"]:
    bpy.data.objects.remove(o, do_unlink=True)
for k in (4, 5, 6, 7):  # raios curtos no chao (tracinhos ciano isolados)
    if "Bolt%d" % k in sc.objects: bpy.data.objects.remove(sc.objects["Bolt%d" % k], do_unlink=True)
orb = sc.objects["Orbit"]
cam = next(o for o in sc.objects if o.name.startswith("Studio_Cam")).matrix_world.translation.copy()
COL = ["2B3640", "4A5663", "7A8793", "7C8892", "A9B4BD", "1E2832", "EAF3F6", "29D3D9", "1C8FA0", "7A5A3C", "2F6B3A", "2F9BFF", "D8F1FF"]
MAIND, MAINM, MAINH, SECD, SECL, CORE, FOAM, TURQ, TURQD, WOOD, LEAF, BOLT, BOLTH = range(len(COL))
SEC = [(-.6, 0), (.6, 0), (1, .35), (.6, 1), (-.6, 1), (-.6 - .4, .35)]
sm = lambda x: (lambda t: t * t * (3 - 2 * t))(min(max(x, 0), 1))

def sweep(name, center, a0, a1, r_path, rise, wmax, thmax, hi_range, n=34):
    """Fita ao longo de um caminho polar em volta de `center`. Giro anti-horario (angulos crescentes)."""
    pts, bank = [], []
    for i in range(n + 1):
        u = i / n
        a = a0 + (a1 - a0) * u
        r = r_path(u)
        b = .85 * sm(u / .25) * (1 - sm((u - .78) / .22))  # inclina a face para a camera no trecho da frente
        bank.append(b)
        z = .05 + rise * sm((u - .6) / .4) ** 1.8
        pts.append(Vector((center[0] + r * math.cos(a), center[1] + r * math.sin(a), z)))
    taper = lambda u: min(sm(u / .13) * sm((1 - u) / .13), 1) ** .6
    me = bpy.data.meshes.new(name); bm = bmesh.new(); uv = bm.loops.layers.uv.new("UVMap")
    rings = []
    for i, p in enumerate(pts):
        u = i / n
        if i in (0, n): rings.append([bm.verts.new(p)]); continue
        T = (pts[i + 1] - pts[i - 1]).normalized()
        toc = (cam - p).normalized()
        N = Vector((0, 0, 1)) * (1 - bank[i]) + toc * bank[i]
        N = (N - T * N.dot(T)).normalized()
        S = T.cross(N).normalized()
        w = wmax * taper(u); th = thmax * (.4 + .6 * taper(u))
        c = p + Vector((0, 0, w / 2 * bank[i]))
        rings.append([bm.verts.new(c + S * (x * w / 2) + N * (y * th)) for x, y in SEC])
    def face(vs, ci):
        f = bm.faces.new(vs)
        for l in f.loops: l[uv].uv = ((ci + .5) / len(COL), .5)
    for i in range(n):
        A, B = rings[i], rings[i + 1]; u = i / n
        if len(A) == 1:
            for k in range(6): face([A[0], B[(k + 1) % 6], B[k]], MAINM)
        elif len(B) == 1:
            for k in range(6): face([A[k], A[(k + 1) % 6], B[0]], MAINM)
        else:
            for k in range(6):
                ci = BOLTH if (k == 2 and hi_range[0] < u < hi_range[1]) else (MAIND if k == 0 else MAINM)
                face([A[k], A[(k + 1) % 6], B[(k + 1) % 6], B[k]], ci)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me); bm.free()
    me.materials.append(bpy.data.materials["TwinVortex_Mat"])
    o = bpy.data.objects.new(name, me); sc.collection.objects.link(o)
    o.parent = orb; bpy.context.view_layer.update(); o.matrix_parent_inverse = orb.matrix_world.inverted()
    for p in me.polygons: p.use_smooth = False
    return o

# fita grande: sai na frente do funil menor, contorna por fora o funil grande e entra/sobe para a fita mais baixa dele
def r_main(u):
    body = 5.2 - 1.8 * u
    return body - (body - .85) * sm((u - .5) / .5) ** 1.3
sweep("Wind_Main", (0, 0), math.radians(30), math.radians(160), r_main, .85, .37, .08, (.15, .7))
# fita curta: atras do funil menor, mesma circulacao (anti-horaria), passa atras do corpo e curva para dentro
def r_back(u):
    body = 2.5 - .6 * u
    return body - (body - 1.15) * sm((u - .7) / .3)
sweep("Wind_Back", (4.4, 1.0), math.radians(-105), math.radians(5), r_back, .35, .26, .06, (.2, .7), n=24)
sc.frame_set(1)
