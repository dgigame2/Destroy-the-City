# Troca o disco ciano da base por duas rajadas finas (uma por funil), direto na cena "TwinVortex".
# Rodar DEPOIS de twinvortex.py, studio_render.py e anim.py. O .glb/.fbx do jogo nao e regerado aqui.
import bpy, bmesh, math
from mathutils import Vector

sc = bpy.data.scenes["TwinVortex"]
ob = {o.name: o for o in sc.objects}
bpy.context.window.scene = sc
sc.frame_set(1)  # a matriz do Orbit muda com o frame: calcular tudo no 1
for n in ("Gust_Large", "Gust_Small", "GroundSpinSec"):
    if n in sc.objects: bpy.data.objects.remove(sc.objects[n], do_unlink=True)
ob = {o.name: o for o in sc.objects}
OFF = (4.4, 1.0, 0)
COL = ["2B3640", "4A5663", "7A8793", "7C8892", "A9B4BD", "1E2832", "EAF3F6", "29D3D9", "1C8FA0", "7A5A3C", "2F6B3A", "2F9BFF", "D8F1FF"]
MAIND, MAINM, MAINH, SECD, SECL, CORE, FOAM, TURQ, TURQD, WOOD, LEAF, BOLT, BOLTH = range(len(COL))

# 1) backup escondido da base original (fora do render e do export) e remocao da base visivel
base = ob.pop("TwinVortex_Base", None)
bk = bpy.data.collections.get("Backup_Ground") or bpy.data.collections.new("Backup_Ground")
if bk.name not in sc.collection.children: sc.collection.children.link(bk)
if base:
  copy = base.copy(); copy.data = base.data.copy(); copy.name = "Backup_Ground_Base"; copy.data.name = "Backup_Ground_Base"
  for c in list(copy.users_collection): c.objects.unlink(copy)
  bk.objects.link(copy)
  bk.hide_render = True; bk.hide_viewport = True
  bpy.context.view_layer.layer_collection.children["Backup_Ground"].exclude = True
  bpy.data.objects.remove(base, do_unlink=True)

# 2) empty de giro do chao do funil menor (vertical, no mesmo ritmo do funil)
orb = ob["Orbit"]
gs = bpy.data.objects.new("GroundSpinSec", None); gs.empty_display_type = "PLAIN_AXES"; gs.location = OFF
sc.collection.objects.link(gs); gs.parent = orb; bpy.context.view_layer.update(); gs.matrix_parent_inverse = orb.matrix_world.inverted()
gs.rotation_euler = (0, 0, 0); gs.keyframe_insert("rotation_euler", index=2, frame=1)
gs.rotation_euler = (0, 0, -3 * math.tau); gs.keyframe_insert("rotation_euler", index=2, frame=121)
for ly in gs.animation_data.action.layers:
    for st in ly.strips:
        for cb in st.channelbags:
            for fc in cb.fcurves:
                for kp in fc.keyframe_points: kp.interpolation = "LINEAR"

# 3) rajada: caminho polar em volta da ponta, secao de 6 lados achatada, apontada nas duas pontas
SEC = [(-.6, 0), (.6, 0), (1, .35), (.6, 1), (-.6, 1), (-1, .35)]
def gust(name, parent, a0, sweep, r0, r1, wmax, thmax, rise, n=26):
    pts = []
    for i in range(n + 1):
        u = i / n
        a = a0 + sweep * u
        r = r0 + (r1 - r0) * u ** 1.25
        pts.append(Vector((r * math.cos(a), r * math.sin(a), .03 + rise * u ** 2.8)))
    def wid(u):
        g = (u / .6) ** .8 if u < .6 else math.cos((u - .6) / .4 * math.pi / 2) ** .6
        return wmax * g * (1 + .1 * math.sin(3 * math.pi * u))
    me = bpy.data.meshes.new(name); bm = bmesh.new(); uv = bm.loops.layers.uv.new("UVMap")
    rings = []
    for i, p in enumerate(pts):
        if i in (0, n): rings.append([bm.verts.new(p)]); continue
        u = i / n
        T = (pts[i + 1] - pts[i - 1]).normalized()
        inward = Vector((-p.x, -p.y, 0)); side = inward - T * inward.dot(T)
        if side.length < 1e-4: side = Vector((0, 0, 1)).cross(T)
        side.normalize(); up = T.cross(side).normalized()
        if up.z < 0: up = -up
        w = wid(u) / 2; th = thmax * math.sin(math.pi * u) ** .6
        rings.append([bm.verts.new(p + side * (x * w) + up * (y * th)) for x, y in SEC])
    def face(vs, ci):
        f = bm.faces.new(vs)
        for l in f.loops: l[uv].uv = ((ci + .5) / len(COL), .5)
    for i in range(n):
        A, B = rings[i], rings[i + 1]; u = i / n
        if len(A) == 1:
            for k in range(6): face([A[0], B[(k + 1) % 6], B[k]], MAINH)
        elif len(B) == 1:
            for k in range(6): face([A[k], A[(k + 1) % 6], B[0]], MAINH)
        else:
            for k in range(6):
                ci = TURQ if (k == 2 and u > .2) else (SECL if k == 3 else MAINH)
                face([A[k], A[(k + 1) % 6], B[(k + 1) % 6], B[k]], ci)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me); bm.free()
    me.materials.append(bpy.data.materials["TwinVortex_Mat"])
    o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); o.parent = parent
    for p in me.polygons: p.use_smooth = False
    return o

D = 5.2  # diametro da boca do funil grande
gust("Gust_Large", ob["SpinMain"] if "SpinMain" in ob else bpy.data.objects["SpinMain"], math.radians(60), math.radians(90), 4.6, .9, D * .05, .1, .64)
gust("Gust_Small", gs, math.radians(40), math.radians(-60), 3.0, .55, D * .6 * .05, .06, .38)
sc.frame_set(1)
