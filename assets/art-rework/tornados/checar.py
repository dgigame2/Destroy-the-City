# Reabre cada GLB exportado e confere: tris, pe em z=0, altura, raio de giro x envelope, face degenerada e dragao dentro do funil.
import sys, os, glob, math, json
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "lib"))
import bpy, da_lib as da
from mathutils.bvhtree import BVHTree
ENV = json.load(open(os.path.join(da.ROOT, "tornados", "envelope.json"))); bad = 0
for f in sorted(glob.glob(os.path.join(da.ROOT, "tornados", "T*", "*.glb")) + glob.glob(os.path.join(da.ROOT, "skins", "*", "*.glb"))):
    name = os.path.basename(f)[:-4]; e = next(v for k, v in ENV.items() if k[1:3] == name[1:3]); H = e["height_config"]
    da.reset(); bpy.ops.import_scene.gltf(filepath=f); bpy.context.view_layer.update(); ms = {o.name.split("_")[-1]: o for o in bpy.context.scene.objects if o.type == "MESH"}
    P = [o.matrix_world @ v.co for o in ms.values() for v in o.data.vertices]; tris = sum(len(p.vertices) - 2 for o in ms.values() for p in o.data.polygons)
    zero = sum(p.area < 1e-9 for o in ms.values() for p in o.data.polygons); size = [max(p[i] for p in P) - min(p[i] for p in P) for i in range(3)]
    r = max(math.hypot(p.x, p.y) for p in P) / H / e["radius_over_height"]; hit, cross = "", {}
    if "Serpent" in ms:
        tree = lambda o: BVHTree.FromPolygons([o.matrix_world @ v.co for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons]); s = tree(ms["Serpent"])
        cross = {k: len({a for a, _ in s.overlap(tree(o))}) for k, o in ms.items() if k != "Serpent" and s.overlap(tree(o))}; hit = f" serpente x {cross}"
    ok = not cross and tris <= 3500 and r <= 1.002 and abs(size[2] - H) < .002 and abs(min(p.z for p in P)) < .002; bad += not ok
    print("OK" if ok else "OK? FALHA", name, tris, f"raio/atual {r:.3f} larg/atual {max(size[:2]) / H / e['width_over_height']:.2f} zero {zero}", sorted(ms), hit)
print("OK total falhas:", bad)
