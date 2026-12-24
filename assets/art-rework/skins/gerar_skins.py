# 42 skins: mesma geometria do tornado base (tornados/tornado_gen.py, mesma escala) + paleta + enfeite proprio.
# Uso: blender --background --factory-startup --python skins/gerar_skins.py -- [C01 G05 ...] [sheet]
import sys, os, math, random
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tornados"))
import bpy, numpy as np, tornado_gen as T, da_lib as da
from mathutils.bvhtree import BVHTree
from tornado_gen import Vector, UP, TAU, polar, lerp, mix, smooth
ROLES = ("shell", "shellB", "cav", "band", "bandB", "wind", "base", "crown", "debris", "spark", "foam", "flame", "smoke", "rock", "coral", "fang", "flow", "under", "eye", "rim")

# ---------------- paletas ----------------
PINK, HOT, CREAM, MINT, CARA = "FFB0D2", "FF74AE", "FFCBDD", "8CF7D6", "FFB85E"
def candy_pal(fid):  # o lado escuro puxa para rosa: creme na sombra nao vira cinza
    swirl = [HOT, CREAM, "FF86B6", MINT, HOT, CREAM, MINT]
    p = dict(hi="FFF8F0", lo="FF6CAC", khi=.45, klo=.32, shade={CREAM: ("FFE6F0", "FF93BE"), MINT: ("C8FFEE", "4FE6C0"), HOT: ("FF9CC6", "FF4A98"), PINK: ("FFD2E6", "FF82B8"), "FFB45E": ("FFD08A", "FF7A6A"), "FFC47A": ("FFDCA6", "FF8A78"), "FFE2AC": ("FFF0D0", "FFA08C"), "FFCE82": ("FFE4B0", "FF9078"), "FFC178": ("FFDCA6", "FF8A78"), "FFDC9E": ("FFF0D0", "FF9A8A")}, shell=[PINK, CREAM, MINT, CREAM, HOT], shellB=[MINT, CREAM, "A9F2DA", CREAM], cav=swirl, band=[CREAM, HOT, MINT],
             bandB=[CREAM, "4FD8B4"], wind=["FFDCEA", "BDF7E4"], base=["FFC2DA", CREAM], crown=[CREAM, "FFA6CC", "A4F4DC"], debris=[CARA, MINT, HOT], spark=[HOT, MINT], foam=["FFDCEA", "FFB8D6"],
             flame=[HOT, "FFB45E", CREAM], smoke=["FFC2DA"], rock=["FF8FBC", CREAM, "8FF0D4", "FF6CA6", "FFD0E2"], coral=[CARA, HOT], fang=[HOT, MINT, PINK], flow=[CREAM, HOT], under=["FF7FB0", CREAM], eye=["FFDCEA", HOT], rim=[CREAM, HOT, MINT])
    p.update({"T06_Typhoon": dict(crown=[PINK], band=[MINT, HOT, CREAM], shell=[PINK, CREAM, HOT, MINT, "FFC2DA"]),
              "T07_Firenado": dict(shell=["FF6F98", "FFA888", "FF93B4", CREAM, HOT], band=["FFA888", CREAM], flame=[HOT, "FF9E70", PINK, "FFB49A"]),
              "T08_VoidStorm": dict(shell=["C44A8E", "9C3C84", "E0649C"], cav=["7A2A68", HOT], band=[HOT, CREAM, MINT], base=[PINK, CREAM]),
              "T10_Maelstrom": dict(shell=[PINK, CREAM, HOT, CREAM, MINT, CREAM]),
              "T11_Reefbreaker": dict(crown=[PINK, MINT, CREAM], rock=[CREAM, PINK], coral=[HOT, MINT]),
              "T12_TwinVortex": dict(shell=[PINK, CREAM, HOT, CREAM], band=[HOT, CREAM]),
              "T14_MagmaTitan": dict(shell=[HOT, CREAM, MINT, "FF86B6", CREAM, HOT, MINT], band=[CREAM, MINT, PINK], smoke=[CREAM])}.get(fid, {}))
    return p

RAMP = {  # por forma: 4 tons do escuro ao claro; a luminancia da paleta base escolhe o tom, entao o material continua legivel
    "T01": ("5A3FB8", "8560DC", "A98BF0", "E6D9FF"), "T02": ("3E2370", "7446A8", "A472CC", "E0C2F2"), "T03": ("2C2674", "4E3EB0", "7B66D8", "D3C8FF"), "T04": ("2A1E68", "5434A4", "7A4CC8", "CDB4F8"),
    "T05": ("1C1858", "4534A4", "7E62DC", "DCCBFF"), "T06": ("1D1F6A", "4A3FC0", "8A78F0", "EDE6FF"), "T07": ("4A0F70", "A01EB0", "E048D8", "FFB8F2"), "T08": ("24164E", "502A90", "9A44DC", "E09CFF"),
    "T09": ("3E3266", "584A86", "8C7CB8", "D8CCEC"), "T10": ("221C6C", "4638AE", "6E5CD4", "DDD2FF"), "T11": ("2A1562", "5C2FA8", "9254D8", "F0D4FF"), "T12": ("1D1C5C", "4A3BA8", "8468D8", "DDD0FF"),
    "T13": ("2E1C58", "5A3890", "8A54CC", "D6A8FF"), "T14": ("1E1030", "6A1A8C", "D038C8", "FF9CF0")}
def lum(h): return (int(h[:2], 16) * .3 + int(h[2:4], 16) * .59 + int(h[4:], 16) * .11) / 255
def galaxy_pal(fid):
    base, ramp = T.PAL[fid], RAMP[fid[:3]]; L = lambda x: [x] if isinstance(x, str) else x
    al = [lum(c) for r in ROLES if r in base for c in L(base[r])]; lo, hi = min(al), max(al)
    def tone(c, i):
        u = (lum(c) - lo) / (hi - lo) * 2.999; k = int(u); x = mix(ramp[k], ramp[k + 1], u - k)
        return mix(x, "D24CE0", .22) if i % 2 else x  # variacao magenta dentro do proprio corpo
    p = {r: [tone(c, i) for i, c in enumerate(L(base[r]))] for r in ROLES if r in base}
    p.update(hi=ramp[3], lo=ramp[0], khi=.42, klo=.5)
    if fid.startswith("T14"): p.update(rock=["4A3468", "5C4280", "3E2A5A"], rockhi="A080D4", rocklo="0F0818", shell=["D038C8", "8E22B4", "F060DC"], cav=["E050D8", "8E22B4", "F58CEC"])
    if fid.startswith("T08"): p.update(band=["B04CF0", "7A34D0"], spark=["FF9CF6", "9FB0FF"])
    if fid.startswith("T12"): p.update(shellB=["9A5CE0", "B072EA", "8448CC"], bandB=["EBCBFF", "D9A6FF"])
    return p

SHADE = {"2A5CFF": ("5C86FF", "1E3AD8"), "12C6EE": ("66E4FF", "0C93E0"), "8B3CEB": ("B070FF", "5F22C4"), "F0359F": ("FF74C2", "C01C96"),  # sombra gira o matiz: laranja vai a coral, lima a verde vivo
         "FF6A3C": ("FF9A5C", "FF3A5C"), "7CF04A": ("B4FF7C", "22D47C"), "FFE24A": ("FFF6A0", "FFA83C")}
SHADE["FFC21A"] = ("FFE24A", "FF8A2A")  # ambar: o amarelo puro vira oliva na sombra
B, Y, V, M, O, L, A = "2A5CFF", "12C6EE", "8B3CEB", "F0359F", "FF6A3C", "7CF04A", "FFC21A"
BANDS = {1: (B, M), 2: (V, O), 3: (B, O), 4: (M, B), 5: (M, B), 6: (Y, V), 7: (V, O), 8: (M, Y), 9: (B, O), 10: (Y, M), 11: (V, Y), 12: (B, V), 13: (M, V), 14: (B, M)}  # duas ou tres faixas largas mandam no corpo
INKS = {frozenset((B, M)): (A, L), frozenset((V, O)): (L, Y), frozenset((B, O)): (L, "FFE24A"), frozenset((Y, V)): (A, M), frozenset((M, Y)): (A, B), frozenset((M, V)): (A, Y), frozenset((B, V)): (A, L)}
def paint_pal(fid):
    c = BANDS[int(fid[1:3])]; p = {r: list(c) for r in ROLES}
    p.update(hi="FFFFFF", lo="2A1070", khi=.3, klo=.26, shade=SHADE, ink=INKS.get(frozenset(c), (A, L)), cav=[SHADE[x][1] for x in c])
    if fid[:3] in ("T05", "T14"): p["ink"] = [A if fid[:3] == "T05" else L]
    return p

# ---------------- enfeites ----------------
def frame(sf, t, a, off):
    p = sf(t, a, off); ea = (sf(t, a + .02, off) - p) / .02; et = (sf(t + .02, a, off) - p) / .02
    return p, ea, et, ea.cross(et).normalized()
OFF = {"T09": .045, "T05": .03, "T14": .045, "T13": .02}
HI = {"T04": .8, "T09": .84, "T14": .84, "T05": 1, "T06": .8}  # acima disso a coroa cobre o funil

def tris(g): return sum(len(f) - 2 for V, F, C in g.raw.values() for f in F)
def candy(g):
    rng, k = random.Random(g.fid + "c"), g.fid[:3]; off, top = OFF.get(k, .012), HI.get(k, .93); s = .75 + .5 * g.E; P = "Sprinkles"
    wall = Skin(g)
    def icing(sf, t0, t1, a0, turns, w, c, seed, rim=False):  # cobertura em espiral: fita larga e fofa meio enterrada, borda de baixo em ondas que escorrem
        n = max(9, round(turns * 15)); S = []; O = []; FA = []; r2 = random.Random(seed)
        for j in range(n + 1):
            u = j / n; e = min(1, u * 5, (1 - u) * 5) ** .5 if 0 < j < n else .12; e = 1 if rim else e; a = a0 + turns * TAU * u; t = lerp(t0, t1, u); p, ea, et, nr = frame(sf, t, a, 0); fall = ((.6, 1.3, 3.4, 1.2, .6, 1.9, .9, 2.6, .8) if rim else (.55, 1.15, .7, 1.75, .8, 1.0, .6, 1.4, .75))[(j + seed) % 9] * r2.uniform(.85, 1.15)
            FA.append(fall); rows = [frame(sf, t + v * w * e / (1 if rim else et.length), a, 0)[::3] for v in (1, .45, -.35, -fall)]; o = [x for x in (wall.off(q, m)[0] for q, m in rows[:3]) if x is not None]; O.append(max(o) if o else .01); S.append((rows, e))
        if rim: S = [(rows[:3] + [(rows[2][0] - (UP + rows[2][1] * .25) * w * fl, rows[2][1])], e) for (rows, e), fl in zip(S, FA)]  # pingo cai na vertical, nao some sob o labio
        md = sorted(O)[n // 2]; O = [max(md - .02, min(md + .03, o)) for o in O]; O = [max(O[max(0, j - 1):j + 2]) for j in range(n + 1)]; O = [sum(O[max(0, j - 1):j + 2]) / len(O[max(0, j - 1):j + 2]) for j in range(n + 1)]
        V = [q + m * (O[j] + h * e) for j, (rows, e) in enumerate(S) for (q, m), h in zip(rows, (-.022, .024 * s, .032 * s, .012 if rim else -.012))]; F, C = [], []; hi, lo = "FFF8FC", "FFE6F0" if rim else "FF8CC0"
        for j in range(n):
            for m in range(3): b = 4 * j + m; F.append((b, b + 1, b + 5, b + 4)); C.append((hi, c, lo)[m])
        e = (V[5] - V[4]).cross(V[8] - V[4]).dot(S[1][0][0][1]); g.add(P, V, [f if e > 0 else f[::-1] for f in F], C)
    def mint(p, nr, r, c):  # bala de hortela: disco abaulado com gomos alternados, encaixado na parede
        x = nr.cross(UP).normalized(); y = nr.cross(x); N = 8; ring = lambda q, h: [p + (x * math.cos(m * TAU / N) + y * math.sin(m * TAU / N)) * q * r + nr * h * r for m in range(N)]
        V = ring(1, -.35) + ring(.92, .3) + [p + nr * r * .5]; F = [(m, (m + 1) % N, N + (m + 1) % N, N + m) for m in range(N)] + [(N + m, N + (m + 1) % N, 2 * N) for m in range(N)]; e = (V[N + 1] - V[N]).cross(V[2 * N] - V[N]).dot(nr)
        g.add(P, V, [f if e > 0 else f[::-1] for f in F], [mix(c, "8A1E5A", .2)] * N + [(c, "FFF4F0")[m % 2] for m in range(N)])
    def gum(p, nr, r, c):  # jujuba: cone macio de seis lados
        x = nr.cross(UP).normalized(); y = nr.cross(x); ring = lambda q, h: [p + (x * math.cos(m * TAU / 6) + y * math.sin(m * TAU / 6)) * q * r + nr * h * r for m in range(6)]
        V = ring(1, -.3) + ring(.62, .85) + [p + nr * r * 1.15]; F = [(m, (m + 1) % 6, 6 + (m + 1) % 6, 6 + m) for m in range(6)] + [(6 + m, 6 + (m + 1) % 6, 12) for m in range(6)]; e = (V[7] - V[6]).cross(V[12] - V[6]).dot(nr)
        g.add(P, V, [f if e > 0 else f[::-1] for f in F], [(c, mix(c, "FFFFFF", .18))[m % 2] for m in range(6)] + [mix(c, "FFFFFF", .4)] * 6)
    heavy = tris(g) > 2550 or len(g.surfs) > 1  # forma cara: o orcamento vai para pingos e granulado, sem fita extra
    m = len(g.surfs); B = [] if heavy else [(sf, q) for sf in g.surfs for q in range(2 if m == 1 and k not in ("T01", "T06", "T09", "T05") else 1)]
    for i, (sf, q) in enumerate(B):
        if tris(g) > 2700: break
        c = (.03 + .2 * (sf(.5, 0) - sf(.5, math.pi)).length / 2) * .85; icing(sf, *((.1, .56), (.42, top - .1))[q] if len(B) > m else (.12, top - .14), q * 2.6 + i * .7, 1.05, min(c, .062), ("FFDDEA", "FFD0E2")[i % 2], i)
    for i, sf in enumerate(g.surfs):  # beirada coberta e pingos grandes, bojudos, soltos do labio: 10 a 15% da altura
        if not heavy: icing(sf, top - .02, top - .02, i, 1, .026, "FFDDEA", i, True)
        n = 6 if m > 1 else 6 if k == "T01" or heavy else 8
        edge = Skin(g, (P,) if P in g.raw else ())
        for q in range(n):
            a = q * TAU / n + i + .25 * (q % 2); L = (.165, .1, .135, .09, .15, .11, .125)[(q * 3 + i) % 7 if m > 1 else q % 7]; w = (.05, .038, .044)[q % 3] * (.8 if m > 1 else 1) * (.72 + .7 * g.E); p, ea, et, nr = frame(sf, top - .02, a, 0); o = polar(a)
            if m > 1: a = math.pi * (i == 0) + (q - 2.5) * .7; p = sf(top - .02, a); o = polar(a)  # no Twin os pingos ficam do lado de fora, nunca entre os funis
            c0 = (sf(top, 0) + sf(top, math.pi)) / 2; best = None
            for z in ([.45 + .03 * y for y in range(16)] if k == "T05" else [p.z + .02 - .02 * y for y in range(7)]):  # labio real: raio horizontal de fora para dentro, guarda o contato mais externo
                hit = edge.t.ray_cast(Vector((c0.x, c0.y, z)) + o * (.45 if m > 1 else 1.5), -o)[0]
                if hit is not None and (best is None or (hit - c0).xy.length > best[0]): best = ((hit - c0).xy.length, z)
            p = Vector((c0.x, c0.y, 0)) + o * best[0] + UP * best[1]
            sd = polar(a + math.pi / 2); b = w * .84; R = []  # nasce larga e colada na beirada, afina no meio e fecha em bolha redonda
            for z, x, y, d in ((-w * .35, 1.75, .5, -.22), (w * .45, .8, .6, .02), (max(w * .95, L * .55 - b), .4, .4, .12), (L - b * 1.65, .55, .55, .14), (L - b * .95, .84, .84, .14), (L - b * .28, .55, .55, .14)):
                c = p - UP * z + o * w * d; R.append([c + (sd * math.cos(f) * x + o * math.sin(f) * y) * w for f in (v * TAU / 5 for v in range(5))])
            if m > 1 or L < .11: del R[3]  # pingo curto: do pescoco direto para a bolha
            R.append([p - UP * L + o * w * .14]); g.loft(P, R, lambda j, y: "FFF0F6" if j < 1 else "FFFFFF")
    skin = Skin(g, (P,)); turns = 1.7; n = 14 if k == "T01" else 24 if m == 1 and heavy else 8 if m > 1 else 34
    for sf in g.surfs:  # granulado em duas helices que sobem do pe a boca, deitado no sentido do vento
        for i in range(n):
            if tris(g) > 3485 - 8: break
            u = (i * 13 % n + .5) / n; v = i % 2; t = lerp(.1, top - .1, u); a = v * math.pi + u * turns * TAU + rng.uniform(-.12, .12); p, ea, et, nr = frame(sf, t, a, 0); w, l = .0145 * s, .042 * s
            if k == "T05" and i % 3:  # aqui o topo e a supernuvem: o granulado cai sobre ela em espiral
                r = lerp(.16, .56, u) * g.E * 1.6; hit = skin.t.ray_cast(polar(a, r, 1.5), -UP)
                if hit[0] is None: continue
                p, nr = hit[0], hit[1]; ea = nr.cross(-polar(a)); et = polar(a) * -.3; et = et - nr * et.dot(nr); o = 0
            else: o = skin.off(p, nr)[0]
            d = (ea * turns * TAU + et * (top - .2)).normalized(); d = (d + nr.cross(d) * rng.uniform(-.35, .35)).normalized(); q = nr.cross(d); p = p + nr * ((o if o is not None else .01) + w * .45)
            ring = lambda c: [c + (nr * math.cos(-y * TAU / 3) + q * math.sin(-y * TAU / 3)) * w for y in range(3)]
            cl = ("FFD23C", "5CB8FF", "8E5CF0", "FF5A3C", "2FC79C")[i % 5]; g.loft(P, [ring(p - d * l), ring(p + d * l)], lambda j, y: cl if y else mix(cl, "FFFFFF", .35))
    N = 4 if k == "T01" else 8
    for i in range(N):  # hortelas e jujubas encaixadas na parede, tamanhos variados, grandes no alto
        if tris(g) > 3485 - 26: break
        sf = g.surfs[i % m]; u = ((i * 3) % N + .5) / N; t, a = lerp(.2, top - .16, u), i * 2.4 + .5; p, ea, et, nr = frame(sf, t, a, 0); o = wall.off(p, nr)[0] or 0; r = (.034 + .03 * u) * s * (1.15, .8, 1)[i % 3]; q = p + nr * (o + .004)
        mint(q, nr, r, (HOT, "FF8A3C", "2FC79C")[i // 2 % 3]) if i % 2 == 0 else gum(q, nr, r * .8, ("8E5CF0", "2FC79C", "FFB62E", HOT)[i // 2 % 4])

class Skin:  # projeta pontos na parede de verdade, para a tinta deitar sobre fita, placa e dobra
    def __init__(self, g, extra=()):
        S = [p for p in [*g.base_parts, *extra] if p not in LOOSE]; V, F = soup(g, S); self.t = BVHTree.FromPolygons(V, F); self.c = [c for p in S for c in g.raw[p][2]]; self.p = [p for p in S for _ in g.raw[p][1]]
    def off(self, p, nr):  # quanto a parede real esta acima da superficie lisa neste ponto
        q, n, f, d = self.t.ray_cast(p + nr * .16, -nr, .3); return (None, None) if q is None else ((q - p).dot(nr), f)
    def lay(self, P, lift, flat=.014):  # deita os pontos (posicao, normal) na parede, ignorando sulcos e degraus
        O = [self.off(p, n)[0] for p, n in P]; ok = sorted(o for o in O if o is not None) or [.02]; m = ok[int((len(ok) - 1) * .8)]
        return [p + n * (max(m - flat * .5, min(m + flat * 1.4, m if o is None else o)) + lift) for (p, n), o in zip(P, O)]
def patch(g, wall, sf, t, a, la, lt, out, col, skirt):  # mancha chapada: contorno, anel do meio e centro
    n = len(out); at = lambda u, v: frame(sf, t + v / lt, a + u / la, 0)[::3]; hi, lo = SHADE[col]
    P = [at(*q) for q in out] + ([at(q[0] * .55, q[1] * .55) for q in out] if skirt else []) + [at(0, 0)]; V = wall.lay(P, .008); V = [v + P[i][1] * (0 if not skirt or i < n else .014 if i < 2 * n else .02) for i, v in enumerate(V)]  # miolo abaulado: a parede nao fura a mancha
    m = n if skirt else 0; top = [hi if out[i][1] > 0 and out[i][0] < 0 else col for i in range(n)]
    F = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(m)] + [(m + i, m + (i + 1) % n, m + n) for i in range(n)]; C = [col] * m + top
    if skirt: V += [v - P[i][1] * .024 for i, v in enumerate(V[:n])]; F += [(2 * n + 1 + i, 2 * n + 1 + (i + 1) % n, (i + 1) % n, i) for i in range(n)]; C += [lo] * n  # borda baixa: a tinta tem corpo, sem espeto
    g.add("Paint", V, F, C)
def splat(g, rng, wall, sf, t, a, size, ink, near, drops=4, only=""):
    p, ea, et, nr = frame(sf, t, a, 0); _, f = wall.off(p, nr); la, lt = ea.length, et.length; under = wall.c[f] if f is not None else "808080"
    far = lambda c: sum(abs(int(c[i:i + 2], 16) - int(under[i:i + 2], 16)) for i in (0, 2, 4)); col = max(ink, key=lambda c: min(far(c), 600) + rng.uniform(0, 90) - sum(500 * max(0, 1 - (q - p).length / (size * 4)) for q, x in near if x == c)); near.append((p, col))  # vizinhas nunca repetem a cor
    # contorno = uniao de circulos desiguais: poca assimetrica de borda redonda, nunca estrela
    C = [(0, 0, 1)]; d0 = rng.uniform(0, TAU)
    for m in range(5): b = d0 + m * TAU / 5 + rng.uniform(-.3, .3); r = (.44, .26, .36, .22, .4)[m]; C.append((math.cos(b) * .95, math.sin(b) * .95, r))
    n = 18; out = []
    for i in range(n):
        b = i * TAU / n; ux, uy = math.cos(b), math.sin(b); R = 0
        for cx, cy, r in C: h = cx * ux + cy * uy; q = r * r - (cx * cx + cy * cy - h * h); R = max(R, h + math.sqrt(q) if q > 0 else 0)
        out.append((ux * R * size, uy * R * size * .92))
    patch(g, wall, sf, t, a, la, lt, out, col, True)
    L, w = size * rng.uniform(1.9, 2.4), size * .3; sl = -.62  # rastro que afina, no sentido da espiral do giro
    pts = [(0, 1.7), (.4, .95), (.75, .42)]; axis = lambda u: (-size * .5 - L * u * .85, L * u * sl - size * .3)
    q = [axis(u) for u, _ in pts]; nx, ny = -sl, -.85; k = math.hypot(nx, ny); nx, ny = nx / k, ny / k; tip = axis(1)
    sat = [(axis(1.22), .2)] + [((math.cos(b) * d * size, math.sin(b) * d * size), r) for b, d, r in ((2.5, 1.75, .28), (.5, 1.7, .24), (-1.2, 1.65, .3), (1.5, 1.8, .17))]
    for (x, y), r in sat[:drops]:  # gotas redondas que saltaram da mancha: 15 a 30% do tamanho dela
        x += rng.uniform(-.15, .15) * size; y += rng.uniform(-.15, .15) * size; r *= size; tt = t + y / lt; p2, _, _, n2 = frame(sf, tt, a + x / la, 0); f = wall.off(p2, n2)[1]
        if not .06 < tt < .97 or f is None or (only and not wall.p[f].startswith(only)): continue
        patch(g, wall, sf, tt, a + x / la, la, lt, [(math.cos(j * TAU / 7) * r, math.sin(j * TAU / 7) * r) for j in range(7)], col, False)
    left = [(x + nx * w * m, y + ny * w * m) for (x, y), (_, m) in zip(q, pts)]; right = [(x - nx * w * m, y - ny * w * m) for (x, y), (_, m) in zip(q, pts)]
    V = wall.lay([frame(sf, t + y / lt, a + x / la, 0)[::3] for x, y in left + right + [tip]], .006)
    m = len(pts); F = [(i, i + 1, m + i + 1, m + i) for i in range(m - 1)] + [(m - 1, 2 * m, 2 * m - 1)]; e = (V[1] - V[0]).cross(V[m] - V[0]).dot(nr)
    g.add("Paint", V, [f if e > 0 else f[::-1] for f in F], [col] * m)

def bands(g):  # repinta a base: faixas helicoidais largas; fita, coroa e placa pegam a cor da faixa onde estao
    k = g.fid[:3]; rev = {x: v for c, (a, b) in SHADE.items() for x, v in ((a, 0), (b, 2))}; rev.update({c: 1 for c in SHADE}); tw = {"T05": .9, "T12": .8}.get(k, .75)
    def zone(q, C):
        cx = (-.375 if q.x < 0 else .385) if k == "T12" else 0; return C[int((math.atan2(q.y, q.x - cx) / TAU - tw * max(q.z, 0) ** .8) % 1 * len(C))]
    cv = g.raw["Crown"][0][:13 * 24] if k == "T05" else None  # copa do furacao: 13 aneis de 24 pontos, 6 bracos de 4
    for part in list(g.raw):
        V, F, C = g.raw[part]; pal = list(BANDS[int(k[1:])]); root = list(range(len(V)))
        if k == "T12": pal = [B, Y] if part in ("Inner", "Outer") else [M, O] if part in ("InnerB", "OuterB") else [Y]
        if k == "T14" and part == "Inner": pal = [A]  # frestas ambar entre as placas
        def find(i):
            while root[i] != i: root[i] = root[root[i]]; i = root[i]
            return i
        for f in F:
            for i in f[1:]: root[find(i)] = find(f[0])
        isl = {}
        for j, f in enumerate(F): isl.setdefault(-1 - (j % 48 // 2 + 1) % 24 // 4 if cv and part == "Crown" and max(f) <= 13 * 24 else find(f[0]) if not part.startswith("Inner") else j // 2, []).append(j)
        arm = cv and part == "Crown"; assert not arm or len(isl) == 30, len(isl)  # 6 bracos + 4 massas de nuvem por braco, nesta ordem; a divisa de cor fica no sulco, nao na crista
        for n, js in enumerate(isl.values()):
            vote = {}
            for j in js: q = sum((V[i] for i in F[j]), Vector()) / len(F[j]); x = (M, Y, B)[(min(range(len(cv)), key=lambda i: (cv[i] - q).length_squared) + 1) % 24 // 4 % 3] if cv and part in ("Wind", "Debris") else zone(q, pal); vote[x] = vote.get(x, 0) + 1
            x = (M, Y, B)[(n if n < 6 else (n - 6) // 4) % 3] if arm else max(vote, key=vote.get)
            for j in js: lv = rev.get(C[j], 1); C[j] = x if lv == 1 else mix(x, SHADE[x][0 if lv == 0 else 1], .6)

def paint(g):
    bands(g); rng, k = random.Random(g.fid + "p"), g.fid[:3]; wall = Skin(g); near = []; ink = g.pal["ink"]; top = {"T05": .85, "T04": .84, "T09": .9, "T14": .9, "T06": .8, "T03": .8, "T02": .82, "T01": .82}.get(k, .86)
    big = k != "T14"; n = 4 if k == "T01" else (5 if tris(g) > 2700 else 6) if big else 40; done = 0
    for i in range(n):
        if tris(g) > 3490 - 138 or done == 6: break
        sf = g.surfs[i % len(g.surfs)]; t = lerp(.24, top, 1 - ((i * (n - 1) if big else i * 17) % n + .5) / n); a = i * 2.4 - 1.6 + rng.uniform(-.2, .2); c = (sf(t, 0, 0) - sf(t, math.pi, 0)).xy.length / 2; size = min(.035 + .27 * c, .15) * (1.1, .8, .95)[i % 3]
        if not big:  # Magma: tinta so dentro das frestas, nunca por cima da placa
            size = .05; p, ea, et, nr = frame(sf, t, a, 0); f = [wall.off(p + ea.normalized() * x * size + et.normalized() * y * size, nr)[1] for x, y in ((0, 0), (.7, 0), (-.7, 0), (0, .6), (0, -.6))]
            if any(x is None or not wall.p[x].startswith("Inner") for x in f): continue
        done += 1; splat(g, rng, wall, sf, t, a, size, ink, near, 5 if tris(g) < 2600 else 4, "" if big else "Inner")

DRG = {  # altura inicial/final, voltas, raio do corpo
    "T01": (.08, .72, 1.5, .034), "T02": (.09, .76, 1.6, .034), "T03": (.07, .7, 1.5, .042), "T04": (.05, .82, 1.12, .05), "T05": (.05, .5, 1.12, .044), "T06": (.04, .76, 1.12, .047), "T07": (.04, .72, 1.12, .046),
    "T08": (.05, .74, 1.12, .049), "T09": (.05, .82, 1.12, .05), "T10": (.07, .76, 1.5, .048), "T11": (.05, .82, 1.12, .05), "T12": (.06, .72, 0, .042), "T13": (.05, .8, 1.12, .05), "T14": (.05, .8, 1.12, .05)}
GIRTH = T.table([(0, .1), (.18, .3), (.34, .62), (.5, 1.28), (.6, 1.34), (.76, .88), (.9, .56), (1, .6)])  # cauda de chicote, barriga cheia, pescoco fino
GIRTH2 = T.table([(0, .24), (.12, .42), (.28, .85), (.45, 1.55), (.58, 1.68), (.74, 1.15), (.88, .7), (1, .66)])  # formas largas: cauda conica e curta, barriga bem mais grossa
OK = ("T01", "T02", "T03", "T10")  # dragoes aprovados: receita congelada
LOOSE = ("Wind", "Debris", "Sparks")  # peca solta que cruza o dragao sai: o corpo dele ocupa aquele rastro
def soup(g, parts):
    V, F = [], []
    for p in parts: n = len(V); V += g.raw[p][0]; F += [tuple(i + n for i in f) for f in g.raw[p][1]]
    return V, F
def drop_hits(g, tree):
    for p in [q for q in LOOSE if q in g.raw]:
        V, F, C = g.raw[p]; root = list(range(len(V)))
        def find(i):
            while root[i] != i: root[i] = root[root[i]]; i = root[i]
            return i
        for f in F:
            for i in f[1:]: root[find(i)] = find(f[0])
        hit = {find(F[b][0]) for _, b in tree.overlap(BVHTree.FromPolygons(V, F))}; keep = [i for i in range(len(V)) if find(i) not in hit]; new = {o: i for i, o in enumerate(keep)}
        k = [i for i, f in enumerate(F) if find(f[0]) not in hit]; g.raw[p] = ([V[i] for i in keep], [tuple(new[i] for i in F[j]) for j in k], [C[j] for j in k])
        if not k: del g.raw[p]

def dragon(g):
    solid = [p for p in g.base_parts if p not in LOOSE]; V, F = soup(g, solid); wall = BVHTree.FromPolygons(V, F); pts = []
    for f in F:  # nuvem de pontos da forma: mede o raio real em cada angulo e altura
        a, b, c = (V[i] for i in f[:3])
        for tri in ((a, b, c),) if len(f) == 3 else ((a, b, c), (c, V[f[-1]], a)):
            m = 6; pts += [(tri[0] * i + tri[1] * j + tri[2] * (m - i - j)) / m for i in range(m + 1) for j in range(m + 1 - i)]
    pts = np.array(pts)
    push, lo, hi = np.zeros(80), 0, 0
    for step in range(90):  # afasta da parede so o trecho que toca; sem raio sobrando, a cabeca desce ou a cauda sobe um pouco
        g.raw.pop("Serpent", None); path, full = coil(g, pts, push, lo, hi); SV, SF = g.raw["Serpent"][:2]; tree = BVHTree.FromPolygons(SV, SF); hits = {a for a, _ in tree.overlap(wall)}
        if not hits: z = [v.z for v in SV]; print(f"  OK {g.fid} dragao livre no passo {step}, sobe de {min(z):.2f} a {max(z):.2f}"); break
        at = {min(range(len(path)), key=lambda q: (path[q] - SV[SF[a][0]]).length_squared) for a in hits}; n = len(path) - 1; stuck = {q for q in at if full[q]}
        add = np.zeros(80)
        for q in at: add[max(0, q - 2):q + 3] = .008
        push += add; hi += .008 * any(q > n * .5 for q in stuck); lo += .008 * any(q <= n * .5 for q in stuck)
    else: print(f"  FORA {g.fid} dragao ainda cruza {len(hits)}")
    drop_hits(g, tree)

def coil(g, pts, push, lo, hi):
    k = g.fid[:3]; gir = GIRTH if k in OK else (lambda u: GIRTH2(u ** 1.35)) if k == "T12" else GIRTH2; D = dict(back="C9A0FF", side="E2CCFF", belly="FFF0FF", dark="6A3FC4", fin="FF7CF0", horn="FFF0C8", eye="5CFFF4"); P = "Serpent"
    lim = max(math.hypot(v.x, v.y) for v in g.ext) * .985; zmax = max(v.z for v in g.ext); t0, t1, turns, rb = DRG[k]; t0 += lo + (.035 if k in OK else .05); t1 -= hi; h = rb * 2.45; END = -1.35
    def reach(cx, cy, a, z, dz):  # raio da parede perto deste ponto
        x, y = pts[:, 0] - cx, pts[:, 1] - cy; m = (np.abs(pts[:, 2] - z) < dz) & (np.cos(np.arctan2(y, x) - a) > .972) & (np.hypot(x, y) < .5 if k == "T12" else True); return float(np.hypot(x, y)[m].max()) if m.any() else .05
    if k == "T12":  # as colunas nunca ficam amarradas por um trecho grosso
        segs = [(-.375, 0, .1 + lo, .18 + lo, 5.95, 1.05, 9), (.385, 0, .15 + lo, .74 - hi, -2.2 - TAU, -1.2, 19)]  # rabo fino no funil A, um oito baixo por tras e pelo vao, corpo enrolado so no B
    else: segs = [(0, 0, t0, t1, END - turns * TAU, END, round(turns * (16 if tris(g) < 2850 else 14)))]
    path, full = [], []; tot = sum(q[-1] for q in segs); U = lambda si, u: (sum(q[-1] for q in segs[:si]) + u * segs[si][-1]) / tot  # posicao no corpo inteiro
    for si, (cx, cy, z0, z1, a0, a1, n) in enumerate(segs):
        Rr, Q = [], []
        for j in range(n + 1):
            u = j / n; a = lerp(a0, a1, u); z = lerp(z0, z1, u) + (z1 - z0) / max(abs(a1 - a0) / TAU if k == "T12" else turns, .8) / TAU * (.48 * math.sin(2 * (a - END)) if k in OK else .55 * math.sin(2 * (a - END + .8))) - .02 * max(0, u * 6 - 5) * (si == len(segs) - 1); w = max(0, u * 3 - 2) if si == len(segs) - 1 else 0
            Q.append((a, z)); Rr.append(max(reach(cx, cy, a, z, rb * gir(U(si, u)) * 1.3 + h * .5 * w), .05) + rb * gir(U(si, u)) * 1.1 + .006 + push[min(len(path) + 5 * (si > 0) + j, 79)] + h * .42 * w)
        Rr = [max(Rr[max(0, j - 1):j + 2]) for j in range(n + 1)]; Rr = [sum(Rr[max(0, j - 2):j + 3]) / len(Rr[max(0, j - 2):j + 3]) for j in range(n + 1)]
        Q = [(a, max(z, .05 + .02 * (j < 3))) for j, (a, z) in enumerate(Q)]  # cauda nunca entra no chao
        seg = [polar(a, r, z) + Vector((cx, cy, 0)) for (a, z), r in zip(Q, Rr)]
        for j, p in enumerate(seg):
            e = max(0, j / n * 4 - 3) if si == len(segs) - 1 else 0; m = lim - max(rb * gir(U(si, j / n)) * 1.12, h * .5 * e); r = math.hypot(p.x, p.y); full.append(r > m)
            if r > m: p.x *= m / r; p.y *= m / r
        if path:  # ponte em S: sai e chega no rumo do corpo
            full[len(path):len(path)] = [False] * 5; p, q = path[-1], seg[0]; l = (q - p).length; d0, d1 = (p - path[-2]).normalized() * l, (seg[1] - q).normalized() * l
            path += [p * (2 * u ** 3 - 3 * u * u + 1) + d0 * (u ** 3 - 2 * u * u + u) + q * (3 * u * u - 2 * u ** 3) + d1 * (u ** 3 - u * u) for u in (i / 6 for i in range(1, 6))]
        path += seg
    n = len(path) - 1; rings, top = [], []; ctr = lambda p: Vector((0, 0, p.z)) if k != "T12" else Vector((-.375 if p.x < 0 else .385, 0, p.z))
    for j, p in enumerate(path):
        u = j / n; d = (path[min(j + 1, n)] - path[max(j - 1, 0)]).normalized(); o = p - ctr(p); o = o - d * o.dot(d); o.normalize(); up = o.cross(d)
        if k == "T12" and up.z < 0: up = -up; o = d.cross(up)
        r = rb * gir(u)
        top.append((p, d, o, up, r)); rings.append([p + (o * math.cos(f) * .92 + up * math.sin(f) * 1.08) * r for f in (1.57 - m * TAU / 6 for m in range(6))])
    cs = (D["back"], D["side"], D["belly"], D["belly"], D["dark"], D["back"])
    g.loft(P, rings, lambda j, s: mix(cs[s], D["dark"], .3) if j % 3 == 0 and s in (0, 1, 5) else cs[5 - s if k == "T12" and path[j].x < 0 else s])
    for j in range(3, n, 2 if tris(g) < 3000 else 4):  # crista dorsal, maior no meio do corpo
        p, d, o, up, r = top[j]; q = (up + o * .5).normalized(); b = p + q * r * .8; sd = q.cross(d) * r * .3
        g.add(P, [b - d * r * 1.1, b + sd, b + d * r * .6, b - sd, b + q * r * 1.5 - d * r * 1.7], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], [D["fin"], D["fin"], "D05CE0", "D05CE0"])
    p, d, o, up, r = top[0]; g.pal["_f"] = D["fin"]; g.pal["_h"] = D["horn"]; g.pal["_e"] = D["eye"]; g.pal["_k"] = "3A1C7A"
    for v in (0, .75, -.75): g.shard(P, p, -d + up * v, rb * (2.4 if k in OK else 2.9), rb * (.5 if k in OK else .85), "_f", 0, .15, .5)
    # cabeca: cranio com testa, focinho que afina ate as narinas, boca aberta
    p, d, o, up, r = top[-1]
    d = (d + Vector((p.x, p.y, 0)).normalized() * .16 - UP * .05).normalized(); up = (up - d * up.dot(d)).normalized(); o = d.cross(up)
    at = lambda f, s, u: p + (d * f + o * s + up * u) * h
    def hexa(f, w, tw, bw, hi, mid, lo): return [at(f, -tw, hi), at(f, tw, hi), at(f, w, mid), at(f, bw, lo), at(f, -bw, lo), at(f, -w, mid)]
    hc = (D["side"], D["back"], D["belly"], D["dark"], D["belly"], D["back"])
    g.loft(P, [hexa(-.45, .3, .16, .16, .3, 0, -.3), hexa(.1, .66, .34, .36, .66, .12, -.38), hexa(.55, .6, .4, .34, .74, .2, -.2), hexa(.85, .42, .24, .28, .44, .14, -.1), hexa(1.55, .3, .15, .22, .3, .08, -.1), hexa(1.95, .34, .2, .2, .38, .1, -.1), hexa(2.2, .16, .1, .1, .2, .06, -.04)], lambda j, s: hc[s])
    rect = lambda f, w, lo, hi: [at(f, -w, hi), at(f, w, hi), at(f, w * .7, lo), at(f, -w * .7, lo)]
    g.loft(P, [rect(*x) for x in ((.15, .42, -.62, -.28), (.95, .32, -.86, -.58), (1.7, .22, -.98, -.76), (1.95, .1, -.94, -.8))], lambda j, s: (D["fin"], D["side"], D["belly"], D["side"])[s])
    for s in (1, -1):
        g.sweep(P, [at(.25, s * .32, .62), at(-.4, s * .5, .92), at(-1.15, s * .55, .95), at(-1.8, s * .5, 1.2)], [o * s] * 4, .15 * h, .15 * h, (D["horn"],) * 4, taper="tusk", power=.6)
        g.sweep(P, [at(1.95, s * .26, .1), at(2.2, s * .6, -.2), at(1.6, s * .66, -.7), at(.7, s * .6, -.95)], [up] * 4, .06 * h, .06 * h, (D["fin"],) * 4, taper="tusk")
        g.shard(P, at(.78, s * .47, .34), d + up * .5, .62 * h, .15 * h, "_k", 0, .5, 1); g.shard(P, at(.8, s * .53, .35), d + up * .45, .42 * h, .11 * h, "_e", 0, .5, 1)
        g.shard(P, at(1.7, s * .2, -.08), -up, .36 * h, .07 * h, "_h", 0, .2, 1)
        for v, w in ((.35, 1.0), (-.35, .85)): g.shard(P, at(-.05, s * .5, v), -d * 1.2 + o * s * .4 + up * v * .8, w * 1.3 * h, .24 * h, "_f", 0, .12, .4)
    return path, full

FAM = {"C": (candy_pal, candy, "Candy", "candy"), "G": (galaxy_pal, dragon, "GalaxyDragon", "galaxy"), "P": (paint_pal, paint, "Paintball", "paint")}
if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; S = os.path.join(da.ROOT, "skins")
    for f, (pal, orn, suf, tag) in FAM.items():
        ids = [(x, f"{f}{x[1:]}_{suf}") for x in T.FORMS]
        for fid, name in ids:
            if "sheet" in want or (want and name[:3] not in want and f not in want): continue
            g = T.make(fid, pal(fid), name, orn); T.view(name, "tornados"); st = g.model.export(os.path.join(S, name), 3500)
            print(f"OK {name} tris {st['tris']} raio/atual {st['radius'] / g.H / T.ENV[fid]['radius_over_height']:.3f} alt {st['size'][2] / g.H:.3f}")
        if not want or "sheet" in want: T.thumbs([n for _, n in ids], [os.path.join(S, n) for _, n in ids], os.path.join(da.ROOT, "previews", "tornados", f"_comparativo_{tag}.png"), bpy.app.tempdir)
