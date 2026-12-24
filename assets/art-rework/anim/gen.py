"""blender --background --factory-startup --python-exit-code 1 --python anim/gen.py -- [check|strip|video] [O05 ...]
check: writes anim/objects/*.json and tests constraints + new part intersections.
strip: previews/anim/*.png. video: previews/anim/*.mp4 for the attacks (needs ffmpeg).
Read-only on objects/."""
import bpy, bmesh, glob, json, math, os, shutil, subprocess, sys, tempfile
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [HERE, os.path.join(ROOT, "lib")]
import da_lib as da
from clips import CLIPS, ATTACKS, APPROVED

# preview-only target points (model units, front = -Y)
CONTACTS = [Vector((0, -5.5, -2.5)), Vector((-2.4, -5.0, -2.5)), Vector((2.4, -5.0, -2.5))]
ZERO, ONE = (0, 0, 0), (1, 1, 1)


def sample(keys, t, default):
    if not keys:
        return Vector(default)
    if t <= keys[0][0]:
        return Vector(keys[0][1:])
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            return Vector(a[1:]).lerp(Vector(b[1:]), (t - a[0]) / (b[0] - a[0]))
    return Vector(keys[-1][1:])


def weight(keys, t):
    return sample([[k, w, 0] for k, w in keys or []], t, (0, 0))[0]


class Obj:
    def __init__(self, oid):
        self.id = oid
        self.folder = glob.glob(os.path.join(ROOT, "objects", oid + "_*"))[0]
        self.name = os.path.basename(self.folder)
        self.clip = CLIPS[oid]
        bpy.ops.wm.open_mainfile(filepath=os.path.join(self.folder, self.name + ".blend"))
        meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        self.parts = {o.name[len(self.name) + 1:]: o for o in meshes if not o.name.startswith(self.name + "_Load")}
        for part, stem in self.clip.get("extraModels", {}).items():
            path = os.path.join(self.folder, stem + ".blend")
            if not os.path.exists(path):  # Crane load only ships as glb/json in some exports
                path = None
            before = set(bpy.data.objects)
            if path:
                with bpy.data.libraries.load(path) as (src, dst):
                    dst.objects = src.objects
                new = [o for o in dst.objects if o and o.type == "MESH"]
                for o in new:
                    bpy.context.scene.collection.objects.link(o)
            else:
                bpy.ops.import_scene.gltf(filepath=os.path.join(self.folder, stem + ".glb"))
                new = [o for o in set(bpy.data.objects) - before if o.type == "MESH"]
            assert len(new) == 1, (stem, new)
            self.parts[part] = new[0]
        bpy.context.view_layer.update()
        self.rest = {}
        for n, o in self.parts.items():
            w = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = w
            loc, rot, sca = w.decompose()
            center = w @ (sum((Vector(c) for c in o.bound_box), Vector()) / 8)
            self.rest[n] = (loc, rot.to_matrix().to_4x4(), center)
        bpy.context.view_layer.update()
        unknown = [p for p in self.all_parts() if p != "root" and p not in self.parts]
        assert not unknown, f"{oid}: unknown parts {unknown}"

    def all_parts(self):
        c = self.clip
        return set(c["parts"]) | set((c["idle"] or {}).get("parts", {})) | set(c["parents"]) | set(c["parents"].values())

    def pose(self, tracks, t):
        """returns {part: world matrix}. Parent motion is composed here because the glb is flat."""
        parents = self.clip["parents"]
        root = tracks.get("root", {})
        aw = weight(root.get("aim"), t)
        rm = Matrix.LocRotScale(sample(root.get("pos"), t, ZERO) * 1 + CONTACTS[0] * aw,
                                Euler([math.radians(a) for a in sample(root.get("rot"), t, ZERO)]),
                                sample(root.get("scale"), t, ONE))
        cache = {}

        def delta(n):  # motion of part n in model space (includes its parents')
            if n not in cache:
                tr = tracks.get(n, {})
                loc, rrot, _ = self.rest[n]
                rest = Matrix.Translation(loc) @ rrot
                local = Matrix.LocRotScale(None, Euler([math.radians(a) for a in sample(tr.get("rot"), t, ZERO)]),
                                           sample(tr.get("scale"), t, ONE))
                own = Matrix.Translation(sample(tr.get("pos"), t, ZERO)) @ rest @ local @ rest.inverted()
                cache[n] = (delta(parents[n]) if n in parents else Matrix()) @ own
            return cache[n]

        out = {}
        for n in self.parts:
            loc, rrot, center = self.rest[n]
            _, _, sca = (Matrix.Translation(loc)).decompose()
            w = rm @ delta(n) @ Matrix.Translation(loc) @ rrot
            tr = tracks.get(n, {})
            a = weight(tr.get("aim"), t)
            if a:  # pivot travels to the contact this part belongs to
                idx = {"Cargo1": 1, "Cargo2": 2, "Cargo3": 3, "Seg3": 1, "Seg2": 2, "Seg1": 3}.get(n, 1) - 1
                goal = CONTACTS[idx] + (loc - center)
                w.translation = w.translation.lerp(goal, a)
            out[n] = w
        return out

    def apply(self, tracks, t):
        for n, m in self.pose(tracks, t).items():
            self.parts[n].matrix_world = m
        bpy.context.view_layer.update()

    def export(self):
        c = self.clip
        data = {"id": self.name, "fps": c["fps"], "duration": c["duration"], "loop": c["loop"],
                "trigger": c.get("trigger") or "attack: server WindFx (see runtime)",
                "conventions": {"axes": "blender Z-up, front -Y, model units (longest side ~4)",
                                "keys": "[t,x,y,z]; aim [t,w]; linear; euler XYZ degrees",
                                "base": "offsets from model file pose, in part local frame, about part pivot",
                                "compose": "world = root * parentMotion * partMotion (parents map); root about model origin",
                                "aim": "0 = own place, 1 = pivot/root on contact point; skip part if contact missing"},
                "parents": c["parents"], "pivots": {n: [round(v, 4) for v in self.rest[n][0]] for n in self.parts},
                "parts": c["parts"], "events": c["events"]}
        if "impact" in c:
            data["runtime"] = {
                "impact": c["impact"], "leadSeconds": min(c["impact"], .45), "faceTarget": True,
                "note": "Server damage stays instant; never delay it. Visual only: play 0..impact in leadSeconds, "
                        "then 1:1. leadSeconds=impact shows the full wind-up (hit lags damage by that long); "
                        "0.45 (default) keeps it readable; 0.08 matches the current WindMotionPlayer (no wind-up)."}
        for k in ("idle", "extraModels", "interp"):
            if c.get(k):
                data[k] = c[k]
        path = os.path.join(HERE, "objects", self.name + ".json")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as f:
            json.dump(data, f, separators=(",", ":"))

    # ---------- checks ----------
    def check(self):
        problems = []
        c = self.clip
        islands = {n: islands_of(o.data) for n, o in self.parts.items()}
        clips = [("main", c["parts"], c["duration"], c["loop"])]
        if c["idle"]:
            clips.append(("idle", c["idle"]["parts"], c["idle"]["duration"], True))
        flight = {n for _, tr, _, _ in clips for n in tr if "aim" in tr[n] and n != "root"}
        names = sorted(self.parts)
        rest_pose = self.pose({}, 0)
        base = {}
        for i, a in enumerate(names):
            for b in names[i + 1:]:
                base[a, b] = self.depth(islands, rest_pose, a, b)
        for label, tracks, dur, loop in clips:
            # loop/return: last pose equals the first, up to whole turns
            p0, p1 = self.pose(tracks, 0), self.pose(tracks, dur)
            for n in names:
                if max(abs(p0[n][i][j] - p1[n][i][j]) for i in range(3) for j in range(4)) > 0.02:
                    problems.append(f"{label}: {n} does not end where it starts")
            for tr in tracks.values():
                for keys in tr.values():
                    assert all(x[0] < y[0] for x, y in zip(keys, keys[1:])) and keys[-1][0] <= dur + 1e-6
            worst = {}
            for k in range(int(dur * 24) + 1):
                t = k / 24
                pose = self.pose(tracks, t)
                for (a, b), (d0, hit0) in base.items() if self.id != "O30" else ():  # O30 = gas/energy, overlap is the art
                    if a not in tracks and b not in tracks:
                        continue
                    if flying(tracks, a, t) or flying(tracks, b, t):
                        continue
                    if min(pose[a].to_scale()) < 0.05 or min(pose[b].to_scale()) < 0.05:
                        continue
                    d, hit = self.depth(islands, pose, a, b)
                    new = d - d0
                    if (new > 0.08 or (hit and not hit0 and d > 0.03)) and new > worst.get((a, b), (0, 0))[0]:
                        worst[a, b] = (new, round(t, 2))
            for (a, b), (d, t) in worst.items():
                problems.append(f"{label}: {a} x {b} deeper by {d:.2f} at {t}s")
        # creator constraints
        for label, tracks, dur, _ in clips:
            for k in range(int(dur * 60) + 1):
                t = k / 60
                r = lambda n, i: sample(tracks.get(n, {}).get("rot"), t, ZERO)[i]
                if self.id == "O11":
                    assert r("Boom", 0) >= -15 and not (r("Boom", 0) >= 12 and r("Stick", 0) > 12), (label, t)
                if self.id == "O15":
                    assert 0 <= r("Door", 2) <= 60
                if self.id == "O03":
                    assert r("Door", 2) <= 0
        if self.id == "O14":
            assert not {"DoorL", "DoorR"} & self.all_parts()
        if self.id == "O30":
            assert c["parts"]["DiskA"] == c["parts"]["DiskA1"] and c["parts"]["DiskB"] == c["parts"]["DiskB1"]
        return problems

    def depth(self, islands, pose, a, b):
        """(deepest vertex of one part inside a closed island of the other, surfaces cross?)"""
        ma, mb = pose[a], pose[b]
        va = [ma @ v.co for v in self.parts[a].data.vertices]
        vb = [mb @ v.co for v in self.parts[b].data.vertices]
        lo = lambda v: [min(p[i] for p in v) for i in range(3)]
        hi = lambda v: [max(p[i] for p in v) for i in range(3)]
        if any(lo(va)[i] > hi(vb)[i] or lo(vb)[i] > hi(va)[i] for i in range(3)):
            return 0.0, False
        best, cross = 0.0, False
        ta = BVHTree.FromPolygons(va, [p.vertices for p in self.parts[a].data.polygons])
        for src, dst, verts in ((va, b, vb), (vb, a, va)):
            for vidx, faces in islands[dst]:
                pts = [verts[i] for i in vidx]
                l, h = lo(pts), hi(pts)
                inside = [p for p in src if all(l[i] + 1e-4 < p[i] < h[i] - 1e-4 for i in range(3))]
                if not inside:
                    continue
                remap = {v: k for k, v in enumerate(vidx)}
                tree = BVHTree.FromPolygons(pts, [[remap[i] for i in f] for f in faces])
                for p in inside:
                    if parity(tree, p):
                        best = max(best, tree.find_nearest(p)[3])
        tb = BVHTree.FromPolygons(vb, [p.vertices for p in self.parts[b].data.polygons])
        cross = bool(ta.overlap(tb))
        return best, cross


def flying(tracks, n, t):
    """parts that left the model (aim) or are lifting off are not part of the solid anymore."""
    tr = tracks.get(n, {})
    return n != "root" and "aim" in tr and weight(tr["aim"], t) > 0.05


def parity(tree, p):
    d = Vector((0.5377, 0.7071, 0.4593)).normalized()
    n, o = 0, p
    while n < 40:
        hit = tree.ray_cast(o, d)
        if hit[0] is None:
            break
        n += 1
        o = hit[0] + d * 1e-4
    return n % 2 == 1


def islands_of(me):
    """connected shells (by position, so split vertices still join): [(vertex ids, faces)]."""
    key = {}
    weld = [key.setdefault(tuple(round(c, 4) for c in v.co), v.index) for v in me.vertices]
    par = list(range(len(weld)))

    def find(i):
        while par[i] != i:
            par[i] = par[par[i]]
            i = par[i]
        return i

    for p in me.polygons:
        r = find(weld[p.vertices[0]])
        for v in p.vertices[1:]:
            par[find(weld[v])] = r
    groups = {}
    for p in me.polygons:
        groups.setdefault(find(weld[p.vertices[0]]), []).append([weld[v] for v in p.vertices])
    return [(sorted({v for f in fs for v in f}), fs) for fs in groups.values()]


# ---------- preview ----------
FXCOL = {"water": "#4FB4FF", "drop": "#4FB4FF", "beam": "#8FF6FF", "fire": "#C060FF", "flame": "#FF9A2E",
         "trail": "#FFFFFF", "wave": "#D8F4FF", "ring": "#FFB040", "puff": "#E8E8E8", "dust": "#C9B89A",
         "foam": "#EFFFFF", "stars": "#FFE14A", "scrap": "#FFC628", "motes": "#5CFF7A", "swirl": "#C8FFF4",
         "vapor": "#F4F4F4", "glow": "#FFD27A", "ember": "#FF7A2A", "hit": "#FFF27A"}
_mats = {}


def mat(hexc):
    if hexc not in _mats:
        m = bpy.data.materials.new("fx" + hexc)
        m.diffuse_color = tuple(int(hexc[i:i + 2], 16) / 255 for i in (1, 3, 5)) + (1,)
        _mats[hexc] = m
    return _mats[hexc]


def blob(temp, at, r, color, scale=(1, 1, 1), rot=None, kind="ico"):
    bm = bmesh.new()
    if kind == "ring":
        for i in range(12):
            a = i / 12 * math.tau
            bmesh.ops.create_cube(bm, size=r * .28, matrix=Matrix.Translation((math.cos(a) * r, math.sin(a) * r, 0)))
    elif kind == "cone":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=r * .25, radius2=r, depth=1)
    else:
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    me = bpy.data.meshes.new("fx")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat(color))
    o = bpy.data.objects.new("fx", me)
    o.location, o.scale = at, scale
    if rot:
        o.rotation_mode, o.rotation_quaternion = "QUATERNION", rot
    bpy.context.scene.collection.objects.link(o)
    temp.append(o)


def draw_fx(obj, events, t, temp):
    pose = obj.pose(obj.clip["parts"], t)
    root = obj.clip["parts"].get("root", {})
    for e in events:
        if e["name"] == "hit":
            if 0 <= t - e["t"] < .35 and e["contact"] <= 3:
                a = (t - e["t"]) / .35
                at = CONTACTS[e["contact"] - 1]
                blob(temp, at, .5 + a, FXCOL["hit"], kind="ring")
                blob(temp, at, .45 * (1 - a) + .1, "#FFFFFF")
            continue
        if e["name"] != "fx" or not 0 <= t - e["t"] < e["dur"]:
            continue
        a = (t - e["t"]) / e["dur"]
        kind, color = e["kind"], FXCOL[e["kind"]]
        if e["part"]:
            src = pose[e["part"]] @ Vector(e["offset"])
        else:
            src = Vector(e["offset"]) + sample(root.get("pos"), t, ZERO) + CONTACTS[0] * weight(root.get("aim"), t)
        goal = CONTACTS[e["contact"] - 1] if e["contact"] else None
        if kind in ("water", "beam", "fire") and goal:
            d = goal - src
            length = d.length * min(1, a * 4)
            thick = {"water": .32, "beam": .14, "fire": .65}[kind] * (1 - max(0, a - .6) * 1.8)
            blob(temp, src + d.normalized() * length / 2, thick, color, (1, 1, length),
                 d.to_track_quat("Z", "Y"), "cone")
        elif kind == "flame":
            blob(temp, src - Vector((0, 0, .6)), .45, color, (1, 1, -1.2), None, "cone")
        elif kind == "trail":
            blob(temp, src + Vector((0, .5, 0)), .11, color, (1, 9, 1))
        elif kind in ("ring", "wave", "swirl"):
            at = goal if goal and kind != "wave" else src
            blob(temp, at, .4 + 1.2 * a, color, rot=Euler((math.pi / 2, 0, 0)).to_quaternion() if kind == "wave" else None,
                 kind="ring")
        else:
            at = goal if goal and kind in ("dust", "foam", "puff", "ember") else src
            for i in range(5):
                an = i / 5 * math.tau
                spread = .25 + a * (1.1 if goal else .6)
                up = a * (1.0 if kind in ("motes", "stars", "vapor", "scrap") else .3)
                blob(temp, at + Vector((math.cos(an) * spread, math.sin(an) * spread, up)),
                     (.28 if kind in ("dust", "puff", "vapor") else .16) * (1 - a * .6), color)


def tinted(src, e):
    """copy of the part material with its palette blended toward the flash color (all entries or e['colors'])."""
    m = src.copy()
    node = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE")
    img = node.image.copy()
    px = list(img.pixels)
    k = e.get("strength", 1.0)
    rgb = [int(e["color"][i:i + 2], 16) / 255 for i in (1, 3, 5)]
    only = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in e.get("colors", [])]
    for i in range(0, len(px), 4):
        if only and not any(max(abs(px[i + j] - c[j]) for j in range(3)) < .02 for c in only):
            continue
        for j in range(3):
            px[i + j] += (rgb[j] - px[i + j]) * k
    img.pixels = px
    img.pack()
    node.image = img
    m.node_tree.nodes.active = node
    return m


def frame(obj, t, path, cam, res):
    c = obj.clip
    obj.apply(c["parts"], t)
    saved, temp = [], []
    for e in c["events"]:
        if e["name"] == "flash" and e["t"] <= t < e["t"] + e["dur"] and e["part"] in obj.parts:
            me = obj.parts[e["part"]].data
            saved.append((me, me.materials[0]))
            me.materials[0] = tinted(me.materials[0], e)
    for o in obj.parts.values():  # hide scale-0 parts
        o.hide_render = min(o.matrix_world.to_scale()) < 0.02
    draw_fx(obj, c["events"], t, temp)
    center, span = cam
    yaw = 15 if obj.id in ("O09", "O26") else 62 if obj.id in ATTACKS else 35  # 15 shows the lateral sweep
    da.shoot(path, yaw, 24, res, center, span)
    for me, m in reversed(saved):
        me.materials[0] = m
    for o in temp:
        bpy.data.meshes.remove(o.data)


def camera(obj):
    if obj.id in ("O09", "O25", "O26", "O32"):  # wide or high passes
        return (0, -1.8, .7), 13.0
    if obj.id in ATTACKS:
        return (0, -2.2, -.4), 11.0
    return (0, -.3, .2), 7.0


def strip(obj):
    c = obj.clip
    d, imp = c["duration"], c.get("impact")
    evs = [e["t"] for e in c["events"]]
    if imp:
        times = [0, imp * .45, imp * .8, imp + .05, (imp + d) / 2, d * .9]
    else:
        times = [0, .15 * d, .3 * d, .45 * d, .65 * d, .9 * d]
    tmp = []
    for i, t in enumerate(times):
        p = os.path.join(tempfile.gettempdir(), f"da_{obj.id}_{i}.png")
        frame(obj, t, p, camera(obj), 360)
        tmp.append(p)
    out = os.path.join(ROOT, "previews", "anim", obj.name + ".png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    da.grid(tmp, out, cols=6)


def video(obj):
    folder = tempfile.mkdtemp()
    for k in range(int(obj.clip["duration"] * 15) + 1):
        frame(obj, k / 15, os.path.join(folder, f"{k:04d}.png"), camera(obj), 360)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", "15", "-i", os.path.join(folder, "%04d.png"),
                    "-pix_fmt", "yuv420p", os.path.join(ROOT, "previews", "anim", obj.name + ".mp4")], check=True)
    shutil.rmtree(folder)


args = sys.argv[sys.argv.index("--") + 1:]
mode, ids = args[0], args[1:] or sorted(CLIPS)
bad = 0
for oid in ids:
    if mode == "video" and oid not in ATTACKS:
        continue
    if mode != "check" and oid in APPROVED:
        continue
    obj = Obj(oid)
    _mats.clear()  # datablocks die with the reloaded file
    if mode == "check":
        if oid not in APPROVED:
            obj.export()
        for p in obj.check():
            bad += 1
            print("CHECK", obj.name, p)
        print("DONE", obj.name, flush=True)
    else:
        {"strip": strip, "video": video}[mode](obj)
        print("DONE", obj.name, flush=True)
print("PROBLEMS", bad)
