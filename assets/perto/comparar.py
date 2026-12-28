# Folha antes/depois: blender -b --factory-startup -P comparar.py -- <pasta json> <saida.png> modelos...
import bpy, sys, json, math, re, os
from mathutils import Vector
SRC, OUT, *KS = sys.argv[sys.argv.index("--") + 1:]
HERE = os.path.dirname(os.path.abspath(__file__)); GAME = json.load(open(os.path.join(HERE, "..", "lod", "jogo.json")))
ROLE = {}
for e in GAME.values():
    if e["src"] != "P":
        for p in e["parts"]: ROLE.setdefault(p[0], p[1] if isinstance(p[1], str) else p[1][0])
lin = lambda c: (c / 12.92) if c <= .04045 else ((c + .055) / 1.055) ** 2.4
mats = {}
def mat(c):
    h = ROLE.get(c, c)
    if not re.fullmatch("[0-9a-f]{6}", h): h = "ff00ff"
    if h not in mats:
        m = bpy.data.materials.new(h); m.use_nodes = True; m.diffuse_color = [lin(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)] + [1]; mats[h] = m
    return mats[h]
sc = bpy.context.scene
for o in list(sc.objects): bpy.data.objects.remove(o)
cols = 3; W = 1.25
for i, k in enumerate(KS):
    d = json.load(open(f"{SRC}/{k}.json")); A = [v for _, V, _, _ in d["old"] for v in V]; lo = [min(v[j] for v in A) for j in range(3)]; hi = [max(v[j] for v in A) for j in range(3)]
    s = 1 / math.dist(lo, hi); c = Vector([(a + b) / 2 for a, b in zip(lo, hi)])
    for j, w in enumerate(("old", "new")):
        for col, V, F, L in d[w]:
            me = bpy.data.meshes.new("m"); me.from_pydata([((Vector(v) - c) * s) for v in V], [], F); me.materials.append(mat(col)); me.update(); me.normals_split_custom_set([n for l in L for n in l]) if len(me.polygons) == len(F) else print("Error faces")
            o = bpy.data.objects.new("o", me); sc.collection.objects.link(o)
            x = (i % cols * 2 + j) * 1.05 + (i % cols) * .15; y = -(i // cols) * 1.02
            o["pos"] = (x, y); o.rotation_euler = (0, 0, 0)
            # camera ortografica olhando em diagonal: desloca no plano da imagem
            R = Vector((-.766, -.643, 0)); U = Vector((.28 * -.643 * -1, .28 * .766 * -1 * -1, .96)); U = Vector((0.18, -0.2145, .96)).normalized()
            o.location = R * x + U * y
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
D = Vector((-.643 * .96, .766 * .96, .28)).normalized(); rows = (len(KS) - 1) // cols + 1
R = Vector((-.766, -.643, 0)).normalized(); U = R.cross(D) * -1
if U.z < 0: U = -U
mid = R * ((cols * 2 - 1) * 1.05 / 2 + .15 * (cols - 1) / 2) + Vector((0.18, -0.2145, .96)).normalized() * (-(rows - 1) * 1.02 / 2)
cam.data.type = "ORTHO"; cam.location = mid + D * 60; cam.rotation_euler = D.to_track_quat("Z", "Y").to_euler()
w, h = cols * 2.1 + .5, rows * 1.02 + .1; cam.data.ortho_scale = max(w, h); cam.data.clip_end = 200
sc.render.resolution_x, sc.render.resolution_y = 1800, round(1800 * h / w)
sc.render.engine = "BLENDER_WORKBENCH"; sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = "MATERIAL"; sh.show_cavity = False; sh.show_shadows = False
sc.view_settings.view_transform = "Standard"; sc.render.filepath = OUT; bpy.ops.render.render(write_still=True)
