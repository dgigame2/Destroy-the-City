"""SHOP icon v2: supermarket hand basket (vented red plastic) with game items.

Accent = ramp `rose` (body + rim). Recolor with --swap rose=blue (or gold, mint...).
"""

from ink import INK, box, oval, star

PITCH = 38


def shop_market_basket(a):
    a.cap = 0.9
    handle = "M50 110Q46 40 128 40Q210 40 206 110H190Q192 57 128 57Q64 57 66 110Z"
    a.part(handle, "snow", 6, edge=True, lip=3)
    # Game items: gear (Scrap tech), lightning bolt (XP), scrap plates.
    a.part(star(80, 92, 27, 8, 0.8), "steel", 4, edge=True, lip=3)
    a.paint(oval(80, 92, 9), a.tone("steel", 2))
    a.paint(oval(80, 92, 5), INK)
    a.part("M142 56L108 98H127L118 122L154 76H134Z", "gold", 4, edge=True, lip=3)
    a.part(box(162, 86, 50, 32, 8), "wood", 4, edge=True, lip=3)
    a.part(box(168, 72, 38, 18, 6), "steel", 3, edge=True, lip=2)
    # Basket body, slightly tapered, colored underside.
    body = "M36 122H220L204 200Q202 212 190 212H66Q54 212 52 200Z"
    a.raised(body, "rose", a.tone("rose", 2), offset=(-5, 10))
    for y0, x0, w, g in [(139, 56, 24, 6), (166, 61, 22, 6)]:
        for i in range(5):
            x = x0 + i * (w + g)
            a.paint(box(x, y0, w, 14, 6), a.tone("rose", 3))
            a.paint(box(x + 2, y0 + 1, w - 4, 4, 2), a.tone("rose", 2), 0.8)
    # Rim band lifts above the body.
    a.raised(box(24, 96, 208, 30, 12), "rose", a.tone("rose", 2), offset=(-4, 7), rim=(a.tone("rose", 0), 4))
    a.paint("M36 103Q38 101 50 101H108Q70 103 42 109Z", "#fff", 0.85)
    a.paint(oval(76, 84, 5, 3.5), "#fff", 0.8)


ICONS = {"shop-market-basket": ("Shop", -3, shop_market_basket)}
