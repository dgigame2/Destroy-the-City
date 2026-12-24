# Uma função por caixa. Id = o de WindConfig. Referências: assets/crates_concept/
from kit import *


def Neighborhood():
    COLORS.update({
        "Outline": "08132F", "Navy": "2C449D", "Blue": "0A78F5", "Light": "2A9BFF", "Groove": "0350B4",
        "Inside": "02398F", "Glow": "35D6FF", "Yellow": "FFC90A", "Red": "F81F2C", "DarkRed": "B90C1B",
        "Cream": "FFF0D8", "Orange": "FF7A12", "Glass": "5CD9FD", "Tire": "1B2547",
    })
    # ---------- corpo ----------
    box("Body", "Blue", (0, 0, SEAM / 2), (3.9, 3.9, SEAM), 0.05, 1, True)
    del groups[("Body", "Blue")]  # só o contorno do bloco inteiro; o corpo de verdade é vazado
    PLANKS, Z0, Z1 = 4, 0.3, 2.56
    h = (Z1 - Z0) / PLANKS
    for k in range(4):
        turn = Matrix.Rotation(k * math.pi / 2, 4, "Z")
        def wall(color, at, size, r=0.0):
            rot = turn
            box("Body", color, turn @ Vector(at), size, r, 1, False, rot)
        wall("Groove", (0, -1.72, 1.35), (3.4, 0.14, 2.5))
        wall("Inside", (0, -1.62, 1.4), (3.3, 0.08, 2.4))
        for i in range(PLANKS):
            wall("Blue", (0, -1.80, Z0 + h * (i + 0.5)), (3.1, 0.13, h - 0.05), 0.035)
        wall("Light", (0, -1.80, 0.2), (3.4, 0.32, 0.36), 0.05)
        wall("Light", (0, -1.77, 2.6), (3.5, 0.36, 0.2), 0.05)
        for x in (-1.7, 1.7):
            wall("Light", (x, -1.8, 1.36), (0.52, 0.34, 2.6), 0.05)
        box("Body", "Navy", turn @ Vector((-1.68, -1.68, 0.36)), (1.0, 1.0, 0.96), 0.2, 3, True)
    box("Body", "Inside", (0, 0, 1.65), (3.3, 3.3, 0.1), 0)  # fundo alto: a luz aparece com a câmera do jogo
    plate("Body", "Glow", rounded([(-1.35, -1.35), (1.35, -1.35), (1.35, 1.35), (-1.35, 1.35)], 0.5), 0.05,
          Matrix.Translation((0, 0, 1.7)), 0, 1, False)

    # cerca
    F = front(0, -1.86)
    plate("Body", "Cream", [(-1.5, 0.82), (1.5, 0.82), (1.5, 1.08), (-1.5, 1.08)], 0.1, F, 0.03)
    for x, top in ((-0.86, 1.56), (0, 1.74), (0.86, 1.56)):
        w = 0.29
        pts = [(x - w, 0.36), (x + w, 0.36), (x + w, top - 0.24), (x, top), (x - w, top - 0.24)]
        plate("Body", "Cream", rounded(pts, 0.07, 2), 0.24, F, 0.06, 2)

    # trinco: U no corpo, lingueta na tampa
    u = [(-0.44, 2.44), (-0.44, 2.02), (-0.3, 1.88), (0.3, 1.88), (0.44, 2.02), (0.44, 2.44), (0.23, 2.44), (0.23, 2.12),
         (-0.23, 2.12), (-0.23, 2.44)]
    plate("Body", "Yellow", rounded(u, 0.05, 2), 0.3, F, 0.05, 2)
    F2 = front(0, -1.9)
    plate("Lid", "Yellow", rounded([(-0.19, 2.18), (0.19, 2.18), (0.19, 2.9), (-0.19, 2.9)], 0.07), 0.28, F2, 0.05, 2)
    plate("Lid", "Yellow", rounded([(-0.46, 2.78), (0.46, 2.78), (0.46, 3.3), (-0.46, 3.3)], 0.12), 0.42, F2, 0.09, 2)

    # dobradiças
    for x in (-0.95, 0.95):
        box("Body", "Yellow", (x, 1.98, SEAM - 0.24), (0.62, 0.22, 0.44), 0.06, 2, True)
        rot = Matrix.Rotation(math.pi / 2, 4, "Y")
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.14, radius2=0.14, depth=0.7)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((x, HINGE[1], SEAM)) @ rot, verts=bm.verts)
        commit(bm, "Body", "Yellow")

    # cone e carro nas duas laterais (o carro olha para a frente da caixa)
    for s in (-1, 1):
        S = side(s, 1.86, 0)
        plate("Body", "Orange", rounded([(-0.55, 1.56), (0.55, 1.56), (0.55, 1.74), (-0.55, 1.74)], 0.07), 0.2, S, 0.05, 2)
        def cone_w(z):
            return 0.40 - (z - 1.74) / (2.5 - 1.74) * 0.30
        for a, b, c in ((1.74, 1.92, "Orange"), (1.92, 2.08, "Cream"), (2.08, 2.23, "Orange"), (2.23, 2.36, "Cream"),
                        (2.36, 2.5, "Orange")):
            plate("Body", c, [(-cone_w(a), a), (cone_w(a), a), (cone_w(b), b), (-cone_w(b), b)], 0.14, S, 0, 1, False)
        hull = [(-cone_w(1.74), 1.74), (cone_w(1.74), 1.74), (cone_w(2.5), 2.5), (-cone_w(2.5), 2.5)]
        plate("Hull", "Orange", hull, 0.14, S, 0)
        car = [(-0.86, 0.66), (0.86, 0.66), (0.88, 1.0), (0.62, 1.1), (0.4, 1.42), (-0.3, 1.42), (-0.52, 1.08), (-0.86, 0.98)]
        plate("Body", "Red", rounded(car, 0.12), 0.2, S, 0.06, 2)
        plate("Body", "Glass", rounded([(-0.36, 1.08), (0.0, 1.08), (0.0, 1.33), (-0.22, 1.33)], 0.04, 2), 0.23, S, 0, 1, False)
        plate("Body", "Glass", rounded([(0.09, 1.08), (0.46, 1.08), (0.32, 1.33), (0.09, 1.33)], 0.04, 2), 0.23, S, 0, 1, False)
        plate("Body", "Yellow", disc(-0.76, 0.88, 0.07, 10), 0.24, S, 0, 1, False)
        for y in (-0.48, 0.48):
            plate("Body", "Cream", disc(y, 0.66, 0.2), 0.28, S, 0.04, 1)

    merge(groups.pop(("Hull", "Outline")), groups[("Body", "Outline")])
    del groups[("Hull", "Orange")]

    # ---------- tampa ----------
    TOP = SEAM + 1.0
    box("Lid", "Blue", (0, 0, (SEAM + TOP) / 2), (3.9, 3.9, 1.0), 0.05, 1, True)
    del groups[("Lid", "Blue")]
    for k in range(4):
        turn = Matrix.Rotation(k * math.pi / 2, 4, "Z")
        box("Lid", "Light", turn @ Vector((0, -1.8, SEAM + 0.5)), (3.5, 0.32, 0.98), 0.08, 2, False, turn)
        box("Lid", "Inside", turn @ Vector((0, -1.61, SEAM + 0.44)), (3.3, 0.08, 0.84), 0, 1, False, turn)
        box("Lid", "Navy", turn @ Vector((-1.68, -1.68, SEAM + 0.55)), (1.0, 1.0, 1.06), 0.2, 3, True, None, True)
    box("Lid", "Blue", (0, 0, TOP - 0.13), (3.4, 3.4, 0.16), 0)
    box("Lid", "Inside", (0, 0, TOP - 0.24), (3.3, 3.3, 0.1), 0)

    # caixa de correio
    box("Lid", "Light", (0, 0, TOP + 0.08), (1.95, 2.1, 0.34), 0.08, 2, True)
    def arch(w, zb, zs):
        n = 10
        return [(-w, zb), (w, zb)] + [(w * math.cos(i / n * math.pi), zs + w * math.sin(i / n * math.pi)) for i in range(n + 1)]
    plate("Lid", "Red", arch(0.66, TOP + 0.24, TOP + 0.86), 1.6, front(0, 0.82), 0.1, 2)
    plate("Lid", "Red", arch(0.70, TOP + 0.22, TOP + 0.86), 0.14, front(0, -0.76), 0.06, 2)

    # bandeirinha
    Fl = side(1, 0.66, 0)
    plate("Flag", "Red", disc(FLAG[1], FLAG[2], 0.2), 0.2, Fl, 0.05, 1)
    y, z = FLAG[1], FLAG[2]
    plate("Flag", "Red", rounded([(y - 0.1, z), (y + 0.1, z), (y + 0.1, z + 0.72), (y + 0.62, z + 0.72), (y + 0.62, z + 1.16),
          (y - 0.1, z + 1.16)], 0.05, 2), 0.16, Fl, 0.04, 1)



def sides():
    return [(s, side(s, 1.86, 0)) for s in (-1, 1)]


def wheels(S, xs, z, r, tire="Tire", hub="Cream", depth=0.28):
    for x in xs:
        ink("Body", tire, disc(x, z, r), depth, S)
        flat("Body", hub, disc(x, z, r * 0.45, 10), depth + 0.03, S)


def PublicWorks():
    COLORS.update({
        "Outline": "0B0F24", "Trim": "4B4B5E", "Wall": "F56A00", "Frame": "FF8D17", "Groove": "B54600", "Inside": "9E3C00",
        "Glow": "FFC531", "Metal": "C7CDDC", "Black": "23232D", "Yellow": "FFD400", "Cream": "FFEBC2", "Red": "E3142A",
        "DarkRed": "B00C20",
    })
    base()
    ink("Body", "Black", rect(-1.22, 0.86, 1.22, 1.46, 0.1), 0.2, FRONT)
    for i in range(4):
        x = -1.1 + i * 0.56
        flat("Body", "Yellow", [(x, 0.94), (x + 0.27, 0.94), (x + 0.52, 1.38), (x + 0.25, 1.38)], 0.23, FRONT)
    for s, S in sides():
        cab = [(-1.12, 0.78), (1.1, 0.78), (1.1, 1.12), (-0.06, 1.12), (-0.06, 1.72), (-0.62, 1.72), (-0.86, 1.26), (-1.12, 1.18)]
        ink("Body", "Cream", rounded(cab, 0.09), 0.16, S)
        flat("Body", "Wall", rounded([(-0.7, 1.26), (-0.22, 1.26), (-0.22, 1.58), (-0.55, 1.58)], 0.04), 0.19, S)
        for i in range(3):
            ink("Body", "Cream", rect(0.14, 1.2 + i * 0.32, 0.92, 1.48 + i * 0.32, 0.08), 0.2, S)
        for x in (-0.62, 0.62):
            ink("Body", "Cream", disc(x, 0.74, 0.25), 0.24, S)
            flat("Body", "Wall", disc(x, 0.74, 0.09, 8), 0.27, S)
    # hidrante
    T = move(z=TOP)
    cyl("Lid", "Red", T, 0.92, 0.0, 0.24, 18, True, 0.05)
    for i in range(6):
        a = (i + 0.5) / 6 * math.tau
        cyl("Lid", "Metal", move(0.74 * math.cos(a), 0.74 * math.sin(a), TOP + 0.2), 0.11, 0, 0.13, 6, True, 0.03)
    cyl("Lid", "Red", T, 0.56, 0.2, 1.3, 16, True, 0.03)
    lathe("Lid", "Red", [(0.6, 1.2), (0.7, 1.26), (0.7, 1.4), (0.62, 1.48), (0.5, 1.72), (0.3, 1.84), (0.0, 1.86)], T, 16)
    cyl("Lid", "Red", T, 0.2, 1.82, 2.06, 8, True, 0.05)
    for ry in (-90, 90):
        N = move(z=TOP + 0.74, ry=ry)
        cyl("Lid", "Red", N, 0.32, 0.42, 0.8, 14, True, 0.05)
        cyl("Lid", "DarkRed", N, 0.22, 0.76, 0.84, 12, False)
        cyl("Lid", "Metal", N, 0.16, 0.8, 0.98, 6, True, 0.04)
    N = move(z=TOP + 0.66, rx=90)
    cyl("Lid", "Red", N, 0.34, 0.42, 0.74, 14, True, 0.05)
    cyl("Lid", "Metal", N, 0.17, 0.72, 0.88, 6, True, 0.04)


def cart(S, body, roof, z=0.0, k=1.0):
    q = lambda pts: [(x * k, y * k + z) for x, y in pts]
    for x in (-0.6, 0.6):
        ink("Body", "Cream", q(rect(x - 0.06, 0.95, x + 0.06, 1.5)), 0.1, S)
    ink("Body", body, q(rect(-0.76, 0.42, 0.76, 0.96, 0.06)), 0.16, S)
    ink("Body", "Cream", q(rect(-0.86, 0.9, 0.86, 1.05, 0.05)), 0.2, S)
    ink("Body", roof, q([(-0.95, 1.38), (0.95, 1.38), (0.69, 1.84), (-0.69, 1.84)]), 0.22, S, 0)
    for i in range(6):
        a, b = -0.95 + i * 0.3167, -0.95 + (i + 1) * 0.3167
        t = lambda x: x * 0.72
        pts = [(a, 1.42), (a + 0.05, 1.35), (b - 0.05, 1.35), (b, 1.42), (t(b), 1.84), (t(a), 1.84)]
        flat("Body", roof if i % 2 == 0 else "Cream", q(pts), 0.24, S)
    for x in (-0.42, 0.42):
        ink("Body", "Cream", q(disc(x, 0.38, 0.2)), 0.22, S)


def Airport():
    COLORS.update({
        "Outline": "08132F", "Trim": "0C5A6B", "Wall": "0FB3A2", "Frame": "22CDB9", "Groove": "0A857A", "Inside": "0A7470",
        "Glow": "35F5E4", "Metal": "FFC20E", "Sky": "BFE7FB", "Dark": "33343F", "White": "F4F6FF", "Teal": "14D1B8",
        "Navy": "17356E", "Cream": "FFF0D8", "Pink": "FF4FA6", "Red": "F0202E", "Orange": "FF9A1F", "Yellow": "FFD83B",
        "Grey": "9AA3B8",
    })
    base(lid_frame="Sky", lid_top="Sky")
    cart(FRONT, "Pink", "Pink", 0.1, 0.66)
    ink("Body", "Orange", rounded([(-0.15, 1.42), (0.15, 1.42), (0.02, 1.1), (-0.02, 1.1)], 0.02), 0.3, FRONT)
    ink("Body", "Pink", disc(0, 1.5, 0.19), 0.32, FRONT)
    for s, S in sides():
        cart(S, "Red", "Red", 0.18)
        ink("Body", "Orange", rect(-0.78, 1.98, 0.78, 2.4, 0.2, 4), 0.22, S)
        ink("Body", "Red", rect(-0.88, 2.1, 0.88, 2.34, 0.12, 4), 0.3, S)
        flat("Body", "Yellow", stroke([(-0.7 + i * 0.2, 2.22 + (0.05 if i % 2 else -0.05)) for i in range(8)], 0.07), 0.33, S)
    # pista e avião (nariz para a frente)
    box("Lid", "Dark", (0, 0, TOP + 0.09), (1.7, 2.7, 0.2), 0.06, 2, True)
    for y in (-0.95, 0, 0.95):
        box("Lid", "White", (0, y, TOP + 0.2), (0.24, 0.5, 0.04), 0)
    cyl("Lid", "Grey", move(z=TOP + 0.15), 0.16, 0, 0.5, 10)
    P = move(y=0.05, z=TOP + 1.0, rx=-7) @ Matrix.Rotation(math.pi / 2, 4, "X")  # Z local = para a frente
    lathe("Lid", "White", [(0, -1.7), (0.13, -1.66), (0.3, -1.1), (0.45, -0.5), (0.48, 0.3), (0.46, 0.9), (0.36, 1.3), (0.18, 1.52), (0, 1.58)], P, 16)
    W = move(y=0.05, z=TOP + 1.0, rx=-7)
    flatten = lambda z: W @ Matrix.Translation((0, 0, z))
    for s in (-1, 1):
        plate("Lid", "White", rounded([(s * 0.3, -0.45), (s * 1.75, 0.35), (s * 1.75, 0.68), (s * 0.3, 0.4)], 0.08), 0.13, flatten(-0.2), 0.04, 1)
        plate("Lid", "White", rounded([(s * 0.1, 1.15), (s * 0.8, 1.45), (s * 0.8, 1.68), (s * 0.1, 1.6)], 0.06), 0.1, flatten(0.08), 0.03, 1)
        E = W @ move(s * 0.86, -0.12, -0.3, rx=90)
        cyl("Lid", "White", E, 0.24, -0.3, 0.36, 12, True, 0.04)
        cyl("Lid", "Grey", E, 0.15, 0.3, 0.385, 10, False, 0.01)
        for i in range(5):
            box("Lid", "Navy", W @ Vector((s * 0.455, -0.62 + i * 0.27, 0.14)), (0.06, 0.15, 0.17), 0.02, 1, False, W.to_3x3().to_4x4())
        box("Lid", "Navy", W @ Vector((s * 0.17, -1.28, 0.25)), (0.3, 0.26, 0.14), 0.03, 1, False, W.to_3x3().to_4x4() @ move(rx=38, rz=s * 20))
    fin = rounded([(0.75, 0.3), (1.62, 0.3), (1.95, 1.25), (1.5, 1.25)], 0.08)
    plate("Lid", "Teal", fin, 0.14, W @ side(1, -0.07, 0), 0.04, 1)


def rivets(color, spots):
    for turn in QUARTERS:
        for x, z in spots:
            at = turn @ Vector((x, -1.96, z))
            ball("Lid" if z > SEAM else "Body", color, at, 0.085, False, 8)


def Industrial():
    COLORS.update({
        "Outline": "0B0F24", "Trim": "2F2F3A", "Wall": "6B6979", "Frame": "7E7C8F", "Groove": "47455A", "Inside": "3E3C50",
        "Glow": "A4FF22", "Metal": "FFC20E", "Yellow": "FFC20E", "Black": "24242E", "Steel": "B8B6C8", "Red": "F0202E",
        "Glass": "49A7FF", "Tower": "565466", "Smoke": "EFEBFF", "GlowRing": "A4FF22",
    })
    base()
    rivets("Steel", [(-1.72, 1.2), (1.72, 1.2), (-1.72, 2.1), (1.72, 2.1), (-0.8, 3.2), (0.8, 3.2)])
    # tanque, cano e válvula
    for x in (-0.95, -0.1):
        ink("Body", "Tower", rect(x - 0.1, 0.62, x + 0.1, 1.0), 0.2, FRONT)
    ink("Body", "Tower", rect(-1.36, 0.92, 0.36, 1.72, 0.3, 4), 0.34, FRONT)
    ink("Body", "Yellow", rect(-0.92, 0.95, -0.08, 1.69, 0.06), 0.4, FRONT)
    drop = [(-0.5, 1.58), (-0.36, 1.32), (-0.33, 1.2), (-0.4, 1.09), (-0.5, 1.06), (-0.6, 1.09), (-0.67, 1.2), (-0.64, 1.32)]
    flat("Body", "Black", drop, 0.43, FRONT)
    tube("Body", "Steel", [(0.3, -2.06, 1.52), (0.72, -2.06, 1.52), (0.86, -2.06, 1.42), (0.9, -2.06, 1.1)], 0.1, 8)
    V = front(0, 0) @ move(0.92, 0.88, 2.12)
    torus("Body", "Red", V, 0.31, 0.07, 18, 7)
    for a in (0, 90):
        box("Body", "Red", V @ Vector((0, 0, 0)), (0.56, 0.1, 0.1) if a == 0 else (0.1, 0.1, 0.56), 0)
    ball("Body", "Red", V @ Vector((0, 0, 0)), 0.12, False, 10)
    for s, S in sides():
        ink("Body", "Tower", rect(-0.5, 0.5, 0.92, 0.88, 0.18, 4), 0.26, S)
        for x in (-0.28, 0.2, 0.7):
            flat("Body", "Steel", disc(x, 0.69, 0.1, 10), 0.29, S)
        ink("Body", "Yellow", rounded([(-0.36, 0.94), (0.92, 0.94), (0.92, 1.3), (0.62, 1.3), (0.62, 1.76), (0.06, 1.76), (-0.06, 1.3), (-0.36, 1.24)], 0.07), 0.22, S)
        flat("Body", "Glass", rounded([(0.08, 1.34), (0.5, 1.34), (0.5, 1.64), (0.16, 1.64)], 0.04), 0.25, S)
        ink("Body", "Yellow", rounded(stroke([(-0.14, 1.2), (-0.42, 2.02), (-1.02, 1.42)], [0.2, 0.26, 0.17]), 0.03), 0.28, S)
        ink("Body", "Yellow", rounded([(-0.86, 1.44), (-1.24, 1.34), (-1.3, 1.02), (-1.02, 0.9), (-0.8, 1.02), (-0.98, 1.16)], 0.05), 0.3, S)
        flat("Body", "Black", disc(-0.42, 1.98, 0.07, 8), 0.31, S)
    # torre de resfriamento
    T = move(z=TOP)
    prof = [(1.02, 0.0), (1.02, 0.12), (0.9, 0.2), (0.74, 0.62), (0.62, 1.05), (0.6, 1.25), (0.64, 1.42), (0.52, 1.42), (0.5, 1.3)]
    lathe("Lid", "Tower", prof, T, 20)
    ring = lambda r, z, a: T @ Vector((r * math.cos(a), r * math.sin(a), z))
    n = 10
    for color, off in (("Yellow", 0), ("Black", 0.5)):  # faixa zebrada
        bm = bmesh.new()
        for i in range(n):
            for q in range(2):
                a0, a1 = ((i + off + q * 0.25) / n * math.tau, (i + off + (q + 1) * 0.25) / n * math.tau)
                rows = [(0.87, 0.3, 0.0), (0.765, 0.62, 0.22)]
                (r0, z0, t0), (r1, z1, t1) = rows
                vs = [bm.verts.new(p) for p in (ring(r0, z0, a0 + t0), ring(r0, z0, a1 + t0), ring(r1, z1, a1 + t1), ring(r1, z1, a0 + t1))]
                bm.faces.new(vs)
        commit(bm, "Lid", color, False, False, False)
    torus("Lid", "GlowRing", T @ move(z=1.12), 0.64, 0.07, 20, 6)
    for x, y, z, r in ((0, 0, 1.62, 0.42), (0.36, 0.05, 1.86, 0.4), (-0.24, 0.1, 1.98, 0.32), (0.2, -0.05, 2.18, 0.38), (0.66, 0.1, 2.16, 0.3)):
        ball("Lid", "Smoke", (x, y, TOP + z), r, True, 12)


def Financial():
    COLORS.update({
        "Outline": "08132F", "Trim": "FFBE12", "Wall": "10AE4E", "Frame": "20CF62", "Groove": "0B7F38", "Inside": "0A6E32",
        "Glow": "FFD63E", "Metal": "FFC20E", "Gold": "FFC20E", "Cream": "FFF0D0", "Steel": "AEB6CA", "Glass": "2FB8FF",
        "White": "F6F7FF", "Navy": "1D3266", "Green": "0B8A3C",
    })
    base(latch="U")
    plate("Lid", "Gold", rect(-0.34, 2.72, 0.34, 3.34, 0.1, 3), 0.34, front(0, -1.9), 0.08, 2)
    V = front(0, 0) @ move(0, 2.42, 2.3)
    torus("Lid", "Gold", V, 0.42, 0.09, 20, 8)
    for i in range(6):
        a = i / 6 * math.tau
        d = Vector((math.cos(a), math.sin(a), 0))
        tube("Lid", "Gold", [V @ (d * 0.05), V @ (d * 0.6)], 0.055, 6)
        ball("Lid", "Gold", V @ (d * 0.64), 0.095, True, 8)
    ball("Lid", "Gold", V @ Vector((0, 0, 0.02)), 0.18, True, 10)
    # banco
    ink("Body", "Cream", rect(-0.86, 0.42, 0.86, 0.58), 0.3, FRONT)
    for x in (-0.6, -0.2, 0.2, 0.6):
        ink("Body", "Cream", rect(x - 0.09, 0.58, x + 0.09, 1.2), 0.18, FRONT)
    ink("Body", "Cream", [(-0.9, 1.2), (0.9, 1.2), (0.9, 1.32), (0, 1.74), (-0.9, 1.32)], 0.26, FRONT)
    for s, S in sides():
        ink("Body", "Steel", rect(-0.76, 1.52, 0.76, 2.42, 0.12, 3), 0.2, S)
        flat("Body", "Navy", rect(-0.62, 1.78, 0.26, 2.3, 0.05), 0.22, S)
        flat("Body", "Glass", rect(-0.56, 1.84, 0.2, 2.24, 0.04), 0.24, S)
        for i in range(3):
            flat("Body", "Gold", rect(0.38, 1.8 + i * 0.18, 0.62, 1.92 + i * 0.18, 0.03), 0.24, S)
        flat("Body", "Navy", rect(-0.4, 1.6, 0.4, 1.69), 0.23, S)
        van = [(-1.1, 0.56), (1.02, 0.56), (1.02, 1.38), (-0.32, 1.38), (-0.32, 1.24), (-0.66, 1.24), (-0.86, 0.96), (-1.1, 0.9)]
        ink("Body", "White", rounded(van, 0.07), 0.22, S)
        flat("Body", "Green", rect(-1.06, 0.6, 0.98, 0.76), 0.24, S)
        flat("Body", "Glass", rounded([(-0.76, 0.96), (-0.42, 0.96), (-0.42, 1.16), (-0.62, 1.16)], 0.03), 0.25, S)
        flat("Body", "Gold", rounded([(0.36, 0.82), (0.56, 0.98), (0.56, 1.24), (0.36, 1.3), (0.16, 1.24), (0.16, 0.98)], 0.04), 0.26, S)
        wheels(S, (-0.62, 0.58), 0.54, 0.2, "Navy", "Steel")
    for x, y, z, r in ((-0.6, 0.05, 0, 0), (0.6, 0.05, 0, 0), (0, 0.0, 0.62, 0)):
        taper("Lid", "Gold", move(x, y, TOP + z, rz=r), (1.16, 1.7), (0.78, 1.26), 0.62, 0.07)


def ship(S, z, hull, band="White", funnel="Metal", w=1.0):
    ink("Body", hull, rounded([(-1.0 * w, z + 0.46), (1.0 * w, z + 0.4), (0.78 * w, z), (-0.72 * w, z)], 0.06), 0.3, S)
    ink("Body", band, rounded([(-0.72 * w, z + 0.44), (0.74 * w, z + 0.44), (0.7 * w, z + 0.74), (-0.6 * w, z + 0.74)], 0.05), 0.24, S)


def Harbor():
    COLORS.update({
        "Outline": "08132F", "Trim": "F25A12", "Wall": "0F66D2", "Frame": "1D7CEB", "Groove": "0A4596", "Inside": "083A82",
        "Glow": "FFB52E", "Metal": "B3BCCF", "Rope": "F5CD8C", "Red": "EE1C30", "White": "F6F7FF", "Yellow": "FFC20E",
        "Wave": "2FC1FF", "Glass": "0F66D2", "Dark": "3C4560", "DarkRed": "B50F22",
    })
    base("v")
    for turn in QUARTERS:  # nervuras da tampa
        for i in range(5):
            box("Lid", "Wall", turn @ Vector(((i - 2) * 0.42, -1.93, SEAM + 0.5)), (0.22, 0.12, 0.8), 0.04, 1, False, turn)
    ring = rounded([(-2.06, -2.06), (2.06, -2.06), (2.06, 2.06), (-2.06, 2.06)], 0.3, 4)
    path = []
    for i, a in enumerate(ring):  # corda: gomos ao longo do caminho
        a, b = Vector(a), Vector(ring[(i + 1) % len(ring)])
        k = max(1, round((b - a).length / 0.13))
        path += [a.lerp(b, j / k) for j in range(k)]
    tube("Body", "Rope", [(p.x, p.y, 1.18) for p in path], [0.15 if i % 2 else 0.11 for i in range(len(path))], 7, True)
    for s, S in sides():
        S = S @ Matrix.Translation((0, 0, 0.18))
        ship(S, 1.0, "Red")
        ink("Body", "White", rect(-0.16, 1.72, 0.52, 2.02, 0.04), 0.2, S)
        ink("Body", "Yellow", rect(0.1, 2.0, 0.42, 2.36, 0.05), 0.2, S)
        for x in (-0.36, -0.06, 0.24, 0.54):
            flat("Body", "Glass", rect(x - 0.08, 1.52, x + 0.08, 1.66), 0.27, S)
        wave = [(-1.15, 0.72)] + [(-1.15 + i * 0.23, 1.06 + (0.09 if i % 2 else -0.04)) for i in range(11)] + [(1.15, 0.72)]
        ink("Body", "Wave", rounded(wave, 0.09), 0.38, S)
    # guindaste
    taper("Lid", "Dark", move(-0.55, 0, TOP), (1.35, 1.35), (1.0, 1.0), 0.3, 0.06)
    taper("Lid", "Yellow", move(-0.55, 0, TOP + 0.28), (0.62, 0.62), (0.5, 0.5), 1.1, 0.06)
    cyl("Lid", "Yellow", move(-0.55, 0, TOP + 1.5, rx=90), 0.38, -0.36, 0.36, 16, True, 0.08)
    a, b = Vector((-0.45, 0, TOP + 1.5)), Vector((1.4, 0, TOP + 2.05))
    for dz in (0.16, -0.16):
        tube("Lid", "Yellow", [a + Vector((0, 0, dz * 1.4)), b + Vector((0, 0, dz * 0.4))], 0.09, 6)
    for i in range(4):
        t0, t1 = i / 4, (i + 1) / 4
        lo = lambda t, k: a.lerp(b, t) + Vector((0, 0, k * 0.16 * (1.4 - t)))
        tube("Lid", "Yellow", [lo(t0, -1 if i % 2 else 1), lo(t1, 1 if i % 2 else -1)], 0.055, 5)
    ball("Lid", "Yellow", b, 0.17, True, 10)
    tube("Lid", "Metal", [b, b - Vector((0, 0, 0.62))], 0.055, 6)
    c = b - Vector((0, 0, 0.98))
    box("Lid", "Red", c, (0.98, 0.72, 0.7), 0.05, 2, True)
    for i in range(4):
        for y in (-1, 1):
            box("Lid", "DarkRed", c + Vector(((i - 1.5) * 0.22, y * 0.37, 0)), (0.08, 0.04, 0.5), 0)


def Ocean():
    COLORS.update({
        "Outline": "08132F", "Trim": "34487F", "Wall": "14B2CB", "Frame": "2CD2E2", "Groove": "0C8399", "Inside": "0B7085",
        "Glow": "4DF7FF", "Metal": "FFC20E", "Gold": "FFC20E", "Drip": "9FF4F4", "Glass": "28D3E6", "Shine": "C9FCFF",
        "Coral": "FF3B4E", "Shell": "FFF0DC", "ShellLine": "C99A78", "Red": "EE1C30", "White": "FFF7EC", "Yellow": "FFC814", "Navy": "1F4C9A",
    })
    base()
    for turn in QUARTERS:  # água escorrendo
        for piece, z, y in (("Body", 2.52, -1.94), ("Lid", 3.72, -1.95)):
            pts = [(-1.15, z), (1.15, z)]
            xs = [1.15, 1.0, 0.86, 0.7, 0.5, 0.34, 0.2, 0.0, -0.3, -0.44, -0.58, -0.76, -0.95, -1.15]
            ys = [0.1, 0.12, 0.42, 0.44, 0.12, 0.1, 0.26, 0.1, 0.1, 0.34, 0.36, 0.1, 0.22, 0.1]
            if turn is QUARTERS[0]:
                xs, ys = [x for x in xs if abs(x) > 0.5], [h for x, h in zip(xs, ys) if abs(x) > 0.5]
            pts += [(x, z - h) for x, h in zip(xs, ys)]
            if turn is not QUARTERS[0]:
                flat(piece, "Drip", rounded(pts, 0.05), 0.06, turn @ front(0, y))
    P = front(0, 0) @ move(0, 1.12, 1.86)
    cyl("Body", "Gold", P, 0.74, 0, 0.26, 24, True, 0.07)
    cyl("Body", "Navy", P, 0.54, 0.2, 0.28, 20, False, 0.01)
    lathe("Body", "Glass", [(0.48, 0.24), (0.36, 0.34), (0, 0.38)], P, 20, False)
    flat("Body", "Shine", oval(-0.17, 1.28, 0.14, 0.07, 10, 40), 0.42, FRONT)
    for i in range(8):
        a = (i + 0.5) / 8 * math.tau
        ball("Body", "Gold", P @ Vector((0.64 * math.cos(a), 0.64 * math.sin(a), 0.26)), 0.06, False, 6)
    for s in (-1, 1):
        q = lambda pts: [(s * x, -2.0, z) for x, z in pts]
        tube("Body", "Coral", q([(1.1, 0.6), (1.08, 1.0), (1.16, 1.4), (1.1, 1.82)]), [0.12, 0.11, 0.1, 0.08], 7)
        tube("Body", "Coral", q([(1.12, 1.1), (1.36, 1.3), (1.4, 1.62)]), [0.1, 0.09, 0.08], 7)
        tube("Body", "Coral", q([(1.1, 1.24), (0.9, 1.46), (0.88, 1.7)]), [0.09, 0.08, 0.07], 7)
        fan = [(s * 0.98, 0.32)] + [(s * 0.98 + 0.34 * math.cos(math.radians(a)), 0.44 + 0.34 * math.sin(math.radians(a))) for a in range(-10, 200, 30)]
        ink("Body", "Shell", rounded(fan, 0.05), 0.42, FRONT)
        for a in (40, 90, 140):
            r = math.radians(a)
            flat("Body", "ShellLine", stroke([(s * 0.98 + 0.08 * math.cos(r), 0.44 + 0.08 * math.sin(r)), (s * 0.98 + 0.28 * math.cos(r), 0.44 + 0.28 * math.sin(r))], 0.035), 0.44, FRONT)
    for s, S in sides():
        ink("Body", "Yellow", rounded(stroke([(0.1, 2.1), (0.1, 2.42), (0.36, 2.42)], 0.12), 0.02), 0.16, S)
        ink("Body", "Yellow", oval(0, 1.86, 0.86, 0.32, 20), 0.26, S)
        ink("Body", "Yellow", rounded([(0.7, 1.72), (1.02, 1.58), (1.02, 2.14), (0.7, 2.0)], 0.05), 0.18, S)
        for x in (-0.46, -0.06, 0.34):
            flat("Body", "Navy", disc(x, 1.86, 0.15, 12), 0.28, S)
            flat("Body", "Glass", disc(x, 1.86, 0.1, 10), 0.3, S)
        ship(S, 0.5, "Red")
        ink("Body", "White", rect(-0.4, 1.2, 0.5, 1.38, 0.03), 0.2, S)
        for x in (-0.18, 0.2):
            ink("Body", "Red", rect(x - 0.09, 1.36, x + 0.09, 1.56), 0.16, S)
        for x in (-0.4, -0.1, 0.2, 0.5):
            flat("Body", "Navy", rect(x - 0.08, 1.02, x + 0.08, 1.15), 0.27, S)
    # boia
    T = move(z=TOP)
    cyl("Lid", "Navy", T, 1.12, 0, 0.3, 22, True, 0.08)
    R = lambda z: 0.98 * math.sqrt(max(0.0, 1 - ((z - 0.3) / 1.32) ** 2))
    for z0, z1, c in ((0.26, 0.6, "Red"), (0.6, 0.96, "White"), (0.96, 1.5, "Red")):
        zs = [z0 + (z1 - z0) * i / 3 for i in range(4)]
        lathe("Lid", c, [(R(z), z) for z in zs], T, 20, False)
    lathe("Hull", "Red", [(R(0.26 + i * 0.155), 0.26 + i * 0.155) for i in range(9)], T, 20)
    merge(groups.pop(("Hull", "Outline")), groups[("Lid", "Outline")])
    del groups[("Hull", "Red")]
    cyl("Lid", "Red", T, 0.3, 1.4, 1.62, 12, True, 0.05)
    torus("Lid", "Gold", move(z=TOP + 1.9, rx=90), 0.27, 0.085, 18, 8)


def Metropolitan():
    COLORS.update({
        "Outline": "1A0833", "Trim": "BAC5DB", "Wall": "C012B6", "Frame": "DB34D0", "Groove": "84097F", "Inside": "760A73",
        "Glow": "FF63F6", "Metal": "BAC5DB", "GlowPink": "FF7BF8", "Glass": "38B4FF", "Shine": "A8E6FF", "Tower": "8A1DAA",
        "TowerTop": "A530C6", "Window": "FFE45C", "Yellow": "FFC20E", "White": "FFFFFF", "Navy": "1D3266", "Pink": "FF2F9E",
    })
    base()
    out = [(-1.3, 0.42), (1.3, 0.42), (1.3, 1.36), (0.66, 1.36), (0.66, 1.72), (-0.66, 1.72), (-0.66, 1.36), (-1.3, 1.36)]
    ink("Body", "GlowPink", rounded(out, 0.05), 0.12, FRONT)
    for x0, x1, z in ((-1.2, -0.62, 1.26), (-0.52, 0.52, 1.62), (0.62, 1.2, 1.26)):
        flat("Body", "Navy", rect(x0, 0.42, x1, z), 0.15, FRONT)
        flat("Body", "Glass", rect(x0 + 0.05, 0.46, x1 - 0.05, z - 0.05), 0.18, FRONT)
        w = x1 - x0
        flat("Body", "Shine", [(x0 + w * 0.2, 0.7), (x0 + w * 0.42, 0.7), (x0 + w * 0.85, z - 0.2), (x0 + w * 0.63, z - 0.2)], 0.2, FRONT)
    for s, S in sides():
        ink("Body", "Yellow", rect(-0.98, 1.62, 0.98, 2.36, 0.14, 3), 0.24, S)
        flat("Body", "Navy", rect(-0.86, 1.92, 0.86, 2.22, 0.04), 0.26, S)
        for i in range(4):
            flat("Body", "Glass", rect(-0.82 + i * 0.42, 1.95, -0.46 + i * 0.42, 2.19), 0.28, S)
        wheels(S, (-0.55, 0.55), 1.6, 0.17, "Navy", "Trim", 0.3)
        train = [(-1.16, 0.62), (1.02, 0.62), (1.02, 1.32), (-0.42, 1.32), (-0.82, 1.14), (-1.16, 0.84)]
        ink("Body", "White", rounded(train, 0.1, 3), 0.24, S)
        flat("Body", "Pink", rect(-1.06, 0.68, 0.98, 0.8), 0.26, S)
        flat("Body", "Glass", rounded([(-0.88, 0.94), (-0.46, 0.94), (-0.46, 1.22), (-0.62, 1.18)], 0.03), 0.27, S)
        for i in range(3):
            flat("Body", "Glass", rect(-0.32 + i * 0.44, 0.94, 0.02 + i * 0.44, 1.2, 0.03), 0.27, S)
    # prédios
    box("Lid", "Frame", (0, 0, TOP + 0.1), (2.5, 2.1, 0.24), 0.07, 2, True)
    box("Lid", "GlowPink", (0, 0, TOP + 0.25), (2.2, 1.8, 0.1), 0.03, 1, False)
    for x, w, h, d in ((-0.72, 0.66, 0.95, 1.0), (0.72, 0.66, 0.95, 1.0), (0, 0.86, 1.62, 1.2)):
        z = TOP + 0.28
        box("Lid", "Tower", (x, 0, z + h / 2), (w, d, h), 0.04, 1, True)
        taper("Lid", "TowerTop", move(x, 0, z + h - 0.02), (w, d), (w * 0.62, d * 0.62), 0.24, 0.03)
        rows = 4 if h > 1.2 else 2
        for i in range(rows):
            for k in (-1, 1):
                for y in (-1, 1):
                    box("Lid", "Window", (x + k * w * 0.21, y * d / 2, z + 0.26 + i * 0.34), (w * 0.26, 0.06, 0.22), 0)
        for i in range(rows):
            for k in (-1, 1):
                for sx in (-1, 1):
                    if h > 1.2 and i < 2:
                        continue
                    if h < 1.2 and sx * x < 0:
                        continue
                    box("Lid", "Window", (x + sx * w / 2, k * d * 0.21, z + 0.26 + i * 0.34), (0.06, d * 0.26, 0.22), 0)


def Aerospace():
    COLORS.update({
        "Outline": "100B33", "Trim": "6C42CC", "Wall": "E6E2F6", "Frame": "F8F6FF", "Groove": "B9B1DB", "Inside": "4B2496",
        "Glow": "CB66FF", "Metal": "FFC20E", "GlowLine": "B84DFF", "Purple": "6C42CC", "White": "F8F6FF", "Red": "F0202E",
        "Yellow": "FFC20E", "Glass": "2FB0FF", "Blue": "2456D8", "Navy": "1D2A66", "GlowCore": "F3D9FF",
    })
    base("s", latch=False)
    for k, turn in enumerate(QUARTERS):
        line = [(-1.45, 1.38), (-0.95, 1.38), (-0.72, 1.12), (0.72, 1.12), (0.95, 1.38), (1.45, 1.38)]
        if k % 2:  # lateral: reta, entre o helicóptero e o jato
            line = [(-1.45, 1.3), (1.45, 1.3)]
        flat("Body", "GlowLine", stroke(line, 0.1), 0.06, turn @ FRONT)
        flat("Body", "Groove", stroke([(x, z + 0.13) for x, z in line], 0.05), 0.04, turn @ FRONT)
        flat("Lid", "GlowLine", stroke([(-1.15, SEAM + 0.3), (-0.75, SEAM + 0.3), (-0.6, SEAM + 0.42), (0.6, SEAM + 0.42), (0.75, SEAM + 0.3), (1.15, SEAM + 0.3)], 0.08), 0.04, turn @ front(0, -1.96))
    ink("Body", "Purple", [(-0.86, 0.42), (0.86, 0.42), (0.6, 0.86), (-0.6, 0.86)], 0.14, FRONT)
    half = lambda r0, r1, a0, a1: [(r0 * math.cos(math.radians(a0 + (a1 - a0) * i / 12)), SEAM + r0 * math.sin(math.radians(a0 + (a1 - a0) * i / 12))) for i in range(13)] + \
        [(r1 * math.cos(math.radians(a1 + (a0 - a1) * i / 12)), SEAM + r1 * math.sin(math.radians(a1 + (a0 - a1) * i / 12))) for i in range(13)]
    G = front(0, -1.94)
    ink("Body", "Purple", half(0.7, 0.4, 184, 356), 0.26, G)
    ink("Lid", "Purple", half(0.7, 0.4, 4, 176), 0.26, G)
    ink("Lid", "Purple", disc(0, SEAM, 0.31, 18), 0.24, G)
    flat("Lid", "GlowLine", disc(0, SEAM, 0.22, 16), 0.27, G)
    flat("Lid", "GlowCore", disc(0, SEAM, 0.13, 14), 0.29, G)
    ink("Lid", "Yellow", rect(-0.15, SEAM + 0.34, 0.15, SEAM + 0.76, 0.04), 0.33, G)
    for s, S in sides():
        ink("Body", "Yellow", rect(-0.86, 2.26, 0.86, 2.37, 0.04), 0.3, S)
        ink("Body", "Yellow", rect(-0.06, 2.1, 0.06, 2.3), 0.22, S)
        ink("Body", "Red", rounded([(-0.7, 1.72), (-0.5, 2.06), (0.24, 2.1), (0.42, 1.94), (0.86, 1.94), (0.96, 2.16), (1.1, 2.16), (1.06, 1.74), (0.4, 1.74), (0.2, 1.56), (-0.5, 1.56)], 0.07), 0.26, S)
        flat("Body", "Glass", rounded([(-0.62, 1.74), (-0.46, 1.98), (-0.14, 2.0), (-0.14, 1.74)], 0.04), 0.29, S)
        ink("Body", "Yellow", rect(-0.6, 1.4, 0.36, 1.49, 0.03), 0.24, S)
        ink("Body", "Yellow", rounded([(0.42, 0.84), (0.86, 1.18), (1.04, 1.18), (0.92, 0.84)], 0.04), 0.18, S)
        ink("Body", "White", rounded([(-1.12, 0.74), (-0.7, 0.92), (0.3, 0.96), (0.98, 0.9), (0.98, 0.64), (-0.4, 0.56)], 0.08), 0.24, S)
        ink("Body", "Blue", rounded([(-0.2, 0.72), (0.42, 0.72), (0.74, 0.44), (0.44, 0.44)], 0.05), 0.32, S)
        flat("Body", "Glass", rounded([(-0.62, 0.78), (-0.14, 0.82), (-0.2, 0.92), (-0.52, 0.9)], 0.03), 0.27, S)
    # plataforma e foguete
    T = move(z=TOP)
    cyl("Lid", "Purple", T, 1.34, 0, 0.2, 8, True, 0.06)
    cyl("Lid", "Purple", T, 1.02, 0.16, 0.38, 20, True, 0.08, 0.9)
    for i in range(8):
        a = (i + 0.5) / 8 * 360
        box("Lid", "GlowLine", move(rz=a) @ Vector((1.0, 0, TOP + 0.28)), (0.1, 0.36, 0.12), 0, 1, False, move(rz=a) @ move(ry=-28))
    cyl("Lid", "Yellow", T, 0.4, 0.34, 0.72, 14, True, 0.05, 0.3)
    prof = [(0.34, 0.66), (0.5, 0.86), (0.58, 1.2), (0.54, 1.6), (0.43, 1.9)]
    lathe("Lid", "White", prof, T, 18)
    lathe("Lid", "Red", [(0.43, 1.88), (0.3, 2.14), (0.13, 2.34), (0, 2.4)], T, 18)
    for i in range(4):
        fin = rounded([(0.42, 1.24), (0.96, 0.82), (0.98, 0.42), (0.78, 0.48), (0.38, 0.8)], 0.07)
        plate("Lid", "Red", fin, 0.16, T @ move(rz=45 + i * 90) @ Matrix(((1, 0, 0, 0), (0, 0, 1, -0.08), (0, 1, 0, 0), (0, 0, 0, 1))), 0.04, 1)
    for y in (-1, 1):
        N = T @ move(0, 0, 1.34, rx=90 * -y)
        cyl("Lid", "Navy", N, 0.3, 0.46, 0.6, 16, False, 0.03)
        cyl("Lid", "Glass", N, 0.22, 0.5, 0.64, 14, False, 0.03)


def Ultimate():
    COLORS.update({
        "Outline": "14061A", "Trim": "36323F", "Wall": "CE1230", "Frame": "EA2B42", "Groove": "860A1E", "Inside": "740A18",
        "Glow": "FFB02A", "Metal": "FFC20E", "GlowLava": "FFC83A", "Lava": "FF7A12", "Gem": "FF2340", "GemLight": "FF7A8A",
        "Hole": "0D0512", "HoleBack": "5E0A22", "Rock": "7A2E1C", "RockDark": "4A1712", "Panel": "2F7BE8", "White": "F2F2FA",
        "Flame": "FF8A12", "FlameLight": "FFD12E",
    })
    base()
    for piece, c in list(groups):  # o trinco vira a joia
        if (piece, c) == ("Lid", "Metal"):
            del groups[(piece, c)]
    for turn in QUARTERS:
        for z in (0.4, SEAM + 0.55):
            piece = "Lid" if z > SEAM else "Body"
            for x in (-1.72, 1.72):
                box(piece, "GlowLava", turn @ Vector((x, -2.16, z)), (0.56, 0.08, 0.13), 0, 1, False, turn)
    cross = [(-0.24, 2.0), (0.24, 2.0), (0.34, 2.5), (0.92, 2.62), (0.92, 2.98), (0.4, 3.1), (0.24, 3.5), (-0.24, 3.5), (-0.4, 3.1), (-0.92, 2.98), (-0.92, 2.62), (-0.34, 2.5)]
    plate("Lid", "Metal", rounded(cross, 0.06), 0.4, front(0, -1.9), 0.07, 2)
    gem = [(0.38 * math.sin(i / 6 * math.tau), 0.5 * math.cos(i / 6 * math.tau)) for i in range(6)]
    bm = bmesh.new()
    F = front(0, 0) @ move(0, 2.8, 2.28)
    a = [bm.verts.new(F @ Vector((x, y, 0))) for x, y in gem]
    b = [bm.verts.new(F @ Vector((x * 0.55, y * 0.55, 0.26))) for x, y in gem]
    for i in range(6):
        bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
    bm.faces.new(a); bm.faces.new(b)
    commit(bm, "Lid", "Gem")
    flat("Lid", "GemLight", [(x * 0.5, y * 0.5 + 2.8) for x, y in gem], 0.03, front(0, -2.54))
    crack = lambda piece, F, *lines: [flat(piece, c, stroke(p, [w * k for w in ws]), d, F) for p, ws in lines for c, k, d in (("Lava", 1.9, 0.05), ("GlowLava", 1.0, 0.07))]
    crack("Body", FRONT, ([(-1.36, 1.94), (-1.0, 1.5), (-0.5, 1.36), (-0.2, 0.92), (-0.46, 0.5)], [0.02, 0.1, 0.12, 0.13, 0.02]),
          ([(1.4, 1.74), (0.96, 1.42), (0.6, 1.4), (0.42, 1.02), (-0.2, 0.92)], [0.02, 0.1, 0.11, 0.12, 0.1]))
    for k in (1, 2, 3):
        crack("Lid", QUARTERS[k] @ front(0, -1.95), ([(-1.0, 3.5), (-0.5, 3.2), (0.1, 3.4), (0.5, 3.06), (1.0, 3.14)], [0.02, 0.09, 0.1, 0.09, 0.02]))
    crack("Body", QUARTERS[2] @ FRONT, ([(-1.36, 1.9), (-0.8, 1.4), (-0.1, 1.5), (0.4, 0.96), (1.2, 0.7)], [0.02, 0.1, 0.12, 0.1, 0.02]))
    for s, S in sides():
        ink("Body", "HoleBack", rect(-1.36, 0.5, 1.36, 2.4, 0.3, 4), 0.06, S)
        flat("Body", "Lava", oval(0, 1.44, 1.22, 0.56, 28, 24), 0.12, S)
        flat("Body", "HoleBack", oval(0, 1.44, 1.06, 0.44, 28, 24), 0.14, S)
        flat("Body", "GlowLava", oval(0, 1.44, 0.8, 0.56, 24, 24), 0.18, S)
        flat("Body", "Hole", oval(0, 1.44, 0.56, 0.38, 22, 24), 0.22, S)
        for x, z, r in ((-0.86, 2.08, 0.26), (0.92, 0.86, 0.26)):
            flat("Body", "FlameLight", star(x, z, r), 0.2, S)
    # meteoro, órbita e satélite
    T = move(z=TOP)
    cyl("Lid", "Trim", T, 1.0, 0, 0.22, 18, True, 0.06)
    cyl("Lid", "Metal", T, 0.86, 0.18, 0.36, 18, True, 0.06)
    c = Vector((0, 0, TOP + 1.12))
    ball("Lid", "Rock", c, 0.78, True, 18)
    for a, e, r in ((-100, 10, 0.26), (-60, 42, 0.2), (-150, 34, 0.2), (-35, -8, 0.17), (-85, -28, 0.15), (30, 5, 0.22), (-180, -4, 0.18), (95, 15, 0.24)):
        d = Vector((math.cos(math.radians(a)) * math.cos(math.radians(e)), math.sin(math.radians(a)) * math.cos(math.radians(e)), math.sin(math.radians(e))))
        ball("Lid", "RockDark", c + d * 0.72, r, False, 9, (1, 1, 0.42), d.to_track_quat("Z", "Y").to_matrix().to_4x4())
    lean = Vector((0.55, 0.35, 1.0)).normalized()  # chamas para trás e para a direita
    q = lean.to_track_quat("Z", "Y").to_matrix().to_4x4()
    for n, wide, foot, size, color, line in ((7, 0.5, 0.42, 0.24, "Flame", True), (5, 0.26, 0.66, 0.2, "FlameLight", False), (1, 0.0, 0.6, 0.3, "Flame", True)):
        for i in range(n):
            a = (i + (0.5 if n == 5 else 0)) / n * math.tau
            up = [0.62, 0.36, 0.5][i % 3] + (0.35 if n == 1 else 0.12 if n == 5 else 0)
            at = lambda r, z, sway=0.0: tuple(c + q @ Vector((r * math.cos(a + sway), r * math.sin(a + sway), z)))
            horn("Lid", color, [(*at(wide, foot), size), (*at(wide * 1.12, foot + 0.22 + up * 0.3, 0.15), size * 0.86), (*at(wide * 0.8, foot + 0.3 + up * 0.75, 0.05), size * 0.4), (*at(wide * 0.9, foot + 0.34 + up, 0.25), 0.01)], 2, 7, line)
    O = Matrix.Translation(c) @ move(ry=-14, rx=8)
    torus("Lid", "Metal", O, 1.16, 0.055, 30, 6)
    k = O @ Vector((1.16 * math.cos(-0.5), 1.16 * math.sin(-0.5), 0))
    ball("Lid", "Metal", k, 0.16, True, 10)
    e = k + Vector((0.42, -0.05, 0.42))
    tube("Lid", "Metal", [k, e], 0.05, 6)
    Q = Matrix.Translation(e) @ move(ry=-35)
    r = Q.to_3x3().to_4x4()
    box("Lid", "White", e, (0.26, 0.3, 0.34), 0.05, 1, True, r)
    for s in (-1, 1):
        box("Lid", "Panel", Q @ Vector((s * 0.4, 0, 0)), (0.42, 0.07, 0.32), 0, 1, True, r)


def OP():
    COLORS.update({
        "Outline": "120A2C", "Trim": "5B2596", "Wall": "F3F0FC", "Frame": "FFFFFF", "Groove": "CFC8E6", "Inside": "2A0A5E",
        "Glow": "C43BFF", "Metal": "FFC20E", "Gold": "FFC20E", "Shark": "7381BF", "SharkDark": "5563A3", "Tooth": "FFFFFF",
        "Spot": "2B2036", "Hoof": "7A4028", "Pink": "FF93A8", "PinkDark": "9E2C48", "Horn": "FFF0D8", "GlowRing": "D24BFF",
        "GlowSoft": "8A22E0", "Hole": "08030F", "Rock": "4A1C86", "Black": "120A1C", "Band": "3A1268",
    })
    base(corners=False, latch=False, lid=False)
    # manchas de vaca e cascos
    spots = {
        0: [(-1.45, 1.5, 0.3, 0.42, 10), (1.2, 0.86, 0.46, 0.3, 30), (1.5, 1.9, 0.3, 0.42, -10)],
        1: [(0, 1.3, 0.56, 0.46, 20), (-1.2, 2.16, 0.5, 0.3, -20), (1.3, 2.2, 0.42, 0.3, 15), (-1.3, 0.95, 0.34, 0.26, 0), (1.2, 0.8, 0.4, 0.24, 25)],
        2: [(-0.1, 1.1, 0.6, 0.4, 30), (1.1, 1.95, 0.46, 0.34, 0), (-1.2, 1.9, 0.44, 0.3, -20)],
    }
    spots[3] = spots[1]
    for k, turn in enumerate(QUARTERS):
        for cx, cz, rx, rz, a in spots[k]:
            blob = [(cx + (x - cx) * w, cz + (z - cz) * w) for i, (x, z) in enumerate(oval(cx, cz, rx, rz, 24, a))
                    for w in [1 + 0.16 * math.sin(i / 24 * math.tau * 3 + cx * 5)]]
            flat("Body", "Spot", [(max(-1.9, min(1.9, x)), z) for x, z in blob], 0.13 if abs(cx) > 1 else 0.05, turn @ FRONT)
        c = turn @ Vector((-1.66, -1.66, 0))
        taper("Body", "Hoof", move(c.x, c.y, -0.02), (1.14, 1.14), (0.94, 0.94), 0.5, 0.16)
        box("Body", "Gold", (c.x, c.y, 0.58), (1.06, 1.06, 0.26), 0.09, 2, True)
    # dentes de baixo, por dentro da borda
    def tooth(piece, at, h, r):  # h < 0 = para baixo
        lathe(piece, "Tooth", [(r, 0), (r * 0.62, h * 0.5), (0, h)], Matrix.Translation(at), 8, True, (1, 1, 1), 0.5)
    for turn in QUARTERS[:2] + QUARTERS[3:]:
        for i in range(5):
            tooth("Body", turn @ Vector(((i - 2) * 0.62, -1.5, SEAM - 0.06)), 0.46, 0.22)
    # buraco negro, pedras, focinho e trinco
    H = front(0, 0) @ move(0, 1.72, 1.86)
    cyl("Body", "GlowSoft", H, 0.8, 0, 0.12, 26, True, 0.05)
    torus("Body", "GlowRing", H @ move(z=0.16), 0.52, 0.12, 26, 8, False)
    cyl("Body", "Hole", H, 0.46, 0.08, 0.22, 22, False, 0.03)
    for i in range(3):  # braços da espiral
        arm = []
        for j in range(9):
            a, r = math.radians(i * 120 + 20 + j * 13), 0.56 + j * 0.075
            arm.append((r * math.cos(a), r * math.sin(a) + 1.72))
        flat("Body", "GlowRing", stroke(arm, [0.2, 0.2, 0.19, 0.17, 0.14, 0.11, 0.08, 0.04, 0.0]), 0.17, FRONT)
    for x, z, r in ((-1.12, 2.14, 0.17), (1.1, 2.1, 0.19), (-1.0, 1.14, 0.16), (0.98, 1.4, 0.1), (-0.94, 1.78, 0.09)):
        ink("Body", "Rock", [(x + r * math.cos(i / 5 * math.tau + x), z + r * 1.15 * math.sin(i / 5 * math.tau + x)) for i in range(5)], 0.2, FRONT)
    ink("Body", "Gold", rect(-0.32, 0.88, 0.32, 1.12, 0.06), 0.36, FRONT)
    ink("Body", "Pink", rect(-0.64, 0.2, 0.64, 0.84, 0.26, 4), 0.42, FRONT)
    for x in (-0.24, 0.24):
        flat("Body", "PinkDark", oval(x, 0.52, 0.09, 0.14, 12), 0.45, FRONT)
    plate("Lid", "Gold", rect(-0.36, 2.44, 0.36, 2.92, 0.08, 3), 0.44, front(0, -1.88), 0.08, 2)
    # tampa: gengiva roxa, cantos e cabeça de tubarão
    for turn in QUARTERS:
        box("Lid", "Band", turn @ Vector((0, -1.74, SEAM + 0.28)), (3.4, 0.24, 0.54), 0.04, 1, False, turn)
        box("Lid", "Inside", turn @ Vector((0, -1.61, SEAM + 0.44)), (3.3, 0.08, 0.84), 0, 1, False, turn)
        c = turn @ Vector((-1.7, -1.7, 0))
        box("Lid", "Trim", (c.x, c.y, SEAM + 0.45), (0.96, 0.96, 0.92), 0.16, 3, True, None, True)
        for a, b in (((-1.24, -1.72), (0.13, 1.04)), ((-1.72, -1.24), (1.04, 0.13))):
            p = turn @ Vector((a[0], a[1], SEAM + 0.45))
            w = turn.to_3x3() @ Vector((b[0], b[1], 0))
            box("Lid", "Gold", p, (abs(w.x), abs(w.y), 0.98), 0.04, 1, False, None, True)
    box("Lid", "Inside", (0, 0, TOP - 0.24), (3.3, 3.3, 0.1), 0)
    z0, high = SEAM + 0.5, 1.42

    def skin(ang, t):  # superfície da cabeça: t = 0 na borda, 1 no topo
        w = 1.98 * (1 - t ** 2.5) ** 0.5 if t < 1 else 0
        e = 5 - 2.6 * t
        c, s = math.cos(ang), math.sin(ang)
        r = (abs(c) ** e + abs(s) ** e) ** (-1 / e)
        return Vector((w * r * c, w * r * s + 0.22 * t, z0 + high * t))
    N, M = 32, 9
    ts = [math.sin(i / M * math.pi / 2) for i in range(M)]
    bm = bmesh.new()
    rows = [[bm.verts.new(skin((i + 0.5) / N * math.tau, t)) for i in range(N)] for t in ts]
    tip = bm.verts.new(skin(0, 1))
    for a, b in zip(rows, rows[1:]):
        for i in range(N):
            bm.faces.new((a[i], a[(i + 1) % N], b[(i + 1) % N], b[i]))
    for i in range(N):
        bm.faces.new((rows[-1][i], rows[-1][(i + 1) % N], tip))
    low = [bm.verts.new((v.co.x * 0.84, v.co.y * 0.84, z0)) for v in rows[0]]
    for i in range(N):  # beiço por baixo; o miolo fica aberto por cima do forro
        bm.faces.new((rows[0][i], rows[0][(i + 1) % N], low[(i + 1) % N], low[i]))
    commit(bm, "Lid", "Shark")

    def stick(color, ang, t, size, line=True, out=0.0):  # bolinha achatada colada na pele
        p = skin(ang, t)
        n = (skin(ang + 0.05, t) - skin(ang - 0.05, t)).cross(skin(ang, min(t + 0.04, 0.99)) - skin(ang, t - 0.04)).normalized()
        x = (skin(ang + 0.05, t) - skin(ang - 0.05, t)).normalized()
        R = Matrix((x, n.cross(x), n)).transposed().to_4x4()
        ball("Lid", color, p + n * out, 1.0, line, 12, size, R)
        return p + n * out, R
    for turn in QUARTERS[:2] + QUARTERS[3:]:
        for i in range(5):
            tooth("Lid", turn @ Vector(((i - 2) * 0.56, -1.88, z0 + 0.03)), -0.5, 0.23)
    for s in (-1, 1):
        a = -math.pi / 2 + s * 0.62
        p, R = stick("Tooth", a, 0.44, (0.36, 0.25, 0.1), True, 0.0)
        stick("Black", a - s * 0.05, 0.43, (0.15, 0.17, 0.08), False, 0.07)
        stick("Tooth", a - s * 0.02, 0.48, (0.05, 0.05, 0.05), False, 0.14)
        brow = [R @ Vector((s * x, y, 0)) + p + R @ Vector((0, 0, 0.1)) for x, y in ((-0.42, 0.02), (0.0, 0.15), (0.42, 0.32))]
        horn("Lid", "SharkDark", [(*b, w) for b, w in zip(brow, (0.05, 0.12, 0.07))], 3, 7)
        stick("Black", -math.pi / 2 + s * 0.2, 0.5, (0.07, 0.11, 0.04), False, 0.0)
        for i in range(3):
            b = (0 if s > 0 else math.pi) + s * (-0.08 + i * 0.13)
            tube("Lid", "SharkDark", [skin(b + s * 0.05 * abs(j - 1), 0.3 + j * 0.14) * 1.0 for j in range(3)], [0.03, 0.055, 0.03], 6, False, False)
        spine = [(1.12, 0.3, TOP + 0.34, 0.3), (1.42, 0.28, TOP + 0.62, 0.34), (1.58, 0.24, TOP + 1.0, 0.28), (1.46, 0.2, TOP + 1.38, 0.17), (1.2, 0.18, TOP + 1.62, 0.02)]
        horn("Lid", "Horn", [(s * x, y, z, r) for x, y, z, r in spine], 3, 12)
        for x, y, z, r in ((1.5, 0.0, TOP + 0.62, 0.13), (1.72, 0.12, TOP + 0.98, 0.11), (1.38, 0.02, TOP + 1.2, 0.08), (1.6, 0.46, TOP + 0.7, 0.13)):
            ball("Lid", "Spot", (s * x, y, z), r, False, 8)
    fin = [(-0.66, TOP + 0.6), (-0.3, TOP + 1.1), (0.24, TOP + 1.62), (0.98, TOP + 1.98), (1.12, TOP + 1.9), (0.96, TOP + 1.3), (1.1, TOP + 0.5)]
    plate("Lid", "SharkDark", rounded(fin, 0.12), 0.4, side(1, -0.2, 0), 0.13, 2)
