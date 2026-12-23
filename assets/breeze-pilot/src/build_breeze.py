"""Builds the T01 Breeze model. Blender units = Roblox studs of assets/skills/Breeze.rbxmx.
Pivot = foot (0,0,0), Z up. Run through render_views.py or directly to only save the .blend."""
import bpy, os, math
import numpy as np
from math import pi, sin, cos, tau
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
SIZE = np.array([4.9410, 4.1470, 5.8204])  # union of the 6 MeshParts of the in-game Breeze
LIP, ARMS = .60, 4
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))

# profile (z, r): outside up to the crest, over the lip, then down the open mouth
OUTSIDE = [(0, .06), (.3, .125), (.7, .20), (1.2, .30), (1.7, .38), (2.2, .47), (2.8, .63), (3.4, .92), (3.9, 1.16),
           (4.35, 1.31), (4.72, 1.41), (5.0, 1.54), (5.2, 1.70), (5.31, 1.755), (5.39, 1.69)]
INSIDE = [(5.41, 1.57), (5.33, 1.46), (5.10, 1.31), (4.7, 1.12), (4.2, .90), (3.7, .67), (3.2, .45), (2.8, .26), (2.5, .005)]


def catmull(pts, n):
    p = np.array([2 * np.array(pts[0]) - pts[1], *pts, 2 * np.array(pts[-1]) - pts[-2]], float)
    out = []
    for u in np.linspace(0, len(pts) - 1, n):
        i = min(int(u), len(pts) - 2)
        f = u - i
        a, b, c, d = p[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


NP = 500
no = int(NP * LIP)
_q = catmull(OUTSIDE + INSIDE, 1500)
_s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(_q, axis=0), axis=1))]
_crest = _s[round(len(OUTSIDE) / (len(OUTSIDE + INSIDE) - 1) * 1499)]
ARC = np.r_[np.linspace(0, _crest, no), np.linspace(_crest, _s[-1], NP - no + 1)[1:]]  # t = 0..LIP outside, LIP..1 inside
PROF = np.stack([np.interp(ARC, _s, _q[:, 0]), np.interp(ARC, _s, _q[:, 1])], 1)
_d = np.gradient(PROF, axis=0)
_len = np.linalg.norm(_d, axis=1)
NRM = np.stack([-_d[:, 1], _d[:, 0]], 1) / _len[:, None]  # (z, r) outward normal
_t = np.linspace(0, 1, NP)
PITCH = np.interp(_t, [0, .12, .25, .5, LIP, .72, 1], [3.6, 3.3, 2.8, 2.4, 2.4, 1.7, 1.5])  # rad per unit of length along the meridian
TWIST = np.r_[0, np.cumsum(PITCH[1:] * _len[1:])]
TWIST -= TWIST[no]  # phase zero at the crest
at = lambda arr, t: np.interp(t, _t, arr)


_sp = catmull([(0, 0), (-.09, .06), (-.05, -.06), (.17, -.22), (.25, -.17), (.03, .08), (-.03, .02), (0, 0)], 200)
_sz = catmull([(z, 0) for z in (0, .5, 1.0, 1.65, 2.3, 3.4, 4.5, 5.4)], 200)[:, 0]


def spine(z):
    """S-bend of the body read off the front view of the sheet."""
    return np.array([np.interp(z, _sz, _sp[:, 0]), np.interp(z, _sz, _sp[:, 1]), 0])


def tilt(p):
    """The mouth leans a little towards the front, like the sheet."""
    p[2] += .10 * (.5 * p[0] + .85 * p[1]) * ss(3.4, 5.2, p[2])
    return p


def skin(phase, t, off=0.0, out=0.0):
    """Point on the funnel. phase = angle at the crest, off = lift along the normal, out = plain radial push."""
    z, r = at(PROF[:, 0], t) + off * at(NRM[:, 0], t), at(PROF[:, 1], t) + off * at(NRM[:, 1], t) + out
    th = phase + at(TWIST, t)
    return tilt(np.array([r * cos(th), r * sin(th), z]) + spine(z))


def mesh(name, verts, faces, uvs, mat, smooth_angle=50):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    uv = me.uv_layers.new(name='UVMap')
    i = 0
    for f in uvs:
        for c in f:
            uv.data[i].uv = c
            i += 1
    me.materials.append(mat)
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.set_sharp_from_angle(angle=math.radians(smooth_angle))
    ob = bpy.data.objects.new(name, me)
    COL.objects.link(ob)
    return ob


V = lambda along: 1 - (.002 + .996 * along)  # atlas row 0 is the top of the image


FS, LIFT = [0, .17, .34, .51, .68, .85, 1], [0, .26, .52, .77, .95, 1.0, 0]

SPLIT = [0, .62, 1.0, 0, .62, 1.0, 0]


def ledge(t):
    """Tallest a core band can get at t: the step that breaks the silhouette. Gone at the lip, which stays one clean ring."""
    return (.02 + .125 * at(PROF[:, 1], t)) * ss(0, .06, t) * (1 - .93 * ss(LIP - .06, LIP - .01, t)) * (1 - ss(.85, 1, t))


def band(q, t):
    """Band coordinate q (0..ARMS) -> phase and lift. The currents wander, swell and fade, so it never reads as a screw thread."""
    u = q / ARMS * tau
    ph = u + (.30 * sin(u + t * 15) + .13 * sin(2 * u - t * 23 + 1)) * tau / ARMS
    a = int(q + 1e-6)
    top = ss(.40, .47, t) * (1 - ss(LIP - .02, LIP, t))  # near the mouth every band splits into two overlapping currents
    lift = np.interp(q - a, FS, LIFT) * (1 - top) + np.interp(q - a, FS, SPLIT) * top
    return ph, lift * ledge(t) * (.68 + .32 * sin(a * 2.4 + t * 19))


# denser where the radius is large, so the mouth stays round
_dens = np.cumsum((.95 + PROF[:, 1]) * PITCH * (1 + 1.1 * np.exp(-((_t - LIP - .03) / .08) ** 2)) * np.interp(_t, [.7, .85, 1], [1, .5, .35]))
ROWS = np.interp(np.linspace(_dens[0], _dens[-1], 77), _dens, _t)


def split(vs, q, uv, mid=None):
    """Quad to two triangles, over the diagonal that passes closest to the real surface point `mid` (else the shorter one)."""
    a, b, c, d = q
    ac, bd = ((np.linalg.norm(vs[i] - vs[j]) if mid is None else np.linalg.norm((vs[i] + vs[j]) / 2 - mid)) for i, j in ((a, c), (b, d)))
    if ac <= bd:
        return [(a, b, c), (a, c, d)], [[uv[0], uv[1], uv[2]], [uv[0], uv[2], uv[3]]]
    return [(a, b, d), (b, c, d)], [[uv[0], uv[1], uv[3]], [uv[1], uv[2], uv[3]]]


def core(mat, fs=FS[:-1], ts=ROWS):
    segs = len(ts) - 1
    cols = [(a, f) for a in range(ARMS) for f in fs]
    vs, fc, uv = [], [], []
    for t in ts:
        for a, f in cols:
            ph, lift = band(a + f, t)
            vs.append(skin(ph, t, lift))
    n = len(cols)
    for j in range(segs):
        for i in range(n):
            k = (i + 1) % n
            a, f = cols[i]
            g = cols[k][1] or 1.0
            u0, u1 = ((a % 3) + f) / 6 + .0012, ((a % 3) + g) / 6 - .0012
            tm = (ts[j] + ts[j + 1]) / 2
            pm, lm = band(a + (f + g) / 2, tm)
            f2, u2 = split(vs, (j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i),
                           [(u0, V(ts[j])), (u1, V(ts[j])), (u1, V(ts[j + 1])), (u0, V(ts[j + 1]))], skin(pm, tm, lm))
            fc += f2
            uv += u2
    ob = mesh('Breeze_Core', vs, fc, uv, mat, 180)
    nr = []  # analytic normals: funnel plus the relief of the bands, free of the noise of long skewed triangles
    for t in ts:
        for a, f in cols:
            th = band(a + f, t)[0] + at(TWIST, t)
            n, r = np.array([at(NRM[:, 1], t), at(NRM[:, 0], t)]), max(.1, at(PROF[:, 1], t))
            g = np.interp(f, FS, [.9, 1.4, 1.4, 1.3, .8, -.6, -.6]) * ledge(t) * ARMS / tau
            m = n + g * at(PITCH, t) * np.array([-n[1], n[0]])  # up the meridian the band index falls
            v = np.array([cos(th), sin(th), 0]) * m[0] + np.array([0, 0, m[1]]) - g / r * np.array([-sin(th), cos(th), 0])
            nr.append(v / np.linalg.norm(v))
    ob['nrm'] = [c for v in nr for c in v]
    ob['line'] = [min(1, .3 + at(PROF[:, 1], t) / .7) * (1 - .9 * ss(LIP - .13, LIP - .045, t)) for t in ts for _ in cols]  # thin line on the thin tail, none left where it stops under the lip
    return ob


def ribbon(store, path, width, u0, u1, segs, across, cut=(0, 1)):
    """Crescent strip, open section (MeshPart.DoubleSided shows both sides). path(s, width) -> one point per entry of across (0..1). cut = part of the length to build."""
    vs, fc, uv = store
    b, n = len(vs), len(across)
    for i in range(segs + 1):
        x = cut[0] + (cut[1] - cut[0]) * i / segs
        k = width(x)
        vs += path(x, k)
    U = [u0 + (u1 - u0) * x for x in across]
    for i in range(segs):
        for q in range(n - 1):
            a, d = b + i * n + q, b + i * n + q + 1
            v0, v1 = (V(cut[0] + (cut[1] - cut[0]) * (i + o) / segs) for o in (0, 1))
            f2, u2 = split(vs, (a, a + n, d + n, d), [(U[q], v0), (U[q], v1), (U[q + 1], v1), (U[q + 1], v0)])
            fc += f2
            uv += u2


def lens(c, w, o, k, h):
    return [c - w * k / 2, c + o * h, c + w * k / 2]


def crescent(wmax, p=.8, skew=.5, tip=.004):
    """Fullest at `skew`, long thin tips."""
    def w(s):
        x = s / skew / 2 if s < skew else .5 + (s - skew) / (1 - skew) / 2
        return tip + (wmax - tip) * max(0, sin(pi * x)) ** p
    return w


strip = lambda k: ((512 + 96 * k + 6) / 1024, (512 + 96 * k + 90) / 1024)
unit = lambda v: v / np.linalg.norm(v)


def sheet(store, ends, phase, tm, span, wmax, e, kind):
    """Current that peels off the body along the flow lines: over the highest core step from end to end (the layers spin at different speeds), only the skirts go in.
    store = opaque middle half, ends = outer quarters, which dissolve (atlas alpha): a lifted opaque end hangs as a flap in profile."""
    mid = at(TWIST, tm)

    def path(s, k):
        tw = mid + math.radians(span) * (s - .5)
        t = np.interp(tw, TWIST, _t)
        b = max(0, sin(pi * s)) ** .7
        out = []
        for x, y in ((-1, None), (-1, .1), (-.15, .85), (1, 1), (.85, None)):  # None = skirt sunk into the core, no gap from any side
            u = np.interp(at(ARC, t) - x * k / 2, ARC, _t)
            top = ledge(u) + .07 + (y or 0) * b * e
            out.append(skin(phase + tw - at(TWIST, u), u, top - (top + .02) * ss(.02, .2, min(s, 1 - s)) if y is None else top))  # closed before the fade lets it show
        return out
    u = (.30, .30, .48, .97, .88)  # upper face off the dark edge of the paint
    ribbon(store, path, crescent(wmax, 1.8), *strip(kind), 6, u, (.25, .75))
    for cut in ((0, .25), (.75, 1)):
        ribbon(ends, path, crescent(wmax, 1.8), *strip(kind), 3, u, cut)


def tip(store, th, reach, dz, wmax, span, u, segs=16, gap=.04, hook=0., cut=(0, 1)):
    """Pinwheel tip of the mouth: free point at angle th and height dz over the lip, dips by `hook` on its way (a C from the side), sinks into the lip."""
    tb = LIP - .035
    rb, zb = at(PROF[:, 1], tb), at(PROF[:, 0], tb)

    def path(s, k):
        a = math.radians(th + span * s)
        rad = np.array([cos(a), sin(a), 0])
        lim = 1 / math.hypot(cos(a) / (SIZE[0] / 2), sin(a) / (SIZE[1] / 2))
        q = 1 - max(0, 1 - s / .8) ** 1.7
        r = lim * reach * (1 - q) + (rb + gap) * q - .12 * ss(.7, 1, s)
        c = tilt(rad * r + np.array([0, 0, zb + .03 + dz * max(0, 1 - s / .75) ** 1.3 - hook * sin(pi * min(1, s / .85)) ** 1.5]))
        return lens(c, unit(rad * .9 + np.array([0, 0, -.44])), unit(rad * .44 + np.array([0, 0, .9])), k, .12 * k)
    ribbon(store, path, crescent(wmax, 1.0, .5), *u, segs, (0, .5, 1), cut)


def wisp(store, th, z, reach, wmax, span=160, rise=.5, u=None, segs=20, free=False, thick=.04, flat=1.3):
    """Crescent around the funnel: fullest and furthest at angle th, both ends start inside the body. free = just follows the orbit."""
    def path(s, k):
        f = math.radians(span) * (s - .5)
        a = math.radians(th) + f
        zz = z + rise * sin(f)  # tilted ring: opens into a round C at the sides instead of a sharp fold
        body = .84 * np.interp(zz, [p[0] for p in OUTSIDE], [p[1] for p in OUTSIDE])
        r = reach - .08 * (1 - sin(pi * s)) if free else body + (reach - body) * max(0, sin(pi * s)) ** .8
        rad = np.array([cos(a), sin(a), 0])
        c = rad * r + np.array([0, 0, zz]) + spine(zz)
        return lens(c, unit(np.array([0, 0, -1]) - rad * flat), unit(np.array([0, 0, flat]) - rad), k, thick * min(1, k / wmax))
    ribbon(store, path, crescent(wmax, 1.15), *(u or strip(3)), segs, (0, .5, 1))


# ---------------------------------------------------------------- materials
def material(name, img, blend=False, outline=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    N.clear()
    out = N.new('ShaderNodeOutputMaterial')
    em = N.new('ShaderNodeEmission')
    if outline:
        em.inputs[0].default_value = (*[(c / 255) ** 2.2 for c in (78, 112, 143)], 1)
        m.use_backface_culling = True
        L.new(em.outputs[0], out.inputs[0])
        return m
    tex = N.new('ShaderNodeTexImage')
    tex.image = img
    # soft toon light: half-lambert bands, never darker than what Roblox ambient gives
    dif = N.new('ShaderNodeBsdfDiffuse')
    s2r = N.new('ShaderNodeShaderToRGB')
    rp = N.new('ShaderNodeValToRGB')
    e = rp.color_ramp.elements
    e[0].position, e[0].color = .0, (.46, .60, .78, 1)
    e[1].position, e[1].color = .85, (1, 1, 1, 1)
    mix = N.new('ShaderNodeMix')
    mix.data_type, mix.blend_type = 'RGBA', 'MULTIPLY'
    mix.inputs[0].default_value = 1
    L.new(dif.outputs[0], s2r.inputs[0])
    L.new(s2r.outputs[0], rp.inputs[0])
    L.new(tex.outputs[0], mix.inputs[6])
    L.new(rp.outputs[0], mix.inputs[7])
    L.new(mix.outputs[2], em.inputs[0])
    if blend:
        tr = N.new('ShaderNodeBsdfTransparent')
        ms = N.new('ShaderNodeMixShader')
        inf, mul = N.new('ShaderNodeObjectInfo'), N.new('ShaderNodeMath')  # object colour alpha = MeshPart.Transparency, used by the fades
        mul.operation = 'MULTIPLY'
        L.new(tex.outputs[1], mul.inputs[0])
        L.new(inf.outputs['Alpha'], mul.inputs[1])
        L.new(mul.outputs[0], ms.inputs[0])
        L.new(tr.outputs[0], ms.inputs[1])
        L.new(em.outputs[0], ms.inputs[2])
        L.new(ms.outputs[0], out.inputs[0])
        m.surface_render_method = 'BLENDED'
        m.use_transparency_overlap = True
    else:
        L.new(em.outputs[0], out.inputs[0])
    return m


def hull(ob, w, mat, keep):
    """Inverted hull. Plain mesh with reversed faces, so it works in Roblox (back faces are culled there).
    keep(vertex index) drops what never makes a silhouette."""
    me = ob.data
    n = len(me.vertices)
    co, no = np.empty(n * 3), np.empty(n * 3)
    me.vertices.foreach_get('co', co)
    me.vertices.foreach_get('normal', no)
    k = np.array([ob['line'][i] if 'line' in ob else 1 for i in range(n)])
    v = co.reshape(-1, 3) + no.reshape(-1, 3) * w * k[:, None]
    fc = [tuple(reversed(p.vertices)) for p in me.polygons if all(keep(i) for i in p.vertices)]
    used = sorted({i for f in fc for i in f})
    new = {o: i for i, o in enumerate(used)}
    return mesh(ob.name + '_Outline', v[used], [tuple(new[i] for i in f) for f in fc], [[(0, 0)] * 3 for _ in fc], mat, 180)


def apply_fit(o, s, sh):
    for v in o.data.vertices:
        k = v.co.z / SIZE[2]
        v.co = (v.co.x * s[0] + sh[0] * k, v.co.y * s[1] + sh[1] * k, v.co.z * s[2])


def fit_like(o):
    for s, sh in FIT:
        apply_fit(o, s, sh)


def fit(obs):
    """Exact in-game bounds. Shear grows with height, so the foot stays on the pivot."""
    def pts():
        return np.vstack([np.array([v.co for v in o.data.vertices]) for o in obs])
    global FIT
    FIT = []
    for _ in range(30):
        p = pts()
        lo, hi = p.min(0), p.max(0)
        s, sh = SIZE / (hi - lo), np.zeros(3)
        s[2] = SIZE[2] / hi[2]
        sh[:2] = -(hi + lo)[:2] / 2 / SIZE[2] * 1.3
        FIT.append((s, sh))
        for o in obs:
            apply_fit(o, s, sh)
    p = pts()
    assert np.allclose(p.max(0) - p.min(0), SIZE, atol=2e-3) and abs(p[:, 2].min()) < 2e-3, 'bounds differ from the in-game Breeze'
    print('FIT last scale', s.round(5), 'bounds', pts().min(0).round(4), pts().max(0).round(4))


def build():
    global COL
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    COL = bpy.data.collections.new('Breeze')
    sc.collection.children.link(COL)
    img = bpy.data.images.load(os.path.join(ROOT, 'textures', 'Breeze_Atlas.png'))
    img.pack()
    solid, alpha = material('Breeze_Paint', img), material('Breeze_PaintAlpha', img, blend=True)
    fade1 = material('Breeze_PaintFade', img, blend=True)  # one-sided (MeshPart.DoubleSided off): transparent back faces would draw over the front
    fade1.use_backface_culling = True
    line = material('Breeze_Line', None, outline=True)
    obs = {}
    obs['core'] = core(solid)

    A = 360 / ARMS
    for name, rows in (('FlowLow', [(.55, .145, 165, .28, .04, 2), (2.35, .215, 165, .34, .05, 0), (.95, .285, 155, .40, .05, 2)]),
                       ('FlowHigh', [(3.1, .425, 155, .44, .06, 0), (1.75, .485, 150, .42, .06, 2)])):
        st, ends = ([], [], []), ([], [], [])
        for ph, tm, span, w, e, k in rows:
            sheet(st, ends, math.radians(ph * A), tm, span, w, e, k)
        obs[name] = mesh('Breeze_' + name, *st, solid)
        obs[name + 'Ends'] = mesh(f'Breeze_{name}Ends', *ends, fade1)

    st, fade = ([], [], []), ([], [], [])
    for i, a in enumerate([  # tip angle, reach, tip height over the lip, width, span, dip
        (8, 1.0, .34, .24, 92, .14), (52, .97, -.26, .20, 80, 0), (90, .99, -.48, .25, 92, -.05), (139, 1.0, .28, .23, 88, .16),
        (178, 1.0, -.60, .28, 100, 0), (218, .97, -.18, .20, 76, .05), (262, .99, .36, .20, 88, .20), (319, 1.0, -.50, .27, 95, 0)]):
        opt = dict(gap=.03 + .05 * (i % 2), hook=a[5])  # neighbours overlap, so they need different depths
        tip(st, *a[:5], strip(3), segs=11, cut=(1 / 3, 1), **opt)
        tip(fade, *a[:5], strip(1), segs=6, cut=(0, 1 / 3), **opt)  # free third, dissolves towards the point
    obs['rimtips'] = mesh('Breeze_RimTips', *fade, alpha)
    obs['rim'] = mesh('Breeze_RimArms', *st, solid)

    st = ([], [], [])
    for a in [  # th, z, reach, width, span, rise
        (185, 3.75, 1.95, .38, 165, .85), (5, 3.22, 1.60, .32, 128, .50), (178, 2.55, 1.24, .30, 165, .55),
        (-5, 2.0, 1.04, .26, 155, .42), (183, 1.25, .68, .15, 160, .26),
        (95, 3.05, 1.42, .28, 150, .55), (268, 2.25, 1.10, .24, 130, .38)]:
        wisp(st, *a)
    obs['wisps'] = mesh('Breeze_Wisps', *st, solid)

    st = ([], [], [])
    g = (993 / 1024, 1023 / 1024)
    for a in [(178, 4.6, 2.15, .15, 90, .5), (3, 4.45, 2.05, .15, 80, .45), (183, 3.72, 2.08, .08, 60, .85), (-3, 2.0, 1.15, .07, 60, .42)]:
        wisp(st, *a, g, segs=12, thick=.01, free=True)
    for a in [(35, .93, .12, .06, 150), (155, .92, .04, .06, 150), (285, .94, .08, .06, 150)]:  # fine threads tangent to the lip
        tip(st, *a, g)
    obs['ghost'] = mesh('Breeze_Ghost', *st, alpha)

    fit(list(obs.values()))
    low = core(line, ts=ROWS[ROWS < LIP - .04])  # only what makes the silhouette
    fit_like(low)
    obs['core_line'] = hull(low, .048, line, lambda i: True)
    obs['core_line'].name = obs['core_line'].data.name = 'Breeze_Core_Outline'
    bpy.data.objects.remove(low)
    core_me = obs['core'].data
    core_me.normals_split_custom_set_from_vertices(np.array(obs['core']['nrm']).reshape(-1, 3))
    del obs['core']['nrm']
    for k in ('FlowLow', 'FlowHigh', 'FlowLowEnds', 'FlowHighEnds'):  # same round shading as the body, the facets of the long triangles would flash while turning
        me = obs[k].data
        out = sum((p.center.x * p.normal.x + p.center.y * p.normal.y) * p.area for p in me.polygons)
        if out < 0:  # Blender and Roblox light a double-sided face by its winding
            me.flip_normals()
        nr = []
        for v in obs[k].data.vertices:
            t, d = np.interp(v.co.z, PROF[:no, 0], _t[:no]), np.array(v.co) - spine(v.co.z)
            nr.append((*(d[:2] / np.linalg.norm(d[:2]) * at(NRM[:, 1], t)), at(NRM[:, 0], t)))
        obs[k].data.normals_split_custom_set_from_vertices(nr)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs.values()}
    print('TRIS', tris, sum(tris.values()))
    return obs


if __name__ == '__main__':
    build()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, 'Breeze_T01.blend'))
