# Monta o GLB unico (todas as malhas, texturas dentro) e as pranchas de conferencia.
# Uso: blender -b --factory-startup -P assets/lod/montar.py -- <final.json> <pasta gerar> <pranchas> <glb|n> <de> <ate>
import bpy, sys, json, os, math
from mathutils import Vector
FIN, GEN, SHEET, MODE, A, B = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__)); D = json.load(open(FIN)); lin = lambda c: (c / 12.92) if c <= .04045 else ((c + .055) / 1.055) ** 2.4
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; mats = {}
def mat(kind, n):
    if (kind, n) not in mats:
        m = bpy.data.materials.new(f"{kind}_{n}"); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 1
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(HERE, f"{kind}_{n}.png")); nt.links.new(t.outputs[0], b.inputs[0])
        if kind == "placa":
            r = nt.nodes.new("ShaderNodeMath"); r.operation = "ROUND"; nt.links.new(t.outputs[1], r.inputs[0]); nt.links.new(r.outputs[0], b.inputs["Alpha"])
        mats[(kind, n)] = m
    return mats[(kind, n)]
def obj(k, lv):
    e = D[k]; l = e["lv"][lv]; me = bpy.data.meshes.new(f"L_{k}_{lv}"); me.from_pydata([Vector(v) for v in l["V"]], [], l["F"]); u = me.uv_layers.new(name="UVMap")
    for p, U in zip(me.polygons, l["U"]):
        for li, q in zip(p.loop_indices, U): u.data[li].uv = q
    me.materials.append(mat(*(("placa", e["card"]) if lv.startswith("Png") else ("malha", e["page"])))); me.update()
    o = bpy.data.objects.new(me.name, me); sc.collection.objects.link(o); return o
keys = sorted(D)
if MODE == "glb":
    info = {}
    for k in keys:
        for lv in D[k]["lv"]:
            obj(k, lv); V = D[k]["lv"][lv]["V"]; a = [min(v[i] for v in V) for i in range(3)]; b = [max(v[i] for v in V) for i in range(3)]
            info.setdefault(k, {"page": D[k]["page"], "card": D[k]["card"], "tri": D[k]["tri"]})[lv] = {"size": [round(b[0]-a[0],3), round(b[2]-a[2],3), round(b[1]-a[1],3)], "center": [round((a[0]+b[0])/2,3), round((a[2]+b[2])/2,3), round(-(a[1]+b[1])/2,3)]}
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "CidadeLod.glb"), export_format="GLB", export_yup=True)
    json.dump(info, open(os.path.join(HERE, "cidade_lod.json"), "w"), separators=(",", ":")); print("GLB", len(bpy.data.objects), "malhas"); sys.exit()
sc.world = bpy.data.worlds.new("w"); sc.world.use_nodes = True; g = sc.world.node_tree.nodes["Background"]; g.inputs[0].default_value = (.55, .75, 1, 1); g.inputs[1].default_value = .75
s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = 2.1; s.rotation_euler = (math.radians(-45), math.radians(25), 0); sc.collection.objects.link(s)
c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(c); sc.camera = c; c.data.type = "ORTHO"; c.data.clip_end = 9000
sc.render.engine = "BLENDER_EEVEE"; sc.eevee.taa_render_samples = 8; sc.view_settings.view_transform = "Standard"; sc.render.resolution_x, sc.render.resolution_y = 1000, 270
sc.render.image_settings.file_format = "JPEG"
for k in keys[int(A):int(B)]:
    for o in list(sc.objects):
        if o.type == "MESH": bpy.data.objects.remove(o)
    e = D[k]; z = [e["hi"][i] - e["lo"][i] for i in range(3)]; gap = max(math.hypot(z[0], z[1]) * 1.05, z[2] * 1.15)
    for col, V, F in json.load(open(f"{GEN}/{k}_orig.json")):
        me = bpy.data.meshes.new("o"); me.from_pydata(V, [], F); q = bpy.data.materials.new("o"); q.use_nodes = True; p = q.node_tree.nodes["Principled BSDF"]
        p.inputs[0].default_value = [lin(x) for x in col] + [1]; p.inputs["Roughness"].default_value = 1; me.materials.append(q)
        o = bpy.data.objects.new("o", me); sc.collection.objects.link(o); o.location.x = 2 * gap
    for i, lv in enumerate(("Det", "Mid", "Far", "PngF")): obj(k, lv).location.x = (1 - i) * gap
    tg = Vector((0, 0, z[2] / 2)); c.location = tg + Vector((700, 2200, 600)); c.rotation_euler = (tg - c.location).to_track_quat("-Z", "Y").to_euler(); c.data.ortho_scale = gap * 5.1
    sc.render.filepath = f"{SHEET}/{k}.jpg"; bpy.ops.render.render(write_still=True)
print("PRANCHAS", A, B)
