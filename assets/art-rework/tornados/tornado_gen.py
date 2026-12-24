# Gerador dos 14 tornados. Unidades internas: altura = 1; no fim escala para H (TornadoConfig, R = 1) e para a
# largura do modelo atual (envelope.json). Cor por PAPEL (shell, band...), entao a skin troca so a paleta.
import sys, os, math, json, random
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "lib"))
import bpy, bmesh, da_lib as da
from mathutils import Vector
TAU = math.tau
UP = Vector((0, 0, 1))
ENV = json.load(open(os.path.join(da.ROOT, "tornados", "envelope.json")))
def polar(a, r=1.0, z=0.0): return Vector((r * math.cos(a), r * math.sin(a), z))
def lerp(a, b, u): return a + (b - a) * u
def mix(a, b, u):
    f = lambda h: [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    return "".join("%02X" % round(lerp(x, y, u)) for x, y in zip(f(a), f(b)))
def table(pts):
    def fn(t):
        t = min(max(t, pts[0][0]), pts[-1][0])
        for (a, ra), (b, rb) in zip(pts, pts[1:]):
            if t <= b: return lerp(ra, rb, (t - a) / (b - a))
    return fn

def smooth(K, sub=2):  # Catmull-Rom com pontas repetidas
    K, P = [K[0], *K, K[-1]], []
    for k in range(1, len(K) - 2):
        p0, p1, p2, p3 = K[k - 1:k + 3]
        for m in range(sub):
            u = m / sub; P.append(.5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u ** 3))
    return P + [K[-1]]

class Gen:
    def __init__(self, fid, pal):
        self.fid, self.pal, self.rnd = fid, pal, random.Random(fid)
        self.H = ENV[fid]["height_config"]; self.E = ENV[fid]["width_over_height"] / 2
        self.raw, self.piv, self.base_parts = {}, {}, None
        self.surfs = []

    # ---- cor: papel + indice; v = +1 claro, 0 meio, -1 escuro
    def c(self, role, i=0, v=0):
        x = self.pal[role]; x = x if isinstance(x, str) else x[int(i) % len(x)]
        if v and x in self.pal.get("shade", {}): return self.pal["shade"][x][0 if v > 0 else 1]  # par claro/escuro proprio da cor
        return x if v == 0 else mix(x, self.pal["hi" if v > 0 else "lo"], self.pal.get("khi" if v > 0 else "klo", .5))
    def add(self, part, verts, faces, cols):
        p = self.raw.setdefault(part, ([], [], [])); n = len(p[0])
        p[0].extend(Vector(v) for v in verts); p[1].extend(tuple(i + n for i in f) for f in faces)
        p[2].extend(cols if isinstance(cols, list) else [cols] * len(faces))

    # ---- primitivas
    def loft(self, part, rings, col, cap=True):
        """aneis fechados; triangula pela diagonal curta (segue a torcao). col(j, s) -> hex"""
        V, idx, F, C = [], [], [], []
        for r in rings: idx.append(range(len(V), len(V) + len(r))); V += r
        for j, (a, b) in enumerate(zip(idx, idx[1:])):
            n = max(len(a), len(b))
            for s in range(n):
                q = (s + 1) % n
                if len(a) == 1: fs = [(a[0], b[q], b[s])]
                elif len(b) == 1: fs = [(a[s], a[q], b[0])]
                elif (V[a[s]] - V[b[q]]).length < (V[a[q]] - V[b[s]]).length: fs = [(a[s], a[q], b[q]), (a[s], b[q], b[s])]
                else: fs = [(a[s], a[q], b[s]), (a[q], b[q], b[s])]
                F += fs; C += [col(j, s)] * len(fs)
        if cap:
            for j, e in ((0, tuple(idx[0])[::-1]), (len(rings) - 2, tuple(idx[-1]))):
                if len(e) > 1: F.append(e); C.append(col(j, 0))
        self.add(part, V, F, C)
    def sweep(self, part, pts, nors, width, thick, cols, taper="leaf", power=.6):
        """lamina de secao losango ao longo de pts. cols = (cima-fora, baixo-fora, baixo-dentro, cima-dentro)"""
        n, rings = len(pts) - 1, []
        for i, p in enumerate(pts):
            u = i / n; k = math.sin(math.pi * u) ** power if taper == "leaf" else (1 - u) ** power
            if i == n or (i == 0 and taper == "leaf"): rings.append([p]); continue
            d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized()
            nor = nors[i] - d * nors[i].dot(d); nor.normalize(); sd = nor.cross(d)
            w, h = width * k, thick * (.4 + .6 * k)
            rings.append([p + sd * w, p + nor * h, p - sd * w, p - nor * h * .6])
        self.loft(part, rings, lambda j, s: cols[s])
    def tri(self, role, i=0, d=0):  # 4 tons de uma lamina
        a, b, z = self.c(role, i, 1), self.c(role, i), self.c(role, i, -1)
        return (a, b, z, z) if d == 0 else (b, z, z, z)
    def puff(self, part, p, size, role, i=0, sub=2, squash=.78, jit=.1, rng=None, tan=None, long=1.0):
        rng = rng or self.rnd; bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=size)
        ca, sa = (lambda x: (math.cos(x), math.sin(x)))(rng.uniform(0, TAU))
        if tan is not None: ct, st = math.cos(tan + math.pi / 2), math.sin(tan + math.pi / 2)  # nuvem alongada no sentido do vento
        for v in bm.verts:
            k = 1 + rng.uniform(-jit, jit); x, y, z = v.co * k
            x, y = x * ca - y * sa, x * sa + y * ca
            if tan is not None: x, y = x * long * ct - y * st, x * long * st + y * ct
            v.co = Vector((x, y, z * squash))
        bm.normal_update(); bm.verts.index_update()
        self.add(part, [v.co + p for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces],
                 [self.c(role, i, 1 if f.normal.z > .45 else -1 if f.normal.z < -.3 else 0) for f in bm.faces]); bm.free()
    def rock(self, part, p, size, role, i=0, squash=.8): self.puff(part, p, size, role, i, 1, squash, .3)
    def shard(self, part, p, d, length, width, role, i=0, back=.3, flat=.55):
        """lasca: bipiramide de 4 lados, ponta longa em d"""
        d = d.normalized(); s = d.cross(UP); s = s.normalized() if s.length > .1 else Vector((1, 0, 0)); q = d.cross(s)
        ring = [p + s * width, p + q * width * flat, p - s * width, p - q * width * flat]
        c = [self.c(role, i, v) for v in (1, 0, -1, 0)]
        self.loft(part, [[p - d * length * back], ring, [p + d * length * (1 - back)]], lambda j, k: c[(k + j) % 4])

    # ---- corpo do funil
    def body(self, prof, spine=None, tilt=0.0, ta=0.0, at=(0, 0), top=1.0):
        self.prof, self.spine = table(prof), spine or (lambda t: (0, 0)); self.tilt, self.ta, self.at, self.top = tilt, ta, at, top
    def pt(self, t, a, k=1.0, off=0.0):
        sx, sy = self.spine(min(max(t, 0), 1)); r = self.prof(t) * k + off
        return Vector((self.at[0] + sx + r * math.cos(a), self.at[1] + sy + r * math.sin(a),
                       t * self.top + self.tilt * r * math.cos(a - self.ta) * max(t, 0) ** 3))
    def nor(self, t, a):
        s = (self.prof(t + .04) - self.prof(t - .04)) / .08 / self.top; return (polar(a) - UP * s).normalized()
    def shell(self, part, lobes, cols, rows, twist, amp=.1, cav=((.97, .86), (.86, .62), (.7, .36), (.52, .14)), rim=0.0, saw=(1, .3, -1),
              t0=0.0, t1=1.0, role="shell", cavrole="cav", grad=True, pw=.8):
        """funil torcido: as colunas de vertices seguem o vento, cada fio (lobe) tem crista e vale; boca aberta com cavidade"""
        rows = max(rows, round(twist * 14)); N = lobes * cols; rings = [[self.pt(t0, 0, 0)]] if t0 == 0 else []
        ang = lambda s, t: s * TAU / N + twist * TAU * t ** pw
        pat = [saw[s % cols] for s in range(N)]
        for j in range(0 if t0 else 1, rows + 1):
            t = lerp(t0, t1, (j / rows) ** 1.15)
            ring = [self.pt(t, ang(s, t), 1 + amp * pat[s]) for s in range(N)]
            if j == rows:
                for s, p in enumerate(ring): p.z += rim * pat[s]
            rings.append(ring)
        no = len(rings) - 1
        for i, (t, k) in enumerate(cav):
            a1 = twist * TAU * (t1 ** pw + .12 * (i + 1))
            rings.append([self.pt(t, s * TAU / N + a1, k * (1 + amp * .6 * pat[s])) for s in range(N)])
        rings.append([self.pt(cav[-1][0] - .06, 0, 0)])
        def col(j, s):
            lb, v = s // cols, (1, 0, -1)[min(s % cols * 3 // cols, 2)]
            if j >= no: return self.c(cavrole, lb, (1 if s % cols == 0 else 0) if j == no else (0 if s % cols == 0 else -1))
            return self.c(role, lb, v)
        self.loft(part, rings, col, cap=t0 != 0)
        ridge = 1 + amp
        self.surfs.append(lambda t, a, off=.0, at=(self.prof, self.spine, self.at, self.top, self.tilt, self.ta): self._on(at, t, a, ridge, off))
    def _on(self, st, t, a, k, off):
        sv = (self.prof, self.spine, self.at, self.top, self.tilt, self.ta)
        self.prof, self.spine, self.at, self.top, self.tilt, self.ta = st
        p = self.pt(t, a, k, off); self.prof, self.spine, self.at, self.top, self.tilt, self.ta = sv; return p
    def ribbon(self, part, t0, t1, a0, turns, off, w, th, role="band", i=0, flare=(0, 0), power=.6, res=17, d=0, k=1.0):
        """fita achatada que deita na parede; flare = quanto as pontas se soltam do corpo"""
        n = max(5, round(abs(turns) * res)); P, N = [], []
        for j in range(n + 1):
            u = j / n; t, a = lerp(t0, t1, u), a0 + turns * TAU * u
            o = off + flare[0] * max(0, 1 - u * 2.5) ** 2 + flare[1] * max(0, (u - .6) * 2.5) ** 2
            P.append(self.pt(t, a, k, o)); N.append(self.nor(t, a))
        self.sweep(part, P, N, w, th, self.tri(role, i, d), power=power)
    def tongue(self, part, t, a, length, out, swirl, w, th, role, i=0, off=0.0, bend=1.6, n=4, taper="leaf", k=1.0, fall=0.0, power=.7):
        P, N = [], []
        for j in range(n + 1):
            u = j / n; b = a + swirl * u; q = self.pt(t, b, k, off + out * u ** bend); q.z += length * u - fall * u * u
            P.append(q); N.append(polar(b))
        self.sweep(part, P, N, w, th, self.tri(role, i), taper=taper, power=power)
    def swirl(self, part, n, r0, r1, turns, w, th, role, z=.012, at=(0, 0), a0=0.0, rise=.0):
        """redemoinho no chao: laminas quase planas em espiral"""
        for i in range(n):
            P, N = [], []
            for j in range(8):
                u = j / 7; a = a0 + i * TAU / n + turns * TAU * u; r = lerp(r1, r0, u)
                P.append(polar(a, r, z + rise * u * u) + Vector((*at, 0))); N.append((UP + polar(a, .5)).normalized())
            self.sweep(part, P, N, w, th, self.tri(role, i))
    def orbit(self, n, t0, t1, off, fn):
        for i in range(n):
            t = lerp(t0, t1, (i + .5) / n); a = i * 2.4 + self.rnd.uniform(-.3, .3); fn(self.pt(t, a, 1, off * self.rnd.uniform(.7, 1.05)), a, i)

    # ---- saida
    def finish(self, name):
        """fixa altura = 1 e raio = envelope usando so as pecas da forma-base (o enfeite da skin nao muda a escala)"""
        base = getattr(self, "ext", None) or [v for p in self.raw for v in self.raw[p][0]]
        z0, z1 = min(v.z for v in base), max(v.z for v in base); r = max(math.hypot(v.x, v.y) for v in base)
        # caixa parada = largura do modelo atual (o jogo escala e enquadra por ela), sem passar do raio de giro atual
        w = max(max(v[i] for v in base) - min(v[i] for v in base) for i in (0, 1))
        self.fitted = min(2 * self.E / w, ENV[self.fid]["radius_over_height"] / r); assert .8 <= self.fitted <= 1.25, f"{name}: fit {self.fitted:.3f}"
        S = lambda v: Vector((v.x * self.fitted * self.H, v.y * self.fitted * self.H, (v.z - z0) / (z1 - z0) * self.H))
        m = da.Model(name)
        for part, (V, F, C) in self.raw.items():
            m.part(part, S(Vector((*self.piv.get(part, (0, 0)), z0)))); m.add(part, [S(v) for v in V], F, C)
        for part, (V, F, C) in self.raw.items():
            over = max(math.hypot(v.x, v.y) for v in V) * self.fitted / ENV[self.fid]["radius_over_height"]; hi = (max(v.z for v in V) - z0) / (z1 - z0); lo = min(v.z for v in V) - z0
            if over > 1.001 or hi > 1.001 or lo < -.001: print(f"  FORA {name}.{part}: raio {over:.3f} altura {hi:.3f} chao {lo:.3f}")
        self.model = m.build(); return m

# ================= FORMAS =================
def breeze(g):  # coluna fina + tres laminas soltas e largas, muito ar
    g.body([(0, .035), (.1, .05), (.3, .075), (.55, .125), (.8, .195), (1, .265)], lambda t: (.06 * math.sin(3.4 * t), .03 * math.sin(4 * t)), .12, .4, top=.94)
    g.shell("Inner", 4, 3, 12, 1.0, .15, rim=.014, t1=.93)
    for i in range(3): g.ribbon("Outer", .07 + .06 * i, .97 + .015 * i, i * TAU / 3 + .3, 1.15, .045, .062, .016, "band", i, (0, .05), .5)
    for i in range(3): g.ribbon("Wind", (.24, .5, .74)[i], (.5, .8, 1.02)[i], i * 2.3 + 1, .62, .09, .024, .01, "wind", i, (.05, .06), .7)
    g.swirl("Base", 3, .04, .19, .5, .03, .011, "base", rise=.04)
    g.orbit(4, .3, .9, .12, lambda p, a, i: g.shard("Debris", p, polar(a + 1.6) + UP * .3, .06, .014, "debris", i))

def dust_devil(g):  # serpentina estreita e cheia, saia de poeira, coroa que se desfaz
    g.body([(0, .055), (.06, .075), (.2, .08), (.38, .105), (.52, .1), (.68, .135), (.84, .185), (1, .215)],
           lambda t: (.045 * math.sin(5.6 * t) * min(1, 3 * t), .03 * math.sin(4.2 * t + .4) * min(1, 3 * t)), .08, 2, top=.93)
    g.shell("Inner", 4, 3, 13, 1.7, .13, rim=.012)
    for i in range(2): g.ribbon("Outer", .06, .96, i * math.pi + .5, 1.9, .018, .036, .013, "band", i, (.02, .02), .5)
    for i in range(3): g.ribbon("Wind", (.16, .42, .74)[i], (.36, .62, .95)[i], i * 2 + .7, .6, .06, .012, .007, "wind", i, (.03, .06), .8)
    for i in range(9):
        a = i * TAU / 9 + g.rnd.uniform(-.2, .2); g.puff("Crown", g.pt(.96 + .035 * (i % 2), a, .98, .01 * (i % 2)), (.044, .036, .04)[i % 3], "crown", i, 2 if i % 3 == 0 else 1, .62, .14, tan=a, long=2.1)
    for i in range(7):
        a = i * TAU / 7; g.puff("Base", polar(a, .12 + .035 * (i % 2), .026), (.05, .04)[i % 2], "base", i, 2 if i % 2 == 0 else 1, .7, .14, tan=a, long=1.7)
    g.swirl("Base", 3, .1, .25, .35, .022, .01, "base", a0=.5)
    g.orbit(12, .08, 1.0, .09, lambda p, a, i: g.rock("Debris", p, (.016, .011, .009)[i % 3], "debris", i))

def tornado(g):  # cone classico reto, boca larga, colar de nuvem baixo
    g.body([(0, .018), (.08, .04), (.22, .065), (.4, .105), (.56, .155), (.7, .21), (.82, .265), (.92, .305), (1, .325)], lambda t: (.018 * math.sin(3 * t), 0), .06, 1, top=.96)
    g.shell("Inner", 5, 3, 12, 1.1, .09, rim=.012)
    for i in range(3): g.ribbon("Outer", (.08, .3, .55)[i], (.62, .85, 1.0)[i], i * 2.2, 1.35, .02, (.03, .036, .04)[i], .013, "band", i, (.01, .02), .5)
    for i in range(9):
        a = i * TAU / 9; g.puff("Crown", g.pt(.95, a, .96) - UP * .012 * (i % 2), .056 + .01 * (i % 2), "crown", i, 2 if i % 2 == 0 else 1, .6, .12, tan=a + .06, long=2.4)
    for i in range(4): g.ribbon("Wind", (.2, .42, .62, .86)[i], (.36, .6, .8, 1.0)[i], i * 1.7 + 2, .55, .05, .011, .007, "wind", i, (.03, .03), .8)
    g.swirl("Base", 4, .05, .2, .4, .018, .009, "base", rise=.03)
    for i in range(5): g.rock("Base", polar(i * 1.26, .1 + .03 * (i % 2), .016), .024, "base", i)
    g.orbit(7, .1, .7, .07, lambda p, a, i: g.rock("Debris", p, .013 + .005 * (i % 2), "debris", i))

def supertornado(g):  # tronco pesado: pe largo, degrau de nuvem-parede, coroa carregada
    g.body([(0, .15), (.08, .17), (.2, .165), (.36, .19), (.5, .23), (.62, .29), (.72, .35), (.86, .385), (1, .37)], lambda t: (.015 * math.sin(4 * t), .012 * math.sin(3 * t)), .03, 2, top=.92)
    g.shell("Inner", 4, 4, 10, .7, .1, ((.98, .8), (.86, .62), (.66, .42), (.44, .18)), .01, (1, .7, .1, -1))
    for i in range(3): g.ribbon("Outer", (.04, .14, .3)[i], (.6, .72, .88)[i], i * 2.1 + .5, 1.05, .018, .042, .015, "band", i, (.02, .02), .4)
    for i in range(8):  # coroa facetada: bancos de nuvem quebrados, altos e baixos, com recorte ate a parede entre eles
        a0 = i * TAU / 8 + g.rnd.uniform(-.06, .06); h = (.17, .075, .135, .06)[i % 4]; w = (.95, .7, .86, .64)[i % 4]; rings = []; J = lambda d: g.rnd.uniform(1 - d, 1 + d)
        for j in range(5):
            u = j / 4; a = a0 + u * w; k = (.5, .92, 1.1, .95, .5)[j]; b = g.pt((.86, .9)[i % 2] + .05 * u, a, .97, .012); o = polar(a)
            rings.append([b + o * x * k * J(.22) + UP * z * h * k * J(.16) for x, z in ((-.05, -.8), (.06, -.75), (.105, -.05), (.075, .6), (.0, 1.0), (-.07, .5))])
        g.loft("Crown", rings, lambda j, s, i=i: g.c("crown", i, (-1, -1, 0, 1, 1, 0)[s] if j % 2 else (-1, 0, 1, 0, 1, -1)[s]))
    for i in range(3): g.ribbon("Wind", (.3, .55, .8)[i], (.45, .72, .95)[i], i * 2.4 + 1, .5, .075, .012, .008, "wind", i, (.03, .03), .8)
    for i in range(3):  # faisca curta presa entre as fitas
        a, t = i * 2.2 + .8, .3 + .16 * i; q = [g.pt(t + dt, a + da_, 1.1, .02) for dt, da_ in ((.1, 0), (.05, .12), (.06, .02), (-.04, .14))]
        g.sweep("Sparks", q, [polar(a)] * 4, .013, .008, (g.c("spark"),) * 4, taper="tusk", power=.5)
    for i in range(9): g.puff("Base", polar(i * TAU / 9, .2 + .03 * (i % 2), .035), .055, "base", i, 1, .75, .16, tan=i * TAU / 9, long=1.6)
    g.swirl("Base", 3, .16, .34, .3, .028, .012, "base", a0=.3)
    g.orbit(6, .12, .6, .1, lambda p, a, i: g.rock("Debris", p, .02, "debris", i))

def hurricane(g):  # supercelula: coluna robusta que abre na coroa, coroa em dois niveis com cupula e olho
    g.body([(0, .17), (.08, .16), (.2, .15), (.32, .17), (.42, .225), (.52, .32), (.6, .42)], lambda t: (.015 * math.sin(6 * t), 0))
    g.shell("Inner", 5, 3, 9, .8, .11, ((.58, .8), (.5, .5), (.4, .2)), 0, t1=.58)
    for i in range(3): g.ribbon("Outer", .05 + .03 * i, .55, i * TAU / 3, .95, .02, .042, .015, "band", i, (.01, .03), .5)
    L, C = 6, 4; N = L * C
    rings = [(.3, .47, 0, 0), (.46, .5, .05, .03), (.585, .57, .1, .1), (.625, .645, .15, .13), (.56, .7, .2, .12), (.47, .735, .25, .1), (.475, .8, .3, .12), (.41, .88, .38, .11), (.3, .94, .5, .08),
             (.2, .955, .62, .04), (.13, .9, .74, .02), (.09, .78, .86, 0), (.06, .66, .95, 0)]
    pat = (1, .55, 0, -.9)
    R = [[polar(s * TAU / N - tw * TAU, r * (1 + am * pat[s % C]), z + (.03 * pat[s % C] if 3 <= j <= 8 else 0)) for s in range(N)] for j, (r, z, tw, am) in enumerate(rings)]
    R.append([Vector((0, 0, .6))])
    def col(j, s):
        lb, v = s // C, (1, 1, 0, -1)[s % C]
        if j < 2: return g.c("under", lb, 0 if v > 0 else -1)
        if j >= 9: return g.c("eye", lb, (1, 0, -1, -1)[min(j - 9, 3)])
        return g.c("crown", lb, -1 if j == 5 else v)
    g.loft("Crown", R, col)
    for lb in range(L):  # massas de nuvem: saia de baixo, ombro e cupula
        for m, (r, z, tw, sz) in enumerate(((.565, .635, .13, .125), (.52, .7, .225, .1), (.42, .845, .325, .105), (.32, .925, .44, .075))):
            a = (lb * C + .5) * TAU / N - tw * TAU; g.puff("Crown", polar(a, r, z), sz * (1, .86)[lb % 2], "crown", lb, 2 if m in (0, 2) and lb % 2 == 0 else 1, .68, .1, tan=a - .3, long=1.45)
    for i in range(4):
        P, NN = [], []
        for j in range(8):
            u = j / 7; a = i * TAU / 4 + .5 - 1.2 * u; P.append(polar(a, lerp(.68, .56, u), lerp(.6, .76, u))); NN.append((polar(a) + UP).normalized())
        g.sweep("Wind", P, NN, .02, .01, g.tri("wind", i), power=.8)
    for i in range(10):  # chuva curta sob a coroa
        a, r = i * 2.4, .36 + .18 * ((i * 7) % 10) / 10; z = .42 + .04 * (i % 3)
        g.shard("Debris", polar(a, r, z), Vector((0, 0, -1)) + polar(a + 1.6, .12), .12, .01, "debris", i)
    for i in range(7): g.puff("Base", polar(i * TAU / 7, .21, .035), .065, "base", i, 1, .7, .15, tan=i * TAU / 7, long=1.6)
    g.swirl("Base", 4, .17, .38, .35, .032, .012, "base")
    g.surfs = [lambda t, a, off=0: polar(a, lerp(.55, .24, t), lerp(.8, .985, max(t, 0) ** .6) + off * .5), lambda t, a, off=0: g.pt(.05 + .38 * t, a, 1.14, off)]

def typhoon(g):  # coluna inclinada em S com crista de onda rolando sobre a boca
    g.body([(0, .035), (.08, .06), (.24, .1), (.42, .16), (.6, .24), (.78, .33), (.9, .385), (1, .41)], lambda t: (.13 * math.sin(3.4 * t) * t ** .5 - .03 * t, .03 * math.sin(4 * t)), .1, 0, top=.76)
    g.shell("Inner", 5, 3, 11, .95, .1, rim=.01)
    for i in range(4): g.ribbon("Outer", (.04, .16, .34, .5)[i], (.5, .7, .86, .97)[i], i * 1.8, 1.0, .022, (.034, .04, .046, .05)[i], .014, "band", i, (.01, .05), .5)
    sec = [(0, -.1), (.42, .3), (.44, .75), (.12, 1.1), (-.35, 1.12), (-.72, .72), (-.4, .82), (-.06, .74), (.02, .4), (-.2, -.05)]
    cc = [("crown", -1), ("crown", 0), ("band", 1), ("foam", 0), ("foam", 0), ("foam", 0), ("crown", 0), ("cav", 0), ("cav", 0), ("cav", 0)]
    for q0, (a0, span, K, M) in enumerate(((-1.5, 2.9, .37, 12), (1.35, 2.3, .2, 9), (3.35, 1.9, .13, 8))):  # tres cristas afiladas: grande, media, pequena
        rings = []
        for j in range(M + 1):
            u = j / M; a = a0 + span * u; k = K * (math.sin(math.pi * u ** 1.6) ** 1.15 if 0 < u < 1 else 0); f = 1 + .22 * math.sin(j * 2.1 + q0); b = g.pt(.96, a, .99) + polar(a, .03 * u)
            th = lerp(.55, -.35, u); ct, st = math.cos(th), math.sin(th)  # a crista nasce deitada para fora e se enrola para dentro
            lump = [1 + .12 * math.sin(j * 1.9 + q * 2.4) for q in range(10)]
            rings.append([b] if k == 0 else [b + polar(a) * ((x * .8 * ct + y * st) * k * lump[q]) + UP * ((y * ct - x * .8 * st) * k * lump[q] * (f if q in (4, 5) else 1)) for q, (x, y) in enumerate(sec)])
            if k > .35 * K:  # labio de espuma: flocos pequenos e garras que pingam para dentro da boca
                L = rings[-1]; lip = (L[4] + L[5]) / 2; g.puff("Sparks", L[4] + UP * .012, .02 + .075 * k, "foam", j, 1, .8, .2, tan=a, long=1.7)
                g.shard("Sparks", L[5], polar(a, -.8) - UP * (.7 + .5 * (j % 2)), .05 + .17 * k, .012 + .035 * k, "foam", j, .3, .8)
        for e, off in ((3, .0), (2, .4)):  # riscos de espuma no dorso
            P = [r[e] for r in rings[1:-1]]
            if len(P) > 4 and K > .12: g.sweep("Sparks", P, [polar(a0 + span * (j + 1) / M) + UP * .3 for j in range(len(P))], .035 * K / .37 + .006, .012, g.tri("foam", e), power=.8)
        g.loft("Crown", rings, lambda j, s: g.c(cc[s][0], 0, cc[s][1]))
    for i in range(4): g.ribbon("Wind", (.22, .45, .66, .84)[i], (.4, .62, .84, .98)[i], i * 1.9 + 1, .5, .07, .012, .008, "foam", i, (.03, .05), .8)
    g.swirl("Base", 4, .06, .27, .45, .034, .014, "base", rise=.02)
    for i in range(8): g.shard("Base", polar(i * TAU / 8, .13, .03), polar(i * TAU / 8 + .6, .7) + UP, .1 if i % 2 else .07, .02, "foam", i)
    g.orbit(8, .15, .9, .1, lambda p, a, i: g.shard("Debris", p, polar(a + 1.6, .5) + UP, .05, .013, "debris", i, .35, 1))

def flame(g, part, P, a, w, i, th=1.0, twist=1.9):  # lingua cheia: gota embaixo, ponta fina, secao em losango que torce ao subir
    n, rings = len(P) - 1, []
    for j, p in enumerate(P):
        if j == n: rings.append([p]); continue
        u = j / n; d = (P[j + 1] - P[max(j - 1, 0)]).normalized(); o = polar(a[j]); o = (o - d * o.dot(d)).normalized(); s = o.cross(d); k = w * table(((0, .45), (.25, 1), (.5, .86), (.75, .5), (1, .14)))(u)
        c, q = math.cos(twist * u), math.sin(twist * u); s, o = s * c + o * q, o * c - s * q
        rings.append([p + s * k, p + o * k * th * .8, p - s * k * .8, p - o * k * th * .6])
    g.loft(part, rings, lambda j, s: g.c("flame", i if j * 2 < n else i + 1, (1, 1, 0, -1)[s] if j * 2 < n else (0, 1, -1, -1)[s]))

def firenado(g):  # esguio, muito torcido, linguas de fogo com volume que sobem pela coluna
    g.body([(0, .035), (.07, .065), (.2, .085), (.38, .12), (.54, .155), (.7, .205), (.86, .27), (1, .31)], lambda t: (.05 * math.sin(4.6 * t), .035 * math.sin(3.7 * t)), .1, 1, top=.68)
    g.shell("Inner", 5, 3, 12, 1.5, .16, ((.93, .8), (.8, .55), (.6, .3), (.45, .1)), .02)
    for i in range(2): g.ribbon("Outer", .04 + .1 * i, .8 + .08 * i, i * TAU / 2, 1.4, .02, .036, .014, "band", i, (.01, .05), .8)
    def tongue(part, t, a, length, sw, out, w, i, n=5):
        A = [a + sw * (j / n) for j in range(n + 1)]; P = []
        for j, b in enumerate(A): u = j / n; q = g.pt(t, b, 1, -.01 + out * math.sin(u * 3.0) * (1.25 - .5 * u) + .55 * out * u ** 3); q.z = q.z + length * u ** 1.25; P.append(q)
        flame(g, part, P, A, w, i)
    for i in range(7): t = .1 + .68 * i / 7; tongue("Outer", t, i * 2.4, .3 + .05 * (i % 3), 1.25, .06 + .06 * t, .045 + .035 * t, i, 6)
    for i in range(7): b = i % 3; tongue("Crown", .86, i * TAU / 7, (.54, .33, .43)[b], (1.15, .9, 1.05)[b], (.13, .19, .16)[b], (.098, .08, .088)[b], i, 8)
    for i in range(3): g.ribbon("Wind", (.35, .6, .85)[i], (.6, .85, 1.12)[i], i * 2.1 + .5, .7, .15, .022, .011, "smoke", i, (.05, .13), .8)
    g.swirl("Base", 4, .06, .24, .35, .032, .013, "base", rise=.02)
    for i in range(6): tongue("Base", .03, i * TAU / 6, .16 if i % 2 else .11, .8, .07, .034, i, 4)
    g.orbit(10, .1, 1.15, .13, lambda p, a, i: g.shard("Sparks", p, polar(a + 1.4, .6) + UP, .04, .013, "spark", i, .4, 1))

def void_storm(g):  # poco gravitacional: coluna alta e escura, foices finas soltas que caem em espiral para dentro
    g.body([(0, .13), (.06, .14), (.18, .095), (.34, .105), (.52, .155), (.7, .235), (.86, .335), (.95, .41), (1, .43)], lambda t: (.02 * math.sin(3 * t), .015 * math.sin(4 * t)), top=.93)
    g.shell("Inner", 5, 3, 13, 1.15, .13, ((.97, .8), (.86, .55), (.64, .3), (.36, .08)), .012)
    for i in range(9):  # foices: comecam longe, no alto, e mergulham na coluna afinando
        a0 = i * TAU / 9; hi, lo, r0, sp = ((.97, .62, .61, 2.3), (.8, .44, .52, 2.5), (.9, .5, .57, 2.0))[i % 3]; P, N = [], []
        for j in range(10):
            u = j / 9; z = lerp(hi, lo, u ** 1.3); a = a0 + sp * u; r = lerp(r0, g.prof(z / g.top) + .012, u ** .8); P.append(polar(a, r, z)); N.append((polar(a) + UP * .55).normalized())
        g.sweep("Outer", P, N, (.027, .019, .023)[i % 3], .008, g.tri("band", i), taper="leaf", power=(.8, 1.1, .9)[i % 3])
    for i in range(6):  # mesma queda vista de cima: laminas da borda para o fundo
        P, N = [], []
        for j in range(8): u = j / 7; a = i * TAU / 6 + .4 + u * 2.4; P.append(polar(a, lerp(.46, .09, u ** .85), lerp(.975, .58, u ** 1.3) + .01)); N.append((UP - polar(a, .5)).normalized())
        g.sweep("Crown", P, N, .018 if i % 2 else .025, .008, g.tri("band", i + 1), power=.9)
    for i in range(3): g.ribbon("Sparks", .06 + .05 * i, .9, i * TAU / 3 + .5, 1.3, .02, .016, .009, "spark", i, (.01, .02), .5)
    g.swirl("Wind", 3, .16, .34, .5, .02, .009, "wind", z=.2, rise=.1)
    g.swirl("Base", 5, .1, .34, .5, .032, .012, "base", rise=.03)
    g.orbit(9, .15, .95, .17, lambda p, a, i: g.shard("Debris", p, polar(a + 1.6, .4) + UP, .1 if i % 3 == 0 else .06, .027 if i % 3 == 0 else .017, "debris", i, .45, .9))

def ash(g):  # pluma vulcanica: cachos pulverizados com vaos, topo desigual que se desfaz para um lado
    g.body([(0, .13), (.08, .13), (.25, .125), (.45, .16), (.62, .22), (.8, .3), (1, .37)], lambda t: (.05 * math.sin(4 * t), .03 * math.sin(5 * t)), .1, .6, top=.8)
    g.shell("Inner", 4, 3, 10, .9, .14, rim=.02)
    def wisp(part, role, t, a0, span, rise, sz, i, out=.0, curl=0):  # farrapo de cinza: largura irregular, cauda rasgada em lascas e ponta que enrola em voluta facetada
        r = g.rnd; P = [g.pt(t + rise * j / 7, a0 + span * j / 7, 1, sz * .2 + out * (j / 7) ** 2) + UP * r.uniform(-.2, .2) * sz for j in range(8)]
        W = [table(((0, .12), (.3, .8), (.55, 1.1), (1, .66)))(j / 7) * (1, .72, 1.2)[j % 3] * r.uniform(.85, 1.15) for j in range(8)]
        if curl:
            d = (P[-1] - P[-2]).normalized(); n = d.cross(UP).normalized(); C = P[-1] + n * curl
            for q in range(1, 6): k = 1 - .15 * q; P.append(C + (d * math.sin(q * .95) - n * math.cos(q * .95)) * curl * k + UP * curl * .1 * q); W.append((.62, .52, .4, .24, 0)[q - 1])
        else: P.append(g.pt(t + rise * 1.2, a0 + span * 1.25, 1, sz * .3 + out * 1.6)); W.append(0)
        R = []; n1 = len(P) - 1
        for j, p in enumerate(P):
            if W[j] == 0: R.append([p]); continue
            d = (P[min(j + 1, n1)] - P[max(j - 1, 0)]).normalized(); n = d.cross(UP).normalized(); b = n.cross(d); w = sz * W[j]
            R.append([p + b * w, p + n * w * .42 + b * w * .25, p + n * w * .3 - b * w * .5, p - b * w * .95, p - n * w * .25])
        g.loft(part, R, lambda j, q: g.c(role, i + (j // 3) % 2, (1, 0, -1, -1, 1)[q]))
        d = (P[1] - P[0]).normalized()
        for v, L in ((.55, 2.0), (-.5, 1.3)): g.shard(part, P[0] + UP * v * sz * .5, -d + UP * v * .5, sz * L, sz * .26, role, i, .3, .5)
    for i in range(7): wisp("Outer", "band", .1 + .105 * i, i * 2.4, 1.15, .1, .062 + .009 * i, i, .05, .036 if i % 2 else 0)
    for i in range(8):  # coroa rasgada: farrapos altos e densos de um lado, ralos do outro, com vaos entre eles
        a = i * TAU / 8 + .2; u = .5 + .5 * math.cos(a - .2); b = i % 2; wisp("Crown", "crown", (.93, .8)[b], a, (.85, 1.0)[b], (.1, .12)[b] + .12 * u, (.135, .1)[b] * (.7 + .45 * u), i, .02 + .05 * b, (.052, 0)[b])
    for i in range(4): g.ribbon("Wind", (.16, .38, .58, .76)[i], (.38, .6, .78, .96)[i], i * 1.7 + .6, .75, .1, .022, .01, "wind", i, (.03, .08), .8)
    for i in range(7): a = i * TAU / 7; g.puff("Base", polar(a, .17 + .03 * (i % 2), .035), .06, "base", i, 1, .65, .06, tan=a, long=1.8)
    g.swirl("Base", 3, .16, .36, .35, .03, .011, "base", a0=.4)
    g.orbit(9, .2, 1.0, .1, lambda p, a, i: g.shard("Debris", p, polar(a + 1.6) + UP * .4, .05, .012, "debris", i))

def maelstrom(g):  # sorvedouro: tromba que abre em sino, pe em poca, borda de redemoinho rasgada para fora
    g.body([(0, .3), (.03, .22), (.09, .15), (.2, .115), (.36, .125), (.5, .155), (.64, .205), (.77, .28), (.88, .37), (.96, .455), (1, .5)], top=.95)
    g.shell("Inner", 6, 3, 15, .95, .09, ((.985, .84), (.88, .64), (.72, .44), (.52, .25), (.28, .1)), .015)
    for i in range(6):  # correntes caindo para o centro
        P, N = [], []
        for j in range(8): u = j / 7; a = i * TAU / 6 + u * 2.6; P.append(polar(a, lerp(.48, .1, u ** .8), lerp(.965, .56, u ** 1.35) + .012)); N.append((UP - polar(a, .5)).normalized())
        g.sweep("Crown", P, N, .036, .012, g.tri("flow", i), power=.6)
    for i in range(9):  # borda rasgada: laminas deitadas que saem pela tangente, tamanhos desiguais
        a = i * TAU / 9; b = i % 3; L, w = (1.05, .7, .85)[b], (.075, .05, .062)[b]; P, N = [], []
        for j in range(6): u = j / 5; c = a + L * u; P.append(polar(c, lerp(.46, (.62, .56, .59)[b], u ** 1.2), .955 + (.03, -.035, .045)[b] * u)); N.append((UP + polar(c, .35)).normalized())
        g.sweep("Outer", P, N, w, .016, g.tri("foam" if b == 0 else "band", i), power=.55)
    for i in range(3): g.ribbon("Outer", (.08, .24, .5)[i], (.55, .74, .95)[i], i * 2.1, 1.05, .02, .044, .015, "band", i, (.03, .02), .5)
    for i in range(3): g.ribbon("Wind", (.2, .42, .66)[i], (.4, .62, .86)[i], i * 2 + 1.2, .6, .07, .018, .009, "foam", i, (.03, .01), .8)
    g.swirl("Base", 5, .16, .44, .42, .05, .015, "base", rise=.02)
    for i in range(5): g.puff("Base", polar(i * TAU / 5 + .5, .25, .025), .04, "foam", i, 1, .6, .15)
    g.orbit(6, .15, .6, .1, lambda p, a, i: g.shard("Debris", p, polar(a + 1.6) - UP * .3, .06, .017, "debris", i, .35, 1))

def coral(g, part, p, d, size, i):  # galho grosso que se bifurca: tronco + quatro dedos rombudos
    d = d.normalized(); s = d.cross(UP); s = s.normalized() if s.length > .1 else Vector((1, 0, 0)); e = d.cross(s)
    m = p + d * size * .42
    for A, q, l, w in ((p, d, 1.0, .13), (m, d + s * 1.1, .58, .1), (m - d * size * .1, d - s * 1.15, .5, .1), (m + d * size * .15, d * .8 + e * .9, .42, .085)):
        q = q.normalized(); x = q.cross(e if abs(q.dot(e)) < .7 else s).normalized(); y = q.cross(x); B = A + q * size * l; R = []
        for c, k in ((A, .9), (A.lerp(B, .8), 1.05), (B, .6)): R.append([c + (x * math.cos(k4 * TAU / 4) + y * math.sin(k4 * TAU / 4)) * w * size * k for k4 in range(4)])
        g.loft(part, R, lambda j, k4: g.c("coral", i, (1, 0, -1, 0)[k4]))

def reefbreaker(g):  # coluna quase cilindrica, estavel, com recife cravado e coroa recortada
    g.body([(0, .14), (.07, .15), (.18, .125), (.34, .165), (.5, .2), (.66, .25), (.82, .32), (1, .4)], lambda t: (.012 * math.sin(4 * t), 0), top=.86)
    g.shell("Inner", 5, 3, 11, .8, .1, rim=.0)
    for i in range(4): g.ribbon("Outer", (.05, .18, .4, .56)[i], (.5, .66, .86, .98)[i], i * 1.75, .95, .02, (.036, .04, .044, .048)[i], .014, "band", i, (.02, .03), .45)
    for i in range(7):  # cristas curtas que apontam para fora no sentido do giro
        a = i * TAU / 7; g.tongue("Crown", .95, a, .17 + .05 * (i % 2), .11, .8, .062, .02, "crown", i, 0, 1.3, 4, fall=.03)
        g.puff("Crown", g.pt(1.0, a + .55, 1, .035) + UP * .02, .038, "foam", i, 1, .7, .15)
    for i in range(6):  # recife: pedra calcaria + coral grande, sai da silhueta
        t, a = .17 + .125 * i, i * 2.45 + .5; q = g.pt(t, a, 1.0, .03); g.puff("Debris", q, .078 + .012 * (i % 2), "rock", i, 1, .75, .22, tan=a, long=1.4)
        coral(g, "Sparks", q + polar(a, .025), polar(a, .85) + UP * .7 + polar(a + 1.57, .3), (.22, .18, .2)[i % 3], i)
    for i in range(3): g.ribbon("Wind", (.25, .5, .75)[i], (.42, .68, .93)[i], i * 2.2 + 1, .5, .09, .012, .008, "foam", i, (.03, .04), .8)
    g.swirl("Base", 4, .15, .37, .38, .038, .014, "base", rise=.02)
    for i in range(5): g.puff("Base", polar(i * TAU / 5, .21, .03), .05, "rock" if i % 2 else "foam", i, 1, .7, .2)
    for i in range(3): coral(g, "Base", polar(i * TAU / 3 + .3, .2, .05), polar(i * TAU / 3 + .3, .7) + UP, .17, i)

def twin(g):  # dois funis completos, eixos e pivos proprios, inclinados em oposicao
    for n, (x, y, top, s, hand, suf) in enumerate(((-.375, .06, .98, 1.0, 1, ""), (.385, -.06, .9, .95, 1, "B"))):
        side = -1 if n == 0 else 1
        g.body([(0, .06), (.08, .085 * s), (.25, .125 * s), (.45, .19 * s), (.65, .27 * s), (.82, .325 * s), (1, .355 * s)],
               lambda t, side=side: (side * (.05 * math.sin(3.2 * t) - .035 * t), side * .02 * math.sin(4 * t)), .06, math.pi if n else 0, (x, y), top)
        for p in ("Outer", "Inner"): g.piv[p + suf] = (x, y)
        g.shell("Inner" + suf, 4, 3, 10, 1.05, .1, rim=.01, role="shell" + suf)
        for i in range(3): g.ribbon("Outer" + suf, (.06, .28, .52)[i], (.55, .8, .99)[i], i * 2.1 + n, 1.05, .018, (.036, .042, .046)[i] * s, .014, "band" + suf, i, (.01, .02), .5)
        g.swirl("Base", 3, .08, .24 * s, .4, .03, .012, "base", at=(x, y), a0=n)
        for i in range(4): g.rock("Base", Vector((x, y, .015)) + polar(i * 1.6 + n, .09), .022, "base", i)
    for i in range(3):  # ponte: tres fitas finas de vento que se trancam entre os funis
        P = []
        for j in range(15):
            u = j / 14; x = lerp(-.46, .47, u); q = math.sin(math.pi * u); f = TAU * (.85 * u + i / 3)
            P.append(Vector((x, -.17 * math.cos(math.pi * u) * (1 if i < 2 else -1) + .045 * q * math.cos(f), .5 + .1 * u - .1 * q + .05 * q * math.sin(f) - .05 * i)))
        g.sweep("Wind", P, [Vector((0, -.8, .6)).normalized()] * 15, (.026, .02, .016)[i], .008, g.tri("wind", 0), power=.8)
    for i in range(4):  # rastros por fora da dupla
        a = (2.4, 3.3, -.7, .2)[i]; P = [Vector(((.76 if i > 1 else .74) * math.cos(a + .9 * u), .5 * math.sin(a + .9 * u), .45 + .1 * i + .12 * u)) for u in (0, .2, .4, .6, .8, 1)]
        g.sweep("Wind", P, [polar(a)] * 6, .022, .01, g.tri("wind", i), power=.8)
    for i in range(8): g.rock("Debris", Vector((.62 * math.cos(i * 2.4), .36 * math.sin(i * 2.4), .1 + .09 * i)), .013 + .004 * (i % 2), "debris", i)

def obsidian(g):  # facetas duras, presas cravadas no sentido do giro e coroa de dentes
    g.body([(0, .1), (.08, .13), (.22, .13), (.4, .18), (.56, .24), (.72, .3), (.88, .37), (1, .4)], top=.8)
    g.shell("Inner", 5, 2, 8, .55, .1, ((.95, .74), (.8, .52), (.6, .3), (.42, .1)), .0, (1, -1))
    for i in range(4): g.ribbon("Outer", (.06, .2, .4, .6)[i], (.42, .6, .82, .98)[i], i * 1.7, .8, .024, .034, .02, "band", i, (.02, .03), .35, res=8)
    for i in range(9):  # coroa: presas curvas, tamanhos alternados
        a = i * TAU / 9; b = i % 3
        g.tongue("Crown", .93, a, (.32, .2, .13)[b], (.12, .17, .13)[b], (.45, .6, .5)[b], (.07, .06, .045)[b], .036, "fang", i, -.02, 1.5, 3, "tusk", power=.8)
    for i in range(20):  # presas cravadas no corpo
        t = .08 + .8 * i / 20; a = i * 2.4 + .3
        g.shard("Debris", g.pt(t, a, 1.02, .03), polar(a, .75) + UP * .75 + polar(a + 1.57, .8), .17 + .08 * (i % 3) * t, .038 + .016 * t, "fang", i, .3, .6)
    for i in range(3): g.ribbon("Sparks", (.1, .3, .55)[i], (.45, .7, .95)[i], i * 2.1 + .9, .8, .014, .02, .012, "spark", i, (0, 0), .4, res=9)
    for i in range(4): g.ribbon("Wind", (.2, .4, .6, .8)[i], (.36, .56, .76, .95)[i], i * 1.8 + 1, .5, .14, .02, .01, "wind", i, (.03, .05), .8, res=10)
    for i in range(8): a = i * TAU / 8; g.shard("Base", polar(a, .19 + .03 * (i % 2), .035), polar(a, .8) + UP * (1.1 if i % 2 else .6) + polar(a + 1.57, .3), .15 if i % 2 else .1, .032, "fang", i, .25, .7)
    g.swirl("Base", 3, .14, .34, .35, .024, .011, "base")

def magma(g):  # monumental: pe macico, nucleo incandescente, placas de rocha soltas, cratera
    g.body([(0, .21), (.06, .19), (.16, .175), (.32, .195), (.48, .24), (.64, .3), (.8, .365), (.92, .43), (1, .46)], lambda t: (.03 * math.sin(4 * t), .02 * math.sin(3 * t)), .1, 2.2, top=.8)
    g.shell("Inner", 7, 3, 10, .7, .06, ((.95, .84), (.84, .66), (.68, .44), (.5, .18)), .0)
    rows = [(.02, .14), (.16, .3), (.32, .46), (.48, .62), (.64, .78), (.8, .93)]
    for j, (t0, t1) in enumerate(rows):  # placas: quadros curvos com espessura, torcidos com o giro
        n = (5, 5, 6, 6, 7, 7)[j]
        for i in range(n):
            if (i * 3 + j * 5) % 11 == 0: continue
            w = TAU / n * g.rnd.uniform(.74, .86); a0 = i * TAU / n + j * .55 + g.rnd.uniform(-.06, .06); sh = .3; th = g.rnd.uniform(.028, .055)
            d0, d1, d2, d3 = (g.rnd.uniform(-.014, .014) for _ in range(4))
            pts = [(t0 + d0, a0), (t0 + d1 - .012, a0 + w * .5), (t0 + d2, a0 + w), (t1 + d3, a0 + w + sh), (t1 + d0 + .012, a0 + w * .5 + sh), (t1 + d1, a0 + sh)]
            lo = [g.pt(t, a, 1.0, -.01) for t, a in pts]; hi = [g.pt(lerp(t, (t0 + t1) / 2, .16), lerp(a, a0 + w / 2 + sh / 2, .14), 1.0, th) for t, a in pts]
            mid = sum(hi, Vector()) / 6 + polar(a0 + w / 2 + sh / 2, .012); V = lo + hi + [mid]
            F = [(k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k) for k in range(6)] + [(6 + k, 6 + (k + 1) % 6, 12) for k in range(6)]
            g.add("Outer", V, F, [g.c("rock", i, -1)] * 2 + [g.c("rock", i, -1)] + [g.c("rock", i, 0)] * 3 + [g.c("rock", i + j, v) for v in (-1, 0, 0, 1, 1, 0)])
    for i in range(8):  # cratera quebrada: parede alta de um lado, rasgo por onde a lava desce do outro
        a = i * TAU / 8 + .15; u = .5 + .5 * math.cos(a - 2.2)
        if i in (6, 7): continue
        q = g.pt(.93, a, 1.0, -.01); T_ = polar(a + 1.57); h = .07 + .25 * u * (1, .72)[i % 2]; w = (.19, .15, .17)[i % 3]; th = .062
        o = polar(a, .22) + UP + T_ * (.5, .25, .6)[i % 3]
        lo = [q + T_ * w * x + polar(a) * th * y - UP * .06 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; md = [v + o * h * .55 + polar(a) * .015 for v in lo]
        hi = [q + o * h + T_ * w * (.3, .5, .38)[i % 3] * x + polar(a) * th * .5 * y + UP * (.06, -.03, .04)[i % 3] * x for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        g.loft("Crown", [lo, md, hi, [v * 1.0 + UP * .012 for v in hi]], lambda j, s, i=i: g.c("rock", i + j, (0, 1, 1, 1)[s]) if j < 2 else g.c("rim", i))
    for i, a in enumerate((-.95, -.62, -.3)):  # lava que transborda pelo rasgo
        P, N = zip(*[(g.pt(1.0 - (.42, .62, .34)[i] * u, a + .35 * u, 1, .045), polar(a + .35 * u)) for u in (0, .2, .45, .7, .88, 1)]); g.sweep("Sparks", list(P), list(N), (.045, .06, .04)[i], .03, g.tri("band", i), power=.35)
    for i in range(6):  # crosta dentro da boca: lajes escuras, a lava aparece nas fendas
        a = i * TAU / 6 + .2; P = [polar(a + .9 * u, lerp(.37, .13, u), lerp(.79, .57, u)) + Vector((g.spine(1)[0], g.spine(1)[1], .03)) for u in (0, .3, .65, 1)]
        g.sweep("Crown", P, [(UP - polar(a + .9 * u, .6)).normalized() for u in (0, .3, .65, 1)], (.12, .09, .105)[i % 3], .02, (g.c("rock", i, 1), g.c("rock", i, 0), g.c("rock", i, -1), g.c("rock", i, 0)), power=.35)
    for i in range(3): g.ribbon("Sparks", (.05, .25, .5)[i], (.5, .75, .97)[i], i * 2.1, .85, .05, .024, .015, "band", i, (0, .02), .5)
    for i in range(4): g.ribbon("Wind", (.2, .42, .62, .82)[i], (.38, .6, .8, .97)[i], i * 1.7 + 1, .5, .1, .014, .01, "smoke", i, (.02, .03), .8)
    for i in range(8): a = i * TAU / 8; g.rock("Base", polar(a, .27 + .03 * (i % 2), .035), .06 if i % 2 else .045, "rock", i, .85)
    disc = [[polar(i * TAU / 10, r * (1 + .08 * (i % 2)), z) for i in range(10)] for r, z in ((.34, 0), (.27, .018), (.18, .03))]
    g.loft("Base", disc, lambda j, s: g.c("band", s, (0, 1)[min(j, 1)]))
    g.orbit(8, .12, .85, .11, lambda p, a, i: g.rock("Debris", p, .028 if i % 2 else .02, "rock" if i % 3 else "band", i))

FORMS = {"T01_Breeze": breeze, "T02_DustDevil": dust_devil, "T03_Tornado": tornado, "T04_Supertornado": supertornado, "T05_Hurricane": hurricane,
         "T06_Typhoon": typhoon, "T07_Firenado": firenado, "T08_VoidStorm": void_storm, "T09_AshTwister": ash, "T10_Maelstrom": maelstrom,
         "T11_Reefbreaker": reefbreaker, "T12_TwinVortex": twin, "T13_ObsidianFang": obsidian, "T14_MagmaTitan": magma}

W = "F4FBFF"
PAL = {
    "T01_Breeze": dict(hi="FFFFFF", lo="5F97B8", shell=["9CD8F6", "C2EBFB", "86C6E8"], cav=["6FAECD"], band=["D8F4FF", "C6ECFC", "E6F9FF"], wind=["E2F7FF"], base=["E4F6FC"], debris=["E0F6FF"]),
    "T02_DustDevil": dict(hi="F6E3BE", lo="805431", shell=["CC9359", "D9A76C", "C08848", "D39C60"], cav=["9A6A38"], band=["E3BE86", "ECD2A5"], wind=["F3E1BF"], base=["DDB57C", "CFA064"], crown=["E6C692", "D9AF74"], debris=["8E6238", "B07C42"]),
    "T03_Tornado": dict(hi="DCE7EE", lo="33475C", shell=["758BA5", "667D98", "8398B0"], cav=["40556E"], band=["9DB0C2", "C6D5E0", "8FA4B9"], wind=["E9F1F6"], base=["A9B0B4", "98A2AA"], crown=["A9BAC9", "93A7BB"], debris=["5A6672"]),
    "T04_Supertornado": dict(hi="DCE6FA", lo="30335A", shell=["6A70A8", "5C6096", "767DB2"], cav=["34365C"], band=["98A1D2", "868EC4"], wind=["B5C9E3"], base=["7C7F99", "6C6F8C"], crown=["98A0D4", "848CC2", "A6AEDE"], spark=["CFE6FF"], debris=["45476A"]),
    "T05_Hurricane": dict(hi="D3E6F5", lo="1C3568", shell=["4161AA", "354C83", "4A6CB4"], cav=["152C5D"], band=["7C9CD0", "90B0DB"], wind=["DCEBF7"], base=["8CA6CC", "7690BC"], crown=["6F90C9", "5F80BE", "7F9FD2"], under=["354C83", "2C4177"], eye=["B0CDE4"], debris=["A9D3F2"]),
    "T06_Typhoon": dict(hi="A6F0F2", lo="144E7D", shell=["0E8FB8", "18A3C4", "027CA9"], cav=["12517F"], band=["40CAD5", "2FB6CB", "5BD6DD"], wind=["C9F7FC"], foam=["E4FCFF"], base=["2FB6CB", "7FE0E8"], crown=["22A9C6"], debris=["8DE9F0"]),
    "T07_Firenado": dict(hi="FFC650", lo="C22A14", shell=["E8501C", "B82A16", "F0641F"], cav=["FFD24A", "FF9A2A"], band=["FFC23A", "FF8A26"], flame=["FF7A24", "FFC23A", "E03A1A"], smoke=["532627", "3E2A2B"], base=["C92C19", "E8541E"], spark=["FFE07A", "FFC247"]),
    "T08_VoidStorm": dict(hi="CDB3E9", lo="33246A", shell=["7A48BC", "6238A0", "8E58CE"], cav=["3A2670"], band=["B46CFF", "9250E0"], spark=["C9B8FF", "8FD0FF"], wind=["B98AE6"], base=["7A4CB8", "6238A0"], debris=["7A45C0", "CDB3E9"]),
    "T09_AshTwister": dict(hi="DEE3EA", lo="424950", shell=["6E747E", "60666E", "7A808A"], cav=["3A4047"], band=["8E9194", "A0A6AE", "7C828A"], wind=["DEE3EA"], base=["9AA0A8", "8A9098"], crown=["B4BAC2", "C6CCD4", "A2A8B2"], debris=["424950", "8E9194"]),
    "T10_Maelstrom": dict(hi="A9DDEB", lo="12385F", shell=["2F82C4", "2470B0", "3E92CE"], cav=["1B4C7C"], band=["52ACDA", "429CD0"], flow=["459CCB", "7CC4DF"], foam=["D3F0F6"], base=["3A8DC2", "2F7BB8"], debris=["C2E8F0"]),
    "T11_Reefbreaker": dict(hi="B4F5E2", lo="13695F", shell=["23917B", "1D8070", "2AA38A"], cav=["145E56"], band=["3FBF9F", "5AD2B4"], crown=["2AA38A", "49C6A7"], foam=["DDFBF2"], rock=["E7D9BA", "D9C8A2"], coral=["FF8A65", "FF7078"], base=["2AA38A", "5AD2B4"]),
    "T12_TwinVortex": dict(hi="F4FAFF", lo="3A5682", shell=["7E9CC4", "6C8AB2", "94AFD2"], shellB=["B4D2EA", "C8E2F4", "A2C4E0"], cav=["2F4769"], band=["A8C4E2", "BCD6EE"], bandB=["E2F4FD", "CCE6F6"], wind=["F2FBFF"], base=["9AA8B5"], debris=["3F5673"]),
    "T13_ObsidianFang": dict(hi="E0C4FF", lo="4A3270", shell=["8460B8", "6E4CA0", "9A58D8"], cav=["41305E"], band=["9A70CC", "8644C8"], fang=["9A74CC", "C49AF0", "8A4CCC"], spark=["B45CFF"], wind=["C49AF0"], base=["8A6CB4"]),
    "T14_MagmaTitan": dict(hi="FFB62B", lo="80251B", khi=.45, shell=["F04E1C", "C82814", "FF6D24"], cav=["FF8A26", "E8441A", "FFA62A"], band=["FF6D24", "FF8F28"], rock=["7A625C", "8A6E64", "6A544E"], smoke=["5A4A48", "443838"]),
}
PAL["T14_MagmaTitan"]["rockhi"] = "B8968A"; PAL["T14_MagmaTitan"]["rocklo"] = "3A2A28"; PAL["T14_MagmaTitan"]["rim"] = ["FF8F28", "FF6D24", "FFB62B"]
_c = Gen.c
def _rock_c(self, role, i=0, v=0):  # rocha do Magma nao pode clarear para ambar: tem par claro/escuro proprio
    if role == "rock" and "rockhi" in self.pal and v:
        x = self.pal["rock"]; x = x[int(i) % len(x)]; return mix(x, self.pal["rockhi"] if v > 0 else self.pal.get("rocklo", "1C1618"), .5)
    return _c(self, role, i, v)
Gen.c = _rock_c

def make(fid, pal, name, ornament=None):
    da.reset(); g = Gen(fid, pal); FORMS[fid](g); g.base_parts = list(g.raw)
    if ornament:
        base = g.ext = [Vector(v) for p in g.base_parts for v in g.raw[p][0]]; ornament(g); lim = max(math.hypot(v.x, v.y) for v in base) * .998; z0, z1 = min(v.z for v in base), max(v.z for v in base)
        for part in g.raw.keys() - set(g.base_parts):  # ponta de enfeite nunca passa do envelope da forma
            for v in g.raw[part][0]:
                k = min(1, lim / max(math.hypot(v.x, v.y), 1e-6)); g.cut = max(getattr(g, "cut", 0), 1 - k); v.x *= k; v.y *= k; v.z = min(max(v.z, z0), z1)
    g.finish(name); return g
def view(name, grp):
    bpy.context.scene.display.shading.show_backface_culling = True  # face invertida aparece como buraco
    da.preview(os.path.join(da.ROOT, "previews", grp, name + ".png"))
def thumbs(names, folders, sheet, tmpdir):
    """folha da familia: uma linha por vista (frente / 3-4 / topo), 14 colunas, mesma camera e mesma escala"""
    paths = {k: [] for k in range(3)}
    for n, f in zip(names, folders):
        bpy.ops.wm.open_mainfile(filepath=os.path.join(f, n + ".blend")); bpy.context.scene.display.shading.show_backface_culling = True
        for k, (y, p) in enumerate(((0, 8), (35, 32), (0, 89))):
            q = os.path.join(tmpdir, f"{n}.{k}.png"); da.shoot(q, y, p, 240, (0, 0, 1.35 if k < 2 else 0), 4.1); paths[k].append(q)
    da.grid(paths[0] + paths[1] + paths[2], sheet, len(names))

if __name__ == "__main__":
    want = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    T = os.path.join(da.ROOT, "tornados")
    if "sheet" not in want:
        for fid in FORMS:
            if want and fid[:3] not in want: continue
            g = make(fid, PAL[fid], fid); view(fid, "tornados"); st = g.model.export(os.path.join(T, fid), 3500)
            print(f"OK {fid} tris {st['tris']} size {st['size']} raio/atual {st['radius'] / g.H / ENV[fid]['radius_over_height']:.3f} fit {g.fitted:.3f}")
    if not want or "sheet" in want: thumbs(list(FORMS), [os.path.join(T, f) for f in FORMS], os.path.join(da.ROOT, "previews", "tornados", "_comparativo_base.png"), bpy.app.tempdir)
