import bpy, sys, os, math, json, glob
from mathutils import Matrix, Vector
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
exec(open(ROOT + "/qa/qa_test.py").read().split("# id -> (yaw,pitch")[0])
R = ROOT + "/qa/renders/objB_r5/"
def P(n, ax, deg): return [(n, ax, deg)]
legs = [(f"Leg_{s}", "X", a) for s, a in (("FL",30),("FR",-30),("BL",-30),("BR",30))]
T = {
 "O17": (-90, 5, [("slew+", P("Boom","Z",90)), ("slew-", P("Boom","Z",-90)), ("hookup", P("Hook","T",0.8))]),
 "O18": (0, 10, [("prop45", P("Propeller","Y",45))]),
 "O20": (-150, 15, [("prop45", P("Propeller","Y",45))]),
 "O22": (-90, 0, [("spin45", [(f"Wheel_{s}","X",45) for s in ("FL","FR","RL","RR")])]),
 "O25": (-60, 25, [("r45", [("Rotor","Z",45),("TailRotor","X",45)])]),
 "O30": (20, 30, [("spin", [("DiskA","Z",90),("DiskB","Z",-90),("Particles","Z",45),("Lens","Z",90)])]),
 "O31": (-90, 5, [("legs+", legs), ("legs-", [(n,a,-d) for n,a,d in legs]), ("head+", P("Head","X",15)), ("head-", P("Head","X",-15)), ("jaw", P("Jaw","X",15)), ("tail", P("Tail","Y",30)), ("ears", [("EarL","Y",20),("EarR","Y",-20)])]),
 "O32": (-90, 0, [("jaw+", P("Jaw","X",25)), ("jaw-", P("Jaw","X",-20))]),
 "O32b": (0, 90, [("swimL", [("Tail1","Z",25),("Tail2","Z",25)]), ("swimR", [("Tail1","Z",-25),("Tail2","Z",-25)]), ("fins", [("FinL","Y",25),("FinR","Y",-25)])]),
 "O33": (-40, 15, [("flapU", [("WingL","Y",40),("WingR","Y",-40)]), ("flapD", [("WingL","Y",-35),("WingR","Y",35)]), ("head+", P("Head","X",20)), ("head-", P("Head","X",-20)), ("jaw", P("Jaw","X",20)), ("tail", [("Tail1","Z",25),("Tail2","Z",25)])]),
}
CHAIN = {"Boom": ["Cable","Hook"], "Head": ["Jaw","EarL","EarR"], "Tail1": ["Tail2"]}
def has(n): return any(o.type=="MESH" and o.name.endswith("_"+n) for o in bpy.context.scene.objects)
rep = {}
for n in "30_MiniBlackHole".split():
    n = "O" + n; k = n[:3]
    bpy.ops.wm.open_mainfile(filepath=f"{ROOT}/objects/{n}/{n}.blend")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    r = rep[n] = {"tris": sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons), "floating": floating(meshes), "poses": {}}
    thumb(R + f"th_{n}.png")
    base = {o.name: o.matrix_world.copy() for o in meshes}
    lo, hi = da.bounds(); c, s = (lo+hi)/2, (hi-lo).length*1.05
    for y,p,tag in ((55,0,"a"),(150,20,"b")): da.shoot(R + f"close_{n}_{tag}.png", y, p, 420)
    for key in (k, k+"b"):
        if key not in T: continue
        yaw, pitch, poses = T[key]
        da.shoot(R + f"pose_{key}_0rest.png", yaw, pitch, 360, c, s)
        for lab, moves in poses:
            for o in meshes: o.matrix_world = base[o.name]
            bpy.context.view_layer.update()
            moves = [m for m in moves if has(m[0])]
            groups = [[part(m[0])] + [part(x) for x in CHAIN.get(m[0], []) if has(x)] for m in moves]
            moved = {o for g in groups for o in g}
            def pairs(): return {f"{a.name.split(k+'_')[-1]}x{b.name.split(k+'_')[-1]}": len(tree(a).overlap(tree(b))) for a in moved for b in meshes if a != b}
            before = pairs()
            for (pn, ax, deg), g in zip(moves, groups):
                if ax == "T":
                    for o in g: o.matrix_world = Matrix.Translation((0,0,deg)) @ o.matrix_world
                    bpy.context.view_layer.update()
                else:
                    piv = part(pn).matrix_world.translation.copy()
                    for o in g: rot(o, piv, ax, deg)
            after = pairs()
            r["poses"][lab] = {x: [before[x], v] for x, v in after.items() if v != before[x]}
            r["poses"][lab]["nfloat"] = len(floating(meshes))
            da.shoot(R + f"pose_{key}_{lab}.png", yaw, pitch, 360, c, s)
json.dump(rep, open(R + "tests.json", "w"), indent=1)
