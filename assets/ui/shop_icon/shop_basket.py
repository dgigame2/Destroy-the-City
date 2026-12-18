"""SHOP icon: a shopping basket. 256 units, shallow raised faces, 55% stud relief.

Accent = the "blue" ramp (handle and rim band). Recolor with --swap blue=rose
(or mint, grape...) without touching any path.
"""

from ink import box, oval

PITCH = 38


def shop_basket(a):
    a.cap = 0.9
    # Handle sits behind everything; a closed ring so it carries its own contour.
    handle = "M60 104Q58 20 128 20Q198 20 196 104H176Q178 42 128 42Q78 42 80 104Z"
    a.part(handle, "blue", 6, edge=True, lip=3)
    # Goods peeking over the rim, so it reads as a shop and not a bucket.
    a.orb(97, 85, 25, "rose")
    a.orb(159, 81, 23, "leaf")
    a.orb(128, 74, 21, "gold")
    # Basket body: wide top, tapered rounded base, with a shallow colored underside.
    body = "M34 100H222L192 202Q189 215 175 215H81Q67 215 64 202Z"
    a.raised(body, a.tone("cream", 1), a.tone("wood", 2), offset=(-6, 11))
    # Two flat weave bands (no dark outlines); the stud grid supplies the texture.
    a.line("M50 146Q128 156 206 146", a.tone("cream", 2), 8)
    a.line("M58 182Q128 190 198 182", a.tone("cream", 2), 8)
    a.paint("M40 106H216L211 124H45Z", a.tone("cream", 0), 0.55)
    # Rim band lifts above the body.
    a.raised(box(24, 86, 208, 34, 14), "blue", a.tone("blue", 2), offset=(-4, 7), rim=(a.tone("blue", 0), 4))
    # Glints follow real curves: fruit and rim top.
    a.paint(oval(90, 77, 6.5, 4.8), "#fff", 0.9)
    a.paint(oval(153, 74, 6, 4.2), "#fff", 0.9)
    a.paint(oval(122, 66, 5, 3.6), "#fff", 0.9)
    a.paint("M38 93Q40 90 52 90H108Q70 92 44 99Z", "#fff", 0.85)


ICONS = {"shop-basket": ("Shop", -3, shop_basket)}
