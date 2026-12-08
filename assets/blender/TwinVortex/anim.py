# Animacao de avaliacao (nao entra no export): orbita + giro de cada funil no proprio eixo + raios piscando.
import bpy, math, random
sc = bpy.data.scenes["TwinVortex"]
ob = {o.name: o for o in sc.objects}
TILT, OFF, C = .3, (4.4, 1.0, 0), (2.2, .5, 0)
def empty(n, loc, parent=None):
    e = bpy.data.objects.new(n, None); e.empty_display_type = "PLAIN_AXES"; e.location = loc
    sc.collection.objects.link(e)
    if parent:
        e.parent = parent; e.matrix_parent_inverse = parent.matrix_world.inverted()
    return e
bpy.context.view_layer.update()
orb = empty("Orbit", C); bpy.context.view_layer.update()
main = empty("SpinMain", (0, 0, 0), orb); sec = empty("SpinSec", OFF, orb)
bpy.context.view_layer.update()
def par(o, p):
    o.parent = p; o.matrix_parent_inverse = p.matrix_world.inverted()
for n in ("Outer", "Inner"): par(ob["TwinVortex_" + n], main)
par(ob["TwinVortex_Smoke"], sec)
for n in ("Base", "Debris", "Sparks"): par(ob["TwinVortex_" + n], orb)
sc.frame_start, sc.frame_end = 1, 120
def linear(o):
    for ly in o.animation_data.action.layers:
        for st in ly.strips:
            for cb in st.channelbags:
                for fc in cb.fcurves:
                    for kp in fc.keyframe_points: kp.interpolation = "LINEAR"
def spin(e, turns):
    e.rotation_euler = (0, 0, 0); e.keyframe_insert("rotation_euler", index=2, frame=1)
    e.rotation_euler = (0, 0, turns * math.tau); e.keyframe_insert("rotation_euler", index=2, frame=121)
    linear(e)
spin(orb, 1); spin(main, 3)
# funil menor gira em torno do proprio eixo inclinado
sec.rotation_mode = "AXIS_ANGLE"
ax = (math.sin(TILT), 0, math.cos(TILT))
sec.rotation_axis_angle = (0, *ax); sec.keyframe_insert("rotation_axis_angle", index=0, frame=1)
sec.rotation_axis_angle = (-3 * math.tau, *ax); sec.keyframe_insert("rotation_axis_angle", index=0, frame=121)
linear(sec)
# raios piscam, cada um no seu ritmo aleatorio (a malha Sparks e dividida por raio so aqui, no preview)
import json, bmesh
BOLTS = json.load(open("C:/Users/Win11-User/Documents/DisasterEvolution/assets/blender/TwinVortex/bolts.json"))
src = ob["TwinVortex_Sparks"]
rnd = random.Random(11)
for k, (f0, f1) in enumerate(BOLTS):
    me = src.data.copy(); me.name = "Bolt%d" % k
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not (f0 <= f.index < f1)], context="FACES")
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("Bolt%d" % k, me); sc.collection.objects.link(o)
    o.parent = orb; o.matrix_parent_inverse = orb.matrix_world.inverted()
    f = rnd.randint(1, 12); on = rnd.random() < .5
    while f <= 120:
        for p in ("hide_viewport", "hide_render"):
            setattr(o, p, not on); o.keyframe_insert(p, frame=f)
        f += rnd.randint(1, 4) if on else rnd.randint(3, 16); on = not on
    for ly in o.animation_data.action.layers:
        for st in ly.strips:
            for cb in st.channelbags:
                for fc in cb.fcurves:
                    for kp in fc.keyframe_points: kp.interpolation = "CONSTANT"
bpy.data.objects.remove(src, do_unlink=True)
sc.frame_set(1)
