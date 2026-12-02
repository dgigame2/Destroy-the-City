# Recolor leve dos 3 modelos que estao no jogo: mesma malha e mesmos UVs, so muda a paleta.
# Gera <Nome>_Palette.png nesta pasta e renderiza "atual" e "recolor" lado a lado. Nao altera as cenas originais.
import bpy, math, os, re
from mathutils import Vector

ROOT = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\blender"
DIR = os.path.join(ROOT, "Recolor")
# ordem: DARK MID LIGHT INNER BROWN LEAF PALE GLOW1 HOT DUST DUST2 DEEP
NEW = {
    "StormTornado": "606C77 7E9BB2 C2CED7 4A5763 7A5C40 6FA03C EEF3F5 9FD4FF EAF8FF C8B596 A08A6A 38434E",
    "SuperTornado": "28243C 3A3562 5F5A94 1D1A30 7A5C40 5E8F3A 9894C6 45D6FF E2FAFF C8B596 A08A6A 131022",
    "Hurricane": "1A333A 285058 4B7F88 12262C 6B533C 4F7A33 A9D0D4 BBE9FC EAF8FF C4AD8B 8B7356 0A171B",
}
SCRIPTS = {"StormTornado": "storm_tornado.py", "SuperTornado": "super_tornado.py", "Hurricane": "hurricane.py"}
LAYOUT = (("StormTornado", -8.0, 4.5), ("SuperTornado", -0.6, 6.7), ("Hurricane", 7.4, 5.1))  # altura no jogo / 10

def palette(name, cols):
    rgb = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in cols]
    old = bpy.data.images.get(name + "_Recolor")
    if old: bpy.data.images.remove(old)
    img = bpy.data.images.new(name + "_Recolor", 8 * len(cols), 8, alpha=True)
    img.pixels = [v for y in range(8) for x in range(8 * len(cols)) for v in (*rgb[x // 8], 1)]
    img.filepath_raw = os.path.join(DIR, name + "_Palette.png"); img.file_format = "PNG"; img.save(); img.pack()
    return img

def recolored(mat, img, name):
    m = bpy.data.materials.get(name)
    if m: bpy.data.materials.remove(m)
    m = mat.copy(); m.name = name
    next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE").image = img
    return m

images = {}
for name, cols in NEW.items():
    cols = cols.split()
    src = open(os.path.join(ROOT, name, SCRIPTS[name]), encoding="utf-8").read()
    assert len(re.findall(r'"[0-9A-F]{6}"', re.search(r"COL = \[(.*?)\]", src).group(0))) == len(cols), name
    images[name] = palette(name, cols)

studio = open(os.path.join(ROOT, "SuperTornado", "studio_render.py"), encoding="utf-8").read()
studio = studio[studio.index("import bpy"):studio.index('for args in (("hero_34"')]
studio = studio.replace(r"assets\blender\SuperTornado", r"assets\blender\Recolor").replace('bpy.data.scenes["SuperTornado"]', 'bpy.data.scenes["Comparativo"]')
comp = bpy.data.scenes.get("Comparativo") or bpy.data.scenes.new("Comparativo")
for which in ("atual", "recolor"):
    for o in list(comp.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for name, x, game_h in LAYOUT:
        parts = [o for o in bpy.data.scenes[name].objects if o.type == "MESH" and not o.name.startswith("Studio_")]
        k = game_h / max(v.co.z for o in parts for v in o.data.vertices)
        for o in parts:
            c = o.copy(); c.parent = None; c.location = (x, 0, 0); c.scale = (k, k, k)
            if which == "recolor":
                c.data = o.data.copy()
                old = c.data.materials[0]
                c.data.materials[0] = recolored(old, images[name], name + ("_RGlow" if "Sparks" in o.name else "_RMat")) \
                    if not bpy.data.materials.get(name + ("_RGlow" if "Sparks" in o.name else "_RMat")) or bpy.data.materials[name + ("_RGlow" if "Sparks" in o.name else "_RMat")].users == 0 \
                    else bpy.data.materials[name + ("_RGlow" if "Sparks" in o.name else "_RMat")]
            comp.collection.objects.link(c)
    g = {}
    exec(studio, g)
    sc, cam = g["sc"], g["cam"]
    sc.render.resolution_x, sc.render.resolution_y = 1800, 900
    for layer in sc.view_layers:
        layer.update()
    pts = [o.matrix_world @ v.co for o in sc.objects if o.type == "MESH" and not o.name.startswith("Studio_") for v in o.data.vertices]
    e = math.radians(20); d = Vector((0, -math.cos(e), math.sin(e)))
    q = (-d).to_track_quat("-Z", "Y"); R, U = q @ Vector((1, 0, 0)), q @ Vector((0, 1, 0))
    target = Vector((0, 0, 3)); hx = 18 / cam.data.lens * .92; hy = hx / 2
    for _ in range(4):
        dist = max((p - target).dot(d) + max(abs((p - target).dot(R)) / hx, abs((p - target).dot(U)) / hy) for p in pts)
        xs = [(p - target).dot(R) / (dist - (p - target).dot(d)) for p in pts]; ys = [(p - target).dot(U) / (dist - (p - target).dot(d)) for p in pts]
        target += R * (max(xs) + min(xs)) / 2 * dist + U * (max(ys) + min(ys)) / 2 * dist
    cam.location = target + d * dist; cam.rotation_euler = q.to_euler()
    sc.render.filepath = os.path.join(DIR, "preview", which + ".png")
    bpy.ops.render.render(write_still=True, scene=sc.name)
result = {"active": bpy.context.window.scene.name}
