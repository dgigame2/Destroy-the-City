# Cena "Comparativo": as 3 variantes lado a lado, na proporcao de altura do jogo (nivel 8, 12, 15).
import bpy, math, os
from mathutils import Vector

ROOT = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender"
studio = open(os.path.join(ROOT, "SuperTornado", "studio_render.py"), encoding="utf-8").read()
studio = studio[studio.index("import bpy"):studio.index('for args in (("hero_34"')]
studio = studio.replace(r"assets\blender\SuperTornado", r"assets\blender\Variantes").replace('bpy.data.scenes["SuperTornado"]', 'bpy.data.scenes["Comparativo"]')

comp = bpy.data.scenes.get("Comparativo") or bpy.data.scenes.new("Comparativo")
for o in list(comp.objects):
    bpy.data.objects.remove(o, do_unlink=True)
# altura no jogo = raio de dano x Height da forma (studs / 10)
for name, x, game_h in (("TornadoV2", -8.2, 4.5), ("SupertornadoV2", -1.2, 6.7), ("HurricaneV2", 7.6, 5.1)):
    parts = [o for o in bpy.data.scenes[name].objects if o.type == "MESH" and not o.name.startswith("Studio_")]
    k = game_h / max(v.co.z for o in parts for v in o.data.vertices)
    for o in parts:
        c = o.copy(); c.parent = None; c.location = (x, 0, 0); c.scale = (k, k, k); comp.collection.objects.link(c)
bpy.context.window_manager  # a cena ativa do usuario nao muda
g = {}
exec(studio, g)
sc, cam = g["sc"], g["cam"]
sc.render.resolution_x, sc.render.resolution_y = 1800, 900
bpy.context.view_layer.update()
for layer in sc.view_layers:
    layer.update()
pts = [o.matrix_world @ v.co for o in sc.objects if o.type == "MESH" and not o.name.startswith("Studio_") for v in o.data.vertices]
for name, el in (("comparativo_frente", 10), ("comparativo_jogo", 33)):
    e = math.radians(el); d = Vector((0, -math.cos(e), math.sin(e)))
    q = (-d).to_track_quat("-Z", "Y"); R, U = q @ Vector((1, 0, 0)), q @ Vector((0, 1, 0))
    target = Vector((0, 0, 3)); hx = 18 / cam.data.lens * .92; hy = hx / 2
    for _ in range(4):
        dist = max((p - target).dot(d) + max(abs((p - target).dot(R)) / hx, abs((p - target).dot(U)) / hy) for p in pts)
        xs = [(p - target).dot(R) / (dist - (p - target).dot(d)) for p in pts]; ys = [(p - target).dot(U) / (dist - (p - target).dot(d)) for p in pts]
        target += R * (max(xs) + min(xs)) / 2 * dist + U * (max(ys) + min(ys)) / 2 * dist
    cam.location = target + d * dist; cam.rotation_euler = q.to_euler()
    sc.render.filepath = os.path.join(ROOT, "Variantes", "preview", name + ".png")
    bpy.ops.render.render(write_still=True, scene=sc.name)
result = "ok"
