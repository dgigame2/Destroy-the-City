# Casas da cidade: Cottage (vermelha), Bungalow (laranja, varanda), CornerStore (telhado reto), House (azul,
# dois andares) e BigHouse (verde, garagem). Um GLB por modelo, uma mesh por papel de cor.
# Rodar: blender --background --factory-startup --python assets/blender/build_houses.py -- <pasta de saída> [export] [nomes]
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import kit as k
from kit import box, loft, shape, tube
from mathutils import Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
k.setup({
    "HouseWall": (246, 236, 226), "HouseTrim": (238, 206, 170), "ToyRed": (222, 50, 56), "RoofOrange": (238, 128, 28),
    "RoofTeal": (24, 166, 156), "TowerBlue": (78, 114, 204), "FenceWood": (170, 90, 50), "ToyLeg": (206, 112, 52),
    "TruckCab": (40, 156, 240), "Leaves": (104, 204, 52), "PlaneFlap": (190, 190, 202), "PlaneBody": (244, 242, 240),
    "Light": (255, 236, 180), "ToyDark": (84, 88, 100), "Steel": (176, 178, 194), "Glass": (150, 214, 250),
    "RoofBrown": (150, 74, 46), "RoofNavy": (70, 82, 148), "RoofClay": (198, 84, 56), "ToyBlueDark": (0, 78, 200),
    "Metal": (120, 126, 142), "FlowerPink": (236, 84, 150), "PinkLight": (250, 196, 218), "WallWhite": (250, 248, 240),
    "ToyYellow": (250, 180, 30), "ToyBlue": (0, 104, 250), "TruckGreen": (40, 164, 48), "TruckLime": (140, 216, 70),
    "ToyPurple": (160, 56, 210), "TowerNavy": (36, 62, 140), "Plank": (230, 186, 104),
    "Pot": (210, 112, 66), "ContainerYellow": (255, 210, 20), "PaleBlue": (168, 210, 248), "ToyMetal": (124, 132, 170),
    "Lavender": (196, 198, 244), "ToyCoral": (246, 92, 58), "IceBlue": (200, 232, 252), "ToyCyan": (84, 222, 250), "GlassBlue": (40, 160, 240), "PaleSteel": (160, 176, 214), "RoofBlue": (30, 108, 214), "SkyPane": (150, 214, 250),
})
lamp = k.mats["Light"].node_tree.nodes["Principled BSDF"]
lamp.inputs["Emission Color"].default_value = (1, .8, .45, 1)
lamp.inputs["Emission Strength"].default_value = 1.4


# ---------- peças comuns ----------
def prism(role, poly, v0, v1, axis="y", **kw):
    if axis == "y":
        loft(role, [[(u, v, z) for u, z in poly] for v in (v0, v1)], **kw)
    else:
        loft(role, [[(v, u, z) for u, z in poly] for v in (v0, v1)], **kw)


# telha: faixa da rampa a->b (u, z), de t0 a t1, levantada `lift`, espessura `thick`
def slope(role, a, b, t0, t1, lift, thick, v0, v1, axis="y", bevel=.07):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    n = Vector((-d.y, d.x))
    if n.y < 0:
        n = -n
    L = (b - a).length
    p = [a + d * L * t0 + n * lift, a + d * L * t1 + n * lift, a + d * L * t1 + n * (lift - thick), a + d * L * t0 + n * (lift - thick)]
    prism(role, [(q.x, q.y) for q in p], v0, v1, axis, bevel=bevel, seg=2)


# telhado de duas águas: cumeeira em u = cu, altura zr; beiral a `half` do meio, altura ze
def roof(role, cu, half, zr, ze, v0, v1, axis="y", layers=((0, 1, 0, .72), (0, .55, .3, .5)), split=None, cap=(.8, .5)):
    for m in (1, -1):
        a, b = (cu + m * .1, zr), (cu + m * half, ze)
        for t0, t1, lift, thick in layers:
            spans = [(v0, v1)] if split is None else [(v0, split - .025), (split + .025, v1)]
            for s0, s1 in spans:
                inset = .08 if lift > 0 else 0
                slope(role, a, b, t0, t1, lift, thick, s0 + inset, s1 - inset, axis)
    prism(role, [(cu - .8, zr - 1.0), (cu + .8, zr - 1.0), (cu, zr + .05)], v0 - .28, v1 + .13, axis, bevel=0)
    top = zr + max(l[2] for l in layers)
    w, h = cap
    prism(role, [(cu - w, zr - .45), (cu + w, zr - .45), (cu + w, top + h * .5), (cu + w * .75, top + h), (cu - w * .75, top + h), (cu - w, top + h * .5)], v0 - .3, v1 + .15, axis, bevel=.08, seg=2)


def face(kind, plane, c=0.0):
    if kind == "front":
        return lambda s, o, z: (c + s, plane - o, z)
    if kind == "back":
        return lambda s, o, z: (c - s, plane + o, z)
    if kind == "left":
        return lambda s, o, z: (plane - o, c - s, z)
    return lambda s, o, z: (plane + o, c + s, z)


def fpoly(role, f, poly, o0, o1, bevel=.04, **kw):
    loft(role, [[f(s, o, z) for s, z in poly] for o in (o0, o1)], bevel=bevel, **kw)


def rect(s, z0, w, h):
    return [(s - w / 2, z0), (s + w / 2, z0), (s + w / 2, z0 + h), (s - w / 2, z0 + h)]


def frect(role, f, s, z0, w, h, o0, o1, bevel=.04):
    fpoly(role, f, rect(s, z0, w, h), o0, o1, bevel)


def rr_pts(s, z0, w, h, r, n=3):
    r = min(r, w / 2 - .01, h / 2 - .01)
    pts = []
    for sx, sz, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((s + sx * (w / 2 - r) + r * math.cos(a), z0 + h / 2 + sz * (h / 2 - r) + r * math.sin(a)))
    return pts


def arch_pts(s, z0, w, h, n=8):
    r = w / 2
    spring = z0 + h - r
    pts = [(s + r, z0)]
    for i in range(n + 1):
        a = math.pi * i / n
        pts.append((s + r * math.cos(a), spring + r * math.sin(a)))
    pts.append((s - r, z0))
    return pts


# moldura vazada: contorno de fora e de dentro com o mesmo número de pontos
def ring(role, f, outer, inner, o0, o1, bevel=.03):
    n = len(outer)
    v = [f(s, o0, z) for s, z in outer] + [f(s, o1, z) for s, z in outer] + [f(s, o0, z) for s, z in inner] + [f(s, o1, z) for s, z in inner]
    fc = []
    for i in range(n):
        j = (i + 1) % n
        fc += [(n + i, n + j, 3 * n + j, 3 * n + i), (i, 2 * n + i, 2 * n + j, j), (i, j, n + j, n + i), (2 * n + i, 3 * n + i, 3 * n + j, 2 * n + j)]
    k.obj(role, v, fc, bevel=bevel)


# kind: "arch" (arco), "sq" (reto, poucos triângulos) ou "rr" (cantos redondos)
def shape_pts(kind, s, z0, w, h, r):
    if kind == "sq":
        return rect(s, z0, w, h)
    return arch_pts(s, z0, w, h) if kind == "arch" else rr_pts(s, z0, w, h, r)


def window(f, s, zc, w, h, frame, mull="PlaneBody", kind="rr", fr=.24, r=.3, cross=True, rows=1, cols=1,
           sill=None, planter=None, flowers=False, shine=False, glass="TruckCab"):
    z0 = zc - h / 2
    ring(frame, f, shape_pts(kind, s, z0, w, h, r), shape_pts(kind, s, z0 + fr, w - 2 * fr, h - 2 * fr, max(r - fr, .06)), -.02, .22)
    fpoly(glass, f, shape_pts(kind, s, z0 + fr - .02, w - 2 * fr + .04, h - 2 * fr + .04, max(r - fr, .06)), -.04, .07, bevel=0)
    iw, ih = w - 2 * fr, h - 2 * fr
    if cross:
        cols, rows = 2, 2
    for i in range(1, cols):
        frect(mull, f, s - iw / 2 + iw * i / cols, z0 + fr, .13, ih if kind != "arch" else ih, 0, .14, bevel=.02)
    for i in range(1, rows):
        frect(mull, f, s, z0 + fr + ih * i / rows - .065, iw, .13, 0, .14, bevel=.02)
    if shine:
        for x0, wd in ((-.3, .22), (-.1, .08), (.18, .26)):
            a, q = s + x0 * iw, ih * .3
            fpoly("Glass", f, [(a - q, z0 + fr + .12), (a - q + wd, z0 + fr + .12), (a + q + wd, z0 + h - fr - .12), (a + q, z0 + h - fr - .12)], .07, .09, bevel=0)
    if sill:
        frect(sill, f, s, z0 - .2, w + .45, .3, -.02, .4, bevel=.05)
    if planter:
        frect(planter, f, s, z0 - .62, w + .3, .66, .02, .62, bevel=.06)
        n = max(2, round(w / .62))
        for i in range(n):
            bs = s - (w - .2) / 2 + (w - .2) * (i + .5) / n
            frect("Leaves", f, bs, z0 + .0, (w - .1) / n + .08, .42 + (.08 if i % 2 else 0), .1, .52, bevel=.12)
            if flowers and i % 2 == 0:
                frect("PlaneBody", f, bs + .1, z0 + .3, .2, .2, .48, .58, bevel=.04)


# janela simples (fundos e lados): moldura e vidro retos, poucos triângulos
def plain_window(f, s, zc, w, h, frame, glass="TruckCab"):
    frect(frame, f, s, zc - h / 2, w, h, -.02, .14, bevel=.04)
    frect(glass, f, s, zc - h / 2 + .18, w - .36, h - .36, .1, .17, bevel=0)


def door(f, s, z0, w, h, frame, wood="ToyLeg", line="FenceWood", kind="arch", fw=.32, planks=True, panels=False, knob="Steel", plate=False):
    ring(frame, f, shape_pts(kind, s, z0, w + 2 * fw, h + fw, .25), shape_pts(kind, s, z0, w, h, .15), -.02, .3)
    fpoly(wood, f, shape_pts(kind, s, z0, w + .04, h + .02, .15), -.04, .14, bevel=.02)
    if planks:
        for i in (-1, 1):
            frect(line, f, s + i * w / 6, z0 + .1, .07, h - (w / 2 if kind == "arch" else .2) - .05, .1, .17, bevel=0)
    if panels:
        for zz, hh in ((z0 + .35, h * .35), (z0 + h * .5, h * .22)):
            frect(line, f, s, zz, w * .62, hh, .1, .18, bevel=.03)
    if plate:
        frect(knob, f, s + w * .3, z0 + h * .42, .2, .38, .1, .26, bevel=.04)
    else:
        frect(knob, f, s + w * .3, z0 + h * .42, .26, .26, .1, .3, bevel=.1)


def lamp_box(f, s, zc, w=.62, h=.95):
    frect("ToyDark", f, s, zc - h / 2, w, h, -.02, .3, bevel=.08)
    frect("Light", f, s, zc - h / 2 + .14, w - .24, h - .28, .1, .36, bevel=.06)


def tuft(x, y, s=1.0, flip=1):
    for dx, dy, h, w, tx, ty in ((0, .2, 1.25, .58, 0, .05), (-.38, -.15, .9, .5, -.12, -.1), (.32, -.4, .78, .46, .06, -.12), (.25, .5, .8, .44, .05, .12)):
        rings = []
        for z, q, fz in ((0, .34, 0), (h * .82, .5, 1), (h, .36, 1)):
            rings.append([(x + flip * s * (dx + tx * fz + a * q * w), y + s * (dy + ty * fz + b * q * w), z * s) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        loft("Leaves", rings, bevel=.05)


def chimney_cap(role, x, y, z, w, h, hole=True):
    if hole:
        t = .3
        box(role, x, y - w / 2 + t / 2, z, w, t, h, bevel=.06)
        box(role, x, y + w / 2 - t / 2, z, w, t, h, bevel=.06)
        for m in (1, -1):
            box(role, x + m * (w / 2 - t / 2), y, z, t, w - 2 * t + .02, h, bevel=.06)
        box("ToyDark", x, y, z + h * .35, w - 2 * t + .04, w - 2 * t + .04, .1, bevel=0)
    else:
        box(role, x, y, z, w, w * .85, h, bevel=.12, seg=2)


def ball(role, x, y, z, r, n=10):
    rings = []
    for i in range(1, n):
        a = math.pi * i / n - math.pi / 2
        rings.append([(x + r * math.cos(a) * math.cos(2 * math.pi * j / 12), y + r * math.cos(a) * math.sin(2 * math.pi * j / 12), z + r * math.sin(a)) for j in range(12)])
    loft(role, rings, bevel=0, smooth=True)


def gable_body(role, hw, y0, y1, z0, ze, za, cx=0.0):
    prism(role, [(cx - hw, z0), (cx + hw, z0), (cx + hw, ze), (cx, za), (cx - hw, ze)], y0, y1, "y", bevel=.08)


def quoins(x, y, mx, my, z0, n, step=1.0):
    for i in range(n):
        w = 1.0 if i % 2 == 0 else .72
        box("HouseTrim", x - mx * (w / 2 - .12), y - my * (w / 2 - .12), z0 + i * step, w, w, step - .14, bevel=.07)


def steps(x, y_front, widths, depth=.5, rise=.45, role="HouseTrim", y_wall=None):
    for i, w in enumerate(widths):
        y0 = y_front + i * depth
        box(role, x, (y0 + y_wall) / 2, i * rise, w, y_wall - y0, rise, bevel=.06)


built = {}


# ---------- 1. Cottage (vermelha) ----------
def cottage():
    k.begin()
    YF, YB, HW = -3.9, 4.3, 4.6
    box("ToyRed", 0, (YF + YB) / 2, 0, 2 * HW + .5, YB - YF + .5, .95, bevel=.1, seg=2)
    gable_body("HouseWall", HW, YF, YB, .9, 6.4, 9.6)
    roof("ToyRed", 0, 6.15, 10.25, 5.5, -5.0, 5.0, split=0, cap=(.85, .55))
    for mx in (1, -1):
        quoins(mx * HW, YF, mx, -1, 1.0, 5)
        quoins(mx * HW, YB, mx, 1, 1.0, 5)
    fr = face("front", YF)
    door(fr, 0, .95, 2.0, 3.3, "HouseTrim", fw=.42)
    # alpendre da porta
    for m in (1, -1):
        slope("ToyRed", (0 + m * .05, 6.15), (m * 1.95, 4.85), 0, 1, 0, .45, -4.95, YF, bevel=.06)
        box("HouseTrim", m * 1.45, YF - .35, 4.35, .6, .7, .5, bevel=.06)
    prism("HouseWall", [(-1.6, 4.85), (1.6, 4.85), (0, 5.95)], -4.75, YF, bevel=.02)
    box("ToyDark", 0, YF - .45, 5.25, .5, .45, .18, bevel=.04)
    box("Light", 0, YF - .45, 4.72, .38, .36, .52, bevel=.06)
    box("ToyDark", 0, YF - .45, 4.6, .48, .44, .14, bevel=.03)
    steps(0, -5.0, (3.4, 2.9), depth=.55, rise=.47, y_wall=YF)
    for s in (-2.95, 2.95):
        window(fr, s, 3.35, 1.75, 2.0, "ToyRed", mull="FenceWood", planter="HouseTrim", flowers=True)
    window(fr, 0, 7.45, 1.45, 1.75, "HouseTrim", mull="FenceWood", kind="arch", fr=.22, sill="HouseTrim")
    for kind, plane in (("left", -HW), ("right", HW)):
        window(face(kind, plane, .2), 0, 3.35, 1.6, 1.9, "ToyRed", mull="FenceWood", planter="HouseTrim")
    window(face("back", YB), 0, 3.35, 1.6, 1.9, "ToyRed", mull="FenceWood")
    # chaminé e fumaça
    box("HouseWall", 2.9, 2.6, 7.4, 1.3, 1.3, 4.0, bevel=.06)
    chimney_cap("ToyRed", 2.9, 2.6, 11.35, 1.75, .7)
    for x, z, r in ((3.15, 12.75, .38), (3.6, 13.35, .5), (4.35, 14.05, .68)):
        ball("PlaneBody", x, 2.6, z, r)
    tuft(-5.35, -3.0, 1.15)
    tuft(5.2, -2.4, 1.05, -1)
    return k.finish("Cottage")


# ---------- 2. Bungalow (laranja, varanda) ----------
def bungalow():
    k.begin()
    YF, YB, HW = -3.4, 4.8, 5.2
    box("ToyRed", 0, (YF + YB) / 2, 0, 2 * HW + .5, YB - YF + .5, .95, bevel=.12, seg=2)
    gable_body("HouseWall", HW, YF, YB, .9, 6.0, 9.6)
    roof("RoofOrange", 0, 6.4, 10.4, 5.15, -4.3, 5.6, layers=((0, 1, 0, .7), (0, .67, .28, .5), (0, .34, .56, .5)), cap=(1.0, .55))
    fr = face("front", YF)
    window(fr, 0, 8.45, 1.45, 1.55, "ToyRed", kind="arch", fr=.24, sill="ToyRed")
    # varanda: deck, degraus, postes, guarda-corpo, telhadinho com treliça
    box("FenceWood", 0, -4.65, 0, 5.8, 2.5, 1.0, bevel=.08)
    box("ToyLeg", 0, -4.65, .96, 5.5, 2.3, .08, bevel=0)
    box("HouseTrim", 0, -6.25, 0, 2.7, .7, .48, bevel=.06)
    box("HouseTrim", 0, -6.05, .48, 2.4, .3, .5, bevel=.05)
    for m in (1, -1):
        box("ToyLeg", m * 2.45, -5.45, 1.0, .9, .9, 1.4, bevel=.07)
        box("ToyLeg", m * 2.45, -5.45, 2.4, .58, .58, 2.6, bevel=.05)
        box("ToyLeg", m * 2.45, -5.45, 4.95, .8, .8, .3, bevel=.05)
        box("ToyLeg", m * 1.75, -5.45, 2.05, .5, .34, .3, bevel=.04)
        for x in (1.62, 1.86):
            box("ToyLeg", m * x, -5.45, 1.0, .16, .2, 1.05, bevel=0)
        box("ToyLeg", m * 2.45, -4.45, 2.05, .34, 1.7, .3, bevel=.04)
        for y in (-4.85, -4.3, -3.8):
            box("ToyLeg", m * 2.45, y, 1.0, .2, .16, 1.05, bevel=0)
        slope("RoofOrange", (m * .06, 7.6), (m * 3.4, 5.85), 0, 1, 0, .6, -6.15, YF, bevel=.08)
        tr = Vector((m * 1.8, 5.8))
        top = Vector((m * .25, 6.6))
        n = Vector((-(top - tr).y, (top - tr).x)).normalized() * .14
        prism("ToyLeg", [(q.x, q.y) for q in (tr + n, top + n, top - n, tr - n)], -5.75, -5.35, bevel=.02)
    box("ToyLeg", 0, -5.45, 5.25, 5.7, .5, .45, bevel=.05)
    box("ToyLeg", 0, -5.55, 5.7, .32, .3, 1.2, bevel=.03)
    prism("HouseWall", [(-2.4, 5.7), (2.4, 5.7), (0, 6.95)], -5.35, YF, bevel=.02)
    door(fr, 0, 1.0, 1.9, 3.2, "ToyRed", plate=True)
    for s in (-3.9, 3.9):
        window(fr, s, 3.65, 1.7, 1.9, "ToyRed", planter="FenceWood")
    for kind, plane in (("left", -HW), ("right", HW)):
        window(face(kind, plane, .6), 0, 3.65, 1.6, 1.9, "ToyRed", planter="FenceWood")
    window(face("back", YB), 0, 3.65, 1.6, 1.9, "ToyRed")
    # chaminé na água da direita
    box("ToyRed", 3.6, 1.4, 6.6, 2.1, 2.1, 1.7, bevel=.1)
    box("HouseWall", 3.6, 1.4, 8.3, 1.45, 1.45, 2.05, bevel=.06)
    chimney_cap("ToyRed", 3.6, 1.4, 10.35, 1.95, .72)
    tuft(-5.85, -2.6, 1.05)
    tuft(5.75, -2.3, 1.0, -1)
    return k.finish("Bungalow")


# ---------- 3. CornerStore (telhado reto) ----------
def corner_store():
    k.begin()
    YF, YB, HW, ZT = -4.0, 5.0, 5.6, 7.4
    box("ToyRed", 0, (YF + YB) / 2, 0, 2 * HW + .5, YB - YF + .5, 1.0, bevel=.12, seg=2)
    box("HouseWall", 0, (YF + YB) / 2, .95, 2 * HW, YB - YF, ZT - .95, bevel=.12, seg=2)
    box("ToyRed", 0, YF - .05, ZT - .2, 2 * HW + 1.0, .95, 1.4, bevel=.12, seg=2)
    box("ToyRed", 0, YB + .05, ZT - .2, 2 * HW + 1.0, .95, 1.4, bevel=.12, seg=2)
    for m in (1, -1):
        box("ToyRed", m * (HW + .05), (YF + YB) / 2, ZT - .2, .95, YB - YF - .85, 1.4, bevel=.12, seg=2)
    box("HouseTrim", 0, (YF + YB) / 2, ZT - .2, 2 * HW - .85, YB - YF - .85, .75, bevel=.02)
    box("PlaneFlap", 2.3, 2.9, ZT + .55, 2.6, 1.7, 1.45, bevel=.16, seg=2)
    for z in (.35, .7, 1.05):
        box("ToyDark", 2.3, 2.9 - .86, ZT + .55 + z, 1.4, .1, .16, bevel=.04)
    fr = face("front", YF)
    window(fr, 0, 5.85, 5.0, 1.05, "ToyRed", cross=False, cols=3, mull="ToyRed", fr=.2, r=.45, shine=True)
    for s in (-3.85, 3.85):
        window(fr, s, 2.95, 2.75, 2.05, "ToyRed", cross=False, fr=.22, r=.32, shine=True)
        lamp_box(fr, s * 1.08, 5.75)
    # entrada: colunas, marquise, porta, degraus
    for m in (1, -1):
        box("HouseWall", m * 1.55, YF - .3, 1.0, .7, .7, 3.4, bevel=.06)
    box("ToyRed", 0, YF - .6, 4.35, 4.3, 1.3, .7, bevel=.14, seg=2)
    door(fr, 0, 1.0, 1.55, 3.05, "ToyRed", kind="rr", fw=.2, planks=False, plate=True)
    box("PlaneFlap", 0, YF - .8, 0, 4.0, 1.6, .5, bevel=.06)
    box("PlaneFlap", 0, YF - .5, .5, 3.4, 1.0, .5, bevel=.06)
    window(face("left", -HW, .3), 0, 3.6, 1.9, 2.6, "ToyRed", cross=False, fr=.22, shine=True)
    window(face("right", HW, .3), 0, 3.6, 1.9, 2.6, "ToyRed", cross=False, fr=.22, shine=True)
    window(face("back", YB), 0, 3.6, 2.6, 1.9, "ToyRed", cross=False, fr=.22)
    tuft(-4.9, -4.75, 1.0)
    tuft(4.95, -4.75, 1.0, -1)
    return k.finish("CornerStore")


# ---------- 4. House (azul, dois andares, sacada) ----------
def house():
    k.begin()
    YF, YB, HW = -3.9, 4.5, 4.9
    box("TowerBlue", 0, (YF + YB) / 2, 0, 2 * HW + .45, YB - YF + .45, .85, bevel=.1, seg=2)
    gable_body("HouseWall", HW, YF, YB, .8, 8.9, 12.4)
    box("TowerBlue", 0, (YF + YB) / 2, 4.95, 2 * HW + .5, YB - YF + .5, .7, bevel=.1, seg=2)
    roof("TowerBlue", 0, 6.0, 13.2, 8.2, -4.55, 5.2, split=.3, cap=(.95, .5))
    fr = face("front", YF)
    door(fr, 0, .85, 1.9, 3.05, "TowerBlue", fw=.38, planks=False, panels=True)
    steps(0, -4.95, (3.4, 2.8), depth=.5, rise=.42, y_wall=YF)
    for s in (-3.0, 3.0):
        window(fr, s, 2.8, 1.6, 1.75, "TowerBlue", mull="TowerBlue", kind="arch", fr=.2, sill="TowerBlue")
    window(fr, 0, 7.55, 2.2, 2.75, "TowerBlue", mull="TowerBlue", kind="arch", fr=.22)
    # sacada
    box("ToyLeg", 0, YF - .62, 5.7, 5.3, 1.3, .65, bevel=.08)
    for m in (1, -1):
        box("ToyLeg", m * 2.1, YF - .7, 6.35, 1.1, 1.1, 1.05, bevel=.07)
        for i in range(3):
            box("Leaves", m * 2.1 + (i - 1) * .3, YF - .7 + (.15 if i == 1 else -.1), 7.25, .52, .52, .55 + (.15 if i == 1 else 0), bevel=.12)
    box("ToyLeg", 0, YF - 1.08, 7.05, 3.1, .34, .32, bevel=.04)
    for x in (-.8, 0, .8):
        box("ToyLeg", x, YF - 1.08, 6.35, .3, .3, .72, bevel=.03)
    for kind, plane in (("left", -HW), ("right", HW)):
        f = face(kind, plane, .3)
        window(f, 0, 2.8, 1.5, 1.7, "TowerBlue", mull="TowerBlue", kind="arch", fr=.2, sill="TowerBlue")
        window(f, 0, 7.2, 1.5, 1.7, "TowerBlue", mull="TowerBlue", kind="arch", fr=.2, sill="TowerBlue")
    fb = face("back", YB)
    for s in (-2.2, 2.2):
        window(fb, s, 2.8, 1.5, 1.7, "TowerBlue", mull="TowerBlue", kind="arch", fr=.2, sill="TowerBlue")
    box("HouseWall", 3.1, 2.6, 10.0, 1.3, 1.3, 4.0, bevel=.06)
    chimney_cap("TowerBlue", 3.1, 2.6, 14.0, 1.95, .7, hole=False)
    tuft(-5.35, -3.3, 1.1)
    tuft(5.4, -3.1, 1.05, -1)
    return k.finish("House")


# ---------- 5. BigHouse (verde, garagem) ----------
def big_house():
    k.begin()
    YF, YB = -3.2, 4.8
    MX0, MX1, GX1, GF = -8.2, .2, 8.4, -2.6
    box("ToyRed", (MX0 + MX1) / 2, (YF + YB) / 2, 0, MX1 - MX0 + .5, YB - YF + .5, .95, bevel=.1, seg=2)
    box("ToyRed", (MX1 + GX1) / 2 + .12, (GF + YB) / 2, 0, GX1 - MX1 + .25, YB - GF + .5, .95, bevel=.1, seg=2)
    box("ToyRed", -2.3, -4.4, 0, 4.6, 2.4, .95, bevel=.1, seg=2)
    # bloco principal: empena nos lados, cumeeira ao longo de x
    prism("HouseWall", [(YF, .9), (YB, .9), (YB, 8.1), (.8, 11.4), (YF, 8.1)], MX0, MX1, "x", bevel=.08)
    roof("RoofTeal", .8, 5.1, 12.4, 7.7, MX0 - .55, MX1 + .4, axis="x", layers=((0, 1, 0, .78), (0, .67, .26, .5), (0, .34, .52, .5)), cap=(.6, .4))
    # garagem
    prism("HouseWall", [(GF, .9), (YB, .9), (YB, 6.6), (1.1, 9.3), (GF, 6.6)], MX1, GX1, "x", bevel=.08)
    roof("RoofTeal", 1.1, 4.7, 10.2, 6.0, MX1 - .2, GX1 + .5, axis="x", layers=((0, 1, 0, .72), (0, .5, .26, .5)), cap=(.55, .4))
    fr = face("front", GF)
    gx = (MX1 + GX1) / 2
    ring("ToyRed", fr, rr_pts(gx, .95, 4.6, 4.0, .5), rr_pts(gx, .95, 3.8, 3.6, .2), -.02, .3, bevel=.05)
    fpoly("PlaneFlap", fr, rr_pts(gx, .95, 3.84, 3.62, .2), -.04, .12, bevel=.02)
    for i in range(1, 4):
        frect("Steel", fr, gx, .95 + 3.6 * i / 4 - .04, 3.7, .08, .1, .16, bevel=0)
    frect("FenceWood", fr, gx, 5.15, 1.4, .62, -.02, .26, bevel=.1)
    frect("Light", fr, gx, 5.27, 1.1, .38, .1, .32, bevel=.08)
    window(face("right", GX1, 1.1), 0, 3.4, 1.4, 1.9, "HouseTrim", mull="HouseTrim", fr=.2, sill="HouseTrim")
    # frente do bloco principal
    fm = face("front", YF)
    for zc in (3.0, 6.55):
        window(fm, -6.2, zc, 1.85, 1.95, "HouseTrim", mull="HouseTrim", fr=.24, sill="HouseTrim")
    window(fm, -2.3, 6.9, 1.4, 1.3, "HouseTrim", mull="HouseTrim", fr=.2, cross=False, cols=2, sill="HouseTrim")
    for zc in (3.0, 6.55):
        window(face("left", MX0, .8), 0, zc, 1.7, 1.9, "HouseTrim", mull="HouseTrim", fr=.22, sill="HouseTrim")
    for s in (-5.8, -2.0):
        window(face("back", YB), s, 3.0, 1.7, 1.9, "HouseTrim", mull="HouseTrim", fr=.22, sill="HouseTrim")
    # varanda da porta
    door(fm, -2.3, .95, 1.8, 3.15, "ToyLeg", wood="FenceWood", line="ToyLeg", planks=False, panels=True, plate=True, fw=.3)
    for m in (1, -1):
        box("ToyLeg", -2.3 + m * 1.6, -4.85, .95, 1.0, 1.0, .75, bevel=.07)
        box("ToyLeg", -2.3 + m * 1.6, -4.85, 1.7, .72, .72, 3.35, bevel=.05)
        box("ToyLeg", -2.3 + m * 1.6, -4.85, 5.05, .9, .9, .32, bevel=.05)
        slope("RoofTeal", (-2.3 + m * .05, 7.15), (-2.3 + m * 2.65, 5.3), 0, 1, 0, .62, -5.75, YF, bevel=.08)
    prism("HouseWall", [(-4.25, 5.35), (-.35, 5.35), (-2.3, 6.75)], -5.2, YF, bevel=.02)
    prism("RoofTeal", [(-2.75, 6.6), (-1.85, 6.6), (-1.95, 7.45), (-2.65, 7.45)], -5.95, YF, bevel=.06)
    box("HouseTrim", -2.3, -4.85, 5.37, 3.95, .55, .3, bevel=.04)
    box("HouseTrim", -2.3, -5.65, 0, 2.3, .8, .47, bevel=.06)
    box("HouseTrim", -2.3, -5.55, .47, 2.0, .6, .48, bevel=.06)
    # chaminé
    box("HouseWall", -6.9, 1.6, 10.2, 1.4, 1.4, 4.2, bevel=.06)
    chimney_cap("RoofTeal", -6.9, 1.6, 14.4, 2.0, .65, hole=False)
    tuft(-8.6, -3.0, 1.05)
    tuft(8.7, -2.4, 1.0, -1)
    return k.finish("BigHouse")


# ---------- 6. Townhouse (três sobrados: branco, vermelho, branco) ----------
def townhouse():
    k.begin()
    UW, YF, YB, Z0, ZT = 5.6, -4.2, 4.6, .45, 8.9
    # chão: base cinza, calçada de placas na frente, vasos nas pontas
    box("Steel", 0, -.5, 0, 19.2, 11.0, .3, bevel=.12, seg=2)
    box("PlaneFlap", 0, .3, .3, 18.9, 9.2, .15, bevel=.05)
    for cx in (-7.56, -3.78, 0, 3.78, 7.56):
        box("PlaneFlap", cx, -5.25, .3, 3.72, 1.4, .15, bevel=.05)
    for i, role in enumerate(("HouseWall", "ToyRed", "HouseWall")):
        x = (i - 1) * UW
        yf = YF - (.25 if i == 1 else 0)
        box(role, x, (yf + YB) / 2, Z0, UW, YB - yf, ZT - Z0, bevel=.1, seg=2)
        # faixas vermelhas (embaixo e entre os andares)
        for zb, hb in ((Z0, .55), (4.55, .45)):
            if i == 1:
                box("ToyRed", 0, (yf - .12 + YB + .06) / 2, zb, UW - .02, YB + .06 - (yf - .12), hb, bevel=.04)
            else:
                box("ToyRed", x + (i - 1) * .025, (yf + YB) / 2, zb, UW + .05, YB - yf + .12, hb, bevel=.04)
        fr = face("front", yf)
        window(fr, x, 6.75, 3.7, 1.35, "RoofNavy", kind="sq", cross=False, fr=.22, shine=True)
        window(fr, x - 1.45, 2.75, 1.5, 1.55, "RoofNavy", kind="sq", cross=False, fr=.2, shine=True)
        door(fr, x + 1.1, Z0 + .05, 1.4, 2.95, "RoofNavy", wood="TowerBlue", kind="sq", fw=.22, planks=False, plate=True)
        lamp_box(fr, x + 1.1, 4.1, w=1.15, h=.45)
        fb = face("back", YB)
        plain_window(fb, -x, 6.75, 3.0, 1.35, "RoofNavy")
        plain_window(fb, -x, 2.75, 2.0, 1.55, "RoofNavy")
        # laje do telhado, separada da vizinha por um vão
        x0 = x - UW / 2 + (.04 if i > 0 else -.3)
        x1 = x + UW / 2 - (.04 if i < 2 else -.3)
        box("RoofBrown", (x0 + x1) / 2, (yf - .5 + YB + .35) / 2, ZT, x1 - x0, YB + .35 - (yf - .5), 1.0, top=.97, bevel=.2, seg=2)
    for kind, plane in (("left", -1.5 * UW), ("right", 1.5 * UW)):
        plain_window(face(kind, plane, .2), 0, 6.75, 2.4, 1.35, "RoofNavy")
    # chaminé
    box("HouseWall", -6.75, -2.0, ZT + .9, 1.15, 1.15, 1.45, bevel=.06)
    chimney_cap("ToyRed", -6.75, -2.0, ZT + 2.35, 1.6, .75, hole=False)
    for m in (1, -1):
        px = m * 9.0
        box("Steel", px, -3.0, Z0, 1.1, 2.5, .8, bevel=.1)
        box("Leaves", px, -3.6, Z0 + .8, .9, 1.05, .8, top=.85, bevel=.28, seg=2)
        box("Leaves", px, -2.45, Z0 + .8, .9, 1.05, 1.0, top=.85, bevel=.28, seg=2)
    return k.finish("Townhouse")


# ---------- 7. GableHouse (telhado azul-marinho, empena de madeira, sacada) ----------
def gable_house():
    k.begin()
    HW, YF, YB, ZE, ZR, CX = 6.6, -3.9, 4.1, 8.3, 11.3, 2.55
    YC = YF - .45  # frente do corpo central
    box("RoofNavy", 0, (YF + YB) / 2, 0, 2 * HW + .3, YB - YF + .3, .9, bevel=.1, seg=2)
    prism("HouseWall", [(YF, .85), (YB, .85), (YB, ZE), (.1, 10.4), (YF, ZE)], -HW, HW, "x", bevel=.08)
    box("HouseWall", 0, (YF + YB) / 2, 4.75, 2 * HW + .12, YB - YF + .12, .22, bevel=.04)
    roof("RoofNavy", .1, 5.0, ZR, 8.0, -HW - .45, HW + .45, axis="x", layers=((0, 1, 0, .7),), cap=(.55, .35))
    # nervuras do telhado (menos atrás da empena da frente)
    for m in (1, -1):
        a, b = (.1 + m * .1, ZR), (.1 + m * 5.0, 8.0)
        for i in range(10):
            xx = -HW + .55 + i * (2 * HW - 1.1) / 9
            if m == -1 and abs(xx) < CX + .9:
                continue
            slope("RoofNavy", a, b, .03, 1, .1, .14, xx - .07, xx + .07, axis="x", bevel=0)
    # corpo central com empena de madeira
    box("HouseWall", 0, (YC + YF + .2) / 2, .85, 2 * CX, YF + .2 - YC, ZE - .85, bevel=.08)
    prism("ToyLeg", [(-CX + .25, ZE - .05), (CX - .25, ZE - .05), (0, 10.25)], YC + .2, YF + .4, "y", bevel=.03)
    fg = face("front", YC + .2)
    for z in (8.75, 9.3, 9.8):
        hw = (CX - .25) * (10.25 - z) / (10.25 - ZE + .05) - .15
        frect("FenceWood", fg, 0, z, 2 * hw, .08, 0, .05, bevel=0)
    roof("RoofNavy", 0, CX + .75, 11.3, ZE - .2, YC - .75, .2, axis="y", layers=((0, 1, 0, .7),), cap=(.4, .25))
    fc = face("front", YC)
    frect("ToyLeg", fc, 0, .9, 3.6, 3.8, -.02, .08, bevel=.04)
    for z in (1.5, 2.15, 2.8, 3.45, 4.1):
        frect("FenceWood", fc, 0, z, 3.5, .07, .08, .12, bevel=0)
    door(fc, 0, .9, 1.55, 3.0, "RoofNavy", wood="TowerBlue", kind="rr", fw=.24, planks=False, plate=True)
    lamp_box(fc, 0, 4.35, w=1.25, h=.42)
    box("PlaneFlap", 0, YC - .45, 0, 2.4, .9, .32, bevel=.05)
    # sacada
    box("RoofNavy", 0, YC - .55, 4.75, 2 * CX - .1, 1.3, .45, bevel=.08)
    box("RoofNavy", 0, YC - 1.05, 6.05, 2 * CX - .5, .24, .2, bevel=.04)
    for m in (1, -1):
        box("RoofNavy", m * (CX - .35), YC - 1.05, 5.2, .3, .3, 1.05, bevel=.04)
        box("RoofNavy", m * (CX - .35), YC - .5, 6.05, .22, 1.0, .2, bevel=.03)
        box("RoofNavy", m * (CX - .35), YC - .25, 5.2, .16, .16, .85, bevel=0)
    for i in range(8):
        x = -CX + .75 + i * (2 * CX - 1.5) / 7
        box("RoofNavy", x, YC - 1.05, 5.2, .16, .16, .85, bevel=0)
    window(fc, 0, 6.95, 2.6, 2.3, "RoofNavy", cross=False, cols=2, mull="RoofNavy", fr=.2, r=.12, shine=True)
    for s in (-1.95, 1.95):
        lamp_box(fc, s, 7.4, w=.5, h=.8)
    # janelas das alas, lados e fundos
    fr = face("front", YF)
    for s in (-4.55, 4.55):
        for zc in (2.9, 6.45):
            window(fr, s, zc, 2.6, 1.7, "RoofNavy", cross=False, cols=2, mull="RoofNavy", fr=.2, r=.1, sill="RoofNavy", shine=True)
    for kind, plane in (("left", -HW), ("right", HW)):
        for zc in (2.9, 6.45):
            plain_window(face(kind, plane, .1), 0, zc, 2.2, 1.7, "RoofNavy")
    fb = face("back", YB)
    for s in (-3.6, 3.6):
        for zc in (2.9, 6.45):
            plain_window(fb, s, zc, 2.4, 1.7, "RoofNavy")
    # vasos com arbustos redondos
    for m in (1, -1):
        bx = m * 1.6
        box("Steel", bx, YC - .55, 0, .95, .95, .8, bevel=.08)
        ball("Leaves", bx, YC - .55, 1.25, .5, n=6)
        ball("Leaves", bx, YC - .55, 1.75, .36, n=6)
        ball("Leaves", bx + .3, YC - .6, 1.45, .32, n=6)
        ball("Leaves", bx - .3, YC - .6, 1.45, .32, n=6)
    # chaminé de tijolo com boca cinza
    box("ToyLeg", -5.0, 1.5, 9.6, 1.25, 1.25, 2.4, bevel=.06)
    chimney_cap("PlaneFlap", -5.0, 1.5, 12.0, 1.7, .6)
    return k.finish("GableHouse")


# ---------- 8. Mansion (casarão: centro vermelho, alas brancas, telhado de quatro águas) ----------
def mansion():
    k.begin()
    WX, CH, YF, YB = 8.6, 3.3, -3.6, 4.4
    YC = YF - .9  # frente do bloco central
    YM = (YC + YB - .5) / 2
    DM = YB - .5 - YC
    box("Metal", 0, (YF + YB) / 2, 0, 2 * WX + .4, YB - YF + .4, 1.0, bevel=.1, seg=2)
    box("Metal", 0, (YC + YF) / 2 - .1, 0, 2 * CH + .4, YF - YC + .6, 1.0, bevel=.1)
    box("HouseWall", 0, (YF + YB) / 2, 1.0, 2 * WX, YB - YF, 8.3, bevel=.1, seg=2)
    box("ToyRed", 0, (YF + YB) / 2, 5.0, 2 * WX + 1.0, YB - YF + 1.0, .8, bevel=.16, seg=2)
    for m in (1, -1):
        cx = m * (WX + CH) / 2
        box("RoofClay", cx + m * .3, (YF + YB) / 2, 9.3, WX - CH + 1.4, YB - YF + 1.6, .55, bevel=.16, seg=2)
        box("RoofClay", cx + m * .3, (YF + YB) / 2, 9.85, WX - CH + .7, YB - YF + .9, 1.9, top=.45, bevel=.1)
    # bloco central vermelho com cantos claros
    box("ToyRed", 0, YM, 1.0, 2 * CH, DM, 9.0, bevel=.1, seg=2)
    for m in (1, -1):
        for zb, hb in ((9.0, .95), (5.85, .85)):
            box("HouseWall", m * (CH - .45), YC - .08, zb, 1.15, .5, hb, bevel=.08)
        box("HouseWall", m * (CH - .45), YC - .08, 1.0, 1.15, .5, .85, bevel=.08)
    box("RoofClay", 0, YM, 10.0, 2 * CH + 1.6, DM + 1.6, .6, bevel=.16, seg=2)
    box("RoofClay", 0, YM, 10.6, 2 * CH + 1.0, DM + 1.0, 1.9, top=.62, bevel=.1)
    box("RoofClay", 0, YM, 12.45, (2 * CH + 1.0) * .62 - .3, (DM + 1.0) * .62 - .3, .35, bevel=.08)
    # entrada: marquise, porta com moldura clara, luminárias, degraus
    fc = face("front", YC)
    box("HouseWall", 0, YC - .55, 5.0, 2 * CH - .6, 1.3, .7, bevel=.12, seg=2)
    door(fc, 0, 1.0, 1.75, 3.2, "HouseWall", wood="TowerBlue", kind="rr", fw=.36, planks=False, plate=True)
    frect("HouseWall", fc, 0, 4.45, 3.0, .45, -.02, .45, bevel=.06)
    for s in (-1.6, 1.6):
        frect("HouseWall", fc, s, 1.0, .5, 3.45, -.02, .3, bevel=.05)
    for s in (-2.35, 2.35):
        lamp_box(fc, s, 3.1, w=.55, h=.8)
        lamp_box(fc, s, 7.6, w=.55, h=.85)
    window(fc, 0, 7.55, 3.4, 2.0, "ToyBlueDark", cross=False, cols=3, mull="ToyBlueDark", fr=.2, r=.15, shine=True)
    steps(0, YC - 1.25, (3.8, 3.1), depth=.5, rise=.42, role="PlaneFlap", y_wall=YC)
    # alas: janelas e floreiras
    fr = face("front", YF)
    for m in (1, -1):
        cx = m * (WX + CH) / 2
        window(fr, cx, 3.05, 3.4, 2.1, "ToyBlueDark", cross=False, cols=2, mull="ToyBlueDark", fr=.2, r=.15, shine=True)
        window(fr, cx, 7.35, 2.6, 1.5, "ToyBlueDark", cross=False, fr=.2, r=.15, shine=True)
        box("Metal", cx, YF - .75, 0, 3.7, 1.0, 1.0, bevel=.08)
        box("HouseWall", cx, YF - .75, 1.0, 3.95, 1.15, .55, bevel=.08)
        for i in (-1, 0, 1):
            box("Leaves", cx + i * 1.2, YF - .75, 1.45, 1.1, .85, .55, top=.75, bevel=.24, seg=2)
    for kind, plane in (("left", -WX), ("right", WX)):
        for zc in (3.05, 7.35):
            plain_window(face(kind, plane, .4), 0, zc, 2.4, 1.6, "ToyBlueDark")
    fb = face("back", YB)
    for s in (-6.0, -2.0, 2.0, 6.0):
        for zc in (3.05, 7.35):
            plain_window(fb, s, zc, 2.2, 1.6, "ToyBlueDark")
    return k.finish("Mansion")



# ---------- lojas: peças comuns ----------
def ellipse_pts(cx, cz, rx, rz, n=16, ang=0.0):
    c, sn = math.cos(ang), math.sin(ang)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        u, v = rx * math.cos(a), rz * math.sin(a)
        pts.append((cx + u * c - v * sn, cz + u * sn + v * c))
    return pts


# flor de pétalas redondas (contorno)
def petal_pts(cx, cz, r, lobes=5, n=30, depth=.35):
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        rr = r * (1 - depth + depth * abs(math.cos(lobes * t / 2)))
        pts.append((cx + rr * math.sin(t), cz + rr * math.cos(t)))
    return pts


# barra entre dois pontos (raios, traços, cabos)
def bar_pts(x0, z0, x1, z1, w):
    dx, dz = x1 - x0, z1 - z0
    L = math.hypot(dx, dz)
    nx, nz = -dz / L * w / 2, dx / L * w / 2
    return [(x0 + nx, z0 + nz), (x0 - nx, z0 - nz), (x1 - nx, z1 - nz), (x1 + nx, z1 + nz)]


# elipsoide liso (pães, flores, arbustos)
def blob(role, x, y, z, rx, ry, rz, n=6, seg=10):
    rings = []
    for i in range(1, n):
        a = math.pi * i / n - math.pi / 2
        rings.append([(x + rx * math.cos(a) * math.cos(2 * math.pi * j / seg), y + ry * math.cos(a) * math.sin(2 * math.pi * j / seg),
                       z + rz * math.sin(a)) for j in range(seg)])
    loft(role, rings, bevel=0, smooth=True)


# margarida chata virada para cima
def daisy(x, y, z, r, petal="WallWhite", center="ToyYellow"):
    pts = petal_pts(x, y, r, n=10, depth=.4)
    loft(petal, [[(px, py, z) for px, py in pts], [(px, py, z + .08) for px, py in pts]], bevel=0)
    blob(center, x, y, z + .1, r * .34, r * .34, r * .14, n=3, seg=6)


# toldo listrado inclinado com abas redondas na frente
def awning(x0, x1, yf, z_top, z_bot, depth, roles, n, thick=.22):
    w = (x1 - x0) / n
    yb = yf - depth
    for i in range(n):
        xa, xb = x0 + i * w + .01, x0 + (i + 1) * w - .01
        role = roles[i % 2]
        k.prism_x(role, [(yf, z_top), (yb, z_bot), (yb, z_bot - thick), (yf, z_top - thick)], xa, xb, bevel=.04)
        cx, r = (xa + xb) / 2, (xb - xa) / 2
        zc = z_bot - .15 - r * .4
        pts = [(xa, z_bot + .02), (xa, zc)]
        for j in range(1, 5):
            a = math.pi + math.pi * j / 5
            pts.append((cx + r * math.cos(a), zc + r * .9 * math.sin(a)))
        pts += [(xb, zc), (xb, z_bot + .02)]
        shape(role, [pts], yb - thick * .7, thick * .9, bevel=.03)


# vitrine: moldura grossa e fundo (sem vidro, a mercadoria aparece)
def display(f, s, zc, w, h, frame, back, fr=.35, r=.45):
    z0 = zc - h / 2
    ring(frame, f, rr_pts(s, z0, w, h, r), rr_pts(s, z0 + fr, w - 2 * fr, h - 2 * fr, max(r - fr, .08)), -.02, .45, bevel=.06)
    fpoly(back, f, rr_pts(s, z0 + fr - .02, w - 2 * fr + .04, h - 2 * fr + .04, max(r - fr, .08)), -.04, .03, bevel=0)


# placa com "nuvem" em cima: contorno pela maior altura de várias elipses
def cloud_pts(x0, x1, zb, bumps, n=22):
    top = []
    for i in range(n + 1):
        x = x1 - (x1 - x0) * i / n
        z = zb + .2
        for cx, cz, rx, rz in bumps:
            if abs(x - cx) < rx:
                z = max(z, cz + rz * math.sqrt(1 - ((x - cx) / rx) ** 2))
        top.append((x, z))
    return top + [(x0, zb), (x1, zb)]


def lantern(x, y, z, frame="ToyDark"):
    box(frame, x, y + .3, z + .55, .12, .35, .14, bevel=0)
    box(frame, x, y, z - .05, .5, .5, .1, bevel=.03)
    box("Light", x, y, z + .05, .4, .4, .5, bevel=.04)
    box(frame, x, y, z + .55, .6, .6, .22, top=.55, bevel=.04)


def shield_pts(hw, z0, z1, bw, bh):
    pts = [(-hw, z0), (hw, z0), (hw, z1)]
    for j in range(13):
        a = math.pi * j / 12
        pts.append((bw * math.cos(a), z1 + bh * math.sin(a)))
    return pts + [(-hw, z1)]


def handle_pts(cz, r0, r1):
    outer = [(r1 * math.cos(math.pi * j / 12), cz + r1 * math.sin(math.pi * j / 12)) for j in range(13)]
    inner = [(r0 * math.cos(math.pi * (12 - j) / 12), cz + r0 * math.sin(math.pi * (12 - j) / 12)) for j in range(13)]
    return outer + inner


# ---------- 9. Bakery (padaria vermelha, toldo amarelo) ----------
def bakery():
    k.begin()
    W, YF, YB, ZT = 10.6, -4.0, 4.4, 8.0
    YM, D = (YF + YB) / 2, YB - YF
    box("ToyRed", 0, YM, 0, W + .3, D + .3, 1.0, bevel=.18, seg=2)
    box("HouseWall", 0, YM, 1.0, W, D, ZT - 1.0, bevel=.15, seg=2)
    box("ToyRed", 0, YM - .05, ZT, W + .9, D + .9, 1.2, bevel=.35, seg=2)
    box("HouseWall", 0, YM + .2, ZT + 1.2, W + .1, D - .1, .6, bevel=.22, seg=2)
    box("ToyRed", 0, YM + .4, ZT + 1.8, W - .8, D - .9, 1.8, bevel=.3, seg=2)
    box("ToyRed", 0, YM + .6, ZT + 3.6, 5.0, 3.2, .9, bevel=.25, seg=2)
    box("HouseWall", 0, YM + .6, ZT + 4.5, 5.6, 3.5, .65, bevel=.28, seg=2)
    # placa com pão, trigo e raios
    shape("ToyRed", [shield_pts(3.4, 8.15, 10.9, 2.7, 1.45)], -4.95, .5, bevel=.08)
    shape("HouseWall", [shield_pts(3.02, 8.5, 10.75, 2.35, 1.2)], -5.1, .25, bevel=.05)
    shape("FenceWood", [ellipse_pts(0, 9.95, 1.62, .88, n=16)], -5.2, .15, bevel=.03)
    blob("RoofOrange", 0, -5.25, 9.95, 1.38, .3, .68, n=5, seg=12)
    for x0 in (-.75, -.1, .55):
        shape("HouseTrim", [bar_pts(x0 - .15, 9.62, x0 + .2, 10.3, .14)], -5.56, .1, bevel=.02)
    for a in (-28, 0, 28):
        t = math.radians(a)
        cx, cz = 0, 9.95
        shape("ToyYellow", [bar_pts(cx + 1.15 * math.sin(t), cz + 1.15 * math.cos(t), cx + 1.6 * math.sin(t), cz + 1.6 * math.cos(t), .2)],
              -5.24, .14, bevel=.03)
    for m in (-1, 1):
        cx = m * 2.3
        shape("ToyYellow", [bar_pts(cx - m * .25, 9.2, cx + m * .2, 10.6, .1)], -5.22, .12, bevel=.02)
        for zz in (9.55, 9.95, 10.35):
            for side in (-1, 1):
                shape("ToyYellow", [ellipse_pts(cx + side * .2 + m * (zz - 9.55) * .25, zz, .22, .12, n=6, ang=side * .6)], -5.24, .12, bevel=0)
    # toldo, vitrine com pães, porta, lampião, floreira e degrau
    awning(-5.0, 4.6, YF, 7.8, 6.85, 1.55, ("ToyYellow", "WallWhite"), 8)
    f = face("front", YF)
    display(f, -2.15, 3.6, 5.1, 3.5, "ToyRed", "HouseTrim", fr=.4, r=.55)
    for x in (-3.2, -1.1):
        blob("Light", x, YF - .12, 4.97, .45, .1, .12, n=4, seg=8)
    frect("ToyLeg", f, -2.15, 3.45, 4.3, .14, .03, .42, bevel=.02)
    blob("RoofOrange", -3.5, YF - .25, 3.95, .72, .24, .36)
    for x in (-2.3, -1.5, -.7):
        box("FenceWood", x, YF - .25, 3.59, .5, .38, .36, top=1.15, bevel=.04)
        blob("ToyYellow", x, YF - .25, 4.02, .33, .24, .2, n=5, seg=8)
    for x in (-3.7, -2.5):
        blob("RoofOrange", x, YF - .25, 2.47, .55, .22, .26)
        for m in (-1, 1):
            blob("RoofOrange", x + m * .5, YF - .25, 2.35, .22, .16, .16, n=4, seg=8)
    box("ToyLeg", -.95, YF - .25, 2.2, .95, .4, .62, bevel=.14, seg=2)
    box("HouseTrim", -.95, YF - .46, 2.25, .72, .04, .45, bevel=0)
    door(f, 2.75, 1.0, 1.75, 3.7, "HouseWall", wood="ToyBlue", line="ToyBlue", kind="arch", fw=.16, planks=False, knob="ToyYellow")
    for x in (2.37, 3.13):
        for z in (2.95, 3.65):
            frect("Light", f, x, z, .58, .58, .1, .2, bevel=.04)
    box("ToyDark", 4.75, YF - .2, 5.1, .12, .45, .12, bevel=0)
    blob("FenceWood", 4.75, YF - .45, 4.9, .34, .34, .22, n=4, seg=8)
    blob("Light", 4.75, YF - .45, 4.6, .22, .22, .22, n=4, seg=8)
    box("FenceWood", -3.2, YF - .75, 0, 3.0, 1.1, .85, top=1.05, bevel=.08)
    for x in (-4.25, -3.55, -2.85, -2.15):
        blob("Leaves", x, YF - .75, 1.0, .45, .45, .34, n=4, seg=8)
    for x in (-3.9, -2.6):
        daisy(x, YF - 1.0, 1.28, .28)
    box("PlaneFlap", 2.75, YF - .55, 0, 2.5, 1.1, .3, bevel=.08)
    plain_window(face("back", YB), 0, 4.5, 3.0, 1.8, "ToyRed")
    for kind, plane in (("left", -W / 2), ("right", W / 2)):
        plain_window(face(kind, plane, .6), 0, 4.5, 2.4, 1.8, "ToyRed")
    return k.finish("Bakery")


# ---------- 10. FlowerShop (floricultura rosa) ----------
def flower_shop():
    k.begin()
    W, YF, YB, ZT = 10.8, -4.0, 4.4, 7.9
    YM, D = (YF + YB) / 2, YB - YF
    box("FlowerPink", 0, YM, 0, W + .3, D + .3, 1.0, bevel=.15, seg=2)
    box("WallWhite", 0, YM, 1.0, W, D, ZT - 1.0, bevel=.15, seg=2)
    # telhado branco com rolos rosa nos cantos e placa de nuvem
    box("WallWhite", 0, YM - .05, ZT + .35, W + 1.1, D + 1.0, 1.0, bevel=.3, seg=2)
    box("WallWhite", 0, YM + .4, ZT + 1.35, W - 1.4, D - 1.2, .8, top=.92, bevel=.3, seg=2)
    YR = YM - .05 - (D + 1.0) / 2  # frente do telhado
    for m in (-1, 1):
        tube("FlowerPink", [(m * (W / 2 - .2), YR - .1, ZT + 1.45), (m * (W / 2 - .2), YB - .2, ZT + 1.45)], [.55, .55], n=10, bevel=0, smooth=True)
        shape("WallWhite", [petal_pts(m * (W / 2 - .2), ZT + 1.1, .38, n=10, depth=.4)], YR - .3, .1, bevel=0)
        shape("ToyYellow", [ellipse_pts(m * (W / 2 - .2), ZT + 1.1, .14, .14, n=6)], YR - .36, .1, bevel=0)
    frect("FlowerPink", face("front", YR), 0, ZT + .55, W - 1.4, .45, -.02, .1, bevel=.04)
    scal = [(-5.25, ZT + .4)]
    for i in range(7):
        cx = -5.25 + (i + .5) * 1.5
        for j in range(5):
            a = math.pi + math.pi * j / 4
            scal.append((cx + .75 * math.cos(a), ZT + .05 + .32 * math.sin(a)))
    scal.append((5.25, ZT + .4))
    shape("WallWhite", [scal], YF - .45, .3, bevel=.02)
    bumps = ((0, 9.9, 2.4, 1.5), (-2.75, 9.4, 1.25, .95), (2.75, 9.4, 1.25, .95))
    shape("FlowerPink", [cloud_pts(-3.95, 3.95, ZT + .8, bumps)], YR - .45, .45, bevel=.08)
    shape("WallWhite", [cloud_pts(-3.6, 3.6, ZT + 1.1, tuple((cx, cz - .05, rx - .32, rz - .32) for cx, cz, rx, rz in bumps))], YR - .58, .2, bevel=.04)
    shape("FlowerPink", [petal_pts(0, 9.75, .95, n=25, depth=.42)], YR - .7, .15, bevel=.03)
    shape("ToyYellow", [ellipse_pts(0, 9.75, .3, .3, n=14)], YR - .78, .12, bevel=.03)
    for m in (-1, 1):
        shape("TruckLime", [ellipse_pts(m * 1.6, 9.45, .62, .3, n=14, ang=m * .35)], YR - .7, .12, bevel=.03)
    # toldo, vitrine com vasos, painel, porta, lanterna, degraus e floreiras
    awning(-5.1, 5.1, YF, 7.45, 6.6, 1.5, ("FlowerPink", "WallWhite"), 9)
    f = face("front", YF)
    display(f, -1.9, 4.05, 5.3, 3.1, "FlowerPink", "HouseWall", fr=.35, r=.5)
    frect("ToyLeg", f, -1.9, 3.88, 4.5, .14, .03, .42, bevel=.02)
    pots = ((-3.4, 4.02, "FlowerPink"), (-1.9, 4.02, "ToyYellow"), (-.4, 4.02, "ToyPurple"),
            (-3.4, 2.92, "WallWhite"), (-1.9, 2.92, "FlowerPink"), (-.4, 2.92, "ToyPurple"))
    for x, z, col in pots:
        box("HouseTrim", x, YF - .25, z, .5, .38, .42, top=1.2, bevel=.04)
        blob(col, x, YF - .25, z + .62, .42, .22, .3, n=4, seg=8)
    frect("FlowerPink", f, -1.9, 1.0, 5.6, 1.3, -.02, .15, bevel=.04)
    frect("PinkLight", f, -1.9, 1.25, 4.9, .7, .1, .2, bevel=.03)
    for x in (-4.85, 4.85):
        frect("PinkLight", f, x, 1.2, .8, .8, -.02, .14, bevel=.04)
        shape("WallWhite", [petal_pts(x, 1.6, .27, n=10, depth=.4)], YF - .2, .08, bevel=0)
        shape("ToyYellow", [ellipse_pts(x, 1.6, .09, .09, n=6)], YF - .25, .08, bevel=0)
    door(f, 2.75, .62, 1.65, 3.75, "WallWhite", wood="ToyBlue", line="ToyBlue", kind="arch", fw=.34, planks=False, knob="ToyYellow")
    for x in (2.39, 3.11):
        for z in (2.75, 3.45):
            frect("Glass", f, x, z, .56, .56, .1, .2, bevel=.04)
    lantern(4.6, YF - .55, 4.55, "TowerNavy")
    box("HouseWall", 2.75, YF - .6, 0, 2.4, 1.2, .31, bevel=.07)
    box("HouseWall", 2.75, YF - .35, .31, 2.1, .7, .31, bevel=.07)
    for x, w, yy in ((-4.1, 2.0, YF - .8), (-1.45, 2.6, YF - .8), (4.75, 1.5, YF - .95)):
        box("FlowerPink", x, yy, 0, w, 1.0, .75, top=1.06, bevel=.08)
        n = max(2, round(w / .65))
        for i in range(n):
            bx = x - w / 2 + (i + .5) * w / n
            blob("Leaves", bx, yy, .85, w / n * .55, .42, .28, n=3, seg=8)
            daisy(bx, yy - .15, 1.05, .26, petal="FlowerPink" if i % 2 == 0 else "WallWhite")
    plain_window(face("back", YB), 0, 4.3, 3.0, 1.8, "FlowerPink")
    for kind, plane in (("left", -W / 2), ("right", W / 2)):
        plain_window(face(kind, plane, .6), 0, 4.3, 2.4, 1.8, "FlowerPink")
    return k.finish("FlowerShop")


# ---------- 11. Grocery (mercadinho verde) ----------
def grocery():
    k.begin()
    W, YF, YB, ZT = 12.6, -4.0, 4.4, 8.6
    YM, D = (YF + YB) / 2, YB - YF
    box("TruckGreen", 0, YM, 0, W + .3, D + .3, 1.0, bevel=.15, seg=2)
    box("WallWhite", 0, YM, 1.0, W, D, ZT - 1.0, bevel=.15, seg=2)
    box("WallWhite", 0, YM, ZT, W + .4, D + .4, .8, top=.97, bevel=.25, seg=2)
    box("TruckGreen", 0, YM, 6.95, W + .8, D + .8, 1.55, bevel=.3, seg=2)
    YB2 = YM - (D + .8) / 2  # frente da faixa verde
    fb = face("front", YB2)
    for m in (-1, 1):
        frect("WallWhite", fb, m * 4.15, 7.55, 3.3, .38, -.02, .08, bevel=.05)
        shape("ToyYellow", [bar_pts(m * 2.25, 8.05, m * 2.65, 8.3, .14)], YB2 - .1, .1, bevel=.02)
        shape("ToyYellow", [bar_pts(m * 2.2, 7.6, m * 2.65, 7.6, .14)], YB2 - .1, .1, bevel=.02)
    # placa da sacola: borda verde, sacola branca, alça, maçã, leite e pão
    shape("TruckGreen", [rr_pts(0, 6.55, 3.5, 3.0, .45)], YB2 - .45, .45, bevel=.08)
    shape("WallWhite", [rr_pts(0, 6.82, 2.95, 2.45, .32)], YB2 - .58, .2, bevel=.05)
    shape("TruckGreen", [handle_pts(9.4, .5, 1.05)], YB2 - .4, .35, bevel=.06)
    shape("WallWhite", [handle_pts(9.4, .62, .9)], YB2 - .5, .15, bevel=.03)
    shape("TruckCab", [[(.05, 7.6), (1.0, 7.6), (1.0, 8.55), (.75, 8.95), (.3, 8.95), (.05, 8.55)]], YB2 - .7, .15, bevel=.03)
    shape("WallWhite", [[(.3, 8.6), (.75, 8.6), (.75, 8.85), (.3, 8.85)]], YB2 - .75, .06, bevel=.01)
    shape("ToyRed", [ellipse_pts(-.6, 7.85, .62, .58, n=14)], YB2 - .78, .2, bevel=.05)
    shape("TruckLime", [ellipse_pts(-.35, 8.6, .26, .12, n=10, ang=.6)], YB2 - .72, .1, bevel=.02)
    shape("ToyYellow", [ellipse_pts(.5, 7.5, .78, .36, n=14, ang=.35)], YB2 - .86, .2, bevel=.05)
    # toldo, vitrine com produtos, porta de vidro, lanterna, floreira
    awning(-6.0, 6.0, YF, 6.85, 6.2, 1.35, ("TruckGreen", "WallWhite"), 10)
    f = face("front", YF)
    display(f, -2.0, 3.55, 7.0, 3.0, "TruckGreen", "Glass", fr=.32, r=.4)
    frect("Plank", f, -2.0, 3.45, 6.1, .14, .03, .42, bevel=.02)
    frect("Plank", f, -2.0, 2.2, 6.2, .14, .03, .42, bevel=.02)
    for x, role, w, h in ((-4.6, "ToyRed", .45, .5), (-4.05, "ToyRed", .45, .5), (-2.85, "TruckCab", .5, .72), (-2.25, "TruckCab", .5, .72),
                          (-1.0, "ToyYellow", .6, .75), (-.35, "ToyYellow", .6, .75)):
        box(role, x, YF - .25, 3.59, w, .38, h, bevel=.08 if role == "ToyRed" else .04)
    for x, role, w, h in ((-4.65, "ToyPurple", .6, .55), (-4.0, "ToyPurple", .6, .55), (-2.6, "TruckLime", .45, .55), (-2.05, "TruckLime", .45, .55),
                          (-.75, "RoofOrange", .6, .5), (-.1, "RoofOrange", .6, .5)):
        box(role, x, YF - .25, 2.34, w, .38, h, bevel=.1 if role == "TruckLime" else .04)
    door(f, 3.95, 1.0, 1.9, 3.65, "ToyBlue", wood="ToyBlue", line="ToyBlue", kind="sq", fw=.2, planks=False, knob="WallWhite", plate=True)
    frect("Glass", f, 3.95, 2.95, 1.35, 1.45, .1, .2, bevel=.03)
    frect("ToyBlueDark", f, 3.95, 1.4, 1.3, 1.0, .1, .17, bevel=.03)
    lantern(5.6, YF - .55, 4.0)
    box("WallWhite", -2.3, YF - .75, 0, 4.8, 1.1, .85, bevel=.1)
    for i in range(6):
        blob("Leaves", -4.3 + i * .8, YF - .75, .95, .48, .45, .36, n=4, seg=8)
    for x in (-3.3, -1.1):
        daisy(x, YF - 1.0, 1.25, .26)
    plain_window(face("back", YB), 0, 4.3, 3.4, 1.8, "TruckGreen")
    for kind, plane in (("left", -W / 2), ("right", W / 2)):
        plain_window(face(kind, plane, .6), 0, 4.3, 2.4, 1.8, "TruckGreen")
    return k.finish("Grocery")


# ---------- 12. Church (igreja branca, telhado em degraus, torre com sino) ----------
def cross_pts(cx, z0, h, w, t, arm=.64):
    za = z0 + h * arm
    return [(cx - t / 2, z0), (cx + t / 2, z0), (cx + t / 2, za - t / 2), (cx + w / 2, za - t / 2), (cx + w / 2, za + t / 2),
            (cx + t / 2, za + t / 2), (cx + t / 2, z0 + h), (cx - t / 2, z0 + h), (cx - t / 2, za + t / 2), (cx - w / 2, za + t / 2),
            (cx - w / 2, za - t / 2), (cx - t / 2, za - t / 2)]


def lathe(role, x, y, z, profile, n=14):
    rings = [[(x + r * math.cos(2 * math.pi * j / n), y + r * math.sin(2 * math.pi * j / n), z + zz) for j in range(n)] for r, zz in profile]
    loft(role, rings, bevel=0, smooth=True)


def church():
    k.begin()
    HW, YF, YB, ZB, ZE, M = 4.4, -7.5, 7.5, .6, 6.4, .8
    # fachada mais estreita que a nave e um pouco à frente (as paredes do lado aparecem por fora dela)
    FW, YFF, YN = HW - .6, YF - .25, YF + .9
    X, XF = HW + .7, HW
    # base cinza, nave, bloco da fachada com o frontão
    box("PlaneFlap", 0, (YN + YB) / 2, 0, 2 * HW + .5, YB - YN + .5, ZB + .05, bevel=.12, seg=2)
    box("PlaneFlap", 0, (YFF + YN) / 2, 0, 2 * FW + .5, YN - YFF + .5, ZB + .05, bevel=.12, seg=2)
    box("WallWhite", 0, (YN + YB) / 2, ZB, 2 * HW, YB - YN, ZE - ZB, bevel=.15, seg=2)
    prism("WallWhite", [(-FW, ZB), (FW, ZB), (FW, ZE), (0, ZE + M * FW), (-FW, ZE)], YFF, YN + .7, bevel=.15, seg=2)
    # telhado: friso em V na fachada (mais estreito) e degraus ao longo da nave
    zo, zi = ZE + M * FW + .8, ZE + M * FW - .3
    prism("RoofBrown", [(-XF, zi - M * XF), (0, zi), (XF, zi - M * XF), (XF, zo - M * XF), (0, zo), (-XF, zo - M * XF)], YFF - .45,
          YN + .4, bevel=.2, seg=2)
    for i in range(4):
        hw, z0 = X - i * 1.25, ZE - .2 + i * 1.07
        box("RoofBrown", 0, (YN - .2 + YB + .5) / 2, z0, 2 * hw, YB + .5 - (YN - .2), 1.12, bevel=.25, seg=2)
    # porta azul com moldura branca, janelas azul-claras, cruz amarela no frontão
    f = face("front", YFF)
    door(f, 0, ZB - .05, 2.1, 3.8, "WallWhite", wood="ToyBlue", line="ToyBlue", kind="rr", fw=.3, planks=False, knob="ToyBlue")
    for s in (-2.4, 2.4):
        fpoly("Glass", f, rr_pts(s, 2.75, 1.1, 2.2, .3), -.02, .14, bevel=.06)
    shape("ContainerYellow", [cross_pts(0, 6.3, 2.0, 1.5, .5)], YFF - .1, .2, bevel=.04)
    for kind, plane in (("left", -HW), ("right", HW)):
        for c in (-1.0, 3.6):
            fpoly("Glass", face(kind, plane, c), rr_pts(0, 2.9, 1.1, 2.3, .3), -.02, .14, bevel=.06)
    fpoly("Glass", face("back", YB), rr_pts(0, 2.9, 1.15, 2.2, .3), -.02, .14, bevel=.06)
    # torre do sino: base, câmara aberta na frente (arco), sino, telhado de quatro águas e cruz
    TS, TY, ZO, ZT = 2.8, YF + 2.6, 11.4, 14.0
    # paredes da torre sem chanfro: as peças encostam sem deixar risco
    ZTB = 8.6
    for m in (-1, 1):
        box("WallWhite", m * (TS / 2 - .175), TY, ZTB, .35, TS, ZT - ZTB, bevel=0)
    box("WallWhite", 0, TY + TS / 2 - .175, ZTB, TS - .7, .35, ZT - ZTB, bevel=0)
    box("WallWhite", 0, TY, ZTB, TS - .7, TS - .7, ZO - ZTB, bevel=0)
    inner = arch_pts(0, ZO, 1.5, 2.05, n=8)
    spring = ZO + 2.05 - .75
    hw_t = TS / 2 - .35
    outer = [(hw_t, ZTB)]
    for i in range(9):
        a = math.pi * i / 8
        ca, sa = math.cos(a), math.sin(a)
        t = min(hw_t / abs(ca) if abs(ca) > 1e-6 else 1e9, (ZT - spring) / sa if sa > 1e-6 else 1e9)
        outer.append((t * ca, spring + t * sa))
    outer[3], outer[7] = (hw_t, ZT), (-hw_t, ZT)  # cantos de cima exatos (45° e 135°)
    outer.append((-hw_t, ZTB))
    ring("WallWhite", face("front", TY - TS / 2), outer, inner, -.35, 0, bevel=0)
    box("Glass", 0, TY + TS / 2 - .38, ZO, TS - .72, .06, ZT - ZO - .05, bevel=0)
    lathe("ContainerYellow", 0, TY, ZO + .35, ((.62, 0), (.6, .1), (.48, .3), (.41, .65), (.37, .95), (.26, 1.13), (.1, 1.22)))
    box("ContainerYellow", 0, TY, ZO + 1.5, .22, .5, .4, bevel=.06)
    ball("ContainerYellow", 0, TY, ZO + .3, .14, n=6)
    box("RoofBrown", 0, TY, ZT - .05, TS + .9, TS + .9, .6, bevel=.22, seg=2)
    box("RoofBrown", 0, TY, ZT + .5, TS + .45, TS + .45, 1.35, top=.16, bevel=.12)
    shape("ContainerYellow", [cross_pts(0, ZT + 1.75, 2.5, 2.05, .62)], TY - .31, .62, bevel=.08)
    return k.finish("Church")


# ---------- 13. Office (prédio branco de 5 andares, faixas azul-claras, marquise na entrada) ----------
def shine_window(f, s, z0, w, h):
    fpoly("TruckCab", f, rect(s, z0, w, h), -.02, .1, bevel=.05)
    # inclinação limitada pela largura e riscos mais grossos nas janelas maiores que as do Office
    q, wide = min(h * .25, w * .24), max(1, w / 2.4)
    for x0, wd in ((-.1, .3), (.18, .12)):
        a, wd = s + x0 * w, wd * wide
        fpoly("Glass", f, [(a - q, z0 + .22), (a - q + wd, z0 + .22), (a + q + wd, z0 + h - .22), (a + q, z0 + h - .22)], .1, .13, bevel=0)


def office():
    k.begin()
    HW, HD, Z0, HF, BAND, N = 7.0, 5.0, .9, 3.3, .85, 5
    YF, YB = -HD, HD
    ztop = Z0 + N * HF + (N - 1) * BAND
    box("ToyMetal", 0, 0, 0, 2 * HW + .7, 2 * HD + .7, Z0 + .05, bevel=.22, seg=2)
    box("WallWhite", 0, 0, Z0, 2 * HW, 2 * HD, ztop - Z0, bevel=.2, seg=2)
    for i in range(1, N):
        box("PaleBlue", 0, 0, Z0 + i * HF + (i - 1) * BAND, 2 * HW + 1.3, 2 * HD + 1.3, BAND, bevel=.3, seg=2)
    box("WallWhite", 0, 0, ztop, 2 * HW + 1.3, 2 * HD + 1.3, 1.6, bevel=.5, seg=2)
    # ar-condicionado no teto, com grade na frente
    box("ToyMetal", -2.6, 2.0, ztop + 1.55, 5.6, 3.6, 1.8, bevel=.4, seg=2)
    for dz in (.5, .85, 1.2):
        box("ToyDark", -3.3, 2.0 - 1.82, ztop + 1.55 + dz - .06, 2.2, .1, .14, bevel=0)
    # janelas: 4 na frente e atrás, 2 de cada lado, em cada andar (térreo da frente: só as das pontas)
    for i in range(N):
        wz = Z0 + i * (HF + BAND) + .6
        for sx in (-4.95, -1.65, 1.65, 4.95):
            if not (i == 0 and abs(sx) < 3):
                shine_window(face("front", YF), sx, wz, 2.4, 2.1)
            shine_window(face("back", YB), sx, wz, 2.4, 2.1)
        for kind, plane in (("left", -HW), ("right", HW)):
            for c in (-1.9, 1.9):
                shine_window(face(kind, plane, c), 0, wz, 2.2, 2.1)
    # entrada: pilares escuros, marquise branca, piso claro, porta dupla azul com puxadores
    for m in (-1, 1):
        box("ToyMetal", m * 2.2, YF - .55, 0, .95, 1.1, 3.55, bevel=.15)
    box("WallWhite", 0, YF - .7, 3.55, 6.0, 1.6, .65, bevel=.25, seg=2)
    box("PlaneFlap", 0, YF - .6, 0, 3.5, 1.4, Z0 + .1, bevel=.06)
    fd = face("front", YF)
    frect("TruckCab", fd, 0, Z0 + .05, 2.9, 2.55, -.02, .12, bevel=.04)
    frect("ToyBlueDark", fd, 0, Z0 + .1, .08, 2.45, .1, .15, bevel=0)
    for m in (-1, 1):
        frect("WallWhite", fd, m * .3, Z0 + 1.2, .12, .7, .1, .2, bevel=.03)
    return k.finish("Office")


# ---------- 14. Apartment (prédio branco com 3 x 5 janelas azuis, marquise amarela e dois cubos no teto) ----------
def apartment():
    k.begin()
    # HB estica o corpo até a altura do Apartment de blocos (41 com os cubos)
    HW, HD, Z0, HB = 8.4, 7.4, 1.5, 34.0
    WW, WH = 3.4, 3.9
    YF, YB = -HD, HD
    ztop = Z0 + HB
    box("Lavender", 0, 0, 0, 2 * HW + 2.2, 2 * HD + 2.2, Z0 + .05, bevel=.4, seg=2)
    box("WallWhite", 0, 0, Z0, 2 * HW, 2 * HD, HB, bevel=.35, seg=2)
    box("WallWhite", 0, 0, ztop, 2 * HW + 1.6, 2 * HD + 1.6, 1.6, bevel=.55, seg=2)
    box("ToyRed", -4.3, -2.5, ztop + 1.55, 3.7, 3.7, 3.7, bevel=.45, seg=2)
    box("ToyMetal", 4.6, .2, ztop + 1.55, 3.9, 3.9, 3.9, bevel=.45, seg=2)
    # janelas como as do Office, com peitoril, só na frente e atrás; lados lisos
    for i in range(5):
        wz = Z0 + 3.6 + i * 6.3
        for sx in (-5.1, 0, 5.1):
            for kind, plane in (("front", YF), ("back", YB)):
                shine_window(face(kind, plane), sx, wz, WW, WH)
                frect("Lavender", face(kind, plane), sx, wz - .55, WW + .45, .6, -.05, .65, bevel=.16)
    # entrada: porta vermelha entre dois pilares (avançam sobre a base) e marquise amarela
    box("ToyRed", 0, YF - .8, 0, 3.4, 1.0, 3.05, bevel=.08)
    for m in (-1, 1):
        box("WallWhite", m * 2.15, YF - .85, 0, 1.1, 1.5, 3.1, bevel=.15)
    box("ContainerYellow", 0, YF - 1.0, 3.0, 6.2, 2.4, 1.35, bevel=.32, seg=2)
    return k.finish("Apartment")


# ---------- 15. FactoryHall (galpão laranja, telhado cinza com 4 vigas claras e chaminé alta de topo cinza) ----------
def factory_window(f, s, z0, w=3.7, h=3.5):
    fpoly("ToyMetal", f, rr_pts(s, z0, w, h, .65, n=2), -.04, .35, bevel=.1)
    fpoly("TruckCab", f, rr_pts(s, z0 + .4, w - .8, h - .8, .35, n=2), .3, .42, bevel=0)
    a, q, lo, hi = s - .3, 1.0, z0 + .55, z0 + h - .55
    fpoly("Glass", f, [(a - q, lo), (a - q + .65, lo), (a + q + .65, hi), (a + q, hi)], .42, .45, bevel=0)


def factory_hall():
    k.begin()
    # medidas dos blocos do FactoryHall: paredes 24 x 18 x 9 e chaminé de 26 no lado
    HW, HD, H = 12.0, 9.0, 9.0
    CX, CY = -14.0, 4.0  # encostada na parede esquerda
    box("ToyCoral", 0, 0, 0, 2 * HW, 2 * HD, H + .05, bevel=.5, seg=2)
    box("ToyMetal", 0, 0, 0, 2 * HW + .8, 2 * HD + .8, 1.4, bevel=.35, seg=2)
    # telhado: aba branca, laje cinza e 4 vigas da frente para trás
    box("WallWhite", 0, 0, H, 2 * HW + 1.8, 2 * HD + 1.8, 1.4, bevel=.5, seg=2)
    box("ToyMetal", 0, 0, H + 1.35, 2 * HW + .6, 2 * HD + .8, .9, bevel=.35, seg=2)
    for x in (-8.1, -2.7, 2.7, 8.1):
        box("IceBlue", x, .6, H + 2.15, 3.4, 16.4, 1.8, bevel=.45, seg=2)
    # chaminé
    box("ToyCoral", CX, CY, 0, 4.0, 4.0, 22.8, bevel=.3, seg=2)
    box("ToyMetal", CX, CY, 22.6, 4.6, 4.6, 3.4, bevel=.6, seg=2)
    # porta dupla e placa branca em cima
    for m in (-1, 1):
        box("PlaneFlap", m * 2.05, -HD - .15, 0, 4.0, 1.0, 5.9, bevel=.2)
    box("WallWhite", 0, -HD - .4, 5.7, 10.2, 1.2, 2.7, bevel=.45, seg=2)
    # janelas: 2 na frente, atrás e na direita; 1 na esquerda (a chaminé tapa a outra)
    for sx in (-7.9, 7.9):
        factory_window(face("front", -HD), sx, 2.8)
        factory_window(face("back", HD), sx, 2.8)
    for c in (-3.8, 3.8):
        factory_window(face("right", HW, c), 0, 2.8)
    factory_window(face("left", -HW, -3.8), 0, 2.8)
    return k.finish("FactoryHall")


# ---------- 16. WaterTower (caixa d'água azul-ciano, aros brancos, tampa vermelha e 4 pernas abertas) ----------
def round_slab(role, z0, z1, w, r=1.35, bevel=.3):
    pts = rr_pts(0, -w / 2, w, w, r, n=2)
    loft(role, [[(x, y, z) for x, y in pts] for z in (z0, z1)], bevel=bevel, seg=2)


# y0 = altura do aro de baixo; th = altura do tanque com os dois aros (padrão: medidas dos blocos, topo em 39,4)
def water_tower(y0=21.4, th=14.0, name="WaterTower"):
    k.begin()
    s = th / 14.0
    a, b, c, d, e, top = (y0 + h * s for h in (0, 1.8, 5.6, 7.1, 12.4, 14.0))
    round_slab("WallWhite", a, b, 15.0)
    round_slab("ToyCyan", b - .1, c + .1, 13.5)
    round_slab("WallWhite", c, d, 14.5)
    round_slab("ToyCyan", d - .1, e + .1, 13.5)
    round_slab("WallWhite", e, top, 15.0)
    # o chanfro não pode passar de ~0,38 x r, senão os cantos ficam com manchas pretas
    round_slab("ToyRed", top - .1, top + 1.9 * s, 11.4, r=1.2)
    round_slab("ToyRed", top + 1.8 * s, top + 4.0 * s, 6.4, r=1.1, bevel=.35)
    # pernas: abertas embaixo, com sapata branca; travessas só nos dois lados
    FOOT, HEAD, LW, Z0 = 6.15, 4.7, 1.9, 1.2
    for mx in (-1, 1):
        for my in (-1, 1):
            rings = [[(mx * c0 + dx * LW / 2, my * c0 + dy * LW / 2, z) for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                     for c0, z in ((FOOT, Z0), (HEAD, y0 + .2))]
            loft("PaleSteel", rings, bevel=.25, seg=2)
            box("WallWhite", mx * FOOT, my * FOOT, 0, 2.7, 2.7, 1.5, bevel=.4, seg=2)
    zb = y0 * .56
    cb = FOOT + (HEAD - FOOT) * (zb - Z0) / (y0 + .2 - Z0)
    for mx in (-1, 1):
        box("PaleSteel", mx * cb, 0, zb - .6, 1.1, 2 * cb - LW * .6, 1.2, bevel=.2, seg=2)
    return k.finish(name)


# ---------- 17. Warehouse (galpão branco, telhado azul em degraus, portão na empena, 3 claraboias por água) ----------
# HW = meia largura da empena, HD = meio comprimento. No fim gira 90 graus: o lado comprido fica para a rua
# e o portão à esquerda, para caber no terreno 30 x 22 dos blocos.
def warehouse(HW=10.8, HD=14.6):
    k.begin()
    EH, AH, U, T, N = 9.6, 16.2, HW + .9, 1.7, 6
    sx = HW / 14.5  # encolhe as medidas da frente junto com a largura
    YF = -HD

    def line(u):  # altura da água do telhado a u studs do meio
        return AH + (EH - AH) * u / U

    prism("WallWhite", [(-HW, 0), (HW, 0), (HW, line(HW)), (0, AH), (-HW, line(HW))], -HD, HD, bevel=.2)
    box("TruckCab", 0, 0, 0, 2 * HW + .5, 2 * HD + .5, 2.4, bevel=.2)
    for m in (-1, 1):
        for i in range(N):
            u0, u1 = U * (1 - i / N), U * (1 - (i + 1) / N)
            prism("RoofBlue", [(m * u0, line(u0)), (m * u1, line(u1)), (m * u1, line(u0) + T), (m * u0, line(u0) + T)], -HD - .8, HD + .8, bevel=.2)
        # beiral branco nas empenas
        for y0, y1 in ((-HD - 1.1, -HD - .4), (HD + .4, HD + 1.1)):
            prism("WallWhite", [(m * (U + .1), EH - 1.0), (0, AH - 1.0), (0, AH + .25), (m * (U + .1), EH + .25)], y0, y1, bevel=.2)
        box("WallWhite", m * (U - .35), 0, EH - 1.0, .9, 2 * HD + 1.8, 1.1, bevel=.25, seg=2)
        # claraboias deitadas sobre os degraus
        for y in (-.55 * HD, .03 * HD, .62 * HD):
            for role, a, b, lo, hi, wd in (("WallWhite", 11.2 * sx, 4.8 * sx, -.6, .55, 4.4), ("SkyPane", 10.5 * sx, 5.5 * sx, .45, .72, 3.0)):
                prism(role, [(m * a, line(a) + T + lo), (m * b, line(b) + T + lo), (m * b, line(b) + T + hi), (m * a, line(a) + T + hi)],
                      y - wd / 2, y + wd / 2, bevel=.2 if role == "WallWhite" else .05)
    box("RoofBlue", 0, 0, AH + .4, 3.6 * sx, 2 * HD + 1.6, 1.5, bevel=.3, seg=2)
    for y in (-HD - 1.0, HD + 1.0):
        box("WallWhite", 0, y, AH - 1.3, 3.0, 1.1, 3.0, bevel=.35, seg=2)
    # frente: portão de enrolar com moldura azul, placa rosa e 2 luminárias
    fd = face("front", YF)
    # o portão passa à frente da faixa azul (0,25), senão as faces brigam e fica preto
    frect("PlaneFlap", fd, 0, 0, 13.6 * sx, 7.0, -.05, .42, bevel=0)
    for j in range(5):
        frect("Steel", fd, 0, .5 + j * 1.3, 13.6 * sx, .45, .35, .6, bevel=.08)
    for m in (-1, 1):
        frect("RoofBlue", fd, m * 7.6 * sx, 0, 1.5, 6.95, -.05, .75, bevel=.2)
        frect("ContainerYellow", fd, m * 11.4 * sx, 3.6, 2.1 * sx, 3.6, -.05, .7, bevel=.3)
    frect("RoofBlue", fd, 0, 6.9, 15.2 * sx + 1.5, 1.5, -.05, .8, bevel=.2)
    frect("FlowerPink", fd, 0, 9.6, 11.6 * sx, 1.8, -.05, .75, bevel=.25)
    # laterais: porta marrom perto da frente e 3 janelas duplas
    for kind, plane in (("left", -HW), ("right", HW)):
        f = face(kind, plane, -HD + 3.0)
        frect("FenceWood", f, 0, 0, 3.0, 5.8, -.05, .5, bevel=.15)
        frect("TruckCab", f, 0, 3.4, 1.3, 1.4, .45, .6, bevel=.05)
        for c in (-.38 * HD, .13 * HD, .64 * HD):
            f = face(kind, plane, c)
            frect("RoofBlue", f, 0, 4.2, 5.2, 2.9, -.05, .4, bevel=.15)
            for s in (-1.2, 1.2):
                frect("TruckCab", f, s, 4.65, 2.0, 2.0, .35, .5, bevel=.05)
    turn = Matrix.Rotation(-math.pi / 2, 4, "Z")
    for objs in k.parts.values():
        for o in objs:
            o.data.transform(turn)
    return k.finish("Warehouse")


# ---------- 18. CoolingTower (torre de resfriamento redonda, faixas claras, aro e base cinza-escuros) ----------
# 44 lados: abaixo de 9 graus por lado, o chanfro só pega as quinas entre as faixas
def circle(r, z, n=44):
    return [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), z) for i in range(n)]


def cooling_tower():
    k.begin()
    # medidas dos blocos do CoolingTower: 20 de diâmetro, 25 de altura
    for role, z0, z1, r0, r1 in (
        ("ToyDark", 0, 1.8, 10.0, 10.0),("WallWhite", 1.7, 6.3, 9.55, 9.15),
        ("PlaneFlap", 6.3, 7.9, 8.75, 8.55), ("WallWhite", 7.9, 10.2, 8.55, 7.35),
        ("PlaneFlap", 10.2, 11.8, 7.35, 7.15), ("WallWhite", 11.8, 14.2, 7.15, 6.35),
        ("PlaneFlap", 14.2, 15.9, 6.35, 6.15), ("WallWhite", 15.9, 18.2, 6.15, 5.45),
        ("PlaneFlap", 18.2, 20.7, 5.45, 6.0), ("WallWhite", 20.7, 23.1, 6.0, 6.5),
    ):
        loft(role, [circle(r0, z0), circle(r1, z1)], bevel=.15)
    # aro oco no topo e o fundo cinza que aparece por dentro
    prof = [circle(r, z) for r, z in ((6.85, 22.8), (6.85, 25.0), (5.7, 25.0), (5.7, 22.8))]
    n = 44
    faces = [(j * n + i, j * n + (i + 1) % n, (j + 1) % 4 * n + (i + 1) % n, (j + 1) % 4 * n + i) for j in range(4) for i in range(n)]
    k.obj("ToyDark", [p for ring_ in prof for p in ring_], faces, bevel=.22, seg=2)
    loft("PlaneFlap", [circle(5.75, 23.0), circle(5.75, 23.25)], bevel=0)
    # base: grades de ventilação e luzes amarelas, na frente e atrás
    for base in (0, 180):
        for ang, vent in ((0, True), (-52, True), (52, True), (-27, False), (27, False)):
            if vent:
                parts = [box("PaleSteel", 0, -9.3, 2.8, 4.2, .55, 2.5, bevel=.18)]
                parts += [box("Steel", 0, -9.62, 3.15 + j * .72, 3.7, .2, .38, bevel=.07) for j in range(3)]
            else:
                parts = [box("ContainerYellow", 0, -9.4, 2.7, 1.15, .6, 2.7, bevel=.22, seg=2)]
            turn = Matrix.Rotation(math.radians(base + ang), 4, "Z")
            for o in parts:
                o.data.transform(turn)
    return k.finish("CoolingTower")


# ---------- 19. OilTank (tanque de óleo creme com aros azuis, escada, cano amarelo, gota e OIL) ----------
def at_angle(objs, deg):
    turn = Matrix.Rotation(math.radians(deg), 4, "Z")
    for o in objs:
        o.data.transform(turn)


# curva uma placa de contorno (criada com shape) para colar na parede redonda de raio r0
def wrap(o, r0):
    for v in o.data.vertices:
        r, a = -v.co.y, v.co.x / r0
        v.co.x, v.co.y = r * math.sin(a), -r * math.cos(a)


def oil_tank():
    k.begin()
    R = 8.6  # medidas dos blocos do OilTank: 20 x 20, altura 16,5
    loft("RoofBlue", [circle(9.5, 0, 42), circle(9.5, 1.6, 42)], bevel=.2)
    loft("HouseWall", [circle(R, 1.5, 42), circle(R, 13.4, 42)], bevel=.2)
    loft("RoofBlue", [circle(R + .35, 5.5, 42), circle(R + .35, 7.1, 42)], bevel=.2)
    loft("RoofBlue", [circle(R + .4, 12.3, 42), circle(R + .4, 14.0, 42)], bevel=.2)
    loft("HouseWall", [circle(R - .5, 13.9, 42), circle(R - .9, 14.6, 42)], bevel=.15)
    loft("HouseWall", [circle(2.6, 14.5, 24), circle(2.6, 15.1, 24)], bevel=.12)
    loft("RoofBlue", [circle(2.2, 15.0, 24), circle(2.2, 15.7, 24)], bevel=.12)
    for a in (45, 135, 225, 315):
        o = box("PlaneFlap", 0, -1.4, 15.5, .75, .75, .5, bevel=.1)
        at_angle([o], a)
    # patas da base, na frente
    for a in (-32, 32):
        at_angle([box("RoofBlue", 0, -9.9, 0, 2.6, 1.2, 2.9, bevel=.25)], a)
    # guarda-corpo: arco aberto na escada, com 5 montantes
    pts = [(8.95 * math.sin(math.radians(a)), -8.95 * math.cos(math.radians(a)), 16.2) for a in range(72, 336, 12)]
    k.tube("RoofBlue", pts, [.3] * len(pts), n=6, bevel=0, smooth=True)
    for a in (-26, 90, 160, 225, 292):
        at_angle([box("RoofBlue", 0, -8.95, 13.9, .55, .55, 2.5, bevel=.1)], a)
    for a in (-52, 62):
        at_angle([box("ContainerYellow", 0, -9.0, 11.4, 1.5, 1.2, 1.5, bevel=.25)], a)
    # escada: duas barras azuis com gancho no topo, degraus cinzas e calços amarelos
    lad = []
    for sx in (-.85, .85):
        pts = [(sx, -9.7, 1.8), (sx, -9.7, 14.8), (sx, -9.45, 15.5), (sx, -8.9, 15.8), (sx, -8.4, 15.5)]
        lad.append(k.tube("RoofBlue", pts, [.3] * 5, n=6, bevel=0, smooth=True))
        lad.append(box("ContainerYellow", sx, -9.7, 1.0, 1.1, 1.1, 1.3, bevel=.2))
    for i in range(5):
        lad.append(box("PlaneFlap", 0, -9.7, 3.3 + i * 2.3, 1.7, .5, .5, bevel=.1))
    at_angle(lad, 42)
    # cano à esquerda: flange amarela, curva e pé
    pipe = [box("ContainerYellow", 0, -8.95, 8.0, 2.4, .7, 2.4, bevel=.2)]
    pts = [(0, -9.0, 9.2), (0, -10.4, 9.2), (0, -11.4, 8.9), (0, -11.9, 8.1), (0, -11.9, 6.0), (0, -11.9, 2.0)]
    pipe.append(k.tube("RoofBlue", pts, [.8] * 6, n=8, bevel=0, smooth=True))
    pipe.append(box("RoofBlue", 0, -11.9, 0, 1.8, 1.8, 1.4, bevel=.2))
    pipe.append(box("ContainerYellow", 0, -11.9, 1.4, 2.0, 2.0, .6, bevel=.15))
    at_angle(pipe, -51)
    # frente: gota, OIL e placa de aviso (contornos curvados na parede)
    ang = [math.radians(a) for a in range(25, -206, -15)]
    drop = [(0, 2.35)] + [(.8 * math.cos(a), .8 + .8 * math.sin(a)) for a in ang]
    y0 = -(R + .3)
    parts = [k.shape("ToyDark", [[(x, z + 10.0) for x, z in drop]], y0, .35, bevel=0)]
    zt, hh = 7.5, 1.9
    letters = [
        [rr_pts(-1.9, zt, 1.4, hh, .4, 2), rr_pts(-1.9, zt + .4, .5, hh - .8, .1, 1)],
        [[(-.65 + dx, zt + dz) for dx, dz in ((0, 0), (.5, 0), (.5, hh), (0, hh))]],
        [[(.55 + dx, zt + dz) for dx, dz in ((0, 0), (1.2, 0), (1.2, .5), (.5, .5), (.5, hh), (0, hh))]],
    ]
    for outlines in letters:
        parts.append(k.shape("ToyDark", outlines, y0, .35, bevel=0))
    parts.append(k.shape("ContainerYellow", [[(-2.3, 3.0), (2.3, 3.0), (2.3, 4.6), (-2.3, 4.6)]], y0, .3, bevel=0))
    for i in range(3):
        x = -1.9 + i * 1.3
        parts.append(k.shape("ToyDark", [[(x, 3.0), (x + .55, 3.0), (x + 1.15, 4.6), (x + .6, 4.6)]], y0 - .05, .3, bevel=0))
    for o in parts:
        wrap(o, R)
    return k.finish("OilTank")


# ---------- 20. Crane (guindaste amarelo de pórtico, cabine, lança com faixa azul e gancho) ----------
def crane():
    k.begin()
    # medidas dos blocos do Crane: pernas em x +-6 e y +-4, convés a 22 de altura, lança de 30 para a frente
    LX, LY, DZ = 5.8, 3.9, 22.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("ContainerYellow", sx * LX, sy * LY, 1.0, 2.0, 2.0, DZ - 1.0, bevel=.25)
            box("PlaneFlap", sx * LX, sy * LY, 0, 2.8, 2.8, 1.2, bevel=.3, seg=2)
    box("ContainerYellow", 0, 0, DZ, 13.2, 9.8, 2.0, bevel=.3, seg=2)
    # cabine no canto de trás à esquerda: paredes creme, teto amarelo com caixa cinza
    CX, CY = -3.4, 1.6
    box("WallWhite", CX, CY, DZ + 2, 5.2, 5.2, 3.0, bevel=.2)
    box("ContainerYellow", CX, CY, DZ + 5.0, 6.4, 6.4, .9, bevel=.25)
    box("PlaneFlap", CX - .6, CY - .4, DZ + 5.9, 2.4, 2.0, .8, bevel=.15)
    fl, ff = face("left", CX - 2.6, CY), face("front", CY - 2.6, CX)
    for s in (-1.3, 1.3):
        frect("RoofBlue", fl, s, DZ + 2.6, 2.0, 1.7, -.05, .3, bevel=.05)
        frect("TruckCab", fl, s, DZ + 2.8, 1.5, 1.3, .25, .4, bevel=.03)
    frect("RoofBlue", ff, 0, DZ + 2.6, 2.0, 1.7, -.05, .3, bevel=.05)
    frect("TruckCab", ff, 0, DZ + 2.8, 1.5, 1.3, .25, .4, bevel=.03)
    # lança: viga amarela com faixa azul nos dois lados, tampa na ponta e carrinho azul com o gancho
    BX, BZ, BW = 1.1, DZ + 2.3, 4.0
    box("ContainerYellow", BX, -10.0, BZ, BW, 30.0, 2.8, bevel=.3, seg=2)
    box("ContainerYellow", BX, -24.9, BZ + .4, 3.0, .3, 2.0, bevel=.1)
    for s in (-1, 1):
        box("RoofBlue", BX + s * (BW / 2 + .02), -10.5, BZ + .8, .2, 26.0, 1.0, bevel=.05)
    TY = -21.0
    box("RoofBlue", BX, TY, BZ - 2.0, 4.4, 3.4, 2.4, bevel=.3, seg=2)
    for s in (-.8, .8):
        box("ToyDark", BX + s, TY, BZ - 6.2, .5, .5, 4.4, bevel=.08)
    box("ToyDark", BX, TY, BZ - 9.0, 2.6, 2.2, 2.8, bevel=.2)
    for yy in (TY - 1.12, TY + 1.12):
        f = face("front", yy) if yy < TY else face("back", yy, 2 * BX)
        for s0 in (-1.1, .1):
            fpoly("ContainerYellow", f, [(BX + s0, BZ - 8.7), (BX + s0 + .6, BZ - 8.7), (BX + s0 + 1.2, BZ - 6.5), (BX + s0 + .6, BZ - 6.5)], -.02, .06, bevel=0)
    hook = [(BX + x, TY, BZ - 9.0 + z) for x, z in ((0, 0), (0, -1.0), (.1, -2.2), (.8, -3.1), (1.6, -2.7), (1.7, -1.9))]
    k.tube("ContainerYellow", hook, [.4] * len(hook), n=8, bevel=0, smooth=True)
    return k.finish("Crane")


# ---------- 21. ApartmentTall (prédio alto de 9 andares: paredes creme, pilares cinza, janelas duplas, teto vermelho) ----------
def apartment_tall():
    k.begin()
    # medidas dos blocos do ApartmentTall: 20 x 16, 9 andares de 4,6, topo em ~46
    HW, HD, FH, N, Z0 = 8.6, 6.6, 4.6, 9, 1.0
    ztop = Z0 + N * FH
    box("Steel", 0, 0, 0, 19.6, 15.6, 1.1, bevel=.2)
    box("HouseWall", 0, 0, Z0, 2 * HW, 2 * HD, N * FH, bevel=.2)
    for i in range(1, N):
        box("WallWhite", 0, 0, Z0 + i * FH - .25, 2 * HW + .5, 2 * HD + .5, .5, bevel=.15)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("Steel", sx * (HW - .6), sy * (HD - .6), Z0, 1.9, 1.9, N * FH, bevel=.2)
        for i in (1, 3, 5, 7):
            box("ContainerYellow", sx * (HW - .6), -(HD + .45), Z0 + i * FH + 1.4, .7, .25, 1.1, bevel=.08)
    # teto: aba vermelha em volta, piso cinza, máquinas, ventiladores e antena
    OW, OD = HW + .4, HD + .4
    box("PlaneFlap", 0, 0, ztop, 2 * OW - 1.0, 2 * OD - 1.0, .6, bevel=.05)
    for y in (-1, 1):
        box("ToyRed", 0, y * (OD - .55), ztop, 2 * OW, 1.1, 1.1, bevel=.2)
    for x in (-1, 1):
        box("ToyRed", x * (OW - .55), 0, ztop, 1.1, 2 * OD - 2.2, 1.1, bevel=.2)
    box("Steel", -3.4, 1.6, ztop + .6, 5.2, 3.2, 2.0, bevel=.2)
    for x in (3.4, 6.0):
        box("Steel", x, 1.4, ztop + .6, 2.4, 2.4, 1.0, bevel=.15)
        box("ToyDark", x, 1.4, ztop + 1.55, 1.7, 1.7, .12, bevel=0)
    box("Steel", -6.2, -3.2, ztop + .6, .25, .25, 3.0, bevel=0)
    box("ToyRed", -6.2, -3.2, ztop + 3.5, .5, .5, .5, bevel=.05)

    def win(f, s, z0, w, h, dbl):
        frect("Steel", f, s, z0, w, h, -.05, .3, bevel=0)
        if dbl:
            for sg in (-1, 1):
                frect("TruckCab", f, s + sg * w / 4, z0 + .2, w / 2 - .3, h - .4, .25, .4, bevel=0)
        else:
            frect("TruckCab", f, s, z0 + .2, w - .4, h - .4, .25, .4, bevel=0)

    fd, bd = face("front", -HD), face("back", HD)
    for i in range(N):
        wz = Z0 + i * FH + 1.2
        for s, w in ((-4.7, 3.6), (0, 5.4), (4.7, 3.6)):
            if not (i == 0 and s == 0):
                win(fd, s, wz, w, 2.3, True)
            win(bd, s, wz, w, 2.3, False)
        for kind, plane in (("left", -HW), ("right", HW)):
            for c in (-2.8, 2.8):
                win(face(kind, plane, c), 0, wz, 4.2, 2.3, False)
    # entrada: marquise cinza, porta dupla de vidro e canteiros com arbustos
    box("Steel", 0, -(HD + .9), Z0 + 3.1, 6.0, 2.0, .6, bevel=.15)
    frect("Steel", fd, 0, Z0, 4.4, 3.0, -.05, .3, bevel=0)
    for sg in (-1, 1):
        frect("TruckCab", fd, sg * 1.0, Z0, 1.8, 2.8, .25, .4, bevel=0)
    for sx in (-1, 1):
        box("WallWhite", sx * 5.8, -(HD + .9), Z0, 3.4, 1.3, .6, bevel=.1)
        for j in (-1, 0, 1):
            box("Leaves", sx * 5.8 + j * 1.05, -(HD + .9), Z0 + .6, .95, .95, .9, bevel=.15)
    return k.finish("ApartmentTall")


# ---------- 22. RedTower (torre de escritórios de 10 andares: faixas e pilares neutros, cornija vermelha, ar-condicionado) ----------
def tower_window(f, s, z0, w, h, stripe=True):
    frect("Steel", f, s, z0 - .25, w + .5, h + .5, -.05, .18, bevel=0)
    frect("TruckCab", f, s, z0, w, h, .1, .22, bevel=0)
    if stripe:
        a, q = s - .15 * w, min(h * .25, w * .2)
        fpoly("Glass", f, [(a - q, z0 + .3), (a - q + .5, z0 + .3), (a + q + .5, z0 + h - .3), (a + q, z0 + h - .3)], .22, .26, bevel=0)


def red_tower():
    k.begin()
    # medidas dos blocos do RedTower: base 18 x 18, corpo 14,6 x 14,6 com 10 andares de 5,6, topo em ~63
    HW = HD = 7.3
    Z0, FH, N = 2.0, 5.6, 10
    ztop = Z0 + N * FH
    box("PlaneFlap", 0, 0, 0, 17.4, 17.0, Z0, bevel=.3, seg=2)
    box("HouseWall", 0, 0, Z0, 2 * HW, 2 * HD, N * FH, bevel=.25)
    for i in range(1, N):
        box("WallWhite", 0, 0, Z0 + i * FH - .35, 2 * HW + .7, 2 * HD + .7, .7, bevel=.12)
    # pilares dos cantos, neutros, com luzes amarelas na frente
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("PlaneFlap", sx * (HW - .1), sy * (HD - .1), Z0, 2.0, 2.0, N * FH, bevel=.15)
    for sx in (-1, 1):
        for i in range(N // 2):
            box("ContainerYellow", sx * (HW - .1), -HD - .1, Z0 + 3.2 + i * 2 * FH, .7, .5, 1.5, bevel=0)
    # cornija vermelha com muretas em volta do terraço
    box("ToyRed", 0, 0, ztop, 2 * HW + 1.5, 2 * HD + 1.5, 1.5, bevel=.25, seg=2)
    box("PlaneFlap", 0, 0, ztop + 1.4, 2 * HW - .6, 2 * HD - .6, .25, bevel=0)
    rw = HW + .75
    for y in (-rw + .3, rw - .3):
        box("ToyRed", 0, y, ztop + 1.4, 2 * rw, .6, 1.1, bevel=.1)
    for x in (-rw + .3, rw - .3):
        box("ToyRed", x, 0, ztop + 1.4, .6, 2 * rw - 1.2, 1.1, bevel=.1)
    # terraço: caixa de ar-condicionado com grade e cano, 2 ventiladores e antena
    box("PlaneFlap", -2.6, 3.0, ztop + 1.6, 5.0, 3.4, 2.2, bevel=.2)
    for j in range(4):
        box("ToyDark", -3.6, 3.0 - 1.72, ztop + 2.0 + j * .4, 2.2, .12, .16, bevel=0)
    for fx in (3.2, 5.6):
        box("PlaneFlap", fx, 3.2, ztop + 1.6, 2.2, 2.2, .9, bevel=.15)
        box("ToyDark", fx, 3.2, ztop + 2.45, 1.6, 1.6, .15, bevel=0)
    k.tube("PlaneFlap", [(-1.0, 3.0, ztop + 2.4), (-1.0, 3.0, ztop + 3.4), (.4, 3.0, ztop + 3.4), (.4, 3.0, ztop + 1.8)], [.35] * 4, n=6, bevel=0, smooth=True)
    box("ToyDark", -5.2, 4.8, ztop + 1.6, .15, .15, 2.2, bevel=0)
    box("ToyRed", -5.2, 4.8, ztop + 3.7, .45, .45, .45, bevel=.08)
    # janelas: 3 na frente e atrás (térreo: só as duas dos lados da porta), 1 estreita em cada lado
    for i in range(N):
        wz = Z0 + i * FH + 1.5
        cols = (-5.1, 5.1) if i == 0 else (-4.4, 0, 4.4)
        for sx in cols:
            tower_window(face("front", -HD), sx, wz, 3.0 if sx else 3.6, 2.8)
            tower_window(face("back", HD), sx, wz, 3.0 if sx else 3.6, 2.8, stripe=False)
        for kind, plane in (("left", -HW), ("right", HW)):
            tower_window(face(kind, plane), 0, wz, 3.2, 2.8, stripe=i % 2 == 0)
    # entrada: porta dupla azul, marquise neutra, degrau e canteiros com arbustos
    fd = face("front", -HD)
    frect("PaleSteel", fd, 0, Z0, 3.6, 3.7, -.05, .3, bevel=0)
    frect("TruckCab", fd, 0, Z0 + .1, 3.2, 3.4, .25, .4, bevel=0)
    frect("PaleSteel", fd, 0, Z0 + .1, .12, 3.4, .4, .5, bevel=0)
    box("PlaneFlap", 0, -HD - 1.0, Z0 + 4.0, 6.2, 2.2, .7, bevel=.15)
    box("PlaneFlap", 0, -HD - 1.0, 0, 6.0, 2.2, Z0 + .2, bevel=.1)
    for sx in (-1, 1):
        box("WallWhite", sx * 5.6, -HD - .9, Z0, 4.4, 1.5, .7, bevel=.08)
        for j in range(3):
            box("Leaves", sx * 5.6 + (j - 1) * 1.35, -HD - .9, Z0 + .7, 1.1, 1.1, 1.0, bevel=.18)
    return k.finish("RedTower")


# ---------- 22b. GlassTower (torre de vidro azul de 14 andares: lajes creme arredondadas, caixa vermelha no teto) ----------
def glass_tower():
    k.begin()
    # medidas dos blocos do GlassTower: base 22 x 22, topo em ~77
    HW, HD = 9.0, 8.0
    Z0, FH0, FH, N = 1.0, 5.0, 4.6, 14
    zg = Z0 + FH0  # topo do térreo
    ztop = zg + N * FH
    # calçada cinza e térreo creme
    box("PlaneFlap", 0, 0, 0, 2 * HW + 3.6, 2 * HD + 5.0, Z0, bevel=.25)
    box("WallWhite", 0, 0, Z0, 2 * HW + 1.0, 2 * HD + 1.0, FH0, bevel=.3, seg=2)
    # corpo de vidro azul + lajes creme arredondadas em cada andar
    box("ToyCyan", 0, 0, zg, 2 * HW, 2 * HD, N * FH, bevel=.08)
    for i in range(N):
        box("WallWhite", 0, 0, zg + i * FH - .1, 2 * HW + 1.6, 2 * HD + 1.6, 1.0, bevel=.3, seg=2)
    # divisórias verticais finas: 4 na frente e atrás, 2 em cada lado
    for i in range(N):
        wz = zg + i * FH + 1.0
        h = FH - 1.4
        for x in (-5.4, -1.8, 1.8, 5.4):
            box("WallWhite", x, -HD - .05, wz, .28, .3, h, bevel=0)
            box("WallWhite", x, HD + .05, wz, .28, .3, h, bevel=0)
        for sx in (-1, 1):
            for c in (-2.67, 2.67):
                box("WallWhite", sx * (HW + .05), c, wz, .3, .28, h, bevel=0)
    # teto: laje maior, piso cinza, caixa vermelha e 2 ar-condicionados
    box("WallWhite", 0, 0, ztop, 2 * HW + 2.2, 2 * HD + 2.2, 1.6, bevel=.35, seg=2)
    box("PlaneFlap", 0, 0, ztop + 1.5, 2 * HW + 0.2, 2 * HD + 0.2, .2, bevel=0)
    box("ToyRed", 0, .3, ztop + 1.6, 11.0, 7.8, 4.5, bevel=.7, seg=3)
    for sx in (-1, 1):
        box("PlaneFlap", sx * 7.6, 5.2, ztop + 1.6, 2.2, 1.9, 1.1, bevel=.1)
        for j in range(3):
            box("ToyDark", sx * 7.6, 4.2, ztop + 1.95 + j * .27, 1.6, .08, .1, bevel=0)
    # térreo: janelas laterais, porta dupla azul, marquise vermelha, luminárias e canteiros
    fg = face("front", -HD - .5)
    for sx in (-6.3, 6.3):
        frect("PlaneFlap", fg, sx, Z0 + .9, 2.6, 2.8, -.05, .3, bevel=0)
        frect("TruckCab", fg, sx, Z0 + 1.05, 2.3, 2.5, .25, .4, bevel=0)
    frect("PlaneFlap", fg, 0, Z0, 3.6, 3.7, -.05, .3, bevel=0)
    for sg in (-1, 1):
        frect("TruckCab", fg, sg * .85, Z0, 1.6, 3.5, .25, .4, bevel=0)
    box("ToyRed", 0, -HD - 1.6, Z0 + 3.9, 5.6, 2.2, .7, bevel=.15)
    for sx in (-1, 1):
        box("ContainerYellow", sx * 2.5, -HD - 1.0, Z0 + 1.6, .4, .3, 1.1, bevel=.05)
        box("WallWhite", sx * 6.9, -HD - 1.6, Z0, 3.2, 1.3, .7, bevel=.1)
        for j in (-1, 0, 1):
            box("Leaves", sx * 6.9 + j * 1.0, -HD - 1.6, Z0 + .7, .95, .95, .95, bevel=.18)
    return k.finish("GlassTower")


# ---------- 23. Stadium (estádio azul, maior que o de blocos: ~106 x 74 x 40; frente para -Y) ----------
def rr(a, b, r, n=5):
    pts = []
    for cx, cy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            t = math.radians(a0 + 90 * i / n)
            pts.append(((a - r) * cx + r * math.cos(t), (b - r) * cy + r * math.sin(t)))
    return pts


def band(role, out, inn, z0, z1, **kw):
    n = len(out)
    v = [(x, y, z0) for x, y in out] + [(x, y, z1) for x, y in out] + [(x, y, z1) for x, y in inn] + [(x, y, z0) for x, y in inn]
    f = []
    for i in range(n):
        j = (i + 1) % n
        f += [(i, j, n + j, n + i), (n + i, n + j, 2 * n + j, 2 * n + i), (2 * n + i, 2 * n + j, 3 * n + j, 3 * n + i), (3 * n + i, 3 * n + j, j, i)]
    return k.obj(role, v, f, **kw)


def rbox(role, cx, cy, cz, sx, sy, sz, d, tilt=0.0):
    # caixa girada: eixo `sy` aponta para d (dx, dy), inclinada para baixo em `tilt`
    u = (-d[1], d[0])
    c, s_ = math.cos(tilt), math.sin(tilt)

    def pt(lx, ly, lz):
        ly, lz = ly * c + lz * s_, -ly * s_ + lz * c
        return (cx + u[0] * lx + d[0] * ly, cy + u[1] * lx + d[1] * ly, cz + lz)
    ring = lambda lz: [pt(lx, ly, lz) for lx, ly in ((-sx / 2, -sy / 2), (sx / 2, -sy / 2), (sx / 2, sy / 2), (-sx / 2, sy / 2))]
    return loft(role, [ring(-sz / 2), ring(sz / 2)], bevel=0)


def stadium():
    k.begin()
    A, B = 52.0, 36.0
    TA = [48 - 3.0 * i for i in range(7)]
    TB = [33 - 2.2 * i for i in range(7)]
    TR = [max(13 - 2.0 * i, 2.0) for i in range(7)]
    TZ = [14 - 1.9 * i for i in range(6)]
    # base e fachada em duas faixas, cornija de cima e arquibancadas em degraus
    loft("PlaneFlap", [[(x, y, z) for x, y in rr(A + 1.5, B + 1.5, 17.5)] for z in (0, 1.2)], bevel=0)
    band("WallWhite", rr(A, B, 16), rr(TA[0], TB[0], TR[0]), 1.2, 16, bevel=0)
    band("PlaneFlap", rr(A + 1, B + 1, 17), rr(46, 30, 10), 16, 19, bevel=.2)
    for i in range(6):
        band("ToyBlue" if i % 2 == 0 else "ToyBlueDark", rr(TA[i], TB[i], TR[i]), rr(TA[i + 1], TB[i + 1], TR[i + 1]), 1.2, TZ[i], bevel=0)
    # escadas (degraus brancos) nas laterais e nas pontas
    for i in range(6):
        for s in (1, -1):
            for x in (-20, -10, 0, 10, 20):
                box("WallWhite", x, s * (TB[i] + TB[i + 1]) / 2, 1.4, 2.2, TB[i] - TB[i + 1] + .7, TZ[i] + .4 - 1.4, bevel=0)
            for y in (-10, 0, 10):
                box("WallWhite", s * (TA[i] + TA[i + 1]) / 2, y, 1.4, TA[i] - TA[i + 1] + .7, 2.2, TZ[i] + .4 - 1.4, bevel=0)
    # campo, muretas e marcações
    PA, PB = TA[6], TB[6]
    box("Leaves", 0, 0, 0, 2 * PA, 2 * PB, 2.0, bevel=0)
    band("WallWhite", rr(PA + .4, PB + .4, 2), rr(PA - .8, PB - .8, 1.2), 0, 3.0, bevel=0)
    lx, ly = PA - 2.5, PB - 2.5
    for sx, sy, w, h in ((0, ly, 2 * lx, .5), (0, -ly, 2 * lx, .5), (lx, 0, .5, 2 * ly), (-lx, 0, .5, 2 * ly), (0, 0, .5, 2 * ly)):
        box("WallWhite", sx, sy, 2.0, w, h, .1, bevel=0)
    circ = lambda r: [(r * math.cos(2 * math.pi * i / 16), r * math.sin(2 * math.pi * i / 16)) for i in range(16)]
    band("WallWhite", circ(6.2), circ(5.7), 2.0, 2.1, bevel=0)
    for s in (1, -1):
        box("WallWhite", s * (lx - 5.5), 7, 2.0, 11, .5, .1, bevel=0)
        box("WallWhite", s * (lx - 5.5), -7, 2.0, 11, .5, .1, bevel=0)
        box("WallWhite", s * (lx - 11), 0, 2.0, .5, 14.5, .1, bevel=0)
        box("Steel", s * (lx + .6), 0, 2.0, .5, 5, 2.2, bevel=0)
    # luzes ao longo da cornija
    for x in (-36, -24, -12, 0, 12, 24, 36):
        for s in (1, -1):
            box("Light", x, s * 29.7, 16.4, 3.4, .5, .7, bevel=0)
    # fachada: pilastras azuis, janelas azuis, entrada com marquise
    for s in (1, -1):
        for x in (-32, -15, 15, 32):
            box("ToyBlue", x, s * (B + .2), 1.2, 4, 2.4, 15.5, bevel=0)
        # janelas: moldura cinza, vidro azul, divisórias e peitoril branco
        for xc, w in ((23.5, 10), (38, 7)):
            for sx in (-1, 1):
                for z in (5.4, 10.6):
                    cx, cy = sx * xc, s * (B + .1)
                    box("PlaneFlap", cx, cy, z - .5, w + 1.0, .5, 5.0, bevel=0)
                    box("TruckCab", cx, s * (B + .4), z, w, .3, 4.0, bevel=0)
                    for m in ((0,) if w < 9 else (-w / 6, w / 6)):
                        box("PlaneFlap", cx + m, s * (B + .55), z, .45, .35, 4.0, bevel=0)
                    box("PlaneFlap", cx, s * (B + .55), z + 1.85, w, .35, .4, bevel=0)
                    box("WallWhite", cx, s * (B + .45), z - .95, w + 1.8, 1.0, .45, bevel=0)
    # entrada: porta dupla de vidro com moldura, bandeira em cima, marquise azul sobre duas colunas, escada e luminárias
    box("PlaneFlap", 0, -(B + .15), 1.2, 14.0, .6, 10.6, bevel=0)
    for sx in (-1, 1):
        box("TruckCab", sx * 3.0, -(B + .55), 1.5, 5.6, .3, 7.4, bevel=0)
        box("ToyYellow", sx * 0.9, -(B + .85), 3.6, .35, .35, 2.6, bevel=0)
    box("PlaneFlap", 0, -(B + .65), 1.5, .5, .35, 7.4, bevel=0)
    box("PlaneFlap", 0, -(B + .55), 9.1, 13.0, .5, .4, bevel=0)
    box("TruckCab", 0, -(B + .55), 9.5, 12.4, .3, 1.8, bevel=0)
    box("ToyBlue", 0, -(B + 1.8), 11.6, 26, 4.6, 2.2, bevel=0)
    box("WallWhite", 0, -(B + 1.8), 13.8, 26.6, 5.0, .6, bevel=0)
    for sx in (-1, 1):
        box("ToyBlue", sx * 11.6, -(B + 3.4), .6, 1.6, 1.6, 11.0, bevel=0)
        box("Light", sx * 8.3, -(B + .3), 5.6, .7, .5, 1.8, bevel=0)
    box("WallWhite", 0, -(B + 3.6), 0, 24, 5, .6, bevel=0)
    box("WallWhite", 0, -(B + 2.8), 0, 20, 3.4, 1.0, bevel=0)
    box("WallWhite", 0, -(B + 1.8), 0, 16, 3.6, 1.4, bevel=0)
    for sx in (-1, 1):
        box("WallWhite", sx * 21, -(B + 2.2), 1.2, 9, 3, 1.4, bevel=0)
        for j in (-1, 0, 1):
            box("Leaves", sx * 21 + j * 2.8, -(B + 2.2), 2.6, 2.4, 2.4, 1.6, bevel=0)
    ball = [(2.6 * math.cos(2 * math.pi * i / 10), 2.6 * math.sin(2 * math.pi * i / 10)) for i in range(10)]
    prism("WallWhite", [(x, 15.0 + z) for x, z in ball], -(B + 3.7), -(B + 3.4), "y", bevel=0)
    prism("ToyDark", [(x * .5, 15.0 + z * .5) for x, z in ball], -(B + 3.75), -(B + 3.3), "y", bevel=0)
    # placar atrás, sobre a cornija
    for x in (-8.5, 8.5):
        box("Steel", x, 33.5, 19, 2.2, 2.2, 3.5, bevel=.1)
    box("PlaneFlap", 0, 33.5, 22, 25, 2.6, 9.4, bevel=.2)
    box("ToyDark", 0, 32.1, 23.2, 21.6, .4, 7, bevel=0)
    prism("WallWhite", [(x * 1.3, 26.7 + z * 1.3) for x, z in ball], 31.4, 31.7, "y", bevel=0)
    prism("ToyDark", [(x * .55, 26.7 + z * .55) for x, z in ball], 31.3, 31.6, "y", bevel=0)
    box("ToyBlue", -12, 33.5, 22, 3.2, 2.9, 9.4, bevel=.1)
    box("ToyBlue", 12, 33.5, 22, 3.2, 2.9, 9.4, bevel=.1)
    # 4 torres de luz nos cantos
    for sx in (-1, 1):
        for sy in (-1, 1):
            px, py = sx * 45, sy * 30
            box("Steel", px, py, 15, 2.4, 2.4, 22, top=.8, bevel=0)
            # cabeça virada para o centro do campo, inclinada para baixo
            n = math.hypot(px, py)
            d = (-px / n, -py / n)
            hz = 39.1
            rbox("PlaneFlap", px, py, hz, 8.5, 2.6, 6.2, d, .25)
            rbox("Light", px + d[0] * 1.6, py + d[1] * 1.6, hz - .1, 7.2, .5, 4.8, d, .25)
            for j in (-1, 1):
                rbox("ToyDark", px + d[0] * 1.9 - d[1] * j * 1.8, py + d[1] * 1.9 + d[0] * j * 1.8, hz - .1, .35, .3, 4.4, d, .25)
    return k.finish("Stadium")


# ---------- 22c. Skyscraper (torre fina de vidro azul: 30 andares, lajes creme, caixa cinza-azulada e antena no teto) ----------
def slim_tower(name, HW, N, FH, S):
    # HW = meia largura do vidro, N = andares, FH = altura do andar, S = escala dos detalhes (1 = Skyscraper)
    k.begin()
    HD = HW
    Z0, FH0 = 1.5 * S, 7.0 * S
    zg = Z0 + FH0
    ztop = zg + N * FH
    box("WallWhite", 0, 0, 0, 2 * HW + 4.4 * S, 2 * HD + 4.4 * S, Z0, bevel=.5 * S, seg=2)  # base
    box("WallWhite", 0, 0, Z0, 2 * HW + 1.0 * S, 2 * HD + 1.0 * S, FH0, bevel=.4 * S, seg=2)  # térreo
    box("ToyCyan", 0, 0, zg, 2 * HW, 2 * HD, N * FH, bevel=.1)  # vidro
    for i in range(N):
        box("WallWhite", 0, 0, zg + i * FH - .1, 2 * HW + 1.8 * S, 2 * HD + 1.8 * S, 1.2 * S, bevel=.4 * S, seg=1)
    # divisórias: 4 na frente e atrás, 2 em cada lado; uma peça só por coluna (as lajes cobrem o resto)
    wz, h = zg + 1.0 * S, N * FH - 1.0 * S
    for x in (-.6 * HW, -.2 * HW, .2 * HW, .6 * HW):
        box("WallWhite", x, -HD - .05, wz, .36 * S, .4 * S, h, bevel=0)
        box("WallWhite", x, HD + .05, wz, .36 * S, .4 * S, h, bevel=0)
    for sx in (-1, 1):
        for c in (-HW / 3, HW / 3):
            box("WallWhite", sx * (HW + .05), c, wz, .4 * S, .36 * S, h, bevel=0)
    # teto: laje, caixa cinza-azulada com grade, antena com bolinha vermelha
    box("WallWhite", 0, 0, ztop, 2 * HW + 2.6 * S, 2 * HD + 2.6 * S, 2.0 * S, bevel=.5 * S, seg=2)
    box("ToyMetal", 0, 0, ztop + 2.0 * S, 15.0 * S, 13.0 * S, 6.0 * S, bevel=1.0 * S, seg=3)
    for j in range(4):
        box("ToyDark", 0, -6.55 * S, ztop + (3.4 + j * .7) * S, 7.0 * S, .15, .3 * S, bevel=0)
    box("ToyDark", 3.0 * S, 3.0 * S, ztop + 8.0 * S, 1.4 * S, 1.4 * S, 14.0 * S, bevel=.3 * S)
    box("ToyRed", 3.0 * S, 3.0 * S, ztop + 22.0 * S, 2.4 * S, 2.4 * S, 2.4 * S, bevel=1.0 * S, seg=3)
    # térreo: janelas laterais, porta dupla com moldura creme, marquise azul, luminárias
    fg = face("front", -HD - .5)
    for sx in (-.63 * HW, .63 * HW):
        frect("WallWhite", fg, sx, Z0 + 1.0 * S, 4.4 * S, 4.6 * S, -.05, .3, bevel=0)
        frect("TruckCab", fg, sx, Z0 + 1.2 * S, 3.9 * S, 4.1 * S, .25, .4, bevel=0)
    frect("WallWhite", fg, 0, Z0, 6.4 * S, 6.2 * S, -.05, .3, bevel=0)
    for sg in (-1, 1):
        frect("TruckCab", fg, sg * 1.5 * S, Z0, 2.9 * S, 5.8 * S, .25, .4, bevel=0)
    box("ToyBlue", 0, -HD - 2.2 * S, Z0 + 6.4 * S, 9.6 * S, 3.6 * S, 1.0 * S, bevel=.25 * S)
    for j in (-1, 0, 1):
        box("Light", j * 2.8 * S, -HD - 2.6 * S, Z0 + 6.3 * S, .8 * S, .8 * S, .3, bevel=.15)
    return k.finish(name)


def skyscraper():
    return slim_tower("Skyscraper", 15.0, 30, 5.3, 1.0)  # base ~34, topo ~175 + antena


def office_tower():
    # medidas do OfficeTower de blocos: base 22, topo ~71 + antena
    return slim_tower("OfficeTower", 8.5, 14, 4.6, .6)


# ---------- 22d. ClockTower (torre vermelha com relógio nos 4 lados, telhado marrom em degraus e bola amarela) ----------
def clock_tower():
    k.begin()
    # medidas dos blocos do ClockTower: base 20 x 20, topo em ~68
    H = 7.0  # meia largura do corpo vermelho
    box("PlaneFlap", 0, 0, 0, 20.0, 20.0, 1.6, bevel=.45, seg=1)
    box("WallWhite", 0, 0, 1.6, 16.6, 16.6, 3.6, bevel=.4, seg=1)
    box("ToyRed", 0, 0, 1.6, 2 * H, 2 * H, 36.4, bevel=.2)
    box("WallWhite", 0, 0, 38.0, 17.0, 17.0, 1.9, bevel=.5, seg=1)
    box("WallWhite", 0, 0, 39.9, 14.4, 14.4, 12.0, bevel=.35, seg=1)
    box("WallWhite", 0, 0, 51.8, 17.0, 17.0, 1.7, bevel=.5, seg=1)
    box("WallWhite", 0, 0, 53.5, 14.4, 14.4, 4.0, bevel=.3, seg=1)
    box("WallWhite", 0, 0, 57.5, 17.0, 17.0, 1.7, bevel=.5, seg=1)
    for i, w in enumerate((16.0, 12.0, 8.0)):
        box("RoofBrown", 0, 0, 59.2 + i * 2.2, w, w, 2.2, bevel=.4, seg=1)
    box("ContainerYellow", 0, 0, 65.8, 2.8, 2.8, 2.8, bevel=1.2, seg=2)

    def circ(s, z, r, n=20):
        return [(s + r * math.cos(2 * math.pi * i / n), z + r * math.sin(2 * math.pi * i / n)) for i in range(n)]

    def hand(zc, ang, ln, wd):
        a = math.radians(ang)
        d = (math.sin(a), math.cos(a))
        p = (d[1], -d[0])
        t0, t1 = -.5, ln
        return [(t0 * d[0] + wd / 2 * p[0], zc + t0 * d[1] + wd / 2 * p[1]), (t1 * d[0] + wd / 2 * p[0], zc + t1 * d[1] + wd / 2 * p[1]),
                (t1 * d[0] - wd / 2 * p[0], zc + t1 * d[1] - wd / 2 * p[1]), (t0 * d[0] - wd / 2 * p[0], zc + t0 * d[1] - wd / 2 * p[1])]

    faces = (face("front", -H - .5), face("back", H + .5), face("left", -H - .5), face("right", H + .5))
    bodies = (7.2 + .5, 7.2 + .5)
    # janelas do corpo vermelho: 4 por lado
    for f in faces:
        for zw in (12.5, 19.0, 25.5, 32.0):
            frect("TruckCab", f, 0 if f is not faces[0] else 0, zw, 3.4, 4.6, -.05, .3, bevel=0)
    # relógios nos 4 lados do bloco branco
    zc = 45.9
    cf = (face("front", -7.2 - .5), face("back", 7.2 + .5), face("left", -7.2 - .5), face("right", 7.2 + .5))
    for f in cf:
        fpoly("ContainerYellow", f, circ(0, zc, 4.7), -.05, .5, bevel=0)
        fpoly("WallWhite", f, circ(0, zc, 3.85), -.05, .7, bevel=0)
        for ang in (0, 90, 180, 270):
            s0, z0 = 3.0 * math.sin(math.radians(ang)), zc + 3.0 * math.cos(math.radians(ang))
            frect("TowerNavy", f, s0, z0 - .35, .5 if ang in (0, 180) else .9, .9 if ang in (0, 180) else .5, .6, .95, bevel=0)
        fpoly("TowerNavy", f, hand(zc, -50, 2.7, .55), .6, 1.0, bevel=0)
        fpoly("TowerNavy", f, hand(zc, 52, 3.4, .45), .6, 1.15, bevel=0)
        fpoly("ContainerYellow", f, circ(0, zc, .65, 8), .6, 1.3, bevel=0)
    # janelas do andar de cima: 3 na frente/trás, 2 nos lados
    for f, xs in zip(cf, ((-3.6, 0, 3.6), (-3.6, 0, 3.6), (-2.6, 2.6), (-2.6, 2.6))):
        for sx in xs:
            frect("TruckCab", f, sx, 54.3, 2.2, 2.2, -.05, .3, bevel=0)
    # porta em arco com moldura branca e maçanetas
    fg = face("front", -H - .5)
    fpoly("WallWhite", fg, arch_pts(0, 1.6, 6.0, 8.0), -.1, .65, bevel=.05)
    fpoly("ToyBlue", fg, arch_pts(0, 1.6, 4.0, 6.2), -.1, .85, bevel=0)
    for sg in (-1, 1):
        frect("ContainerYellow", fg, sg * .6, 3.8, .5, 1.5, .85, 1.1, bevel=.05)
    return k.finish("ClockTower")


# ---------- 22e. Tower (torre de 12 andares: lajes e colunas brancas grossas, vidro azul, telhado terracota em 2 degraus e antena) ----------
def tower():
    k.begin()
    # medidas dos blocos do Tower: base 26 x 26, topo em ~96
    W, GW = 22.4, 21.0
    N, FH, Z0 = 12, 6.2, 1.8
    ztop = Z0 + N * FH

    def ring(w, z):
        return [(-w / 2, -w / 2, z), (w / 2, -w / 2, z), (w / 2, w / 2, z), (-w / 2, w / 2, z)]

    box("PlaneFlap", 0, 0, 0, 25.6, 25.6, 1.2, bevel=.5, seg=1)  # calçada
    box("Leaves", 0, 0, 1.2, 23.8, 23.8, .5, bevel=.3, seg=1)  # gramado
    box("WallWhite", 0, 0, Z0, 20.2, 20.2, N * FH, bevel=0)  # miolo (tapa as frestas das quinas)
    box("ToyCyan", 0, 0, Z0, GW, GW, N * FH, bevel=.1)  # vidro
    for i in range(N + 1):
        box("WallWhite", 0, 0, Z0 + i * FH - (.2 if i else 0), W, W, 1.7, bevel=.45, seg=1)  # lajes
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("WallWhite", sx * (W / 2 - 1.25), sy * (W / 2 - 1.25), Z0, 2.7, 2.7, N * FH, bevel=0)  # colunas
    # topo: laje grossa e telhado em 2 degraus (afinando) com antena
    box("WallWhite", 0, 0, ztop, W + .6, W + .6, 2.2, bevel=.6, seg=1)
    loft("RoofClay", [ring(16.0, ztop + 2.2), ring(13.4, ztop + 6.6)], bevel=.5)
    loft("RoofClay", [ring(9.6, ztop + 6.6), ring(7.4, ztop + 10.4)], bevel=.4)
    box("Steel", 0, 0, ztop + 10.4, 1.1, 1.1, 14.0, bevel=.25)
    # divisórias finas do vidro: 2 por lado
    for c in (-3.5, 3.5):
        for sg in (-1, 1):
            box("WallWhite", c, sg * (GW / 2 + .1), Z0, .3, .3, N * FH, bevel=0)
            box("WallWhite", sg * (GW / 2 + .1), c, Z0, .3, .3, N * FH, bevel=0)
    # teto: 2 ar-condicionados com grade
    for sx in (-1, 1):
        box("PlaneFlap", sx * 7.0, 6.0, ztop + 2.2, 3.4, 2.6, 1.4, bevel=0)
        for j in range(2):
            box("ToyDark", sx * 7.0, 4.65, ztop + 2.65 + j * .5, 2.4, .1, .14, bevel=0)
    # entrada: moldura, porta dupla vermelha com vidro em cima, marquise, degraus, caminho, canteiros e luminárias
    fg = face("front", -W / 2 - .3)
    frect("WallWhite", fg, 0, Z0 + .5, 6.4, 5.4, -.1, .5, bevel=0)
    frect("TruckCab", fg, 0, Z0 + .5 + 4.4, 5.2, .7, .4, .6, bevel=0)
    for sg in (-1, 1):
        frect("ToyRed", fg, sg * 1.3, Z0 + .5, 2.4, 4.3, .4, .75, bevel=0)
        frect("ContainerYellow", fg, sg * .35, Z0 + 2.2, .3, 1.2, .75, .95, bevel=0)
    box("ToyRed", 0, -W / 2 - 1.1, Z0 + 5.6, 8.4, 2.2, .5, bevel=0)  # marquise
    box("WallWhite", 0, -W / 2 - .7, 1.2, 8.0, 1.4, .8, bevel=0)  # degrau 1
    box("WallWhite", 0, -W / 2 - 1.5, 1.2, 6.4, 1.2, .5, bevel=0)  # degrau 2
    box("PlaneFlap", 0, -W / 2 - 1.7, 1.2, 3.6, 1.2, .55, bevel=0)  # caminho
    for sx in (-1, 1):
        box("WallWhite", sx * 6.2, -W / 2 - .9, 1.2, 3.4, 1.4, .9, bevel=0)  # canteiro
        for j in (-1, 0, 1):
            box("Leaves", sx * 6.2 + j * 1.0, -W / 2 - .9, 2.1, .95, .95, .95, bevel=0)
        box("ContainerYellow", sx * 4.0, -W / 2 - .45, Z0 + 3.3, .45, .45, .9, bevel=0)  # luminária
    return k.finish("Tower")


# ---------- 22f. SpireTower (torre alta em 2 blocos de vidro, cintos cinza com luzes amarelas, coroa e antena com ponta vermelha) ----------
def spire_tower():
    k.begin()
    # medidas dos blocos do SpireTower: base 28 x 28, topo em ~210
    FH = 5.8
    GW1, N1, GW2, N2 = 20.0, 15, 15.0, 12
    z = 8.0

    def sides(hw):
        return (face("front", -hw), face("back", hw), face("left", -hw), face("right", hw))

    def tier(z0, gw, n):
        box("ToyCyan", 0, 0, z0, gw, gw, n * FH, bevel=.08)
        for i in range(n):
            box("WallWhite", 0, 0, z0 + i * FH - .1, gw + 1.4, gw + 1.4, 1.0, bevel=0)
        for sg in (-1, 1):  # uma divisória no meio de cada lado
            box("WallWhite", 0, sg * (gw / 2 + .05), z0, .3, .3, n * FH, bevel=0)
            box("WallWhite", sg * (gw / 2 + .05), 0, z0, .3, .3, n * FH, bevel=0)

    def belt(z0, gw, h):
        bw = gw + 3.0
        box("ToyMetal", 0, 0, z0, bw, bw, h, bevel=.4, seg=1)
        box("Light", 0, 0, z0 + h - .5, bw + .3, bw + .3, .35, bevel=0)  # fio de luz no topo
        for f in sides(bw / 2 + .0):
            for sx in (-1.8, 1.8):
                frect("TruckCab", f, sx, z0 + h * .3, 2.8, h * .42, -.05, .3, bevel=0)
            for sx in (-1, 1):
                frect("Light", f, sx * (bw / 2 - 2.0), z0 + h * .25, .6, h * .5, -.05, .35, bevel=0)

    # calçada, térreo cinza com marquise vermelha, porta e luzes de canto
    box("PlaneFlap", 0, 0, 0, 28.8, 28.8, 1.6, bevel=.6, seg=1)
    box("PlaneFlap", 0, 0, 1.6, 24.0, 24.0, z - 1.6, bevel=.4, seg=1)
    fg = face("front", -12.2)
    frect("WallWhite", fg, 0, 1.6, 6.4, 5.8, -.1, .3, bevel=0)
    frect("TruckCab", fg, 0, 1.6, 5.0, 5.2, .25, .4, bevel=0)
    for sx in (-7.5, 7.5):
        frect("TruckCab", fg, sx, 2.6, 3.4, 3.2, -.05, .3, bevel=0)
    box("ToyRed", 0, -13.2, 7.0, 8.6, 2.2, .8, bevel=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box("Light", sx * 13.4, sy * 13.4, 1.6, .8, .8, .9, bevel=0)
    tier(z, GW1, N1)
    z += N1 * FH
    belt(z, GW1, 6.0)
    z += 6.0
    tier(z, GW2, N2)
    z += N2 * FH
    belt(z, GW2, 5.0)
    z += 5.0
    # coroa escura com anel de luz, antena e ponta vermelha
    box("ToyDark", 0, 0, z, 9.6, 9.6, 4.0, bevel=.4, seg=1)
    box("Light", 0, 0, z + 4.0, 3.2, 3.2, .4, bevel=0)
    box("Steel", 0, 0, z + 4.4, 1.3, 1.3, 26.0, bevel=0)
    box("ToyRed", 0, 0, z + 30.4, 2.0, 2.0, 2.0, bevel=.9, seg=1)
    return k.finish("SpireTower")


# ---------- 22g. Supermarket (mercadinho: telhado vermelho, placa amarela com carrinho, toldos listrados, vitrines e canteiros) ----------
def supermarket():
    k.begin()
    # medidas dos blocos do Supermarket: 33 x 23, telhado em ~9
    YF, YB = -9.0, 10.8  # parede da frente e de trás
    YM, D = (YF + YB) / 2, YB - YF
    box("ToyBlue", 0, YM, 0, 31.6, D + .8, 1.2, bevel=.4, seg=1)  # rodapé azul
    box("WallWhite", 0, YM, .6, 30.8, D, 7.6, bevel=.5, seg=1)
    box("ToyRed", 0, (-10.6 + 11.4) / 2, 8.0, 33.0, 22.0, 2.2, bevel=.7, seg=2)  # telhado
    for x in (-8.5, 0.0, 8.5):  # ar-condicionados com grade
        box("PlaneFlap", x, 3.0, 10.1, 5.0, 3.8, 2.2, bevel=.4, seg=1)
        for j in range(3):
            box("ToyDark", x, 1.08, 10.55 + j * .48, 3.6, .1, .22, bevel=0)

    def circ(s, z, r, n=12):
        return [(s + r * math.cos(2 * math.pi * i / n), z + r * math.sin(2 * math.pi * i / n)) for i in range(n)]

    fw = face("front", YF)
    # faixa amarela e placa em arco com o carrinho
    fs = face("front", -10.6)
    frect("ContainerYellow", face("front", YF), 0, 7.0, 27.0, 1.1, -.1, 1.4, bevel=.15)
    fpoly("ContainerYellow", fs, rr_pts(0, 6.9, 9.4, 5.0, 1.8, 4), -.4, .45, bevel=.15)
    handle = [(-2.7, 10.72), (-1.84, 10.62), (-1.14, 8.31), (1.8, 8.31), (1.8, 8.69), (-.86, 8.69), (-1.56, 10.99), (-2.7, 11.1)]  # cabo numa peça só (peças sobrepostas ficavam pretas)
    for poly in (handle,
                 [(-1.1, 10.35), (2.5, 10.35), (1.8, 9.05), (-.7, 9.05)]):
        fpoly("WallWhite", fs, poly, .4, .7, bevel=0)
    for s in (-.8, 1.45):
        fpoly("WallWhite", fs, circ(s, 7.8, .45), .4, .7, bevel=0)
    # toldos listrados com barra arredondada
    for cx in (-9.2, 9.2):
        for i in range(5):
            s = cx + (i - 2) * 1.9
            pts = [(s + .95, 7.5), (s - .95, 7.5)] + [(s + .95 * math.cos(a), 6.0 + .75 * math.sin(a)) for a in (math.pi + math.pi * j / 6 for j in range(7))]
            fpoly("ToyRed" if i % 2 == 0 else "WallWhite", fw, pts, -.1, 2.0, bevel=0)
    # vitrines com cubos
    for cx in (-9.4, 9.4):
        fpoly("ToyBlue", fw, rr_pts(cx, 1.6, 10.6, 4.8, .5), -.1, .35, bevel=.08)
        frect("ToyCyan", fw, cx, 2.0, 9.8, 4.0, .3, .45, bevel=0)
        for role, dx, sz in (("ContainerYellow", -2.2, 2.0), ("ToyPurple", 0.0, 1.8), ("PaleBlue", 2.1, 1.5)):
            frect(role, fw, cx + dx, 2.75, sz, sz, .4, .85, bevel=.08)
    # porta dupla de vidro com puxadores e degrau
    fpoly("ToyBlue", fw, rr_pts(0, .6, 7.6, 5.9, .4), -.1, .4, bevel=.08)
    for sg in (-1, 1):
        frect("ToyCyan", fw, sg * 1.75, .9, 3.2, 5.2, .35, .5, bevel=0)
        fpoly("WallWhite", fw, rr_pts(sg * .65, 2.7, .55, 1.7, .25), .45, .75, bevel=0)
    box("PlaneFlap", 0, YF - 1.3, 0, 9.4, 2.4, .6, bevel=.25, seg=1)
    # canteiros com arbustos e flores
    for cx in (-10.2, 10.2):
        box("PlaneFlap", cx, YF - 1.6, 0, 8.4, 2.4, 1.2, bevel=.3, seg=1)
        for dx in (-2.0, 2.0):
            box("Leaves", cx + dx, YF - 1.6, .95, 3.9, 2.0, 1.45, bevel=.65, seg=2)
            fl = face("front", YF - 2.6)
            fpoly("FlowerPink", fl, circ(cx + dx, 1.7, .5, 10), -.1, .15, bevel=0)
            fpoly("ContainerYellow", fl, circ(cx + dx, 1.7, .18, 8), .1, .25, bevel=0)
    return k.finish("Supermarket")


# ---------- 22h. Hotel (predio largo de vidro azul: 9 andares, lajes brancas, telhado azul com ventiladores) ----------
def hotel():
    k.begin()
    HW, HD = 13.0, 5.5  # medidas dos blocos do Hotel: 28 x 14, ~50 de altura
    Z0, FH0, FH, N = 1.0, 5.5, 4.4, 9
    zg = Z0 + FH0
    ztop = zg + N * FH
    box("PlaneFlap", 0, -.8, 0, 2 * HW + 3.0, 2 * HD + 4.2, Z0, bevel=.4, seg=1)  # calçada
    box("WallWhite", 0, 0, Z0, 2 * HW + .6, 2 * HD + .6, FH0, bevel=.3, seg=1)  # térreo
    box("GlassBlue", 0, 0, zg, 2 * HW, 2 * HD, N * FH, bevel=.1)
    for i in range(N):
        box("WallWhite", 0, 0, zg + i * FH - .2, 2 * HW + 1.8, 2 * HD + 1.8, 1.5, bevel=.4, seg=1)
    # divisórias inteiriças: 5 na frente e atrás, 2 em cada lado
    for x in (-8.7, -4.35, 0.0, 4.35, 8.7):
        for sy in (-1, 1):
            box("PaleBlue", x, sy * (HD + .05), zg, .25, .25, N * FH, bevel=0)
    for c in (-1.9, 1.9):
        for sx in (-1, 1):
            box("PaleBlue", sx * (HW + .05), c, zg, .25, .25, N * FH, bevel=0)
    # teto: laje branca, piso azul com borda alta
    box("WallWhite", 0, 0, ztop, 2 * HW + 1.4, 2 * HD + 1.4, 1.4, bevel=.3, seg=1)
    zr = ztop + 1.4
    box("ToyBlue", 0, 0, zr, 2 * HW + 2.4, 2 * HD + 2.4, .9, bevel=.35, seg=1)
    for sg in (-1, 1):
        box("ToyBlue", 0, sg * (HD + .6), zr + .7, 2 * HW + 2.4, 1.2, 1.0, bevel=.3, seg=1)
        box("ToyBlue", sg * (HW + .6), 0, zr + .7, 1.2, 2 * HD, 1.0, bevel=.3, seg=1)
    zf = zr + .9
    # dois ventiladores numa base e uma caixa com grade
    box("PlaneFlap", -6.0, 1.5, zf, 9.2, 5.0, .4, bevel=0)
    for x in (-8.2, -3.8):
        box("PlaneFlap", x, 1.5, zf + .4, 3.9, 4.0, 2.4, bevel=.25, seg=1)
        loft("ToyDark", [[(x + 1.45 * math.cos(a), 1.5 + 1.45 * math.sin(a), z) for a in (2 * math.pi * i / 14 for i in range(14))] for z in (zf + 2.75, zf + 2.95)], bevel=0)
        for a in (0, 45, 90, 135):
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            loft("PlaneFlap", [[(x + c * u - s * v, 1.5 + s * u + c * v, z) for u, v in ((-1.45, -.13), (1.45, -.13), (1.45, .13), (-1.45, .13))] for z in (zf + 2.9, zf + 3.1)], bevel=0)
    box("PlaneFlap", 7.0, 1.0, zf, 3.4, 3.4, 2.8, bevel=.2, seg=1)
    for j in range(3):
        box("ToyDark", 7.0, -.75, zf + .6 + j * .6, 2.4, .15, .28, bevel=0)
    # entrada: porta dupla, marquise azul, luminárias e canteiros
    fg = face("front", -HD - .3)
    frect("ToyBlue", fg, 0, Z0, 7.0, 5.0, -.1, .35, bevel=0)
    for sg in (-1, 1):
        frect("TruckCab", fg, sg * 1.65, Z0 + .2, 3.0, 4.6, .3, .5, bevel=0)
        frect("Light", fg, sg * 5.6, Z0 + 2.2, 1.0, 2.0, -.1, .35, bevel=0)
    box("ToyBlue", 0, -HD - 1.3, Z0 + 5.0, 9.0, 2.6, 1.2, bevel=.2, seg=1)
    for sx in (-1, 1):
        box("WallWhite", sx * 9.6, -HD - 1.4, Z0, 5.0, 1.8, 1.1, bevel=.15, seg=1)
        for dx, h in ((-1.5, 1.3), (0.0, 1.8), (1.5, 1.2)):
            box("Leaves", sx * 9.6 + dx, -HD - 1.4, Z0 + 1.0, 1.4, 1.4, h, bevel=0)
    meshes = k.finish("Hotel")
    for o in meshes:
        o.location.y += .8  # corpo recuado para a entrada caber no terreno
    return meshes


BUILDERS = {"Stadium": stadium, "Cottage": cottage, "Bungalow": bungalow, "CornerStore": corner_store, "House": house, "BigHouse": big_house,
            "Townhouse": townhouse, "GableHouse": gable_house, "Mansion": mansion,
            "Bakery": bakery, "FlowerShop": flower_shop, "Grocery": grocery, "Church": church, "Office": office,
            "Apartment": apartment, "FactoryHall": factory_hall, "WaterTower": water_tower, "Warehouse": warehouse, "CoolingTower": cooling_tower, "OilTank": oil_tank, "Crane": crane, "ApartmentTall": apartment_tall, "RedTower": red_tower, "GlassTower": glass_tower, "Skyscraper": skyscraper, "OfficeTower": office_tower, "ClockTower": clock_tower, "Tower": tower, "SpireTower": spire_tower, "Supermarket": supermarket, "Hotel": hotel}
names = [a for a in ARGS[1:] if a in BUILDERS] or list(BUILDERS)
for name in names:
    built[name] = BUILDERS[name]()
if "export" in ARGS:
    for name, meshes in built.items():
        k.export(meshes, os.path.join(HERE, name + ".glb"))

k.stage((110, 228, 90), (1200, 1200))
SPOT = {"Cottage": (14, 7.0, 1.0), "Bungalow": (14.5, 6.6, 1.0), "CornerStore": (14, 5.0, 1.0), "House": (15.5, 8.0, 1.0), "BigHouse": (19.5, 7.0, 1.0),
        "Townhouse": (21, 5.0, 1.0), "GableHouse": (16.5, 6.5, 1.0), "Mansion": (19.5, 6.5, 1.0),
        "Bakery": (13.5, 6.0, 1.0), "FlowerShop": (13.5, 5.6, 1.0), "Grocery": (15, 5.0, 1.0),
        "Church": (20, 7.5, 1.0), "Office": (26, 11.0, 1.0), "Apartment": (52, 20.5, 1.0),
        "FactoryHall": (42, 11.0, 1.0), "WaterTower": (50, 19.0, 1.0), "Warehouse": (56, 9.0, 1.0), "CoolingTower": (40, 13.0, 1.0), "OilTank": (44, 8.0, 1.0), "Crane": (62, 12.0, 1.0), "RedTower": (82, 29.0, 1.0), "Stadium": (88, 14.0, 1.0), "ApartmentTall": (62, 22.0, 1.0), "GlassTower": (96, 36.0, 1.0), "Skyscraper": (190, 85.0, 1.0), "OfficeTower": (105, 40.0, 1.0), "ClockTower": (80, 32.0, 1.0), "Tower": (125, 46.0, 1.0), "SpireTower": (270, 105.0, 1.0), "Supermarket": (32, 5.0, 1.0), "Hotel": (72, 25.0, 1.0)}
for name, meshes in built.items():
    for other, ms in built.items():
        for o in ms:
            o.hide_render = other != name
    if "cerca" in ARGS and name == "Stadium":
        k.shot(OUT + "/cerca_Stadium.png", (6, 4, 12), (0, -24, 3))
        k.shot(OUT + "/cerca_Stadium2.png", (24, -4, 9), (20, -24, 3))
    d, z, _ = SPOT[name]
    k.shot(OUT + f"/casa_{name}.png", (-d * .8, -d * 1.7, d * .62 + z), (0, 0, z - .4))
    # "vistas": também de frente (como as imagens) e de trás
    if "vistas" in ARGS:
        k.shot(OUT + f"/casa_{name}_frente.png", (0, -d * 2.0, d * .35 + z), (0, 0, z - .2))
        k.shot(OUT + f"/casa_{name}_tras.png", (d * .9, d * 1.6, d * .6 + z), (0, 0, z - .4))
