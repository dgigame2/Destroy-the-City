"""Leaderboard v2: self-contained rebuild of the plaza leaderboard (no external kit, no baked textures).

Same layout as Leaderboard.py (final studs, front = -Y, up = +Z, origin = centre of the plinth on the ground),
but every colour comes from a small PALETTE texture: each face's UVs collapse onto the centre of one flat
16 px block of Leaderboard_v2_Palette.png, so nothing can blur or bleed (no normal map, no bake).
The rows are plain (no avatar dots or gears): name, value and avatar are drawn by src/server/Leaderboards.luau.

Run (writes Leaderboard_v2.blend, Leaderboard_v2.fbx and Leaderboard_v2_Palette.png next to this file):
  blender -b --factory-startup --python Leaderboard_v2.py
"""
import math
import os
import struct
import zlib

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
NAME = "Leaderboard_v2"
FONT_PATH = r"C:\Windows\Fonts\ariblk.ttf"
SMOOTH_ANGLE = math.radians(35)  # faces meeting at more than this get a hard edge

# ---------------------------------------------------------------- palette (sRGB)
C = dict(
    steel="#4470b4", steel_dk="#2f5390", block="#26386a", yellow="#f4c430", bolt="#1c2a52",
    frame="#4a74bd", back="#34589a", face="#192a57",
    row_edge="#6f9de3", row="#2c5bb0", gold_edge="#fff0a0", gold_row="#f7c537",
    orange="#f9a326", orange_dk="#d96d14", orange_hi="#ffc457", cream="#fff4dc", brown="#7a3b0c",
    trophy="#f7bd1e", trophy_dk="#d98e12", trophy_base="#c9700f",
    concrete="#c4c9d0", concrete_dk="#a2a8b1", stripe_blue="#2f62b8",
    white="#ffffff", silver="#d6e0ee", bronze="#f0913a", num1="#6e3a0d",
    lens="#fff6c9", spot_dk="#3a3f4a", spot_rim="#2a2e36",
)
COLORS = list(C)
CID = {n: i for i, n in enumerate(COLORS)}
GRID, CELL = 8, 16  # 8 x 8 blocks of 16 px = 128 px texture (mip-safe down to 8 x 8)
assert len(COLORS) <= GRID * GRID


def hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def write_palette(path):
    size = GRID * CELL
    rows = []
    for py in range(size):
        r = bytearray()
        for px in range(size):
            k = (py // CELL) * GRID + px // CELL
            r += bytes(hex_rgb(C[COLORS[k]]) if k < len(COLORS) else (255, 0, 255))
        rows.append(bytes(r))
    raw = b"".join(b"\x00" + r for r in rows)

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def palette_uv(cid):
    col, row_top = cid % GRID, cid // GRID
    return ((col + 0.5) / GRID, 1.0 - (row_top + 0.5) / GRID)


# ---------------------------------------------------------------- layout (same numbers as Leaderboard.py)
PLAT_TOP = 1.4
COL_X, COL_W, COL_D = 7.4, 1.6, 1.2
COL_Z0, COL_Z1 = 2.6, 24.0
PANEL_W, PANEL_Z0, PANEL_Z1, FRAME = 13.2, 4.2, 24.2, 0.5
ROWS, ROW_GAP, ROW_MARGIN, ROW_W = 10, 0.3, 0.45, 11.4
SIGN_Z0, SIGN_Z1, SIGN_W = 25.4, 28.2, 15.4
ROT_FRONT = Matrix.Rotation(math.radians(90), 4, "X")  # local +Z -> world -Y, local +Y -> world +Z


# ---------------------------------------------------------------- bmesh helpers (face.material_index = colour id)

def _tag(faces, col):
    for f in faces:
        f.material_index = CID[col]


def box(bm, center, dims, col, bevel=0.0, rot=None):
    m = Matrix.Translation(Vector(center)) @ (rot.to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*dims, 1))
    r = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    verts = r["verts"]
    _tag({f for v in verts for f in v.link_faces}, col)
    if bevel > 0:
        edges = list({e for v in verts for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=verts + edges, offset=bevel, offset_type="OFFSET", segments=1, profile=0.5,
                        affect="EDGES", clamp_overlap=True, material=CID[col])


def beam(bm, p0, p1, t, col):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    up = "Y" if abs(d.normalized().z) > 0.9 else "Z"
    box(bm, (p0 + p1) / 2, (d.length, t, t), col, rot=d.to_track_quat("X", up).to_matrix())


def lathe(bm, xf, profile, segs, cols, seg_col=None, loop=False):
    """Surface of revolution round local Z, placed by the 4x4 matrix xf. profile = [(r, z)], r = 0 is a pole.
    cols[j] colours the band between profile points j and j+1; seg_col(i) overrides it per segment."""
    rings = []
    for r, z in profile:
        if r < 1e-6:
            rings.append([bm.verts.new(xf @ Vector((0, 0, z)))])
        else:
            rings.append([bm.verts.new(xf @ Vector((r * math.cos(2 * math.pi * i / segs),
                                                    r * math.sin(2 * math.pi * i / segs), z)))
                          for i in range(segs)])
    pairs = list(zip(rings, rings[1:])) + ([(rings[-1], rings[0])] if loop else [])
    for j, (a, b) in enumerate(pairs):
        for i in range(segs):
            k = (i + 1) % segs
            if len(a) == 1:
                f = bm.faces.new((a[0], b[i], b[k]))
            elif len(b) == 1:
                f = bm.faces.new((a[i], a[k], b[0]))
            else:
                f = bm.faces.new((a[i], a[k], b[k], b[i]))
            f.material_index = CID[seg_col(i) if seg_col else cols[min(j, len(cols) - 1)]]


def rrect(w, h, r, segs=6):
    r = max(1e-3, min(r, w / 2 - 1e-3, h / 2 - 1e-3))
    pts = []
    for qx, qz, a0 in ((w / 2 - r, h / 2 - r, 0), (-(w / 2 - r), h / 2 - r, 90),
                       (-(w / 2 - r), -(h / 2 - r), 180), (w / 2 - r, -(h / 2 - r), 270)):
        for i in range(segs + 1):
            a = math.radians(a0 + 90 * i / segs)
            pts.append((qx + r * math.cos(a), qz + r * math.sin(a)))
    return pts


def slab(bm, w, h, r, center, depth, col, chamfer=0.0, side_col=None):
    """Rounded-rectangle plate in the XZ plane, front face toward -Y, with an optional 45-degree front chamfer."""
    cx, cy, cz = center

    def loop(y, inset):
        return [bm.verts.new((cx + x, y, cz + z)) for x, z in rrect(w - 2 * inset, h - 2 * inset, r - inset)]
    back = loop(cy + depth / 2, 0)
    mid = loop(cy - depth / 2 + chamfer, 0) if chamfer > 0 else None
    front = loop(cy - depth / 2, chamfer)
    n = len(back)
    faces = [bm.faces.new(back[::-1])]
    cap = bm.faces.new(front)
    chain = [back, mid, front] if mid else [back, front]
    sides = []
    for a, b in zip(chain, chain[1:]):
        for i in range(n):
            k = (i + 1) % n
            sides.append(bm.faces.new((a[i], a[k], b[k], b[i])))
    _tag(faces + sides, side_col or col)
    _tag([cap], col)


def frame_ring(bm, outer, inner, center, depth, col):
    """Flat ring between two rounded rectangles with the same point count (picture-frame bezel)."""
    cx, cy, cz = center

    def loop(pts, y):
        return [bm.verts.new((cx + x, y, cz + z)) for x, z in pts]
    of, ob = loop(outer, cy - depth / 2), loop(outer, cy + depth / 2)
    inf, inb = loop(inner, cy - depth / 2), loop(inner, cy + depth / 2)
    n = len(outer)
    fs = []
    for i in range(n):
        k = (i + 1) % n
        fs.append(bm.faces.new((of[i], of[k], inf[k], inf[i])))   # front
        fs.append(bm.faces.new((ob[k], ob[i], inb[i], inb[k])))   # back
        fs.append(bm.faces.new((ob[i], ob[k], of[k], of[i])))     # outer wall
        fs.append(bm.faces.new((inf[i], inf[k], inb[k], inb[i])))  # inner wall
    _tag(fs, col)


def tube(bm, path, radius, col, segs=12):
    """Swept circle along a polyline (closed with caps)."""
    path = [Vector(p) for p in path]
    rings = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = t.cross(Vector((0, 1, 0)))
        if side.length < 1e-4:
            side = t.cross(Vector((1, 0, 0)))
        side.normalize()
        up = side.cross(t).normalized()
        rings.append([bm.verts.new(p + radius * (math.cos(2 * math.pi * k / segs) * side
                                                 + math.sin(2 * math.pi * k / segs) * up)) for k in range(segs)])
    fs = []
    for a, b in zip(rings, rings[1:]):
        for k in range(segs):
            j = (k + 1) % segs
            fs.append(bm.faces.new((a[k], a[j], b[j], b[k])))
    fs.append(bm.faces.new(rings[0][::-1]))
    fs.append(bm.faces.new(rings[-1]))
    _tag(fs, col)


_FONT = None


def text(bm, body, height, anchor, y_front, extrude, col, max_w=None, align="CENTER", offset=0.0):
    """Extruded text facing -Y. anchor = (x, z) of its centre (left-middle with align LEFT). Front face at y_front."""
    global _FONT
    if _FONT is None:
        _FONT = bpy.data.fonts.load(FONT_PATH)
    cu = bpy.data.curves.new("tmp_text", "FONT")
    cu.body = body
    cu.font = _FONT
    cu.align_x = "CENTER"
    cu.extrude = extrude / 2
    cu.offset = offset
    cu.resolution_u = 4
    ob = bpy.data.objects.new("tmp_text", cu)
    bpy.context.scene.collection.objects.link(ob)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    sy = height / h
    sx = sy if not max_w or w * sy <= max_w else max_w / w
    ax = min(xs) if align == "LEFT" else (min(xs) + max(xs)) / 2
    m = (Matrix.Translation((anchor[0], y_front + extrude / 2, anchor[1])) @ ROT_FRONT
         @ Matrix.Diagonal((sx, sy, 1, 1)) @ Matrix.Translation((-ax, -(min(ys) + max(ys)) / 2, 0)))
    me.transform(m)
    # copy by hand: bm.from_mesh() on a non-empty bmesh resets the colour ids already stored there
    vs = [bm.verts.new(v.co) for v in me.vertices]
    _tag([bm.faces.new([vs[i] for i in p.vertices]) for p in me.polygons], col)
    bpy.data.objects.remove(ob)
    bpy.data.curves.remove(cu)
    bpy.data.meshes.remove(me)


# ---------------------------------------------------------------- parts

def build_plinth(bm):
    dk, lt = "concrete_dk", "concrete"
    lathe(bm, Matrix(), [(0, 0), (9.6, 0), (9.6, 0.62), (9.52, 0.7), (8.8, 0.7), (8.8, 1.33), (8.73, 1.4),
                         (0, 1.4)], 96, [dk, dk, dk, dk, lt, lt, lt])
    # blue / yellow band round the upper tier: flat blocks with hard colour borders
    lathe(bm, Matrix(), [(8.8, 0.8), (8.88, 0.8), (8.9, 0.82), (8.9, 1.26), (8.88, 1.28), (8.8, 1.28)], 96, None,
          seg_col=lambda i: "stripe_blue" if (i // 3) % 2 == 0 else "yellow")
    # front step down to the ground, yellow nosing on its front edge
    box(bm, (0, -9.73, 0.175), (6.4, 1.46, 0.35), dk, bevel=0.04)
    box(bm, (0, -10.43, 0.33), (6.3, 0.14, 0.08), "yellow", bevel=0.02)


def build_spotlight(bm, s):
    xf = (Matrix.Translation((s * 4.6, -6.6, PLAT_TOP)) @ Matrix.Rotation(math.radians(s * 25), 4, "Z"))
    def B(center, dims, col, bevel):
        box(bm, xf @ Vector(center), dims, col, bevel, rot=xf.to_3x3())
    B((0, 0, 0.125), (1.4, 1.4, 0.25), "spot_dk", 0.05)
    B((0, 0, 0.8), (1.9, 0.34, 0.16), "yellow", 0.04)  # yoke bottom bar
    for side in (-1, 1):
        B((side * 0.88, 0, 1.3), (0.16, 0.34, 1.16), "yellow", 0.04)  # yoke arms
    lathe(bm, xf, [(0, 0.25), (0.2, 0.25), (0.2, 0.62), (0.45, 0.62), (0.45, 0.72), (0, 0.72)], 20,
          ["spot_dk"] * 5)
    pivot = Vector((0, 0, 1.55))
    # pivot pins outside the arms
    for side in (-1, 1):
        pin = xf @ Matrix.Translation(pivot + Vector((side * 0.96, 0, 0))) @ Matrix.Rotation(math.radians(90), 4, "Y")
        lathe(bm, pin, [(0, -0.1), (0.15, -0.1), (0.15, 0.1), (0, 0.1)], 16, ["spot_dk"] * 3)
    # lamp can, tilted 35 degrees up toward the board
    can = xf @ Matrix.Translation(pivot) @ Matrix.Rotation(math.radians(-55), 4, "X")  # local +Z -> forward/up
    prof = [(0, -0.82), (0.3, -0.8), (0.5, -0.72), (0.62, -0.56), (0.66, -0.42),  # rounded back cap
            (0.66, -0.32), (0.72, -0.32), (0.72, -0.24), (0.66, -0.24),           # cooling fin
            (0.66, -0.12), (0.72, -0.12), (0.72, -0.04), (0.66, -0.04),           # cooling fin
            (0.66, 0.5), (0.78, 0.56), (0.78, 0.86), (0.64, 0.86), (0.6, 0.8),    # front rim
            (0, 0.8)]                                                              # lens
    cols = (["spot_dk"] + ["yellow"] * 4 + ["spot_dk"] * 3 + ["yellow"] + ["spot_dk"] * 3 + ["yellow"]
            + ["spot_rim"] * 4 + ["lens"])
    lathe(bm, can, prof, 32, cols)


def build_base(bm):
    build_plinth(bm)
    for s in (-1, 1):
        build_spotlight(bm, s)


def column_truss(bm, cx):
    hw, hd, t, tb = COL_W / 2 - 0.12, COL_D / 2 - 0.12, 0.24, 0.13
    n = 11
    zs = [COL_Z0 + (COL_Z1 - COL_Z0) * i / n for i in range(n + 1)]
    corners = [(-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)]
    for x, y in corners:
        beam(bm, (cx + x, y, COL_Z0), (cx + x, y, COL_Z1), t, "steel")
    for i in range(n):
        z0, z1 = zs[i], zs[i + 1]
        for a in range(4):
            (x0, y0), (x1, y1) = corners[a], corners[(a + 1) % 4]
            beam(bm, (cx + x0, y0, z0), (cx + x1, y1, z1), tb, "steel_dk")
            if a % 2 == 0:
                beam(bm, (cx + x1, y1, z0), (cx + x0, y0, z1), tb, "steel_dk")
            beam(bm, (cx + x0, y0, z1), (cx + x1, y1, z1), tb, "steel")


def beam_truss(bm, x0, x1, z0, z1, depth=0.8):
    t, tb = 0.22, 0.12
    hd = depth / 2 - 0.11
    zb, zt = z0 + 0.11, z1 - 0.11
    for y in (-hd, hd):
        beam(bm, (x0, y, zb), (x1, y, zb), t, "steel")
        beam(bm, (x0, y, zt), (x1, y, zt), t, "steel")
    n = max(2, round((x1 - x0) / (z1 - z0)))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        for y in (-hd, hd):
            beam(bm, (x, y, zb), (x, y, zt), tb, "steel_dk")
        beam(bm, (x, -hd, zt), (x, hd, zt), tb, "steel_dk")
        if i < n:
            xn = x0 + (x1 - x0) * (i + 1) / n
            for y in (-hd, hd):
                a, b = ((x, zb), (xn, zt)) if i % 2 == 0 else ((x, zt), (xn, zb))
                beam(bm, (a[0], y, a[1]), (b[0], y, b[1]), tb, "steel_dk")


def build_frame(bm):
    for s in (-1, 1):
        column_truss(bm, s * COL_X)
    beam_truss(bm, -(COL_X - COL_W / 2), COL_X - COL_W / 2, 2.8, PANEL_Z0)
    beam_truss(bm, -(COL_X - 1.1), COL_X - 1.1, PANEL_Z1, SIGN_Z0)
    for s in (-1, 1):
        for zc, h in ((2.0, 1.2), (24.8, 1.6)):
            box(bm, (s * COL_X, -0.2, zc), (2.2, 2.4, h), "block", bevel=0.1)
            box(bm, (s * COL_X, -1.41, zc - h / 2 + 0.24), (1.8, 0.04, 0.16), "yellow")  # kick strip
            for bx in (-0.7, 0.7):
                for bz in ((zc + 0.15,) if h < 1.4 else (zc + 0.3, zc - 0.05)):
                    lathe(bm, Matrix.Translation((s * COL_X + bx, -1.38, bz)) @ ROT_FRONT,
                          [(0, 0), (0.12, 0), (0.12, 0.05), (0.09, 0.09), (0, 0.1)], 12, ["bolt"] * 4)
        for zc in (3.0, 23.75):
            box(bm, (s * COL_X, 0, zc), (COL_W + 0.14, COL_D + 0.14, 0.32), "yellow", bevel=0.05)
        box(bm, (s * 4.5, 0, SIGN_Z0 - 0.1), (0.9, 0.6, 0.5), "block", bevel=0.06)  # sign posts
    # panel: back slab, recessed dark face and a raised bezel round it
    zc, H = (PANEL_Z0 + PANEL_Z1) / 2, PANEL_Z1 - PANEL_Z0
    box(bm, (0, 0.12, zc), (PANEL_W, 0.5, H), "back", bevel=0.1)
    slab(bm, PANEL_W - 2 * FRAME, H - 2 * FRAME, 0.35, (0, -0.25, zc), 0.16, "face")
    frame_ring(bm, rrect(PANEL_W, H, 0.5), rrect(PANEL_W - 2 * FRAME, H - 2 * FRAME, 0.35), (0, -0.25, zc), 0.34,
               "frame")


def row_z(i):
    inner_top = PANEL_Z1 - FRAME - ROW_MARGIN
    h = (PANEL_Z1 - PANEL_Z0 - 2 * FRAME - 2 * ROW_MARGIN - (ROWS - 1) * ROW_GAP) / ROWS
    return inner_top - h / 2 - i * (h + ROW_GAP), h


NUM_COLS = ["num1", "silver", "bronze"] + ["white"] * 7
NUM_X, NUM_W = -5.52, 1.05  # left edge and max width of "#N": ends before the name column (x = -4.4)


def build_rows(bm):
    for i in range(ROWS):
        zc, h = row_z(i)
        gold = i == 0
        # lighter rim plate, then the smooth row face (front at y = -0.56, the SurfaceGui sits at -0.62)
        slab(bm, ROW_W, h, h * 0.42, (0, -0.40, zc), 0.12, "gold_edge" if gold else "row_edge", chamfer=0.03)
        slab(bm, ROW_W - 0.26, h - 0.26, (h - 0.26) * 0.42, (0, -0.50, zc), 0.12,
             "gold_row" if gold else "row", chamfer=0.035)
        text(bm, f"#{i + 1}", 0.72, (NUM_X, zc), -0.605, 0.045, NUM_COLS[i], max_w=NUM_W, align="LEFT")


def build_sign(bm):
    zc, H = (SIGN_Z0 + SIGN_Z1) / 2, SIGN_Z1 - SIGN_Z0
    slab(bm, SIGN_W, H, 1.0, (0, 0.0, zc), 0.7, "orange_dk", chamfer=0.08)
    slab(bm, SIGN_W - 0.5, H - 0.5, 0.8, (0, -0.4, zc), 0.12, "orange", chamfer=0.03)
    slab(bm, SIGN_W - 1.4, 0.36, 0.18, (0, -0.48, SIGN_Z1 - 0.52), 0.06, "orange_hi", chamfer=0.02)
    # the code covers this with its own MOST XP / MOST KILLS label; kept so the model reads right on its own
    text(bm, "LEADERBOARD", 1.62, (0.9, zc - 0.05), -0.54, 0.04, "brown", max_w=11.58, offset=0.045)
    text(bm, "LEADERBOARD", 1.42, (0.9, zc - 0.05), -0.66, 0.06, "cream", max_w=11.4)


def build_trophy(bm):
    B = Vector((-COL_X + 0.2, -0.8, 25.6))
    box(bm, B + Vector((0, 0, 0.19)), (1.82, 1.82, 0.38), "trophy_base", bevel=0.06)
    box(bm, B + Vector((0, 0, 0.47)), (1.5, 1.5, 0.18), "trophy_dk", bevel=0.04)
    z0 = 0.56  # cup profile starts on top of the base blocks
    prof = [(0, 0), (0.78, 0), (0.8, 0.06), (0.74, 0.14), (0.56, 0.22), (0.36, 0.3), (0.26, 0.4),  # foot
            (0.22, 0.52), (0.3, 0.6), (0.34, 0.68), (0.3, 0.76), (0.22, 0.84),                  # knot
            (0.22, 0.95), (0.3, 1.06), (0.5, 1.16), (0.78, 1.24), (1.02, 1.36),                  # stem flare
            (1.2, 1.52), (1.33, 1.72), (1.42, 1.96), (1.48, 2.22), (1.52, 2.5), (1.54, 2.78),    # bowl
            (1.56, 2.96), (1.6, 3.04), (1.6, 3.108), (1.48, 3.108), (1.42, 3.0),                 # rim lip
            (1.38, 2.7), (1.26, 2.48), (0.9, 2.34), (0.45, 2.3), (0, 2.29)]                      # inside
    lathe(bm, Matrix.Translation(B + Vector((0, 0, z0))), prof, 48, ["trophy"])
    # darker raised band round the bowl and a ring at the stem flare
    for rz, rr, rm in ((2.0, 1.435, 0.07), (1.2, 0.66, 0.06)):
        ring = [(rr + rm * math.cos(a), rz + rm * math.sin(a))
                for a in (2 * math.pi * k / 10 for k in range(10))]
        lathe(bm, Matrix.Translation(B + Vector((0, 0, z0))), ring, 48, ["trophy_dk"], loop=True)
    # two mirrored handles (ear shapes) in the XZ plane
    for s in (-1, 1):
        # both ends run level into the cup wall, so the tube end caps stay hidden inside it
        cx, cz, ax, az = 1.62, 2.3, 0.55, 0.5
        ear = [((cx + ax * math.cos(a)) * s, cz + az * math.sin(a))
               for a in (math.radians(75 - 150 * k / 20) for k in range(21))]
        path = [(1.47 * s, ear[0][1])] + ear + [(1.2 * s, ear[-1][1])]
        tube(bm, [B + Vector((x, 0, z0 + z)) for x, z in path], 0.13, "trophy", segs=12)


# ---------------------------------------------------------------- objects, UVs, export

def make_object(name, fill_fns, palette_mat):
    bm = bmesh.new()
    for fn in fill_fns:
        fn(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="BEAUTY")
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        u, v = palette_uv(f.material_index)
        for lp in f.loops:
            lp[uv].uv = (u, v)
    cids = [f.material_index for f in bm.faces]
    for f in bm.faces:
        f.material_index = 0
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    me.set_sharp_from_angle(angle=SMOOTH_ANGLE)
    me.materials.append(palette_mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob["colour_ids"] = len(set(cids))
    return ob


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pal_path = os.path.join(HERE, f"{NAME}_Palette.png")
    write_palette(pal_path)
    img = bpy.data.images.load(pal_path)
    mat = bpy.data.materials.new(f"{NAME}_Palette")
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.6
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    objs = [make_object("LB_Base", [build_base], mat),
            make_object("LB_Frame", [build_frame], mat),
            make_object("LB_Rows", [build_rows], mat),
            make_object("LB_Sign", [build_sign, build_trophy], mat)]
    return objs


def report(objs):
    allv = []
    for o in objs:
        vs = [o.matrix_world @ v.co for v in o.data.vertices]
        allv += vs
        lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
        hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
        c, d = (lo + hi) / 2, hi - lo
        # Roblox: X = -x (front is -Z), Y = z, Z = y
        print(f"PART {o.name} tris={len(o.data.polygons)} size(x,h,d)=({d.x:.3f},{d.z:.3f},{d.y:.3f}) "
              f"roblox_center=({-c.x:.3f},{c.z:.3f},{c.y:.3f})")
    lo = Vector((min(v.x for v in allv), min(v.y for v in allv), min(v.z for v in allv)))
    hi = Vector((max(v.x for v in allv), max(v.y for v in allv), max(v.z for v in allv)))
    print(f"TOTAL size(x,h,d)=({hi.x - lo.x:.3f},{hi.z - lo.z:.3f},{hi.y - lo.y:.3f}) "
          f"z_center={(lo.y + hi.y) / 2:.3f} bottom={lo.z:.3f}")


def export(objs, path):
    for o in bpy.context.view_layer.objects:
        o.select_set(o in objs)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                             apply_scale_options="FBX_SCALE_ALL", axis_forward="-Z", axis_up="Y",
                             mesh_smooth_type="FACE", path_mode="COPY", embed_textures=True,
                             bake_space_transform=True)


if __name__ == "__main__":
    objs = build()
    report(objs)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, f"{NAME}.blend"))
    export(objs, os.path.join(HERE, f"{NAME}.fbx"))
    print("V2_OK")
