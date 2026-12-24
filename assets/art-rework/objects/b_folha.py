# folha 3/4 dos Objects O17-O33, mais checagem de pivo/tamanho/tris nos .json
import sys, os, glob, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from b_lib import *
tmp = []
for i in range(17, 34):
    d = glob.glob(os.path.join(da.ROOT, "objects", f"O{i}_*", ""))[0]; name = os.path.basename(d[:-1])
    st = json.load(open(d + name + ".json"))
    assert st["tris"] <= 1500 and abs(max(st["size"]) - 4) < 0.01 and all(abs(a + b) < 0.01 for a, b in zip(st["min"], st["max"])), name
    assert os.path.exists(d + name + ".glb"), name
    bpy.ops.wm.open_mainfile(filepath=d + name + ".blend")
    p = os.path.join(da.ROOT, "previews", "objects", f"_b{i}.png")
    bpy.context.scene.world = None
    da.shoot(p, -35, 28, res=360, span=5.3, center=(0, 0, 0)); bpy.context.scene.display.shading.show_backface_culling = True
    da.shoot(p, -35, 28, res=360, span=5.3, center=(0, 0, 0)); tmp.append(p)
da.grid(tmp, os.path.join(da.ROOT, "previews", "objects", "_folha_B.png"), cols=6)
print("OK", len(tmp))
