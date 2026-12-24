# O25-O33
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from b_lib import *

def part(m, name, pivot):
    m.part(name, pivot); return name

def heli():
    m = da.Model("O25_Helicopter"); G, G2, S, B, M, D = "93A744", "6E8030", "AEB4B8", "243F84", "CDD2D6", "4A4D55"
    part(m, "Body", (0, 0, 0)); part(m, "Rotor", (0, -0.15, 1.35)); part(m, "TailRotor", (-0.22, 2.55, 0.35))
    secs = [(-1.7, 0.32, 0.4, -0.15), (-1.45, 0.62, 0.72, -0.08), (-0.95, 0.8, 0.92, 0), (-0.3, 0.82, 0.95, 0), (0.25, 0.68, 0.82, 0.02), (0.75, 0.4, 0.5, 0.12), (1.05, 0.22, 0.28, 0.2)]
    secs = [(-1.72, 0.22, 0.28, -0.17), (-1.62, 0.46, 0.55, -0.12)] + secs[1:]
    def col(j, s):
        a = math.degrees(PI / 16 + TAU * (s + 0.5) / 16) % 360
        if j < 3 and 5 < a < 175: return B                    # para-brisa: nariz ate quase a porta
        if j < 2 and not 210 < a < 330: return B
        if j == 3 and 45 < a < 135: return B                  # sobe pelo teto
        if 200 < a < 340: return S
        return G
    rings = [ry(y, rx, rz_, cz, n=16) for y, rx, rz_, cz in secs]
    m.loft("Body", rings, col)
    for i in (14, 9):
        for k in range(3): bar(m, "Body", rings[k][i % 16], rings[k + 1][i % 16], 0.055, G, 4)
    for a_, b_ in zip(range(2, 7), range(3, 8)): bar(m, "Body", rings[4 if a_ in (3, 4) else 3][a_], rings[4 if b_ in (3, 4) else 3][b_], 0.055, G, 4)
    bv = surface(m, "Body")
    def painel(s, q, off, color, nx=4, nz=3):
        """janela colada no costado; q = (frente-cima, tras-cima, tras-baixo, frente-baixo) em (y, z)."""
        V = []
        for k in range(nz + 1):
            v = k / nz
            for i in range(nx + 1):
                u = i / nx
                top = Vector(q[0]).lerp(Vector(q[1]), u); bot = Vector(q[3]).lerp(Vector(q[2]), u); p = top.lerp(bot, v)
                h = bv.ray_cast(Vector((s * 5, p.x, p.y)), Vector((-s, 0, 0)))[0]
                V.append(h + Vector((s * off, 0, 0)))
        F = []
        for k in range(nz):
            for i in range(nx):
                a = k * (nx + 1) + i
                F.append((a, a + 1, a + nx + 2, a + nx + 1) if s < 0 else (a, a + nx + 1, a + nx + 2, a + 1))
        sheet(m, "Body", V, F, color)
    for s in (-1, 1):
        painel(s, ((-0.66, 0.74), (0.3, 0.62), (0.34, -0.14), (-0.82, -0.14)), 0.035, G2)
        painel(s, ((-0.56, 0.64), (0.2, 0.53), (0.23, -0.04), (-0.69, -0.04)), 0.065, B)
    m.loft("Body", [ry(0.8, 0.34, 0.38, 0.2, n=8), ry(2.0, 0.23, 0.25, 0.32, n=8), ry(2.6, 0.17, 0.19, 0.36, n=8)], G)
    plate(m, "Body", [(0, 2.25, 0.35), (0, 2.72, 1.05), (0, 3.0, 1.05), (0, 2.75, 0.35), (0, 2.8, -0.1), (0, 2.55, -0.05)], 0.18, G)
    for s in (-1, 1):
        bar(m, "Body", (s * 0.68, -1.35, -1.27), (s * 0.68, 0.85, -1.27), 0.12, M, 6)
        bar(m, "Body", (s * 0.68, -1.35, -1.27), (s * 0.68, -1.6, -1.12), 0.12, M, 6)
        for y in (-0.85, 0.35): bar(m, "Body", (s * 0.4, y, -0.75), (s * 0.68, y, -1.27), 0.095, M, 6)
    m.box("Body", (0.55, 0.9, 0.28), (0, -0.05, 0.95), G, bevel=0.1)
    m.cyl("Body", 0.1, 0.34, (0, -0.15, 1.18), D, segs=8)
    m.cyl("Rotor", 0.22, 0.16, (0, -0.15, 1.38), M, segs=8)
    m.cyl("Rotor", 0.1, 0.14, (0, -0.15, 1.5), S, segs=8, r2=0.04)
    for i in range(4):
        a = PI / 4 + i * PI / 2; d = Vector((math.cos(a), math.sin(a), 0)); q = Vector((-d.y, d.x, 0)); o = Vector((0, -0.15, 1.38))
        plate(m, "Rotor", [o + d * 0.18 + q * 0.07, o + d * 0.55 + q * 0.19, o + d * 2.35 + q * 0.19, o + d * 2.35 - q * 0.19, o + d * 0.55 - q * 0.1, o + d * 0.18 - q * 0.07], 0.07, M)
    m.cyl("TailRotor", 0.12, 0.2, (-0.2, 2.6, 0.4), S, segs=8, rot=RY)
    for i in range(4):
        a = PI / 4 + i * PI / 2; d = Vector((0, math.cos(a), math.sin(a))); q = Vector((0, -d.z, d.y)); o = Vector((-0.28, 2.6, 0.4))
        plate(m, "TailRotor", [o + d * 0.08 + q * 0.05, o + d * 0.55 + q * 0.11, o + d * 0.55 - q * 0.11, o + d * 0.08 - q * 0.05], 0.05, M)
    finish(m)

def jet():
    m = da.Model("O26_Jet"); S, S2, B, D, C, K, GL = "DCE6F4", "A8BAD4", "33577E", "3A3F4C", "35E8F0", "1C2A38", "2A5A9C"
    part(m, "Body", (0, 0, 0)); part(m, "Glow", (0, 2.0, 0))
    secs = [(-2.6, 0, 0, -0.05), (-1.9, 0.29, 0.29, -0.02), (-1.1, 0.5, 0.47, 0), (-0.2, 0.65, 0.55, 0), (0.9, 0.7, 0.47, 0), (1.6, 0.64, 0.4, 0)]
    m.loft("Body", [ry(y, rx, rz_, cz, n=10) for y, rx, rz_, cz in secs], lambda j, s: S2 if j == 0 else S)
    m.loft("Body", [ry(-1.65, 0, 0, 0.3, n=8), ry(-1.2, 0.3, 0.34, 0.45, n=8), ry(-0.55, 0.37, 0.48, 0.55, n=8), ry(0.3, 0.28, 0.36, 0.5, n=8), ry(0.85, 0, 0, 0.42, n=8)],
           lambda j, s: GL)
    for s in (-1, 1):
        plate(m, "Body", [(s * 0.4, -0.6, -0.08), (s * 2.1, 0.85, -0.08), (s * 2.12, 1.3, -0.08), (s * 0.55, 1.45, -0.08)], 0.26, S)
        bar(m, "Body", (s * 0.75, -0.17, 0.05), (s * 1.93, 0.85, 0.05), 0.085, C, 4)
        plate(m, "Body", [(s * 0.5, 1.45, 0), (s * 1.2, 2.15, 0), (s * 1.2, 2.45, 0), (s * 0.4, 2.2, 0)], 0.2, S2)
        plate(m, "Body", [(s * 0.4, 0.7, 0.28), (s * 0.9, 1.9, 1.4), (s * 0.93, 2.35, 1.4), (s * 0.55, 1.9, 0.26)], 0.22, S)
        bar(m, "Body", (s * 0.9, 1.9, 1.4), (s * 0.93, 2.35, 1.4), 0.12, B, 4)
        bar(m, "Body", (s * 0.6, 1.05, 0.5), (s * 0.9, 1.82, 1.25), 0.135, C, 4)
        m.box("Body", (0.46, 1.1, 0.56), (s * 0.72, -0.05, -0.04), B, bevel=0.1)
        m.box("Body", (0.34, 0.08, 0.42), (s * 0.72, -0.61, -0.04), K)
        m.cyl("Body", 0.34, 0.75, (s * 0.35, 1.65, 0), S2, segs=10, rot=RX)
        m.cyl("Body", 0.32, 0.22, (s * 0.35, 2.1, 0), D, segs=10, rot=RX)
        m.cyl("Glow", 0.22, 0.06, (s * 0.35, 2.23, 0), C, segs=10, rot=RX)
    finish(m)

def rocket():
    m = da.Model("O27_Rocket"); W, R, B, M, GL = "F4F2EC", "DE3428", "2F6FD0", "9AA0AA", "38B4F4"
    part(m, "Body", (0, 0, 0)); part(m, "Nozzle", (0, 0, -0.2))
    prof = [(0, 0.62), (0.22, 0.82), (0.55, 0.96), (0.82, 1.02), (1.7, 1.06), (2.5, 0.92), (2.72, 0.82), (3.2, 0.52), (3.5, 0)]
    cols = [W, B, R, W, W, B, R, R]
    m.loft("Body", [rz(z, r, r, n=14) for z, r in prof], lambda j, s: cols[j])
    m.cyl("Body", 0.36, 0.2, (0, -1.04, 1.7), M, segs=12, rot=RX)
    m.cyl("Body", 0.25, 0.1, (0, -1.13, 1.7), GL, segs=12, rot=RX)
    octa(m, "Body", 0.07, (-0.08, -1.2, 1.8), "FFFFFF")
    m.cyl("Nozzle", 0.5, 0.3, (0, 0, -0.14), M, segs=12, r2=0.36)
    # aletas grossas e curvas: estacoes (r externo, z externo, r interno, z interno, meia-espessura)
    fin = [(0.95, 1.22, 0.8, 0.55, 0.2), (1.34, 0.98, 0.85, 0.3, 0.25), (1.65, 0.55, 1.15, 0.08, 0.24), (1.78, 0.0, 1.32, -0.12, 0.22), (1.72, -0.55, 1.42, -0.55, 0.17)]
    for a in (-PI / 2, PI / 6, 5 * PI / 6):
        d = Vector((math.cos(a), math.sin(a), 0)); q = Vector((-d.y, d.x, 0)); up = Vector((0, 0, 1))
        m.loft("Body", [[d * ri + up * zi - q * t, d * ro + up * zo - q * t, d * ro + up * zo + q * t, d * ri + up * zi + q * t] for ro, zo, ri, zi, t in fin], R)
        line = [d * (ro + 0.02) + up * zo for ro, zo, *_ in fin]
        for p0, p1 in zip(line, line[1:]): bar(m, "Body", p0, p1, 0.085, B, 6)
    finish(m)

def satellite():
    m = da.Model("O28_Satellite"); S, S2, Y, B, B2, D = "D3D6DC", "A4A9B4", "F2C21E", "2452C8", "4A82F0", "3C4048"
    part(m, "Core", (0, 0, 0)); part(m, "Dish", (0, -0.95, 0)); part(m, "PanelL", (-1.15, 0, 0)); part(m, "PanelR", (1.15, 0, 0))
    def oct_(y, r): return ry(y, r, r, n=8)
    m.loft("Core", [oct_(-0.9, 0.82), oct_(-0.6, 1.15), oct_(0.6, 1.15), oct_(0.9, 0.82)], lambda j, s: S if j == 1 else S2 if s % 2 else S)
    for y in (-0.6, 0.6):
        ring = oct_(y, 1.17)
        for i in range(8): bar(m, "Core", ring[i], ring[(i + 1) % 8], 0.035, S2, 4)
    m.cyl("Core", 0.5, 0.18, (0, 0, 1.12), S2, segs=10)
    m.loft("Core", [rz(1.2, 0.38, 0.38, n=10), rz(1.38, 0.28, 0.28, n=10), rz(1.47, 0, 0, n=10)], S)
    m.cyl("Core", 0.48, 0.2, (0, 0, -1.12), S2, segs=10)
    m.box("Core", (0.6, 0.08, 0.45), (0, 0.92, 0.2), S2); m.cyl("Core", 0.2, 0.2, (0, 0.98, -0.3), D, segs=8, rot=RX)
    n = 14
    m.loft("Dish", [ry(-0.95, 0.3, 0.3, n=n), ry(-1.12, 0.62, 0.62, n=n), ry(-1.34, 0.86, 0.86, n=n), ry(-1.34, 0.76, 0.76, n=n), ry(-1.18, 0.45, 0.45, n=n), ry(-1.1, 0, 0, n=n)],
           lambda j, s: S2 if j < 2 else S, cap=False)
    bar(m, "Dish", (0, -1.1, 0), (0, -1.75, 0), 0.05, D, 6); m.ball("Dish", 0.14, (0, -1.78, 0), Y, sub=2)
    for a in (PI / 2, PI * 1.17, PI * 1.83):
        bar(m, "Dish", (0.74 * math.cos(a), -1.3, 0.74 * math.sin(a)), (0, -1.72, 0), 0.03, S2, 4)
    for s, nm in ((-1, "PanelL"), (1, "PanelR")):
        m.box("Core", (0.26, 0.46, 0.72), (s * 1.14, 0, 0), Y, bevel=0.07)
        m.box(nm, (0.4, 0.18, 0.2), (s * 1.42, 0, 0), D)
        m.box(nm, (1.45, 0.14, 1.02), (s * 2.25, 0, 0), B, bevel=0.05)
        for x in (-0.33, 0.33):
            for yy in (-0.085, 0.085):
                m.box(nm, (0.56, 0.02, 0.78), (s * 2.25 + x, yy, 0), B2)
                plate(m, nm, [(s * 2.25 + x - 0.18, yy * 1.2, -0.3), (s * 2.25 + x - 0.04, yy * 1.2, -0.3), (s * 2.25 + x + 0.2, yy * 1.2, 0.3), (s * 2.25 + x + 0.06, yy * 1.2, 0.3)], 0.012, "7FB0FF")
    finish(m)

def meteor():
    random.seed(4)
    m = da.Model("O29_Meteor"); K, R1, R2, R3, L, L2 = "3A2C26", "7A6052", "937563", "AE8E76", "FF7A14", "FFC23C"
    part(m, "Rock", (0, 0, 0))
    # rocha: cortes planos (placas grandes), crateras afundadas e fendas rebaixadas com lava
    cuts = []
    for i in range(17):
        z = 1 - 2 * (i + 0.5) / 17; r = math.sqrt(1 - z * z); a = i * 2.4
        cuts.append((Vector((r * math.cos(a), r * math.sin(a), z)), random.uniform(1.05, 1.38), random.choice([R1, R2, R2, R3])))
    craters = [Vector(c).normalized() for c in ((-0.55, -0.75, 0.3), (0.85, -0.45, -0.25), (-0.1, 0.0, 1))]
    def surf(d):
        best = min((h / d.dot(n), c) for n, h, c in cuts if d.dot(n) > 0.25)
        return min(best[0], 1.6), best[1]
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
    bm.verts.index_update()
    verts = []
    for v in bm.verts:
        d = v.co.normalized(); r = surf(d)[0]
        if min(d.angle(c) for c in craters) < 0.3: r *= 0.84
        verts.append(d * r)
    m.add("Rock", verts, [[v.index for v in f.verts] for f in bm.faces],
          [K if min(f.calc_center_median().normalized().angle(c) for c in craters) < 0.3 else surf(f.calc_center_median().normalized())[1] for f in bm.faces])
    bm.free()
    bv = surface(m, "Rock"); O = (0, 0, 0)
    def veio(pts, w0, w1):
        """fenda ramificada colada na rocha, afilando; pts = direcoes."""
        ds = []
        for a, b in zip(pts, pts[1:]):
            a, b = Vector(a).normalized(), Vector(b).normalized()
            ds += [a.lerp(b, i / 4).normalized() for i in range(4)]
        ds.append(Vector(pts[-1]).normalized())
        V, N = [], len(ds) - 1
        for i, d in enumerate(ds):
            t = (ds[min(i + 1, N)] - ds[max(i - 1, 0)]).normalized(); side = t.cross(d).normalized()
            w = (w0 + (w1 - w0) * i / N) / 2; zig = side * (0.03 if i % 2 else -0.03)
            V += [hit(bv, O, d + zig + side * w, 0.035), hit(bv, O, d + zig, 0.05), hit(bv, O, d + zig - side * w, 0.035)]
        F, C = [], []
        for i in range(N):
            a = 3 * i
            F += [(a, a + 3, a + 4, a + 1), (a + 1, a + 4, a + 5, a + 2)]; C += [L, L2] if i % 2 else [L, L]
        sheet(m, "Rock", V, F, C)
    for pts, w0 in (([(0.1, -1, 0.05), (-0.15, -0.9, -0.3), (0.0, -0.7, -0.7), (-0.3, -0.3, -1)], 0.2),
                    ([(0.1, -1, 0.05), (0.4, -0.85, 0.3), (0.45, -0.5, 0.75), (0.8, 0.0, 0.7)], 0.19),
                    ([(0.1, -1, 0.05), (0.5, -0.8, 0.02), (0.65, -0.6, 0.35)], 0.13),
                    ([(-1, -0.1, -0.1), (-0.85, -0.45, -0.35), (-0.6, -0.55, -0.6), (-0.35, -0.55, -0.7)], 0.17),
                    ([(-1, -0.1, -0.1), (-0.85, 0.2, 0.35), (-0.55, 0.35, 0.75), (-0.5, 0.0, 0.85)], 0.17),
                    ([(1, 0.1, 0.15), (0.85, 0.3, -0.35), (0.45, 0.4, -0.8), (0.3, -0.1, -1)], 0.18),
                    ([(1, 0.1, 0.15), (0.8, -0.2, 0.45), (0.5, -0.1, 0.85)], 0.12),
                    ([(0.1, 0.3, -1), (-0.3, 0.6, -0.7), (-0.7, 0.55, -0.3)], 0.15)):
        veio(pts, w0, 0.02)
    for c in craters:   # aro da cratera
        a = c.orthogonal().normalized(); b = c.cross(a); n = 10
        aro = []
        for i in range(n):
            u, v = circ(n, i); e = a * u + b * v
            pi_, po = hit(bv, O, c + e * 0.25, 0.0), hit(bv, O, c + e * 0.5, 0.0)
            lip = hit(bv, O, c + e * 0.35, 0.0); lip = lip.normalized() * max(lip.length, po.length) + c * 0.1
            aro.append((pi_, lip, po))
        V = [p for tri in aro for p in tri]; F = []
        for i in range(n):
            p, q = 3 * i, 3 * ((i + 1) % n)
            F += [(p, p + 1, q + 1, q), (p + 1, p + 2, q + 2, q + 1)]
        sheet(m, "Rock", V, F, "C2A48C")
    # cauda: 3 gotas envolventes. Borda e laranja sao cascas do avesso (aparecem como halo em volta do nucleo)
    d = Vector((0, 1, 0.42)).normalized(); e1 = Vector((1, 0, 0)); e2 = d.cross(e1).normalized()
    def gota(t0, t1, rad, n=10):
        rings = [[d * t0]]
        for k, w in ((0.1, 0.72), (0.27, 1.0), (0.47, 0.82), (0.68, 0.48), (0.84, 0.22)):
            c = d * (t0 + (t1 - t0) * k) + e2 * (0.09 * math.sin(k * 6))
            rings.append([c + (e1 * ca + e2 * sa) * rad * w for ca, sa in (circ(n, i) for i in range(n))])
        rings.append([d * t1 + e2 * 0.05])
        return rings
    for nm in ("Tail_Outer", "Tail_Mid", "Tail_Core"): part(m, nm, tuple(d * 1.0))
    shell(m, "Tail_Outer", gota(0.55, 4.0, 1.12), "F2521C")
    shell(m, "Tail_Mid", gota(0.68, 3.45, 0.84), "FFA21E")
    m.loft("Tail_Core", gota(0.8, 2.85, 0.52), "FFF2B4", cap=False)
    for p, c in (((0.8, 3.0, 2.0), "FFA21E"), ((-0.9, 2.5, 0.4), "F2521C"), ((0.15, 3.7, 1.2), "FFA21E")):
        octa(m, "Tail_Outer", 0.09, p, c)
    finish(m, post=cull)

def blackhole():
    random.seed(7)
    m = da.Model("O30_MiniBlackHole"); K = "000000"; C = ("D4B8FF", "651EBE")   # miolo lavanda (opaco), borda roxa (transparente)
    for nm in ("Core", "DiskA", "DiskA1", "DiskB", "DiskB1", "Lens", "Particles"): part(m, nm, (0, 0, 0))
    def esf(r, n, k): return [rz(r * math.cos(PI * i / k), r * math.sin(PI * i / k) if 0 < i < k else 0, r * math.sin(PI * i / k), n=n) for i in range(k, -1, -1)]
    m.loft("Core", esf(0.98, 14, 8), K)
    # so 3 partes transparentes (celular fraco): Lens, DiskA1, DiskB1
    shell(m, "Lens", esf(1.22, 12, 5), C[1])
    tilt = Matrix.Rotation(math.radians(-17), 3, "Y") @ Matrix.Rotation(math.radians(24), 3, "X")
    U = (-1.0, -0.45, 0.45, 1.0)
    def braco(disk, r0, r1, a0, sw, w, th, lift, n=11):
        """espiral de gas: secao em lente; miolo opaco; bordas e pontas na parte transparente."""
        for side in (1, -1):
            V = []
            for i in range(n + 1):
                t = i / n; a = math.radians(a0 + sw * t); r = r0 + (r1 - r0) * t; k = math.sin(PI * t) ** 0.7 if 0 < t < 1 else 0
                for q, u in enumerate(U):
                    rr = r + u * w * k / 2; z = lift + 0.08 * math.sin(t * 6 + a0) + (side * th * k / 2 if q in (1, 2) else 0)
                    V.append(tilt @ Vector((rr * math.cos(a), rr * math.sin(a), z)))
            F = {0: [], 1: []}
            for i in range(n):
                for q in range(3):
                    a = 4 * i + q; f = (a, a + 1, a + 5, a + 4)
                    F[int(q != 1 or i in (0, n - 1))].append(f if side > 0 else f[::-1])
            for step, fs in F.items():
                sheet(m, disk + (str(step) if step else ""), V, fs, C[step])
    for k in range(3):
        braco("DiskA", 1.15, 2.45, 20 + 120 * k, 190, 0.85, 0.34, 0.12)
        braco("DiskB", 1.35, 2.75, 80 + 120 * k, 170, 0.8, 0.28, -0.14)
    for i in range(10):
        a = random.uniform(0, TAU); r = random.uniform(1.9, 2.85)
        octa(m, "Particles", random.uniform(0.04, 0.08), tilt @ Vector((r * math.cos(a), r * math.sin(a), random.uniform(-0.4, 0.4))), random.choice(C))
    def post(mm):
        cull(mm)
        bsdf = bpy.data.materials[mm.name + "_Mat"].node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Specular IOR Level"].default_value = 0; bsdf.inputs["Roughness"].default_value = 1
        for o in mm.objects.values():
            if o.name.endswith("_Core") or "_Lens" in o.name:
                for f in o.data.polygons: f.use_smooth = True
            if "_Disk" in o.name:   # Z local = normal do disco
                o.data.transform(tilt.to_4x4().inverted()); o.rotation_euler = tilt.to_euler()
    finish(m, post=post)

W_, K_ = "FFFFFF", "151318"

def eye(m, p, at, r, iris=None, look=(0, -1, 0)):
    at = Vector(at); d = Vector(look).normalized()
    m.ball(p, r, at, W_, sub=2)
    if iris: m.ball(p, r * 0.74, at + d * r * 0.45, iris, sub=2)
    m.ball(p, r * (0.4 if iris else 0.52), at + d * r * (1.0 if iris else 0.68), K_, sub=1)
    octa(m, p, r * 0.18, at + d * r * 1.4 + Vector((r * 0.22, 0, r * 0.28)), W_)

def cow():
    m = da.Model("O31_Cow"); W, K, P, P2, H, HF = "F4F2EE", "332C2C", "F2A0A4", "C96E78", "CDBA96", "5A4A44"
    part(m, "Body", (0, 0.2, 0.2)); part(m, "Head", (0, -0.85, 0.65)); part(m, "Jaw", (0, -1.35, 0.55)); part(m, "Tail", (0, 1.55, 0.75))
    secs = [(-1.0, 0.45, 0.55, 0.3), (-0.75, 0.82, 0.85, 0.22), (-0.3, 0.96, 0.93, 0.2), (0.25, 1.04, 0.96, 0.17), (0.75, 1.02, 0.96, 0.2), (1.2, 0.94, 0.9, 0.22), (1.5, 0.68, 0.68, 0.28), (1.65, 0.3, 0.35, 0.32)]
    m.loft("Body", [ry(y, rx, rz_, cz, n=14) for y, rx, rz_, cz in secs], W)
    bv = surface(m, "Body"); o = lambda y: (0, y, 0.2)
    for y, d, sz, t in ((-0.25, (1, 0, 0.75), 0.42, 0.3), (0.85, (1, 0, -0.05), 0.34, 1.7), (0.55, (-1, 0, 0.55), 0.48, 2.4),
                        (-0.35, (-1, 0, -0.25), 0.3, 0.9), (1.05, (0.35, 0, 1), 0.38, 4.0), (0.15, (-0.3, 0, 1), 0.3, 5.1)):
        decal(m, "Body", bv, o(y), d, [sz * 1.45 * k for k in (1.1, 0.95, 1.12, 0.8, 1.05, 1.1, 0.85, 0.95)], K, off=0.055, turn=t)
    m.ball("Body", 0.34, (0, 0.7, -0.65), P, sub=2, scale=(1.1, 1.2, 0.7))
    # pescoco + cabeca redonda, maior, mais baixa e a frente
    m.loft("Body", [ry(-0.7, 0.72, 0.74, 0.3, n=12), ry(-1.55, 0.56, 0.6, 0.36, n=12)], W)
    def hr(y, rx, rz_, cz): return ry(y, rx, rz_, cz, n=12)
    m.loft("Head", [hr(-0.72, 0.3, 0.32, 0.85), hr(-0.9, 0.6, 0.62, 0.9), hr(-1.2, 0.73, 0.72, 0.94), hr(-1.52, 0.68, 0.66, 0.94), hr(-1.74, 0.46, 0.46, 0.86)], W)
    m.ball("Head", 0.5, (0, -1.8, 0.62), P, sub=2, scale=(1.2, 0.8, 0.72))
    for s in (-1, 1):
        m.ball("Head", 0.085, (s * 0.22, -2.17, 0.72), P2, sub=1, scale=(1, 0.5, 1.2))
    m.cyl("Head", 0.28, 0.08, (0.31, -1.72, 1.17), K, segs=9, rot=RX)
    for s in (-1, 1):
        at = Vector((s * 0.29, -1.73, 1.17))
        for r, dy, c in ((0.17, 0.0, W_), (0.09, -0.06, K_)):
            m.cyl("Head", r, 0.1, at + Vector((0, dy, 0)), c, segs=9, r2=r, rot=RX)
        octa(m, "Head", 0.045, at + Vector((0.05, -0.12, 0.05)), W_)
        nm = part(m, "EarL" if s < 0 else "EarR", (s * 0.62, -1.15, 1.22))
        # folha caida virada para frente-fora: aparece de frente e de lado
        nr = Vector((s * 0.62, -0.77, 0.14)).normalized()          # face meio de lado: nao vira risco no perfil
        ax = Vector((s * 0.7, 0.42, -0.55)); ax = (ax - nr * ax.dot(nr)).normalized()
        up = nr.cross(ax).normalized(); up = -up if up.z < 0 else up
        o = Vector((s * 0.56, -1.17, 1.16))
        leaf = [(0, -0.25), (0.26, -0.27), (0.5, -0.18), (0.68, -0.02), (0.48, 0.16), (0.24, 0.23), (0, 0.24)]
        plate(m, nm, [o + ax * u + up * v for u, v in leaf], 0.16, W)
        plate(m, nm, [o + nr * 0.086 + ax * (0.12 + u * 0.68) + up * (v * 0.58 - 0.01) for u, v in leaf], 0.02, P)
        bar(m, "Head", (s * 0.34, -1.15, 1.55), (s * 0.52, -1.15, 1.82), 0.13, H, 6, r2=0.09)
        bar(m, "Head", (s * 0.52, -1.15, 1.82), (s * 0.46, -1.17, 2.04), 0.09, H, 6, r2=0.02)
    for x, z in ((-0.12, 1.66), (0.02, 1.72), (0.14, 1.64)): octa(m, "Head", 0.13, (x, -1.3, z - 0.04), W)
    m.ball("Jaw", 0.36, (0, -1.73, 0.36), P, sub=2, scale=(1.15, 0.85, 0.45))
    m.box("Jaw", (0.36, 0.06, 0.06), (0, -2.04, 0.38), P2)
    xform(m, ["Head", "Jaw", "EarL", "EarR"], (0, -1.1, 0.9), 1.42, (0, -0.56, -0.48))
    bar(m, "Tail", (0, 1.55, 0.75), (0, 1.95, 0.45), 0.2, W, 6); bar(m, "Tail", (0, 1.95, 0.45), (0, 2.05, -0.3), 0.17, W, 6)
    m.loft("Tail", [[Vector((0, 2.08, -0.8))], rz(-0.55, 0.3, 0.3, 0, 2.07, n=6), [Vector((0, 2.04, -0.2))]], K, cap=False)
    for nm, x, y in (("Leg_FL", 0.55, -0.55), ("Leg_FR", -0.55, -0.55), ("Leg_BL", 0.6, 1.05), ("Leg_BR", -0.6, 1.05)):
        part(m, nm, (x, y, -0.3))
        m.cyl(nm, 0.21, 0.95, (x, y, -0.72), W, segs=8, r2=0.33)
        m.cyl(nm, 0.25, 0.26, (x, y - 0.02, -1.3), HF, segs=8, r2=0.21)
    finish(m)

def shark():
    m = da.Model("O32_Shark"); B, B2, W, MO, K = "62A0CC", "3F7098", "F2F4F5", "6E2A38", K_
    part(m, "Body", (0, 0, 0)); part(m, "Jaw", (0, -0.8, -0.45)); part(m, "Tail1", (0, 0.85, 0.05)); part(m, "Tail2", (0, 1.65, 0.05))
    n = 16
    def ring(y, rx, top, bot, lo=None, hi=None, mid=None):
        """elipse com metade de baixo/cima podendo ser cortada reta (lo/hi)."""
        mid = (top + bot) / 2 if mid is None else mid
        out = []
        for c, sn in (circ(n, i, PI / n) for i in range(n)):
            z = mid + sn * ((top - mid) if sn > 0 else (mid - bot))
            if lo is not None: z = max(z, lo)
            if hi is not None: z = min(z, hi)
            out.append(Vector((rx * c, y, z)))
        return out
    def sa(s): return math.sin(PI / n + TAU * (s + 0.5) / n)
    # cabeca: fundo reto (labio) ate y=-0.75, depois o ventre desce (parede do fundo da boca)
    body = [ring(-2.12, 0.08, 0.05, -0.2), ring(-2.02, 0.34, 0.25, -0.3, lo=-0.24), ring(-1.82, 0.68, 0.55, -0.55, lo=-0.3), ring(-1.35, 0.96, 0.86, -0.66, lo=-0.34),
            ring(-0.755, 1.04, 0.97, -0.75, lo=-0.36), ring(-0.755, 1.04, 0.97, -1.0), ring(-0.3, 1.02, 0.98, -0.99),
            ring(0.25, 0.92, 0.91, -0.86), ring(0.9, 0.62, 0.66, -0.52)]
    m.loft("Body", body, lambda j, s: MO if j < 4 and sa(s) < -0.82 else W if sa(s) < (-0.25 if j < 5 else -0.15) else B)
    jaw = [ring(-0.757, 1.04, -0.54, -1.0, hi=-0.54, mid=-0.54), ring(-1.15, 0.98, -0.54, -1.02, hi=-0.54, mid=-0.54),
           ring(-1.55, 0.78, -0.53, -0.92, hi=-0.53, mid=-0.53), ring(-1.86, 0.42, -0.48, -0.7, hi=-0.48, mid=-0.48)]
    m.loft("Jaw", jaw, lambda j, s: MO if sa(s) > -0.05 else W)
    m.box("Body", (1.5, 0.04, 0.2), (0, -0.74, -0.42), MO)
    bv = surface(m, "Body")
    for x, y in ((0.0, -1.97), (0.27, -1.9), (0.52, -1.72), (0.72, -1.48), (0.84, -1.18), (0.9, -0.92)):
        for s in ((-1, 1) if x else (1,)):
            z = bv.ray_cast(Vector((s * x, y, -3)), Vector((0, 0, 1)))[0].z
            m.loft("Body", [[Vector((s * x + 0.13, y, z + 0.04)), Vector((s * x, y + 0.11, z + 0.04)), Vector((s * x - 0.13, y, z + 0.04)), Vector((s * x, y - 0.11, z + 0.04))],
                            [Vector((s * x, y - 0.02, -0.47 if y < -1.6 else -0.525))]], W, cap=False)
    def on(d, at=(0, 0, 0), off=0.0): return hit(bv, at, d, off)
    for s in (-1, 1):
        e = on((s * 1, -0.35, 0.3), (0, -1.35, 0), -0.03); d = Vector((s * 1, -0.45, 0.15)).normalized()
        m.ball("Body", 0.22, e, W, sub=2); m.ball("Body", 0.15, e + d * 0.11, K, sub=2)
        octa(m, "Body", 0.055, e + d * 0.26 + Vector((0, 0, 0.08)), W)
        m.ball("Body", 0.05, on((s * 0.2, -1, 0.3), (0, -1.5, 0), -0.02), K, sub=1)
        for k in range(3):
            y = -0.45 + k * 0.22
            p0 = on((s, 0, 0.32), (0, y + 0.06, 0)); p1 = on((s, 0, 0.0), (0, y - 0.02, 0))
            bar(m, "Body", p0, p1, 0.04, B2, 4)
        nm = part(m, "FinL" if s < 0 else "FinR", (s * 0.8, -0.2, -0.45))
        plate(m, nm, [(s * 0.75, -0.6, -0.33), (s * 1.6, 0.1, -0.85), (s * 1.98, 0.75, -1.02), (s * 1.6, 0.72, -0.98), (s * 0.75, 0.35, -0.55)], 0.24, B)
    plate(m, "Body", [(0, -0.45, 0.88), (0, 0.15, 1.6), (0, 0.65, 1.95), (0, 0.55, 1.35), (0, 0.75, 0.66)], 0.3, B)
    tail_col = lambda j, s: W if sa(s) < -0.45 else B
    cap = lambda a: ring(0.88 - 0.6 * math.cos(a), 0.628 * math.sin(a), 0.07 + 0.61 * math.sin(a), 0.07 - 0.6 * math.sin(a))
    m.loft("Tail1", [[Vector((0, 0.28, 0.07))]] + [cap(math.radians(a)) for a in (30, 60, 90, 125)], tail_col, cap=False)   # calota redonda
    m.loft("Tail1", [ring(0.86, 0.62, 0.66, -0.52), ring(1.7, 0.3, 0.38, -0.25)], tail_col)
    plate(m, "Tail1", [(0, 1.0, 0.55), (0, 1.4, 0.88), (0, 1.5, 0.4)], 0.18, B)
    m.ball("Tail2", 1.0, (0, 1.66, 0.065), B, sub=1, scale=(0.3, 0.22, 0.31))
    m.loft("Tail2", [ring(1.64, 0.3, 0.38, -0.25), ring(2.3, 0.16, 0.26, -0.12)], B)
    plate(m, "Tail2", [(0, 2.05, 0.15), (0, 2.6, 0.9), (0, 3.15, 1.35), (0, 2.95, 0.55), (0, 2.55, 0.05)], 0.22, B)
    plate(m, "Tail2", [(0, 2.05, 0.05), (0, 2.55, 0.1), (0, 2.85, -0.7), (0, 2.45, -0.45)], 0.2, B)
    finish(m)

def dragon():
    m = da.Model("O33_BabyDragon"); C, C2, L, WM, H, E, S = "5E46BA", "3E2C86", "C998F0", "A266D6", "C4A8C0", "9A55F0", "D9C2FF"
    part(m, "Body", (0, 0.2, 0)); part(m, "Head", (0, -0.1, 0.8)); part(m, "Jaw", (0, -0.4, 0.95)); part(m, "Tail1", (0, 0.65, -0.6)); part(m, "Tail2", (0.55, 1.6, -0.75))
    n = 12
    body = [(-1.0, 0.75, 0.68, 0.14), (-0.68, 1.14, 1.02, 0.12), (-0.2, 1.1, 0.96, 0.08), (0.38, 0.8, 0.68, 0.0), (0.85, 0.46, 0.42, -0.08), (1.1, 0.32, 0.3, -0.14)]
    def belly(j, s):
        a = math.degrees(PI / n + TAU * (s + 0.5) / n) % 360
        return L if 218 < a < 322 else C
    m.loft("Body", [rz(z, rx, ry_, 0, cy, n=n) for z, rx, ry_, cy in body], belly)
    # cabeca
    def hr(y, rx, rz_, cz): return ry(y, rx, rz_, cz, n=12)
    m.loft("Head", [hr(0.62, 0.3, 0.32, 1.55), hr(0.35, 0.7, 0.66, 1.6), hr(-0.2, 0.86, 0.76, 1.62), hr(-0.66, 0.74, 0.62, 1.58), hr(-0.82, 0.45, 0.35, 1.38)], C)
    m.loft("Head", [hr(-0.6, 0.52, 0.3, 1.3), hr(-1.02, 0.45, 0.25, 1.27), hr(-1.2, 0.26, 0.14, 1.27)], C)
    m.loft("Jaw", [hr(-0.4, 0.5, 0.2, 0.98), hr(-0.92, 0.45, 0.17, 1.0), hr(-1.14, 0.24, 0.09, 1.04)], L)
    for s in (-1, 1):
        d = Vector((s * 0.22, -1, 0.04)).normalized(); at = Vector((s * 0.42, -0.74, 1.73))
        for r, o, c in ((0.3, 0.0, W_), (0.23, 0.07, E), (0.13, 0.13, K_)):
            bar(m, "Head", at + d * (o - 0.06), at + d * (o + 0.03), r, c, 10, r2=r * 0.8)
        octa(m, "Head", 0.07, at + d * 0.19 + Vector((0.07, 0, 0.09)), W_)
        m.ball("Head", 0.05, (s * 0.13, -1.2, 1.35), C2, sub=1)
        bar(m, "Head", (s * 0.45, 0.02, 2.15), (s * 0.68, 0.14, 2.6), 0.19, H, 6, r2=0.13)
        bar(m, "Head", (s * 0.68, 0.14, 2.6), (s * 0.6, 0.4, 2.95), 0.13, H, 6, r2=0.0)
        plate(m, "Head", [(s * 0.72, 0.1, 1.85), (s * 1.18, 0.45, 1.8), (s * 0.95, 0.35, 1.62), (s * 1.08, 0.5, 1.45), (s * 0.72, 0.15, 1.38)], 0.09, WM)
    def spike(p, at, r, tip, col=WM):
        at = Vector(at)
        m.loft(p, [[at + Vector((r * 0.6, 0, -r * 0.2)), at + Vector((0, r, -r * 0.2)), at + Vector((-r * 0.6, 0, -r * 0.2)), at + Vector((0, -r, -r * 0.2))], [at + Vector(tip)]], col)
    hb, bb = surface(m, "Head"), surface(m, "Body")
    for y, r, t in ((-0.45, 0.15, (0, 0.05, 0.26)), (-0.08, 0.18, (0, 0.14, 0.3)), (0.3, 0.17, (0, 0.22, 0.24))):
        z = hb.ray_cast(Vector((0, y, 6)), Vector((0, 0, -1)))[0].z
        spike("Head", (0, y, z - 0.02), r, t)
    for z in (0.7, 0.25, -0.2):
        spike("Body", hit(bb, (0, 0, z), (0, 1, 0), -0.06), 0.15, (0, 0.3, 0.12))
    for x in (0.35, -0.55):
        octa(m, "Head", 0.045, hit(hb, (0, -0.3, 1.62), (x, -0.25, 0.75), 0.0), W_)
    # asas
    for s in (-1, 1):
        nm = part(m, "WingL" if s < 0 else "WingR", (s * 0.45, 0.55, 0.55))
        P = lambda x, y, z: Vector((s * x, y, z))
        root, el, tip = P(0.2, 0.3, 0.6), P(1.15, 0.8, 1.35), P(1.95, 0.95, 1.2)
        for tri in ((el, tip, P(1.62, 0.9, 0.62)), (el, P(1.62, 0.9, 0.62), P(1.3, 0.85, 0.72)), (el, P(1.3, 0.85, 0.72), P(1.0, 0.78, 0.2)),
                    (el, P(1.0, 0.78, 0.2), P(0.8, 0.72, 0.45)), (el, P(0.8, 0.72, 0.45), P(0.3, 0.45, 0.05)), (el, P(0.3, 0.45, 0.05), root)):
            plate(m, nm, list(tri), 0.07, WM)
        bar(m, nm, root, el, 0.1, C, 6); bar(m, nm, el, tip, 0.08, C, 6, r2=0.02)
        bar(m, nm, el, P(1.62, 0.9, 0.62), 0.04, C, 4); bar(m, nm, el, P(1.0, 0.78, 0.2), 0.04, C, 4)
        octa(m, nm, 0.11, el + Vector((0, 0, 0.1)), H)
    # patas
    for s, fb in ((-1, "L"), (1, "R")):
        nm = part(m, "Leg_F" + fb, (s * 0.46, -0.6, -0.4))
        bar(m, nm, (s * 0.46, -0.42, -0.35), (s * 0.57, -0.9, -0.82), 0.4, C, 8, r2=0.3)
        m.ball(nm, 0.28, (s * 0.57, -1.03, -0.87), C, sub=1, scale=(1, 1.2, 0.68))
        for k in (-1, 1): octa(m, nm, 0.08, (s * 0.56 + k * 0.15, -1.32 + abs(k) * 0.05, -0.93), L)
        nm = part(m, "Leg_B" + fb, (s * 0.55, 0.35, -0.3))
        m.ball(nm, 0.42, (s * 0.98, 0.2, -0.52), C, sub=2, scale=(0.8, 1.1, 1))
        m.ball(nm, 0.3, (s * 1.12, -0.22, -0.87), C, sub=1, scale=(1, 1.3, 0.68))
        for k in (-1, 1): octa(m, nm, 0.08, (s * 1.12 + k * 0.15, -0.56 + abs(k) * 0.05, -0.93), L)
    # cauda + cristal
    def tube(p, pts, radii, col):
        m.loft(p, [ry(q[1], r, r, q[2], n=8, cx=q[0]) for q, r in zip(pts, radii)], col)
    tube("Tail1", [(0, 0.45, -0.55), (0.1, 1.15, -0.78), (0.55, 1.62, -0.75)], [0.52, 0.42, 0.3], C)
    strip(m, "Tail2", [(0.5, 1.58, -0.75), (1.05, 1.9, -0.55), (1.5, 1.92, -0.15), (1.68, 1.85, 0.3)], [0.58, 0.46, 0.32, 0.18], lambda i: (0.56, 0.44, 0.3, 0.18)[i], C)
    octa(m, "Tail2", 0.36, (1.73, 1.83, 0.58), "A98CF0")
    spike("Tail1", (0.1, 1.15, -0.4), 0.13, (0, 0.14, 0.22)); spike("Tail2", (1.05, 1.9, -0.4), 0.1, (-0.05, 0.08, 0.2))
    finish(m)

run({"25": heli, "26": jet, "27": rocket, "28": satellite, "29": meteor, "30": blackhole, "31": cow, "32": shark, "33": dragon})
