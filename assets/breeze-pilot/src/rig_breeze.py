"""Rig, 8 s loop and VFX of the T01 Breeze. args: -- outdir [front|game|still:FRAME,FRAME...]
Root > Funnel_0..6 (sway, undulation: they carry every layer) > <Layer>_0..6 (spin of one layer), one bone per outer strip and per mouth tip.
Skins: build the skin meshes, call bind() with the same layer names, or only swap the atlas image."""
import bpy, sys, os, random
import numpy as np
from math import pi, sin, cos, tau, radians, tan
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_breeze as B
FPS, N = 30, 240  # frame N + 1 equals frame 1
NODES = [0, .7, 1.5, 2.3, 3.2, 4.3, 5.5]
# Whole turns per loop, clockwise seen from above: with this helix that makes every current climb.
TURNS = dict(Core=3, FlowLow=5, FlowHigh=4)
ARM = 4  # mouth tips
WISPS = [4, 5, 5, 6, 7, 3, 6]  # turns of each outer strip, order of the wisp list in build_breeze
OUTER = dict(GhostHigh=3, GhostLow=5, Threads=4)
smooth = B.ss


def fitted(p):
    """Same scale and shear that fit() gave the meshes."""
    p = np.array(p, float)
    for s, sh in B.FIT:
        k = p[2] / B.SIZE[2]
        p = np.array([p[0] * s[0] + sh[0] * k, p[1] * s[1] + sh[1] * k, p[2] * s[2]])
    return p


def frame_at(z):
    """Centre and axis of the funnel at design height z (the mouth leans)."""
    c = np.array([0, 0, z]) + B.spine(z)
    o, x, y = (fitted(B.tilt(c + np.array(d, float))) for d in ((0, 0, 0), (1, 0, 0), (0, 1, 0)))
    n = np.cross(x - o, y - o)
    return o, n / np.linalg.norm(n)


def wave(z, f):
    """Offset of the funnel at height z, frame f: two waves that travel up. Loops in N frames."""
    th, lag = tau * (f - 1) / N, z / 5.5 * tau * .8
    a = np.interp(z, [0, .7, 1.5, 3.2, 5.5], [.05, .13, .20, .22, .17])
    return np.array([a * (.8 * sin(2 * th - lag) + .45 * sin(th - .5 * lag + 1)), a * (.7 * cos(2 * th - lag + .5) + .45 * sin(th - .6 * lag))])


def height(co):
    """Design height of a point, following the lean of the mouth."""
    h = co[2]
    for _ in range(3):
        o, n = frame_at(min(5.5, max(0, h)))
        h += np.dot(co - o, n)
    return h


def bind(ob, layer, rig, only=None):
    """layer with one bone per node: blend by height. Otherwise a rigid bone. only = vertex range."""
    ids = range(len(ob.data.vertices)) if only is None else only
    nodes = [i for i in range(len(NODES)) if f'{layer}_{i}' in rig.data.bones]
    if not nodes:
        ob.vertex_groups.new(name=layer).add(list(ids), 1, 'REPLACE')
        return
    vg = {i: ob.vertex_groups.new(name=f'{layer}_{i}') for i in nodes}
    for v in ids:
        q = np.interp(height(np.array(ob.data.vertices[v].co)), [NODES[i] for i in nodes], nodes)
        a = min(int(q), nodes[-1])
        if q - a < 1:
            vg[a].add([v], 1 - (q - a), 'REPLACE')
        if q - a > 0:
            vg[a + 1].add([v], q - a, 'REPLACE')


def bone(eb, name, z, parent):
    b = eb.new(name)
    o, n = frame_at(z)
    b.head, b.tail = o, o + n * .35
    b.align_roll(Vector((0, -1, 0)))
    b.parent = parent
    return b


def make_rig(obs):
    arm = bpy.data.armatures.new('Breeze_Rig')
    rig = bpy.data.objects.new('Breeze_Rig', arm)
    B.COL.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')
    eb = arm.edit_bones
    root = eb.new('Root')
    root.head, root.tail = (0, 0, 0), (0, 0, .35)
    fun = [bone(eb, f'Funnel_{i}', z, root) for i, z in enumerate(NODES)]
    near = lambda z: fun[int(np.argmin([abs(z - q) for q in NODES]))]
    for layer, lo, hi in (('Core', 0, 6), ('FlowLow', 1, 5), ('FlowHigh', 3, 6)):
        for i in range(lo, hi + 1):
            bone(eb, f'{layer}_{i}', NODES[i], fun[i])
    wz = [3.75, 3.22, 2.55, 2.0, 1.25, 3.05, 2.25]
    for i, z in enumerate(wz):
        bone(eb, f'Wisp_{i}', z, near(z))
    for n, z in (('GhostHigh', 4.5), ('GhostLow', 2.3), ('Threads', 5.4), *((f'Arm_{i}', 5.2) for i in range(8))):
        bone(eb, n, z, near(z))
    bpy.ops.object.mode_set(mode='OBJECT')
    for k, layer in (('core', 'Core'), ('core_line', 'Core'), ('FlowLow', 'FlowLow'), ('FlowHigh', 'FlowHigh'), ('FlowLowEnds', 'FlowLow'), ('FlowHighEnds', 'FlowHigh')):
        bind(obs[k], layer, rig)
    for i in range(7):
        bind(obs['wisps'], f'Wisp_{i}', rig, range(63 * i, 63 * i + 63))
    assert len(obs['wisps'].data.vertices) == 63 * 7 and len(obs['ghost'].data.vertices) == 39 * 4 + 51 * 3
    # ghosts: two high arcs, echo of wisp 0 (high), echo of the low wisp, three threads on the lip
    for n, r in (('GhostHigh', range(0, 117)), ('GhostLow', range(117, 156)), ('Threads', range(156, 309))):
        bind(obs['ghost'], n, rig, r)
    for i in range(8):  # every mouth tip has its own bone; solid part and fading end share it
        bind(obs['rim'], f'Arm_{i}', rig, range(36 * i, 36 * i + 36))
        bind(obs['rimtips'], f'Arm_{i}', rig, range(21 * i, 21 * i + 21))
    assert len(obs['rim'].data.vertices) == 36 * 8 and len(obs['rimtips'].data.vertices) == 21 * 8
    for ob in obs.values():
        ob.parent = rig
        ob.modifiers.new('Rig', 'ARMATURE').object = rig
        w = [sum(g.weight for g in v.groups) for v in ob.data.vertices]
        assert max(abs(x - 1) for x in w) < 1e-4 and max(len(v.groups) for v in ob.data.vertices) <= 4, ob.name
    return rig


def spread():
    """Start angle of each outer strip in the loop (the rest pose keeps the sheet's look): least bunching on one side over all frames."""
    th, t = np.radians([185, 5, 178, -5, 183, 95, 268]), np.arange(0, N, 4) / N
    w, rnd = np.array([1, 1, 1, 1, .5, 1, 1]), np.random.default_rng(1)
    best = min((rnd.uniform(0, tau, 7) for _ in range(6000)),
               key=lambda p: np.abs((w * np.exp(1j * (th + p - tau * np.outer(t, WISPS)))).sum(1)).max())
    return np.degrees(best)


START = spread()


def animate(rig):
    P = rig.pose.bones
    for b in P:
        b.rotation_mode = 'XYZ'
    for i, z in enumerate(NODES):
        b = P[f'Funnel_{i}']
        inv = b.bone.matrix_local.to_3x3().inverted()
        for f in range(1, N + 2, 3):
            th, lag = tau * (f - 1) / N, z / 5.5 * tau * .8
            b.location = inv @ Vector((*wave(z, f), 0))
            k = radians(3.2) * z / 5.5
            b.rotation_euler = (k * sin(2 * th - lag), radians(7) * z / 5.5 * sin(2 * th - lag + 1), k * cos(th - lag))
            b.keyframe_insert('location', frame=f)
            b.keyframe_insert('rotation_euler', frame=f)
    turns = {b.name: TURNS[b.name.split('_')[0]] for b in P if b.name.split('_')[0] in TURNS}
    turns.update({f'Wisp_{i}': t for i, t in enumerate(WISPS)}, **OUTER)
    for n, t in turns.items():
        b = P[n]
        ph = START[int(n[5:])] if n[:5] == 'Wisp_' else 0
        for f in (1, N + 1):
            b.rotation_euler = (0, radians(ph) - tau * t * (f - 1) / N, 0)
            b.keyframe_insert('rotation_euler', index=1, frame=f)
    for i in range(7):  # each strip also breathes up and down on its own
        for f in range(1, N + 2, 3):
            P[f'Wisp_{i}'].location = (0, .13 * sin(tau * (1 + i % 2) * (f - 1) / N + i * 1.9), 0)
            P[f'Wisp_{i}'].keyframe_insert('location', index=1, frame=f)
    for i in range(8):  # mouth tips: common speed, but each one swings, lifts and nods in its own time
        b, w = P[f'Arm_{i}'], 1 + i % 3
        for f in range(1, N + 2, 3):
            q = tau * w * (f - 1) / N + i * 2.4
            b.rotation_euler = (radians(1.6) * sin(q + 1), -tau * ARM * (f - 1) / N + radians(7) * sin(q), 0)
            b.location = (0, .05 * sin(q + 2), 0)
            b.keyframe_insert('rotation_euler', frame=f)
            b.keyframe_insert('location', index=1, frame=f)
    rig.animation_data.action.name = 'Breeze_Idle_8s'


# ---------------------------------------------------------------- VFX, one plain object each (MeshPart moved by script)
def streak(name, comet, mat):
    """Unit-radius arc. Current: climbs along the body bands. Comet: head at the front of the clockwise motion, long fading tail. Both lean like the bands, a level one reads as a scratch across the body."""
    st = ([], [], [])
    span, slope, wmax = (radians(62), .24, .055) if comet else (radians(125), .34, .085)

    def path(s, k):
        a = span * s
        rad = np.array([cos(a), sin(a), 0])
        return B.lens(rad + np.array([0, 0, slope * (s - .5)]), np.array([0, 0, -1.]), rad, k, .01)
    B.ribbon(st, path, B.crescent(wmax, 1, .22 if comet else .5), 993 / 1024, 1023 / 1024, 14, (0, .5, 1))
    ob = B.mesh(name, *st, mat)
    if comet:
        for u in ob.data.uv_layers[0].data:
            s = 1 - u.uv[1]
            u.uv[1] = 1 - (.5 * s / .3 if s < .3 else .5 + .5 * (s - .3) / .7)
    return ob


def key(ob, f, alpha):
    ob.color = (1, 1, 1, alpha)
    for p in ('location', 'rotation_euler', 'scale'):
        ob.keyframe_insert(p, frame=f)
    ob.keyframe_insert('color', index=3, frame=f)


def lives(ob, n, phase, pose):
    """n lives per loop. pose(u, frame) sets the object at age u 0..1 and returns its alpha (0 at both ends, so the restart is unseen)."""
    for f in range(1, N + 2):
        u = (n * (f - 1) / N + phase) % 1
        key(ob, f, pose(u, f))


def effects(mat):
    rnd, out = random.Random(3), []
    base = {c: streak('Breeze_FX_' + ('Comet' if c else 'Current'), c, mat) for c in (False, True)}
    #        comet, z start, z end, gap to the body, turns in one life, lives per loop
    for i, (c, z0, z1, gap, turn, n) in enumerate([
            (0, .5, 2.6, .10, 1.3, 3), (0, 1.3, 3.7, .12, 1.2, 3), (0, 2.2, 4.7, .12, 1.1, 3), (0, 2.9, 5.1, .12, 1.0, 3), (0, .8, 3.2, .14, 1.4, 3),
            (1, .9, 2.3, .28, 1.5, 4), (1, 2.0, 3.4, .36, 1.3, 4), (1, 3.1, 4.6, .42, 1.1, 4), (1, 3.9, 5.2, .36, 1.0, 4)]):
        ob = base[bool(c)]
        if ob.name in [o.name for o in out]:
            ob = ob.copy()  # linked copy: same mesh asset
            B.COL.objects.link(ob)
        out.append(ob)
        a0 = rnd.random() * tau

        def pose(u, f):
            z = z0 + (z1 - z0) * u
            o, ax = frame_at(z)
            r = np.interp(z, [p[0] for p in B.OUTSIDE], [p[1] for p in B.OUTSIDE]) + B.ledge(np.interp(z, B.PROF[:B.no, 0], np.linspace(0, B.LIP, B.no))) + gap
            ob.location = (*(o[:2] + wave(z, f)), o[2])
            ob.rotation_euler = (Vector((0, 0, 1)).rotation_difference(Vector(ax)).to_matrix() @ Matrix.Rotation(a0 - tau * turn * u, 3, 'Z')).to_euler()
            ob.scale = (r, r, .55 + .45 * r)
            return .95 * smooth(0, .22, u) * (1 - smooth(.68, 1, u))
        lives(ob, n, i * .37, pose)
    return out


def puffs(cam):
    img = bpy.data.images.load(os.path.join(B.ROOT, 'textures', 'Breeze_Puff.png'))
    img.pack()
    mat = B.material('Breeze_Puff', img, blend=True)
    rnd, out, me = random.Random(8), [], []
    for i in range(9):
        if i < 4:
            u, v = i % 2 / 2, .5 - i // 2 / 2
            ob = B.mesh('Breeze_FX_Puff', [(-.5, -.5, 0), (.5, -.5, 0), (.5, .5, 0), (-.5, .5, 0)], [(0, 1, 2, 3)], [[(u, v), (u + .5, v), (u + .5, v + .5), (u, v + .5)]], mat)
            me.append(ob.data)
        else:
            ob = bpy.data.objects.new('Breeze_FX_Puff', me[i % 4])
            B.COL.objects.link(ob)
        ob.constraints.new('COPY_ROTATION').target = cam  # billboard, like every ParticleEmitter particle
        a0, r1, h, size = rnd.random() * tau, rnd.uniform(.75, 1.15), rnd.uniform(.35, .95), rnd.uniform(.26, .58)

        def pose(u, f):
            a, r = a0 - 1.9 * u ** .8, .25 + (r1 - .25) * u ** .7
            ob.location = (r * cos(a), r * sin(a), .10 + h * u ** 1.3)
            ob.scale = (size * (.35 + .65 * u ** .6),) * 3
            return .8 * smooth(0, .15, u) * (1 - smooth(.35, 1, u))
        lives(ob, 5, i / 9 * 2.0 + .07 * (i % 3), pose)
        out.append(ob)
    return out


def dust_arcs(mat):
    """Low curls of dust: each is born, widens around the foot, lifts and dissolves. Level arcs at different radii never cross in an X."""
    out, st = [], ([], [], [])

    def path(s, k):
        a = radians(120) * s
        rad = np.array([cos(a), sin(a), 0])
        return B.lens(rad + np.array([0, 0, .05 * s]), B.unit(np.array([0, 0, -1]) - rad * .9), rad, k, .02)
    B.ribbon(st, path, B.crescent(.24, 1.2, .5), *B.strip(4), 14, (0, .5, 1))
    for i in range(4):
        ob = B.mesh('Breeze_FX_DustArc', *st, mat) if not out else bpy.data.objects.new('Breeze_FX_DustArc', out[0].data)
        if out:
            B.COL.objects.link(ob)
        out.append(ob)

        def pose(u, f):
            r = .38 + .55 * u ** .8 + .05 * (i % 2)
            ob.location = (0, 0, .10 + .30 * u ** 1.4)
            ob.rotation_euler = (0, 0, i * 2.4 + 2.1 * (int(5 * (f - 1) / N + i / 4) % 5) - 2.2 * u)
            ob.scale = (r, r, .7 + .5 * u)
            return .9 * smooth(0, .25, u) * (1 - smooth(.5, .95, u))
        lives(ob, 5, i / 4, pose)
    return out


# ---------------------------------------------------------------- stage and output
def flat(name, col, alpha=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    e, o = t.nodes.new('ShaderNodeEmission'), t.nodes.new('ShaderNodeOutputMaterial')
    e.inputs[0].default_value = (*[(c / 255) ** 2.2 for c in col], 1)
    t.links.new(e.outputs[0], o.inputs[0])
    return m


def stage(game):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.eevee.taa_render_samples = 24
    sc.view_settings.view_transform = 'Standard'
    sc.render.fps, sc.frame_start, sc.frame_end = FPS, 1, N
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    w = bpy.data.worlds.new('W')
    sc.world = w
    w.use_nodes = True
    cam = sc.camera
    col = bpy.data.collections.new('Stage')
    sc.collection.children.link(col)
    B.COL, keep = col, B.COL
    ground = (108, 152, 84) if game else (140, 140, 140)
    # the world lights the toon ramp, so the backdrop is a camera-only colour
    nt = w.node_tree
    nt.nodes['Background'].inputs[0].default_value = (.35, .4, .46, 1)
    bg, mix, lp = nt.nodes.new('ShaderNodeBackground'), nt.nodes.new('ShaderNodeMixShader'), nt.nodes.new('ShaderNodeLightPath')
    bg.inputs[0].default_value = (*[(c / 255) ** 2.2 for c in ground], 1)
    nt.links.new(lp.outputs['Is Camera Ray'], mix.inputs[0])
    nt.links.new(nt.nodes['Background'].outputs[0], mix.inputs[1])
    nt.links.new(bg.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], nt.nodes['World Output'].inputs[0])
    disc = [(1.15 * cos(tau * i / 32), 1.15 * sin(tau * i / 32), -.02) for i in range(32)]
    B.mesh('Stage_Shadow', disc, [tuple(range(32))], [[(0, 0)] * 32], flat('Stage_Shadow', [c * .72 for c in ground]))
    if game:
        q = lambda x0, x1, y0, y1, z: ([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [(0, 1, 2, 3)], [[(0, 0)] * 4])
        B.mesh('Stage_Road', *q(-60, 60, 2.6, 6.4, -.06), flat('Stage_Road', (92, 96, 104)))
        for i in range(-6, 7):
            B.mesh('Stage_Line', *q(i * 3 - .7, i * 3 + .7, 4.42, 4.58, -.05), flat('Stage_Line', (226, 222, 205)))
    B.COL = keep
    az, el, dist, tz = (radians(-68), radians(36), 22, 2.8) if game else (radians(-90), radians(6), 21.5, 3.0)
    d = Vector((cos(az) * cos(el), sin(az) * cos(el), sin(el)))
    cam.data.angle = radians(38 if game else 32)
    cam.location = Vector((0, 0, tz)) + d * dist
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    sun = bpy.data.objects.new('Key', bpy.data.lights.new('Key', 'SUN'))
    sun.data.energy, sun.data.use_shadow = 2.6, False
    sun.rotation_euler = (cam.rotation_euler.to_matrix() @ Vector((-.35, .45, 1))).to_track_quat('Z', 'Y').to_euler()
    col.objects.link(sun)
    return sc


def loop_check(sc, obs):
    """Deformed meshes and FX at frame N + 1 must equal frame 1; reports how far the loop reaches outside the static box."""
    def snap(f):
        sc.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        out = []
        for o in obs:
            e = o.evaluated_get(dg)
            m = e.to_mesh()
            c = np.empty(len(m.vertices) * 3)
            m.vertices.foreach_get('co', c)
            out.append((np.array(e.matrix_world) @ np.c_[c.reshape(-1, 3), np.ones(len(c) // 3)].T).T[:, :3])
            e.to_mesh_clear()
        return out
    sc.frame_set(2)
    assert abs(bpy.data.objects['Breeze_Rig'].pose.bones['Core_0'].rotation_euler[1] + tau * TURNS['Core'] / N) < 1e-4, 'spin is not constant'
    a, b = snap(1), snap(N + 1)
    gap = max(np.abs(x - y).max() for x, y in zip(a, b))
    p = np.vstack([np.vstack(snap(f)) for f in range(1, N + 1, 8)])
    print('LOOP max gap', round(float(gap), 5), 'motion box', p.min(0).round(2), p.max(0).round(2))
    assert gap < 1e-3, 'loop does not close'
    sc.frame_set(1)


def clear_check(sc, obs):
    """All frames: the body currents stay outside the core and off each other (skirts excluded)."""
    from mathutils.bvhtree import BVHTree
    dg = bpy.context.evaluated_depsgraph_get()
    worst, cut, bad, hits = 9, 0, [], 0
    for f in range(1, N + 1):
        sc.frame_set(f)
        core = BVHTree.FromObject(obs['core'], dg)
        low, high = ([BVHTree.FromObject(obs[n + x], dg) for x in ('', 'Ends')] for n in ('FlowLow', 'FlowHigh'))
        hits += sum(len(a.overlap(b)) for a in low for b in high)
        for k in ('FlowLow', 'FlowHigh', 'FlowLowEnds', 'FlowHighEnds'):
            e = obs[k].evaluated_get(dg)
            m = e.to_mesh()
            pts = [m.vertices[i].co.copy() for i in range(len(m.vertices)) if i % 5 in (1, 2, 3)]
            pts += [p.center.copy() for p in m.polygons if all(i % 5 in (1, 2, 3) for i in p.vertices)]
            e.to_mesh_clear()
            for p in pts:
                o, w = frame_at(min(5.5, p.z))[0], wave(p.z, f)
                d = Vector((p.x - o[0] - w[0], p.y - o[1] - w[1], 0)).normalized()
                if core.ray_cast(p, d, 1.0)[0] is not None:
                    cut += 1
                    bad.append((round(core.find_nearest(p)[3], 3), f, k, round(p.z, 2)))
                h = core.ray_cast(p, -d, 1.0)
                worst = min(worst, h[3] if h[0] is not None else 9)
    print('CLEAR points under the core', cut, sorted(bad)[::-1][:8], 'FlowLow x FlowHigh contacts', hits, 'smallest gap', round(worst, 4))
    assert cut == 0 and hits == 0, 'a body current cuts the core'


def setup(game=None):
    """Model, rig, loop and VFX. game: None = no stage."""
    obs = B.build()
    print('FIT scale xy', np.prod([s for s, _ in B.FIT], 0).round(4))
    sc = bpy.context.scene
    cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam'))
    sc.collection.objects.link(cam)
    sc.camera = cam
    rig = make_rig(obs)
    animate(rig)
    fx = effects(bpy.data.materials['Breeze_PaintAlpha'])
    fx += dust_arcs(bpy.data.materials['Breeze_PaintAlpha'])
    dust = puffs(cam)
    for act in bpy.data.actions:  # new keys are Bezier, which would brake every spin at the loop point
        for fc in act.layers[0].strips[0].channelbags[0].fcurves:
            for k in fc.keyframe_points:
                k.interpolation = 'LINEAR'
    if game is not None:
        stage(game)
    print('BONES', len(rig.data.bones), 'FX tris', sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in fx), len(fx), 'puffs', len(dust))
    return sc, rig, obs, fx, dust


def main(out, mode):
    sc, rig, obs, fx, dust = setup(mode.startswith('game'))
    loop_check(sc, [*obs.values(), *fx])
    if mode == 'save':
        clear_check(sc, obs)
        for o in (o for o in bpy.data.objects):
            o.select_set(o == rig or o in obs.values())
        bpy.context.view_layer.objects.active = rig
        ex = os.path.join(B.ROOT, 'export')
        os.makedirs(ex, exist_ok=True)
        bpy.ops.export_scene.fbx(filepath=os.path.join(ex, 'Breeze_T01_Rig.fbx'), use_selection=True, object_types={'ARMATURE', 'MESH'}, add_leaf_bones=False,
                                 bake_anim=True, bake_anim_use_all_actions=False, bake_anim_use_nla_strips=False, bake_anim_step=1, bake_anim_simplify_factor=0, path_mode='COPY', embed_textures=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(ex, 'Breeze_T01_Rig.glb'), use_selection=True, export_animations=True, export_force_sampling=True)
        for o in bpy.data.objects:
            o.select_set(o in (fx[0], fx[5], fx[9]))
        for o in (fx[0], fx[5], fx[9]):
            o.animation_data_clear()
            o.matrix_world = Matrix()
        bpy.ops.export_scene.fbx(filepath=os.path.join(ex, 'Breeze_T01_FX.fbx'), use_selection=True, object_types={'MESH'}, bake_anim=False, path_mode='COPY', embed_textures=True)
        return
    frames = [int(x) for x in mode.split(':')[1].split(',')] if ':' in mode else range(1, N + 1)
    if mode in ('front', 'game'):
        sc.render.filepath = os.path.join(out, mode + '_')
        bpy.ops.render.render(animation=True)
        if mode == 'front':
            bpy.ops.wm.save_as_mainfile(filepath=os.path.join(B.ROOT, 'Breeze_T01.blend'))
        return
    for f in frames:
        sc.frame_set(f)
        sc.render.filepath = os.path.join(out, f"{mode.split(':')[0]}_{f:04d}.png")
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    av = sys.argv[sys.argv.index('--') + 1:]
    main(av[0], av[1])
