"""blender --background --factory-startup --python-exit-code 1 --python vfx/checar.py
Confere os arquivos gravados: JSON = animacao do .blend, GLB com as mesmas malhas/tris, contrato = SkillConfig atual, conversao para eixos do Roblox."""
import sys, os, math, glob
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfx_lib as v, bpy, json
from mathutils import Matrix, Euler, Vector
M = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Blender -> Roblox (-x, z, y)
for i in range(1, 15):
    d = glob.glob(os.path.join(v.HERE, "Q%02d_*" % i)); assert len(d) == 1, d
    n = os.path.basename(d[0]); base = os.path.join(d[0], n); J = json.load(open(base + ".json", encoding="utf-8"))
    assert J["contrato_SkillConfig"] == v.contract(i), n + ": SkillConfig mudou, gerar de novo"
    bpy.ops.wm.open_mainfile(filepath=base + ".blend"); sc = bpy.context.scene; err = 0
    for f in range(0, sc.frame_end, 7):
        sc.frame_set(f); t = f / v.FPS
        for tr in J["partes"]:
            s = v.Fx.sample(None, tr, t); o = bpy.data.objects[tr["name"]]
            if t in (tr["keys"][0][0], tr["keys"][-1][0]): continue
            assert o.hide_render == (s is None), (n, tr["name"], t)
            if s: err = max(err, *(abs(a - b) for a, b in zip([*o.location, *[math.degrees(x) for x in o.rotation_euler], *o.scale, 1 - o.color[3]], s[0] + s[1] + s[2] + [s[3]])))
    rx, ry, rz = .3, -.5, 1.1
    a = M @ Euler((rx, ry, rz)).to_matrix() @ M.transposed(); b = Matrix.Rotation(rz, 3, "Y") @ Matrix.Rotation(ry, 3, "Z") @ Matrix.Rotation(-rx, 3, "X")
    assert err < .02 and max(abs(x) for r in (a - b) for x in r) < 1e-5, (n, err)
    v.da.reset(); bpy.ops.import_scene.gltf(filepath=base + ".glb"); ms = [o for o in bpy.data.objects if o.type == "MESH"]
    tris = sum(len(p.vertices) - 2 for o in ms for p in o.data.polygons)
    assert len(ms) == J["custo"]["malhas_unicas"] and tris == J["custo"]["tris_unicos"], (n, len(ms), tris)
    print("CONFERE", n, len(ms), "malhas", tris, "tris", len(bpy.data.materials), "material, erro", round(err, 4))
