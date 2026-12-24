# Objects O01-O16 (sem O02). Uso: blender -b --factory-startup -P o_batch_a.py -- [01 03 ... | folha]
# Z para cima, frente = -Y. Geometria em unidades livres; fit() normaliza (maior lado 4, centro na origem).
import sys, os, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "lib"))
import da_lib as da
import bpy
from mathutils import Vector

PI = math.pi
X = (0, PI / 2, 0)   # cilindro deitado no eixo X
Y = (PI / 2, 0, 0)   # cilindro deitado no eixo Y
BLACK, TIRE, DARK, GREY, LIGHT, WHITE = "23242B", "33333B", "4A4D57", "8F97A3", "C9CFD6", "F4F2EC"

# ---------- helpers ----------
def rect(x, y0, y1, z):
    return [(-x, y0, z), (x, y0, z), (x, y1, z), (-x, y1, z)]

def circle(r, z, n=16, off=0.0):
    return [(r * math.cos(off + 2 * PI * i / n), r * math.sin(off + 2 * PI * i / n), z) for i in range(n)]

def pane(m, part, quad, color, inside, u=(0.08, 0.92), v=(0.1, 0.9), t=0.04):
    """placa fina sobre a face quad=(bl, br, tr, tl), para fora (longe de inside)."""
    a, b, c, d = [Vector(p) for p in quad]
    n = (b - a).cross(d - a).normalized()
    if n.dot(a - Vector(inside)) < 0: n = -n
    at = lambda s, w: a.lerp(b, s).lerp(d.lerp(c, s), w)
    q = [at(u[0], v[0]), at(u[1], v[0]), at(u[1], v[1]), at(u[0], v[1])]
    vs = [p - n * 0.02 for p in q] + [p + n * t for p in q]
    m.add(part, vs, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)

def wheel(m, name, at, r, w, hub=LIGHT, segs=12):
    x, y, z = at
    m.part(name, at)
    m.cyl(name, r, w, at, TIRE, segs=segs, rot=X)
    m.cyl(name, r * 0.58, w + 0.06, at, hub, segs=8, rot=X)
    if r > 0.4: m.cyl(name, r * 0.2, w + 0.14, at, DARK, segs=6, rot=X)

def bar(m, part, a, b, th, color, segs=6):
    """barra cilindrica de a ate b."""
    a, b = Vector(a), Vector(b); d = b - a
    e = d.to_track_quat("Z", "Y").to_euler()
    m.cyl(part, th, d.length, (a + b) / 2, color, segs=segs, rot=tuple(e))

def fit(m):
    vs = [v for p in m.parts.values() for v in p["v"]]
    lo = Vector([min(v[i] for v in vs) for i in range(3)]); hi = Vector([max(v[i] for v in vs) for i in range(3)])
    c, s = (lo + hi) / 2, 4 / max(hi - lo)
    for p in m.parts.values():
        p["v"] = [(v - c) * s for v in p["v"]]; p["pivot"] = (p["pivot"] - c) * s

def arch(m, part, x, y, z, ri, ro, w, color, n=5, ymin=-99, ch=0.0):
    """para-lama em meia-lua (anel de 180 graus no plano YZ, largura w em X)."""
    vs, fs = [], []
    for i in range(n + 1):
        a = PI * i / n
        for r in (ri, ro):
            for dx in (-w / 2, w / 2):
                cut = ch if r == ro and dx * x > 0 else 0
                vs.append((x + dx - math.copysign(cut, x), max(y + r * math.cos(a), ymin), z + r * math.sin(a)))
    for i in range(n):
        k = 4 * i; q = k + 4
        fs += [(k, k + 1, q + 1, q), (k + 2, q + 2, q + 3, k + 3), (k, q, q + 2, k + 2), (k + 1, k + 3, q + 3, q + 1)]
    fs += [(0, 2, 3, 1), (4 * n, 4 * n + 1, 4 * n + 3, 4 * n + 2)]
    m.add(part, vs, fs, color)

def side_loft(m, part, prof, wf, ch, zmin, color):
    """extrude o perfil (y, z) em X com largura wf(y, z) e chanfro ch nos pontos acima de zmin."""
    def ring(sign, inset):
        out = []
        for y, z in prof:
            z2 = z - ch * 0.8 if inset and z > zmin else z
            out.append((sign * (wf(y, z) - (0 if inset else ch)), y, z2))
        return out
    m.loft(part, [ring(-1, True), ring(-1, False), ring(1, False), ring(1, True)], color)

def plate(m, part, pts, wf, sign, color, t=0.02):
    """placa que acompanha a lateral inclinada x = wf(y, z)."""
    n = len(pts)
    vs = [(sign * (wf(y, z) - 0.03), y, z) for y, z in pts] + [(sign * (wf(y, z) + t), y, z) for y, z in pts]
    fs = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    m.add(part, vs, fs, color)

# ---------- modelos ----------
def o01(m):  # Car (hatch arredondado)
    R, RD, BL, GL, GR = "F76A52", "C8432F", "6F8496", "AEE3EC", "B5262B"
    m.box("Body", (1.7, 3.1, 0.3), (0, 0, 0.6), DARK)
    hw = lambda y, z: 0.98 if y > -0.7 else 0.98 + (y + 0.7) * 0.15
    low = [(-1.78, 0.68), (-1.78, 1.0), (-1.62, 1.08), (-0.65, 1.29), (1.56, 1.29), (1.76, 1.15), (1.76, 0.68)]
    side_loft(m, "Body", low, hw, 0.1, 0.9, R)
    cw = lambda y, z: 0.95 - (z - 1.25) * 0.17
    cab = [(-0.66, 1.25), (-0.12, 2.12), (0.2, 2.32), (0.75, 2.4), (1.3, 2.28), (1.52, 1.25)]
    side_loft(m, "Body", cab, cw, 0.15, 2.0, R)
    fx = lambda z: cw(0, z) - 0.17
    ins = (0, 0.5, 1.7)
    for (y0, z0), (y1, z1), v in (((-0.66, 1.25), (-0.12, 2.12), (0.12, 0.93)), ((1.52, 1.25), (1.3, 2.28), (0.34, 0.86))):
        pane(m, "Body", [(-fx(z0), y0, z0), (fx(z0), y0, z0), (fx(z1), y1, z1), (-fx(z1), y1, z1)], GL, ins, u=(0.04, 0.96), v=v)
    for sx in (-1, 1):
        plate(m, "Body", [(-0.42, 1.45), (0.42, 1.45), (0.42, 2.15), (0.0, 2.1)], cw, sx, GL)
        plate(m, "Body", [(0.54, 1.45), (1.32, 1.45), (1.2, 2.1), (0.54, 2.17)], cw, sx, GL)
        for y in (-0.55, 0.49):
            m.box("Body", (0.04, 0.04, 0.58), (sx * 0.975, y, 0.98), GR)
        m.box("Body", (0.04, 1.08, 0.04), (sx * 0.975, -0.03, 0.72), GR)
        m.box("Body", (0.06, 0.24, 0.07), (sx * 0.985, 0.26, 1.14), GR)
        m.box("Body", (0.22, 0.2, 0.18), (sx * 0.98, -0.55, 1.4), R, bevel=0.05)
        cap = [(-0.21, -0.03), (-0.14, -0.1), (0.14, -0.1), (0.21, -0.03), (0.21, 0.03), (0.14, 0.1), (-0.14, 0.1), (-0.21, 0.03)]
        m.prism("Body", cap, 0.1, "FFF2B8", axis="Y", at=(sx * 0.53, -1.79, 0.92))
        m.box("Body", (0.3, 0.1, 0.3), (sx * 0.66, 1.76, 1.02), GR, bevel=0.04)
        for sy, n in ((-1.14, "F"), (1.14, "B")):
            arch(m, "Body", sx * 0.95, sy, 0.5, 0.55, 0.68, 0.28, RD, ymin=-1.66, ch=0.07)
            wheel(m, f"Wheel{n}{'L' if sx < 0 else 'R'}", (sx * 0.91, sy, 0.5), 0.5, 0.36)
    m.box("Body", (0.55, 0.1, 0.16), (0, -1.79, 0.92), TIRE)
    m.box("Body", (1.75, 0.32, 0.51), (0, -1.72, 0.58), BL, bevel=0.14)
    m.box("Body", (2.0, 0.32, 0.36), (0, 1.72, 0.66), BL, bevel=0.12)

def o03(m):  # Mailbox
    BL, BD, CR = "2F5FC4", "1B2F6B", "F0553F"
    def arch(r, z0, zc, y, n=8):
        return [(-r, y, z0), (r, y, z0)] + [(r * math.cos(PI * i / n), y, zc + r * math.sin(PI * i / n)) for i in range(n + 1)]
    out = lambda y: arch(0.85, 2.0, 2.75, y)
    inn = lambda y: arch(0.7, 2.15, 2.75, y)
    m.loft("Body", [out(1.3), out(-1.3), inn(-1.3), inn(1.1)], lambda j, s: BL if j == 0 else BD)
    for y0, y1 in ((-1.36, -1.12), (1.12, 1.36)):
        big, small = (lambda y: arch(0.95, 1.92, 2.75, y)), (lambda y: arch(0.76, 2.09, 2.75, y))
        m.loft("Body", [big(y0), big(y1), small(y1), small(y0), big(y0)], WHITE, cap=False)
    m.part("Door", (-0.76, -1.46, 2.75))
    m.loft("Door", [arch(0.75, 2.1, 2.75, -1.38), arch(0.75, 2.1, 2.75, -1.47)], BL)
    m.loft("Door", [arch(0.52, 2.33, 2.75, -1.45), arch(0.52, 2.33, 2.75, -1.51)], BD)
    m.loft("Door", [arch(0.43, 2.42, 2.75, -1.47), arch(0.43, 2.42, 2.75, -1.54)], BL)
    m.cyl("Door", 0.09, 0.75, (-0.76, -1.46, 2.55), LIGHT, segs=8)
    m.box("Door", (0.14, 0.16, 0.34), (0.5, -1.54, 2.6), LIGHT, bevel=0.04)
    piv = (1.05, 0.25, 2.55)
    m.cyl("Body", 0.14, 0.14, (0.9, 0.25, 2.55), WHITE, segs=8, rot=X)
    m.part("Flag", piv)
    m.cyl("Flag", 0.2, 0.14, piv, WHITE, segs=10, rot=X)
    m.cyl("Flag", 0.1, 0.18, piv, CR, segs=8, rot=X)
    m.box("Flag", (0.13, 0.15, 1.55), (1.08, 0.25, 3.32), CR)
    m.box("Flag", (0.13, 0.64, 0.46), (1.08, -0.14, 3.87), CR, bevel=0.03)
    m.cyl("Post", 0.34, 1.95, (0, 0, 1.0), "4A4756", segs=10)
    m.cyl("Post", 0.46, 0.22, (0, 0, 0.11), "4A4756", segs=10)

def o04(m):  # Barrel
    OR, OD, HP, YE = "D9601F", "A8441A", "45434B", "FFC629"
    prof = [(0, 1.05), (0.55, 1.24), (1.3, 1.36), (2.1, 1.36), (2.85, 1.24), (3.4, 1.05)]
    def rad(z):
        for (z0, r0), (z1, r1) in zip(prof, prof[1:]):
            if z <= z1: return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return prof[-1][1]
    m.loft("Body", [circle(r, z) for z, r in prof], lambda j, s: OD if s % 4 == 0 else OR)
    for z in (0.14, 0.82, 2.58, 3.26):
        zs = (z - 0.14, z - 0.07, z + 0.07, z + 0.14)
        m.loft("Hoops", [circle(rad(min(max(q, 0), 3.4)) + e, q) for q, e in zip(zs, (0.04, 0.11, 0.11, 0.04))], HP)
    st = 2 * PI / 24
    m.loft("Stripe", [circle(rad(1.3) + 0.035, 1.3, 24), circle(rad(1.7) + 0.045, 1.7, 24, st), circle(rad(2.1) + 0.035, 2.1, 24, 2 * st)],
           lambda j, s: OD if s % 4 == 0 else YE, cap=False)
    m.loft("Lid", [circle(1.08, 3.36), circle(1.08, 3.5), circle(0.9, 3.5), circle(0.88, 3.43)], lambda j, s: HP if j < 2 else OD)
    m.cyl("Lid", 0.24, 0.22, (0.3, -0.35, 3.52), OR, segs=10)
    m.cyl("Lid", 0.16, 0.06, (0.3, -0.35, 3.65), OD, segs=10)

def o05(m):  # Hydrant
    R, RD, ME, MD = "E23B33", "A8262B", "D5D8DD", "8B93A0"
    m.cyl("Body", 1.05, 0.3, (0, 0, 0.15), R, segs=12)
    m.cyl("Body", 0.9, 0.18, (0, 0, 0.38), RD, segs=12)
    m.cyl("Body", 0.72, 2.3, (0, 0, 1.6), R, segs=12)
    m.cyl("Body", 0.82, 0.22, (0, 0, 2.75), R, segs=12)
    m.cyl("Body", 0.95, 0.2, (0, 0, 2.96), ME, segs=12)
    m.loft("Body", [circle(r, z, 12) for r, z in ((0.85, 3.05), (0.74, 3.45), (0.5, 3.75), (0.22, 3.9))], lambda j, s: RD if s % 3 == 0 else R)
    m.part("Valve", (0, 0, 3.9))
    m.cyl("Valve", 0.3, 0.14, (0, 0, 3.95), ME, segs=10)
    m.cyl("Valve", 0.2, 0.3, (0, 0, 4.15), MD, segs=6)
    for i in range(8):
        a = PI / 8 + i * PI / 4
        m.cyl("Body", 0.09, 0.12, (1.0 * math.cos(a) * 0.93, 1.0 * math.sin(a) * 0.93, 0.34), ME, segs=6)
    for sx, n in ((-1, "CapL"), (1, "CapR")):
        m.cyl("Body", 0.4, 0.45, (sx * 0.82, 0, 2.05), R, segs=10, rot=X)
        m.part(n, (sx * 1.04, 0, 2.05))
        m.cyl(n, 0.5, 0.2, (sx * 1.13, 0, 2.05), ME, segs=12, rot=X)
        m.cyl(n, 0.36, 0.14, (sx * 1.27, 0, 2.05), MD, segs=10, rot=X)
        m.cyl(n, 0.18, 0.16, (sx * 1.39, 0, 2.05), ME, segs=6, rot=X)
    m.cyl("Body", 0.55, 0.35, (0, -0.78, 1.75), R, segs=12, rot=Y)
    m.part("CapFront", (0, -0.97, 1.75))
    m.cyl("CapFront", 0.66, 0.2, (0, -1.04, 1.75), ME, segs=14, rot=Y)
    m.cyl("CapFront", 0.48, 0.14, (0, -1.18, 1.75), MD, segs=12, rot=Y)
    m.cyl("CapFront", 0.27, 0.18, (0, -1.3, 1.75), ME, segs=6, rot=Y)

def o06(m):  # Truck
    G, GD, GL = "7FAE52", "4C6E31", "AEDBEA"
    m.box("Body", (1.5, 4.3, 0.4), (0, 0.15, 0.95), DARK)
    # cabine
    m.box("Body", (2.1, 1.75, 0.85), (0, -1.15, 1.5), G, bevel=0.14)
    bot, top = rect(1.0, -1.62, -0.3, 1.9), rect(0.88, -1.35, -0.32, 2.95)
    m.loft("Body", [bot, top], G)
    m.box("Body", (1.85, 1.15, 0.16), (0, -0.83, 2.98), G)
    ins = (0, -0.9, 2.4)
    pane(m, "Body", (bot[0], bot[1], top[1], top[0]), GL, ins, v=(0.14, 0.86))
    pane(m, "Body", (bot[1], bot[2], top[2], top[1]), GL, ins, u=(0.12, 0.8), v=(0.18, 0.82))
    pane(m, "Body", (bot[3], bot[0], top[0], top[3]), GL, ins, u=(0.2, 0.88), v=(0.18, 0.82))
    pane(m, "Body", (bot[2], bot[3], top[3], top[2]), GL, ins, u=(0.2, 0.8), v=(0.4, 0.8))
    m.prism("Body", [(-2.3, 1.15), (-2.3, 1.76), (-2.08, 1.98), (-1.55, 2.02), (-1.55, 1.15)], 1.6, G, axis="X")
    m.box("Body", (0.9, 0.1, 0.35), (0, -2.33, 1.5), TIRE)
    for z in (1.43, 1.57):
        m.box("Body", (0.8, 0.05, 0.06), (0, -2.38, z), GREY)
    m.box("Body", (2.2, 0.35, 0.38), (0, -2.35, 1.0), LIGHT, bevel=0.1)
    for sx in (-1, 1):
        m.box("Body", (0.14, 0.14, 0.6), (sx * 0.4, -2.55, 1.15), LIGHT)
        m.cyl("Body", 0.23, 0.14, (sx * 0.68, -2.3, 1.55), LIGHT, segs=8, rot=Y)
        m.cyl("Body", 0.17, 0.06, (sx * 0.68, -2.39, 1.55), "FFF2B8", segs=8, rot=Y)
        m.box("Body", (0.28, 0.12, 0.45), (sx * 1.24, -1.45, 2.25), DARK)
        bar(m, "Body", (sx * 0.98, -1.45, 2.1), (sx * 1.2, -1.45, 2.2), 0.04, DARK)
        m.box("Body", (0.05, 0.25, 0.08), (sx * 1.06, -0.55, 1.75), DARK)
    # cacamba
    m.box("Bed", (2.15, 2.35, 0.2), (0, 1.15, 1.45), GD)
    m.box("Body", (1.3, 2.2, 0.26), (0, 1.15, 1.24), DARK)
    for sx in (-1, 1):
        m.box("Bed", (0.16, 2.35, 0.85), (sx * 1.0, 1.15, 1.95), G)
        m.box("Bed", (0.22, 2.4, 0.14), (sx * 1.0, 1.15, 2.43), GD)
        for y in (0.08, 0.8, 1.52, 2.24):
            m.box("Bed", (0.22, 0.14, 0.85), (sx * 1.03, y, 1.95), GD)
        m.box("Bed", (0.34, 0.12, 0.18), (sx * 0.72, 2.34, 1.25), "D8402F")
    for y in (0.08, 2.24):
        m.box("Bed", (2.15, 0.16, 0.85), (0, y, 1.95), G)
        m.box("Bed", (2.2, 0.22, 0.14), (0, y, 2.43), GD)
    m.box("Bed", (1.4, 0.06, 0.45), (0, 2.34, 1.95), GD)
    m.cyl("Body", 0.33, 0.7, (-0.85, 0.3, 0.85), GREY, segs=10, rot=Y)
    m.cyl("Body", 0.33, 0.7, (0.85, 0.3, 0.85), GREY, segs=10, rot=Y)
    for sx in (-1, 1):
        s = "L" if sx < 0 else "R"
        wheel(m, "WheelF" + s, (sx * 1.03, -1.3, 0.62), 0.62, 0.48, GREY, segs=10)
        wheel(m, "WheelB" + s, (sx * 1.03, 1.45, 0.66), 0.66, 0.52, GREY, segs=10)
        arch(m, "Body", sx * 1.07, -1.3, 0.62, 0.66, 0.8, 0.62, DARK)
        arch(m, "Body", sx * 1.07, 1.45, 0.66, 0.7, 0.84, 0.62, DARK)

def o07(m):  # Ice Cream kiosk
    PK, CR, TQ, TD, W1, W2 = "FF9DBC", "FFF0D2", "45C8C4", "228A91", "E7A84E", "B9742C"
    m.box("Base", (2.3, 2.1, 0.22), (0, 0, 0.45), "5A4650", bevel=0.06)
    for sx in (-1, 1):
        for sy in (-1, 1):
            n = f"Wheel{'F' if sy < 0 else 'B'}{'L' if sx < 0 else 'R'}"
            wheel(m, n, (sx * 0.9, sy * 0.75, 0.22), 0.22, 0.18, GREY, segs=10)
    m.box("Body", (2.1, 1.9, 0.9), (0, 0, 1.0), PK, bevel=0.08)
    m.box("Body", (2.0, 1.8, 1.45), (0, 0, 2.1), CR, bevel=0.08)
    m.box("Body", (2.16, 1.96, 0.14), (0, 0, 1.48), WHITE, bevel=0.04)
    m.box("Window", (1.45, 0.08, 0.9), (0, -0.92, 2.12), TD, bevel=0.03)
    m.box("Window", (1.22, 0.06, 0.75), (0, -0.96, 2.15), TQ)
    m.box("Window", (0.09, 0.05, 0.75), (0, -0.99, 2.15), WHITE)
    m.box("Body", (1.7, 0.4, 0.13), (0, -1.08, 1.58), WHITE, bevel=0.04)
    m.box("Body", (0.95, 0.08, 1.7), (0, 0.93, 1.55), "EBD2AC", bevel=0.03)
    m.box("Body", (0.1, 0.12, 0.35), (0.3, 0.99, 1.7), DARK)
    # toldo com recortes
    n = 32
    def sq(r, z, scallop=0.0):
        pts = []
        for i in range(n):
            a = 2 * PI * i / n + PI / 4
            c, s = math.cos(a), math.sin(a)
            k = r / (abs(c) ** 4 + abs(s) ** 4) ** 0.25
            pts.append((c * k, s * k * 0.93, z - (scallop if i % 2 else 0)))
        return pts
    m.part("Canopy", (0, 0, 2.95))
    m.loft("Canopy", [sq(1.3, 2.8, 0.17), sq(1.36, 3.08), sq(1.18, 3.4), sq(0.78, 3.65)],
           lambda j, s: PK if (s // 2) % 2 else CR)
    m.box("Body", (1.25, 1.2, 0.14), (0, 0, 3.7), CR, bevel=0.04)
    # casquinha reta, boca para cima com bola de creme, 35 graus, ponta enterrada no prato
    base = Vector((0.3, 0, 3.58)); m.part("Cone", tuple(base))
    tilt = math.radians(35)
    ax, u, v = Vector((-math.sin(tilt), 0, math.cos(tilt))), Vector((math.cos(tilt), 0, math.sin(tilt))), Vector((0, 1, 0))
    def cr(r, h, off=0.0):
        return [tuple(base + ax * h + (u * x + v * y)) for x, y, _ in circle(r, 0, 12, off)]
    m.loft("Cone", [cr(0.07 + 0.59 * k / 4, 1.25 * k / 4, k * PI / 12) for k in range(5)],
           lambda j, s: "F2C275" if (j + s) % 2 else "E7A84E")
    m.loft("Cone", [cr(0.66, 1.22), cr(0.73, 1.22), cr(0.73, 1.37), cr(0.55, 1.37), cr(0.55, 1.22)], "E7A84E", cap=False)
    m.ball("Cone", 0.6, tuple(base + ax * 1.42), "FFF0D2", sub=2, scale=(1, 1, 0.85), rot=(0, -tilt, 0))

def o08(m):  # Food Cart
    YE, OR, CR, RD, PO, WD = "FFBE2E", "F07C24", "F7EBD0", "D9402F", "D8D5CC", "9C5A2C"
    m.box("Body", (2.9, 1.7, 0.95), (0, 0, 1.25), YE, bevel=0.07)
    m.box("Body", (2.94, 1.74, 0.34), (0, 0, 0.82), OR, bevel=0.05)
    m.box("Body", (3.15, 1.95, 0.16), (0, 0, 1.8), CR, bevel=0.05)
    m.box("Body", (2.3, 0.05, 0.5), (0, -0.86, 1.35), "F5A623")
    for x, z in ((-0.5, 1.45), (-0.5, 1.05), (0.75, 1.45), (0.75, 1.05)):
        m.box("Body", (1.1 if x < 0 else 0.8, 0.06, 0.34), (x, 0.87, z), WD)
        m.box("Body", (0.22, 0.05, 0.07), (x, 0.92, z), CR)
    for sx in (-1, 1):
        for sy in (-1, 1):
            bar(m, "Frame", (sx * 1.36, sy * 0.76, 1.85), (sx * 1.36, sy * 0.76, 3.64 + (0.3 if sy > 0 else 0)), 0.085, PO)
            n = f"Wheel{'F' if sy < 0 else 'B'}{'L' if sx < 0 else 'R'}"
            wheel(m, n, (sx * 1.15, sy * 0.72, 0.34), 0.34, 0.2, GREY, segs=10)
        bar(m, "Body", (sx * 1.45, -0.6, 1.55), (sx * 1.85, -0.6, 1.55), 0.07, PO)
        bar(m, "Body", (sx * 1.45, 0.6, 1.55), (sx * 1.85, 0.6, 1.55), 0.07, PO)
        bar(m, "Body", (sx * 1.82, -0.68, 1.55), (sx * 1.82, 0.68, 1.55), 0.09, PO)
    # toldo listrado
    n = 7; w = 3.3 / n
    m.part("Awning", (0, 0.2, 3.75))
    prof = [(-1.18, 3.35), (-1.18, 3.5), (-0.35, 4.05), (0.5, 4.18), (1.1, 4.0), (1.1, 3.85), (0.5, 4.0), (-0.35, 3.88)]
    for i in range(n):
        x = -1.65 + (i + 0.5) * w
        c = RD if i % 2 == 0 else CR
        m.prism("Awning", prof, w, c, axis="X", at=(x, 0, 0))
        for y, z in ((-1.18, 3.42), (1.1, 3.9)):
            m.prism("Awning", [(-w / 2, 0.02), (-w / 2, -0.14), (-w / 4, -0.27), (w / 4, -0.27), (w / 2, -0.14), (w / 2, 0.02)],
                    0.07, c, axis="Y", at=(x, y, z))
    for sx in (-1, 1):
        m.prism("Awning", [(-1.12, 3.45), (1.06, 3.9), (0.5, 4.08), (-0.35, 3.95)], 0.08, RD, axis="X", at=(sx * 1.6, 0, 0))
    # vitrine baixa na frente da comida (regiao do brilho da cura)
    for z in (1.9, 2.27): m.box("Window", (1.72, 0.09, 0.08), (0.05, -0.74, z), PO)
    for x in (-0.79, 0.89): m.box("Window", (0.08, 0.09, 0.4), (x, -0.74, 2.08), PO)
    m.box("Food", (1.55, 0.5, 0.24), (0.05, -0.35, 1.99), WD)
    # comidas grandes
    for x in (-0.85, -0.25):
        m.ball("Food", 0.24, (x, -0.35, 2.17), "E0933C", sub=1, scale=(1.1, 1, 0.75))
        m.cyl("Food", 0.25, 0.07, (x, -0.35, 2.13), "7A3B22", segs=10)
    m.cyl("Food", 0.17, 0.5, (0.55, -0.35, 2.36), RD, segs=10, r2=0.21)
    m.cyl("Food", 0.04, 0.3, (0.55, -0.35, 2.72), WHITE, segs=6)
    m.cyl("Food", 0.14, 0.42, (1.0, -0.3, 2.08), "FFD23A", segs=8)

def o09(m):  # Plane
    CO, NV, GL = "EF604A", "27498C", "2286D6"
    def ring(y, r, z):
        return [(r * math.cos(2 * PI * i / 14), y, z + r * math.sin(2 * PI * i / 14)) for i in range(14)]
    prof = [(-1.95, 0.55, 0), (-1.55, 0.82, 0), (-1.15, 0.95, 0), (-0.95, 0.97, 0), (0.3, 0.95, 0),
            (1.2, 0.65, 0.1), (1.6, 0.45, 0.22), (2.1, 0.25, 0.36)]
    def col(j, s):
        belly = 7 <= s <= 12
        if j in (0, 1): return CO
        if j == 2 or j == 5: return NV
        return NV if belly else WHITE
    m.loft("Body", [ring(y, r, z) for y, r, z in prof], col)
    def top(x, y):  # altura da casca da fuselagem
        for (y0, r0, z0), (y1, r1, z1) in zip(prof, prof[1:]):
            if y <= y1: break
        t = (y - y0) / (y1 - y0); r = r0 + (r1 - r0) * t
        return z0 + (z1 - z0) * t + math.sqrt(max(r * r - x * x, 0))
    def frame(rx, ry, dz):
        pts = []
        for i in range(16):
            a = 2 * PI * i / 16
            x, y = rx * math.cos(a), -0.25 + ry * math.sin(a)
            pts.append((x, y, top(x, y) + dz))
        return pts
    m.loft("Body", [frame(0.76, 1.08, -0.08), frame(0.74, 1.06, 0.1), frame(0.57, 0.86, 0.14), frame(0.55, 0.84, -0.08), frame(0.76, 1.08, -0.08)], CO, cap=False)
    m.cyl("Body", 0.23, 0.14, (0, 2.14, 0.36), "8F97A3", segs=10, rot=Y)
    m.cyl("Body", 0.13, 0.06, (0, 2.22, 0.36), TIRE, segs=8, rot=Y)
    m.ball("Canopy", 0.66, (0, -0.25, 0.85), GL, sub=3, scale=(0.95, 1.4, 1.0))
    m.part("Propeller", (0, -2.02, 0))
    m.cyl("Propeller", 0.28, 0.4, (0, -2.15, 0), WHITE, segs=10, r2=0.06, rot=Y)
    for k in range(3):
        a = k * 2 * PI / 3 + PI / 2
        d = Vector((math.cos(a), 0, math.sin(a)))
        m.box("Propeller", (0.75, 0.07, 0.24), tuple(Vector((0, -2.08, 0)) + d * 0.52), LIGHT, rot=(0, -a, 0), bevel=0.03)
    for sx in (-1, 1):
        def slab(part, pts, z, th, c):
            m.prism(part, [(sx * a, b) for a, b in pts], th, c, axis="Z", at=(0, 0, z))
        le = lambda x: -0.75 + (x - 0.6) / 1.35 * 0.49
        slab("Body", [(0.6, -0.75), (1.95, -0.26), (1.95, 0.5), (0.6, 0.5)], -0.02, 0.33, WHITE)
        slab("Body", [(1.95, -0.26), (2.5, -0.11), (2.62, 0.08), (2.6, 0.46), (2.45, 0.55), (1.95, 0.5)], -0.02, 0.33, CO)
        for x0, x1, c in ((1.15, 1.42, NV), (1.42, 1.66, CO)):
            slab("Body", [(x0, le(x0) - 0.015), (x1, le(x1) - 0.015), (x1, 0.515), (x0, 0.515)], -0.02, 0.36, c)
        slab("Body", [(0.15, 1.2), (1.5, 1.75), (1.5, 2.15), (0.15, 2.1)], 0.3, 0.14, WHITE)
        slab("Body", [(1.1, 1.59), (1.52, 1.76), (1.52, 2.17), (1.1, 2.16)], 0.3, 0.17, CO)
        bar(m, "Body", (sx * 0.5, -0.7, -0.7), (sx * 0.68, -0.7, -1.15), 0.08, DARK)
        wheel(m, "Wheel" + ("L" if sx < 0 else "R"), (sx * 0.72, -0.7, -1.18), 0.27, 0.2, GREY, segs=10)
    m.prism("Body", [(1.0, 0.5), (2.15, 0.45), (2.3, 1.65), (1.78, 1.7)], 0.18, CO, axis="X")
    m.prism("Body", [(1.64, 0.62), (1.86, 0.6), (2.15, 1.6), (1.95, 1.61)], 0.21, NV, axis="X")
    bar(m, "Body", (0, 1.4, -0.2), (0, 1.55, -0.62), 0.06, DARK)
    wheel(m, "WheelTail", (0, 1.55, -0.68), 0.16, 0.14, GREY, segs=8)

def o10(m):  # Oil Tank
    ST, HP, AM, FT = "66707F", "A9B2BF", "F29A1F", "596270"
    degs = [-12, 12, 40, 65, 90, 115, 140, 168, 192, 220, 245, 270, 295, 320]
    def ring(x, r):
        return [(x, r * math.cos(math.radians(a)), 2.0 + r * math.sin(math.radians(a))) for a in degs]
    m.loft("Body", [ring(x, r) for x, r in ((-2.2, 0.3), (-2.1, 0.7), (-1.9, 1.05), (-1.6, 1.3), (1.6, 1.3), (1.9, 1.05), (2.1, 0.7), (2.2, 0.3))], ST)
    for a0, a1 in ((-12, 12), (168, 192)):
        def sr(x, a, r): return (x, r * math.cos(math.radians(a)), 2.0 + r * math.sin(math.radians(a)))
        m.loft("Stripe", [[sr(x, a0, 1.27), sr(x, a0, 1.34), sr(x, a1, 1.34), sr(x, a1, 1.27)] for x in (-1.62, 1.62)], AM)
    for x in (-1.0, 1.0):
        m.loft("Hoops", [ring(x + d, 1.3 + e) for d, e in ((-0.2, -0.02), (-0.14, 0.1), (0.14, 0.1), (0.2, -0.02))], HP)
        arc = [(1.27 * math.cos(math.radians(d)), 2.0 + 1.27 * math.sin(math.radians(d))) for d in (320, 295, 270, 245, 220)]
        m.prism("Feet", arc + [(-1.15, 0.2), (-0.55, 0.2), (-0.3, 0.45), (0.3, 0.45), (0.55, 0.2), (1.15, 0.2)], 0.5, FT, axis="X", at=(x, 0, 0))
        for sy in (-1, 1):
            m.box("Feet", (1.0, 0.65, 0.24), (x, sy * 0.9, 0.12), HP, bevel=0.06)
    m.cyl("Hatch", 0.45, 0.2, (0, 0, 3.32), HP, segs=12)
    m.cyl("Hatch", 0.32, 0.12, (0, 0, 3.47), ST, segs=12)
    m.cyl("Dial", 0.55, 0.22, (0, -1.38, 2.15), HP, segs=14, rot=Y)
    m.cyl("Dial", 0.43, 0.06, (0, -1.5, 2.15), WHITE, segs=14, rot=Y)
    m.part("Needle", (0, -1.56, 2.15))
    m.box("Needle", (0.09, 0.05, 0.42), (-0.1, -1.55, 2.27), "D93A2E", rot=(0, -0.7, 0))
    m.cyl("Needle", 0.08, 0.1, (0, -1.55, 2.15), BLACK, segs=8, rot=Y)
    pts = [(0, -1.45, 1.65), (0, -1.45, 1.05), (1.45, -1.45, 1.05), (1.45, -1.1, 1.35)]
    for a, b in zip(pts, pts[1:]): bar(m, "Pipe", a, b, 0.1, LIGHT, segs=8)
    for p in pts[1:3]: m.ball("Pipe", 0.14, p, HP, sub=1)

def o11(m):  # Excavator (X esticado 1.3 no fim)
    YE, YD, GL, FR, TK, PIS = "FFC22E", "E59A1F", "3E6488", "23242B", "2E2E36", "C9CFD6"
    def stadium(y0, y1, z, r, n=5):
        return [(y1 + r * math.sin(PI * i / n), z - r * math.cos(PI * i / n)) for i in range(n + 1)] + \
               [(y0 - r * math.sin(PI * i / n), z + r * math.cos(PI * i / n)) for i in range(n + 1)]
    for sx, n in ((-1, "TrackL"), (1, "TrackR")):
        m.prism(n, stadium(-1.1, 1.1, 0.5, 0.5), 0.62, TK, axis="X", at=(sx * 0.95, 0, 0))
        m.prism(n, stadium(-1.1, 1.1, 0.5, 0.3), 0.68, YD, axis="X", at=(sx * 0.95, 0, 0))
        for y in (-1.1, -0.37, 0.37, 1.1):
            m.cyl(n, 0.19, 0.74, (sx * 0.95, y, 0.5), DARK, segs=8, rot=X)
        for y in (-1.1, -0.55, 0, 0.55, 1.1):
            for z in (0.02, 0.98):
                m.box(n, (0.66, 0.22, 0.08), (sx * 0.95, y, z), BLACK)
    m.box("Chassis", (1.4, 1.5, 0.4), (0, 0, 0.75), DARK)
    m.cyl("Chassis", 0.7, 0.2, (0, 0, 1.05), DARK, segs=12)
    m.box("Body", (2.3, 2.45, 0.75), (0, 0.3, 1.5), YE, bevel=0.14)
    m.box("Body", (2.15, 0.6, 0.95), (0, 1.55, 1.62), YE, bevel=0.22)
    m.box("Body", (1.2, 1.0, 0.45), (-0.5, 1.0, 2.0), YD, bevel=0.1)
    m.cyl("Body", 0.13, 0.6, (-0.8, 1.15, 2.4), TK, segs=8)
    for x in (-0.8, -0.5, -0.2):
        m.box("Body", (0.12, 0.7, 0.04), (x, 0.95, 2.235), BLACK)
    for sx in (-1, 1):
        m.box("Body", (0.3, 0.06, 0.18), (sx * 0.6, 1.87, 1.7), "D8402F")
    # cabine (+X)
    cx = 0.66
    cab = [(-1.0, 1.85), (0.75, 1.85), (0.75, 3.45), (-0.55, 3.45), (-1.0, 2.75)]
    m.prism("Cab", cab, 1.16, YE, axis="X", at=(cx, 0, 0))
    m.box("Cab", (1.28, 1.45, 0.16), (cx, 0.1, 3.5), YD, bevel=0.05)
    frame = [(-0.92, 1.98), (0.66, 1.98), (0.66, 3.34), (-0.5, 3.34), (-0.92, 2.7)]
    m.prism("Cab", frame, 1.19, FR, axis="X", at=(cx, 0, 0))
    win = [(-0.82, 2.08), (0.56, 2.08), (0.56, 3.24), (-0.45, 3.24), (-0.82, 2.66)]
    m.prism("Cab", win, 1.22, GL, axis="X", at=(cx, 0, 0))
    m.box("Cab", (0.07, 0.09, 1.22), (cx + 0.62, -0.05, 2.66), YE)
    def front(part, z0, z1, w, t, c):  # placa sobre o para-brisa inclinado
        f = lambda z: -1.0 + (z - 2.75) * 0.643
        m.prism(part, [(f(z0) - t, z0), (f(z0) + 0.03, z0), (f(z1) + 0.03, z1), (f(z1) - t, z1)], w, c, axis="X", at=(cx, 0, 0))
    front("Cab", 2.79, 3.37, 1.0, 0.02, FR)
    front("Cab", 2.87, 3.29, 0.86, 0.04, GL)
    m.box("Cab", (1.0, 0.04, 0.68), (cx, -1.005, 2.34), FR)
    m.box("Cab", (0.86, 0.04, 0.54), (cx, -1.03, 2.34), GL)
    # braco: lanca -> haste -> cacamba
    ax = -0.17
    A, B, C = Vector((ax, -0.62, 1.75)), Vector((ax, -1.95, 3.73)), Vector((ax, -2.82, 1.75))
    m.part("Boom", tuple(A)); m.part("Stick", tuple(B)); m.part("Bucket", tuple(C))
    def arm(part, pts, th, c, x=ax):
        m.prism(part, pts, th, c, axis="X", at=(x, 0, 0))
    arm("Boom", [(-0.3, 1.6), (-1.05, 3.88), (-1.4, 4.13), (-2.05, 3.98), (-2.1, 3.53), (-1.55, 3.43), (-0.9, 1.45), (-0.55, 1.4)], 0.42, YE)
    arm("Stick", [(-1.72, 3.81), (-2.18, 3.88), (-3.02, 1.85), (-2.74, 1.55), (-2.55, 1.75)], 0.4, YE)
    for p, pos in (("Boom", A), ("Stick", B), ("Bucket", C)):
        m.cyl(p, 0.2, 0.46, tuple(pos), DARK, segs=8, rot=X)
    for sx in (-0.26, 0.26):  # pistao decorativo colado na lanca (gira junto, nunca solta)
        bar(m, "Boom", (ax + sx * 0.85, -0.72, 1.85), (ax + sx * 0.85, -1.17, 3.15), 0.08, DARK)
        bar(m, "Boom", (ax + sx * 0.85, -1.17, 3.15), (ax + sx * 0.85, -1.42, 3.75), 0.055, PIS)
    def bk(pts): return [(C.y + 1.25 * (y + 3.2), C.z + 1.25 * (z - 1.7)) for y, z in pts]
    # concha: duas laterais + fundo/frente em casca; topo/traseira abertos, interior escuro
    side = bk([(-3.0, 1.85), (-3.5, 1.72), (-3.9, 1.25), (-3.85, 0.75), (-3.0, 0.65), (-2.65, 0.92)])
    for sx in (-0.34, 0.34): arm("Bucket", side, 0.1, YE, ax + sx)
    out = bk([(-3.5, 1.72), (-3.9, 1.25), (-3.85, 0.75), (-3.0, 0.65), (-2.65, 0.92)])
    inn = bk([(-3.42, 1.62), (-3.77, 1.21), (-3.73, 0.87), (-3.02, 0.78), (-2.74, 1.01)])
    ring = lambda x: [(x, y, z) for y, z in out + inn[::-1]]
    n = len(out) * 2
    m.add("Bucket", ring(ax - 0.31) + ring(ax + 0.31),
          [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] +
          [(k + i, k + i + 1, k + n - 2 - i, k + n - 1 - i) for k in (0, n) for i in range(len(out) - 1)],
          [YE] * 4 + [YD] + ["8A5E17"] * 4 + [YD] + [YE] * 8)
    for x in (-0.27, 0, 0.27):
        arm("Bucket", bk([(-3.72, 0.93), (-4.18, 0.64), (-4.18, 0.5), (-3.62, 0.62)]), 0.2, "F4F2EC", ax + x)
    for p in m.parts.values():
        p["v"] = [Vector((v.x * 1.3, v.y, v.z)) for v in p["v"]]; p["pivot"].x *= 1.3

def o12(m):  # Cooling Tower
    CO, CD, RIM, CY, HOLE = "C3C7CA", "9DA3A9", "4C525C", "27C9DE", "1E2128"
    prof = [(0.5, 1.55), (1.2, 1.32), (2.0, 1.13), (2.7, 1.07), (3.4, 1.13), (3.95, 1.25)]
    def rad(z):
        for (z0, r0), (z1, r1) in zip(prof, prof[1:]):
            if z <= z1: return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return prof[-1][1]
    m.loft("Body", [circle(r, z) for z, r in prof], lambda j, s: CD if s % 4 == 0 else CO, cap=False)
    for z in (1.0, 3.55):
        m.loft("Accent", [circle(rad(z) + 0.035, z), circle(rad(z + 0.2) + 0.035, z + 0.2)], CY, cap=False)
    m.loft("Rim", [circle(r, z) for r, z in ((1.24, 3.9), (1.45, 4.0), (1.45, 4.4), (1.15, 4.4), (0.95, 3.6), (0.0001, 3.6))],
           lambda j, s: HOLE if j >= 3 else RIM, cap=False)
    m.loft("Base", [circle(r, z) for r, z in ((1.75, 0.4), (1.75, 0.66), (1.55, 0.75))], CO)
    m.cyl("Base", 1.35, 0.45, (0, 0, 0.22), RIM, segs=16)
    for i in range(12):
        a = 2 * PI * i / 12
        m.box("Base", (0.34, 0.36, 0.45), (1.62 * math.cos(a), 1.62 * math.sin(a), 0.225), CD, rot=(0, 0, a), bevel=0.05)
    zs = [0.7, 1.2, 1.6, 2.0]
    lx = lambda z: -(rad(z) + 0.06)
    for sy in (-0.2, 0.2):
        for z0, z1 in zip(zs, zs[1:]): bar(m, "Ladder", (lx(z0), sy, z0), (lx(z1), sy, z1), 0.05, RIM, segs=4)
    for z in (0.95, 1.2, 1.4, 1.6, 1.8):
        bar(m, "Ladder", (lx(z), -0.2, z), (lx(z), 0.2, z), 0.04, RIM, segs=4)
    pts = [(1.7, 0, 0.6), (1.7, 0, 1.55), (1.2, 0, 1.55)]
    for a, b in zip(pts, pts[1:]): bar(m, "Pipe", a, b, 0.12, LIGHT, segs=8)
    m.ball("Pipe", 0.16, pts[1], RIM, sub=1)

def o13(m):  # ATM
    G, GD, GR, GRD, TQ, KEY = "22A66A", "167048", "565D69", "3A3F49", "3BE3D6", "C9CFD6"
    side = [(-0.55, 0), (-0.95, 1.6), (-1.15, 1.75), (-1.15, 2.0), (-0.8, 2.05), (-0.5, 3.75), (-0.2, 4.0), (0.8, 4.0), (0.8, 0)]
    side[0] = (-0.95, 0)
    m.prism("Body", side, 2.3, G, axis="X")
    for sx in (-1, 1):
        m.prism("Panels", [(-0.55, 0.15), (-0.55, 1.8), (-0.25, 3.7), (0.68, 3.7), (0.68, 0.15)], 0.08, GR, axis="X", at=(sx * 1.17, 0, 0))
    m.box("Panels", (2.0, 0.08, 3.6), (0, 0.82, 2.0), GR, bevel=0.03)
    m.box("Panels", (1.5, 0.06, 1.3), (0, 0.87, 1.1), GRD)
    for z in (3.4, 3.2): m.box("Panels", (0.8, 0.05, 0.09), (0.4, 0.88, z), GRD)
    m.box("Panels", (2.34, 1.05, 0.16), (0, 0.27, 4.02), GRD, bevel=0.04)
    # tela na face inclinada
    q = [(-1.15, -0.8, 2.05), (1.15, -0.8, 2.05), (1.15, -0.5, 3.75), (-1.15, -0.5, 3.75)]
    ins = (0, 0.2, 2.8)
    pane(m, "Body", q, GD, ins, u=(0.1, 0.9), v=(0.1, 0.93), t=0.05)
    pane(m, "Screen", q, TQ, ins, u=(0.18, 0.82), v=(0.2, 0.84), t=0.09)
    pane(m, "Screen", q, "0F8F8C", ins, u=(0.25, 0.55), v=(0.62, 0.72), t=0.11)
    pane(m, "Screen", q, "0F8F8C", ins, u=(0.25, 0.7), v=(0.45, 0.53), t=0.11)
    m.box("Keypad", (2.0, 0.55, 0.14), (0, -0.98, 2.02), GR, rot=(0.22, 0, 0), bevel=0.04)
    for i in range(3):
        for j in range(2):
            m.box("Keypad", (0.26, 0.17, 0.12), (-0.55 + i * 0.34, -1.08 + j * 0.24, 2.08 + j * 0.055), KEY, rot=(0.22, 0, 0))
    m.box("Keypad", (0.3, 0.42, 0.12), (0.62, -0.97, 2.1), KEY, rot=(0.22, 0, 0))
    m.box("Slot", (1.3, 0.12, 0.38), (0, -0.93, 1.3), GRD, bevel=0.04)
    m.box("Slot", (0.9, 0.08, 0.1), (0, -1.0, 1.3), BLACK)
    m.box("Payout", (1.5, 0.14, 0.55), (0, -0.93, 0.6), GD, bevel=0.05)
    m.box("Payout", (1.15, 0.1, 0.3), (0, -0.98, 0.6), BLACK)
    m.box("Body", (2.4, 1.85, 0.18), (0, -0.08, 0.05), GRD, bevel=0.05)

def o14(m):  # Armored Truck
    S, SL, SD, GL, GN, GO = "7F92AA", "A3B3C7", "4A586B", "2C3E55", "2F8F57", "E3B53B"
    m.box("Body", (1.7, 4.3, 0.45), (0, 0, 0.8), DARK)
    m.box("Body", (2.3, 2.65, 1.95), (0, 0.85, 2.05), S, bevel=0.2)
    m.box("Body", (1.7, 1.9, 0.16), (0, 0.85, 3.08), SL)
    cab = [(-1.3, 1.0), (-0.45, 1.0), (-0.45, 3.02), (-1.05, 3.02), (-1.3, 2.3)]
    m.prism("Body", cab, 2.2, S, axis="X")
    m.box("Body", (2.3, 0.45, 0.16), (0, -0.98, 3.02), SL)
    pane(m, "Body", [(-1.1, -1.3, 2.3), (1.1, -1.3, 2.3), (1.1, -1.05, 3.02), (-1.1, -1.05, 3.02)], GL, (0, -0.6, 2.4), v=(0.1, 0.82))
    m.prism("Body", [(-2.1, 1.0), (-1.25, 1.0), (-1.25, 2.3), (-1.95, 2.1), (-2.15, 1.85)], 1.6, SL, axis="X")
    m.box("Body", (1.3, 0.08, 0.92), (0, -2.14, 1.45), LIGHT)
    m.box("Body", (1.08, 0.1, 0.72), (0, -2.17, 1.45), SD)
    for z in (1.25, 1.45, 1.65): m.box("Body", (0.9, 0.06, 0.09), (0, -2.23, z), BLACK)
    m.box("Body", (2.35, 0.38, 0.42), (0, -2.2, 0.9), DARK, bevel=0.1)
    m.box("Body", (2.35, 0.3, 0.38), (0, 2.25, 0.9), DARK, bevel=0.08)
    for sx in (-1, 1):
        s = "L" if sx < 0 else "R"
        m.box("Body", (0.18, 0.2, 0.75), (sx * 0.6, -2.38, 1.05), DARK)
        m.cyl("Body", 0.23, 0.14, (sx * 0.92, -2.02, 1.5), LIGHT, segs=8, rot=Y)
        m.cyl("Body", 0.17, 0.06, (sx * 0.92, -2.11, 1.5), "FFF2B8", segs=8, rot=Y)
        m.box("Body", (0.4, 0.55, 0.55), (sx * 0.9, -1.72, 1.38), S, bevel=0.14)
        m.box("Body", (0.14, 0.14, 0.45), (sx * 1.24, -1.15, 2.4), DARK)
        pane(m, "Body", [(sx * 1.1, -1.18, 2.3), (sx * 1.1, -0.55, 2.3), (sx * 1.1, -0.55, 2.82), (sx * 1.1, -1.0, 2.82)], GL, (0, -0.8, 2.5), u=(0, 1), v=(0, 1))
        for y in (0.35, 1.3):
            m.box("Body", (0.06, 0.55, 0.2), (sx * 1.16, y, 2.55), GL)
        m.box("Body", (0.06, 3.4, 0.14), (sx * 1.16, 0.35, 1.9), GN)
        m.box("Body", (0.06, 3.4, 0.07), (sx * 1.162, 0.35, 1.73), GO)
        m.box("Body", (0.05, 0.05, 1.3), (sx * 1.13, -0.5, 1.7), SD)
        m.box("Body", (0.05, 0.22, 0.08), (sx * 1.15, -0.72, 1.55), DARK)
        door = "Door" + s
        m.part(door, (sx * 0.95, 2.28, 2.0))
        m.box(door, (0.9, 0.1, 1.75), (sx * 0.48, 2.23, 2.0), SL)
        m.box(door, (0.45, 0.05, 0.18), (sx * 0.48, 2.26, 2.55), GL)
        m.box(door, (0.38, 0.1, 0.1), (sx * 0.24, 2.3, 1.85), DARK)
        for z in (1.45, 2.6): m.box(door, (0.3, 0.1, 0.16), (sx * 0.95, 2.27, z), DARK)
        m.box("Body", (0.14, 0.1, 0.3), (sx * 1.02, 2.2, 1.3), "D8402F")
        for y, n in ((-1.45, "F"), (1.4, "B")):
            wheel(m, f"Wheel{n}{s}", (sx * 1.08, y, 0.65), 0.65, 0.48, "B9C2CE", segs=10)
            arch(m, "Body", sx * 1.1, y, 0.65, 0.69, 0.83, 0.56, SD, n=4)

def o15(m):  # Bank Vault
    ST, BG, GO, GOD, IN, INL = "565C67", "718AA3", "C9A445", "94782C", "B8742A", "FFC552"
    def sq(a, y, ch=0.35, z=2.0):
        pts = [(a, a - ch), (a - ch, a), (-a + ch, a), (-a, a - ch), (-a, -a + ch), (-a + ch, -a), (a - ch, -a), (a, -a + ch)]
        return [(x, y, z + q) for x, q in pts]
    m.loft("Body", [sq(1.7, 1.3), sq(1.7, -1.3), sq(1.02, -1.3), sq(0.95, 0.3)], lambda j, s: ST if j == 0 else (BG if j == 1 else IN))
    pane(m, "Interior", [(-0.7, 0.3, 1.3), (0.7, 0.3, 1.3), (0.7, 0.3, 2.7), (-0.7, 0.3, 2.7)], INL, (0, 1, 2), u=(0, 1), v=(0, 1))
    for y0, y1 in ((-1.45, -1.05), (1.05, 1.45)):
        m.loft("Frame", [sq(1.86, y0, 0.4), sq(1.86, y1, 0.4), sq(1.52, y1, 0.3), sq(1.52, y0, 0.3), sq(1.86, y0, 0.4)], GO, cap=False)
    for sx in (-1, 1):
        m.box("Body", (0.1, 1.9, 2.2), (sx * 1.71, 0, 2.0), BG)
        m.box("Body", (0.08, 1.5, 1.8), (sx * 1.76, 0, 2.0), ST)
        for sy in (-1, 1):
            m.box("Feet", (0.55, 0.5, 0.35), (sx * 1.2, sy * 1.0, 0.1), DARK, bevel=0.08)
    m.box("Body", (2.6, 0.12, 2.6), (0, 1.34, 2.0), BG, bevel=0.05)
    m.box("Body", (2.1, 0.08, 2.1), (0, 1.4, 2.0), ST)
    for sx in (-1, 1):
        for y in (-0.55, 0.55):
            for z in (1.35, 2.65):
                m.box("Body", (0.1, 0.14, 0.14), (sx * 1.83, y, z), GREY)
    for x in (-0.8, 0.8):
        for z in (1.2, 2.8):
            m.box("Body", (0.14, 0.1, 0.14), (x, 1.47, z), GREY)
    hx = 1.35
    m.part("Door", (hx, -1.77, 2.0))
    m.cyl("Door", 1.38, 0.22, (0, -1.42, 2.0), GREY, segs=18, rot=Y)
    m.cyl("Door", 1.18, 0.2, (0, -1.57, 2.0), DARK, segs=18, rot=Y)
    m.cyl("Door", 0.92, 0.14, (0, -1.68, 2.0), ST, segs=18, rot=Y)
    for z in (1.3, 2.7):
        m.box("Door", (1.0, 0.16, 0.28), (0.9, -1.76, z), GO, bevel=0.05)
        m.cyl("Frame", 0.16, 0.45, (hx + 0.22, -1.6, z), GOD, segs=8)
    m.box("Door", (0.3, 0.16, 1.7), (1.3, -1.74, 2.0), GO, bevel=0.05)
    c = Vector((0, -1.93, 2.0))
    m.part("Wheel", tuple(c))
    def tor(r, y):
        return [(r * math.cos(2 * PI * i / 16), y, 2.0 + r * math.sin(2 * PI * i / 16)) for i in range(16)]
    m.loft("Wheel", [tor(0.66, -1.86), tor(0.66, -2.0), tor(0.5, -2.0), tor(0.5, -1.86), tor(0.66, -1.86)], GO, cap=False)
    for k in range(3):
        a = k * PI / 3 + PI / 2
        d = Vector((math.cos(a), 0, math.sin(a))) * 0.55
        bar(m, "Wheel", c - d, c + d, 0.065, GO)
    m.cyl("Wheel", 0.2, 0.3, (0, -1.86, 2.0), GOD, segs=10, rot=Y)

def o16(m):  # Container
    R, RL, RD, FR, BR, W = "C94A2C", "DC603C", "96331F", "5C5F68", "B9BDC4", "F4F2EC"
    W2, H, L = 1.1, 2.3, 2.1
    m.box("Body", (2 * W2 - 0.14, 2 * L - 0.14, H - 0.14), (0, 0, H / 2), R)
    for sx in (-1, 1):
        for i in range(8):
            y = -L + 0.36 + i * (2 * L - 0.72) / 7
            m.box("Body", (0.1, 0.27, H - 0.4), (sx * (W2 - 0.04), y, H / 2), RL)
    for i in range(8):
        y = -L + 0.36 + i * (2 * L - 0.72) / 7
        m.box("Body", (2 * W2 - 0.4, 0.27, 0.08), (0, y, H - 0.05), RL)
    for i in range(5):
        x = -0.72 + i * 0.36
        m.box("Body", (0.18, 0.1, H - 0.4), (x, L - 0.04, H / 2), RL)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Frame", (0.18, 0.18, H), (sx * W2, sy * L, H / 2), FR)
            for z in (0.08, H - 0.08):
                m.box("Frame", (0.3, 0.3, 0.26), (sx * W2, sy * L, z), DARK, bevel=0.04)
    for z in (0.08, H - 0.08):
        for sx in (-1, 1): m.box("Rails", (0.14, 2 * L, 0.18), (sx * W2, 0, z), RD)
        for sy in (-1, 1): m.box("Rails", (2 * W2, 0.14, 0.18), (0, sy * L, z), RD)
    for sx, n in ((-1, "DoorL"), (1, "DoorR")):
        m.part(n, (sx * 0.98, -L, H / 2))
        m.box(n, (0.94, 0.1, H - 0.34), (sx * 0.49, -L + 0.01, H / 2), R, bevel=0.03)
        for x in (0.3, 0.66):
            bar(m, n, (sx * x, -L - 0.11, 0.2), (sx * x, -L - 0.11, H - 0.2), 0.035, BR)
            for z in (0.3, H - 0.3): m.box(n, (0.14, 0.1, 0.09), (sx * x, -L - 0.08, z), FR)
        m.box(n, (0.34, 0.07, 0.09), (sx * 0.42, -L - 0.14, 0.95), FR)
        for z in (0.55, 1.15, 1.75): m.box(n, (0.14, 0.09, 0.2), (sx * 0.93, -L - 0.07, z), FR)
    for x, z, sx_, sz in ((-0.5, 1.72, 0.22, 0.22), (0.5, 1.8, 0.2, 0.06), (0.5, 1.66, 0.2, 0.06)):
        m.box("Marks", (sx_, 0.04, sz), (x, -L - 0.06, z), W)
    for sx in (-1, 1):
        m.box("Marks", (0.04, 0.27, 0.12), (sx * (W2 + 0.02), L - 0.36, 1.75), W)

IDS = {"01": ("Car", o01), "03": ("Mailbox", o03), "04": ("Barrel", o04), "05": ("Hydrant", o05), "06": ("Truck", o06),
       "07": ("IceCreamStand", o07), "08": ("FoodCart", o08), "09": ("Plane", o09), "10": ("OilTank", o10),
       "11": ("Excavator", o11), "12": ("CoolingTower", o12), "13": ("ATM", o13), "14": ("ArmoredTruck", o14),
       "15": ("BankVault", o15), "16": ("Container", o16)}
PREV = os.path.join(da.ROOT, "previews", "objects")

def build(i):
    name = f"O{i}_{IDS[i][0]}"
    da.reset(); m = da.Model(name); IDS[i][1](m); fit(m); m.build()
    st = m.export(os.path.join(da.ROOT, "objects", name), 1500)
    da.preview(os.path.join(PREV, name + ".png"))
    print("RESULT", name, st["tris"], st["size"])

def folha():
    tmp = []
    for i, (n, _) in IDS.items():
        da.reset()
        bpy.ops.wm.open_mainfile(filepath=os.path.join(da.ROOT, "objects", f"O{i}_{n}", f"O{i}_{n}.blend"))
        p = os.path.join(PREV, f"_tmp{i}.png")
        da.shoot(p, 35, 28, 360, center=(0, 0, 0), span=5.6); tmp.append(p)
    da.grid(tmp, os.path.join(PREV, "_folha_A.png"), cols=5)

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else list(IDS)
for a in args:
    folha() if a == "folha" else build(a)
