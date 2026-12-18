"""Service bot. The gold ramp covers both headphones and the antenna."""
from ink import box, oval, INK

PITCH = 38


def robot(a):
    a.cap = .9
    accent = "gold"
    lit, base, shadow, deep = (a.tone(accent, j) for j in range(4))
    # Antenna
    a.raised(box(121, 42, 14, 46, 6), "#85a3c5", "#547393", offset=(-3, 4))
    a.raised(oval(128, 43, 20), base, deep, offset=(-3, 5))
    a.paint(oval(125, 40, 16), lit)
    a.paint(oval(120, 36, 6, 5), "#fff")
    # Earpieces
    for x in (25, 196):
        a.raised(box(x, 109, 39, 70, 14), base, deep, offset=(-4, 8))
        a.paint(box(x, 109, 39, 34, 14), lit)
        a.paint(box(x, 139, 39, 33, 8), base)
        a.paint(box(x+6, 158, 27, 16, 5), shadow)
    # Ceramic shell
    helmet = box(44, 77, 172, 126, 40)
    a.raised(helmet, "#e9f6ff", "#7898bf", offset=(-7, 12))
    a.paint("M48 178Q57 198 81 198H161Q207 198 216 156V163Q216 203 176 203H84Q58 203 48 178Z", "#bcd4ed")
    a.paint("M49 114Q49 81 83 81H150Q78 84 66 95Z", "#fff")
    # Visor
    a.paint(box(58, 97, 144, 90, 32), "#8caac9")
    screen = box(58, 102, 144, 85, 32)
    a.paint(screen, INK)
    a.paint("M63 156V132Q63 107 91 107H168Q193 107 197 128Q102 123 63 156Z", "#182457")
    for x in (95, 165):
        a.paint(box(x-10, 120, 20, 38, 10), "#40e7ff")
        a.paint(box(x-7, 123, 14, 18, 7), "#a5fcff")
        a.paint(oval(x-2, 129, 4), "#fff")
    a.line("M116 156Q130 171 144 156", "#5cefff", 7)
    # Keep glass clear. This mask follows the tilted visor in final canvas coordinates.
    a.keep_clear.append("M88.38 107.48L165.32 98.03Q196.10 94.26 199.88 125.03L202.36 145.23Q206.14 176.01 175.36 179.79L98.42 189.23Q67.64 193.01 63.86 162.23L61.38 142.04Q57.61 111.26 88.38 107.48Z")


ICONS = {"robot": ("Machines", -7, robot)}
