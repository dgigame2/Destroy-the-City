# Redemoinho da succao da Vortex Slam: 3 bracos em espiral GROSSOS, com secao arredondada, faces chapadas
# e a mesma paleta (mesmos indices de UV) do tornado. Raio externo 10.
# Uso: blender --background --factory-startup --python build_swirl.py
import bpy, bmesh, math, os
from mathutils import Vector

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Recolor", "TornadoCinza_Palette.png")
COLORS = 12
DARK, MID, LIGHT, INNER, DEEP = 0, 1, 2, 3, 11
ARMS, STEPS, SWEEP = 3, 30, 3.6  # SWEEP = quanto cada braco gira (radianos)

# secao em unidades de meia-largura e altura: crista redonda, base chata
SECTION = [(1.0, .22), (.80, .66), (.38, .96), (-.12, 1.0), (-.62, .74), (-1.0, .26), (-.70, 0), (.72, 0)]
BAND = [LIGHT, MID, DARK, DARK, INNER, INNER, DEEP, DARK]  # as mesmas faixas do funil

bpy.ops.wm.read_factory_settings(use_empty=True)
verts, faces, cols = [], [], []
n = len(SECTION)
for k in range(ARMS):
    base = len(verts)
    for i in range(STEPS + 1):
        u = i / STEPS  # 0 = ponta de fora, 1 = ponta no centro
        a = k * math.tau / ARMS + SWEEP * u  # curva para dentro; o giro no jogo e no sentido do tornado
        e = Vector((math.cos(a), math.sin(a), 0))
        grow = max(math.sin(math.pi * u) ** .7, .015) if 0 < u < 1 else .015  # ponta fina nas duas pontas
        half, high = 1.75 * grow, 1.5 * grow
        r = 8.25 - 6.05 * u
        verts += [e * (r + s * half) + Vector((0, 0, z * high)) for s, z in SECTION]
    for i in range(STEPS):
        A, B = base + i * n, base + (i + 1) * n
        for s in range(n):
            q = (s + 1) % n
            faces.append((A + s, B + s, B + q, A + q))
            cols.append(BAND[s])
    faces.append(tuple(base + s for s in range(n))); cols.append(MID)
    faces.append(tuple(base + STEPS * n + s for s in range(n - 1, -1, -1))); cols.append(MID)

# 4 pontinhos invisiveis em raio 10: centralizam a caixa da malha (3 bracos deixariam o giro torto)
for ax, ay in ((10, 0), (-10, 0), (0, 10), (0, -10)):
    b = len(verts)
    verts += [Vector((ax, ay, .1)), Vector((ax + .001, ay, .1)), Vector((ax, ay + .001, .1)), Vector((ax, ay, .101))]
    for f in ((0, 2, 1), (0, 1, 3), (1, 2, 3), (2, 0, 3)):
        faces.append(tuple(b + v for v in f)); cols.append(MID)

me = bpy.data.meshes.new("Swirl")
me.from_pydata(verts, [], faces)
mat = bpy.data.materials.new("SwirlMat")
mat.use_nodes = True
nt = mat.node_tree
bsdf = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image, tex.interpolation = bpy.data.images.load(PALETTE), "Closest"
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = .62
me.materials.append(mat)
uv = me.uv_layers.new(name="UVMap")
for p, c in zip(me.polygons, cols):
    p.use_smooth = False
    for li in p.loop_indices:
        uv.data[li].uv = ((c + .5) / COLORS, .5)
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bmesh.ops.triangulate(bm, faces=bm.faces)
assert all(e.is_manifold for e in bm.edges), "malha aberta"
bm.to_mesh(me); bm.free()
swirl = bpy.data.objects.new("Swirl", me)
bpy.context.scene.collection.objects.link(swirl)
print("triangulos", len(me.polygons))
swirl.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, "Swirl.glb"), export_format="GLB", use_selection=True)
