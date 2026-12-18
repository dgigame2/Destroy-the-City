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


E = (8, -7)  # handle thickness, swept toward the back (up-right, along the depth axis)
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


FACE = [("M", 38, 108), ("L", 38, 53), ("Q", 38, 22, 70, 22), ("L", 178, 22), ("Q", 210, 22, 210, 53),
        ("L", 210, 108), ("L", 192, 108), ("L", 192, 55), ("Q", 192, 40, 176, 40), ("L", 72, 40),
        ("Q", 56, 40, 56, 55), ("L", 56, 108)]
CL = [("M", 45.6, 108), ("L", 45.6, 53.6), ("Q", 45.6, 29.6, 69.6, 29.6), ("L", 178.4, 29.6),
      ("Q", 202.4, 29.6, 202.4, 53.6), ("L", 202.4, 108)]
TOP = [("M", 38, 53), ("Q", 38, 22, 70, 22), ("L", 178, 22), ("Q", 210, 22, 210, 53)]
RIGHT = [("M", 210, 53), ("L", 210, 108)]
LEFT_IN = [("M", 56, 108), ("L", 56, 56)]
HILITE = [("M", 42.5, 108), ("L", 42.5, 55), ("Q", 42.5, 26.5, 70, 26.5), ("L", 178, 26.5),
          ("Q", 196.5, 26.5, 196.5, 50), ("L", 196.5, 108)]
SHADE_A = [("M", 52, 108), ("L", 52, 57), ("Q", 52, 35.5, 70, 35.5), ("L", 176, 35.5)]
SHADE_B = [("M", 206.5, 55), ("L", 206.5, 108)]


def draw_handle(a, out, front):
    face = pc(FACE) + "Z"
    clip = "hface-f" if front else "hface"
    a.defs.append(f'<clipPath id="{clip}"><path d="{face}"/></clipPath>')
    g = ""
    if front:  # only the part of the right leg below the arch, drawn over the rim light
        a.defs.append('<clipPath id="hcut"><rect x="170" y="56" width="90" height="120"/></clipPath>')
        a.defs.append('<clipPath id="hcut2"><rect x="170" y="54" width="90" height="120"/></clipPath>')
        g = ' clip-path="url(#hcut)"'
    out.append(f"<g{g}>")
    cl = pc(CL)
    for i in range(3):  # outline: outer 10.3, inner 7.5, around the swept volume
        out.append(rp(a, cl, "none", INK, 35.8, E[0] * i / 2, E[1] * i / 2, cap="butt" if front else "round"))
    if front:  # face layers start 2 units higher so the clip edge leaves no dark line
        out.append('</g><g clip-path="url(#hcut2)">')
    dark = a.tone("steel", 3)
    for i in range(NSW, 0, -1):
        out.append(rp(a, face, dark, dark, 0.6, E[0] * i / NSW, E[1] * i / NSW))
    for cmds, tone, wd in ((TOP, 1, 2.4), (RIGHT, 3, 2.4), (LEFT_IN, 3, 2.4)):
        d = pc(cmds)
        for i in range(1, NSW + 1):
            out.append(rp(a, d, "none", a.tone("steel", tone if tone != 1 else 0), wd, E[0] * i / NSW, E[1] * i / NSW))
    out.append(rp(a, face, "steel"))
    out.append(f'<g clip-path="url(#{clip})">')
    out.append(rp(a, pc(SHADE_A), "none", dark, 4, op=0.5))
    out.append(rp(a, pc(SHADE_B), "none", dark, 4, op=0.55))
    out.append(rp(a, pc(HILITE), "none", "#fff", 3, op=0.5))
    out.append(rp(a, f"M{P(88, 26.5)[0]:g} {P(88, 26.5)[1]:g}H{P(128, 26.5)[0]:g}", "none", "#fff", 2, op=0.75))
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


def ell(cx, cy, rx, ry, rot, fill, stroke="none", w=0, op=1):
    d = f"M{cx - rx:g} {cy:g}a{rx:g} {ry:g} 0 1 0 {2 * rx:g} 0a{rx:g} {ry:g} 0 1 0 {-2 * rx:g} 0Z"
    return (
        f'<path d="{d}" transform="rotate({rot} {cx:g} {cy:g})" fill="{fill}" stroke="{stroke}" '
        f'stroke-width="{w:g}" opacity="{op:g}"/>'
    )


def draw_socket(a, out):
    """Round hinge boss on the right wall, squashed along the wall plane, with a round pin."""
    cx, cy = P(200.5, 112)
    cx, cy = cx + 3, cy + 3
    out.append(ell(cx + 1, cy + 0.5, 19, 14, -40, a.tone("steel", 2), INK, 6))
    out.append(ell(cx, cy - 0.5, 13.5, 9.5, -40, a.tone("steel", 1)))
    out.append(ell(cx - 0.6, cy - 1.4, 10.5, 6.8, -40, a.tone("steel", 0), op=0.55))
    out.append(a.path(oval(cx, cy, 5.2), INK))
    out.append(a.path(oval(cx, cy, 3.8), a.tone("steel", 2)))
    out.append(a.path(oval(cx - 0.3, cy - 0.3, 2.4), a.tone("steel", 0)))
    out.append(a.path(oval(cx - 0.9, cy - 1.0, 0.9), "#fff", 0.9))


def shop_basket_super(a):
    a.cap = 0.9
    # 3D handle: real thickness swept back along the depth axis (E), flat front face, lit top,
    # dark sides, highlights following the curves. Drawn first so the rim hides the left leg.
    draw_handle(a, a.body, front=False)
    # Thick rim, top plane seen from the front-left; dark opening inside.
    a.part("M72 64H212Q226 64 224.2 76L176 108H22Z", "rose", 6, edge=True, lip=3)
    a.paint("M88 69H210L168 100H46Z", a.tone("rose", 3))
    a.paint("M88 69H210L202 80H80Z", a.tone("rose", 2))
    # Right wall (darker) then front wall (narrower at the base).
    a.raised("M176 108L224.2 76L208 170L166 208Z", a.tone("rose", 2), a.tone("rose", 3), offset=(-3, 7))
    a.raised("M22 108H176L164 204Q162 214 150 214H66Q54 214 52 204Z", "rose", a.tone("rose", 2), offset=(-4, 8))
    a.paint("M22 108H176L172 121H26Z", a.tone("rose", 0))
    a.paint("M176 108L224.2 76L222.2 90L172 121Z", a.tone("rose", 1))
    for x in (66, 98, 130):
        a.paint(box(x, 140, 12, 36, 6), a.tone("rose", 3))
        a.paint(box(x, 140, 4, 32, 2), a.tone("rose", 2), 0.8)
    for x in (182, 197):
        a.paint(slot(x, 140 - 0.85 * (x - 176)), a.tone("rose", 3))
    a.paint("M32 113Q36 111 54 111H112Q70 115 38 121Z", "#fff", 0.8)
    # Right leg + its socket live in a.front (above the global rim light, below the studs).
    f = []
    draw_handle(a, f, front=True)
    draw_socket(a, f)
    a.front = "".join(f)


ICONS = {"shop-basket-super": ("Shop", -2, shop_basket_super)}
