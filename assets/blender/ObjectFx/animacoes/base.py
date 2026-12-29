# Cenário, modelos e efeitos usados pelas animações dos objetos (cenas.py). Tempo em segundos, frente = +X.
import bpy, bmesh, math, os, random
from mathutils import Vector as V, Matrix, Euler
HERE = os.path.dirname(os.path.abspath(__file__)); FX = os.path.join(HERE, ".."); BL = os.path.join(FX, ".."); ROOT = os.path.join(BL, "..", "..")
ART = os.path.join(ROOT, ".work", "model-art", "approved-props"); ORB = os.path.join(ART, "review-r2", "Orbitais_Ativos.blend")
FPS = 30; TINY = .0001
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = FPS; C = S.collection
rnd = random.Random(5); shakes = []; T0 = V((-22, 0, 0))
lin = lambda h: tuple((c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)))
clamp = lambda v, a=0, b=1: max(a, min(b, v))
smooth = lambda u: (lambda u: u * u * (3 - 2 * u))(clamp(u))
fr = lambda t: 1 + t * FPS
def obj(name, data=None, parent=None):
    o = bpy.data.objects.new(name, data); C.objects.link(o); o.parent = parent; return o
def key(o, t, p=None, r=None, s=None, c=None):
    if p is not None: o.location = p; o.keyframe_insert("location", frame=fr(t))
    if r is not None: o.rotation_euler = [math.radians(v) for v in r]; o.keyframe_insert("rotation_euler", frame=fr(t))
    if s is not None: o.scale = (s, s, s) if isinstance(s, (int, float)) else s; o.keyframe_insert("scale", frame=fr(t))
    if c is not None: o.color = c; o.keyframe_insert("color", frame=fr(t))
def curves(o):
    a = o.animation_data and o.animation_data.action
    return a.layers[0].strips[0].channelbags[0].fcurves if a else []
def linear(o):
    for c in curves(o):
        for k in c.keyframe_points: k.interpolation = "LINEAR"
def span(o, t0, t1):  # só aparece entre t0 e t1
    for x in [o] + list(o.children_recursive):  # esconder o vazio não esconde os filhos
        for path in ("hide_render", "hide_viewport"):
            for t, v in ((0, t0 > 0), (t0, False), (t1, True)): setattr(x, path, v); x.keyframe_insert(path, frame=round(fr(t)))
def bake(o, t0, t1, fn, step=1):  # fn(u, t) -> (pos, rot em graus, escala, cor)
    n = max(1, round((t1 - t0) * FPS / step))
    for i in range(n + 1):
        t = t0 + (t1 - t0) * i / n; key(o, t, *fn(i / n, t))
    linear(o); span(o, t0, t1)
def at(o, t):  # posição de mundo já animada, lida direto das curvas (frame_set avaliaria a cena toda)
    p, r, k = list(o.location), list(o.rotation_euler), list(o.scale)
    for c in curves(o): dict(location=p, rotation_euler=r, scale=k).get(c.data_path, [0] * 4)[c.array_index] = c.evaluate(fr(t))
    m = Matrix.LocRotScale(V(p), Euler(r), V(k)); return at(o.parent, t) @ m if o.parent else m

# ---------- materiais ----------
def nodes(name):
    m = bpy.data.materials.new(name); m.use_nodes = True; m.node_tree.nodes.clear(); return m, m.node_tree.nodes.new, m.node_tree.links.new
_m = {}
def paint(c, rough=.75, glow=0):
    c = lin(c) if isinstance(c, str) else tuple(round(v, 4) for v in c[:3]); k = (c, rough, glow)
    if k not in _m:
        m, N, L = nodes("Tinta"); b = N("ShaderNodeBsdfPrincipled"); b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Specular IOR Level"].default_value = .25
        b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = glow; L(b.outputs[0], N("ShaderNodeOutputMaterial").inputs[0]); m.diffuse_color = (*c, 1); _m[k] = m
    return _m[k]
def glow_mat():  # cor e transparência vêm da cor do objeto
    m, N, L = nodes("Brilho"); i = N("ShaderNodeObjectInfo"); e = N("ShaderNodeEmission"); t = N("ShaderNodeBsdfTransparent"); x = N("ShaderNodeMixShader")
    L(i.outputs["Color"], e.inputs[0]); L(i.outputs["Alpha"], x.inputs[0]); L(t.outputs[0], x.inputs[1]); L(e.outputs[0], x.inputs[2]); L(x.outputs[0], N("ShaderNodeOutputMaterial").inputs[0]); m.surface_render_method = "BLENDED"; return m
GLOW = glow_mat()
with bpy.data.libraries.load(os.path.join(FX, "Explosao.blend")) as (a, b): b.materials = ["Fogo"]
FIRE = b.materials[0]
SEQ = bpy.data.images.load(os.path.join(FX, "preview", "explosao", "01.png")); SEQ.source = "SEQUENCE"

# ---------- malhas de efeito ----------
def mesh(name, build, mat, smooth_=False):
    bm = bmesh.new(); build(bm); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for f in me.polygons: f.use_smooth = smooth_
    return me
def blob(seed):
    from mathutils import noise
    def f(bm):
        bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1)
        for v in bm.verts: v.co *= .82 + .42 * noise.noise(v.co * 1.35 + V((seed * 7.3, 0, 0)))
    return f
BALLS = [mesh(f"Bola{i}", blob(i), FIRE, True) for i in range(4)]
puffs = {}
def puff_mesh(c):
    if c not in puffs: puffs[c] = [mesh("Po", blob(i + 9), paint(c, 1, .12), True) for i in range(3)]
    return rnd.choice(puffs[c])
def tube(n, r0, r1):
    def f(bm):
        a = [bm.verts.new((0, math.cos(i * math.tau / n) * r0, math.sin(i * math.tau / n) * r0)) for i in range(n)]; b = [bm.verts.new((1, math.cos(i * math.tau / n) * r1, math.sin(i * math.tau / n) * r1)) for i in range(n)]
        for i in range(n): j = (i + 1) % n; bm.faces.new([a[i], a[j], b[j], b[i]])
    return f
def annulus(w, z=0):
    def f(bm):
        n = 64; a = [bm.verts.new((math.cos(i * math.tau / n), math.sin(i * math.tau / n), z)) for i in range(n)]; b = [bm.verts.new((v.co.x * (1 - w), v.co.y * (1 - w), 0)) for v in a]
        for i in range(n): j = (i + 1) % n; bm.faces.new([a[i], a[j], b[j], b[i]])
    return f
RING = mesh("Anel", annulus(.16, .05), GLOW); WAVE = mesh("Onda", annulus(.28, .22), GLOW); DISC = mesh("Disco", lambda bm: bmesh.ops.create_circle(bm, cap_ends=True, segments=48, radius=1), GLOW)
RAY = mesh("Raio", tube(10, 1, 1), GLOW); DART = mesh("Risco", tube(6, .15, 1), GLOW); SPARK = mesh("Faisca", lambda bm: bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1), GLOW)
with bpy.data.libraries.load(os.path.join(FX, "Destrocos.blend")) as (a, b): b.meshes = [n for n in a.meshes if n in ("DX_Chapa", "DX_Torta", "DX_Viga", "DX_Porca", "DX_Pedra", "DX_Tabua")]
SCRAPS = {m.name: m for m in b.meshes}
def piece(kind, color):
    k = (kind, color)
    if k not in _m: me = SCRAPS[kind].copy(); me.materials.clear(); me.materials.append(paint(color, .55)); _m[k] = me
    return _m[k]
def brick(bm):
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co *= V((1, .55, .24))
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.05, segments=1, affect="EDGES")
def pipe(bm):
    n = 12; rings = []
    for x, r in ((-.5, .3), (.5, .3), (.5, .18), (-.5, .18)): rings.append([bm.verts.new((x, math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r)) for i in range(n)])
    for a, b in zip(rings, rings[1:] + rings[:1]):
        for i in range(n): j = (i + 1) % n; bm.faces.new([a[i], a[j], b[j], b[i]])
SCRAP = [mesh("Tijolo", brick, paint("f07a1c", .5)), mesh("Cano", pipe, paint("9fb0d0", .35)), piece("DX_Porca", "c3cfe6"), mesh("Chapa", brick, paint("8496bd", .4)), piece("DX_Porca", "9fb0d0")]
CAM = obj("Camera", bpy.data.cameras.new("Camera")); S.camera = CAM

# ---------- efeitos ----------
def fade(name, me, t0, t1, fn): o = obj(name, me); o.visible_shadow = False; bake(o, t0, t1, fn); return o
def light(p, t, power, color=(1, .55, .2), dur=.5):
    d = bpy.data.lights.new("Luz", "POINT"); d.color = color; d.shadow_soft_size = 2; o = obj("Luz", d); o.location = p
    for tt, e in ((t - .04, 0), (t + .03, power), (t + dur, 0)): d.energy = e; d.keyframe_insert("energy", frame=fr(tt))
def ring(p, R, t, dur=.6, color="ffffff", a=.85, me=None, up=1.0):
    c = lin(color); fade("Onda", me or WAVE, t, t + dur, lambda u, _: (p, (0, 0, 0), (max(.01, R * (.12 + .88 * (1 - (1 - u) ** 2.6))),) * 2 + (R * .22 * up * (1 - u * .6),), (*c, a * (1 - u) ** 1.3)))
def dust(p, R, t, n=14, size=1.6, color="d9c4a0", up=.25, dur=1.0, full=True):
    for i in range(n):
        a = math.tau * (i + rnd.random() * .7) / n; d = V((math.cos(a), math.sin(a), 0)) * R * rnd.uniform(.75, 1.15); z = rnd.uniform(.3, 1) * up * R; s = size * rnd.uniform(.7, 1.25); w = rnd.uniform(0, 360); L = dur * rnd.uniform(.75, 1.1)
        o = obj("Poeira", puff_mesh(color)); o.visible_shadow = False
        bake(o, t, t + L, lambda u, _: (V(p) + d * (1 - (1 - u) ** 3) + V((0, 0, z * u + s * .3)), (w, w + u * 60, 0), max(TINY, s * min(1, u * 6 + .25) * (1 - u ** 2.2))), 2)
def sparks(p, R, t, n=12, color="ffd84a", size=.16, dur=.45, up=.6):
    c = lin(color)
    for i in range(n):
        d = V((rnd.gauss(0, 1), rnd.gauss(0, 1), abs(rnd.gauss(0, 1)) * up + .15)).normalized() * R * rnd.uniform(.6, 1.2); q = d.to_track_quat("X", "Z").to_euler(); r = [math.degrees(v) for v in q]
        fade("Faisca", DART, t, t + dur, lambda u, _: (V(p) + d * (1 - (1 - u) ** 2.4) * .9, r, (max(.01, R * .28 * (1 - u)), size * (1 - u) + .005, size * (1 - u) + .005), (*c, 1)))
def debris(p, power, t, n=9, colors=("8d97ad", "e2543a", "f0b23a", "6d7690", "b98a5a"), size=1.3, floor=.3, dur=1.5, grav=34):
    names = list(SCRAPS)
    for i in range(n):
        o = obj("Destroco", piece(names[i % 6], rnd.choice(colors))); a = math.tau * (i * .618 + rnd.random() * .2); v = V((math.cos(a), math.sin(a), rnd.uniform(.9, 2.0))).normalized() * power * rnd.uniform(.75, 1.2); toss(o, V(p), v, t, dur * rnd.uniform(.8, 1.15), size * rnd.uniform(.7, 1.3), floor, grav)
def toss(o, p, v, t, dur, size, floor=.3, grav=34, spin=None, delay=0, hold=False, turn=(0, 0, 0)):
    """Queda balística com quique; hold deixa a peça parada no lugar antes de t."""
    spin = spin or [rnd.uniform(-520, 520) for _ in range(3)]; p = V(p); v = V(v); r = V(turn); n = round(dur * FPS); dt = 1 / FPS; w = V(spin); a = t + delay
    if hold: key(o, 0, p, r, size)
    key(o, a, p, r, size)
    for i in range(1, n + 1):
        v.z -= grav * dt; p = p + v * dt; r = r + w * dt
        if p.z < floor and v.z < 0: p.z = floor; v = V((v.x * .55, v.y * .55, -v.z * .34)); w *= .5
        key(o, a + i * dt, p, r, size * (1 if i < n * .75 else max(TINY, (n - i) / (n * .25))))
    linear(o); span(o, 0 if hold else t, a + dur)
def boom(p, size, t, bits=8, shake=1.0, tint=None, flat=True):
    """Explosão pintada do jogo (36 quadros), com clarão, onda, pedaços e poeira."""
    m, N, L = nodes("Explosao"); i = N("ShaderNodeTexImage"); i.image = SEQ; i.extension = "CLIP"; u = i.image_user; f0 = round(fr(t)); u.frame_duration = 5000; u.frame_start = f0; u.use_auto_refresh = True
    for k in range(50): u.frame_offset = min(36, round(1 + 35 * (k / 49) ** 1.12)) - (k + 1); u.keyframe_insert("frame_offset", frame=f0 + k)  # 36 quadros em 1,65 s: o fogo dura mais
    e = N("ShaderNodeEmission"); tr = N("ShaderNodeBsdfTransparent"); x = N("ShaderNodeMixShader"); col = i.outputs[0]
    if tint:
        hs = N("ShaderNodeHueSaturation"); hs.inputs["Hue"].default_value = tint; L(col, hs.inputs["Color"]); col = hs.outputs[0]
    L(col, e.inputs[0]); L(i.outputs[1], x.inputs[0]); L(tr.outputs[0], x.inputs[1]); L(e.outputs[0], x.inputs[2]); L(x.outputs[0], N("ShaderNodeOutputMaterial").inputs[0]); m.surface_render_method = "BLENDED"
    me = bpy.data.meshes.new("Quadro"); me.from_pydata([(-.5, -.5, 0), (.5, -.5, 0), (.5, .5, 0), (-.5, .5, 0)], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new()
    for l, q in zip(uv.data, ((0, 0), (1, 0), (1, 1), (0, 1))): l.uv = q
    me.materials.append(m); o = obj("Explosao", me); o.visible_shadow = False; k = o.constraints.new("COPY_ROTATION"); k.target = CAM; unit = size / 1.75; o.scale = (5.7 * unit * rnd.choice((-1, 1)), 5.7 * unit, 1)
    toward = (V(CAMPOS) - V(p)).normalized(); o.location = V(p) + V((0, 0, 1.2 * unit)) + toward * size * .9; span(o, t, t + 1.65)
    light(V(p) + V((0, -size * .6, size * .8)), t, size * size * 85); g = V((p[0], p[1], .12))
    if flat: ring(g, size * 2.3, t, .55, "fff1c9"); dust(g, size * 1.9, t + .04, 10, size * .3)
    if bits: debris(V(p) + V((0, 0, size * .4)), size * 1.5 + 11, t + .03, bits, size=.55 + size * .11)
    sparks(V(p) + V((0, 0, size * .5)), size * 2.0, t, 9, size=.07 + size * .02)
    if shake: shakes.append((t, shake, .45))
def flame(p, v, t, life, size, heat=1.0, cool=1.0, grow=1.6, rise=0):  # bola de fogo que esfria e vira fumaça
    o = obj("Fogo", rnd.choice(BALLS)); o.visible_shadow = False; w = rnd.uniform(0, 360); p = V(p); v = V(v)
    bake(o, t, t + life, lambda u, _: (p + v * life * (1 - (1 - u) ** 1.7) / 1.7 + V((0, 0, rise * u * u)), (w, w * 2 + u * 90, 0), max(TINY, size * (.45 + (grow - .45) * smooth(u * 1.6)) * (1 - max(0, u - .55) / .45 * .85)), (heat - cool * u, clamp((u - .7) * 1.1), 0, 1)))
def trail(o, t0, t1, n, size, heat=1.0, cool=.95, life=.5, off=(0, 0, 0), spread=.3):
    for i in range(n):
        t = t0 + (t1 - t0) * i / n; m = at(o, t); flame(m @ V(off), V([rnd.gauss(0, 1) for _ in range(3)]) * spread * 4, t, life * rnd.uniform(.8, 1.2), size * rnd.uniform(.8, 1.2), heat, cool, rise=.6)
def smoke(o, t0, t1, n, size, color="f2f2f7", life=.7, off=(0, 0, 0), spread=.8):
    for i in range(n):
        t = t0 + (t1 - t0) * i / n; p = at(o, t) @ V(off); v = V([rnd.gauss(0, 1) for _ in range(3)]) * spread; s = size * rnd.uniform(.75, 1.25); q = obj("Fumaca", puff_mesh(color)); q.visible_shadow = False
        bake(q, t, t + life, lambda u, _: (p + v * u + V((0, 0, .8 * u)), (0, 0, u * 80), max(TINY, s * min(1, .35 + u * 3) * (1 - u ** 2))), 2)
def bolt(a, b, t, dur=.12, w=.16, L=4.6, color="ffd23a"):  # tiro traçante
    a, b = V(a), V(b); d = b - a; r = [math.degrees(v) for v in d.to_track_quat("X", "Z").to_euler()]; n = d.normalized()
    for c, k in ((color, 1), ("ffffff", .5)): fade("Tiro", RAY, t, t + dur, lambda u, _: (a.lerp(b - n * L, u), r, (L, w * k, w * k), (*lin(c), 1)))
def star(p, size, t, dur=.1, color="fff2a8"):
    for i in range(6):
        r = (rnd.uniform(0, 360), rnd.uniform(-80, 80), rnd.uniform(0, 360)); fade("Clarao", DART, t, t + dur, lambda u, _: (p, r, (size * (1 - u * .6), size * .09 * (1 - u), size * .09 * (1 - u)), (*lin(color), 1)))
def spit(p, v, t, dur=1.1, size=.8, n=1, spread=2.5, floor=.35, grav=30):  # Scrap saindo
    for i in range(n): toss(obj("Scrap", SCRAP[(i + rnd.randrange(5)) % 5]), p, V(v) + V([rnd.gauss(0, 1) for _ in range(3)]) * spread, t + rnd.uniform(0, .06), dur, size * rnd.uniform(.8, 1.2), floor, grav)

# ---------- modelos ----------
def bring(objs, size, yaw=0, groups=None, by_height=False):
    """Junta as peças em um boneco: raiz animável, escala com maior lado = size, base no zero do meio."""
    dg = bpy.context.evaluated_depsgraph_get(); ms = [o for o in objs if o.type == "MESH" and not o.hide_render]; data = []
    for o in ms:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.transform(o.matrix_world); data.append((o.name, me))
    pts = [v.co for _, me in data for v in me.vertices]; R = Matrix.Rotation(math.radians(yaw), 4, "Z"); q = [R @ p for p in pts]; lo = V([min(p[i] for p in q) for i in range(3)]); hi = V([max(p[i] for p in q) for i in range(3)])
    k = size / ((hi - lo).z if by_height else max(hi - lo)); M = Matrix.Scale(k, 4) @ Matrix.Translation(-(lo + hi) / 2) @ R; root = obj("Objeto"); root["half"] = (hi - lo).z * k / 2; parts = {"": root}
    for g, (words, pivot, up) in (groups or {}).items(): e = obj(g, None, parts[up]); e["pivot"] = M @ V(pivot); e.location = V(e["pivot"]) - (V(parts[up]["pivot"]) if up else V()); parts[g] = e
    for name, me in data:
        g = next((g for g, (words, _, _) in reversed(list((groups or {}).items())) if any(w in name for w in words)), ""); me.transform(M if not g else Matrix.Translation(-V(parts[g]["pivot"])) @ M); o = obj(name, me, parts[g])
        for i, m in enumerate(me.materials): me.materials[i] = tidy(m)
    for o in objs: bpy.data.objects.remove(o)
    bpy.context.view_layer.update(); return root, parts
def tidy(m):
    if m is None: return paint("cccccc")
    b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
    if b is None: return paint(m.diffuse_color)
    if b.inputs["Base Color"].links: b.inputs["Metallic"].default_value = 0; b.inputs["Roughness"].default_value = .75; return m
    c = b.inputs["Base Color"].default_value; return paint(m.diffuse_color if all(abs(v - .8) < .001 for v in c[:3]) else c)  # Orbitais guardam a cor só no diffuse
def orbital(name, size, yaw=0, groups=None):
    with bpy.data.libraries.load(ORB) as (a, b): b.collections = [name]
    c = b.collections[0]; C.children.link(c); bpy.context.view_layer.update(); objs = list(c.all_objects); C.children.unlink(c); [C.objects.link(o) for o in objs if o.name not in C.objects]; bpy.context.view_layer.update(); return bring(objs, size, yaw, groups)
def gltf(path, size, yaw=0, groups=None, by_height=False):
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); objs = [o for o in bpy.data.objects if o not in old]; [setattr(o, "hide_render", False) for o in objs]; bpy.context.view_layer.update(); return bring(objs, size, yaw, groups, by_height)
def ship(size, yaw=0):
    with bpy.data.libraries.load(os.path.join(ART, "landmarks", "blends", "CargoShip.blend")) as (a, b): b.collections = ["CargoShip"]
    c = b.collections[0]; C.children.link(c); bpy.context.view_layer.update(); objs = list(c.all_objects); C.children.unlink(c); [C.objects.link(o) for o in objs if o.name not in C.objects]; bpy.context.view_layer.update(); return bring(objs, size, yaw)

# ---------- construção que quebra em pedaços ----------
class Building:
    def __init__(self, name, x, y, h, yaw=0, grid=(3, 3, 4)):
        root, _ = gltf(os.path.join(BL, name + ".glb"), h, yaw, None, True); self.p = V((x, y, h / 2)); self.h = h; self.cells = []; bm = bmesh.new(); mats = []
        for o in list(root.children):
            b2 = bmesh.new(); b2.from_mesh(o.data)
            for f in b2.faces:
                m = o.data.materials[f.material_index] if o.data.materials else paint("cccccc")
                if m not in mats: mats.append(m)
                f.material_index = mats.index(m)
            tmp = bpy.data.meshes.new("t"); b2.to_mesh(tmp); b2.free(); bm.from_mesh(tmp); bpy.data.objects.remove(o)
        bpy.data.objects.remove(root); lo = V([min(v.co[i] for v in bm.verts) for i in range(3)]); hi = V([max(v.co[i] for v in bm.verts) for i in range(3)]); self.w = max(hi.x - lo.x, hi.y - lo.y); step = V([(hi[i] - lo[i]) / grid[i] for i in range(3)])
        for ax in range(3):
            for k in range(1, grid[ax]):
                co = V((0, 0, 0)); co[ax] = lo[ax] + step[ax] * k + rnd.uniform(-.12, .12) * step[ax]; no = V((0, 0, 0)); no[ax] = 1; no += V([rnd.uniform(-.12, .12) for _ in range(3)]); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
        box = {}
        for f in bm.faces: c = f.calc_center_median(); box.setdefault(tuple(min(grid[i] - 1, int((c[i] - lo[i]) / step[i])) for i in range(3)), []).append(f)
        self.hold = obj("Predio"); self.hold.location = (x, y, 0)
        for cell, faces in box.items():
            idx = {}; vs = []; fs = []; mi = []
            for f in faces:
                for v in f.verts:
                    if v.index not in idx or vs[idx[v.index]] != v.co: idx.setdefault(v.index, len(vs)); vs.append(v.co.copy()) if idx[v.index] == len(vs) else None
                fs.append([idx[v.index] for v in f.verts]); mi.append(f.material_index)
            mid = sum(vs, V()) / len(vs); me = bpy.data.meshes.new("Pedaco"); me.from_pydata([v - mid for v in vs], [], fs); [me.materials.append(m) for m in mats]
            for p, i in zip(me.polygons, mi): p.material_index = i
            o = obj("Pedaco", me, self.hold); o.location = mid + V((0, 0, h / 2)); self.cells.append((o, o.location.copy()))
        bm.free(); self.broken = False
    def tremble(self, t0, t1, amp=.18):
        n = round((t1 - t0) * FPS)
        for i in range(n + 1): u = i / n; key(self.hold, t0 + (t1 - t0) * u, V((self.p.x, self.p.y, 0)) + V((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0)) * amp * (u + .3) * (i < n))
        linear(self.hold)
    def crumble(self, t, origin=None, power=13, up=.8, wind=(0, 0, 0), late=.012, dur=1.7):
        origin = V(origin) - V((self.p.x, self.p.y, 0)) if origin is not None else V((0, 0, self.h * .3)); self.broken = True
        for o, p in self.cells:
            d = p - origin; d = d.normalized() if d.length > .01 else V((0, 0, 1)); toss(o, p, d * power * rnd.uniform(.6, 1.15) + V((0, 0, power * up * rnd.uniform(.3, 1))) + V(wind), t, dur * rnd.uniform(.75, 1.1), 1, .5, 34, [rnd.uniform(-260, 260) for _ in range(3)], late * p.z * rnd.uniform(0, 1), True)
        dust((self.p.x, self.p.y, .3), self.w * .9, t + .05, 10, self.w * .22, "e6dccb", .5, 1.2)

# ---------- cidade, tornado, câmera, luz ----------
CAMPOS = (-2, -62, 33); LOOK = (5, 0, 8.5)
def slab(name, x, y, z, sx, sy, sz, color): o = obj(name, mesh(name, lambda bm: bmesh.ops.create_cube(bm, size=1), paint(color, .95))); o.location = (x, y, z); o.scale = (sx, sy, sz); return o
def city(cam=None, look=None, buildings=True, lens=34):
    global CAMPOS, LOOK
    CAMPOS = cam or CAMPOS; LOOK = look or LOOK; CAM.data.lens = lens; CAM.location = CAMPOS; CAM.rotation_euler = (V(LOOK) - V(CAMPOS)).to_track_quat("-Z", "Y").to_euler(); CAM.data.clip_end = 900
    slab("Grama", 0, 60, -.5, 500, 400, 1, "58c934"); slab("Quadra", 14, 1, 0, 52, 24, .12, "c9cfdd"); slab("Rua", 0, -17, .02, 500, 9, .1, "6c7286"); slab("Rua2", 0, 20, .02, 500, 9, .1, "6c7286"); slab("Quadra2", 10, 36, 0, 170, 22, .12, "c9cfdd")
    for x in range(-90, 130, 9):
        for y in (-17, 20): slab("Faixa", x, y, .09, 4, .45, .02, "f4f5fa")
    for i, (n, h, x) in enumerate((("Hotel", 17, -62), ("House", 8, -45), ("Office", 16, -31), ("Apartment", 15, -14), ("BigHouse", 9, 2), ("OfficeTower", 27, 17), ("Townhouse", 11, 33), ("Hotel", 18, 47), ("Tower", 30, 64), ("Office", 15, 80))): r, _ = gltf(os.path.join(BL, n + ".glb"), h, 0, None, True); r.location = (x, 37, h / 2)
    for i in range(26): x = -80 + i * 6.7; tree(x + rnd.uniform(-1, 1), 27.5 + rnd.uniform(-.6, .6), rnd.uniform(.8, 1.1))
    for x in (-50, -42, -34, 44, 52, 60): tree(x, rnd.uniform(-6, 8), 1.1)
    w = bpy.data.worlds.new("Ceu"); S.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (*lin("7cc4ff"), 1); w.node_tree.nodes["Background"].inputs[1].default_value = .85
    s = bpy.data.lights.new("Sol", "SUN"); s.energy = 3.6; s.angle = .02; s.color = (1, .95, .86); o = obj("Sol", s); o.rotation_euler = (math.radians(48), math.radians(14), math.radians(-28))
    return [Building("Office", 4, 1, 12, grid=(3, 3, 4)), Building("House", 17, 0, 9, grid=(3, 3, 3)), Building("GlassTower", 30, 1, 19, grid=(3, 3, 6))] if buildings else []
def tree(x, y, k):
    if "tree" not in _m: _m["tree"] = (mesh("Copa", lambda bm: bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1), paint("2fae3a", .9)), mesh("Tronco", tube(8, .35, .28), paint("8a5a34")))
    a = obj("Copa", _m["tree"][0]); a.location = (x, y, 4.2 * k); a.scale = (2.1 * k,) * 3; b = obj("Tronco", _m["tree"][1]); b.location = (x, y, 0); b.rotation_euler = (0, -math.pi / 2, 0); b.scale = (3 * k, 1, 1)
def tornado(at_=T0, h=22, end=6):
    """Tornado roxo do jogador: fitas em anel, cada uma girando no seu ritmo."""
    root = obj("Tornado"); root.location = at_; n = 11
    for i in range(n):
        u = i / (n - 1); r = 1.5 + 6.6 * u ** 1.5; w = h / n * .78; col = ("5a22c8", "7a3cf0", "46189c")[i % 3]
        def f(bm):
            m = 40; rows = []
            for k in range(m + 1):
                a = k / m * math.tau * .93; th = math.sin(math.pi * k / m) ** .5; rows.append([bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, zz + a * .16)) for rr, zz in ((r * 1.0, -w * th * .5), (r * 1.12 + .2, w * th * .5), (r * .98, w * th * .62), (r * .88, -w * th * .4))])
            for p, q in zip(rows, rows[1:]):
                for j in range(4): z = (j + 1) % 4; bm.faces.new([p[j], p[z], q[z], q[j]])
        o = obj("Fita", mesh("Fita", f, paint(col, .6, .15), True), root); o.location = (0, 0, 1 + u * h); o.rotation_euler = (math.radians(rnd.uniform(-7, 7)), math.radians(rnd.uniform(-7, 7)), i * 1.3)
        for t in (0, end): o.rotation_euler.z = i * 1.3 + t * (11 - 6 * u); o.keyframe_insert("rotation_euler", frame=fr(t))
        linear(o)
    for i in range(16):
        o = obj("Pedra", piece("DX_Pedra", "a39a92")); a0 = i * 2.4; R = rnd.uniform(2.5, 4.5); z = rnd.uniform(.4, 1.8); s = rnd.uniform(.7, 1.4)
        for t in [k * .1 for k in range(int(end * 10) + 1)]: a = a0 + t * 6; key(o, t, V(at_) + V((math.cos(a) * R, math.sin(a) * R, z)), (t * 200, t * 130, 0), s)
        linear(o)
    return root
def finish(name, dur, preview=None):
    """Tremida de câmera, configuração, .blend e render."""
    base = V(CAMPOS); n = round(dur * FPS); moves = CAM.get("path")
    for f in range(1, n + 1):
        t = (f - 1) / FPS; a = sum(s * (1 - (t - t0) / d) ** 2 for t0, s, d in shakes if t0 <= t < t0 + d); CAM.location = base + V((math.sin(f * 2.7), math.cos(f * 3.9), math.sin(f * 4.3 + 1))) * min(a, 2.2) * .42; CAM.keyframe_insert("location", frame=f)
    S.frame_start = 1; S.frame_end = n; R = S.render; R.engine = "BLENDER_EEVEE"; S.eevee.taa_render_samples = 12; R.resolution_x, R.resolution_y = 1280, 720; S.view_settings.view_transform = "Standard"; R.use_motion_blur = False
    S.eevee.use_shadows = True; bpy.context.preferences.filepaths.save_version = 0; bpy.ops.file.make_paths_relative() if bpy.data.filepath else None; bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, name + ".blend"), compress=True)
    out = os.path.join(os.environ["SAIDA"], name); os.makedirs(out, exist_ok=True); R.image_settings.file_format = "JPEG"; R.image_settings.quality = 93
    if preview:
        R.resolution_percentage = 38
        for t in preview: S.frame_set(round(fr(t))); R.filepath = os.path.join(out, f"p{round(t * 100):04}.jpg"); bpy.ops.render.render(write_still=True)
    else: R.filepath = os.path.join(out, "f"); bpy.ops.render.render(animation=True)
