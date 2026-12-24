import bpy, os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
exec(open(ROOT + "/qa/qa_test.py").read().split("# id -> (yaw,pitch")[0])
for n, views in (("O33_BabyDragon", [(90,5),(150,20)]), ("O32_Shark", [(55,0),(20,-15)]), ("O25_Helicopter", [(35,10)])):
    bpy.ops.wm.open_mainfile(filepath=f"{ROOT}/objects/{n}/{n}.blend")
    for i,(y,p) in enumerate(views): da.shoot(R + f"close_{n}_{i}.png", y, p, 640)
    if n != "O25_Helicopter":
        ms=[o for o in bpy.context.scene.objects if o.type=="MESH"]; body=tree(part("Body"))
        for o in ms:
            if not o.name.endswith("_Body"): print("GAP", o.name, len(tree(o).overlap(body)), round(min(body.find_nearest(v)[3] for v in world(o)),3))
