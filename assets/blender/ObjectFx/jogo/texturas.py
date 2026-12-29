# Desenhos de partícula feitos com as bolhas de animacoes/base.py: Po_2x2.png (poeira branca, 4 formas) e Fogo_4x4.png (bola que esfria e vira fumaça).
import sys, os; J = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(J, "..", "animacoes"))
from base import *
CAM.location = (0, 0, 30); CAM.data.type = "ORTHO"; CAM.data.ortho_scale = 2.9
w = bpy.data.worlds.new("w"); S.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .5
s = bpy.data.lights.new("Sol", "SUN"); s.energy = 1.7; o = obj("Sol", s); o.rotation_euler = (math.radians(-38), math.radians(25), 0)
S.render.engine = "BLENDER_EEVEE"; S.render.film_transparent = True; S.render.resolution_x = S.render.resolution_y = 256; S.view_settings.view_transform = "Standard"; S.render.image_settings.color_mode = "RGBA"; T = os.environ["TMPOUT"]
def cluster(kind, i):
    r = random.Random(i * 7 + 1); out = []
    for k in range(6):
        a = k * 2.4 + i; R = .0 if k == 0 else .5; m = BALLS[k % 4] if kind == "fogo" else mesh("p", blob(20 + i * 6 + k), paint("ffffff", 1, .12), True); q = obj("b", m); q.location = (math.cos(a) * R, math.sin(a) * R, -k * .05); q.scale = (r.uniform(.42, .58) if k else .72,) * 3; q.rotation_euler = (r.uniform(0, 6),) * 3; out.append((q, a, R))
    return out
def shot(name): S.render.filepath = os.path.join(T, name); bpy.ops.render.render(write_still=True)
for i in range(4): c = cluster("po", i); shot(f"po{i}.png"); [bpy.data.objects.remove(q) for q, _, _ in c]
c = cluster("fogo", 0)
for f in range(16):
    u = f / 15
    for k, (q, a, R) in enumerate(c):
        g = .62 + .5 * smooth(u * 1.5); q.location = (math.cos(a + u * .8) * R * g * 1.25, math.sin(a + u * .8) * R * g * 1.25, -k * .05); q.scale = ((.72 if k == 0 else .5) * g * max(.03, 1 - max(0, u - .5) / .5 * .72),) * 3; q.rotation_euler = (u * 1.5 + k,) * 3; q.color = (.93 - .8 * u, clamp((u - .7) * 1.6), 0, 1)
    shot(f"fogo{f:02d}.png")
