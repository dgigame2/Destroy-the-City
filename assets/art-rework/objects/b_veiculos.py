# O17-O24
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from b_lib import *

def part(m, name, pivot):
    m.part(name, pivot); return name

def crane():
    m = da.Model("O17_Crane"); Y, Y2, G, D = "F5B52A", "D9941A", "55585E", "34363B"
    part(m, "Base", (0, 0, 0)); part(m, "Boom", (0, 0, 2.55)); part(m, "Hook", (0, -2.55, 2.78)); part(m, "Cable", (0, -2.55, 2.95))
    m.cyl("Base", 1.05, 0.22, (0, 0, 0.11), Y, segs=14); m.cyl("Base", 0.78, 0.2, (0, 0, 0.32), G, segs=14); m.cyl("Base", 0.7, 0.08, (0, 0, 0.45), "FFD873", segs=14)
    a = 0.42
    for x in (-a, a):
        for y in (-a, a): m.box("Base", (0.17, 0.17, 2.1), (x, y, 1.45), Y)
    for z0, z1 in ((0.45, 1.45), (1.45, 2.45)):
        for s in (-a, a):
            bar(m, "Base", (-a, s, z0), (a, s, z1), 0.06, Y2, 4); bar(m, "Base", (a, s, z0), (-a, s, z1), 0.06, Y2, 4)
            bar(m, "Base", (s, -a, z0), (s, a, z1), 0.06, Y2, 4); bar(m, "Base", (s, a, z0), (s, -a, z1), 0.06, Y2, 4)
    for z in (0.5, 1.45):
        m.box("Base", (1.0, 1.0, 0.1), (0, 0, z), Y)
    m.cyl("Base", 0.62, 0.2, (0, 0, 2.5), G, segs=12)
    # cabine
    m.box("Boom", (1.0, 1.35, 0.72), (0, 0.15, 2.96), Y, bevel=0.1)
    m.box("Boom", (0.48, 0.6, 0.55), (0.42, -0.5, 3.0), Y, bevel=0.08)
    m.box("Boom", (0.05, 0.4, 0.3), (0.67, -0.5, 3.07), "2F4A66"); m.box("Boom", (0.34, 0.05, 0.3), (0.42, -0.81, 3.07), "2F4A66")
    for y in (0.3, 0.45, 0.6): m.box("Boom", (1.04, 0.07, 0.3), (0, y, 2.88), D)
    # lanca trelicada
    for x in (-0.27, 0.27):
        bar(m, "Boom", (x, -0.4, 2.9), (x, -2.75, 2.9), 0.085, Y, 4)
        bar(m, "Boom", (x, -0.4, 3.32), (x, -2.55, 3.05), 0.075, Y, 4)
        for i in range(4):
            y0, y1 = -0.5 - i * 0.52, -0.5 - (i + 0.5) * 0.52
            h = lambda y: 3.32 + (y + 0.4) * (0.27 / 2.15)
            bar(m, "Boom", (x, y0, 2.9), (x, y1, h(y1)), 0.045, Y2, 4)
            bar(m, "Boom", (x, y1, h(y1)), (x, y0 - 0.52, 2.9), 0.045, Y2, 4)
    m.box("Boom", (0.62, 0.22, 0.26), (0, -2.66, 2.94), Y, bevel=0.05)
    m.cyl("Boom", 0.15, 0.2, (0, -2.55, 2.9), G, segs=8, rot=RY)
    # mastro, cabos e contrapeso
    m.box("Boom", (0.42, 0.36, 0.55), (0, 0.2, 3.55), Y, bevel=0.07)
    m.cyl("Boom", 0.13, 0.5, (0, 0.2, 3.85), G, segs=8, rot=RY)
    bar(m, "Boom", (0, 0.2, 3.9), (0, -2.0, 3.15), 0.035, D, 4)
    bar(m, "Boom", (0, 0.2, 3.9), (0, 1.25, 3.25), 0.035, D, 4)
    m.box("Boom", (0.6, 0.6, 0.2), (0, 0.9, 2.9), Y2)
    for z in (2.72, 3.18): m.box("Boom", (1.1, 0.7, 0.42), (0, 1.3, z), G, bevel=0.12)
    bar(m, "Cable", (0, -2.55, 2.9), (0, -2.55, 1.72), 0.067, D, 4)
    m.box("Hook", (0.34, 0.26, 0.36), (0, -2.55, 1.58), "FFD21F", bevel=0.08)
    pts = [(0, -2.55, 1.42), (0, -2.55, 1.18), (0, -2.44, 1.02), (0, -2.6, 0.94), (0, -2.74, 1.05), (0, -2.72, 1.17)]
    for p, q in zip(pts, pts[1:]): bar(m, "Hook", p, q, 0.065, "FFD21F", 6)
    load = da.Model("O17_Crane_Load"); load.part("Load", (0, -2.55, 0.9))
    load.box("Load", (0.7, 0.7, 0.6), (0, -2.55, 0.55), "F2701D", bevel=0.05)
    load.box("Load", (0.74, 0.16, 0.64), (0, -2.55, 0.55), "B54A10")
    xform(m, ["Hook"], (0, -2.55, 1.76), 1.3); xform(load, ["Load"], (0, -2.55, 0.85), 1.3, (0, 0, -0.3))
    finish(m, load)

def hull(m, p, rings_def, cols, top=0.40):
    """casco por secoes: (y, meia-largura conves, z conves, z quilha). cols: fundo, faixa, costado, conves."""
    bot, stripe, side, deck = cols
    rings = []
    for y, w, zt, zb in rings_def:
        za, zs = zb + (zt - zb) * 0.22, zb + (zt - zb) * top
        half = [(w * 0.62, zb), (w * 0.86, za), (w * 0.93, zs), (w, zt)]
        pts = [(-x, z) for x, z in reversed(half)] + half
        rings.append([Vector((x, y, z)) for x, z in pts])
    # s: 0 amurada, 1 faixa, 2 baixo, 3 quilha, 4..6 espelho, 7 conves
    m.loft(p, rings, lambda j, s: [side, stripe, bot, bot, bot, stripe, side, deck][s])

def cargo():
    m = da.Model("O18_CargoShip"); N, C, W, D = "34529E", "F6EAC8", "F2F1EC", "3A3D46"
    part(m, "Hull", (0, 0, 0.4)); part(m, "Bridge", (0, 1.35, 0.95)); part(m, "Propeller", (0, 2.52, 0.32))
    secs = [(-2.55, 0.03, 1.22, 0.4), (-2.05, 0.55, 1.12, 0.12), (-1.3, 0.93, 0.98, 0), (1.7, 0.95, 0.98, 0), (2.3, 0.86, 1.04, 0.12)]
    hull(m, "Hull", secs, (N, C, N, "B9A27C"), top=0.52)
    for (y0, w0, z0, _), (y1, w1, z1, _) in zip(secs, secs[1:]):
        for s in (-1, 1): bar(m, "Hull", (s * w0, y0, z0 + 0.04), (s * w1, y1, z1 + 0.04), 0.085, "5C7CCB", 4)
    bar(m, "Hull", (-0.86, 2.3, 1.08), (0.86, 2.3, 1.08), 0.085, "5C7CCB", 4)
    m.box("Bridge", (1.35, 0.72, 0.3), (0, 1.75, 1.13), W, bevel=0.05)
    m.box("Bridge", (1.1, 0.6, 1.15), (0, 1.75, 1.82), W, bevel=0.06)
    m.box("Bridge", (1.5, 0.66, 0.4), (0, 1.72, 2.55), W, bevel=0.07)
    for x in (-0.5, -0.17, 0.17, 0.5): m.box("Bridge", (0.24, 0.05, 0.2), (x, 1.38, 2.58), "2F4A66")
    for s in (-1, 1): m.box("Bridge", (0.05, 0.36, 0.2), (s * 0.76, 1.72, 2.58), "2F4A66")
    m.box("Bridge", (0.45, 0.35, 0.18), (0, 1.75, 2.83), W, bevel=0.04)
    bar(m, "Bridge", (0, 1.75, 2.9), (0, 1.75, 3.35), 0.045, D, 5)
    OR, BL, GR = "E8742C", "2E86C8", "4E9A4A"
    cols = [[OR, BL, GR], [BL, OR, BL], [GR, BL, OR]]
    for g, (y0, lay) in enumerate(((-1.45, 1), (-0.55, 2), (0.35, 2))):
        p = part(m, f"Cargo{g + 1}", (0, y0 + 0.3, 1.0))
        for z in range(lay):
            for i, x in enumerate((-0.48, 0, 0.48)):
                if g == 0 and z == 0 or True:
                    col = cols[(g + z) % 3][i]
                    m.box(p, (0.46, 0.84, 0.36), (x, y0 + 0.3, 1.19 + z * 0.38), col, bevel=0.025)
    G3 = "565B66"
    bar(m, "Hull", (0, 2.2, 0.32), (0, 2.5, 0.32), 0.08, G3, 6)
    m.cyl("Propeller", 0.13, 0.2, (0, 2.52, 0.32), G3, segs=8, rot=RX)
    for i in range(3):
        a = i * TAU / 3; d = Vector((math.sin(a), 0, math.cos(a))); side = Vector((math.cos(a), 0.25, -math.sin(a)))
        strip(m, "Propeller", [Vector((0, 2.52, 0.32)) + d * r for r in (0.08, 0.25, 0.4, 0.47)], [0.14, 0.28, 0.24, 0], 0.11, G3, side=side)
    finish(m)

def buoy():
    m = da.Model("O19_Buoy"); R, R2, CR, M, D = "F0714F", "DC5638", "F6E6B8", "A9A39A", "5E5A55"
    part(m, "Body", (0, 0, 0)); part(m, "Lamp", (0, 0, 2.9))
    def lz(prof, colors, n=14, p="Body"):
        m.loft(p, [rz(z, r, r, n=n) for z, r in prof], lambda j, s: colors[j])
    lz([(0, 0.45), (0.14, 0.98), (0.4, 1.28), (0.68, 1.28), (0.88, 1.08), (1.03, 0.64), (1.14, 0.95)], [R2, R, R, R, R2, R2])
    r = lambda z: 0.9 + (0.5 - 0.9) * (z - 1.05) / 1.6
    zs = [1.05, 1.5, 1.82, 2.0, 2.22, 2.4, 2.65]
    lz([(z, r(z)) for z in zs], [R, CR, R, CR, R, R])
    for i in range(6):
        c, s = circ(6, i); octa(m, "Body", 0.07, (c * 0.86 * 1.0, s * 0.86, 1.25), M)
    m.cyl("Body", 0.56, 0.12, (0, 0, 2.7), M, segs=12)
    m.cyl("Lamp", 0.27, 0.42, (0, 0, 2.97), "FFF6C8", segs=8)
    for i in range(6):
        c, s = circ(6, i); bar(m, "Body", (c * 0.38, s * 0.38, 2.72), (c * 0.33, s * 0.33, 3.22), 0.04, D, 4)
    m.cyl("Body", 0.42, 0.16, (0, 0, 3.28), M, segs=12, r2=0.2)
    def link(c, axis_rot, rx_, rz_):
        c = Vector(c); n = 8
        pts = [c + axis_rot @ Vector((rx_ * circ(n, i)[0], 0, rz_ * circ(n, i)[1])) for i in range(n)]
        for i in range(n): bar(m, "Body", pts[i], pts[(i + 1) % n], 0.05, D, 4)
    link((0, 0, 3.5), Matrix.Identity(3), 0.15, 0.17)
    for s in (-1, 1):
        for k, (x, z) in enumerate(((0.88, 1.38), (1.02, 1.13), (1.2, 0.9), (1.34, 0.64))):
            link((s * x, 0, z), Matrix.Rotation(PI / 2 if k % 2 else 0, 3, "Z"), 0.11, 0.19)
    finish(m)

def sub():
    m = da.Model("O20_Submarine"); Y, Y2, G, B = "FFC928", "E6A812", "5A5C62", "1F3668"
    part(m, "Hull", (0, 0, 0)); part(m, "Propeller", (0, 2.12, 0)); part(m, "Periscope", (0, -0.2, 1.65))
    prof = [(-2.05, 0), (-1.93, 0.45), (-1.6, 0.8), (-1.22, 0.97), (-1.05, 1.0), (-0.4, 1.06), (0.5, 1.02), (1.2, 0.76), (1.75, 0.42), (1.95, 0.22)]
    m.loft("Hull", [ry(y, r, r, n=14) for y, r in prof], Y)
    m.cyl("Hull", 1.03, 0.16, (0, -1.13, 0), G, segs=14, rot=RX)
    m.cyl("Hull", 0.6, 0.55, (0, -0.2, 1.15), Y, segs=12, r2=0.5)
    m.cyl("Hull", 0.55, 0.14, (0, -0.2, 1.46), Y2, segs=12)
    bar(m, "Periscope", (0, -0.15, 1.5), (0, -0.15, 2.05), 0.1, Y2, 8)
    bar(m, "Periscope", (0, -0.1, 2.02), (0, -0.48, 2.02), 0.11, Y2, 8)
    m.cyl("Periscope", 0.14, 0.1, (0, -0.5, 2.02), G, segs=8, rot=RX); m.cyl("Periscope", 0.1, 0.06, (0, -0.56, 2.02), B, segs=8, rot=RX)
    def port(x, y, z, r, s):
        m.cyl("Hull", r, 0.12, (s * x, y, z), G, segs=10, rot=RY)
        m.cyl("Hull", r * 0.7, 0.05, (s * (x + 0.07), y, z), B, segs=10, rot=RY)
    for s in (-1, 1):
        for y, x in ((-0.6, 1.0), (0.05, 1.02), (0.7, 0.94)): port(x, y, 0.08, 0.25, s)
        port(0.54, -0.2, 1.12, 0.18, s)
        m.prism("Hull", [(s * 0.8, -0.3), (s * 1.55, 0.05), (s * 1.55, 0.4), (s * 0.8, 0.45)][::s], 0.14, Y, axis="Z", at=(0, 0, -0.48))
        m.prism("Hull", [(s * 0.25, 1.35), (s * 1.0, 1.65), (s * 1.0, 1.98), (s * 0.25, 1.9)][::s], 0.12, Y, axis="Z")
    for s in (-1, 1):
        m.prism("Hull", [(1.3, s * 0.3), (1.65, s * 1.02), (1.98, s * 1.02), (1.9, s * 0.2)][::s], 0.12, Y)
    m.cyl("Propeller", 0.15, 0.36, (0, 2.12, 0), G, segs=8, rot=RX, r2=0.15)
    for i in range(4):
        a = i * PI / 2 + PI / 4; d = Vector((math.sin(a), 0, math.cos(a))); side = Vector((math.cos(a), 0, -math.sin(a)))
        strip(m, "Propeller", [Vector((0, 2.18, 0)) + d * r for r in (0.1, 0.42, 0.68, 0.78)], [0.12, 0.38, 0.32, 0], 0.07, "7C7F86", side=side + Vector((0, 0.35, 0)))
    finish(m)

def cruise():
    m = da.Model("O21_CruiseShip"); W, W2, N, T, R, D = "F9F4E8", "E8E0CE", "232B52", "2FD0C4", "D63C33", "2B2A30"
    part(m, "Hull", (0, 0, 0.4)); part(m, "Lights", (0, 0, 1.4))
    hull(m, "Hull", [(-2.65, 0.03, 1.45, 0.45), (-2.0, 0.58, 1.28, 0.08), (-1.1, 0.95, 1.1, 0), (1.6, 0.98, 1.08, 0), (2.25, 0.86, 1.1, 0.14)], (N, N, W, W2))
    def deck(y0, y1, w, z0, h, c):
        ym = (y1 - y0)
        m.prism("Hull", [(-w * 0.55, y0), (w * 0.55, y0), (w, y0 + ym * 0.2), (w, y1 - 0.1), (w - 0.1, y1), (-w + 0.1, y1), (-w, y1 - 0.1), (-w, y0 + ym * 0.2)], h, c, axis="Z", at=(0, 0, z0 + h / 2))
    deck(-0.95, 1.95, 0.82, 1.08, 0.5, W)
    deck(-0.72, 1.8, 0.73, 1.58, 0.1, W2)
    deck(-0.65, 1.65, 0.66, 1.68, 0.36, W)
    deck(-0.45, 1.5, 0.58, 2.04, 0.1, W2)
    deck(-0.4, 1.3, 0.5, 2.14, 0.3, W)
    deck(-0.35, 0.45, 0.42, 2.44, 0.3, W)
    for s in (-1, 1):
        for y in (-0.2, 0.2, 0.6, 1.0):
            for z in (1.22, 1.44): m.box("Lights", (0.06, 0.28, 0.15), (s * 0.82, y, z), T)
        for y in (-0.1, 0.35, 0.8, 1.25): m.box("Lights", (0.06, 0.34, 0.15), (s * 0.665, y, 1.86), T)
        m.box("Lights", (0.06, 0.66, 0.15), (s * 0.82, 1.53, 1.33), T)
    for x in (-0.22, 0, 0.22): m.box("Lights", (0.17, 0.05, 0.15), (x, -0.36, 2.62), T)
    m.box("Lights", (1.44, 0.05, 0.15), (0, 1.955, 1.33), T)
    # piscina na proa, agua abaixo da borda
    for dx, dy, sx, sy in ((0.36, 0, 0.12, 0.62), (-0.36, 0, 0.12, 0.62), (0, 0.26, 0.6, 0.1), (0, -0.26, 0.6, 0.1)):
        m.box("Hull", (sx, sy, 0.16), (dx, -1.45 + dy, 1.2), W)
    m.box("Lights", (0.6, 0.42, 0.06), (0, -1.45, 1.21), T)
    m.cyl("Hull", 0.3, 0.55, (0, 0.85, 2.7), W, segs=12, r2=0.26, rot=(-0.15, 0, 0))
    m.cyl("Hull", 0.285, 0.18, (0, 0.91, 3.04), R, segs=12, r2=0.275, rot=(-0.15, 0, 0))
    m.cyl("Hull", 0.29, 0.12, (0, 0.93, 3.17), D, segs=12, rot=(-0.15, 0, 0))
    bar(m, "Hull", (0, -0.1, 2.72), (0, -0.2, 3.1), 0.04, W2, 5)
    finish(m)

def wheel(m, p, x, y, z, r, w, tire="2B2A30", hub="8A8E96", segs=12):
    s = 1 if x > 0 else -1
    m.cyl(p, r, w, (x, y, z), tire, segs=segs, rot=RY)
    m.cyl(p, r * 0.5, 0.05, (x + s * w / 2, y, z), hub, segs=8, rot=RY)

def bus():
    m = da.Model("O22_Bus"); Y, Y2, G, T, N, W = "FFC72E", "EDA814", "4A4D55", "2FC4B8", "24365C", "F6F0D8"
    part(m, "Body", (0, 0, 0))
    arch = lambda c: [(c - 0.53, 0.45), (c - 0.4, 0.82), (c, 0.98), (c + 0.4, 0.82), (c + 0.53, 0.45)]
    prof = arch(-1.1) + arch(1.0) + [(1.64, 2.08), (1.5, 2.26), (-1.5, 2.26), (-1.66, 2.08)]
    # laterais chanfradas: nas faces externas as pontas recuam 0.14
    nas_caixas = set(arch(-1.1) + arch(1.0))
    ins = lambda y, z: y - math.copysign(0.14, y) if abs(y) > 1.45 and (y, z) not in nas_caixas else y
    m.loft("Body", [[Vector((x, ins(y, z) if abs(x) > 0.7 else y, z)) for y, z in prof] for x in (-0.82, -0.68, 0.68, 0.82)], Y)
    # teto arqueado
    arc = [(-0.82, 0), (-0.68, 0.24), (-0.34, 0.36), (0.34, 0.36), (0.68, 0.24), (0.82, 0)]
    m.loft("Body", [[Vector((x * kx, y, 2.24 + z + up)) for x, z in arc] for y, kx, up in
                    ((-1.66, 0.82, -0.02), (-1.52, 0.96, 0.07), (-1.12, 0.98, 0.07), (-1.02, 0.98, 0), (1.36, 0.98, 0), (1.54, 0.84, -0.08))], Y)
    m.box("Body", (0.7, 0.55, 0.1), (0, -0.4, 2.62), Y2, bevel=0.03); m.box("Body", (0.7, 0.55, 0.1), (0, 0.6, 2.62), Y2, bevel=0.03)
    m.box("Body", (1.28, 0.08, 0.84), (0, -1.66, 1.6), N)
    m.box("Body", (0.9, 0.08, 0.2), (0, -1.65, 2.2), N)
    m.box("Body", (1.1, 0.08, 0.5), (0, 1.63, 1.7), N)
    m.box("Body", (0.62, 0.08, 0.2), (0, -1.66, 0.9), G)
    for s in (-1, 1):
        for y, z, c in ((-1.66, 0.9, W), (1.63, 0.95, "D63C33")): m.cyl("Body", 0.13, 0.08, (s * 0.52, y, z), c, segs=8, rot=RX)
        octa(m, "Body", 0.1, (s * 0.54, -1.66, 2.22), "E86A1C")
        m.box("Body", (0.03, 2.95, 0.07), (s * 0.82, 0, 1.12), G)
        m.box("Body", (0.08, 0.12, 0.45), (s * 1.02, -1.45, 1.7), G, bevel=0.02)
        bar(m, "Body", (s * 0.8, -1.4, 1.92), (s * 1.02, -1.45, 1.86), 0.04, G, 4)
        for c in (-1.1, 1.0):   # para-lamas
            pts = arch(c)
            for (y0, z0), (y1, z1) in zip(pts, pts[1:]): bar(m, "Body", (s * 0.85, y0, z0), (s * 0.85, y1, z1), 0.05, G, 4)
    for y, w in ((-0.55, 0.6), (0.15, 0.66), (0.88, 0.66)):
        m.box("Body", (0.04, w + 0.08, 0.72), (-0.83, y, 1.72), N); m.box("Body", (0.05, w - 0.04, 0.62), (-0.84, y, 1.72), T)
    for y, w in ((-0.3, 0.56), (0.35, 0.6), (1.01, 0.58)):
        m.box("Body", (0.04, w + 0.08, 0.72), (0.83, y, 1.72), N); m.box("Body", (0.05, w - 0.04, 0.62), (0.84, y, 1.72), T)
    m.box("Body", (0.05, 0.6, 1.06), (0.83, -1.0, 1.58), G)   # porta, acima do para-lama
    for y in (-1.14, -0.86): m.box("Body", (0.05, 0.2, 0.9), (0.85, y, 1.6), T)
    m.box("Body", (1.66, 0.2, 0.3), (0, -1.66, 0.56), G, bevel=0.07); m.box("Body", (1.66, 0.2, 0.3), (0, 1.62, 0.56), G, bevel=0.07)
    m.box("Body", (0.42, 0.05, 0.14), (0, -1.77, 0.56), W)
    m.box("Body", (1.06, 2.9, 0.2), (0, 0, 0.55), G)
    for nm, x, y in (("Wheel_FL", 0.74, -1.1), ("Wheel_FR", -0.74, -1.1), ("Wheel_RL", 0.74, 1.0), ("Wheel_RR", -0.74, 1.0)):
        part(m, nm, (x, y, 0.44)); wheel(m, nm, x, y, 0.44, 0.44, 0.32)
    finish(m)

def train():
    m = da.Model("O23_Train"); R, R2, W, G, D, GL = "C8352B", "A0241F", "F0E6CE", "55575E", "2E3036", "8FD0E8"
    part(m, "Body", (0, 0, 0.8))
    m.box("Body", (1.35, 3.0, 0.3), (0, 0.1, 0.82), D, bevel=0.06)
    m.box("Body", (0.9, 2.7, 0.3), (0, 0.1, 0.6), D)
    # caldeira
    m.cyl("Body", 0.62, 1.55, (0, -0.55, 1.58), R, segs=14, rot=RX)
    m.cyl("Body", 0.66, 0.14, (0, -1.3, 1.58), R2, segs=12, rot=RX); m.cyl("Body", 0.66, 0.14, (0, -0.55, 1.58), R2, segs=12, rot=RX)
    m.cyl("Body", 0.5, 0.14, (0, -1.43, 1.58), R, segs=14, rot=RX, r2=0.56)
    m.cyl("Body", 0.24, 0.12, (0, -1.52, 1.62), G, segs=12, rot=RX); m.cyl("Body", 0.17, 0.05, (0, -1.6, 1.62), "FFF2B0", segs=12, rot=RX)
    m.cyl("Body", 0.14, 0.38, (0, -1.05, 2.32), R, segs=10); m.cyl("Body", 0.2, 0.14, (0, -1.05, 2.56), R2, segs=10)
    m.cyl("Body", 0.2, 0.18, (0, -0.4, 2.22), R2, segs=10)
    # cabine
    m.box("Body", (1.38, 1.25, 1.75), (0, 0.85, 1.84), R, bevel=0.08)
    roof = [(-0.8, 2.62), (0.8, 2.62), (0.76, 2.82), (0.45, 3.0), (0, 3.06), (-0.45, 3.0), (-0.76, 2.82)]
    m.prism("Body", roof, 1.5, R2, axis="Y", at=(0, 0.85, 0))
    m.cyl("Body", 0.18, 0.3, (0, 0.85, 3.12), R, segs=8)
    m.box("Body", (1.0, 0.06, 0.5), (0, 0.2, 2.36), GL)
    m.box("Body", (0.55, 0.06, 0.3), (0, 1.49, 2.32), GL); m.box("Body", (0.7, 0.05, 0.85), (0, 1.48, 1.55), R2)
    for s in (-1, 1):
        m.box("Body", (0.05, 0.66, 0.62), (s * 0.7, 0.82, 2.22), D); m.box("Body", (0.05, 0.52, 0.48), (s * 0.72, 0.82, 2.22), GL)
        m.box("Body", (0.05, 1.27, 0.2), (s * 0.7, 0.85, 1.56), W)
        m.box("Body", (0.05, 1.3, 0.18), (s * 0.615, -0.55, 1.5), W)
        m.cyl("Body", 0.22, 1.2, (s * 0.55, -0.65, 0.92), G, segs=8, rot=RX)
        bar(m, "Body", (s * 0.66, -1.25, 1.3), (s * 0.66, 0.15, 1.3), 0.045, "B9BCC2", 5)
        for y in (-1.2, -0.5, 0.15): bar(m, "Body", (s * 0.66, y, 0.95), (s * 0.66, y, 1.3), 0.04, "B9BCC2", 4)
        m.cyl("Body", 0.1, 0.1, (s * 0.45, -1.45, 1.0), "FFF2B0", segs=8, rot=RX)
    # limpa-trilhos
    for i in range(-2, 3):
        x = i * 0.29; yb = -2.05 + abs(i) * 0.135
        bar(m, "Body", (x * 0.8, -1.45, 0.92), (x * 1.2, yb, 0.22), 0.07, G, 4)
    for s in (-1, 1): bar(m, "Body", (0, -2.08, 0.22), (s * 0.75, -1.76, 0.22), 0.085, D, 4)
    m.box("Body", (1.4, 0.16, 0.26), (0, -1.42, 0.9), D, bevel=0.04)
    bar(m, "Body", (0, 1.6, 0.8), (0, 1.9, 0.8), 0.08, G, 6); m.box("Body", (0.18, 0.16, 0.3), (0, 1.95, 0.86), D, bevel=0.03)
    for k, y in enumerate((-0.65, 0.3, 1.15)):
        nm = part(m, f"Axle{k + 1}", (0, y, 0.45))
        for s in (-1, 1): wheel(m, nm, s * 0.6, y, 0.45, 0.42, 0.24, tire=D, hub=G, segs=9)
        bar(m, nm, (-0.6, y, 0.45), (0.6, y, 0.45), 0.08, G, 5)
    finish(m)

def skyscraper():
    m = da.Model("O24_Skyscraper"); C, C2, S, W, W2 = "22C4DC", "1793B8", "A9DCE6", "E8DFC8", "C9BFA6"
    part(m, "Base", (0, 0, 0))
    def tier(p, w, z0, h, floors):
        fh = h / floors
        for i in range(floors):
            z = z0 + i * fh
            m.box(p, (w, w, fh - 0.09), (0, 0, z + (fh - 0.09) / 2), C if i % 2 == 0 else C2)
            m.box(p, (w + 0.1, w + 0.1, 0.09), (0, 0, z + fh - 0.045), S)
    def cols(p, w, z0, h, t):
        for x in (-1, 1):
            for y in (-1, 1): m.box(p, (t, t, h), (x * w / 2, y * w / 2, z0 + h / 2), W, bevel=0.04)
    m.box("Base", (2.25, 2.25, 0.22), (0, 0, 0.11), W2, bevel=0.05)
    tier("Base", 1.9, 0.22, 1.2, 3); cols("Base", 1.9, 0.22, 1.32, 0.3)
    m.box("Base", (0.7, 0.3, 0.58), (0, -1.05, 0.5), W, bevel=0.04); m.box("Base", (0.36, 0.05, 0.4), (0, -1.21, 0.42), "1B4E66")
    m.box("Base", (0.84, 0.36, 0.1), (0, -1.06, 0.82), W2, bevel=0.03)
    z = 1.42
    tier("Base", 1.4, z, 1.05, 2); cols("Base", 1.4, z, 1.18, 0.22)
    for k, (w, h, fl) in enumerate(((1.08, 0.62, 1), (0.82, 0.52, 1), (0.58, 0.46, 1))):
        z0 = 2.47 + (0, 0.62, 1.14)[k]
        nm = part(m, f"Seg{k + 1}", (0, 0, z0)); tier(nm, w, z0, h, fl)
    part(m, "Seg3", (0, 0, 3.61))
    m.box("Seg3", (0.5, 0.5, 0.16), (0, 0, 4.15), W, bevel=0.04); m.box("Seg3", (0.3, 0.3, 0.12), (0, 0, 4.29), W2, bevel=0.03)
    m.cyl("Seg3", 0.06, 0.45, (0, 0, 4.55), C2, segs=8)
    finish(m)

run({"17": crane, "18": cargo, "19": buoy, "20": sub, "21": cruise, "22": bus, "23": train, "24": skyscraper})
