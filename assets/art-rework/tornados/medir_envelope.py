# Mede os 14 modelos atuais (glb do repositorio) e grava envelope.json. Largura/altura do novo modelo saem daqui.
import sys, os, json, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "lib"))
import bpy, da_lib as da
SRC = os.path.join(os.path.dirname(da.ROOT), "blender")
FORMS = [("T01_Breeze", "BreezeLeaf/BreezeLeaf", 1.55), ("T02_DustDevil", "SandTornado/SandTornado", 1.62),
         ("T03_Tornado", "StormTornado/StormTornado", 1.77), ("T04_Supertornado", "Recolor/SuperRoxo", 1.62),
         ("T05_Hurricane", "Recolor/HurricaneAzul", 1.58), ("T06_Typhoon", "Typhoon/Typhoon", 1.97),
         ("T07_Firenado", "Firenado/Firenado", 2.14), ("T08_VoidStorm", "VoidStorm/VoidStorm", 2.6),
         ("T09_AshTwister", "AshTwister/AshTwister", 2.75), ("T10_Maelstrom", "Maelstrom/Maelstrom", 2.9),
         ("T11_Reefbreaker", "Reefbreaker/Reefbreaker", 2.8), ("T12_TwinVortex", "TwinVortex/TwinVortex", 2.8),
         ("T13_ObsidianFang", "ObsidianFang/ObsidianFang", 2.8), ("T14_MagmaTitan", "MagmaTitan/MagmaTitan", 2.8)]
out, tmp = {}, []
for fid, path, hr in FORMS:
    da.reset(); bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, path + ".glb")); bpy.context.view_layer.update()
    pts, parts, tris = [], {}, 0
    for o in bpy.context.scene.objects:
        if o.type != "MESH": continue
        q = [o.matrix_world @ v.co for v in o.data.vertices]; pts += q
        tris += sum(len(p.vertices) - 2 for p in o.data.polygons)
        parts[o.name] = round(max(math.hypot(v.x, v.y) for v in q), 3)
    lo = [min(p[i] for p in pts) for i in range(3)]; hi = [max(p[i] for p in pts) for i in range(3)]
    size = [hi[i] - lo[i] for i in range(3)]; H = size[2]
    prof = []
    for k in range(10):
        s = [math.hypot(p.x, p.y) for p in pts if k / 10 <= (p.z - lo[2]) / H <= (k + 1) / 10]
        prof.append(round(max(s) / H, 3) if s else 0)
    out[fid] = {"source": path + ".glb", "height_config": hr, "size": [round(x, 3) for x in size], "min_z": round(lo[2], 3), "tris": tris,
                "width_over_height": round(max(size[0], size[1]) / H, 4), "radius_over_height": round(max(math.hypot(p.x, p.y) for p in pts) / H, 4),
                "radius_profile_over_height": prof, "part_radius": parts}
    print(fid, out[fid]["size"], out[fid]["width_over_height"], out[fid]["radius_over_height"], tris, prof)
    for y, p in ((0, 8), (35, 32)):
        f = os.path.join(sys.argv[-1], f"{fid}_{y}.png"); da.shoot(f, y, p, 260); tmp.append(f)
json.dump(out, open(os.path.join(da.ROOT, "tornados", "envelope.json"), "w"), indent=1)
da.grid(tmp, os.path.join(sys.argv[-1], "atuais.png"), 6)
