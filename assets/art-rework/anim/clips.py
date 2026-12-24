"""Clip data for the 33 Objects (pure Python, no bpy). Consumed by gen.py.

Keys are [t, x, y, z]: pos in model units, rot in degrees (XYZ), scale multiplier. Linear interpolation.
All values are offsets from the model file pose (rest), in the part's own local frame, about its pivot.
"""
import math

CLIPS = {}
FPS = 30


def clip(oid, duration, loop=False, parts=None, events=(), parents=None, idle=None, **extra):
    CLIPS[oid] = dict(fps=FPS, duration=duration, loop=loop, parts=parts or {}, events=list(events),
                      parents=parents or {}, idle=idle, **extra)


def sample_key(keys, t):
    for (a, va), (b, vb) in zip(keys, keys[1:]):
        if a <= t <= b:
            return va + (vb - va) * (t - a) / (b - a)
    return keys[-1][1]


BAKE_HZ = 15


def ease(keys, loop):
    """bake a monotone cubic (PCHIP) through the keys: no overshoot, no corners. 2-key tracks (spins) stay linear."""
    if len(keys) < 3:
        return keys
    t = [k[0] for k in keys]
    cols = []
    for c in range(1, len(keys[0])):
        v = [k[c] for k in keys]
        h = [b - a for a, b in zip(t, t[1:])]
        d = [(b - a) / w for a, b, w in zip(v, v[1:], h)]

        def slope(i, j):  # incoming segment i, outgoing segment j
            if d[i] * d[j] <= 0:
                return 0.0
            w1, w2 = 2 * h[j] + h[i], h[j] + 2 * h[i]
            return (w1 + w2) / (w1 / d[i] + w2 / d[j])

        m = [0.0] + [slope(i - 1, i) for i in range(1, len(v) - 1)] + [0.0]
        if loop:
            m[0] = m[-1] = slope(len(d) - 1, 0)
        cols.append((v, m))
    out = []
    for i, (a, b) in enumerate(zip(t, t[1:])):
        n = max(1, round((b - a) * (BAKE_HZ if b - a < 1 else 6)))
        for s_ in range(n):
            u = s_ / n
            row = [round(a + (b - a) * u, 4)]
            for v, m in cols:
                row.append(round((2 * u**3 - 3 * u**2 + 1) * v[i] + (u**3 - 2 * u**2 + u) * (b - a) * m[i]
                                 + (-2 * u**3 + 3 * u**2) * v[i + 1] + (u**3 - u**2) * (b - a) * m[i + 1], 4))
            out.append(row)
    return out + [keys[-1]]


def rx(*k): return [[t, v, 0, 0] for t, v in k]
def ry(*k): return [[t, 0, v, 0] for t, v in k]
def rz(*k): return [[t, 0, 0, v] for t, v in k]
def us(*k): return [[t, v, v, v] for t, v in k]          # uniform scale
def aim(*k): return [[t, v] for t, v in k]               # 0 = own place, 1 = on the contact
def P(**k): return k
def spin(axis, d, deg): return {"x": rx, "y": ry, "z": rz}[axis]((0, 0), (d, deg))
def wheels(names, d, deg=360): return {n: P(rot=spin("x", d, deg)) for n in names}
def flash(t, part, color="#FFFFFF", dur=0.2, strength=None, colors=None):
    e = dict(t=t, name="flash", part=part, color=color, dur=dur)
    if strength: e["strength"] = strength          # blend over the part's own colors, never a full repaint
    if colors: e["colors"] = colors                # only these palette entries glow
    return e
def hit(t, contact=1, detail=True): return dict(t=t, name="hit", contact=contact, detail=detail)
def fx(t, kind, dur, part=None, offset=(0, 0, 0), contact=None):
    return dict(t=t, name="fx", kind=kind, dur=dur, part=part, offset=list(offset), contact=contact)


W4 = ("WheelFL", "WheelBL", "WheelFR", "WheelBR")

# ================= 12 attacks (one-shot; root returns to the orbit point) =================

# Hydrant: valve turns, front cap pushes out, water from the front outlet, recoil.
clip("O05", 2.29, parts=dict(
    root=P(rot=[[0, 0, 0, 0], [.2, -8, 0, -26], [.45, -18, 0, 8], [.62, 16, 0, 0], [.8, -17, 0, 0], [1.25, -12, 0, 0],
                [1.75, -4, 0, 0], [2.29, 0, 0, 0]],
           scale=[[0, 1, 1, 1], [.2, .97, .97, 1.03], [.45, 1.14, 1.14, .82], [.62, .94, .94, 1.1], [.9, 1, 1, 1]],
           pos=[[0, 0, 0, 0], [.45, 0, .15, -.1], [.75, 0, .5, .1], [1.25, 0, .3, 0], [2.29, 0, 0, 0]]),
    Valve=P(rot=rz((0, 0), (.45, 150), (.7, 240), (1.75, 240), (2.2, 0), (2.29, 0))),
    CapFront=P(pos=[[0, 0, 0, 0], [.35, 0, 0, 0], [.6, 0, -.18, 0], [1.75, 0, -.18, 0], [2.1, 0, 0, 0]],
               rot=ry((0, 0), (.35, 0), (.7, 120), (1.75, 120), (2.1, 0)))),
    events=[fx(.55, "water", 1.2, part="CapFront", offset=(0, -.3, 0), contact=1), hit(.8),
            fx(1.9, "drop", .25, part="CapFront", offset=(0, -.3, 0))], impact=.8)

# Plane: nose up + bank, wide high arc over the contacts, long return.
clip("O09", 3.58, parts=dict(
    root=P(pos=[[t, x, y, z] for t, x, y, z in zip(                       # one continuous oval, x +-4.5
               (0, .35, .55, .95, 1.4, 1.9, 2.5, 3.58), (0, 0, -1.8, -4.5, 0, 4.5, 1.0, 0),
               (0, .3, .6, 0, -3.0, -1.0, 1.4, 0), (0, .4, .9, 2.3, 3.8, 3.0, 1.2, 0))],
           rot=[[0, 0, 0, 0], [.35, -16, 8, -30], [.95, -8, 14, 0], [1.4, 4, 0, 60], [1.9, 4, -14, 0],
                [2.5, 0, -8, -60], [3.58, 0, 0, 0]]),
    Propeller=P(rot=spin("y", 3.58, 3240))),
    events=[fx(.6, "trail", 2.0, offset=(-1.9, .2, 0)), fx(.6, "trail", 2.0, offset=(1.9, .2, 0)),
            hit(1.4, 1), hit(1.4, 2), hit(1.4, 3)], impact=1.4)

# Crane: boom yaws, hook lifts the load (cable shortens), load drops on the contact. Load = O17_Crane_Load.
_lift = .42
_lift = .6
_top = .8476                                        # cable pivot z = boom tip


def _pend(z, lift_keys, swing):
    """pos keys that swing a part (pivot height z) around the cable top, plus the lift."""
    d, out = z - _top, []
    dense = ease([[t, v] for t, v in swing], False)      # angle first, then the arc, so parts stay rigid
    for t, deg in dense:
        a, up = math.radians(deg), sample_key(lift_keys, t)
        out.append([t, 0, round(-(d + up) * math.sin(a), 4), round((d + up) * math.cos(a) - d, 4)])
    return out


_up = [(0, 0), (.45, 0), (.85, _lift), (.95, _lift), (1.2, _lift), (1.45, -.1), (1.9, 0), (2.79, 0)]
_sw = [(0, 0), (.25, -16), (.45, 20), (.7, -18), (.95, 12), (1.15, 0), (1.45, 22), (1.75, -18), (2.05, 12),
       (2.35, -6), (2.79, 0)]
_load_sw = [(0, 0), (.25, -16), (.45, 20), (.7, -18), (.95, 12), (1.15, 0), (2.79, 0)]
_load_up = [(0, 0), (.45, 0), (.85, _lift), (2.0, _lift), (2.79, 0)]
clip("O17", 2.79, parts=dict(
    root=P(rot=rz((0, 0), (.45, -12), (2.0, -12), (2.79, 0))),
    Boom=P(rot=rz((0, 0), (.45, 42), (.95, 52), (1.9, 48), (2.79, 0))),
    Cable=P(rot=rx(*_sw), scale=[[0, 1, 1, 1], [.45, 1, 1, 1], [.85, 1, 1, .42], [.95, 1, 1, .42], [1.2, 1, 1, .42],
                                 [1.45, 1, 1, 1.1], [1.65, 1, 1, .94], [1.9, 1, 1, 1], [2.79, 1, 1, 1]]),
    Hook=P(rot=rx(*_sw), pos=_pend(.9677, _up, _sw)),
    Load=P(rot=rx(*_load_sw), scale=us((0, 0), (.3, 0), (.45, 1), (1.55, 1), (1.8, 0), (2.79, 0)),
           pos=_pend(-1.214, _load_up, _load_sw),
           aim=aim((0, 0), (.95, 0), (1.1, .2), (1.25, .55), (1.4, 1), (1.8, 1), (1.81, 0)))),
    parents=dict(Cable="Boom", Hook="Boom", Load="Boom"),
    events=[hit(1.4), fx(1.4, "dust", .5, contact=1)], impact=1.4,
    extraModels={"Load": "O17_Crane_Load"})

# Cargo Ship: bow rises, containers lift clear of the deck and arc to the contacts, then reappear on deck.
def _box(i, up, t0, land):
    return P(
        pos=[[0, 0, 0, 0], [.6, 0, 0, 0], [t0, 0, 0, up], [(t0 + land) / 2, 0, 0, up + 1.4], [land, 0, 0, 0]],
        aim=aim((0, 0), (t0, 0), ((t0 + land) / 2, .4), (land, 1), (2.45, 1), (2.46, 0)),
        rot=[[0, 0, 0, 0], [t0, 0, 0, 0], [land, 0, 0, 90 if i != 2 else -90], [2.45, 0, 0, 0]],
        scale=us((0, 1), (land, 1), (land + .15, 0), (2.5, 0), (2.9, 1)))


clip("O18", 3.58, parts=dict(
    root=P(rot=[[0, 0, 0, 0], [.6, -12, 4, 0], [1.15, -10, -3, 0], [1.5, 5, 3, 0], [2.05, -5, -3, 0],
                [2.75, 3, 2, 0], [3.58, 0, 0, 0]],
           pos=[[0, 0, 0, 0], [1.15, 0, 0, 0], [1.4, 0, .25, -.1], [2.75, 0, 0, 0]]),
    Cargo1=_box(1, 1.1, .95, 1.6), Cargo2=_box(2, 1.3, 1.1, 1.82), Cargo3=_box(3, 1.3, 1.25, 2.05),
    Propeller=P(rot=spin("y", 3.58, 1440))),
    events=[hit(1.6, 1), hit(1.82, 2), hit(2.05, 3)], impact=1.6)

# Skyscraper: slight tilt, top segments peel off and fall on the contacts; tower base stays.
def _seg(t0, land, up):
    return P(
        pos=[[0, 0, 0, 0], [.65, 0, 0, 0], [t0, 0, 0, up], [(t0 + land) / 2, 0, 0, up + .7], [land, 0, 0, 0]],
        aim=aim((0, 0), (t0, 0), ((t0 + land) / 2, .35), (land, 1), (2.4, 1), (2.41, 0)),
        rot=[[0, 0, 0, 0], [t0, 0, 0, 0], [land, 40, 25, 0], [2.4, 0, 0, 0]],
        scale=us((0, 1), (land, 1), (land + .15, 0), (2.45, 0), (2.7, 1)))


clip("O24", 3.5, parts=dict(
    root=P(rot=rx((0, 0), (.65, -7), (1.2, 8), (2.05, 4), (2.7, -2), (3.5, 0)),
           pos=[[0, 0, 0, 0], [.65, 0, 0, .15], [1.2, 0, 0, -.15], [2.0, 0, 0, 0]]),
    Seg3=_seg(1.0, 1.55, 1.0), Seg2=_seg(1.12, 1.76, 1.2), Seg1=_seg(1.25, 1.98, 1.35)),
    events=[flash(.3, "Base", "#D9FBFF", .35), flash(1.0, "Base", "#8FE8FF", .2),
            hit(1.55, 1), hit(1.76, 2), hit(1.98, 3), fx(1.55, "dust", .4, contact=1),
            fx(1.76, "dust", .4, contact=2), fx(1.98, "dust", .4, contact=3)], impact=1.55)

# Helicopter: hover, short nose-down dash, one abstract burst, opposite tilt, hover back.
clip("O25", 3.0, parts=dict(
    root=P(pos=[[0, 0, 0, 0], [.25, 0, 0, .2], [.55, 0, .6, .15], [1.2, -1.5, -1.0, 1.4], [1.7, 1.4, -2.0, 1.2],
                [2.3, 1.0, -.4, .7], [2.65, 0, 0, -.1], [3.0, 0, 0, 0]],
           aim=aim((0, 0), (1.2, 0), (1.7, .25), (2.3, .1), (3.0, 0)),
           rot=[[0, 0, 0, 0], [.55, -15, 0, 12], [1.15, 20, -12, -30], [1.7, 12, 14, 34], [2.25, -14, 6, -10],
                [2.65, 4, 0, 5], [3.0, 0, 0, 0]]),
    Rotor=P(rot=spin("z", 3.0, 2160)), TailRotor=P(rot=spin("x", 3.0, 2880))),
    events=[fx(.7, "trail", .9, offset=(0, 1.8, 0)), fx(1.1, "beam", .2, offset=(0, -1.6, -.5), contact=1),
            hit(1.2)], impact=1.2)

# Jet: pull back, fast suspended arc, short return.
clip("O26", 2.29, parts=dict(
    root=P(pos=[[t, x, y, z] for t, x, y, z in zip(                       # one continuous oval, x +-4.5
               (0, .2, .35, .65, .95, 1.35, 1.75, 2.29), (0, 0, -1.2, -4.5, 0, 4.5, 2.8, 0),
               (0, .7, 1.0, .2, -3.0, -1.4, .9, 0), (0, .2, .5, 1.5, 2.4, 2.0, 1.1, 0))],
           rot=[[0, 0, 0, 0], [.2, 12, 8, -30], [.65, -6, 16, 0], [.95, 0, 0, 62], [1.35, -8, -18, 0],
                [1.75, -12, -10, -55], [2.29, 0, 0, 0]]),
    Glow=P(scale=[[0, 1, 1, 1], [.3, 1.35, 3, 1.35], [.95, 1.35, 3, 1.35], [1.7, 1, 1, 1]])),
    events=[flash(.15, "Glow", "#8FFBFF", 1.1), fx(.4, "trail", .9, offset=(-1.6, 1, -.4)),
            fx(.4, "trail", .9, offset=(1.6, 1, -.4)), hit(.9, 1), hit(.9, 2), hit(.9, 3)], impact=.9)

# Rocket: squash, vertical hop with flame, lean over at the peak, settle.
clip("O27", 2.92, parts=dict(
    root=P(pos=[[0, 0, 0, 0], [.3, 0, 0, -.25], [.45, 0, 0, -.45], [.6, 0, 0, .2], [.95, 0, 0, 1.9], [1.25, 0, 0, 2.3],
                [1.55, 0, 0, 2.0], [2.2, 0, 0, .7], [2.6, 0, 0, -.12], [2.92, 0, 0, 0]],
           rot=rx((0, 0), (.6, 0), (.95, 8), (1.25, 32), (1.55, 44), (2.2, 18), (2.6, -4), (2.92, 0)),
           scale=[[0, 1, 1, 1], [.3, 1.08, 1.08, .9], [.45, 1.14, 1.14, .82], [.62, .9, .9, 1.16], [.95, 1, 1, 1],
                  [2.45, 1, 1, 1], [2.6, 1.07, 1.07, .92], [2.92, 1, 1, 1]]),
    Nozzle=P(scale=[[0, 1, 1, 1], [.45, 1.2, 1.2, .8], [.6, 1.15, 1.15, 1.25], [1.55, 1.1, 1.1, 1.1],
                    [2.2, 1, 1, 1]])),
    events=[fx(.1, "puff", .35, offset=(0, 0, -2.1)), fx(.45, "flame", 1.1, part="Nozzle", offset=(0, 0, -.2)),
            flash(.45, "Nozzle", "#7FD8FF", 1.1), hit(1.15, 1), hit(1.15, 2), hit(1.15, 3),
            fx(1.55, "puff", .5, offset=(0, 0, -2.0))], impact=1.15)

# Satellite: dish aims down at the contact, two charge blinks, one pulse.
clip("O28", 2.71, parts=dict(
    root=P(pos=[[0, 0, 0, 0], [.2, 0, 0, -.2], [.45, 0, 0, .5], [.95, 0, -.2, .6], [1.1, 0, .9, .9], [1.45, 0, .5, .7],
                [1.9, 0, 0, .3], [2.71, 0, 0, 0]],
           rot=[[0, 0, 0, 0], [.2, -12, 0, -18], [.55, 30, 0, 38], [.95, 36, 0, 22], [1.1, 10, 0, 26], [1.45, 30, 0, 28],
                [2.1, 8, 0, 8], [2.71, 0, 0, 0]]),
    Dish=P(rot=rx((0, 0), (.45, 26), (.95, 26), (1.1, 8), (1.4, 26), (1.9, 20), (2.5, 0)),
           pos=[[0, 0, 0, 0], [.45, 0, -.03, 0], [.95, 0, -.04, 0], [1.05, 0, 0, 0], [1.3, 0, -.04, 0], [1.9, 0, -.04, 0], [2.5, 0, 0, 0]]),
    PanelL=P(rot=rx((0, 0), (.25, 32), (.55, -28), (.95, 0), (1.1, 0), (1.35, -34), (1.7, 18), (2.1, -6), (2.71, 0))),
    PanelR=P(rot=rx((0, 0), (.25, -32), (.55, 28), (.95, 0), (1.1, 0), (1.35, 34), (1.7, -18), (2.1, 6), (2.71, 0)))),
    events=[flash(.5, "Dish", "#7FF6FF", .15, .6), flash(.75, "Dish", "#7FF6FF", .15, .6),
            fx(.95, "beam", .3, part="Dish", offset=(0, -.55, -.1), contact=1), hit(1.0),
            fx(1.25, "ring", .65, contact=1)], impact=1.0)

# Mini Black Hole: rings speed up and tighten, one pulse, slow back. Disk pairs share one value.
_da = P(rot=rz((0, 0), (.55, 70), (1.1, 330), (1.3, 500), (1.75, 640), (2.45, 700), (3.21, 720)),
        scale=us((0, 1), (.55, 1), (1.05, .75), (1.15, 1.18), (1.45, .9), (1.75, 1.04), (2.45, 1)))
_db = P(rot=rz((0, 0), (.55, -40), (1.1, -200), (1.3, -300), (1.75, -340), (2.45, -355), (3.21, -360)),
        scale=us((0, 1), (.55, 1), (1.05, .75), (1.15, 1.12), (1.45, .92), (1.75, 1.03), (2.45, 1)))
clip("O30", 3.21, parts=dict(
    root=P(pos=[[0, 0, 0, 0], [.55, 0, 0, .2], [1.1, 0, 0, .35], [2.45, 0, 0, .1], [3.21, 0, 0, 0]],
           rot=rx((0, 0), (.55, 8), (1.1, 12), (1.75, 4), (3.21, 0))),
    DiskA=_da, DiskA1=_da, DiskB=_db, DiskB1=_db,
    Core=P(scale=us((0, 1), (1.05, .9), (1.2, 1.12), (1.5, 1), (3.21, 1))),
    Lens=P(scale=us((0, 1), (.55, 1.03), (1.05, .88), (1.2, 1.05), (1.75, 1), (3.21, 1))),
    Particles=P(rot=rz((0, 0), (1.75, 420), (3.21, 720)),
                scale=us((0, 1), (.55, 1), (1.05, .75), (1.3, 1.2), (1.75, .9), (2.45, 1.05), (3.21, 1)))),
    events=[flash(1.1, "Lens", "#E0C6FF", .25), hit(1.15, 1), hit(1.15, 2), hit(1.15, 3),
            fx(1.15, "ring", .6, contact=1)], impact=1.15, rotationSpace="local")

# Shark: tail coils, arched leap, one bite on the contact, late tail, settle.
clip("O32", 2.58, parts=dict(
    root=P(pos=[[0, 0, 0, 0], [.35, 0, .9, -.5], [.6, 0, 0, 2.3], [.85, 0, -.6, 3.0], [1.1, 0, 0, .9],
                [1.3, 0, .2, 1.0], [1.95, 0, 0, .35], [2.58, 0, 0, 0]],
           aim=aim((0, 0), (.85, 0), (1.1, .9), (1.3, .75), (1.95, .25), (2.58, 0)),
           rot=[[0, 0, 0, 0], [.35, -16, 0, -22], [.6, -40, 0, 0], [.85, -5, 0, 0], [1.1, 34, 0, 0], [1.3, 14, 0, 0],
                [1.95, -8, 0, 0], [2.58, 0, 0, 0]]),
    Jaw=P(rot=rx((0, 0), (.45, 0), (.7, 24), (.95, 24), (1.1, 0), (2.58, 0)),
          pos=[[0, 0, 0, 0], [.45, 0, 0, 0], [.7, 0, -.1, -.04], [.95, 0, -.1, -.04], [1.1, 0, 0, 0]]),
    Tail1=P(rot=rz((0, 0), (.3, 34), (.6, -28), (.9, 24), (1.2, -28), (1.45, 28), (1.7, -18), (2.1, 10), (2.58, 0))),
    Tail2=P(rot=rz((0, 0), (.4, 36), (.7, -32), (1.0, 28), (1.3, -32), (1.55, 30), (1.8, -20), (2.2, 10), (2.58, 0))),
    FinL=P(rot=ry((0, 0), (.45, -14), (.75, 16), (1.15, -18), (1.6, 8), (2.58, 0))),
    FinR=P(rot=ry((0, 0), (.45, 14), (.75, -16), (1.15, 18), (1.6, -8), (2.58, 0)))),
    parents=dict(Tail2="Tail1"),
    events=[hit(1.1), fx(1.1, "foam", .4, contact=1)], impact=1.1)

# Baby Dragon: two flaps, head tips, jaw opens, one fire breath, settle.
_wing = [(0, 0), (.14, 44), (.28, -34), (.42, 44), (.55, -26), (.9, 36), (1.3, 14), (1.65, 34), (2.0, -30),
         (2.3, 30), (2.65, -20), (2.95, 14), (3.21, 0)]
_open = [(0, 0), (.14, 13), (2.65, 13), (3.21, 0)]
clip("O33", 3.21, parts=dict(
    root=P(pos=[[0, 0, 0, 0], [.14, 0, 0, -.2], [.28, 0, 0, .45], [.42, 0, 0, .1], [.55, 0, .4, .55],
                [.9, 0, -.35, .5], [1.65, 0, -.2, .45], [2.3, 0, 0, .2], [3.21, 0, 0, 0]],
           rot=rx((0, 0), (.55, -12), (.9, 11), (1.65, 9), (2.3, -5), (3.21, 0))),
    Body=P(scale=us((0, 1), (.55, 1.03), (.9, 1.035), (1.65, .985), (2.3, 1), (3.21, 1))),
    Head=P(rot=rx((0, 0), (.55, -15), (.9, 6), (1.65, 6), (2.0, -3), (2.3, -2), (3.21, 0)),
           pos=[[0, 0, 0, 0], [.55, 0, -.04, .1], [.9, 0, -.28, .03], [1.65, 0, -.25, .03], [2.3, 0, 0, 0]]),
    Jaw=P(rot=rx((0, 0), (.55, 0), (.85, 19), (1.65, 19), (2.2, 0), (3.21, 0))),
    Tail1=P(rot=rz((0, 0), (.7, -8), (1.1, 8), (1.8, -7), (2.5, 5), (3.21, 0))),
    Tail2=P(rot=rz((0, 0), (.9, -18), (1.35, 16), (2.05, -13), (2.75, 9), (3.21, 0))),
    WingL=P(rot=[[t, 0, v, sample_key(_open, t)] for t, v in _wing]),
    WingR=P(rot=[[t, 0, -v, -sample_key(_open, t)] for t, v in _wing])),
    parents=dict(Jaw="Head", Tail2="Tail1"),
    events=[flash(.6, "Jaw", "#FFB04A", .3), fx(.9, "fire", .8, part="Jaw", offset=(0, -.75, -.05), contact=1),
            hit(1.2), fx(1.2, "ember", .5, contact=1)], impact=1.2)

# ================= 21 movement clips =================

clip("O01", 1.0, parts=dict(root=P(rot=rx((0, 0), (.25, 10), (.65, 9), (1.0, 0)),
                                  pos=[[0, 0, 0, 0], [.25, 0, -.18, .14], [.45, 0, -.18, .04], [.65, 0, -.18, .12], [1.0, 0, 0, 0]]),
                            **wheels(W4, 1.0, 720)),
     events=[fx(.2, "trail", .7, offset=(-.8, 2.0, -.4)), fx(.2, "trail", .7, offset=(.8, 2.0, -.4))],
     idle=dict(duration=3.0, loop=True, parts=wheels(W4, 3.0)), trigger="Speed passive: play while moving")

clip("O02", .75, parts=dict(root=P(scale=us((0, 1), (.1, 1.06), (.3, 1))), Bands=P(scale=us((0, 1), (.08, 1.012), (.2, 1)))),
     events=[flash(0, "Bands", "#FFF9C4", .2), fx(.15, "stars", .35, offset=(0, 0, 2.0))],
     idle=dict(duration=14.0, loop=True, parts=dict(root=P(rot=[[0, 0, 0, 0], [3.5, 3, 0, 90], [7, 0, 0, 180],
                                                                [10.5, -3, 0, 270], [14, 0, 0, 360]]))),
     trigger="Xp: after real XP gain, batch nearby gains")

_fl = -90
clip("O03", .9, parts=dict(
    Flag=P(rot=rx((0, _fl), (.2, 4), (.26, 0), (.6, 0), (.9, _fl))),
    Door=P(rot=rz((0, 0), (.2, 0), (.45, -38), (.65, -32), (.9, 0)))),
    events=[fx(.3, "scrap", .5, offset=(-.1, -1.6, .75))],
    idle=dict(duration=2.5, loop=True, parts=dict(Flag=P(rot=rx((0, _fl), (.8, _fl + 4), (1.7, _fl), (2.5, _fl))))),
    trigger="ScrapPerKill: only after confirmed payout")

clip("O04", 1.05, parts=dict(root=P(rot=ry((0, 0), (.12, 12), (.24, -10), (.38, 6), (.52, -4), (.68, 2), (.85, 0)),
                                   scale=[[0, 1, 1, 1], [.2, 1.08, 1.08, .93], [.35, .96, .96, 1.06], [.6, 1, 1, 1]])),
     events=[flash(0, "Stripe", "#FFF6B0", .2), fx(.2, "ring", .3, contact=1), hit(.2), fx(.35, "puff", .35, contact=1)],
     idle=dict(duration=3.0, loop=True, parts=dict(root=P(rot=ry((0, 0), (.75, 3), (2.25, -3), (3, 0))))),
     trigger="Burst: on confirmed counter; effect at the server point")

_susp = dict(root=P(pos=[[0, 0, 0, 0], [.4, 0, 0, .04], [.8, 0, 0, 0], [1.2, 0, 0, .04], [1.6, 0, 0, 0]]))
clip("O06", .6, parts=dict(root=P(scale=us((0, 1), (.2, 1.04), (.45, 1)))),
     events=[flash(0, "Body", "#8FF5D0", .25), flash(.1, "Bed", "#8FF5D0", .25)],
     idle=dict(duration=1.6, loop=True, parts=dict(wheels(W4, 1.6), **_susp)),
     trigger="Hp: on equip or real max-HP change, never on damage")

clip("O07", .65, parts=dict(Cone=P(scale=us((0, 1), (.08, 1.16), (.15, .97), (.25, 1.04), (.4, 1))),
                           Canopy=P(scale=[[0, 1, 1, 1], [.15, 1.03, 1.03, .96], [.35, 1, 1, 1]])),
     events=[flash(0, "Cone", "#C8FFF4", .15), fx(.15, "swirl", .25, contact=1)],
     idle=dict(duration=2.4, loop=True, parts=dict(Canopy=P(rot=ry((0, 0), (.6, 1.8), (1.8, -1.8), (2.4, 0))))),
     trigger="Blast (PULL): on existing-attack hit, symbol pulse only")

clip("O08", .75, parts=dict(root=P(pos=[[0, 0, 0, 0], [.2, 0, 0, .28], [.45, 0, 0, -.06], [.65, 0, 0, 0]])),
     events=[flash(0, "Window", "#FFF3B0", .55, .85), flash(0, "Food", "#FFF3B0", .55, .6),
             fx(.2, "motes", .35, offset=(0, -1.2, .1))],
     idle=dict(duration=2.0, loop=True, parts=dict(Awning=P(rot=rx((0, 0), (.5, 2.0), (1.0, 0), (1.5, -1.5), (2.0, 0))))),
     trigger="Heal: only on a granted heal")

clip("O10", 1.05, parts=dict(root=P(pos=[[0, 0, 0, 0], [.15, 0, .05, 0], [.25, 0, .18, 0], [.75, 0, 0, 0]]),
                            Needle=P(rot=ry((0, 0), (.04, 35), (.08, -25), (.12, 40), (.18, 80), (.45, 80), (.75, 20), (1.05, 0)))),
     events=[flash(0, "Stripe", "#FFC247", .2), fx(.15, "wave", .3, offset=(0, -1.4, -.2), contact=1), hit(.3)],
     trigger="Pressure: on confirmed counter; directed wave, no sphere")

clip("O11", 1.1, parts=dict(
    Boom=P(rot=rx((0, 0), (.3, 18), (.65, 18), (1.1, 0))),
    Stick=P(rot=rx((0, 0), (.3, 11), (.45, 4), (.65, -14), (1.1, 0))),
    Bucket=P(rot=rx((0, 0), (.3, -25), (.65, 45), (.85, 36), (1.1, 0)))),
    parents=dict(Stick="Boom", Bucket="Stick"),
    events=[fx(.4, "scrap", .55, offset=(-.15, -1.7, -.4))],
    trigger="Scrap: on confirmed counter payout")

clip("O12", .6, parts=dict(root=P(rot=ry((0, 0), (.15, 2.5), (.4, -1.5), (.6, 0)))),
     events=[flash(0, "Rim", "#7FFBFF", .35)],
     idle=dict(duration=3.0, loop=True, parts=dict(root=P(rot=rx((0, 0), (.75, 1.5), (2.25, -1.5), (3, 0))),),
               events=[fx(0, "vapor", 1.4, offset=(0, 0, 2.1)), fx(1.5, "vapor", 1.4, offset=(.3, 0, 2.1))]),
     trigger="Hp: on equip or real max-HP change")

clip("O13", .75, parts=dict(root=P(scale=us((0, 1), (.1, 1.025), (.25, 1)))),
     events=[flash(0, "Screen", "#FFFFFF", .2), flash(.2, "Slot", "#FFE36A", .25), flash(.2, "Payout", "#FFE36A", .25),
             fx(.25, "scrap", .45, offset=(0, -1.15, -1.4))],
     idle=dict(duration=3.0, loop=True, parts={}, events=[flash(0, "Screen", "#BFFFF4", .9)]),
     trigger="ScrapIncome: only on confirmed payout")

clip("O14", 1.0, parts=dict(root=P(rot=rx((0, 0), (.3, 10), (.7, 9), (1.0, 0)),
                                  pos=[[0, 0, 0, 0], [.3, 0, -.16, .14], [.5, 0, -.16, .05], [.7, 0, -.16, .12], [1.0, 0, 0, 0]]),
                            **wheels(W4, 1.0, 720)),
     events=[fx(.25, "trail", .6, offset=(-.9, 2.0, -.2)), fx(.25, "trail", .6, offset=(.9, 2.0, -.2))],
     idle=dict(duration=3.0, loop=True, parts=wheels(W4, 3.0)), trigger="Speed passive: play while moving; doors closed")

_door = rz((0, 0), (.15, 0), (.45, 34), (.6, 30), (.9, 0))
clip("O15", .9, parts=dict(Door=P(rot=rz((0, 0), (.15, 0), (.45, 59), (.62, 55), (.9, 0))),
                          Wheel=P(rot=ry((0, 0), (.2, 90), (.6, 90), (.9, 0)))),
     parents=dict(Wheel="Door"),
     events=[fx(.3, "glow", .5, offset=(.3, -2.3, .1)), fx(.3, "scrap", .55, offset=(-.6, -2.6, .1)),
             flash(.2, "Interior", "#FFD27A", .6, .9)],
     trigger="ScrapIncome: only after confirmed payout")

clip("O16", .6, parts=dict(root=P(rot=ry((0, 0), (.15, 4), (.4, -2), (.6, 0)))),
     events=[flash(0, "Frame", "#FFF0D0", .2), flash(.1, "Rails", "#FFF0D0", .2)],
     idle=dict(duration=3.0, loop=True, parts=dict(root=P(pos=[[0, 0, 0, 0], [1.5, 0, 0, .12], [3, 0, 0, 0]],
                                                          rot=rx((0, 0), (.75, 3), (2.25, -3), (3, 0))))),
     trigger="Hp: on equip or real max-HP change; doors closed")

clip("O19", .75, parts=dict(root=P(pos=[[0, 0, 0, 0], [.18, 0, 0, .15], [.5, 0, 0, 0]]),
                           Lamp=P(scale=us((0, 1), (.09, 1.3), (.18, 1), (.48, 1)))),
     events=[flash(0, "Lamp", "#5CFF7A", .48), fx(.18, "ring", .3, offset=(0, 0, 1.3))],
     idle=dict(duration=2.2, loop=True, parts=dict(root=P(pos=[[0, 0, 0, 0], [.55, 0, 0, .15], [1.65, 0, 0, -.15], [2.2, 0, 0, 0]],
                                                          rot=rx((0, 0), (.8, 5), (1.9, -5), (2.2, 0))))),
     trigger="ClutchHeal: only on a granted emergency heal")

clip("O20", .6, parts=dict(root=P(pos=[[0, 0, 0, 0], [.15, 0, -.12, 0], [.4, 0, 0, 0]]),
                          Propeller=P(rot=spin("y", .6, 720)), Periscope=P(pos=[[0, 0, 0, 0], [.12, 0, 0, .12], [.45, 0, 0, 0]])),
     events=[flash(0, "Periscope", "#7FF6FF", .15), fx(.15, "wave", .2, offset=(0, -2.1, -.4), contact=1)],
     idle=dict(duration=1.2, loop=True, parts=dict(Propeller=P(rot=spin("y", 1.2, 360)))),
     trigger="Blast (PULL): on existing-attack hit")

clip("O21", .65, parts=dict(root=P(scale=us((0, 1), (.15, 1.025), (.4, 1)))),
     events=[flash(0, "Lights", "#FFD75A", .4), fx(0, "motes", .65, offset=(0, -1.2, .9))],
     idle=dict(duration=2.0, loop=True, parts=dict(root=P(rot=ry((0, 0), (.5, 5), (1.5, -5), (2.0, 0))))),
     trigger="Xp + Heal: on confirmed events; one pulse if both")

_bw = ("Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR")
clip("O22", .7, parts=dict(root=P(pos=[[0, 0, 0, 0], [.18, 0, 0, .08], [.45, 0, 0, 0]]), **wheels(_bw, .7)),
     events=[flash(0, "Body", "#FFF3A0", .45, .8, ["2FC4B8"]), flash(0, "Body", "#FFF3A0", .18, .25), fx(.18, "stars", .27, offset=(0, 0, 1.6))],
     idle=dict(duration=2.0, loop=True, parts=wheels(_bw, 2.0)), trigger="Xp: on confirmed gain; door closed")

_ax = ("Axle1", "Axle2", "Axle3")
clip("O23", .8, parts=dict(root=P(rot=rx((0, 0), (.2, 6), (.42, -3), (.8, 0))), **wheels(_ax, .8)),
     events=[fx(.2, "wave", .22, offset=(0, -2.1, -.3), contact=1), hit(.3)],
     idle=dict(duration=1.6, loop=True, parts=wheels(_ax, 1.6)),
     trigger="Burst: on confirmed counter (Speed passive uses idle)")

_tail = ("Tail_Outer", "Tail_Mid", "Tail_Core")
_hot = ["FF7A14", "FFC23C", "F2521C", "FFA21E"]     # palette entries of the fissures
_tail = ("Tail_Outer", "Tail_Mid", "Tail_Core")
clip("O29", .9, parts=dict(root=P(scale=us((0, 1), (.2, .96), (.3, 1.07), (.6, 1))),
                          Tail_Outer=P(scale=us((0, 1), (.2, 1.0), (.35, 1.14), (.9, 1))),
                          Tail_Mid=P(scale=us((0, 1), (.2, 1.0), (.35, 1.1), (.9, 1))),
                          Tail_Core=P(scale=us((0, 1), (.2, 1.0), (.35, 1.18), (.9, 1)))),
     events=[flash(0, "Rock", "#FFF6A8", .45, .85, _hot), fx(.2, "ring", .25, contact=1), hit(.25)],
     idle=dict(duration=4.0, loop=True, parts=dict(
         Rock=P(rot=spin("y", 4.0, 360)),
         Tail_Outer=P(scale=us((0, 1), (1, 1.04), (2, 1), (3, 1.04), (4, 1))),
         Tail_Core=P(scale=us((0, 1), (.5, 1.07), (1, 1), (1.5, 1.07), (2, 1), (2.5, 1.07), (3, 1), (3.5, 1.07), (4, 1))))),
     trigger="Burst: on confirmed counter (Speed passive uses idle)")

_legs = dict(Leg_FL=P(rot=rx((0, 0), (.22, 12), (.4, -28), (.6, -10), (.75, 10), (.95, 0))),
             Leg_FR=P(rot=rx((0, 0), (.22, 12), (.4, -28), (.6, -10), (.75, 10), (.95, 0))),
             Leg_BL=P(rot=rx((0, 0), (.22, -12), (.4, 28), (.6, 8), (.75, -10), (.95, 0))),
             Leg_BR=P(rot=rx((0, 0), (.22, -12), (.4, 28), (.6, 8), (.75, -10), (.95, 0))))
clip("O31", .95, parts=dict(
    root=P(pos=[[0, 0, 0, 0], [.22, 0, 0, -.25], [.4, 0, 0, 1.9], [.48, 0, -.3, 1.6], [.55, 0, 0, .3], [.7, 0, 0, .8], [.95, 0, 0, 0]],
           aim=aim((0, 0), (.4, 0), (.55, .45), (.7, .2), (.95, 0)),
           rot=rx((0, 0), (.22, -5), (.4, -14), (.55, 14), (.75, -5), (.95, 0)),
           scale=[[0, 1, 1, 1], [.22, 1.05, 1.05, .93], [.4, .97, .97, 1.05], [.55, 1.04, 1.04, .95], [.75, 1, 1, 1]]),
    Head=P(rot=rx((0, 0), (.22, 5), (.4, -7), (.6, 6), (.95, 0))),
    Jaw=P(rot=rx((0, 0), (.3, 16), (.55, 0))),
    EarL=P(rot=ry((0, 0), (.22, -12), (.4, 18), (.6, -10), (.95, 0))),
    EarR=P(rot=ry((0, 0), (.22, 12), (.4, -18), (.6, 10), (.95, 0))),
    Tail=P(rot=ry((0, 0), (.22, -18), (.45, 24), (.7, -14), (.95, 0))), **_legs),
    parents=dict(Jaw="Head", EarL="Head", EarR="Head"),
    events=[hit(.55), fx(.55, "dust", .35, contact=1), fx(.1, "stars", .3, offset=(0, -1.2, 1.5))],
    idle=dict(duration=2.4, loop=True, parts=dict(
        root=P(pos=[[0, 0, 0, 0], [1.2, 0, 0, .15], [2.4, 0, 0, 0]]),
        Leg_FL=P(rot=rx((0, 0), (.6, 9), (1.8, -9), (2.4, 0))), Leg_BR=P(rot=rx((0, 0), (.6, 9), (1.8, -9), (2.4, 0))),
        Leg_FR=P(rot=rx((0, 0), (.6, -9), (1.8, 9), (2.4, 0))), Leg_BL=P(rot=rx((0, 0), (.6, -9), (1.8, 9), (2.4, 0))),
        Tail=P(rot=ry((0, 0), (.6, 14), (1.8, -14), (2.4, 0))))),
    trigger="Burst: on confirmed counter (Xp star on real XP)")

ATTACKS = ["O05", "O09", "O17", "O18", "O24", "O25", "O26", "O27", "O28", "O30", "O32", "O33"]
assert len(CLIPS) == 33

# ---------- QA round 1: easing and partial flash for the clips that were not approved ----------
APPROVED = {"O03", "O10", "O12", "O13", "O16", "O18", "O19", "O20", "O21", "O23"}   # frozen, never rewritten
def _eased(tracks, loop):
    return {p: {k: ease(v, loop) for k, v in tr.items()} for p, tr in tracks.items()}


for _id, _c in CLIPS.items():
    if _id in APPROVED:
        continue
    _c["parts"] = _eased(_c["parts"], _c["loop"])
    if _c["idle"]:
        _c["idle"] = dict(_c["idle"], parts=_eased(_c["idle"]["parts"], True))
    _c["events"] = [dict(e, strength=e.get("strength", .4)) if e["name"] == "flash" else e for e in _c["events"]]
    _c["interp"] = "eased curves baked into dense keys; play linearly"
