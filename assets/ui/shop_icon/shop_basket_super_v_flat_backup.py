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
# centred over the opening, so the handle leans back. Shift fades from B at y=108 to 0 at y=15.
B = (-7.5, 6.6)


def P(x, y):
    t = min(max((108 - y) / 93, 0), 1)
    return x + B[0] * (1 - t), y + B[1] * (1 - t)


def T(x, y):
    px, py = P(x, y)
    return f"{px:g} {py:g}"


def shop_basket_super(a):
    a.cap = 0.9
    # Handle first, so the rim hides the end of the left leg (it sits behind the border).
    a.part(
        f"M{T(38, 108)}L{T(38, 46)}Q{T(38, 15)} {T(70, 15)}L{T(178, 15)}Q{T(210, 15)} {T(210, 46)}"
        f"L{T(210, 108)}L{T(192, 108)}L{T(192, 48)}Q{T(192, 33)} {T(176, 33)}L{T(72, 33)}"
        f"Q{T(56, 33)} {T(56, 48)}L{T(56, 108)}Z",
        "steel", 4, edge=False, lip=3,
    )
    # Outline as a shifted centre-line stroke: outer edge stays 10.3, inner edge only 7.5.
    cl = (
        f"M{T(45.6, 108)}L{T(45.6, 46.6)}Q{T(45.6, 22.6)} {T(69.6, 22.6)}L{T(178.4, 22.6)}"
        f"Q{T(202.4, 22.6)} {T(202.4, 46.6)}L{T(202.4, 108)}"
    )
    for dy in (0, 1, 2):
        a.edge.append(a.path(cl, "none", 1, INK, 35.8, dy))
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
    # Right leg: lives in a.front, drawn after the global rim light so no red band
    # can cross it. Same flat tones as the leg behind it (no seam), own side contour.
    f = []
    f.append(
        a.path(
            f"M{T(184.5, 56)}L{T(186, 92)}L{T(186, 112)}Q{T(186, 126)} {T(201, 126)}"
            f"Q{T(216, 126)} {T(216, 112)}L{T(216, 92)}L{T(220.3, 56)}Z",
            INK,
        )
    )
    f.append(a.path(f"M{T(192, 52)}L{T(192, 112)}Q{T(192, 120)} {T(201, 120)}Q{T(210, 120)} {T(210, 112)}L{T(210, 52)}Z", "steel"))
    f.append(a.path(f"M{T(201.5, 52)}L{T(203, 80)}L{T(203, 114)}Q{T(210, 114)} {T(210, 112)}L{T(210, 52)}Z", a.tone("steel", 2)))
    # Round pin: dark ring, steel head, small glint.
    px, py = P(200.5, 112)
    f.append(a.path(oval(px, py, 6.6), INK))
    f.append(a.path(oval(px, py, 5), a.tone("steel", 2)))
    f.append(a.path(oval(px - 0.4, py - 0.4, 3.4), a.tone("steel", 0)))
    f.append(a.path(oval(px - 1.2, py - 1.4, 1.2), "#fff", 0.85))
    a.front = "".join(f)


ICONS = {"shop-basket-super": ("Shop", -2, shop_basket_super)}
