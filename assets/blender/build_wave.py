# Onda do Typhoon (skill Tidal Surge), estilo cartoon das prints de referencia (Lateral/Frontal/Traseira/Topo).
# Forma: o PERFIL da onda fica no plano XZ (cauda fina e longa em -X subindo ate a crista, labio enrolando para a
# frente, +X, por cima de um tunel aberto para +X). Esse perfil e "varrido" ao longo de Y com a altura em forma de
# ARCO (alto no meio, pernas descendo e saia larga no chao) -> a vista Frontal (camera em +X) ve um arco simetrico
# com o tunel no meio; a Lateral ve a silhueta cauda -> crista -> rolo.
#   Faixas concentricas da frente: cada faixa do perfil (face concava do tunel) vira um arco quando varrida em Y;
#   a cor e chapada por face (UV por canto), entao a borda da faixa fica nitida sem vertex color.
#   Costas/lateral: faixas seguem o fluxo (linhas de v quase constante, levemente onduladas).
#   Tunel em CONCHA (M, FILL_X/FILL_K): fundo no meio, a parede interna vem para a frente ate |v|~0.5 -> de lado
#   (camera levemente de frente) aparece a parede concava azul embaixo do labio. Nas pernas (|v| > ~0.3) labio e
#   tunel recolhem para tras (XR/CURL_K): ombros redondos e o "C" do rolo aberto de lado.
# Espuma (creme liso, so um rolo): capa na crista/labio + 11 lobulos grandes (18x10) que se fundem; escorridos
#   pelas pernas com bolota e gotinhas grudadas; lingua lisa da crista ate a cauda com bolotas e pingos grudados.
#   Nada voando solto. Extras: pinceladas em gancho "J" (tubos deitados na agua), borda clara grossa na base.
#   Cada peca e uma casca fechada (sem buraco); tudo vira UMA malha.
# Cores: Wave_Palette.png (256x8): pixels 0-79 = degrade continuo da agua, 80-127 = cores chapadas, 128+ = faixas.
# Eixos Blender: +X = frente (cabeca/tunel), Z = altura (no Roblox, apos o glTF: altura = Y, largura = Z).
# Uso: blender --background --factory-startup --python build_wave.py
import bpy, bmesh, math, os, random
from mathutils import Vector

DIR = os.path.dirname(os.path.abspath(__file__))
PALETTE = os.path.join(DIR, "Wave_Palette.png")
PREVIEW = os.environ.get("WAVE_PREVIEW", "1") == "1"

# ---------------- paleta ----------------
NCOL, NG = 16, 10
FOAM, FOAMSH, STREAK, STREAK2, RIM, DROP = 10, 11, 12, 13, 14, 15
GRAD = [(8, 84, 172), (12, 108, 192), (18, 132, 208), (26, 156, 221), (36, 177, 230), (50, 194, 237),
        (68, 208, 242), (92, 221, 247), (124, 233, 251), (162, 243, 254)]
FLAT = {FOAM: (244, 250, 255), FOAMSH: (214, 236, 250), STREAK: (206, 246, 254), STREAK2: (156, 236, 250),
        RIM: (150, 238, 251), DROP: (226, 247, 255)}

PW = 256  # largura da paleta: 0-79 degrade, 80-127 chapadas, 128-255 rampa em FAIXAS (bordas nitidas)
BAND_BASE = [0.02, 0.1, 0.19, 0.28, 0.38, 0.48, 0.58, 0.68]  # do fundo do tunel para fora
BAND_PX, BAND_LINE, BAND_LIFT = 16, 4, 0.2  # cada faixa: 12 px de base + 4 px de risco mais claro


def grad_rgb(g):
    t = min(max(g, 0.0), 1.0) * (NG - 1)
    i = min(int(t), NG - 2)
    f = t - i
    return [GRAD[i][k] * (1 - f) + GRAD[i + 1][k] * f for k in range(3)]


bpy.ops.wm.read_factory_settings(use_empty=True)
img = bpy.data.images.new("Wave_Palette", PW, 8, alpha=False)
row = []
for x in range(PW):
    if x < NG * 8:  # degrade continuo pixel a pixel (sem degraus)
        c = grad_rgb(x / (NG * 8 - 1))
    elif x < 128:
        c = FLAT[x // 8]
    else:
        b, r = divmod(x - 128, BAND_PX)
        c = grad_rgb(BAND_BASE[b] + (BAND_LIFT if r >= BAND_PX - BAND_LINE else 0.0))
    row += [c[0] / 255, c[1] / 255, c[2] / 255, 1.0]
img.pixels = row * 8
img.filepath_raw = PALETTE
img.file_format = "PNG"
img.save()


def flat(c):
    return (c * 8 + 4) / PW


def grad(g):
    g = min(max(g, 0.0), 1.0)
    return (g * (NG * 8 - 1) + .5) / PW


def band(r):
    """r 0..1 -> posicao na rampa em faixas (u por canto, interpolado: a textura desenha a borda da faixa)."""
    r = min(max(r, 0.0), 0.999)
    return (128 + r * 127 + .5) / PW


verts, faces, uvs = [], [], []


def add_face(idx, u):
    faces.append(tuple(idx))
    uvs.append(list(u) if isinstance(u, (list, tuple)) else [u] * len(idx))


def catmull(p0, p1, p2, p3, t):
    t2, t3 = t * t, t * t * t
    return tuple(.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                       + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(len(p1)))


def table(tab, x):
    """interpolacao suave (catmull) numa tabela [(x, y), ...] com x crescente."""
    if x <= tab[0][0]:
        return tab[0][1]
    if x >= tab[-1][0]:
        return tab[-1][1]
    i = max(k for k in range(len(tab) - 1) if tab[k][0] <= x)
    t = (x - tab[i][0]) / (tab[i + 1][0] - tab[i][0])
    p = [tab[max(i - 1, 0)], tab[i], tab[i + 1], tab[min(i + 2, len(tab) - 1)]]
    return catmull((p[0][1],), (p[1][1],), (p[2][1],), (p[3][1],), t)[0]


def signed_volume(vv, ff):
    vol = 0.0
    for f in ff:
        a = vv[f[0]]
        for k in range(1, len(f) - 1):
            vol += a.dot(vv[f[k]].cross(vv[f[k + 1]]))
    return vol / 6


# ---------------- perfil (plano XZ, centro da onda) ----------------
# (x, z, parte, subdivisoes ate o proximo ponto). Ordem: ponta da cauda -> costas -> crista -> labio -> tunel ->
# face concava -> saia da frente -> fundo -> volta para a cauda.
TAIL_X = -8.45
PLATE_X = 7.0   # ponta da saia na frente
# perfil da referencia (lateral): cauda longa deitada no chao, costas concavas subindo ate uma crista alta perto da
# frente, labio grosso e redondo enrolando para a frente e para baixo -> "C" aberto com o tunel concavo embaixo
PROFILE = [
    (TAIL_X, 0.04, "back", 2), (-6.95, 0.1, "back", 2), (-5.45, 0.22, "back", 2), (-3.95, 0.45, "back", 2),
    (-2.45, 0.85, "back", 2), (-0.95, 1.5, "back", 2), (0.55, 2.4, "back", 2), (1.75, 3.3, "back", 2),
    (2.8, 4.1, "back", 2), (3.7, 4.7, "back", 2), (4.5, 5.0, "lip", 2), (5.35, 4.88, "lip", 2),
    (6.1, 4.42, "lip", 2), (6.65, 3.8, "lip", 2), (6.85, 3.0, "lip", 2), (6.7, 2.25, "tube", 2),
    (6.3, 1.9, "tube", 2), (5.75, 1.95, "tube", 2), (5.1, 2.4, "tube", 2), (4.3, 3.0, "tube", 2),
    (3.55, 2.95, "face", 2), (3.32, 2.35, "face", 2), (3.28, 1.65, "face", 2), (3.42, 1.0, "face", 2),
    (3.85, 0.5, "face", 2), (4.9, 0.28, "plate", 2), (5.7, 0.17, "plate", 1), (6.4, 0.1, "plate", 1),
    (PLATE_X - 0.05, 0.05, "plate", 1), (PLATE_X, 0.0, "bottom", 1),
    (5.5, 0.0, "bottom", 1), (2.0, 0.0, "bottom", 1), (-3.0, 0.0, "bottom", 1), (-8.3, 0.0, "bottom", 1),
]
ZS = 1.12  # onda mais alta (proporcao da referencia)
PROFILE = [(x, z if part in ("plate", "bottom") else z * ZS, part, n) for (x, z, part, n) in PROFILE]


def loop_samples():
    n = len(PROFILE)
    out = []
    for i in range(n):
        p0, p1, p2, p3 = (PROFILE[(i + k) % n] for k in (-1, 0, 1, 2))
        for j in range(p1[3]):
            t = j / p1[3]
            x, z = catmull(p0[:2], p1[:2], p2[:2], p3[:2], t)
            if p1[2] == "bottom" or p2[2] == "bottom" and p1[2] != "plate":
                z = 0.0
            out.append((x, max(z, 0.0), p1[2]))
    return out


LOOP = loop_samples()
NL = len(LOOP)

# ---------------- varredura em Y (arco) ----------------
XC = 4.0       # centro para onde o perfil encolhe nas laterais (fundo do tunel)
XR, CURL_K = 3.5, 0.85  # nas pernas (|v| > ~0.36) labio e tunel recolhem para tras: ombros redondos e o C de lado
FILL_X, FILL_K = 6.2, 0.6  # nas pernas o tunel fica raso: parede interna vem para a frente (concha)
HALF_W = 4.6   # meia largura da base (saia) em Y
# altura relativa do perfil em funcao de |v| (v = y / HALF_W): topo redondo, pernas, saia achatada
HV = [(0.0, 1.0), (0.2, 0.985), (0.35, 0.94), (0.47, 0.845), (0.56, 0.71), (0.63, 0.56), (0.68, 0.42),
      (0.72, 0.29), (0.77, 0.17), (0.83, 0.09), (0.91, 0.04), (1.0, 0.0)]


def hv(v):
    return max(table(HV, abs(v)), 0.0)


def lt(v):  # encolhe a cauda nas laterais (ponta da cauda fina, vista de cima = gota)
    return max(1 - abs(v) ** 0.7, 0.0)


def lx(v):  # encolhe a frente nas laterais (borda da frente em arco, vista de cima)
    return max(1 - v * v, 0.0) ** 0.75


def sstep(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def M(x0, z0, v, inner=False):
    if inner and x0 < FILL_X:  # parede interna do tunel: funda no meio, rasa nas pernas (vista de lado = concha azul)
        x0 = x0 + (FILL_X - x0) * FILL_K * sstep(abs(v) / 0.55) * (1 - sstep((abs(v) - 0.5) / 0.25))
    if CURL_K and x0 > XR:  # recolhe o labio nas pernas (a saia, baixa, fica como esta)
        k = CURL_K * sstep((abs(v) - 0.3) / 0.35) * (1.0 if inner else sstep((z0 - 0.45) / 0.8))
        x0 = XR + (x0 - XR) * (1 - k)
    x = XC + (x0 - XC) * (lx(v) if x0 > XC else lt(v))
    return Vector((x, HALF_W * v, max(z0, 0.0) * hv(v)))


NV = 41
VS = [-1 + 2 * (k + 1) / (NV + 1) for k in range(NV)]

INNER = ("tube", "face")
# cor por amostra do perfil e faixas da face concava
arc = [0.0]
for i in range(1, NL):
    arc.append(arc[-1] + math.hypot(LOOP[i][0] - LOOP[i - 1][0], LOOP[i][1] - LOOP[i - 1][1]))
tube_start = next(i for i, s in enumerate(LOOP) if s[2] == "tube")
# faixas: do fundo do tunel ate a saia, escuro -> claro, alternando
BANDS = [0.1, 0.2, 0.13, 0.27, 0.2, 0.36, 0.28, 0.46, 0.37, 0.56, 0.47, 0.66, 0.57, 0.74, 0.66, 0.8]
BAND_W = 0.42
seg_g, seg_band = [], []
for i, (x0, z0, part) in enumerate(LOOP):
    if part == "back":
        g = 0.5 + 0.36 * z0 / 5.05
        seg_band.append(False)
    elif part == "lip":
        g = 0.86
        seg_band.append(False)
    elif part in ("tube", "face"):
        g = 0.3
        under_lip = part == "tube" and LOOP[i][0] > 5.7
        if under_lip:
            g = 0.7  # borda de baixo do labio, clara
        seg_band.append(not under_lip)
    elif part == "plate":
        g = 0.78 + 0.1 * min(max((x0 - 4.9) / 1.9, 0.0), 1.0)
        seg_band.append(False)
    else:
        g = 0.6
        seg_band.append(False)
    seg_g.append(g)

body_v = []
body_vv = []  # v de cada vertice do corpo (bandas que seguem o fluxo)
for v in VS:
    for (x0, z0, _p) in LOOP:
        body_v.append(M(x0, z0, v, _p in INNER))
        body_vv.append(v)
pole_a = len(body_v)
body_v.append(Vector((XC, -HALF_W, 0.0)))
pole_b = len(body_v)
body_v.append(Vector((XC, HALF_W, 0.0)))
body_vv += [-1.0, 1.0]
body_f, body_u = [], []


FRONT_AY, FRONT_AZ, FRONT_R = 4.3, 5.0, 1.12   # arcos aninhados vistos de frente (plano YZ)


def front_u(p):
    return band(math.hypot(p.y / FRONT_AY, p.z / FRONT_AZ) / FRONT_R)


def flow_u(i):
    """costas/lateral: faixas que correm da cauda ate a crista (linhas de v constante), meio escuro, lados claros."""
    x0 = LOOP[i % NL][0] if i < pole_a else 0.0  # leve ondulacao ao longo do comprimento (faixas curvas)
    return band(0.3 + 0.58 * min(abs(body_vv[i]) / 0.92, 1.0) ** 0.8 + 0.06 * math.sin(0.55 * x0 + 1.0))


for r in range(NV - 1):
    for s in range(NL):
        q = (s + 1) % NL
        f = (r * NL + s, r * NL + q, (r + 1) * NL + q, (r + 1) * NL + s)
        body_f.append(f)
        part = LOOP[s][2]
        if part in ("tube", "face") and seg_band[s] or part == "lip" and LOOP[s][0] > 5.6:
            body_u.append([front_u(body_v[i]) for i in f])  # arcos aninhados continuam pela frente do labio
        elif part in ("back", "lip"):
            body_u.append([flow_u(i) for i in f])
        else:
            body_u.append([grad(seg_g[s]), grad(seg_g[q]), grad(seg_g[q]), grad(seg_g[s])])
last = (NV - 1) * NL
for s in range(NL):
    q = (s + 1) % NL
    body_f.append((pole_a, q, s))
    body_u.append([grad(0.7)] * 3)
    body_f.append((pole_b, last + s, last + q))
    body_u.append([grad(0.7)] * 3)
FLIP = signed_volume(body_v, body_f) < 0
if FLIP:
    body_f = [tuple(reversed(f)) for f in body_f]
    body_u = [list(reversed(u)) for u in body_u]
print("volume do corpo", round(signed_volume(body_v, body_f), 2))
base = len(verts)
verts.extend(body_v)
for f, u in zip(body_f, body_u):
    add_face([base + i for i in f], u)
TRI_COUNT = {"corpo": 2 * (NV - 1) * NL + 2 * NL}


def count(name, n):
    TRI_COUNT[name] = TRI_COUNT.get(name, 0) + n


# ---------------- superficie do corpo como funcao (sf = posicao no perfil, v = largura) ----------------
def surf(sf, v):
    sf %= NL
    i = int(sf)
    f = sf - i
    j = (i + 1) % NL
    x0 = LOOP[i][0] * (1 - f) + LOOP[j][0] * f
    z0 = LOOP[i][1] * (1 - f) + LOOP[j][1] * f
    pa, pb = LOOP[i][2] in INNER, LOOP[j][2] in INNER
    if pa == pb:
        return M(x0, z0, v, pa)
    return M(x0, z0, v, pa) * (1 - f) + M(x0, z0, v, pb) * f


def surf_n(sf, v):
    n = (surf(sf + 0.05, v) - surf(sf - 0.05, v)).cross(surf(sf, v + 0.004) - surf(sf, v - 0.004))
    return (-n if FLIP else n).normalized()


def part_idx(name):
    return [i for i, s in enumerate(LOOP) if s[2] == name]


I_LIP, I_FACE, I_PLATE = part_idx("lip"), part_idx("face"), part_idx("plate")


# ---------------- pecas fechadas (cada uma e uma casca sem buraco) ----------------
def add_closed(sv, sf, u):
    if signed_volume(sv, sf) < 0:
        sf = [tuple(reversed(f)) for f in sf]
    b0 = len(verts)
    verts.extend(sv)
    for f in sf:
        add_face([b0 + i for i in f], u)
    return len(sf) + sum(1 for f in sf if len(f) == 4)  # triangulos


def loft(rings, pa, pb, color):
    """aneis (mesmo numero de lados) + polos nas pontas -> tubo fechado."""
    k = len(rings[0])
    sv = [p for rg in rings for p in rg]
    sf = []
    for r in range(len(rings) - 1):
        for s in range(k):
            q = (s + 1) % k
            sf.append((r * k + s, r * k + q, (r + 1) * k + q, (r + 1) * k + s))
    ia = len(sv)
    sv.append(pa)
    ib = len(sv)
    sv.append(pb)
    lr = (len(rings) - 1) * k
    for s in range(k):
        q = (s + 1) % k
        sf.append((ia, q, s))
        sf.append((ib, lr + s, lr + q))
    return add_closed(sv, sf, flat(color))


def blob(c, ax, ay, az, color=FOAM, su=12, sv_=7, taper=0.0):
    """elipsoide nos eixos ax, ay, az (vetores com comprimento); taper afina a ponta +az (gota)."""
    bmd = bmesh.new()
    bmesh.ops.create_uvsphere(bmd, u_segments=su, v_segments=sv_, radius=1.0)
    bmd.verts.index_update()
    pts = []
    for vv in bmd.verts:
        x, y, z = vv.co
        f = 1 - taper * (z + 1) / 2
        pts.append(c + ax * (x * f) + ay * (y * f) + az * z)
    fs = [tuple(vv.index for vv in f.verts) for f in bmd.faces]
    bmd.free()
    return add_closed(pts, fs, flat(color))


def frame_from(d):
    d = d.normalized()
    up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    e1 = d.cross(up).normalized()
    return d, e1, d.cross(e1).normalized()


def drop(c, d, length, radius, color=DROP, thin=0.45, su=8, sv_=6):
    """gota alongada (pilula), ponta fina para o lado d."""
    d, e1, e2 = frame_from(Vector(d))
    return blob(Vector(c), e1 * radius, e2 * radius, d * (length / 2), color, su, sv_, thin)


def smooth_path(ctrl, segs):
    n = len(ctrl)
    out = []
    for i in range(n - 1):
        p0, p1, p2, p3 = ctrl[max(i - 1, 0)], ctrl[i], ctrl[i + 1], ctrl[min(i + 2, n - 1)]
        for j in range(segs):
            out.append(catmull(p0, p1, p2, p3, j / segs))
    out.append(ctrl[-1])
    return out


def stroke(ctrl, width, color=STREAK, flatness=0.4, lift=0.03, sides=6, segs=7, shape=None):
    """pincelada/lingua deitada na superficie: caminho em (sf, v), largura afinando nas pontas."""
    path = smooth_path(ctrl, segs)
    C = [surf(sf, v) for sf, v in path]
    N = [surf_n(sf, v) for sf, v in path]
    m = len(C)
    rings = []
    for k in range(1, m - 1):
        t = k / (m - 1)
        w = width * (shape(t) if shape else math.sin(math.pi * t) ** 0.7)
        T = (C[k + 1] - C[k - 1]).normalized()
        B = T.cross(N[k]).normalized()
        Nn = B.cross(T).normalized()
        h = max(w * flatness, 0.01)
        ctr = C[k] + N[k] * (lift + h * 0.35)
        rings.append([ctr + B * (w * math.cos(2 * math.pi * a / sides)) + Nn * (h * math.sin(2 * math.pi * a / sides))
                      for a in range(sides)])
    return loft(rings, C[0] + N[0] * lift, C[-1] + N[-1] * lift, color)


def smooth01(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


# ---------------- base: borda grossa e clara em volta da saia ----------------
def rim():
    pts = []
    NR = 40
    for k in range(NR + 1):  # frente: arco de v=-1 a v=1
        v = -1 + 2 * k / NR
        v = math.copysign(abs(v) ** 0.8, v)
        pts.append(Vector((XC + (PLATE_X - XC) * lx(v), HALF_W * v, 0.0)))
    NT = 44  # cauda: s linear no comprimento -> ponta fina (losango vista de tras)
    tail = [1 - k / NT for k in range(1, NT)]  # 1 = lateral, 0 = ponta
    side_pos = [Vector((XC + (TAIL_X - XC) * (1 - s), HALF_W * s ** (1 / 0.7), 0.0)) for s in tail]
    side_neg = [Vector((p.x, -p.y, 0.0)) for p in reversed(side_pos)]
    tip = Vector((TAIL_X, 0.0, 0.0))
    pts += side_pos + [tip] + side_neg
    # suaviza um pouco (sem mexer na ponta da cauda)
    for _ in range(3):
        pts = [(pts[i - 1] + pts[i] * 2 + pts[(i + 1) % len(pts)]) / 4 for i in range(len(pts))]
    n = len(pts)
    area = sum(pts[i].x * pts[(i + 1) % n].y - pts[(i + 1) % n].x * pts[i].y for i in range(n))
    rings = []
    for i in range(n):
        tng = (pts[(i + 1) % n] - pts[i - 1]).normalized()
        out = Vector((tng.y, -tng.x, 0.0)) * (1 if area > 0 else -1)
        tipf = smooth01((pts[i].x - TAIL_X) / 3.5)  # mais fina na cauda
        rh, rv = 0.3 * (0.3 + 0.7 * tipf), 0.17 * (0.5 + 0.5 * tipf)
        ctr = pts[i] - out * (rh * 0.55 * tipf) + Vector((0, 0, rv))
        rings.append([ctr + out * (rh * math.cos(2 * math.pi * a / 6)) + Vector((0, 0, rv * math.sin(2 * math.pi * a / 6)))
                      for a in range(6)])
    k = 6
    sv = [p for rg in rings for p in rg]
    sf = []
    for r in range(n):
        r2 = (r + 1) % n
        for s in range(k):
            q = (s + 1) % k
            sf.append((r * k + s, r * k + q, r2 * k + q, r2 * k + s))
    return add_closed(sv, sf, flat(RIM))


count("borda", rim())


# ---------------- espuma: casca base + lobulos grandes ----------------
def dense_path(points, steps=10):
    out = smooth_path(points, steps)
    L = [0.0]
    for i in range(1, len(out)):
        L.append(L[-1] + math.hypot(out[i][0] - out[i - 1][0], out[i][1] - out[i - 1][1]))
    return out, L


def path_at(path, u):
    pts, L = path
    u = min(max(u, 0.0), L[-1])
    i = 0
    while i < len(L) - 2 and L[i + 1] < u:
        i += 1
    f = (u - L[i]) / max(L[i + 1] - L[i], 1e-9)
    x = pts[i][0] + (pts[i + 1][0] - pts[i][0]) * f
    z = pts[i][1] + (pts[i + 1][1] - pts[i][1]) * f
    dx, dz = pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]
    ln = math.hypot(dx, dz) or 1
    return x, z, -dz / ln, dx / ln  # ponto + normal para fora (caminho vai da cauda para o labio)


def shell(path, vlist, window, thick, color, inner=0.09, m=40):
    """casca fechada: para cada v, janela [a, b] no caminho; em cima = ponto + normal*esp, embaixo = ponto - inner."""
    rings = []
    for v in vlist:
        a, b = window(v)
        top, bot = [], []
        for k in range(m):
            u = a + (b - a) * k / (m - 1)
            x, z, nx, nz = path_at(path, u)
            t = thick(u, v, a, b)
            top.append(M(x + nx * t, z + nz * t, v))
            bot.append(M(x - nx * inner, z - nz * inner, v))
        rings.append(top + bot[::-1])
    return loft(rings, sum(rings[0], Vector()) / len(rings[0]), sum(rings[-1], Vector()) / len(rings[-1]), color)


# capa do rolo: das costas logo atras da crista, por cima do labio, ate a frente do labio
CAP = dense_path([(x, z * ZS) for x, z in [(3.0, 4.3), (3.7, 4.7), (4.5, 5.0), (5.35, 4.88), (6.1, 4.42), (6.65, 3.8)]])
CAP_L = CAP[1][-1]
CAP_VF = 0.62     # ate onde a capa desce pelas pernas do arco
CAP_T = 0.42      # espessura no meio


def cap_window(v):
    k = max(1 - (abs(v) / CAP_VF) ** 2, 0.0) ** 0.5  # pontas redondas (ombros sem quina)
    half = CAP_L / 2 * k
    return CAP_L / 2 - half, CAP_L / 2 + half


def cap_thick(u, v, a, b):
    e = (abs(v) / CAP_VF) ** 2
    ends = math.sqrt(smooth01((u - a) / 0.6)) * math.sqrt(smooth01((b - u) / 0.45))
    return CAP_T * max(1 - e, 0.0) ** 0.5 * ends


cap_v = [CAP_VF * (-1 + 2 * (k + 0.5) / 28) for k in range(28)]
count("capa", shell(CAP, cap_v, cap_window, cap_thick, FOAM, m=24))


def cap_frame(u, v, off):
    x, z, nx, nz = path_at(CAP, u)
    P = M(x + nx * off, z + nz * off, v)
    N = (M(x + nx * (off + 0.2), z + nz * (off + 0.2), v) - P).normalized()
    x1, z1, _a, _b = path_at(CAP, u - 0.08)
    x2, z2, _c, _d = path_at(CAP, u + 0.08)
    T = (M(x2, z2, v) - M(x1, z1, v)).normalized()
    W = N.cross(T).normalized()
    T = W.cross(N).normalized()
    return P, T, W, N


# lobulos grandes e lisos que se fundem (creme): bem encostados uns nos outros, alta subdivisao
LOBE_RES = (18, 10)
LOBES = [  # (fracao no caminho da capa, v, raio, empurrao para fora, esticada na largura)
    (0.42, -0.34, 0.6, 0.0, 1.25), (0.4, -0.11, 0.64, 0.02, 1.3), (0.4, 0.11, 0.64, 0.02, 1.3),
    (0.42, 0.34, 0.6, 0.0, 1.25),                                                           # crista
    (0.86, -0.44, 0.52, 0.0, 1.2), (0.88, -0.22, 0.58, 0.02, 1.25), (0.9, 0.0, 0.6, 0.03, 1.25),
    (0.88, 0.22, 0.58, 0.02, 1.25), (0.86, 0.44, 0.52, 0.0, 1.2),                           # borda da frente
    (0.6, -0.54, 0.5, 0.0, 1.15), (0.6, 0.54, 0.5, 0.0, 1.15),                              # ombros
]
for frac, v, r, push, wide in LOBES:
    P, T, W, N = cap_frame(CAP_L * frac, v, CAP_T * 0.25 + r * push)
    count("lobulos", blob(P, T * r * 1.1, W * r * wide, N * r * 0.8, FOAM, *LOBE_RES))

# escorridos descendo pelas pernas, com bolota na ponta e gotinhas grudadas na agua
SF_LIP = max(I_LIP, key=lambda i: LOOP[i][0])  # ponta da frente do labio


def stuck_drop(sf, v, r):
    """gotinha grudada na superficie (metade enterrada)."""
    N = surf_n(sf, v)
    P = surf(sf, v) + N * (r * 0.3)
    d, e1, e2 = frame_from(N)
    return blob(P, e1 * r, e2 * r * 1.25, d * r * 0.75, FOAM, 10, 6)


for sgn in (1, -1):
    path = [(SF_LIP - 2.4, sgn * 0.52), (SF_LIP - 2.0, sgn * 0.57), (SF_LIP - 1.6, sgn * 0.62)]
    count("escorridos", stroke(path, 0.3, FOAM, flatness=0.7, lift=0.04, segs=4,
                               shape=lambda t: (0.6 + 0.4 * math.sin(math.pi * t)) * (1 - 0.35 * t)))
    end = path[-1]
    N = surf_n(*end)
    count("escorridos", blob(surf(*end) + N * 0.12, Vector((0.22, 0, 0)), Vector((0, 0.22, 0)),
                             Vector((0, 0, 0.27)), FOAM, 12, 8))
    for dsf, dv, r in ((0.15, 0.1, 0.12), (-0.5, 0.06, 0.1), (0.7, 0.04, 0.09)):
        count("escorridos", stuck_drop(end[0] + dsf, sgn * (abs(end[1]) + dv), r))

# ---------------- costas: lingua de espuma da crista ate a cauda ----------------
# tubo achatado deitado no meio das costas (larga em cima, afinando ate a ponta da cauda) + bolotas em cima
SF_CREST = max(i for i in range(NL) if LOOP[i][2] == "back")
TONGUE = [(0.25, 0.0), (3.0, 0.0), (6.0, 0.0), (9.0, 0.0), (12.0, 0.0), (15.0, 0.0), (SF_CREST + 0.6, 0.0)]


def tongue_w(t):
    return 0.95 * (0.07 + 0.93 * t ** 1.4) * min(1.0, t * 14) ** 0.5


count("lingua costas", stroke(TONGUE, 1.0, FOAM, flatness=0.5, lift=0.0, sides=8, segs=4, shape=tongue_w))
for frac, r in ((0.86, 0.5), (0.7, 0.4), (0.55, 0.32), (0.06, 0.13)):
    sf = 0.25 + frac * (SF_CREST + 0.35)
    N = surf_n(sf, 0.0)
    P = surf(sf, 0.0) + N * (tongue_w(frac) * 0.5 * 0.7 + r * 0.55)
    d = (surf(sf + 0.2, 0.0) - surf(sf - 0.2, 0.0)).normalized()
    side = N.cross(d).normalized()
    count("bolotas", blob(P, d * r * 1.05, side * r * 0.95, N * r * 0.9, FOAM, 12, 7))
# pingos grudados dos lados da lingua
for frac, dv, r in ((0.62, 0.1, 0.17), (0.4, -0.085, 0.15), (0.78, -0.12, 0.19), (0.25, 0.07, 0.13)):
    count("pingos", stuck_drop(0.25 + frac * (SF_CREST + 0.35), dv, r))

# ---------------- pinceladas de brilho: ganchos "J" curvos ----------------
SF_P0 = I_PLATE[0]


def hook(t):  # grossa no corpo, afina na ponta do gancho
    return math.sin(math.pi * t) ** 0.6 * (1.15 - 0.55 * t)


for sgn in (1, -1):
    # frente (concha do tunel): sobem do chao pela perna e viram para dentro no alto
    for a, v0, w in ((1.5, 0.7, 0.28), (0.8, 0.5, 0.24)):
        count("pinceladas", stroke([(SF_P0 + a, sgn * v0), (SF_P0 + a - 1.6, sgn * (v0 - 0.04)),
                                    (SF_P0 + a - 3.2, sgn * (v0 - 0.1)), (SF_P0 + a - 3.8, sgn * (v0 - 0.16)),
                                    (SF_P0 + a - 3.3, sgn * (v0 - 0.2))], w, STREAK, flatness=0.45, segs=4,
                                   shape=hook))
    # chao da frente: arco curto
    count("pinceladas", stroke([(SF_P0 + 2.4, sgn * 0.12), (SF_P0 + 2.0, sgn * 0.26), (SF_P0 + 1.2, sgn * 0.38)],
                               0.16, STREAK2, segs=4))
    # lateral / costas: sobem da cauda para a crista e enrolam no fim (J)
    for a, v0, w in ((6, 0.84, 0.3), (10, 0.7, 0.26), (2, 0.62, 0.18)):
        count("pinceladas", stroke([(a, sgn * v0), (a + 4, sgn * (v0 - 0.02)), (a + 7, sgn * (v0 - 0.06)),
                                    (a + 8.3, sgn * (v0 - 0.12)), (a + 7.7, sgn * (v0 - 0.17))], w,
                                   STREAK if w > 0.2 else STREAK2, flatness=0.45, segs=4, shape=hook))


print("TRI por parte", {k: v for k, v in TRI_COUNT.items()})
# ---------------- malha final ----------------
me = bpy.data.meshes.new("Wave")
me.from_pydata(verts, [], faces)
mat = bpy.data.materials.new("WaveMat")
mat.use_nodes = True
nt = mat.node_tree
bsdf = next(x for x in nt.nodes if x.type == "BSDF_PRINCIPLED")
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image, tex.interpolation = img, "Linear"
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = .3
mat.use_backface_culling = True  # igual ao Roblox: face de tras some
me.materials.append(mat)
uv = me.uv_layers.new(name="UVMap")
for p, us in zip(me.polygons, uvs):
    p.use_smooth = True
    for li, u in zip(p.loop_indices, us):
        uv.data[li].uv = (u, .5)
bm = bmesh.new()
bm.from_mesh(me)
bmesh.ops.triangulate(bm, faces=bm.faces)
degen = [f for f in bm.faces if f.calc_area() < 1e-9]
bmesh.ops.delete(bm, geom=degen, context="FACES")
nonman = sum(1 for e in bm.edges if not e.is_manifold)
bm.to_mesh(me)
bm.free()
scene = bpy.context.scene
wave = bpy.data.objects.new("Wave", me)
scene.collection.objects.link(wave)
mn = Vector([min(v.co[k] for v in me.vertices) for k in range(3)])
mx = Vector([max(v.co[k] for v in me.vertices) for k in range(3)])
print("TRIANGULOS", len(me.polygons), "degeneradas removidas", len(degen), "arestas abertas", nonman)
print("DIMENSOES (Blender X,Y,Z)", [round(c, 2) for c in (mx - mn)], "min", [round(c, 2) for c in mn],
      "max", [round(c, 2) for c in mx])
bpy.ops.object.select_all(action="DESELECT")
wave.select_set(True)
bpy.context.view_layer.objects.active = wave
bpy.ops.export_scene.gltf(filepath=os.path.join(DIR, "Wave.glb"), export_format="GLB", use_selection=True)

if not PREVIEW:
    raise SystemExit
# ---------------- previas ----------------
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
scene.collection.objects.link(cam)
scene.camera = cam
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.0
sun.data.angle = math.radians(6)
sun.rotation_euler = Vector((0.55, -0.35, 0.75)).to_track_quat("Z", "Y").to_euler()
scene.collection.objects.link(sun)
bpy.ops.mesh.primitive_plane_add(size=300)
ground = bpy.data.materials.new("Grass")
ground.use_nodes = True
gb = next(x for x in ground.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
gb.inputs["Base Color"].default_value = (.09, .42, .06, 1)
gb.inputs["Roughness"].default_value = 1.0
bpy.context.object.data.materials.append(ground)
world = bpy.data.worlds.new("W")
scene.world = world
world.use_nodes = True
wn = world.node_tree
bg = next(x for x in wn.nodes if x.type == "BACKGROUND")
bg.inputs["Color"].default_value = (.06, .32, .88, 1)
bg.inputs["Strength"].default_value = 1.0
# luz ambiente mais clara/neutra que o fundo (so ilumina a onda; a camera ve o ceu azul)
amb = wn.nodes.new("ShaderNodeBackground")
amb.inputs["Color"].default_value = (.8, .9, 1.0, 1)
amb.inputs["Strength"].default_value = 0.9
lp = wn.nodes.new("ShaderNodeLightPath")
mix = wn.nodes.new("ShaderNodeMixShader")
wn.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
wn.links.new(amb.outputs[0], mix.inputs[1])
wn.links.new(bg.outputs[0], mix.inputs[2])
outn = next(x for x in wn.nodes if x.type == "OUTPUT_WORLD")
wn.links.new(mix.outputs[0], outn.inputs["Surface"])
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 1100, 700
os.makedirs(os.path.join(DIR, "preview"), exist_ok=True)
VIEWS = {  # (posicao da camera, alvo, lente)
    "lateral": ((6.0, -25, 5.6), (-0.4, 0, 2.0), 45),  # levemente de frente (vendo a boca)
    "frontal": ((24, 0.0, 3.2), (0, 0.0, 2.3), 50),
    "tras": ((6.0, 25, 5.6), (-0.4, 0, 2.0), 45),  # espelho da lateral
    "costas": ((-26, 0.0, 4.0), (0, 0.0, 1.8), 45),  # olhando pela cauda, de trás
    "tres_quartos": ((-3, -21, 11), (0.6, 0, 1.4), 40),
}
only = os.environ.get("WAVE_VIEWS")
if os.environ.get("WAVE_CAM"):  # camera extra para depurar: "x,y,z,tx,ty,tz,lente"
    c = [float(v) for v in os.environ["WAVE_CAM"].split(",")]
    VIEWS = {"debug": ((c[0], c[1], c[2]), (c[3], c[4], c[5]), c[6])}
    only = None
for name, (loc, tgt, lens) in VIEWS.items():
    if only and name not in only.split(","):
        continue
    cam.location = loc
    cam.data.lens = lens
    cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(DIR, "preview", "onda_" + name + ".png")
    bpy.ops.render.render(write_still=True)
