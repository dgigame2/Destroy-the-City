import bpy, sys, os, math, json, glob
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT + "/lib"); import da_lib as da
R = ROOT + "/qa/renders/r3/"
def thumb(path):
    sc = bpy.context.scene
    sc.render.film_transparent = True; sc.render.image_settings.color_mode = "RGBA"
    da.shoot(path, 35, 32, res=96); sc.render.film_transparent = False
def world(o):
    bpy.context.view_layer.update()
    return [o.matrix_world @ v.co for v in o.data.vertices]
def tree(o):
    return BVHTree.FromPolygons(world(o), [tuple(p.vertices) for p in o.data.polygons])
def islands(me):
    par = list(range(len(me.vertices)))
    def f(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    for p in me.polygons:
        for v in p.vertices[1:]: par[f(v)] = f(p.vertices[0])
    g = {}
    for i, p in enumerate(me.polygons): g.setdefault(f(p.vertices[0]), []).append(p)
    return list(g.values())
def floating(meshes):
    isl = []
    for o in meshes:
        w = world(o)
        for polys in islands(o.data):
            idx = sorted({v for p in polys for v in p.vertices}); m = {v: i for i, v in enumerate(idx)}
            vs = [w[v] for v in idx]; fs = [tuple(m[v] for v in p.vertices) for p in polys]
            isl.append((o.name, vs, BVHTree.FromPolygons(vs, fs)))
    out = []
    for i, (n, vs, t) in enumerate(isl):
        best = 9e9
        for j, (n2, vs2, t2) in enumerate(isl):
            if i == j: continue
            if t.overlap(t2): best = 0; break
            d = min(min(t2.find_nearest(v)[3] for v in vs), min(t.find_nearest(v)[3] for v in vs2))
            best = min(best, d)
        if best > 0.02:
            c = sum(vs, Vector()) / len(vs); out.append([n, [round(x, 2) for x in c], round(best, 3)])
    return out
def rot(o, pivot, axis, deg):
    M = Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(deg), 4, axis) @ Matrix.Translation(-pivot)
    o.matrix_world = M @ o.matrix_world
    bpy.context.view_layer.update()
def part(n):
    return next(o for o in bpy.context.scene.objects if o.type == "MESH" and o.name.endswith("_" + n))
# id -> (yaw,pitch, [ (label, [(part, axis, deg)]) ])  angulos encadeiam na ordem (pai primeiro)
T = {
 "O03": (20, 25, [("door-70", [("Door","Z",-70)]), ("door-100", [("Door","Z",-100)]), ("flag+90", [("Flag","X",90)]), ("flag-90", [("Flag","X",-90)])]),
 "O07": (35, 20, [("canopy+3", [("Canopy","X",3)]), ("canopy-3", [("Canopy","X",-3)]), ("canopy6", [("Canopy","X",6)])]),
 "O08": (15, 25, [("awning+5", [("Awning","X",5)]), ("awning-5", [("Awning","X",-5)])]),
 "O09": (15, 15, [("prop45", [("Propeller","Y",45)])]),
 "O10": (0, 5, [("needle", [("Needle","Y",110)])]),
 "O11": (-90, 5, [("stick+12", [("Stick","X",12)]), ("stick+25", [("Stick","X",25)]), ("boom12stick25", [("Boom","X",12),("Stick","X",25)]), ("boom20", [("Boom","X",20)]), ("boom12", [("Boom","X",12)]), ("boom6stick6", [("Boom","X",6),("Stick","X",6)]), ("boom20stick-8", [("Boom","X",20),("Stick","X",-8)]), ("boom-25", [("Boom","X",-25)]), ("curl-45", [("Bucket","X",-45)]), ("curl45", [("Bucket","X",45)])]),
 "O14": (140, 25, [("doors45", [("DoorL","Z",-45),("DoorR","Z",45)]), ("doors90", [("DoorL","Z",-90),("DoorR","Z",90)]), ("doors_inv", [("DoorL","Z",90),("DoorR","Z",-90)])]),
 "O15": (-35, 25, [("open60", [("Door","Z",60),("Wheel","Z",60)]), ("open90", [("Door","Z",90),("Wheel","Z",90)]), ("wheel", [("Wheel","Y",30)])]),
}
CHAIN = {"Boom": ["Stick", "Bucket"], "Stick": ["Bucket"], "Door": []}
rep = {}
for d in sorted(p for p in glob.glob(ROOT + "/objects/O0*") + glob.glob(ROOT + "/objects/O1[0-6]*") if os.path.isdir(p) and os.path.basename(p)[1:3] in "01 07 08 09 11".split()):
    n = os.path.basename(d); k = n[:3]
    bpy.ops.wm.open_mainfile(filepath=f"{d}/{n}.blend")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    r = rep[n] = {"tris": sum(len(p.vertices) - 2 for o in meshes for p in o.data.polygons), "parts": len(meshes), "floating": floating(meshes), "poses": {}}
    thumb(R + f"th_{n}.png")
    if k in T:
        yaw, pitch, poses = T[k]
        base = {o.name: o.matrix_world.copy() for o in meshes}
        lo, hi = da.bounds(); c, s = (lo + hi) / 2, (hi - lo).length * 1.05
        da.shoot(R + f"pose_{k}_0rest.png", yaw, pitch, 360, c, s)
        for lab, moves in poses:
            for o in meshes: o.matrix_world = base[o.name]
            bpy.context.view_layer.update()
            moved = set()
            rest = {}
            for pn, ax, deg in moves:
                group = [part(pn)] + [part(x) for x in CHAIN.get(pn, [])]
                moved |= set(group)
            def pairs():
                return {f"{a.name.split('_')[-1]}x{b.name.split('_')[-1]}": len(tree(a).overlap(tree(b))) for a in moved for b in meshes if a != b}
            before = pairs()
            for pn, ax, deg in moves:
                piv = part(pn).matrix_world.translation.copy()
                if k == "O15" and pn == "Wheel" and ax == "Z": piv = part("Door").matrix_world.translation.copy()
                for o in [part(pn)] + [part(x) for x in CHAIN.get(pn, [])]: rot(o, piv, ax, deg)
            after = pairs()
            r["poses"][lab] = {x: [before[x], v] for x, v in after.items() if v != before[x]}
            r["poses"][lab]["floating"] = floating(meshes)
            da.shoot(R + f"pose_{k}_{lab}.png", yaw, pitch, 360, c, s)
json.dump(rep, open(R + "tests.json", "w"), indent=1)
