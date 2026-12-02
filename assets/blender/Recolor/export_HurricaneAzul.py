# Exporta so as pecas do tornado (sem o estudio): GLB, FBX, .blend e medidas por peca.
# Rodar depois de HurricaneAzul.py (e de studio_render.py, se quiser o .blend com o estudio).
import bpy, json, os

DIR = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender\Recolor"
sc = bpy.data.scenes["HurricaneAzul"]
for o in sc.objects:  # malhas orfas de execucoes anteriores deixam sufixo .001 no nome
    if o.type == "MESH" and o.name.startswith("HurricaneAzul_"):
        stale = bpy.data.meshes.get(o.name)
        if stale and stale.users == 0: bpy.data.meshes.remove(stale)
        o.data.name = o.name
win = bpy.context.window; before = win.scene; win.scene = sc
try:
    parts = [o for o in sc.objects if o.name.startswith("HurricaneAzul")]
    for o in sc.objects: o.select_set(o in parts)
    # GLB com um material so (como o Breeze): o brilho das faiscas vira Neon no Studio
    sparks = next(o for o in parts if o.name == "HurricaneAzul_Sparks")
    glow = sparks.data.materials[0]; sparks.data.materials[0] = bpy.data.materials["HurricaneAzul_Mat"]
    bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, "HurricaneAzul.glb"), export_format="GLB", use_selection=True, use_active_scene=True)
    sparks.data.materials[0] = glow
    bpy.ops.export_scene.fbx(filepath=os.path.join(DIR, "HurricaneAzul.fbx"), use_selection=True, object_types={"EMPTY", "MESH"},
                             apply_scale_options="FBX_SCALE_UNITS", path_mode="COPY", embed_textures=True, bake_anim=False)
finally:
    win.scene = before
bpy.data.libraries.write(os.path.join(DIR, "HurricaneAzul.blend"), {sc}, fake_user=True)

info = {}
for o in parts:
    if o.type != "MESH": continue
    lo = [min(v.co[i] for v in o.data.vertices) for i in range(3)]; hi = [max(v.co[i] for v in o.data.vertices) for i in range(3)]
    c = [(a + b) / 2 for a, b in zip(lo, hi)]; s = [b - a for a, b in zip(lo, hi)]
    # eixos do glTF (Y para cima), origem em (0,0,0)
    info[o.name] = {"origin": [0, 0, 0], "center": [round(c[0], 4), round(c[2], 4), round(-c[1], 4)],
                    "size": [round(s[0], 4), round(s[2], 4), round(s[1], 4)], "tris": len(o.data.polygons)}
with open(os.path.join(DIR, "HurricaneAzul_pieces.json"), "w") as f:
    json.dump(info, f, indent=1)

# autoconferencia: reimporta o GLB numa cena temporaria
tmp = bpy.data.scenes.new("_check"); win.scene = tmp
have = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(DIR, "HurricaneAzul.glb"))
new = [o for o in bpy.data.objects if o not in have]
check = {"meshes": sum(o.type == "MESH" for o in new), "tris": sum(len(o.data.polygons) for o in new if o.type == "MESH"),
         "origins_zero": all(o.matrix_world.translation.length < 1e-5 for o in new)}
for o in new: bpy.data.objects.remove(o, do_unlink=True)
win.scene = before; bpy.data.scenes.remove(tmp)
assert check["meshes"] == 7 and check["tris"] <= 3500 and check["origins_zero"], check
result = {"check": check, "files": {n: os.path.getsize(os.path.join(DIR, n)) for n in os.listdir(DIR) if os.path.isfile(os.path.join(DIR, n))},
          "scenes": [s.name for s in bpy.data.scenes], "active_scene": win.scene.name,
          "default_objects": [o.name for o in bpy.data.scenes["Scene"].objects]}
