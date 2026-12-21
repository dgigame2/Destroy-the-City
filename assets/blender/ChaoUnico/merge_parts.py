# Junta os blocos do build paralelo (parts/*.blend + manifest_part_*.json) em ChaoUnico.blend + manifest.json.
#   blender.exe --factory-startup --background --python merge_parts.py
import bpy, glob, json, os
HERE = os.path.dirname(os.path.abspath(__file__))
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
coll = bpy.data.collections.new("ChaoUnico")
bpy.context.scene.collection.children.link(coll)
mat = None
for path in sorted(glob.glob(os.path.join(HERE, "parts", "ChaoUnico_part_*.blend"))):
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith("ChaoUnico_")]
    for ob in dst.objects:
        coll.objects.link(ob)
        if mat is None:
            mat = ob.data.materials[0]
        ob.data.materials[0] = mat  # um material/textura só
blocks, base = [], None
for path in sorted(glob.glob(os.path.join(HERE, "manifest_part_*.json"))):
    m = json.load(open(path))
    blocks += m["Blocks"]
    base = base or m
base["Blocks"] = sorted(blocks, key=lambda b: b["Name"])
base["TotalTris"] = sum(b["Tris"] for b in blocks)
assert len(blocks) == 16 and len(coll.objects) == 16, (len(blocks), len(coll.objects))
json.dump(base, open(os.path.join(HERE, "manifest.json"), "w"), indent=1)
bpy.ops.outliner.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "ChaoUnico.blend"))
for b in base["Blocks"]:
    print(b["Name"], b["Tris"])
print("merge OK TOTAL", base["TotalTris"])
