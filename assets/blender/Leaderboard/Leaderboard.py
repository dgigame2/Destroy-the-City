# Build script for fwjelaa's Blender -> Roblox model pipeline (FWJ STUDIOS). See CREDITS.md.
"""Leaderboard: a PORTRAIT (tall) version of the cartoon city leaderboard from the reference.
Orange LEADERBOARD sign with a gold trophy on top, steel-blue truss frame with navy corner blocks and yellow
accents, dark-navy panel with 10 rounded ranking rows (#1 gold with a crown), each row with a flat smooth name
slot (for a SurfaceGui), an avatar circle and a small gear. Round grey stepped plinth with a blue/yellow
stripe band and two yellow spotlights in front.

Everything is laid out in FINAL studs (about 28.6 tall, panel 13.2 x 20) and shrunk by S = 1/7 at the end,
because the kit's preview camera and bake distances are tuned for ~4-stud models. Scale x7 back for Roblox
(see export_scaled.py next to the delivered files).
"""
import importlib
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

KIT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "kit")
if KIT not in sys.path:
    sys.path.insert(0, KIT)
import cuhkit as k  # noqa: E402

importlib.reload(k)

_kit_export = k.export_roblox


def _export(coll, cuh, out_dir, **kw):
    # a 28-stud prop of thin beams and text: keep every triangle (no decimation) up to Roblox's 20k MeshPart cap
    kw.setdefault("tri_budget", 19500)
    return _kit_export(coll, cuh, out_dir, **kw)


k.export_roblox = _export

CUH = "Leaderboard"
S = 1.0 / 7.0  # build scale: final studs -> kit scale

C = dict(
    steel="#4470b4", steel_dk="#2f5390", block="#26386a", yellow="#f4c430",
    frame="#4a74bd", back="#34589a", face="#192a57",
    row_edge="#6f9de3", row="#2c5bb0", gold_edge="#fff0a0", gold_row="#f7c537",
    orange="#f9a326", orange_dk="#d96d14", orange_hi="#ffc457", cream="#fff4dc", brown="#7a3b0c",
    trophy="#f7bd1e", trophy_dk="#d98e12",
    concrete="#c4c9d0", concrete_dk="#a2a8b1", stripe_blue="#2f62b8",
    white="#ffffff", silver="#d6e0ee", bronze="#f0913a", num1="#6e3a0d",
    av_ring="#a8c7ee", av_face="#dbe5f3", gear="#e6ecf4", gear_dk="#8fa3bf", crown="#f08c12",
    lens="#fff6c9", spot_dk="#3a3f4a",
)
FONT_PATH = r"C:\Windows\Fonts\ariblk.ttf"

# ---- layout (final studs; front = -Y, up = +Z)
PLAT_TOP = 1.4
COL_X, COL_W, COL_D = 7.4, 1.6, 1.2
COL_Z0, COL_Z1 = 2.6, 24.0
PANEL_W, PANEL_Z0, PANEL_Z1, FRAME = 13.2, 4.2, 24.2, 0.5
ROWS, ROW_GAP, ROW_MARGIN, ROW_W = 10, 0.3, 0.45, 11.4
SIGN_Z0, SIGN_Z1, SIGN_W = 25.4, 28.2, 15.4


def box(name, coll, loc, dims, material, bevel):
    """k.box with a 1-segment chamfer (a 4-segment one costs 300 triangles per box)."""
    o = k.box(name, coll, loc, dims, material, bevel=bevel, sub=0)
    o.modifiers["Bevel"].segments = 1
    return o


def M(name, color, rough=0.5, coat=0.0):
    return k.mat(f"{CUH}_{name}", color, rough=rough, coat=coat)


# ---------------------------------------------------------------- mesh helpers (one bmesh per object)

def mesh_obj(name, coll, mats, fill, shade_smooth=False):
    me = bpy.data.meshes.new(f"{CUH}_{name}")
    bm = bmesh.new()
    fill(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(f"{CUH}_{name}", me)
    coll.objects.link(obj)
    for m in mats:
        me.materials.append(m)
    if shade_smooth:
        k.smooth(obj)
    return obj


def _tag(faces, mi):
    for f in faces:
        f.material_index = mi


def add_box(bm, center, dims, mi=0, rot=None):
    m = Matrix.Translation(Vector(center)) @ (rot.to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*dims, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    _tag({f for v in r["verts"] for f in v.link_faces}, mi)


def add_beam(bm, p0, p1, t, mi=0):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    up = "Y" if abs(d.normalized().z) > 0.9 else "Z"
    add_box(bm, (p0 + p1) / 2, (d.length, t, t), mi, d.to_track_quat("X", up).to_matrix())


def add_prism(bm, pts, center, depth, mi=0, axis_rot=None):
    """2D outline pts (x, z) extruded along Y (front face at y - depth/2), optionally rotated."""
    cx, cy, cz = center
    rot = axis_rot or Matrix.Identity(3)

    def P(x, y, z):
        return Vector((cx, cy, cz)) + rot @ Vector((x, y, z))
    front = [bm.verts.new(P(x, -depth / 2, z)) for x, z in pts]
    back = [bm.verts.new(P(x, depth / 2, z)) for x, z in pts]
    caps = [bm.faces.new(front), bm.faces.new(back[::-1])]
    sides = []
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        sides.append(bm.faces.new((front[i], back[i], back[j], front[j])))
    tri = bmesh.ops.triangulate(bm, faces=caps)
    _tag(tri["faces"] + sides, mi)


def rrect(w, h, r, segs=5):
    r = min(r, w / 2 - 1e-3, h / 2 - 1e-3)
    pts = []
    for qx, qz, a0 in ((w / 2 - r, h / 2 - r, 0), (-(w / 2 - r), h / 2 - r, 90),
                       (-(w / 2 - r), -(h / 2 - r), 180), (w / 2 - r, -(h / 2 - r), 270)):
        for i in range(segs + 1):
            a = math.radians(a0 + 90 * i / segs)
            pts.append((qx + r * math.cos(a), qz + r * math.sin(a)))
    return pts


def gear_pts(r_out, r_in, teeth=8, steps=3):
    pts = []
    for i in range(teeth):
        a = 2 * math.pi * i / teeth
        half = math.pi / teeth
        for s in range(steps + 1):  # tooth top
            t = a - half * 0.45 + half * 0.9 * s / steps
            pts.append((r_out * math.cos(t), r_out * math.sin(t)))
        for s in range(steps + 1):  # valley
            t = a + half * 0.75 + half * 0.5 * s / steps
            pts.append((r_in * math.cos(t), r_in * math.sin(t)))
    return pts


def add_lathe(bm, base, profile, segs, mi=0, rot=None, stripe=None, loop=False):
    """Surface of revolution round local Z. profile = [(r, z)]; r = 0 makes a pole.
    stripe = (mi_a, mi_b, segments_per_stripe) alternates materials round the ring."""
    rot = rot or Matrix.Identity(3)
    base = Vector(base)
    rings = []
    for r, z in profile:
        if r < 1e-6:
            rings.append([bm.verts.new(base + rot @ Vector((0, 0, z)))])
        else:
            rings.append([bm.verts.new(base + rot @ Vector((r * math.cos(2 * math.pi * i / segs),
                                                             r * math.sin(2 * math.pi * i / segs), z)))
                          for i in range(segs)])
    pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if loop else [])
    for a, b in pairs:
        for i in range(segs):
            j = (i + 1) % segs
            if len(a) == 1:
                f = bm.faces.new((a[0], b[i], b[j]))
            elif len(b) == 1:
                f = bm.faces.new((a[i], a[j], b[0]))
            else:
                f = bm.faces.new((a[i], a[j], b[j], b[i]))
            f.material_index = (stripe[0] if (i // stripe[2]) % 2 == 0 else stripe[1]) if stripe else mi


ROT_FRONT = Matrix.Rotation(math.radians(90), 3, "X")  # local +Z -> world -Y (faces the viewer)


# ---------------------------------------------------------------- text

def text_mesh(name, coll, body, mat, height, anchor, y, extrude, bevel=0.0, max_w=None, align="CENTER", offset=0.0):
    """Extruded text facing -Y. anchor = (x, z) of the centre (or left-middle with align LEFT)."""
    cu = bpy.data.curves.new(f"{CUH}_{name}", "FONT")
    cu.body = body
    if os.path.exists(FONT_PATH):
        cu.font = bpy.data.fonts.get("ariblk") or bpy.data.fonts.load(FONT_PATH)
    cu.align_x = "CENTER"
    cu.extrude = extrude
    cu.bevel_depth = bevel
    cu.bevel_resolution = 0
    cu.offset = offset
    cu.resolution_u = 2
    cu.materials.append(mat)
    obj = bpy.data.objects.new(f"{CUH}_{name}", cu)
    coll.objects.link(obj)
    obj = k.to_mesh(obj)
    me = obj.data
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    sy = height / h
    sx = sy if not max_w or w * sy <= max_w else max_w / w
    ax = min(xs) if align == "LEFT" else (min(xs) + max(xs)) / 2
    m = (Matrix.Translation((anchor[0], y, anchor[1])) @ ROT_FRONT.to_4x4()
         @ Matrix.Diagonal((sx, sy, 1, 1)) @ Matrix.Translation((-ax, -(min(ys) + max(ys)) / 2, 0)))
    me.transform(m)
    for p in me.polygons:
        p.use_smooth = False
    return obj


# ---------------------------------------------------------------- parts

def build_plinth(coll):
    mats = [M("Concrete", C["concrete"], 0.85), M("ConcreteDk", C["concrete_dk"], 0.85),
            M("StripeBlue", C["stripe_blue"], 0.5), M("Yellow", C["yellow"], 0.45)]

    def fill(bm):
        add_lathe(bm, (0, 0, 0), [(0, 0), (9.6, 0), (9.6, 0.7), (0, 0.7)], 64, mi=1)
        add_lathe(bm, (0, 0, 0), [(0, 0.69), (8.8, 0.69), (8.8, PLAT_TOP), (0, PLAT_TOP)], 64, mi=0)
        # blue / yellow hazard band round the upper disc
        add_lathe(bm, (0, 0, 0), [(8.7, 0.8), (8.86, 0.8), (8.86, 1.3), (8.7, 1.3)], 96,
                  stripe=(2, 3, 3), loop=True)
        # front step down to the ground
        add_box(bm, (0, -9.75, 0.175), (6.4, 1.5, 0.35), 1)
        add_box(bm, (0, -9.75, 0.355), (6.4, 0.12, 0.03), 3)  # yellow nosing on the step
    mesh_obj("Plinth", coll, mats, fill)


def column_truss(bm, cx):
    """Square truss column: 4 posts, X braces on every face, ties at each level."""
    hw, hd, t, tb = COL_W / 2 - 0.12, COL_D / 2 - 0.12, 0.24, 0.13
    n = 11
    zs = [COL_Z0 + (COL_Z1 - COL_Z0) * i / n for i in range(n + 1)]
    corners = [(-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)]
    for x, y in corners:
        add_beam(bm, (cx + x, y, COL_Z0), (cx + x, y, COL_Z1), t, 0)
    for i in range(n):
        z0, z1 = zs[i], zs[i + 1]
        for a in range(4):
            (x0, y0), (x1, y1) = corners[a], corners[(a + 1) % 4]
            add_beam(bm, (cx + x0, y0, z0), (cx + x1, y1, z1), tb, 1)
            if a % 2 == 0:  # X braces on front and back, a single diagonal on the sides
                add_beam(bm, (cx + x1, y1, z0), (cx + x0, y0, z1), tb, 1)
            add_beam(bm, (cx + x0, y0, z1), (cx + x1, y1, z1), tb, 0)


def beam_truss(bm, x0, x1, z0, z1, depth=0.8):
    t, tb = 0.22, 0.12
    hd = depth / 2 - 0.11
    zb, zt = z0 + 0.11, z1 - 0.11
    for y in (-hd, hd):
        add_beam(bm, (x0, y, zb), (x1, y, zb), t, 0)
        add_beam(bm, (x0, y, zt), (x1, y, zt), t, 0)
    n = max(2, round((x1 - x0) / (z1 - z0)))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        for y in (-hd, hd):
            add_beam(bm, (x, y, zb), (x, y, zt), tb, 1)
        add_beam(bm, (x, -hd, zt), (x, hd, zt), tb, 1)
        if i < n:
            xn = x0 + (x1 - x0) * (i + 1) / n
            for y in (-hd, hd):
                a, b = ((x, zb), (xn, zt)) if i % 2 == 0 else ((x, zt), (xn, zb))
                add_beam(bm, (a[0], y, a[1]), (b[0], y, b[1]), tb, 1)


def build_frame(coll):
    mats = [M("Steel", C["steel"], 0.4, 0.2), M("SteelDk", C["steel_dk"], 0.45, 0.2)]

    def fill(bm):
        for s in (-1, 1):
            column_truss(bm, s * COL_X)
        beam_truss(bm, -(COL_X - COL_W / 2), COL_X - COL_W / 2, 2.8, PANEL_Z0)
        beam_truss(bm, -(COL_X - 1.1), COL_X - 1.1, PANEL_Z1, SIGN_Z0)
    mesh_obj("Truss", coll, mats, fill)

    block = M("Block", C["block"], 0.45, 0.2)
    yellow = M("Yellow", C["yellow"], 0.45)
    bolt = M("Bolt", C["steel_dk"], 0.35, 0.3)
    for s in (-1, 1):
        for tag, zc, h in (("Foot", 2.0, 1.2), ("Top", 24.8, 1.6)):
            box(f"{CUH}_{tag}Block{s}", coll, (s * COL_X, -0.2, zc), (2.2, 2.4, h), block, 0.12)
        # yellow collars just above the foot and just under the top block
        for tag, zc in (("CollarLo", 3.0), ("CollarHi", 23.75)):
            box(f"{CUH}_{tag}{s}", coll, (s * COL_X, 0, zc), (COL_W + 0.14, COL_D + 0.14, 0.32), yellow, 0.05)

    def accents(bm):
        for s in (-1, 1):
            for zc, h in ((2.0, 1.2), (24.8, 1.6)):
                add_box(bm, (s * COL_X, -1.42, zc - h / 2 + 0.22), (1.9, 0.06, 0.18), 0)  # yellow kick strip
                for bx in (-0.7, 0.7):
                    for bz in ((zc + 0.15,) if h < 1.4 else (zc + 0.25, zc - 0.05)):
                        add_lathe(bm, (s * COL_X + bx, -1.4, bz), [(0, 0), (0.11, 0), (0.11, 0.07), (0, 0.09)],
                                  8, mi=1, rot=ROT_FRONT)
    mesh_obj("BlockDetails", coll, [yellow, bolt], accents)


def build_panel(coll):
    back = M("PanelBack", C["back"], 0.5, 0.1)
    frame = M("PanelFrame", C["frame"], 0.4, 0.25)
    face = M("PanelFace", C["face"], 0.55)
    zc = (PANEL_Z0 + PANEL_Z1) / 2
    H = PANEL_Z1 - PANEL_Z0
    box(f"{CUH}_PanelBack", coll, (0, 0.12, zc), (PANEL_W, 0.5, H), back, 0.12)

    def rim(bm):
        add_prism(bm, rrect(PANEL_W, H, 0.5), (0, -0.2, zc), 0.25, 0)
    mesh_obj("PanelFrame", coll, [frame], rim)

    def inner(bm):
        add_prism(bm, rrect(PANEL_W - 2 * FRAME, H - 2 * FRAME, 0.35), (0, -0.3, zc), 0.12, 0)
    mesh_obj("PanelFace", coll, [face], inner)


def row_z(i):
    inner_top = PANEL_Z1 - FRAME - ROW_MARGIN
    h = (PANEL_Z1 - PANEL_Z0 - 2 * FRAME - 2 * ROW_MARGIN - (ROWS - 1) * ROW_GAP) / ROWS
    return inner_top - h / 2 - i * (h + ROW_GAP), h


def build_rows(coll):
    mats = [M("RowEdge", C["row_edge"], 0.4, 0.2), M("Row", C["row"], 0.45, 0.15),
            M("GoldEdge", C["gold_edge"], 0.35, 0.3), M("GoldRow", C["gold_row"], 0.35, 0.3)]
    det_mats = [M("AvRing", C["av_ring"], 0.4, 0.2), M("AvFace", C["av_face"], 0.5),
                M("Gear", C["gear"], 0.35, 0.3), M("GearDk", C["gear_dk"], 0.4), M("Crown", C["crown"], 0.3, 0.5)]
    num_cols = [C["num1"], C["silver"], C["bronze"]] + [C["white"]] * 7
    left = -ROW_W / 2

    def plates(bm):
        for i in range(ROWS):
            zc, h = row_z(i)
            gold = i == 0
            add_prism(bm, rrect(ROW_W, h, h * 0.42), (0, -0.4, zc), 0.12, 2 if gold else 0)
            add_prism(bm, rrect(ROW_W - 0.26, h - 0.26, (h - 0.26) * 0.42), (0, -0.5, zc), 0.12, 3 if gold else 1)
    mesh_obj("Rows", coll, mats, plates)

    def details(bm):
        for i in range(ROWS):
            zc, h = row_z(i)
            # avatar circle (ring + face) and the gear for the value
            add_lathe(bm, (2.9, -0.55, zc), [(0, 0), (0.6, 0), (0.6, 0.12), (0, 0.12)], 16, 0, ROT_FRONT)
            add_lathe(bm, (2.9, -0.66, zc), [(0, 0), (0.47, 0), (0.47, 0.06), (0, 0.06)], 16, 1, ROT_FRONT)
            add_prism(bm, gear_pts(0.34, 0.25, steps=1), (5.0, -0.6, zc), 0.12, 2)
            add_lathe(bm, (5.0, -0.66, zc), [(0, 0), (0.12, 0), (0.12, 0.04), (0, 0.04)], 8, 3, ROT_FRONT)
        # crown next to #1
        zc, h = row_z(0)
        cx = left + 2.35
        add_box(bm, (cx, -0.62, zc - 0.22), (0.78, 0.14, 0.2), 4)
        for dx, ht in ((-0.3, 0.42), (0, 0.55), (0.3, 0.42)):
            pts = [(dx - 0.15, 0), (dx + 0.15, 0), (dx, ht)]
            add_prism(bm, pts, (cx, -0.62, zc - 0.13), 0.14, 4)
            add_lathe(bm, (cx + dx, -0.62, zc - 0.13 + ht), [(0, -0.08), (0.07, -0.04), (0.07, 0.04), (0, 0.08)],
                      8, 4)
    mesh_obj("RowDetails", coll, det_mats, details)

    for i in range(ROWS):
        zc, h = row_z(i)
        text_mesh(f"Num{i + 1}", coll, f"#{i + 1}", M(f"Num{i + 1}", num_cols[i], 0.4, 0.2), 0.78,
                  (left + 0.45, zc), -0.58, 0.05, max_w=1.35, align="LEFT")


def build_sign(coll):
    zc = (SIGN_Z0 + SIGN_Z1) / 2
    H = SIGN_Z1 - SIGN_Z0

    def plates(bm):
        add_prism(bm, rrect(SIGN_W, H, 1.0), (0, 0.0, zc), 0.7, 0)
        add_prism(bm, rrect(SIGN_W - 0.5, H - 0.5, 0.8), (0, -0.4, zc), 0.12, 1)
        add_prism(bm, rrect(SIGN_W - 1.4, 0.38, 0.19), (0, -0.48, SIGN_Z1 - 0.55), 0.06, 2)  # top highlight
    mesh_obj("Sign", coll, [M("OrangeDk", C["orange_dk"], 0.4, 0.3), M("Orange", C["orange"], 0.35, 0.4),
                            M("OrangeHi", C["orange_hi"], 0.35, 0.4)], plates)
    # post blocks under the sign so it sits on the top truss
    for s in (-1, 1):
        box(f"{CUH}_SignPost{s}", coll, (s * 4.5, 0, SIGN_Z0 - 0.1), (0.9, 0.6, 0.5), M("Block", C["block"]), 0.06)
    tx, tw = 0.9, 11.4
    text_mesh("TitleOutline", coll, "LEADERBOARD", M("Brown", C["brown"], 0.5), 1.62, (tx, zc - 0.05), -0.5,
              0.04, offset=0.045, max_w=tw + 0.18)
    text_mesh("Title", coll, "LEADERBOARD", M("Cream", C["cream"], 0.35, 0.3), 1.42, (tx, zc - 0.05), -0.62,
              0.06, max_w=tw)


def build_trophy(coll):
    gold, dark = M("Trophy", C["trophy"], 0.25, 0.8), M("TrophyDk", C["trophy_dk"], 0.3, 0.6)
    base = Vector((-COL_X + 0.2, -0.8, 25.6))

    def fill(bm):
        add_box(bm, base + Vector((0, 0, 0.2)), (1.3, 1.3, 0.4), 1)
        add_lathe(bm, base + Vector((0, 0, 0.4)),
                  [(0, 0), (0.55, 0), (0.5, 0.18), (0.2, 0.3), (0.16, 0.65), (0.32, 0.8), (0.92, 1.05),
                   (1.05, 1.55), (1.08, 2.15), (1.0, 2.22), (0.88, 2.1), (0, 1.95)], 28, 0)
        add_lathe(bm, base + Vector((0, 0, 1.45)), [(0.9, -0.08), (1.0, -0.08), (1.0, 0.08), (0.9, 0.08)], 28, 1,
                  loop=True)  # darker band round the cup
    mesh_obj("Trophy", coll, [gold, dark], fill, shade_smooth=True)
    for s in (-1, 1):
        x = base.x + s * 0.95
        h = k.tube(f"{CUH}_Handle{s}", coll,
                   [(x, base.y, base.z + 2.35), (x + s * 0.55, base.y, base.z + 2.3), (x + s * 0.6, base.y, base.z + 1.85),
                    (x + s * 0.15, base.y, base.z + 1.55)], [0.12, 0.12, 0.12, 0.11], gold, res=4)
        h.data.bevel_resolution = 2
        k.to_mesh(h)
    big = Matrix.Translation(base) @ Matrix.Scale(1.4, 4) @ Matrix.Translation(-base)
    for o in k.by_prefix(coll, f"{CUH}_Trophy", f"{CUH}_Handle"):
        o.data.transform(big)


def build_spotlights(coll):
    mats = [M("Spot", C["yellow"], 0.35, 0.4), M("SpotDk", C["spot_dk"], 0.5), M("Lens", C["lens"], 0.2, 0.6)]

    def fill(bm):
        for s in (-1, 1):
            p = Vector((s * 4.6, -6.6, PLAT_TOP))
            add_box(bm, p + Vector((0, 0, 0.2)), (1.5, 1.5, 0.4), 1)
            add_lathe(bm, p + Vector((0, 0, 0.4)), [(0, 0), (0.25, 0), (0.25, 0.5), (0, 0.5)], 12, 1)
            for side in (-1, 1):  # yoke arms
                add_box(bm, p + Vector((side * 0.78, 0, 1.05)), (0.14, 0.3, 1.1), 0)
            add_box(bm, p + Vector((0, 0, 0.6)), (1.7, 0.3, 0.18), 0)
            pivot = p + Vector((0, 0, 1.35))
            aim = (Vector((s * 0.8, 0.0, 6.5)) - pivot).normalized()
            rot = aim.to_track_quat("Z", "Y").to_matrix()
            add_lathe(bm, pivot - aim * 0.9, [(0, 0), (0.42, 0), (0.62, 0.9), (0.72, 1.55), (0.8, 1.7),
                                               (0.66, 1.72), (0, 1.68)], 20, 0, rot)
            add_lathe(bm, pivot - aim * 0.9 + aim * 1.66, [(0, 0), (0.64, 0), (0, 0.04)], 20, 2, rot)
    mesh_obj("Spotlights", coll, mats, fill)


def build():
    coll = k.new_scene(CUH)
    build_plinth(coll)
    build_frame(coll)
    build_panel(coll)
    build_rows(coll)
    build_sign(coll)
    build_trophy(coll)
    build_spotlights(coll)
    for o in coll.objects:  # shrink to kit scale (x7 again for Roblox)
        o.location = o.location * S
        o.scale = o.scale * S
    return coll


if __name__ == "__main__":
    build()
