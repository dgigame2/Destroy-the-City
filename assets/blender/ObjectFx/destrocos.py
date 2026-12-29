# Destroços dos Objetos: 6 malhas (chapa curva, chapa torta, viga, porca, pedra, tábua) e a física da explosão assada.
# Saídas: Destrocos.glb (malhas), Destrocos.blend e destrocos.json (posição e giro de cada pedaço a 30 qps, raio da explosão = 1).
# Uso: blender -b --factory-startup -P destrocos.py
import bpy, bmesh, json, os, math, random
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__)); rnd = random.Random(11); N = 14; FR = 48; K = 8.0  # K = metros por raio
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = 30; S.frame_end = FR
def mesh(name, build, bevel=.03):
    bm = bmesh.new(); build(bm); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); S.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    if bevel: m = o.modifiers.new("B", "BEVEL"); m.width = bevel; m.segments = 1; bpy.ops.object.modifier_apply(modifier="B")
    c = sum((v.co for v in o.data.vertices), Vector()) / len(o.data.vertices); big = max((v.co - c).length for v in o.data.vertices)
    for v in o.data.vertices: v.co = (v.co - c) / big / 2 * 1.0
    o.select_set(False); return o
def plate(curve, tear):  # chapa grossa de borda rasgada
    def f(bm):
        nx, ny = 6, 4; g = {}
        for k in (0, 1):
            for i in range(nx + 1):
                for j in range(ny + 1):
                    edge = i in (0, nx) or j in (0, ny); r = random.Random(i * 7 + j * 31 + int(tear * 100))
                    x = i / nx * 2 - 1 + (r.uniform(-.16, .16) if edge else 0); y = (j / ny * 2 - 1) * .7 + (r.uniform(-.14, .14) if edge else 0)
                    g[k, i, j] = bm.verts.new((x, y, curve * x * x * .7 + tear * x * y * .5 + k * .13))
        for i in range(nx):
            for j in range(ny):
                for k in (0, 1): bm.faces.new([g[k, i, j], g[k, i + 1, j], g[k, i + 1, j + 1], g[k, i, j + 1]])
        rim = [(i, 0) for i in range(nx)] + [(nx, j) for j in range(ny)] + [(i, ny) for i in range(nx, 0, -1)] + [(0, j) for j in range(ny, 0, -1)]
        for a, b in zip(rim, rim[1:] + rim[:1]): bm.faces.new([g[(0,) + a], g[(0,) + b], g[(1,) + b], g[(1,) + a]])
    return f
def extrude(points, depth):
    def f(bm):
        a = [bm.verts.new((x, y, -depth / 2)) for x, y in points]; b = [bm.verts.new((x, y, depth / 2)) for x, y in points]; bm.faces.new(a); bm.faces.new(b)
        for i in range(len(points)): j = (i + 1) % len(points); bm.faces.new([a[i], a[j], b[j], b[i]])
    return f
def nut(bm):
    ring = lambda r, z, n=6: [bm.verts.new((math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r, z)) for i in range(n)]
    a, b, c, d = ring(1, -.3), ring(1, .3), ring(.5, .3), ring(.5, -.3)
    for p, q in ((a, b), (b, c), (c, d), (d, a)):
        for i in range(6): j = (i + 1) % 6; bm.faces.new([p[i], p[j], q[j], q[i]])
def rock(bm):
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
    for v in bm.verts: v.co *= rnd.uniform(.72, 1.1)
SH = [mesh("DX_Chapa", plate(1, .1)), mesh("DX_Torta", plate(.35, .9)), mesh("DX_Viga", extrude([(-.3, -.35), (.3, -.35), (.3, -.2), (.08, -.2), (.08, .2), (.3, .2), (.3, .35), (-.3, .35), (-.3, .2), (-.08, .2), (-.08, -.2), (-.3, -.2)], 2.2), .02), mesh("DX_Porca", nut, .05), mesh("DX_Pedra", rock, .06), mesh("DX_Tabua", extrude([(-1.2, -.2), (-.9, -.25), (1, -.22), (.8, -.05), (1.25, .05), (.95, .22), (-1.1, .25), (-.95, .05)], .16), .02)]
bpy.ops.object.select_all(action="DESELECT")
for o in SH: o.select_set(True); print(o.name, sum(len(p.vertices) - 2 for p in o.data.polygons), "tri")
mt = bpy.data.materials.new("lisa"); [o.data.materials.append(mt) for o in SH]
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "Destrocos.glb"), export_format="GLB", use_selection=True, export_yup=True)
# física: corpos rígidos com um campo de força que empurra nos primeiros quadros
bpy.ops.rigidbody.world_add(); W = S.rigidbody_world; W.point_cache.frame_end = FR; W.substeps_per_frame = 12; S.gravity = (0, 0, -34)
def body(o, kind, shape):
    bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.ops.rigidbody.object_add(type=kind); o.rigid_body.collision_shape = shape; o.rigid_body.restitution = .42; o.rigid_body.friction = 1
bpy.ops.mesh.primitive_plane_add(size=200); G = bpy.context.object; body(G, "PASSIVE", "BOX")
P = []
for i in range(N):
    k = i % 6; a = i * 2.399 + rnd.uniform(-.2, .2); r = rnd.uniform(.35, 1.1); o = bpy.data.objects.new(f"P{i}", SH[k].data.copy()); S.collection.objects.link(o)
    size = rnd.uniform(1.5, 2.5) * (.75 if k in (3, 4) else 1); o.data.transform(__import__("mathutils").Matrix.Scale(size, 4)); o.location = (math.cos(a) * r, math.sin(a) * r, rnd.uniform(1.0, 2.6)); o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = __import__("mathutils").Euler([rnd.uniform(-3, 3) for _ in range(3)]).to_quaternion(); body(o, "ACTIVE", "CONVEX_HULL"); o.rigid_body.mass = 1; o.rigid_body.linear_damping = .18; o.rigid_body.angular_damping = .3
    o.rigid_body.collision_collections = [True] + [False] * 19
    # lançamento: cinemático por 3 quadros dá a velocidade inicial
    d = Vector((math.cos(a), math.sin(a), rnd.uniform(.9, 1.9))).normalized() * rnd.uniform(10, 15.5); p0 = o.location.copy(); spin = Vector([rnd.uniform(-1, 1) for _ in range(3)]).normalized()
    from mathutils import Quaternion
    q0 = o.rotation_quaternion.copy(); w = rnd.uniform(9, 16)
    for f in (1, 2, 3, 4): o.location = p0 + d * (f - 1) / 30; o.rotation_quaternion = Quaternion(spin, w * (f - 1) / 30) @ q0; o.keyframe_insert("location", frame=f); o.keyframe_insert("rotation_quaternion", frame=f)
    for c in o.animation_data.action.layers[0].strips[0].channelbags[0].fcurves:
        for kp in c.keyframe_points: kp.interpolation = "LINEAR"
    o.rigid_body.kinematic = True; o.keyframe_insert("rigid_body.kinematic", frame=3); o.rigid_body.kinematic = False; o.keyframe_insert("rigid_body.kinematic", frame=4); P.append((o, SH[k].name, size))
dg = bpy.context.evaluated_depsgraph_get(); tracks = [{"mesh": m, "size": round(s / K, 3), "keys": []} for _, m, s in P]
for f in range(1, FR + 1):
    S.frame_set(f); dg.update()
    if f % 2: 
        for (o, _, _), t in zip(P, tracks):
            m = o.evaluated_get(dg).matrix_world; p = m.translation / K; q = m.to_quaternion()
            # Blender (x,y,z) -> Roblox (x,z,-y)
            t["keys"].append([round(v, 3) for v in (p.x, p.z, -p.y, q.x, q.z, -q.y, q.w)])
json.dump({"fps": 15, "tracks": tracks}, open(os.path.join(HERE, "destrocos.json"), "w"), separators=(",", ":"))
print("LONGE", max(math.hypot(t["keys"][-1][0], t["keys"][-1][2]) for t in tracks), "ALTO", max(k[1] for t in tracks for k in t["keys"]), "BAIXO", min(k[1] for t in tracks for k in t["keys"]))
bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "Destrocos.blend"), compress=True)
