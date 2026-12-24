# gira as pecas moveis (em torno do proprio pivo) e gera folha de poses; conta intersecoes em repouso.
import sys, os, glob, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from b_lib import *
from mathutils import Euler
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
# id: ([(peca, eixo, graus)], par(es) para contar intersecao em repouso)
P = {
 17: ([("Boom", Z, 35)], []), 18: ([("Propeller", Y, 45)], [("Propeller", "Hull")]),
 20: ([("Propeller", Y, 30), ("Periscope", Z, 40)], []),
 22: ([(w, X, 40) for w in ("Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR")], [(w, "Body") for w in ("Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR")]),
 25: ([("Rotor", Z, 40), ("TailRotor", X, 40)], [("Rotor", "Body"), ("TailRotor", "Body")]),
 30: ([("DiskA", None, 90), ("DiskB", None, -90)], [("DiskA", "DiskB")]),
 31: ([("Head", X, 20), ("Jaw", X, 20), ("Tail", Y, 30), ("EarL", Y, 25), ("Leg_FL", X, 30)], []),
 32: ([("Jaw", X, 22), ("Tail1", Z, 25), ("Tail2", Z, 25)], [("Jaw", "Body")]),
 33: ([("Head", X, 15), ("Jaw", X, 20), ("WingL", Y, 30), ("WingR", Y, -30), ("Tail1", Z, 20), ("Leg_FL", X, -25)], []),
}
tmp = []
for i, (moves, pairs) in P.items():
    d = glob.glob(os.path.join(da.ROOT, "objects", f"O{i}_*", ""))[0]; name = os.path.basename(d[:-1])
    bpy.ops.wm.open_mainfile(filepath=d + name + ".blend")
    ob = lambda p: bpy.data.objects[f"{name}_{p}"]
    def tree(p):
        o = ob(p); mw = o.matrix_world
        return BVHTree.FromPolygons([mw @ v.co for v in o.data.vertices], [list(f.vertices) for f in o.data.polygons])
    bpy.context.view_layer.update()
    for a, b in pairs: print("OVERLAP", name, a, b, len(tree(a).overlap(tree(b))))
    for p, axis, deg in moves:
        o = ob(p); o.rotation_mode = "XYZ"
        if axis is None:   # disco: Z local (normal)
            o.rotation_euler = (o.rotation_euler.to_matrix() @ Matrix.Rotation(math.radians(deg), 3, "Z")).to_euler()
        else:
            o.rotation_euler = (Matrix.Rotation(math.radians(deg), 3, axis) @ o.rotation_euler.to_matrix()).to_euler()
    bpy.context.scene.world = None
    for k, (yaw, pitch) in enumerate(((-35, 25), (-90, 5))):
        f = os.path.join(da.ROOT, "previews", "objects", f"_p{i}_{k}.png")
        da.shoot(f, yaw, pitch, res=360, span=5.3, center=(0, 0, 0)); bpy.context.scene.display.shading.show_backface_culling = True
        da.shoot(f, yaw, pitch, res=360, span=5.3, center=(0, 0, 0)); tmp.append(f)
da.grid(tmp, sys.argv[-1], cols=6)
