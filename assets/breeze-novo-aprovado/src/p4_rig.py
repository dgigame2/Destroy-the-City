"""Fase 4: o mesmo tornado com três rigs, lado a lado.
A armature: tudo numa malha com 6 bones na espinha. B pivôs: camadas presas em vazios, cada um com seu giro.
C procedural: rajadas que sobem pelo funil (piloto). blender -b -P p4_rig.py [-- save]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from piloto import *
import piloto as PI, tempfile, shutil

reset()
bpy.context.scene.eevee.taa_render_samples = 12
ground((108, 142, 84))
for k in ('dust', 'bits'):
    PI.ON[k] = 0
C = build()
pose(C, 0)
s, SEC = bpy.context.scene, 4.0
solid = [o for o in C if o['fam'] in FAMILIES and o.color[3] > .5]
core = [o for o in C if o['fam'] == 'Nucleo']


def frozen(o, dx, name):
    me = o.data.copy()
    me.transform(o.matrix_basis)
    n = obj(name, me)
    n.location.x = dx
    return n


# A: uma malha só, 6 bones; giro igual para tudo, curva suave
bpy.ops.object.select_all(action='DESELECT')
fa = [frozen(o, 0, 'A') for o in solid + core]
for o in fa:
    o.select_set(True)
bpy.context.view_layer.objects.active = fa[0]
bpy.ops.object.join()
A = bpy.context.object
arm = obj('Rig_A', bpy.data.armatures.new('Rig_A'))
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
N = 6
for i in range(N):
    b = arm.data.edit_bones.new(f'Espinha_{i}')
    b.head, b.tail = (0, 0, i * H / N), (0, 0, (i + 1) * H / N)
    if i:
        b.parent, b.use_connect = arm.data.edit_bones[f'Espinha_{i - 1}'], True
bpy.ops.object.mode_set(mode='OBJECT')
for i in range(N):
    g = A.vertex_groups.new(name=f'Espinha_{i}')
    for v in A.data.vertices:
        w = max(0, 1 - abs(v.co.z / H * N - .5 - i))
        if (i == 0 and v.co.z / H * N < .5) or (i == N - 1 and v.co.z / H * N > N - .5):
            w = 1
        if w > 0:
            g.add([v.index], w, 'REPLACE')
A.parent = arm
A.modifiers.new('Armature', 'ARMATURE').object = arm
arm.location.x = -11
for b in arm.pose.bones:
    b.rotation_mode = 'XYZ'

# B: camadas por família + faixa de altura, cada uma com pivô próprio
piv = {}
for o in solid + core:
    h = 0 if o in core else min(int((o.matrix_basis.to_scale().z / H) * 3), 2)
    key = (o['fam'], h)
    if key not in piv:
        e = bpy.data.objects.new(f'Pivo_{key[0]}_{h}', None)
        s.collection.objects.link(e)
        piv[key] = e
    frozen(o, 0, f'B_{o.name}').parent = piv[key]
TURNS = dict(Fundo=2, Aro=2, Coroa=2, Larga=2, Media=3, Gancho=4, Dentro=3, Nucleo=2)

cx = {o.name: 11 for o in C}
tmp = tempfile.mkdtemp()
n = int(SEC * FPS)
camera('front')
s.camera.location, s.camera.data.angle = (0, -44, 9), np.radians(42)
s.render.resolution_x, s.render.resolution_y = 960, 400
for f in range(n + 1):
    t = f / FPS
    w = tau * t / SEC
    for i, b in enumerate(arm.pose.bones):
        b.rotation_euler = (.06 * sin(w - i * .8), (tau * 2 * t / SEC if i == 0 else .10 * sin(w * 2 - i * .3) * .3), .06 * cos(w - i * .8))
        b.keyframe_insert('rotation_euler', frame=f)
    for (fam, h), e in piv.items():
        c = wave(.25 + .3 * h, t)
        e.location = (c[0], c[1], 0)
        e.rotation_euler = (0, 0, tau * TURNS[fam] * t / SEC)
        e.keyframe_insert('location', frame=f)
        e.keyframe_insert('rotation_euler', frame=f)
    if f == n:
        break
    pose(C, t, foot=(11, 0))
    s.frame_set(f)
    s.render.image_settings.media_type = 'IMAGE'
    s.render.image_settings.file_format = 'PNG'
    s.render.filepath = f'{tmp}/{f:04d}.png'
    bpy.ops.render.render(write_still=True)
os.makedirs(f'{ROOT}/renders/videos', exist_ok=True)
video(tmp, f'{ROOT}/renders/videos/R_comparacao_rigs.mp4')
shutil.rmtree(tmp)
s.frame_start, s.frame_end = 0, n - 1
for o in C:
    bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=f'{ROOT}/prototipos/rigs_armature_e_pivos.blend', compress=True)
print('RESULT rigs')
