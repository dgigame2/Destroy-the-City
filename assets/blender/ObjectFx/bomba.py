# Bomba que o Plane solta. blender -b --factory-startup -P bomba.py  -> Bomba.blend, Bomba.glb, preview/bomba.png
import bpy, math, os
from mathutils import Vector
H = os.path.dirname(os.path.abspath(__file__)); os.makedirs(H + "/preview", exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
def lin(c): return tuple((v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4) for v in (x / 255 for x in c)) + (1,)
def mat(n, c, r=.45):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(c); b.inputs["Roughness"].default_value = r; return m
NAVY, RED, YEL, WHI, MET = mat("Corpo", (44, 48, 74)), mat("Nariz", (232, 58, 44)), mat("Faixa", (255, 190, 40)), mat("Claro", (240, 242, 248)), mat("Metal", (120, 128, 152))
N = 12
def lathe(prof, mats):
    # prof: (altura z, raio); mats: material de cada anel. Nariz para -Z.
    v, f, mi = [], [], []
    for z, r in prof: v += [(r * math.cos(2 * math.pi * i / N), r * math.sin(2 * math.pi * i / N), z) for i in range(N)]
    for k in range(len(prof) - 1):
        for i in range(N):
            j = (i + 1) % N; f.append((k * N + i, k * N + j, (k + 1) * N + j, (k + 1) * N + i)); mi.append(k)
    f.append(tuple(reversed(range(N)))); mi.append(0)
    f.append(tuple((len(prof) - 1) * N + i for i in range(N))); mi.append(len(prof) - 2)
    me = bpy.data.meshes.new("Bomba"); me.from_pydata(v, [], f)
    uniq = list(dict.fromkeys(mats))
    for m in uniq: me.materials.append(m)
    for p, k in zip(me.polygons, mi): p.material_index = uniq.index(mats[k]); p.use_smooth = True
    o = bpy.data.objects.new("Bomba", me); S.collection.objects.link(o); return o
P = [(-1.12, .10), (-1.06, .24), (-.92, .41), (-.72, .55), (-.40, .64), (-.10, .66), (-.10, .71), (.12, .71), (.12, .66), (.70, .41), (.98, .25), (1.14, .22)]
M = [MET, RED, RED, NAVY, NAVY, YEL, YEL, YEL, NAVY, NAVY, MET]
parts = [lathe(P, M)]
def box(verts, faces, m, name):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.materials.append(m)
    o = bpy.data.objects.new(name, me); S.collection.objects.link(o); parts.append(o); return o
Q = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
for k in range(4):  # aletas em X
    a = math.pi / 4 + k * math.pi / 2; c, s = math.cos(a), math.sin(a); t = .05
    pr = [(.36, .50), (.75, 1.00), (.75, 1.26), (.16, 1.20)]
    box([(c * r - s * d, s * r + c * d, z) for d in (-t, t) for r, z in pr], Q, RED, "Aleta")
# anel da cauda
R, R2, z0, z1 = .78, .69, 1.08, 1.30; v, f = [], []
for i in range(N):
    a = 2 * math.pi * i / N; v += [(R * math.cos(a), R * math.sin(a), z0), (R * math.cos(a), R * math.sin(a), z1), (R2 * math.cos(a), R2 * math.sin(a), z1), (R2 * math.cos(a), R2 * math.sin(a), z0)]
    j = (i + 1) % N
    for e in range(4): f.append((i * 4 + e, j * 4 + e, j * 4 + (e + 1) % 4, i * 4 + (e + 1) % 4))
box(v, f, YEL, "Anel")
for o in parts:
    bpy.context.view_layer.objects.active = o
    for m in list(o.modifiers): bpy.ops.object.modifier_apply({"object": o}, modifier=m.name) if bpy.app.version < (4, 0) else bpy.ops.object.modifier_apply(modifier=m.name)
bpy.ops.object.select_all(action="DESELECT")
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join(); B = parts[0]
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(32))
# uma malha so com paleta de cores: 1 peca e 1 desenho por bomba no jogo
PAL = [(44, 48, 74), (232, 58, 44), (255, 190, 40), (120, 128, 152)]; ORD = [m.name for m in (NAVY, RED, YEL, MET)]
im = bpy.data.images.new("BombaCores", 64, 16)
im.pixels = [v for y in range(16) for x in range(64) for v in [c / 255 for c in PAL[x // 16]] + [1]]
im.filepath_raw = H + "/Bomba_Cores.png"; im.file_format = "PNG"; im.save()
uv = B.data.uv_layers.new(name="UV") if not B.data.uv_layers else B.data.uv_layers[0]
for p in B.data.polygons:
    k = ORD.index(B.data.materials[p.material_index].name)
    for l in p.loop_indices: uv.data[l].uv = ((k + .5) / 4, .5)
one = bpy.data.materials.new("Bomba"); one.use_nodes = True; t = one.node_tree.nodes.new("ShaderNodeTexImage"); t.image = im
one.node_tree.links.new(t.outputs[0], one.node_tree.nodes["Principled BSDF"].inputs["Base Color"]); one.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .45
B.data.materials.clear(); B.data.materials.append(one)
for p in B.data.polygons: p.material_index = 0
print("TRIS", sum(len(p.vertices) - 2 for p in B.data.polygons))
bpy.ops.export_scene.gltf(filepath=H + "/Bomba.glb", use_selection=True, export_apply=True)
# ---- imagem: três poses
W = bpy.data.worlds.new("W"); S.world = W; W.use_nodes = True; W.node_tree.nodes["Background"].inputs[0].default_value = lin((205, 226, 240)); W.node_tree.nodes["Background"].inputs[1].default_value = .9
for x, rot in ((-2.35, (0, math.radians(90), math.radians(-28))), (2.35, (math.radians(-128), math.radians(18), 0))):
    c = B.copy(); S.collection.objects.link(c); c.location = (x, 0, 0); c.rotation_euler = rot
B.rotation_euler = (math.radians(-16), math.radians(24), math.radians(20))
def sun(e, rot, col=(1, 1, 1)):
    l = bpy.data.lights.new("L", "SUN"); l.energy = e; l.angle = .15; l.color = col; o = bpy.data.objects.new("L", l); o.rotation_euler = [math.radians(a) for a in rot]; S.collection.objects.link(o)
sun(2.6, (48, 0, -35), (1, .96, .88)); sun(1.0, (70, 0, 140), (.75, .88, 1))
cam = bpy.data.cameras.new("C"); co = bpy.data.objects.new("C", cam); S.collection.objects.link(co); S.camera = co
co.location = (0, -11, 2.2); co.rotation_euler = (Vector((0, 0, 0)) - co.location).to_track_quat("-Z", "Y").to_euler(); cam.lens = 52
S.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [i.identifier for i in S.render.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
S.view_settings.view_transform = "Standard"; S.render.resolution_x, S.render.resolution_y = 1500, 760
S.render.filepath = H + "/preview/bomba.png"; bpy.ops.wm.save_as_mainfile(filepath=H + "/Bomba.blend"); bpy.ops.render.render(write_still=True)
