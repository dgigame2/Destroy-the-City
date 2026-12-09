# Rajada da Vortex Slam: UM anel liso e fechado, com a mesma secao chanfrada, as mesmas faces chapadas e a
# mesma paleta (mesmos indices de UV) das fitas do tornado (StormTornado/storm_tornado.py).
# Uso: blender --background --factory-startup --python build_gust.py
import bpy, math, os
from mathutils import Vector

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Recolor", "TornadoCinza_Palette.png")
COLORS = 12
DARK, MID, LIGHT, INNER, PALE = 0, 1, 2, 3, 6
SEGMENTS = 64

bpy.ops.wm.read_factory_settings(use_empty=True)
verts, faces, cols = [], [], []

# secao (distancia do centro, altura): crista redonda por fora, descendo ate o chao por dentro
SECTION = [(10.0, .30), (9.92, .72), (9.62, 1.02), (9.15, 1.08), (8.55, .86), (7.80, .52), (7.10, .22),
           (7.75, .12), (9.00, .02), (9.70, .06)]
BAND = [LIGHT, LIGHT, LIGHT, MID, MID, DARK, INNER, INNER, DARK, MID]

n = len(SECTION)
for i in range(SEGMENTS):
    a = i / SEGMENTS * math.tau
    verts += [Vector((r * math.cos(a), r * math.sin(a), z)) for r, z in SECTION]
for i in range(SEGMENTS):
    A, B = i * n, (i + 1) % SEGMENTS * n
    for s in range(n):
        q = (s + 1) % n
        faces.append((A + s, B + s, B + q, A + q))
        cols.append(BAND[s])

def thread(a0, span, r, z, w):  # fio de vento claro, solto do anel (nao atravessa nada)
    steps, base = 20, len(verts)
    for i in range(steps + 1):
        u = i / steps
        a = a0 + span * u
        t = max(math.sin(math.pi * u) ** .8, .04) if 0 < u < 1 else .04
        e = Vector((math.cos(a), math.sin(a), 0))
        p = e * r + Vector((0, 0, z))
        verts.extend([p + Vector((0, 0, w * t)), p + e * w * t, p - e * w * .6 * t])
    for i in range(steps):
        A, B = base + i * 3, base + (i + 1) * 3
        for s in range(3):
            q = (s + 1) % 3
            faces.append((A + s, B + s, B + q, A + q))
            cols.append(PALE)
    faces.append((base, base + 1, base + 2)); cols.append(PALE)
    end = base + steps * 3
    faces.append((end, end + 2, end + 1)); cols.append(PALE)

for k in range(3):
    thread(k * math.tau / 3, 1.6, 10.75, .75, .13)

me = bpy.data.meshes.new("Gust")
me.from_pydata(verts, [], faces)
img = bpy.data.images.load(PALETTE)
mat = bpy.data.materials.new("GustMat")
mat.use_nodes = True
nt = mat.node_tree
bsdf = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image, tex.interpolation = img, "Closest"
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = .62
me.materials.append(mat)
uv = me.uv_layers.new(name="UVMap")
for p, c in zip(me.polygons, cols):
    p.use_smooth = False
    for li in p.loop_indices:
        uv.data[li].uv = ((c + .5) / COLORS, .5)
import bmesh
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
bmesh.ops.triangulate(bm, faces=bm.faces)
assert all(e.is_manifold for e in bm.edges), "malha aberta"
bm.to_mesh(me); bm.free()
scene = bpy.context.scene
ring = bpy.data.objects.new("Gust", me)
scene.collection.objects.link(ring)
print("triangulos", len(me.polygons))

bpy.ops.object.select_all(action="DESELECT")
ring.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, "Gust.glb"), export_format="GLB", use_selection=True)

# previa: o anel em volta do proprio funil, para comparar
bpy.ops.import_scene.gltf(filepath=os.path.join(DIR, "StormTornado", "StormTornado.glb"))
for o in scene.objects:
    if o.type == "MESH" and o != ring:
        for slot in o.material_slots:
            if slot.material and "Glow" not in slot.material.name:
                slot.material = mat
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
cam.location = (0, -24, 19)
cam.rotation_euler = (Vector((0, 0, 1.5)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 45
scene.camera = cam
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3
sun.rotation_euler = (math.radians(45), math.radians(25), 0)
scene.collection.objects.link(sun)
bpy.ops.mesh.primitive_plane_add(size=60)
ground = bpy.data.materials.new("Grass")
ground.use_nodes = True
gb = next(x for x in ground.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
gb.inputs["Base Color"].default_value = (.18, .52, .1, 1)
bpy.context.object.data.materials.append(ground)
world = bpy.data.worlds.new("W")
scene.world = world
world.use_nodes = True
bg = next(x for x in world.node_tree.nodes if x.type == "BACKGROUND")
bg.inputs["Color"].default_value = (.6, .72, .85, 1)
bg.inputs["Strength"].default_value = .8
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1400, 900
scene.render.filepath = os.path.join(DIR, "preview", "rajada.png")
bpy.ops.render.render(write_still=True)
