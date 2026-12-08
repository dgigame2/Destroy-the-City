# Efeito de contato com o chao, so no preview do Blender (nao entra no export do jogo): 3 camadas animadas.
#  1) Dust_Spots / Dust_Patches / Dust_Trail: pegada de poeira irregular (formas translucidas sobrepostas, com buracos)
#  2) Streak_1..3: faixas curtas de vento que aparecem na poeira, varrem o chao e somem enrolando para uma ponta
#  3) Puff_M* / Puff_S*: poeira facetada que sobe girando perto de cada ponta e some
# Rodar DEPOIS de anim.py (e no lugar de wind.py/gusts.py; este script tambem limpa as fitas de vento).
import bpy, bmesh, math, random
from mathutils import Vector

sc = bpy.data.scenes["TwinVortex"]
bpy.context.window.scene = sc
sc.frame_set(1)  # a matriz do Orbit muda com o frame: construir tudo no 1
for o in [o for o in sc.objects if o.name.startswith(("Gust_", "Wind_", "Dust_", "Streak_", "Puff_", "FX_"))]:
    bpy.data.objects.remove(o, do_unlink=True)
for m in [m for m in bpy.data.materials if m.name.startswith("FXMat_")]: bpy.data.materials.remove(m)
orb = sc.objects["Orbit"]
cam = next(o for o in sc.objects if o.name.startswith("Studio_Cam")).matrix_world.translation.copy()
COL = ["2B3640", "4A5663", "7A8793", "7C8892", "A9B4BD", "1E2832", "EAF3F6", "29D3D9", "1C8FA0", "7A5A3C", "2F6B3A", "2F9BFF", "D8F1FF"]
MAIND, MAINM, MAINH, SECD, SECL, CORE, FOAM, TURQ, TURQD, WOOD, LEAF, BOLT, BOLTH = range(len(COL))
OFF = Vector((4.4, 1.0, 0)); C = Vector((2.2, .5, 0))
rnd = random.Random(5)
sm = lambda x: (lambda t: t * t * (3 - 2 * t))(min(max(x, 0), 1))
LOOP = 120
FR = list(range(1, LOOP + 2, 2))

coll = bpy.data.collections.get("GroundFX") or bpy.data.collections.new("GroundFX")
if coll.name not in sc.collection.children: sc.collection.children.link(coll)
base_mat = bpy.data.materials["TwinVortex_Mat"]

def fxmat(name, alpha):
    m = base_mat.copy(); m.name = "FXMat_" + name
    for attr, val in (("surface_render_method", "BLENDED"), ("use_backface_culling", False), ("use_transparency_overlap", True)):
        if hasattr(m, attr):
            try: setattr(m, attr, val)
            except Exception: pass
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Alpha"].default_value = alpha
    return m, bsdf.inputs["Alpha"]

def newobj(name, me, mat, parent, inv=True):
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me); coll.objects.link(o); o.parent = parent
    bpy.context.view_layer.update()
    if inv: o.matrix_parent_inverse = parent.matrix_world.inverted()
    return o

def uvmesh(name, build):
    me = bpy.data.meshes.new(name); bm = bmesh.new(); uv = bm.loops.layers.uv.new("UVMap")
    def face(vs, ci):
        f = bm.faces.new(vs)
        for l in f.loops: l[uv].uv = ((ci + .5) / len(COL), .5)
        return f
    build(bm, face)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = False
    return me

# ---------- 1) pegada de poeira ----------
tips = [Vector((0, 0, 0)), OFF]
holes = [Vector((1.6, 1.9, 0)), Vector((3.1, -1.0, 0)), Vector((-1.7, -1.0, 0)), Vector((5.9, 2.4, 0)), Vector((2.2, .2, 0)), Vector((0.2, -2.6, 0)), Vector((6.0, -.8, 0))]
def blob(center, size, z, col, bm, face, stretch=(1, 1), rot=0):
    n = rnd.randint(7, 10)
    angs = sorted(rnd.uniform(0, math.tau) for _ in range(n))
    cv = bm.verts.new(center + Vector((0, 0, z)))
    vs = []
    for a in angs:
        r = size * rnd.uniform(.55, 1.3)
        x, y = r * math.cos(a) * stretch[0], r * math.sin(a) * stretch[1]
        vs.append(bm.verts.new(center + Vector((x * math.cos(rot) - y * math.sin(rot), x * math.sin(rot) + y * math.cos(rot), z))))
    for i in range(n): face([cv, vs[i], vs[(i + 1) % n]], col)
def ok(p, r):  # fora dos buracos (onde o chao aparece)
    return all((p - h).length > .62 + r * .35 for h in holes)

def spots(bm, face):  # manchas densas: sobrepostas direto sob cada ponta
    for t in tips:
        k = 0
        while k < 12:
            a = rnd.uniform(0, math.tau); d = rnd.uniform(0, 1.8)
            p = t + Vector((math.cos(a) * d, math.sin(a) * d, 0)); r = rnd.uniform(.6, 1.15)
            if (p - holes[4]).length < .5: continue
            blob(p, r, .022 + k * .0015, MAINM, bm, face); k += 1
def patches(bm, face):  # poeira mais rala espalhada pelo espaco sob o par
    k = 0
    while k < 24:
        a = rnd.uniform(0, math.tau); d = math.sqrt(rnd.random())
        p = C + Vector((math.cos(a) * 4.7 * d, math.sin(a) * 2.9 * d, 0))
        p = Vector((p.x, p.y, 0)); r = rnd.uniform(.55, 1.25)
        if not ok(p, r): continue
        blob(p, r, .03 + k * .0012, MAINH, bm, face, (rnd.uniform(1, 1.5), rnd.uniform(.6, 1)), rnd.uniform(0, math.pi)); k += 1
def trail(bm, face):  # rastro mais claro e quebrado ligando as duas pontas
    for i in range(10):
        if i in (3, 7): continue
        u = (i + .5) / 10
        p = tips[0] + (tips[1] - tips[0]) * u + Vector((rnd.uniform(-.35, .35), rnd.uniform(-.45, .45), 0))
        blob(p, rnd.uniform(.28, .5), .045 + i * .001, SECL, bm, face, (1.9, .7), math.atan2(1, 4.4) + rnd.uniform(-.5, .5))

for nm, fn, a in (("Dust_Patches", patches, .55), ("Dust_Spots", spots, .65), ("Dust_Trail", trail, .5)):
    mat, _ = fxmat(nm, a)
    newobj(nm, uvmesh(nm, fn), mat, orb)

# ---------- 2) faixas de vento ----------
def streak(name, tip, a0, sweep, r0, r1, rise, wmax, offset, dur=56):
    def build(bm, face):
        n = 22; pts = []
        for i in range(n + 1):
            u = i / n; a = a0 + sweep * u; r = r0 + (r1 - r0) * u ** 1.15
            pts.append(Vector((r * math.cos(a), r * math.sin(a), .06 + rise * sm((u - .55) / .45) ** 1.6)))
        taper = lambda u: min(sm(u / .2) * sm((1 - u) / .25), 1) ** .6
        rings = []
        for i, p in enumerate(pts):
            u = i / n
            if i in (0, n): rings.append([bm.verts.new(p)]); continue
            T = (pts[i + 1] - pts[i - 1]).normalized()
            toc = (cam - (p + tip)).normalized()
            N = Vector((0, 0, 1)) * .55 + toc * .45
            N = (N - T * N.dot(T)).normalized(); S = T.cross(N).normalized()
            w = wmax * taper(u); th = .045 * (.4 + .6 * taper(u))
            sec = [(-.6, 0), (.6, 0), (1, .35), (.6, 1), (-.6, 1), (-1, .35)]
            rings.append([bm.verts.new(p + S * (x * w / 2) + N * (y * th)) for x, y in sec])
        for i in range(n):
            A, B = rings[i], rings[i + 1]; u = i / n
            if len(A) == 1:
                for k in range(6): face([A[0], B[(k + 1) % 6], B[k]], SECL)
            elif len(B) == 1:
                for k in range(6): face([A[k], A[(k + 1) % 6], B[0]], SECL)
            else:
                for k in range(6): face([A[k], A[(k + 1) % 6], B[(k + 1) % 6], B[k]], BOLTH if (k == 2 and u > .2) else (MAINH if k == 3 else SECL))
    return build

DUST_M = bpy.data.objects.new("FX_DustMain", None); DUST_S = bpy.data.objects.new("FX_DustSec", None)
for e, loc in ((DUST_M, Vector((0, 0, 0))), (DUST_S, OFF)):
    e.empty_display_type = "PLAIN_AXES"; e.location = loc; coll.objects.link(e); e.parent = orb
    bpy.context.view_layer.update(); e.matrix_parent_inverse = orb.matrix_world.inverted()

R = math.radians
SPECS = [  # nome, ponta, empty, a0, sweep (sinal = sentido de giro: + anti-horario no grande, - horario no pequeno), r0, r1, subida, largura, atraso
    ("Streak_1", Vector((0, 0, 0)), DUST_M, R(95), R(95), 3.0, 1.0, .35, .30, 0),
    ("Streak_2", OFF, DUST_S, R(70), R(-85), 2.4, .8, .28, .24, 40),
    ("Streak_3", Vector((0, 0, 0)), DUST_M, R(15), R(100), 3.6, 1.1, .35, .28, 80)]
DUR = 56
for nm, tip, par, a0, sweep, r0, r1, rise, w, off in SPECS:
    mat, alpha = fxmat(nm, 0)
    o = newobj(nm, uvmesh(nm, streak(nm, tip, a0, sweep, r0, r1, rise, w, off)), mat, par, inv=False)
    sgn = 1 if sweep > 0 else -1
    for f in FR:
        ph = ((f - 1) - off) % LOOP
        t = ph / DUR if ph < DUR else 0
        e = sm(t / .2) * (1 - sm((t - .55) / .45)) if 0 < t < 1 else 0
        s = 1 - .45 * sm(t)
        o.rotation_euler = (0, 0, sgn * R(50) * sm(t)); o.scale = (s, s, 1)
        alpha.default_value = .9 * e
        o.keyframe_insert("rotation_euler", index=2, frame=f); o.keyframe_insert("scale", frame=f)
        alpha.keyframe_insert("default_value", frame=f)

# ---------- 3) poeira levantada ----------
def puff_mesh(size, col):
    def build(bm, face):
        g = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=size)
        for v in g["verts"]: v.co *= rnd.uniform(.82, 1.18)
        uv = bm.loops.layers.uv.active
        bm.faces.ensure_lookup_table()
        for f in bm.faces:
            for l in f.loops: l[uv].uv = ((col + .5) / len(COL), .5)
    return build
PL = 52
puffs = [("Puff_M%d" % i, DUST_M, 1, rnd.uniform(.20, .27), 1.6, 1.05 + rnd.uniform(-.2, .25), i * 20 + rnd.randint(0, 8)) for i in range(6)] + \
        [("Puff_S%d" % i, DUST_S, -1, rnd.uniform(.11, .16), .95, .62 + rnd.uniform(-.1, .15), i * 30 + 10 + rnd.randint(0, 8)) for i in range(4)]
for nm, par, sgn, size, zmax, r0, off in puffs:
    mat, alpha = fxmat(nm, 0)
    me = bpy.data.meshes.new(nm); bm = bmesh.new(); bm.loops.layers.uv.new("UVMap")
    puff_mesh(size, SECL if rnd.random() < .5 else MAINH)(bm, None)
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = False
    o = newobj(nm, me, mat, par, inv=False)
    a0 = rnd.uniform(0, math.tau)
    for f in FR:
        ph = ((f - 1) - off) % LOOP
        t = ph / PL if ph < PL else 0
        r = r0 * (1 - .3 * t); a = a0 + sgn * R(260) * t
        o.location = (r * math.cos(a), r * math.sin(a), .06 + zmax * sm(t) ** .8)
        k = .55 + .6 * sm(t / .3); o.scale = (k, k, k)
        alpha.default_value = .85 * sm(t / .12) * (1 - sm((t - .6) / .4)) if 0 < t < 1 else 0
        o.keyframe_insert("location", frame=f); o.keyframe_insert("scale", frame=f)
        alpha.keyframe_insert("default_value", frame=f)
sc.frame_set(1)
