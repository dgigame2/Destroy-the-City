"""Base dos VFX das skills Q01-Q14 (usa lib/da_lib). R = 1. Os numeros das zonas sao LIDOS de SkillConfig.luau.

Blender: Z para cima, direcao do Q = -Y, direita do caster = -X, solo z = 0.
Pecas = malhas unicas (pool); "partes" = instancias dessas malhas com chaves lineares, relativas a uma ancora.
"""
import sys, os, re, math, json, random, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(os.path.dirname(HERE), "lib"))
import bpy, bmesh, colorsys
import numpy as np
from mathutils import Vector, Matrix, Euler
from mathutils.geometry import normal
import da_lib as da

FRAMES = os.path.join(tempfile.gettempdir(), "da_vfx_frames")
FPS = 60
CONFIG = os.path.join(da.ROOT, "..", "..", "src", "shared", "Config", "SkillConfig.luau")

def P(ahead, right=0.0, z=0.0): return Vector((-right, -ahead, z))
def polar(r, deg, z=0.0): return Vector((r * math.cos(math.radians(deg)), r * math.sin(math.radians(deg)), z))

# ---------- contrato (codigo do jogo) ----------
def contract(i):
    block = open(CONFIG, encoding="utf-8").read().split("\n\tskill({")[i]
    c = {k: float(v) for k, v in re.findall(r"^\t\t(\w+) = (-?[\d.]+),", block, re.M)}
    c["Name"] = re.search(r'Name = "([^"]+)"', block)[1]; c["Move"] = re.search(r'Move = "(\w+)"', block)[1]
    for key in ("Hit", "Burst", "Aim"):
        m = re.search(r"^\t\t%s = (?:table\.freeze\()?\{([^}]*)\}" % key, block, re.M)
        if m: c[key] = {k: float(v) for k, v in re.findall(r"(\w+) = (-?[\d.]+)", m[1])}
    c["Trail"] = "Trail = true," in block; c["TrailHidden"] = "TrailHidden = true" in block
    c["T"] = c["Travel"] / c["Speed"] if c["Move"] == "Line" else c["Duration"]
    return c

def zones(c, t, caster=(0, 0)):
    """copia de Logic/Skills.zones em eixos do Blender: [(x, y, raio)]"""
    T = c["T"]; t = min(max(t, 0), T); p = t / T; grow = 1 + c.get("Grow", 0) * p
    size, lead = c["Size"] * grow, 0
    if "Hit" in c: lead = c["Hit"]["From"] + (c["Hit"]["To"] - c["Hit"]["From"]) * p; size = c["Hit"]["Size"] * grow
    if c["Move"] == "Self": return [(caster[0], caster[1], size)]
    if c["Move"] == "Fixed": v = P(c.get("Ahead", 0)); return [(v.x, v.y, size)]
    if c["Move"] == "Line":
        v = P(min(c["Speed"] * t, c["Travel"]) + lead, math.sin(t * c["Wobble"]) * .8 if "Wobble" in c else 0)
        return [(v.x, v.y, size)]
    orbit, left = c["Orbit"], T - t
    if left < c["Return"]: orbit *= max(left, 0) / c["Return"]
    out = []
    for k in range(int(c["Count"])):
        a = t * c["Spin"] + k * 2 * math.pi / c["Count"]
        out.append((caster[0] - math.cos(a) * orbit, caster[1] + math.sin(a) * orbit, size))
    return out

def burst(c, caster=(0, 0)):
    if "Burst" not in c: return None
    x, y, _ = (caster[0], caster[1], 0) if c["Move"] == "Orbit" else zones(c, c["T"], caster)[0]
    return (x, y, c["Burst"]["Size"])

# ---------- modelo + linha do tempo ----------
def K(t, p=None, r=None, s=None, a=None): return [t, p, r, s, a]

class Fx(da.Model):
    def __init__(self, i, name, path=None, seed=None):
        super().__init__(name); self.i, self.c = i, contract(i); self.tracks = []; self.path = path or (lambda t: (0, 0))
        self.rnd = random.Random(seed or i); self.trail = []; self.glow, self.soft = [], []  # glow: Neon no Roblox; soft: poeira, normais lisas puxadas para cima (nao parece pedra)

    # cor em tupla (claro, medio, sombra): escolhida pela direcao da face
    def add(self, part, verts, faces, color):
        cols = color if isinstance(color, list) else [color] * len(faces); out = []
        L = Vector((.35, -.35, .87))
        for f, c in zip(faces, cols):
            if isinstance(c, tuple):
                d = normal([Vector(verts[i]) for i in f]).dot(L); c = c[0] if d > .55 else c[1] if d > -.15 else c[2]
            out.append(c)
        super().add(part, verts, faces, out)

    def solid(self, part, verts, faces, color):
        bm = bmesh.new(); vs = [bm.verts.new(v) for v in verts]
        for f in faces: bm.faces.new([vs[i] for i in f])
        self._bm(part, bm, color, (0, 0, 0), (0, 0, 0), (1, 1, 1))

    def loft(self, part, rings, color, cap=True):
        """loft da base, com as faces viradas para fora qualquer que seja o sentido dos aneis"""
        p = self.parts[self.part(part)]; n = len(p["f"]); super().loft(part, rings, color, cap)
        c = sum((x for r in rings for x in r), Vector()) / sum(map(len, rings)); vol = 0
        for f in p["f"][n:]:
            a = p["v"][f[0]] - c
            for i in range(1, len(f) - 1): vol += a.dot((p["v"][f[i]] - c).cross(p["v"][f[i + 1]] - c))
        if vol < 0: p["f"][n:] = [f[::-1] for f in p["f"][n:]]

    def surface(self, part, verts, faces, color):
        """superficie aberta virada para cima"""
        faces = [f if normal([Vector(verts[i]) for i in f]).z >= 0 else tuple(reversed(f)) for f in faces]
        self.add(part, verts, faces, color)

    def ribbon(self, part, pts, w, h, color, up=(0, 0, 1), loop=False, flat=False, peak=.5):
        """fita afilada: secao triangular (largura 2w, altura h). flat = so a face de cima. peak = onde e mais larga."""
        n = len(pts); pts = [Vector(p) for p in pts]; V, rows = [], []
        for i, p in enumerate(pts):
            u = i / (n - 1); a, b = (pts[i - 1], pts[(i + 1) % n]) if loop else (pts[max(i - 1, 0)], pts[min(i + 1, n - 1)])
            tan = (b - a).normalized(); upv = Vector(up(u) if callable(up) else up)
            side = tan.cross(upv).normalized(); nor = side.cross(tan)
            k = 1 if loop else (u / peak if u < peak else (1 - u) / (1 - peak)); k = math.sin(k * math.pi / 2) ** .8 if k > 1e-6 else 0
            if k == 0: rows.append([len(V)]); V.append(p); continue
            sec = [p - side * w * k, p + side * w * k] + ([] if flat else [p + nor * h * k])
            rows.append(list(range(len(V), len(V) + len(sec)))); V += sec
        F = []; m = 2 if flat else 3
        for a, b in (zip(rows, rows[1:] + rows[:1]) if loop else zip(rows, rows[1:])):
            for s in range(1 if flat else 3):
                q = (s + 1) % m
                if len(a) == 1: F.append((a[0], b[q], b[s]))
                elif len(b) == 1: F.append((a[s], a[q], b[0]))
                else: F += [(a[s], a[q], b[q]), (a[s], b[q], b[s])]
        (self.surface if flat else self.solid)(part, V, F, color)

    def spiral(self, part, r0, r1, a0, turn, z0, z1, w, h, color, n=10, **k):
        """fita em espiral; turn em graus (negativo = horario visto de cima = sentido do giro no jogo)"""
        self.ribbon(part, [polar(r0 + (r1 - r0) * i / n, a0 + turn * i / n, z0 + (z1 - z0) * i / n) for i in range(n + 1)], w, h, color, **k)

    def puff(self, part, at, r, color, sub=2, sq=(1, 1, .8), j=.12, rot=None):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        for v in bm.verts: v.co *= 1 + self.rnd.uniform(-j, j)
        self._bm(part, bm, color, at, (0, 0, self.rnd.uniform(0, 6) if rot is None else rot), sq)

    def chunk(self, part, at, r, color, long=1.0):
        """lasca: bipiramide de 3 lados (6 tris)"""
        R = self.rnd; m = Euler([R.uniform(0, 6) for _ in range(3)]).to_matrix()
        v = [m @ Vector(p) + Vector(at) for p in [(0, 0, r * long)] + [tuple(polar(r * .75, 120 * k + 20)) for k in range(3)] + [(0, 0, -r * long * .7)]]
        self.solid(part, v, [(0, 1, 2), (0, 2, 3), (0, 3, 1), (4, 2, 1), (4, 3, 2), (4, 1, 3)], color)

    def streak(self, part, top, bottom, r, color):
        """gota/risco: tetraedro alongado (4 tris)"""
        top, bottom = Vector(top), Vector(bottom)
        self.solid(part, [top, bottom + polar(r, 0, .04), bottom + polar(r, 120, .04), bottom + polar(r, 240, .04)],
                   [(0, 1, 2), (0, 2, 3), (0, 3, 1), (1, 3, 2)], color)

    def spike(self, part, base, tip, r, color, n=4):
        base, tip = Vector(base), Vector(tip); q = (tip - base).to_track_quat("Z", "Y")
        self.solid(part, [base + q @ polar(r, 360 * k / n) for k in range(n)] + [tip],
                   [tuple(range(n))] + [(k, (k + 1) % n, n) for k in range(n)], color)

    def marker(self, part, R, color, dashes=16, fill=.64, w=.13, seg=1, edge="140F1C", e=.03):
        """limite da zona no chao: tracos; a borda de fora e exatamente R. edge = contorno escuro de espessura e, para dentro de R"""
        for d in range(dashes):
            for r0, r1, m, z, c in ([(R - w - 2 * e, R, 0, .03, edge)] if edge else []) + [(R - w - e, R - e, 57 * e / R, .05, color) if edge else (R - w, R, 0, .03, color)]:
                a0 = 360 * d / dashes + m; V, F = [], []
                for i in range(seg + 1):
                    a = a0 + (360 / dashes * fill - 2 * m) * i / seg; V += [polar(r0, a, z), polar(r1, a, z)]
                    if i: F.append((2 * i - 2, 2 * i - 1, 2 * i + 1, 2 * i))
                self.surface(part, V, F, c)

    def bank(self, part, R, n, size, colors, z=0.0, inner=.15, flat=(.55, .95), big=3, groups=5):
        """poeira: bancos (groups) de baforadas sobrepostas de tamanhos irregulares, com vaos entre os bancos; nada passa do raio R"""
        for k in range(n):
            b = k % big == 0; r = size * (self.rnd.uniform(.85, 1.1) if b else self.rnd.uniform(.5, .78)); h = self.rnd.uniform(*flat)
            g = k * groups // n; per = n / groups; a = 360 * (g + (k - g * per + self.rnd.uniform(.3, .7)) / per * .84 + .1 * math.sin(g * 2.3)) / groups; at = polar(R - 1.15 * r - self.rnd.uniform(0, inner), a, z + r * h * self.rnd.uniform(.25, .65))
            self.puff(part, at, r, colors[k % len(colors)], 2 if b else 1, (.9, 1.45, h), .08, math.radians(a - 12))

    def tongue(self, part, base, tip, r, color, n=5, arc=.75):
        """lingua de agua/fogo: base larga, ponta afiada, curva para fora. arc .75 = parabola que cai na ponta; .3 = so sobe"""
        base, tip = Vector(base), Vector(tip); d = tip - base; m = math.sin(math.pi * arc)
        at = lambda u: base + Vector((d.x * u ** 1.5, d.y * u ** 1.5, d.z * math.sin(math.pi * arc * u) / m)); rings = []
        for u, k in ((0, 1.3), (.35, 1), (.65, .7), (.86, .36)):
            q = (at(u + .05) - at(max(u - .05, 0))).to_track_quat("Z", "Y"); rings.append([at(u) + q @ polar(r * k, 360 * i / n) for i in range(n)])
        self.loft(part, rings + [[tip]], color)

    def foam(self, part, r, sizes, size, colors, z=0.0):
        """espuma: um pedaco por item de sizes, cada um com 2-3 bolhas irregulares (meia esfera, 15 tris) sobrepostas; vaos entre os pedacos; nada passa de r"""
        U = self.rnd.uniform
        for k, n in enumerate(sizes):
            a0, tilt = 360 * (k + U(-.14, .14)) / len(sizes), U(-.9, .9)
            for m in range(n):
                q = size * (1, .68, .5)[m] * U(.88, 1.12); d = (0, 1.15, -1.0)[m] * size; at = polar(min(r - q * 1.2, r - size * 1.35 + d * .5 * tilt), a0 + math.degrees(d / r), z); g = U(0, 72)
                rings = [[at + polar(q * w * U(.85, 1.15), g + 72 * i + 36 * j, q * h) for i in range(5)] for j, (w, h) in enumerate(((1, 0), (.74, .62)))]
                self.surface(part, rings[0] + rings[1] + [at + Vector((0, 0, q * U(.85, 1.1)))], [f for i in range(5) for f in ((i, (i + 1) % 5, 5 + i), ((i + 1) % 5, 5 + (i + 1) % 5, 5 + i), (5 + i, 5 + (i + 1) % 5, 10))], colors[(k + m) % len(colors)] if m else colors[0])

    def petals(self, part, n, color, r0, r1, z, w, h, curl=0, seg=5, z0=.05, jit=.12, peak=.4):
        """coroa que abre: n fitas do centro para fora em arco (raio maximo r1)"""
        for k in range(n):
            a = 360 * (k + self.rnd.uniform(-.2, .2)) / n; f = 1 - self.rnd.uniform(0, jit * 2); c = color[k % len(color)] if isinstance(color, list) else color
            self.ribbon(part, [polar(r0 + (r1 * f - r0) * i / seg, a + curl * i / seg, z0 + z * f * math.sin(math.pi * .8 * i / seg)) for i in range(seg + 1)], w, h, c, peak=peak)

    def loop(self, part, r, w, h, color, n=24, z=0.0):
        self.ribbon(part, [polar(r - w, 360 * k / n, z) for k in range(n)], w, h, color, loop=True)

    def roll(self, part, r, w, h, color, lumps=11, z=0.0, seg=33, j=.35):
        """rolo de poeira/espuma: rosca baixa com gomos; borda de fora = r"""
        V, ph = [], [self.rnd.uniform(.6, 1.15) for _ in range(lumps)]
        for i in range(seg):
            u = i / seg * lumps; k = min(1, ph[int(u)] * (1 - j + j * abs(math.sin(math.pi * u)) ** .6 * 1.3)); k *= self.rnd.uniform(.88, 1); a = 360 * i / seg
            V += [polar(r - w + w * k * math.cos(b), a, z + h * k * max(0, math.sin(b)) * 1.0) for b in (math.pi, 2.2, 1.35, .6, 0)]
        F = [(i * 5 + m, i * 5 + m + 1, ((i + 1) % seg) * 5 + m + 1, ((i + 1) % seg) * 5 + m) for i in range(seg) for m in range(4)]
        self.surface(part, V, F, color)

    def inst(self, name, mesh, anchor, keys, low=True, decor=False):
        """keys: K(...); None repete o valor anterior. Antes da 1a e depois da ultima chave a parte nao existe."""
        cur, out = [Vector((0, 0, 0)), (0, 0, 0), 1, 0], []
        for t, *v in keys:
            cur = [c if x is None else x for c, x in zip(cur, v)]
            s = cur[2] if isinstance(cur[2], (tuple, list)) else (cur[2],) * 3
            out.append([round(t, 4), [round(x, 4) for x in cur[0]], [round(x, 2) for x in cur[1]], [round(max(x, .001), 4) for x in s], round(cur[3], 3)])
        assert all(a[0] < b[0] for a, b in zip(out, out[1:])), name
        assert mesh in self.parts, mesh
        self.tracks.append({"name": name, "mesh": mesh, "anchor": anchor, "low": low, "decor": decor, "keys": out})

    # ---------- avaliacao ----------
    def anchor(self, name, t):
        cas = self.path(t)
        if name == "caster": return Vector((*cas, 0))
        if name == "origin": return Vector((0, 0, 0))
        if name == "burst": b = burst(self.c, self.path(self.c["T"])); return Vector((b[0], b[1], 0))
        z = zones(self.c, t, cas)[int(name[4:]) - 1]; return Vector((z[0], z[1], 0))

    def sample(self, tr, t):
        ks = tr["keys"]
        if t < ks[0][0] or t > ks[-1][0]: return None
        for a, b in zip(ks, ks[1:]):
            if t <= b[0]:
                u = (t - a[0]) / (b[0] - a[0]); return [[x + (y - x) * u for x, y in zip(a[i], b[i])] for i in (1, 2, 3)] + [a[4] + (b[4] - a[4]) * u]

    def end(self): return max(tr["keys"][-1][0] for tr in self.tracks)

    def audit(self):
        """desenho dentro da zona real? (partes decorativas medidas a parte)"""
        T = self.c["T"]; over = {"zona": 0, "decor": 0}; worst = ""; reach_a = reach_b = 0; best = (0, 0, 0); low = (0, 0)
        arr = {n: np.array([list(v - p["pivot"]) for v in p["v"]]) for n, p in self.parts.items()}
        tri = {n: sum(len(f) - 2 for f in p["f"]) for n, p in self.parts.items()}
        for t in np.arange(0, self.end() + 1e-6, 1 / 30):
            t = float(t); cas = self.path(t)
            zs = zones(self.c, t, cas) if t < T else [burst(self.c, self.path(T)) or zones(self.c, T, cas)[0]]
            ts = [(x, y, r) for x, y, r, a, b in self.trail if a - 1e-3 <= t <= b + 1e-3]
            n = l = nt = lt = 0
            for tr in self.tracks:
                s = self.sample(tr, t)
                if not s or s[3] >= .97: continue
                n += 1; nt += tri[tr["mesh"]]
                if tr["low"]: l += 1; lt += tri[tr["mesh"]]
                M = np.array((Matrix.Translation(self.anchor(tr["anchor"], t)) @ Matrix.LocRotScale(Vector(s[0]), Euler([math.radians(x) for x in s[1]]), Vector(s[2]))))
                w = arr[tr["mesh"]] @ M[:3, :3].T + M[:3, 3]
                d = np.min([np.hypot(w[:, 0] - x, w[:, 1] - y) - r for x, y, r in zs + ts], axis=0).max()
                key = "decor" if tr["decor"] else "zona"
                if d > over[key]:
                    over[key] = float(d)
                    if key == "zona": worst = f"{tr['name']} t={t:.2f}"
                if not tr["decor"] and not tr["mesh"].startswith("Zona"):  # quanto a arte (sem o anel) preenche do raio
                    q = 0
                    for x, y, r in zs: e = np.hypot(w[:, 0] - x, w[:, 1] - y) / r; q = max(q, float(e[e <= 1.05].max(initial=0)))
                    if t < T: reach_a = max(reach_a, q)
                    else: reach_b = max(reach_b, q)
            best = (max(best[0], n), *((nt, round(t, 2)) if nt > best[1] else best[1:]))
            low = (max(low[0], l), max(low[1], lt))
        assert over["zona"] <= .06, f"{self.name}: desenho passa {over['zona']:.2f}R da zona ({worst})"
        return {"passa_da_zona_R": round(over["zona"], 3), "decor_passa_R": round(over["decor"], 3), "alcance_ativo": round(reach_a, 2),
                "alcance_burst": round(reach_b, 2) if "Burst" in self.c else None}, \
               {"malhas_unicas": len(self.parts), "tris_unicos": sum(tri.values()), "instancias": len(self.tracks), "pico_partes": best[0], "pico_tris": best[1], "pico_t": best[2],
                "low_pico_partes": low[0], "low_pico_tris": low[1]}

    # ---------- saida ----------
    def finish(self, moments, particles, notes, h=2.6, max_tris=4000, yaw=-55, pitch=30):
        """moments: [(t, legenda)]"""
        foot, cost = self.audit(); folder = os.path.join(HERE, self.name); os.makedirs(folder, exist_ok=True)
        self.build()
        self.glow += [n for n in self.parts if n.startswith("Zona")]
        for n in self.soft: me = self.objects[n].data; vn = [v.normal.copy() for v in me.vertices]; me.normals_split_custom_set([(vn[l.vertex_index] + Vector((0, 0, .7))).normalized() for l in me.loops])
        st = self.export(folder, max_tris); self.galaxy(folder)
        c = self.c; T = c["T"]; b = burst(c, self.path(T))
        data = {"skill": self.name, "nome": c["Name"], "contrato_SkillConfig": c, "duracao": round(T, 4), "fim_visual": self.end(),
            "unidade": "R = raio do tornado de quem usa; posicao e tamanho x R",
            "eixos": "Blender: Z cima, direcao do Q = -Y, direita do caster = -X, solo z=0. Angulos em graus, Euler XYZ (R = Rz*Ry*Rx)",
            "para_Roblox": "posicao = Vector3.new(-x, z, y) no frame CFrame.lookAt(ancora, ancora + dir); rotacao = CFrame.Angles(0,rz,0)*CFrame.Angles(0,0,ry)*CFrame.Angles(-rx,0,0); "
                "tamanho = Vector3.new(size.x*sx, size.z*sz, size.y*sy)*R; o MeshPart e recentrado na caixa: somar (center - pivot) escalado e girado",
            "ancoras": {"caster": "posicao atual do tornado", "origin": "onde o Q foi usado (ou ponto mirado, se Move=Fixed com mira)", "zoneN": "centro da zona N de Skills.zones no instante t",
                "burst": "Skills.burstAt"}, "frame": "mundo (-X do mundo = +x aqui; ignorar dir)" if c["Move"] == "Orbit" else "dir do Q",
            "chaves": "[t, posicao, rotacao, escala, transparencia 0-1]; interpolacao linear; fora do intervalo a parte nao existe",
            "custo": cost, "pegada": foot, "material_neon": self.glow, "particulas_sugeridas": particles, "notas": notes,
            "rastro_de_fogo": [{"x": round(x, 3), "y": round(y, 3), "r": r, "de": a, "ate": z} for x, y, r, a, z in self.trail],
            "malhas": {k: {**v, "cores_paleta": None} for k, v in st["parts"].items()}, "cores": st["colors"], "partes": self.tracks}
        for m in data["malhas"].values(): del m["cores_paleta"]
        txt = json.dumps(data, ensure_ascii=False, indent=1)
        txt = re.sub(r"\[[^\[\]{}]*\]", lambda m: re.sub(r"\s+", " ", m[0]), txt)  # listas numericas numa linha
        txt = re.sub(r"\[\s+(-?[\d.]+),\s+(\[[^\]]*\]),\s+(\[[^\]]*\]),\s+(\[[^\]]*\]),\s+(-?[\d.]+)\s+\]", r"[\1, \2, \3, \4, \5]", txt)
        with open(os.path.join(folder, self.name + ".json"), "w", encoding="utf-8") as f: f.write(txt)
        self.animate(folder); self.render(moments, h, yaw, pitch, cost, foot)
        print("OK", self.name, cost, foot)

    def galaxy(self, folder):
        """mesma malha, paleta toda roxa (matiz 0.70-0.78, clareza mantida) para a skin Galaxy Dragon"""
        n, cell = len(self.pal), 8; px = []
        for hx in self.pal:
            r, g, b = [int(hx[i:i + 2], 16) / 255 for i in (0, 2, 4)]; hue, l, s = colorsys.rgb_to_hls(r, g, b)
            v = colorsys.hls_to_rgb(.70 + .08 * ((hue + .5) % 1), l * .92, max(.45, min(s, .8))); px += [*v, 1.0] * cell
        img = bpy.data.images.new(self.name + "_Galaxy", n * cell, cell); img.pixels = px * cell
        img.filepath_raw = os.path.join(folder, self.name + "_Palette_Galaxy.png"); img.file_format = "PNG"; img.save(); bpy.data.images.remove(img)

    def animate(self, folder):
        sc = bpy.context.scene; sc.render.fps = FPS
        mat = next(iter(self.objects.values())).data.materials[0]; nt = mat.node_tree
        info = nt.nodes.new("ShaderNodeObjectInfo"); nt.links.new(info.outputs["Alpha"], nt.nodes["Principled BSDF"].inputs["Alpha"])
        for o in self.objects.values(): o.hide_render = True; o.hide_viewport = True  # biblioteca; a cena usa as instancias
        col = bpy.data.collections.new("Timeline"); sc.collection.children.link(col); anchors = {}; self.live = []
        end = self.end(); sc.frame_start = 0; sc.frame_end = math.ceil(end * FPS)
        for name in sorted({tr["anchor"] for tr in self.tracks}):
            e = bpy.data.objects.new("anchor_" + name, None); col.objects.link(e); anchors[name] = e
            moving = name not in ("origin", "burst") and not (name[:4] == "zone" and self.c["Move"] == "Fixed")
            for f in range(0, sc.frame_end + 1, 2) if moving else [0]:
                e.location = self.anchor(name, f / FPS); e.keyframe_insert("location", frame=f)
        for tr in self.tracks:
            o = bpy.data.objects.new(tr["name"], self.objects[tr["mesh"]].data); col.objects.link(o); o.parent = anchors[tr["anchor"]]
            for t, p, r, s, a in tr["keys"]:
                o.location = p; o.rotation_euler = [math.radians(x) for x in r]; o.scale = s; o.color = (1, 1, 1, 1 - a)
                for d in ("location", "rotation_euler", "scale", "color"): o.keyframe_insert(d, frame=t * FPS)
            a, b = tr["keys"][0][0] * FPS, tr["keys"][-1][0] * FPS
            for f, hide in ((min(-1, a - 1) if a <= 0 else 0, a > 0), (a, False), (b + .01, True)):
                o.hide_render = o.hide_viewport = hide
                for d in ("hide_render", "hide_viewport"): o.keyframe_insert(d, frame=f)
            self.live.append((o, tr))
        for a in bpy.data.actions:  # chaves por script nascem Bezier: aqui tudo e linear, como no JSON
            for bag in a.layers[0].strips[0].channelbags:
                for fc in bag.fcurves:
                    for k in fc.keyframe_points: k.interpolation = "CONSTANT" if fc.data_path.startswith("hide") else "LINEAR"
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, self.name + ".blend"), compress=True)
        b1 = os.path.join(folder, self.name + ".blend1")
        if os.path.exists(b1): os.remove(b1)

    def render(self, moments, h, yaw, pitch, cost, foot):
        """quadros em FRAMES; folha.py (python do sistema) monta a prancha. Tornado, chao e contornos so existem aqui."""
        sc = bpy.context.scene; T = self.c["T"]
        base = next(iter(self.objects.values())).data.materials[0]
        for o, tr in self.live:  # alfa por instancia no Workbench
            o.data = o.data.copy(); m = base.copy(); o.data.materials[0] = m
        old = set(bpy.data.objects); g = [d for d in os.listdir(os.path.join(da.ROOT, "tornados")) if d.startswith("T%02d_" % self.i)][0]
        bpy.ops.import_scene.gltf(filepath=os.path.join(da.ROOT, "tornados", g, g + ".glb"))
        cas = bpy.data.objects.new("preview_caster", None); sc.collection.objects.link(cas)
        for o in set(bpy.data.objects) - old - {cas}:
            if o.parent is None: o.parent = cas
        def flat(name, hx):
            m = bpy.data.materials.new(name); m.diffuse_color = [da._lin(int(hx[i:i + 2], 16) / 255) for i in (0, 2, 4)] + [1]; return m
        yel, red, gnd = flat("z", "FFF000"), flat("b", "FF2A2A"), flat("g", "6E7276")
        def mesh(name, V, F, mat):
            me = bpy.data.meshes.new(name); me.from_pydata(V, [], F); me.materials.append(mat); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); return o
        ground = mesh("ground", [(-60, -60, -.01), (60, -60, -.01), (60, 60, -.01), (-60, 60, -.01)], [(0, 1, 2, 3)], gnd)
        pts = []
        for k in range(31):
            t = T * k / 30; cp = self.path(t); zs = zones(self.c, t, cp) + [(cp[0], cp[1], 1.0)] + ([burst(self.c, self.path(T))] if "Burst" in self.c else [])
            pts += [Vector((x + r * math.cos(a), y + r * math.sin(a), z)) for x, y, r in zs for a in np.arange(0, 6.28, .4) for z in ((0,) if self.c['Move'] == 'Line' else (0, h * .8))] + [Vector((cp[0] + x, cp[1] + y, h)) for x in (-.9, .9) for y in (-.9, .9)]
        fdir = os.path.join(FRAMES, self.name); os.makedirs(fdir, exist_ok=True)
        meta = {"name": self.name, "T": T, "cost": cost, "foot": foot, "moments": moments, "end": self.end()}
        for view, (yw, pt) in {"a": (yaw, pitch), "c": (yaw, pitch), "b": (-90, 89.9)}.items():
            hx = "33383E" if view == "a" else "C4C9CE"; gnd.diffuse_color = [da._lin(int(hx[i:i + 2], 16) / 255) for i in (0, 2, 4)] + [1]
            _, cam = da._setup_render(400, (.3, .3, .3)); sh = sc.display.shading; sh.show_backface_culling = True; sc.view_settings.exposure = .55; sc.display.render_aa = "8"
            y, p = math.radians(yw), math.radians(pt); d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
            q = (-d).to_track_quat("-Z", "Y"); ex, ey = q @ Vector((1, 0, 0)), q @ Vector((0, 1, 0))
            u, v = [x.dot(ex) for x in pts], [x.dot(ey) for x in pts]; W, H = (max(u) - min(u)) * 1.06, (max(v) - min(v)) * 1.06
            asp = min(max(H / W, .35), .8); W = max(W, H / asp)
            sc.render.resolution_x = 640; sc.render.resolution_y = int(640 * asp)
            cam.location = ex * (max(u) + min(u)) / 2 + ey * (max(v) + min(v)) / 2 + d * 40; cam.rotation_euler = q.to_euler()
            cam.data.sensor_fit = "HORIZONTAL"; cam.data.ortho_scale = W; cam.data.clip_end = 200
            for k, (t, _) in enumerate(moments):
                f = t * FPS; sc.frame_set(int(f + 1e-4), subframe=max(0, min(.999, f - int(f + 1e-4))))
                for o, tr in self.live:
                    o.data.materials[0].diffuse_color[3] = o.color[3]
                    if tr["mesh"] in self.glow and not o.hide_render:  # previa do Neon: normal sempre para a camera = cor chapada
                        me = o.data; me.normals_split_custom_set([(o.matrix_world.to_3x3().transposed() @ d).normalized()] * len(me.loops))
                cp = self.path(t); cas.location = (*cp, 0); tmp = []
                zs = [(z, yel) for z in zones(self.c, t, cp)] if t < T else [(burst(self.c, self.path(T)), red)] if "Burst" in self.c else []
                zs += [((x, y_, r), red) for x, y_, r, a, b in self.trail if a <= t <= b and t >= T]
                lw = W * (.004 if view == "b" else .003)
                for (x, y_, r), m in zs if view == "b" else []:
                    V = [(x + rr * math.cos(a), y_ + rr * math.sin(a), 20 if view == "b" else .04) for a in np.linspace(0, 2 * math.pi, 65)[:64] for rr in (r - lw, r + lw)]
                    tmp.append(mesh("zona", V, [(2 * i, 2 * i + 1, (2 * i + 3) % 128, (2 * i + 2) % 128) for i in range(64)], m))
                sc.render.filepath = os.path.join(fdir, f"{view}{k}.png"); bpy.ops.render.render(write_still=True)
                for o in tmp: bpy.data.objects.remove(o)
            if view == "a":  # um quadro com a paleta e a skin Galaxy
                k = max(range(len(moments)), key=lambda i: sum(1 for tr in self.tracks if (s := self.sample(tr, moments[i][0])) and s[3] < .5) - 9 * (moments[i][0] >= T))
                sc.frame_set(round(moments[k][0] * FPS)); img = bpy.data.images.load(os.path.join(HERE, self.name, self.name + "_Palette_Galaxy.png"))
                keep = [n for o, _ in self.live for n in o.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"]
                for o, tr in self.live: o.data.materials[0].diffuse_color[3] = o.color[3]
                for n in keep: n.image = img
                g = [d for d in os.listdir(os.path.join(da.ROOT, "skins")) if d.startswith("G%02d_" % self.i)][0]; old = set(bpy.data.objects); norm = [o for o in cas.children_recursive]
                bpy.ops.import_scene.gltf(filepath=os.path.join(da.ROOT, "skins", g, g + ".glb")); new = set(bpy.data.objects) - old
                for o in norm: o.hide_render = True
                cas.location = (*self.path(moments[k][0]), 0)
                for o in new:
                    if o.parent is None: o.parent = cas
                sc.render.filepath = os.path.join(fdir, "g.png"); bpy.ops.render.render(write_still=True)
                for o in new: bpy.data.objects.remove(o)
                for o in norm: o.hide_render = False
                for n in keep: n.image = self.image
        with open(os.path.join(fdir, "meta.json"), "w", encoding="utf-8") as fh: json.dump(meta, fh)
