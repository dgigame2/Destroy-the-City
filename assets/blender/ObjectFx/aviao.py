# Voo do Plane (BOMBING RUN): mergulho por trás do tornado, passada rasante soltando bombas e subida inclinada.
# x = caminho (0 a 1, alvos perto de 0,5), z = altura em tamanhos do avião acima dos telhados. Saída: aviao.json + Aviao.blend
import bpy, json, os, math
HERE = os.path.dirname(os.path.abspath(__file__)); FPS = 30; END = 96
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.fps = FPS; S.frame_end = END
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "..", "Plane.glb")); parts = list(bpy.context.scene.objects)
fly = bpy.data.objects.new("Voo", None); S.collection.objects.link(fly); fly.rotation_mode = "XYZ"
for o in parts:
    if o.parent is None: o.parent = fly
#        s     caminho altura nariz inclinação guinada
KEYS = [(0.00, 0.00, 2.10, -10, -26, 9), (0.45, 0.17, 1.35, -20, -34, 6), (0.85, 0.325, .74, -9, 10, 0), (1.10, 0.41, .66, 2, 5, -1), (1.60, 0.565, .66, 3, -4, 1), (1.95, 0.665, .78, 14, 6, 0), (2.40, 0.79, 1.45, 26, 34, -5), (3.17, 1.00, 3.1, 24, 52, -12)]
for t, x, z, pitch, roll, yaw in KEYS:
    f = 1 + t * FPS; fly.location = (x * 10, 0, z); fly.rotation_euler = [math.radians(v) for v in (roll, -pitch, yaw)]
    fly.keyframe_insert("location", frame=f); fly.keyframe_insert("rotation_euler", frame=f)
for c in fly.animation_data.action.layers[0].strips[0].channelbags[0].fcurves:
    for k in c.keyframe_points: k.interpolation = "BEZIER"; k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED"
    c.update()
rows = []
for f in range(1, END + 1, 3):
    S.frame_set(f); p = fly.location; r = fly.rotation_euler; rows.append([round(v, 3) for v in (p.x / 10, p.z, -r.y, r.x, r.z)])
json.dump({"fps": 10, "rows": rows}, open(os.path.join(HERE, "aviao.json"), "w"), separators=(",", ":")); bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "Aviao.blend"), compress=True)
