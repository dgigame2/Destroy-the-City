"""SHOP icon v3: open supermarket basket, 3/4 top view, bar handle, vertical vents.

Accent = ramp `rose` (body). Handle = ramp `steel`. Recolor: --swap rose=gold.
"""

from ink import box

PITCH = 38


def shop_basket_open(a):
    a.cap = 0.9
    # Handle bar standing up behind the basket.
    a.part("M62 104L88 44Q92 30 106 30H184Q198 30 194 44L178 104H162L176 48H104L78 104Z", "steel", 5, edge=True, lip=3)
    # Rim ring seen from above, with a deep opening.
    a.part("M62 84H194L230 130H26Z", "rose", 6, edge=True, lip=3)
    a.paint("M74 94H182L210 124H46Z", a.tone("rose", 3))
    a.paint("M74 94H182L188 102H68Z", a.tone("rose", 2))
    a.paint("M68 102H188L194 109H62Z", "#7e0f35", 0.55)
    # Front wall, tapered, with a colored underside.
    body = "M26 130H230L198 206Q196 216 182 216H74Q60 216 58 206Z"
    a.raised(body, "rose", a.tone("rose", 2), offset=(-4, 9))
    a.paint("M26 130H230L226 142H30Z", a.tone("rose", 0))
    for x in (76, 102, 128, 154, 180):
        a.paint(box(x - 6, 156, 12, 36, 6), a.tone("rose", 3))
        a.paint(box(x - 6, 156, 4, 32, 2), a.tone("rose", 2), 0.8)
    a.paint("M38 136Q42 134 60 134H120Q78 138 44 144Z", "#fff", 0.8)


ICONS = {"shop-basket-open": ("Shop", -2, shop_basket_open)}
