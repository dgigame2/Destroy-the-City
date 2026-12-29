# Exporta para o jogo os bonecos usados em animacoes/cenas.py: uma malha por peça móvel, cores numa paleta só.
# Uso: blender -b --factory-startup -P exportar.py -> Bonecos_*.glb, Tubarao.glb, Paleta.png, rigs.json
import sys, os; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "..", "animacoes"))
from base import *
import json; HERE = os.path.dirname(os.path.abspath(__file__))  # base.py tem o seu próprio HERE
MODELS = os.path.join(ART, "review-r2", "roblox-models"); sin, cos, pi = math.sin, math.cos, math.pi; MAXTRI = 6000
G_EXC = {"giro": (("Slew", "counterweight", "Vent", "vent", "Cab "), (3.8, 7.1, 6.9), ""), "lanca": (("main boom", "Boom cylinder", "Pivot cap"), (4.1, 7.4, 7.3), "giro"), "braco": (("Outer dipper", "Stick", "piston"), (5.2, 7.4, 9.5), "lanca"), "pa": (("bucket", "Bucket"), (6.8, 7.4, 8.3), "braco")}
def dragon():
    o, P = gltf(BL + "/BabyDragon.glb", 13, 0, {"asaE": (("WingL",), (0, 0, 0), ""), "asaD": (("WingR",), (0, 0, 0), "")})
    for g in ("asaE", "asaD"):
        e = P[g]; m = e.children[0]; ys = [v.co for v in m.data.vertices]; r = V((sum(v.x for v in ys) / len(ys), min((v.y for v in ys), key=abs), min(v.z for v in ys) + .3)); d = r.copy(); [setattr(v, "co", v.co - d) for v in m.data.vertices]; e.location = e.location + d
    return o, P
MAKE = {
    "Excavator": (14, lambda: orbital("Excavator", 14, 0, G_EXC)), "ATM": (6.5, lambda: orbital("ATM", 6.5)),
    "BankVault": (7.5, lambda: orbital("BankVault", 7.5, 0, {"porta": (("door", "handwheel", "spoke", "boss", "Valve", "Keypad", "Key row", "hinge"), (.3, .8, 8.1), ""), "volante": (("handwheel", "spoke", "boss"), (.6, 2.1, 8.1), "porta")})),
    "Crane": (24, lambda: gltf(BL + "/Crane.glb", 24, -90)), "CargoShip": (27, lambda: ship(27, 90)), "Submarine": (13, lambda: orbital("Submarine", 13, 0, {"helice": (("Propeller",), (-9.35, -5, .8), "")})),
    "Train": (22, lambda: gltf(MODELS + "/DE_Train_Art.glb", 22, -90)), "Skyscraper": (40, lambda: gltf(BL + "/Skyscraper.glb", 40)),
    "Helicopter": (14, lambda: orbital("Helicopter", 14, 0, {"rotor": (("main rotor", "Visible rotor", "Rotor hub"), (.7, 0, 3.1), ""), "cauda": (("Tail rotor",), (-3.35, .5, 2.4), "")})),
    "Jet": (13, lambda: orbital("Jet", 13)), "Rocket": (15, lambda: orbital("Rocket", 15)), "Satellite": (17, lambda: orbital("Satellite", 17)), "Meteor": (13, lambda: gltf(MODELS + "/DE_Meteor_Art.glb", 13)),
    "MiniBlackHole": (11, lambda: gltf(BL + "/MiniBlackHole.glb", 11)), "Cow": (10, lambda: gltf(BL + "/Cow.glb", 10)), "BabyDragon": (13, dragon)}
srgb = lambda c: c * 12.92 if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055
pal = []; pix = {}
def colour(c):
    c = tuple(max(0, min(1, v)) for v in c); best = min(range(len(pal)), key=lambda i: sum((a - b) ** 2 for a, b in zip(pal[i], c)), default=None)
    if best is None or (sum((a - b) ** 2 for a, b in zip(pal[best], c)) > .0006 and len(pal) < 256): pal.append(c); return len(pal) - 1
    return best
def face_colour(me, f):  # em sRGB, da tinta ou da textura
    m = me.materials[f.material_index] if me.materials else None
    b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m and m.node_tree else None
    if b and b.inputs["Base Color"].links:
        n = b.inputs["Base Color"].links[0].from_node; st = [n]; img = None
        while st and not img:
            n = st.pop(); img = getattr(n, "image", None); st += [l.from_node for i in n.inputs for l in i.links]
        if img and me.uv_layers.active:
            if img.name not in pix: pix[img.name] = (img.size[:], img.pixels[:])
            (w, h), px = pix[img.name]; uv = me.uv_layers.active.data; u = sum(uv[l].uv.x for l in f.loop_indices) / f.loop_total; v = sum(uv[l].uv.y for l in f.loop_indices) / f.loop_total; i = (int(v % 1 * h) * w + int(u % 1 * w)) * 4; return px[i:i + 3]
    c = b.inputs["Base Color"].default_value if b else (m.diffuse_color if m else (.8, .8, .8)); return [srgb(v) for v in c[:3]]
def join(name, objs, frame):  # peças de um grupo -> uma malha no espaço do pivô, com a paleta no UV
    vs, fs, cs, sm = [], [], [], []
    for o in objs:
        M = frame.inverted() @ o.matrix_world; b0 = len(vs); vs += [M @ v.co for v in o.data.vertices]
        for f in o.data.polygons: fs.append([b0 + i for i in f.vertices]); cs.append(colour(face_colour(o.data, f))); sm.append(f.use_smooth)
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.polygons.foreach_set("use_smooth", sm); at_ = me.attributes.new("cor", "INT", "FACE"); at_.data.foreach_set("value", cs); o = obj(name, me); n = sum(len(f) - 2 for f in fs)
    if n > MAXTRI: d = o.modifiers.new("d", "DECIMATE"); d.ratio = MAXTRI / n; me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me
    uv = me.uv_layers.new(name="UV"); cor = [a.value for a in me.attributes["cor"].data]
    for f in me.polygons:
        for l in f.loop_indices: uv.data[l].uv = ((cor[f.index] % 16 + .5) / 16, 1 - (cor[f.index] // 16 + .5) / 16)
    me.materials.clear(); me.materials.append(MAT); return o
MAT, N_, L_ = nodes("Paleta"); b_ = N_("ShaderNodeBsdfPrincipled"); L_(b_.outputs[0], N_("ShaderNodeOutputMaterial").inputs[0])
def bounds(me): p = [v.co for v in me.vertices]; lo = V([min(q[i] for q in p) for i in range(3)]); hi = V([max(q[i] for q in p) for i in range(3)]); return (lo + hi) / 2, hi - lo
rb = lambda v: [round(v.x, 3), round(v.z, 3), round(-v.y, 3)]; sz = lambda v: [round(v.x, 3), round(v.z, 3), round(v.y, 3)]
rigs = {}; out = []; tris = {}
def meshes(e, parts): return [c for c in e.children if c.type == "MESH"]
for name, (unit, make) in MAKE.items():
    root, P = make(); bpy.context.view_layer.update()
    if name == "BankVault": d = obj("Dentro", mesh("Dentro", lambda bm: bmesh.ops.create_cube(bm, size=1), paint("ffb52e")), root); d.location = V(P["porta"]["pivot"]) + V((-.32, 2.05, 0)); d.scale = (.1, 3.9, 4.1); bpy.context.view_layer.update()
    if name == "MiniBlackHole":
        for c in root.children:
            if "Sphere" in c.name: c.data.materials[0] = paint("06030d")
    rows = []; names = {v: k for k, v in P.items()}
    for g, e in P.items():
        o = join(f"DX_{name}_{g or 'corpo'}", meshes(e, P), e.matrix_world.copy()); c, s = bounds(o.data); parent = names.get(e.parent)
        rows.append({"Name": g or "corpo", "Parent": (parent or "corpo") if g else None, "Pivot": rb(e.location) if g else [0, 0, 0], "Offset": rb(c), "Size": sz(s)}); out.append(o); tris[o.name] = sum(len(f.vertices) - 2 for f in o.data.polygons)
    rigs[name] = {"Unit": unit, "Half": round(root["half"], 3), "Parts": rows}
    if name == "Crane": pts = [c.matrix_world @ v.co for c in root.children for v in c.data.vertices]; mx = max(p.x for p in pts); hk = [p for p in pts if p.x > mx * .7]; rigs[name]["Tip"] = rb(V((sum(p.x for p in hk) / len(hk), 0, min(p.z for p in hk))))
    for o in list(root.children_recursive) + [root]: bpy.data.objects.remove(o)
# --- peças de efeito
def solo(name, objs, tinted=False):
    bpy.context.view_layer.update(); o = join("DX_" + name, objs, Matrix()); c, s = bounds(o.data); rigs[name] = {"Unit": 1, "Half": 0, "Parts": [{"Name": "corpo", "Pivot": [0, 0, 0], "Offset": rb(c), "Size": sz(s)}]}
    if tinted: rigs[name]["Tinted"] = True
    out.append(o); tris[o.name] = sum(len(f.vertices) - 2 for f in o.data.polygons); [bpy.data.objects.remove(q) for q in objs]
def bit(f, c, x=0, k=1, rot=None, p=None): q = obj("f", mesh("f", f, paint(c))); q.location = p or (x, 0, 0); q.scale.x = k; q.rotation_euler = rot or (0, 0, 0); return q
box = lambda sx, sy, sz_: lambda bm: (bmesh.ops.create_cube(bm, size=1), [setattr(v, "co", V((v.co.x * sx, v.co.y * sy, v.co.z * sz_))) for v in bm.verts])
solo("Torpedo", [bit(tube(12, .75, .75), "f04a35", 0, 3.4), bit(tube(12, .75, .2), "fff3d6", 3.4, 1.1), bit(tube(12, .3, .75), "2b3354", -.4, .4)] + [bit(box(1.1, .12, 2.3), "ffc93a", rot=(i * pi / 2 + pi / 4, 0, 0), p=(.2, 0, 0)) for i in range(2)])
solo("Foguetinho", [bit(tube(10, .42, .42), "f4f5fa", 0, 1.7), bit(tube(10, .42, .05), "f0384a", 1.7, .9), bit(tube(10, .3, .45), "39404f", -.25, .3)] + [bit(box(.7, .08, .9), "f0384a", rot=(i * math.tau / 3, 0, 0), p=(.25, -sin(i * math.tau / 3) * .6, cos(i * math.tau / 3) * .6)) for i in range(3)])
def cont(bm): box(5.4, 2.5, 2.7)(bm); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.14, segments=1, affect="EDGES")
def ribs(bm):  # nervuras: lê como container de longe
    for sy in (-1, 1):
        for i in range(8): r = bmesh.ops.create_cube(bm, size=1)["verts"]; [setattr(v, "co", V((v.co.x * .28 + (i - 3.5) * .62, v.co.y * .12 + sy * 1.28, v.co.z * 2.2))) for v in r]
solo("Carga", [bit(cont, "ffffff"), bit(ribs, "ffffff")], True)
solo("Onda", [bit(annulus(.28, .22), "ffffff")], True)
solo("Alvo", [bit(annulus(.12, .02), "ffffff"), *[bit(box(.34, .09, .02), "ffffff", rot=(0, 0, i * pi / 2), p=(cos(i * pi / 2) * .8, sin(i * pi / 2) * .8, 0)) for i in range(4)]], True)
def cracks(bm):
    r = random.Random(3)
    for i in range(11):
        a = math.tau * (i + r.random() * .5) / 11; q = V((0, 0, 0)); prev = [bm.verts.new((q.x + cos(a + s * pi / 2) * .05, q.y + sin(a + s * pi / 2) * .05, 0)) for s in (-1, 1)]
        for j in range(4):
            q = q + V((cos(a), sin(a), 0)) * .25 * r.uniform(.8, 1.2); w = .045 * (1 - (j + 1) / 4.05); now = [bm.verts.new((q.x + cos(a + s * pi / 2) * w, q.y + sin(a + s * pi / 2) * w, .01)) for s in (-1, 1)]; bm.faces.new([prev[0], prev[1], now[1], now[0]]); prev = now; a += r.uniform(-.6, .6)
def up(bm):  # deitado no chão: normal sempre para cima
    cracks(bm)
o_ = bit(up, "ffffff"); [f.flip() for f in o_.data.polygons if f.normal.z < 0]; solo("Racha", [o_], True)
def arc(r0, r1):
    def f(bm):
        for q in range(3):
            for side in (0, 1):
                pr = None
                for k in range(17):
                    u = k / 16; an = q * math.tau / 3 + u * 1.9; th = (r1 - r0) * .5 * sin(pi * u) ** .7 if 0 < u < 1 else .001; m_ = (r0 + r1) / 2 - u * (r1 - r0) * .5; ro = [bm.verts.new((cos(an) * (m_ + s * th), sin(an) * (m_ + s * th), side * .02)) for s in (-1, 1)]
                    if pr: bm.faces.new([pr[0], pr[1], ro[1], ro[0]])
                    pr = ro
    return f
for i, (a, b) in enumerate(((7, 9.6), (9.8, 11.4), (11.6, 14.5))): solo(f"Disco{i + 1}", [bit(arc(a / 14.5, b / 14.5), "ffffff")], True)
# --- tubarão com ossos: mesma paleta, pesos mantidos
from rig_shark import shark, BONES
root, ar = shark(); bpy.context.view_layer.update(); sk = next(o for o in bpy.data.objects if o.name == "Shark"); me = sk.data; cor = [colour(face_colour(me, f)) for f in me.polygons]
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
uv = me.uv_layers.new(name="UV")
for f in me.polygons:
    for l in f.loop_indices: uv.data[l].uv = ((cor[f.index] % 16 + .5) / 16, 1 - (cor[f.index] // 16 + .5) / 16)
me.materials.clear(); me.materials.append(MAT); sk.name = me.name = "DX_Shark_corpo"; c, s = bounds(me); tris["Shark"] = sum(len(f.vertices) - 2 for f in me.polygons)
rigs["Shark"] = {"Unit": 15, "Half": round(root["half"], 3), "Bones": {n: {"Parent": p, "At": rb(V(at_))} for n, (p, at_) in BONES.items()}, "Parts": [{"Name": "corpo", "Pivot": [0, 0, 0], "Offset": rb(c), "Size": sz(s)}]}
img = bpy.data.images.new("Paleta", 128, 128); px = [0.0] * (128 * 128 * 4)
for y in range(128):
    for x in range(128): i = (15 - y // 8) * 16 + x // 8; c = pal[i] if i < len(pal) else (1, 1, 1); k = (y * 128 + x) * 4; px[k:k + 4] = [*c, 1]
img.pixels = px; img.filepath_raw = os.path.join(HERE, "Paleta.png"); img.file_format = "PNG"; img.save()
t = N_("ShaderNodeTexImage"); t.image = img; L_(t.outputs[0], b_.inputs["Base Color"])
def save(objs, name): bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in objs]; bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, name), use_selection=True, export_format="GLB", export_yup=True, export_animations=False, export_apply=False, export_skins=True)
for o in out: o.location = (0, 0, 0)
half = len(out) // 2; save(out[:half], "Bonecos_1.glb"); save(out[half:], "Bonecos_2.glb"); save([root, ar, sk], "Tubarao.glb")
json.dump(rigs, open(os.path.join(HERE, "rigs.json"), "w"), indent=1); print("PALETA", len(pal)); [print("TRI", k, v) for k, v in tris.items()]; print("TOTAL", sum(tris.values()))
