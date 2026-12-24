"""blender --background --factory-startup --python-exit-code 1 --python anim/gen_tornados.py -- [check|strip|video|skin] [T01 ... | C01 G12 ...]
check: writes anim/tornados/Txx.json, asserts seam + envelope. strip/video: previews/anim/Txx.*
skin: strip of a skin driven by the base clip + skin rule, into the folder given by env SKIN_OUT. Read-only on models.
Re-run after any model re-export: tracks are built from the part names found in the .blend."""
import bpy, glob, json, math, os, shutil, subprocess, sys, tempfile
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(ROOT, "lib"))
import da_lib as da

FPS, REVS, TAU = 24, 4, math.tau  # 4 body revs per loop keeps x1.25, x1.5 and x0.5 whole
ENV = json.load(open(os.path.join(ROOT, "tornados", "envelope.json")))
TWIN_ROCK = 8  # degrees, T12 skins

# rpm, sway Hz, sway amplitude (/H), breathe, speeds (art direction section 6); unlisted parts turn x1
F = {
    "T01": (55, .85, .035, .03, dict(Inner=1, Wind=1.5, Debris=1.25)),
    "T02": (66, 1.1, .025, .025, dict(Inner=1, Wind=1.5, Debris=1.5, Base=2)),
    "T03": (72, .73, .038, .02, dict(Inner=1.25, Wind=1.5, Debris=1.5, Sparks=1.5, Base=1.5)),
    "T04": (60, .66, .022, .015, dict(Inner=1.25, Wind=1.5, Debris=1.25, Sparks=1.5)),
    "T05": (45, .48, .025, .015, dict(Inner=1.25, Wind=1.5, Debris=1.5)),
    "T06": (54, .60, .042, .035, dict(Inner=1, Wind=1.5, Sparks=1.25)),
    "T07": (72, 1.0, .032, .03, dict(Inner=1, Wind=1.5, Sparks=1.5, Smoke=1.25)),
    "T08": (48, .45, .024, .02, dict(Inner=1.5, Wind=1.5, Sparks=1.5, Debris=1.25)),
    "T09": (54, .70, .032, .02, dict(Inner=1, Wind=1.5, Debris=1.25, Smoke=1.25)),
    "T10": (48, .55, .030, .025, dict(Inner=1.5, Wind=1.5, Debris=1.5)),
    "T11": (51, .50, .024, .02, dict(Inner=1.5, Wind=1.5, Sparks=1.25)),
    "T12": (45, .45, .020, .015, dict(Wind=0, Debris=0, Base=0)),
    "T13": (42, .42, .018, 0, dict(Wind=1.5, Sparks=1.5, Debris=1.5)),
    "T14": (36, .36, .015, 0, dict(Wind=1.5, Sparks=1.5, Debris=1.5)),
}
# QA r1: constant XY per part so ribbons stay outside the body (envelope clamp still applies afterwards)
XY = {"T01": {"Wind": 1.05}, "T02": {"Inner": .84}, "T03": {"Inner": .94}, "T06": {"Inner": .80}, "T07": {"Inner": .95}}
IN_PHASE = ("T01", "T02", "T03", "T06", "T07", "T09")  # Inner breathes with Outer, not against it
LOOSE = ("Wind", "Debris", "Sparks", "Smoke")
RIGID = {"T11": ("Crown", "Debris"), "T13": ("Outer", "Inner", "Crown"), "T14": ("Outer", "Inner", "Crown")}


def params(fid, part, H, zc, D):
    """(pos, rot, scale) of one part at time t."""
    rpm, hz, amp, breathe, speeds = F[fid]
    spin = speeds.get(part, 1)
    cyc = max(1, round(hz * D))
    column_b = part.endswith("B")
    loose = part in LOOSE
    phase = (math.radians(90) if column_b else 0) + (math.radians(60) if loose else 0)
    twin_shared = fid == "T12" and part in ("Base", "Wind", "Debris")

    def at(t):
        u = t / D
        w = TAU * cyc * u + phase
        ang = TAU * REVS * spin * u
        pos, sxy, sz, tilt = Vector(), 1.0, 1.0, math.atan(amp)
        if part == "Base" or twin_shared:
            tilt = 0
        if fid == "T12" and part in ("Wind", "Debris"):  # bridge between columns: rocks, never orbits through them
            ang = math.radians(5 if part == "Wind" else 8) * math.sin(TAU * u * 2)
            pos.z = .012 * H * math.sin(w)
        elif part not in RIGID.get(fid, ()):
            if part not in ("Base",):
                sxy = 1 - breathe * (.5 - .5 * math.cos(TAU * cyc * u + (math.pi if part.startswith("Inner") and fid not in IN_PHASE else 0)))
        if part == "Debris" and fid != "T12":
            pos.z = .018 * H * math.sin(TAU * (cyc + 1) * u)
            if fid in ("T08", "T10"):  # pulled towards the eye
                sxy = 1 - .14 * (.5 - .5 * math.cos(TAU * cyc * 2 * u))
        if part == "Sparks":  # short twinkle pulses
            sxy = 1 - .08 * (.5 - .5 * math.cos(TAU * cyc * 3 * u)) ** 3
            sz = 1 - .02 * (.5 - .5 * math.cos(TAU * cyc * 3 * u)) ** 3
        if part == "Base":
            sxy = 1 - .05 * (.5 - .5 * math.cos(TAU * cyc * 2 * u))
        if fid == "T07" and part == "Crown":  # flame flicker
            sz = 1 - .025 * (.5 - .5 * math.cos(TAU * cyc * 3 * u))
        if fid == "T11" and part == "Debris":
            tilt += math.radians(1.5) * math.sin(TAU * cyc * 2 * u)
        sxy *= XY.get(fid, {}).get(part, 1)
        axis = (math.cos(w), math.sin(w), 0)
        rot = Matrix.Rotation(tilt, 4, axis) @ Matrix.Rotation(ang, 4, "Z")
        return pos, rot, Vector((sxy, sxy, sz))

    return at, spin


class Model:
    def __init__(self, folder):
        self.name = os.path.basename(folder)
        bpy.ops.wm.open_mainfile(filepath=os.path.join(folder, self.name + ".blend"))
        self.parts = {o.name[len(self.name) + 1:]: o for o in bpy.context.scene.objects if o.type == "MESH"}
        bpy.context.view_layer.update()
        self.rest = {n: o.matrix_world.copy() for n, o in self.parts.items()}

    def apply(self, keys, t):
        for n, o in self.parts.items():
            tr = keys[n]
            p = self.rest[n].translation
            pos, rot, sca = (sample(tr[k], t) for k in ("pos", "rot", "scale"))
            e = Matrix.Rotation(math.radians(rot.z), 4, "Z") @ Matrix.Rotation(math.radians(rot.y), 4, "Y") \
                @ Matrix.Rotation(math.radians(rot.x), 4, "X")
            local = e @ Matrix.Diagonal((*sca, 1))
            o.matrix_world = Matrix.Translation(pos + p) @ local @ Matrix.Translation(-p) @ self.rest[n]
        bpy.context.view_layer.update()

    def radius(self, n):
        o = self.parts[n]
        return max(math.hypot(*(o.matrix_world @ v.co).xy) for v in o.data.vertices)


def sample(keys, t):
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            return Vector(a[1:]).lerp(Vector(b[1:]), (t - a[0]) / (b[0] - a[0]))
    return Vector(keys[-1][1:])


def build(fid):
    folder = glob.glob(os.path.join(ROOT, "tornados", fid + "_*"))[0]
    m = Model(folder)
    info = json.load(open(os.path.join(folder, m.name + ".json")))
    H = info["size"][2]
    rpm = F[fid][0]
    D = REVS * 60 / rpm
    N = round(D * FPS)
    limit = max(ENV[m.name]["radius_over_height"] * H, info["radius"]) + 1e-3
    keys, speeds = {}, {}
    for n in m.parts:
        at, speeds[n] = params(fid, n, H, info["parts"].get(n, {}).get("center", (0, 0, 0))[2], D)
        tr, prev = {"pos": [], "rot": [], "scale": []}, None
        for k in range(N + 1):
            t = k * D / N
            pos, rot, sca = at(t)
            prev = rot.to_euler("XYZ", prev) if prev else rot.to_euler("XYZ")
            tr["pos"].append([round(t, 4), *[round(v, 4) for v in pos]])
            tr["rot"].append([round(t, 4), *[round(math.degrees(a), 2) for a in prev]])
            tr["scale"].append([round(t, 4), *[round(v, 4) for v in sca]])
        keys[n] = tr
    # envelope: shrink (constant XY) any part that would reach past the rest envelope
    for _ in range(10):
        worst = {n: 0 for n in m.parts}
        for k in range(N + 1):
            m.apply(keys, k * D / N)
            for n in m.parts:
                worst[n] = max(worst[n], m.radius(n))
        over = {n: limit / r for n, r in worst.items() if r > limit}
        if not over:
            break
        if fid in IN_PHASE:  # same factor for every part, so the nesting (ribbons outside the body) is kept
            over = dict.fromkeys(m.parts, min(over.values()))
        for n, f in over.items():
            for key in keys[n]["scale"]:
                key[1], key[2] = (round(v * (1 - (1 if fid in IN_PHASE else 1.4) * (1 - f)) - 5e-4, 4) for v in key[1:3])
    assert not over, (fid, over, limit)
    m.apply(keys, 0)
    a = {n: o.matrix_world.copy() for n, o in m.parts.items()}
    m.apply(keys, D)
    seam = max(abs(a[n][i][j] - o.matrix_world[i][j]) for n, o in m.parts.items() for i in range(3) for j in range(4))
    assert seam < .002, (fid, "seam", seam)
    print(f"ENV {m.name} max {max(worst.values()):.3f} limit {limit:.3f} seam {seam:.5f}")
    data = {
        "id": m.name, "fps": FPS, "duration": round(D, 4), "loop": True, "trigger": "idle",
        "conventions": {
            "axes": "blender Z-up, front -Y, model units (R = 1, same as tornados/*.json)",
            "keys": "[t,x,y,z]; linear; euler XYZ degrees (Z spin is unwrapped, do not wrap before lerp)",
            "base": "offsets from model file pose, about part pivot; scale applied before rotation",
            "compose": "world = root * partMotion; root is the game's position only, do NOT add the game body spin",
        },
        "rpm": rpm, "speed": speeds, "parents": {},
        "pivots": {n: [round(v, 4) for v in m.rest[n].translation] for n in m.parts},
        "parts": keys, "events": [], "skins": skin_rules(fid),
    }
    os.makedirs(os.path.join(HERE, "tornados"), exist_ok=True)
    with open(os.path.join(HERE, "tornados", fid + ".json"), "w") as f:
        json.dump(data, f, separators=(",", ":"))
    return m, data


def skin_rules(fid):
    """Skin ornaments sit on (Sprinkles, Paint) or wrap around (Serpent) walls, so walls must not slide under them."""
    if fid == "T12":
        return {"all": {"rockZ": TWIN_ROCK, "note": "ornament spans both columns: every part (ornament too) turns "
                        "together +-rockZ deg about the model axis, 2 cycles per loop; no column spin"}}
    ride = {"Inner": "Outer", "Crown": "Outer"}
    return {"Candy": {**ride, "Wind": "Outer", "Sprinkles": "Outer"}, "Paintball": {**ride, "Wind": "Outer", "Paint": "Outer"},
            "GalaxyDragon": {**ride, "Serpent": "Outer", "Wind": "Outer", "Debris": "Outer", "Sparks": "Outer"}}


def shoot(m, data, t, path, res=360):
    m.apply(data["parts"], t)
    H = max((m.rest[n] @ v.co).z for n, o in m.parts.items() for v in o.data.vertices)
    R = ENV[data["id"]]["radius_over_height"] * H
    da.shoot(path, 35, 20, res, (0, 0, H * .52), max(2 * R, H) * 1.2)


def strip(m, data, out):
    tmp = []
    for i in range(6):
        p = os.path.join(tempfile.gettempdir(), f"dat_{os.getpid()}_{i}.png")
        shoot(m, data, data["duration"] * i / 24, p)  # one body rev in 6 frames
        tmp.append(p)
    da.grid(tmp, out, cols=6)


def video(m, data, out):
    folder = tempfile.mkdtemp()
    n = round(data["duration"] * 20)
    for k in range(n):  # last frame omitted: it equals frame 0
        shoot(m, data, k * data["duration"] / n, os.path.join(folder, f"{k:04d}.png"))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", f"{n / data['duration']:.4f}", "-i",
                    os.path.join(folder, "%04d.png"), "-pix_fmt", "yuv420p", out], check=True)
    shutil.rmtree(folder)


def skin(sid):
    """strip of a skin, to eyeball the skin rule."""
    fid = "T" + sid[1:]
    base = json.load(open(os.path.join(HERE, "tornados", fid + ".json")))
    folder = glob.glob(os.path.join(ROOT, "skins", sid + "_*"))[0]
    m = Model(folder)
    D = base["duration"]
    if fid == "T12":
        times = base["parts"]["Base"]["rot"]
        rock = {"pos": [[0, 0, 0, 0]], "scale": [[0, 1, 1, 1]],
                "rot": [[k[0], 0, 0, TWIN_ROCK * math.sin(TAU * 2 * k[0] / D)] for k in times]}
        keys = {n: rock for n in m.parts}
        rest = {n: m.rest[n].copy() for n in m.parts}
        m.apply = lambda ks, t: [setattr(o, "matrix_world", Matrix.Rotation(math.radians(sample(rock["rot"], t).z), 4, "Z")
                                         @ rest[n]) for n, o in m.parts.items()] and bpy.context.view_layer.update()
    else:
        rule = base["skins"][sid.split("_")[0] if "_" in sid else {"C": "Candy", "P": "Paintball", "G": "GalaxyDragon"}[sid[0]]]
        keys = {n: base["parts"][rule.get(n, n)] for n in m.parts}
    data = {"id": base["id"], "duration": D, "parts": keys}
    strip(m, data, os.path.join(os.environ["SKIN_OUT"], sid + ".png"))


args = sys.argv[sys.argv.index("--") + 1:]
mode, ids = args[0], args[1:] or sorted(F)
for i in ids:
    if mode == "skin":
        skin(i)
    else:
        m, data = build(i)
        out = os.path.join(ROOT, "previews", "anim", i)
        if mode == "strip":
            strip(m, data, out + ".png")
        elif mode == "video":
            video(m, data, out + ".mp4")
    print("DONE", i, flush=True)
