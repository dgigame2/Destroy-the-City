"""SHOP icon: supermarket basket, 3/4 view, narrow base, thick rim, vertical vents.

Accent = ramp `rose` (body). Handle = ramp `steel`. Recolor: --swap rose=gold.
"""

import ink
from ink import INK, box, oval

_svg = ink.Art.svg


def _svg_with_front(self, title, outline=True, studs=True, angle=0, relief=ink.DEFAULT_RELIEF):
    """Insert a.front above the rim-light layers, below the stud layer."""
    out = _svg(self, title, outline, studs, angle, relief)
    front = getattr(self, "front", "")
    if not front:
        return out
    g = f'<g transform="translate(128 128) rotate({angle}) scale(.969) translate(-128 -128)">{front}</g>'
    at = out.rfind("<g data-studs")
    at = out.rfind("</svg>") if at < 0 else at
    return out[:at] + g + out[at:]


ink.Art.svg = _svg_with_front


PITCH = 38


def slot(x, top, h=32, w=9):
    return f"M{x} {top:g}L{x + w} {top - 0.85 * w:g}V{top - 0.85 * w + h:g}L{x} {top + h:g}Z"


# Handle anchors sit ~15% of the rim depth toward the viewer (down-left); the top stays
# centred over the opening, so the handle leans back. Shift fades from B at y=108 to 0 at y=22.
B = (-7.5, 6.6)


def P(x, y):
    t = min(max((108 - y) / 86, 0), 1)
    return x + B[0] * (1 - t), y + B[1] * (1 - t)


def T(x, y):
    px, py = P(x, y)
    return f"{px:g} {py:g}"


E = (6.4, -5.6)  # handle thickness (20% less), swept toward the back along the depth axis
NSW = 8


def pc(cmds):
    out = []
    for c in cmds:
        k, *v = c
        pts = [P(v[i], v[i + 1]) for i in range(0, len(v), 2)]
        out.append(k + " ".join(f"{x:g} {y:g}" for x, y in pts))
    return "".join(out)


def rp(a, d, fill="none", stroke="none", w=0, dx=0, dy=0, op=1, cap="round"):
    t = f' transform="translate({dx:g} {dy:g})"' if dx or dy else ""
    return (
        f'<path d="{d}" fill="{a.colour(fill)}" stroke="{a.colour(stroke)}" stroke-width="{w:g}" '
        f'stroke-linecap="{cap}" opacity="{op:g}"{t}/>'
    )


# Band 14.4 wide (was 18), same centre line.
FACE = [("M", 39.8, 108), ("L", 39.8, 55), ("Q", 39.8, 23.8, 71, 23.8), ("L", 177, 23.8),
        ("Q", 208.2, 23.8, 208.2, 55), ("L", 208.2, 108), ("L", 193.8, 108), ("L", 193.8, 55),
        ("Q", 193.8, 38.2, 177, 38.2), ("L", 71, 38.2), ("Q", 54.2, 38.2, 54.2, 55), ("L", 54.2, 108)]
CL = [("M", 45.6, 108), ("L", 45.6, 53.6), ("Q", 45.6, 29.6, 69.6, 29.6), ("L", 178.4, 29.6),
      ("Q", 202.4, 29.6, 202.4, 53.6), ("L", 202.4, 108)]
TOP = [("M", 39.8, 55), ("Q", 39.8, 23.8, 71, 23.8), ("L", 177, 23.8), ("Q", 208.2, 23.8, 208.2, 55)]
RIGHT = [("M", 208.2, 55), ("L", 208.2, 108)]
LEFT_IN = [("M", 54.2, 108), ("L", 54.2, 56)]
HILITE = [("M", 43.6, 108), ("L", 43.6, 55), ("Q", 43.6, 27.6, 71, 27.6), ("L", 177, 27.6),
          ("Q", 197.4, 27.6, 197.4, 52), ("L", 197.4, 108)]
SHADE_A = [("M", 51.2, 108), ("L", 51.2, 57), ("Q", 51.2, 35.2, 70, 35.2), ("L", 176, 35.2)]
SHADE_B = [("M", 204.7, 55), ("L", 204.7, 108)]


def _end(cmds, y=102):
    """Same path but the right leg stops at y (rounded end added by the caller)."""
    return [c if c[-1] != 108 else c[:-1] + (y,) for c in cmds]


# Right leg with a rounded 3D end (radius = half the band), used by the front overlay.
FACE_F = [c for c in FACE[:5]] + [("L", 208.2, 101), ("Q", 208.2, 108.2, 201, 108.2), ("Q", 193.8, 108.2, 193.8, 101),
                                  ("L", 193.8, 55)] + FACE[8:]
CL_F = CL[:-1] + [("L", 202.4, 103)]
RIGHT_F = [("M", 208.2, 55), ("L", 208.2, 101), ("Q", 208.2, 108.2, 201, 108.2)]


def draw_handle(a, out, front):
    face = pc(FACE_F if front else FACE) + "Z"
    clip = "hface-f" if front else "hface"
    a.defs.append(f'<clipPath id="{clip}"><path d="{face}"/></clipPath>')
    g = ""
    if front:  # only the part of the right leg below the arch, drawn over the rim light
        a.defs.append('<clipPath id="hcut"><rect x="170" y="56" width="90" height="120"/></clipPath>')
        a.defs.append('<clipPath id="hcut2"><rect x="170" y="54" width="90" height="120"/></clipPath>')
        g = ' clip-path="url(#hcut)"'
    out.append(f"<g{g}>")
    cl = pc(CL_F if front else CL)
    if front:  # contact shadow of the rounded leg end on the wall
        out.append(rp(a, face, INK, "none", 0, 3, 4.5, op=0.3))
    for i in range(3):  # outline: outer 10.3, inner 7.5, around the swept volume
        out.append(rp(a, cl, "none", INK, 32.2, E[0] * i / 2, E[1] * i / 2, cap="round"))
    if front:  # face layers start 2 units higher so the clip edge leaves no dark line
        out.append('</g><g clip-path="url(#hcut2)">')
    dark = a.tone("steel", 3)
    for i in range(NSW, 0, -1):
        out.append(rp(a, face, dark, dark, 0.6, E[0] * i / NSW, E[1] * i / NSW))
    for cmds, tone, wd in ((TOP, 1, 2.2), (RIGHT_F if front else RIGHT, 3, 2.2), (LEFT_IN, 3, 2.2)):
        d = pc(cmds)
        for i in range(1, NSW + 1):
            out.append(rp(a, d, "none", a.tone("steel", tone if tone != 1 else 0), wd, E[0] * i / NSW, E[1] * i / NSW))
    out.append(rp(a, face, "steel"))
    out.append(f'<g clip-path="url(#{clip})">')
    out.append(rp(a, pc(SHADE_A), "none", dark, 3.2, op=0.5))
    out.append(rp(a, pc(_end(SHADE_B, 103)), "none", dark, 3.2, op=0.55))
    out.append(rp(a, pc(_end(HILITE, 103) if front else HILITE), "none", "#fff", 2.4, op=0.5))
    out.append(rp(a, f"M{P(88, 27.6)[0]:g} {P(88, 27.6)[1]:g}H{P(128, 27.6)[0]:g}", "none", "#fff", 2, op=0.75))
    out.append("</g></g>")


def rpoly(pts, r):
    n = len(pts)
    d = ""
    for i, (x, y) in enumerate(pts):
        ax, ay = pts[i - 1]
        bx, by = pts[(i + 1) % n]
        ua = ((ax - x), (ay - y))
        ub = ((bx - x), (by - y))
        la, lb = (ua[0] ** 2 + ua[1] ** 2) ** 0.5, (ub[0] ** 2 + ub[1] ** 2) ** 0.5
        s = (x + ua[0] / la * r, y + ua[1] / la * r)
        e = (x + ub[0] / lb * r, y + ub[1] / lb * r)
        d += ("M" if i == 0 else "L") + f"{s[0]:g} {s[1]:g}Q{x:g} {y:g} {e[0]:g} {e[1]:g}"
    return d + "Z"


def lerp_pts(pts, d, k=1.0):
    return [(x + d[0] * k, y + d[1] * k) for x, y in pts]


def draw_boss(a, out):
    """Wall-mounted hinge boss: a rounded block with real depth on the right wall plane."""
    cx, cy = 196.5, 114
    u, v = (12.5, -11), (0, 13)  # half-extents along the depth axis and down the wall
    foot = [(cx - u[0] - v[0], cy - u[1] - v[1]), (cx + u[0] - v[0], cy + u[1] - v[1]),
            (cx + u[0] + v[0], cy + u[1] + v[1]), (cx - u[0] + v[0], cy - u[1] + v[1])]
    d_out = (4.5, 1.8)  # outer face sits this far out from the wall (toward the viewer)
    face = lerp_pts(foot, d_out)
    fd = rpoly(face, 4.5)
    # contact shadow on the wall
    out.append(rp(a, rpoly(lerp_pts(foot, (2, 3.5)), 5), INK, "none", 0, op=0.32))
    for i in range(3):  # outline around the whole block
        out.append(rp(a, fd, INK, INK, 5.6, -d_out[0] * i / 2, -d_out[1] * i / 2))
    dark = a.tone("steel", 3)
    for i in range(6, 0, -1):
        out.append(rp(a, fd, dark, dark, 0.5, -d_out[0] * i / 6, -d_out[1] * i / 6))
    for (p, q, tone) in ((face[0], face[1], 0), (face[3], face[0], 2)):  # lit top, side
        d = f"M{p[0]:g} {p[1]:g}L{q[0]:g} {q[1]:g}"
        for i in range(1, 7):
            out.append(rp(a, d, "none", a.tone("steel", tone), 1.8, -d_out[0] * i / 6, -d_out[1] * i / 6))
    out.append(rp(a, fd, "steel"))
    out.append(rp(a, f"M{face[0][0] + 4:g} {face[0][1] + 2.2:g}L{face[1][0] - 4:g} {face[1][1] + 2.2:g}", "none", "#fff", 1.8, op=0.6))
    out.append(rp(a, f"M{face[3][0] + 4:g} {face[3][1] - 2.2:g}L{face[2][0] - 4:g} {face[2][1] - 2.2:g}", "none", dark, 2.2, op=0.45))


def draw_pin(a, out):
    """Small pin through the leg end, with contact shadow and a visible rim."""
    px, py = P(201, 101)
    out.append(a.path(oval(px + 1.2, py + 2, 4.4), INK, 0.35))
    out.append(a.path(oval(px, py, 4.2), INK))
    out.append(a.path(oval(px, py, 3.1), a.tone("steel", 3)))
    out.append(a.path(oval(px - 0.3, py - 0.4, 2.3), a.tone("steel", 0)))
    out.append(a.path(oval(px - 0.8, py - 1.0, 0.7), "#fff", 0.9))


def shop_basket_super(a):
    a.cap = 0.9
    # 3D handle: real thickness swept back along the depth axis (E), flat front face, lit top,
    # dark sides, highlights following the curves. Drawn first so the rim hides the left leg.
    draw_handle(a, a.body, front=False)
    R = lambda n: a.tone("rose", n)  # noqa: E731
    W = "#fff"
    # Thick rim: top plane (deeper extrusion, rounded left corner), lit ring, deep opening.
    a.part("M72 64H212Q226 64 224.2 76L176 108H29Q22 108 27.3 103.4Z", "rose", 12, edge=True, lip=3)
    a.body.append(rp(a, "M72 64H212Q226 64 224.2 76L176 108H29Q22 108 27.3 103.4Z", W, "none", 0, op=0.14))
    a.paint("M88 69H210L168 100H46Z", R(3))
    a.paint("M88 69L46 100L58 100L93 75Z", R(2))  # inner left wall, faces the viewer
    a.paint("M88 69H210L202 80H80Z", R(2))  # inner back wall
    a.body.append(rp(a, "M88 69H210L208 74.5H85Z", INK, "none", 0, op=0.32))  # shade under the back rim
    a.body.append(rp(a, "M58 95H165L168 100H46Z", INK, "none", 0, op=0.4))  # floor shadow at the front rim
    a.body.append(rp(a, "M46.5 101.4L168 101.4", "none", W, 1.8, op=0.55))  # lit inner lip of the front rim
    a.body.append(rp(a, "M73 65.6H211", "none", W, 2, op=0.6))  # lit back rim
    a.body.append(rp(a, "M28.6 101L71 66.5", "none", W, 2, op=0.45))
    # Right wall (darker, rounded lower corners) then front wall (narrower at the base).
    a.raised(
        "M176 108L224.2 76L209.4 162.1Q208 170 202.1 175.4L171.9 202.6Q166 208 166.8 200Z",
        R(2), R(3), offset=(-3, 7),
    )
    a.body.append(rp(a, "M176 108L224.2 76L209.4 162.1Q208 170 202.1 175.4L171.9 202.6Q166 208 166.8 200Z", INK, "none", 0, op=0.16))
    a.raised(
        "M29 108H176L164 204Q162 214 150 214H66Q54 214 52 204L24.1 114.7Q22 108 29 108Z",
        "rose", R(2), offset=(-4, 8),
    )
    a.body.append(rp(a, "M176 108L166.8 200L172 198L181 112Z", INK, "none", 0, op=0.28))  # occlusion in the crease
    for y0, xl, xr in ((184, 59, 169), (194, 55, 166), (203, 52, 164)):  # soft base shade, 3 stacked bands
        a.body.append(rp(a, f"M{xl} {y0}H{xr}L164 204Q162 214 150 214H66Q54 214 52 204Z", INK, "none", 0, op=0.09))
    a.paint("M29 108H176L172 121H26Z", R(0))
    a.paint("M176 108L224.2 76L222.2 90L172 121Z", R(1))
    for x in (66, 98, 130):  # recessed vents: lit lower lip, dark cavity, shadow cast by the top edge
        a.body.append(rp(a, box(x, 140, 12, 36, 6), R(0), "none", 0, 0, 2.2, op=0.8))
        a.paint(box(x, 140, 12, 36, 6), R(3))
        a.body.append(rp(a, box(x, 140, 12, 15, 6), INK, "none", 0, op=0.34))
        a.body.append(rp(a, box(x + 7.5, 142, 3, 31, 1.5), R(2), "none", 0, op=0.75))
    for x in (182, 197):
        t = 140 - 0.85 * (x - 176)
        a.body.append(rp(a, slot(x, t), R(0), "none", 0, 1.4, 2.2, op=0.7))
        a.paint(slot(x, t), R(3))
        a.body.append(rp(a, slot(x, t, h=11), INK, "none", 0, op=0.34))
    a.paint("M32 113Q36 111 54 111H112Q70 115 38 121Z", W, 0.8)
    a.body.append(rp(a, "M27 119L53 198", "none", W, 2.2, op=0.4))  # edge reflection, left corner
    a.body.append(rp(a, "M221.5 84L207 168", "none", W, 1.8, op=0.3))  # edge reflection, right corner
    # Right leg + its socket live in a.front (above the global rim light, below the studs).
    f = []
    draw_handle(a, f, front=True)
    draw_pin(a, f)
    a.front = "".join(f)


ICONS = {"shop-basket-super": ("Shop", -2, shop_basket_super)}
