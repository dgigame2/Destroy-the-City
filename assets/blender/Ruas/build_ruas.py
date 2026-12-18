# Ruas únicas (StreetAsphalt / StreetWalk / StreetRunway) a partir do dump do jogo (dados/*.json).
# Rodar (reexecutável; recria Ruas.blend, export/ e prev/):
#   python gen_texturas.py      (Python do sistema, Pillow: gera textura/final/)
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --factory-startup -b -P build_ruas.py
#
# Coordenadas: 1 unidade Blender = 1 stud. Roblox (x, y, z) -> Blender (x, -z, y) (igual ao ChaoUnico).
# FBX: cena com unit scale 0.01 => o FBX sai em cm com 1 unidade = 1 cm; o importador do Roblox lê 1 cm = 1 stud.
#      Mesmo assim o inserir_ruas.luau força Size/Position pelo manifest (corrige qualquer fator de escala).
#
# Alturas (topo, studs), um nível por tipo, iguais às de hoje onde se anda:
#   Walk 0.30 > Road 0.15 > Runway 0.12 > porto 0.12 > Asphalt 0.12. Onde as placas se sobrepõem fica só a mais alta
#   (prioridade nessa ordem), o resto some (sem faces coplanares). Line (topo 0.25 hoje) vira pintura plana no piso
#   embaixo dela (perde o relevo de 0.1). Paredes só onde o vizinho é mais baixo (desce até o vizinho ou até 0).
#   AvenueFinish (sem colisão hoje, por cima de chão Lot 0.05): Avenue/AvenueJoin 0.3375, Curb 0.312, TwoWayDivider
#   0.3625 (mesmas alturas visuais de hoje, agora com colisão).
import bpy, bmesh, json, math, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
DADOS = os.path.join(HERE, "dados")
FINAL = os.path.join(HERE, "textura", "final")
EXPORT = os.path.join(HERE, "export")
PREV = os.path.join(HERE, "prev")
BLEND = os.path.join(HERE, "Ruas.blend")
MAX_TRIS = 17000  # Roblox ~21k por MeshPart; margem
MAX_EXTENT = 1600.0  # studs por eixo (MeshPart máx. 2048; margem)

ATLAS = json.load(open(os.path.join(FINAL, "atlas.json")))
P = ATLAS["period"]


def load(name):
    return json.load(open(os.path.join(DADOS, name + ".json")))


roads, walks, lines, asphalt, runway, finish = (load(n) for n in ("roads", "walks", "lines", "asphalt", "runway", "avenuefinish"))
vazios = load("vazios")
gx0, gz0, gx1, gz1 = vazios["grid"]["harbor"]
# área do porto = vazios "so_submerso" dentro da bacia do porto (a faixa da borda sul, z > 1060, é mar: fica fora)
port = [r for r in vazios["so_submerso"] if r[3] <= 1021]

# ---------------- base (piso) ----------------
NONE, LOT, PORT, RUNWAY, ROAD, WALK = 0, 1, 2, 3, 4, 5
HEIGHT = np.array([0.0, 0.12, 0.12, 0.12, 0.15, 0.30])
MESH = {LOT: "StreetAsphalt", ROAD: "StreetAsphalt", PORT: "StreetRunway", RUNWAY: "StreetRunway", WALK: "StreetWalk"}
FLOOR_REGION = {LOT: "lot", ROAD: "road", PORT: "port", RUNWAY: "runway"}
WHITE, YELLOW = 1, 2


def rect(p):
    x, _, z = p["pos"]
    sx, _, sz = p["size"]
    assert p.get("rotY", 0) == 0
    return (x - sx / 2, z - sz / 2, x + sx / 2, z + sz / 2)


base_rects = [(rect(p), LOT) for p in asphalt] + [((r[0], r[1], r[2], r[3]), PORT) for r in port]
base_rects += [(rect(p), RUNWAY) for p in runway] + [(rect(p), ROAD) for p in roads] + [(rect(p), WALK) for p in walks]
paint_rects = [(rect(p), YELLOW if tuple(p["color"]) == (236, 196, 70) else WHITE) for p in lines]
for p in lines:
    assert tuple(p["color"]) in ((250, 248, 240), (236, 196, 70)), p["color"]


def q(v):
    return round(v, 3)


xs, zs = set(), set()
for (x0, z0, x1, z1), _ in base_rects + paint_rects:
    xs.update((q(x0), q(x1)))
    zs.update((q(z0), q(z1)))
lo_x, hi_x, lo_z, hi_z = min(xs), max(xs), min(zs), max(zs)
xs.update(float(k * P) for k in range(math.ceil(lo_x / P), math.floor(hi_x / P) + 1))
zs.update(float(k * P) for k in range(math.ceil(lo_z / P), math.floor(hi_z / P) + 1))
xs, zs = np.array(sorted(xs)), np.array(sorted(zs))
nx, nz = len(xs) - 1, len(zs) - 1
print(f"grade comprimida {nx} x {nz}")

base = np.zeros((nz, nx), np.int8)
for (x0, z0, x1, z1), lab in base_rects:
    i0, i1 = np.searchsorted(xs, q(x0)), np.searchsorted(xs, q(x1))
    j0, j1 = np.searchsorted(zs, q(z0)), np.searchsorted(zs, q(z1))
    sl = base[j0:j1, i0:i1]
    np.maximum(sl, lab, out=sl)
paint = np.zeros((nz, nx), np.int8)
for (x0, z0, x1, z1), col in paint_rects:
    i0, i1 = np.searchsorted(xs, q(x0)), np.searchsorted(xs, q(x1))
    j0, j1 = np.searchsorted(zs, q(z0)), np.searchsorted(zs, q(z1))
    paint[j0:j1, i0:i1] = col
paint[(base == NONE) | (base == WALK)] = 0  # faixa embaixo da calçada some; faixa fora do piso some

# ---------------- faces ----------------
faces = {"StreetAsphalt": [], "StreetWalk": [], "StreetRunway": []}  # (pts roblox [(x,y,z)], uvs [(u,v)])


def floor_uvs(mesh, key, pts):
    """UV de um polígono plano (pts roblox) totalmente dentro de 1 tile de P studs (ou cor sólida / repetição)."""
    meta = ATLAS[mesh]
    if mesh == "StreetWalk":
        w = meta["wrap"]
        return [(x / w, -z / w) for x, _, z in pts]
    u0, v0, u1, v1 = meta[key]
    if u0 == u1:  # cor sólida
        return [(u0, v0)] * len(pts)
    cx = sum(p[0] for p in pts) / len(pts)
    cz = sum(p[2] for p in pts) / len(pts)
    tx, tz = math.floor(cx / P) * P, math.floor(cz / P) * P
    out = []
    for x, _, z in pts:
        lx = min(1.0, max(0.0, (x - tx) / P))
        lz = min(1.0, max(0.0, (z - tz) / P))
        out.append((u0 + lx * (u1 - u0), v1 - lz * (v1 - v0)))
    return out


def wall_uvs(mesh, pts):
    meta = ATLAS[mesh]
    if mesh == "StreetWalk":
        w = meta["wrap"]
        return [((x + z) / w, y / w) for x, y, z in pts]
    u0, v0, u1, v1 = meta["road" if mesh == "StreetAsphalt" else "runway"]
    return [((u0 + u1) / 2, (v0 + v1) / 2)] * len(pts)


# Buraco da safe zone: nenhuma rua dentro do círculo (domo + Plaza redonda). Corte limpo: faces que cruzam a borda
# são recortadas (polígono de HOLE_SEGS lados inscrito no círculo), não apagadas inteiras. HOLE = None desliga.
HOLE = None  # ex.: (-306.0, -235.5, 150.0) = centro x, z e raio. Desde a LayoutVersion 17 a planta já não tem rua na safe zone
HOLE_SEGS = 128
removed = {"floors": 0.0, "walls": 0}
if HOLE:
    _hx, _hz, _hr = HOLE
    HOLE_POLY = [(_hx + _hr * math.cos(2 * math.pi * k / HOLE_SEGS), _hz + _hr * math.sin(2 * math.pi * k / HOLE_SEGS))
                 for k in range(HOLE_SEGS)]
    HOLE_EDGES = []
    for k in range(HOLE_SEGS):
        (px, pz), (qx, qz) = HOLE_POLY[k], HOLE_POLY[(k + 1) % HOLE_SEGS]
        sgn = 1 if (qx - px) * (_hz - pz) - (qz - pz) * (_hx - px) > 0 else -1

        def f(pt, px=px, pz=pz, qx=qx, qz=qz, sgn=sgn):  # >= 0 do lado de dentro desta aresta
            return sgn * ((qx - px) * (pt[1] - pz) - (qz - pz) * (pt[0] - px))

        HOLE_EDGES.append(f)


def clip_f(poly, f, keep_inside):
    out = []
    n = len(poly)
    for k in range(n):
        a, b = poly[k], poly[(k + 1) % n]
        fa, fb = f(a), f(b)
        ina, inb = (fa >= 0) == keep_inside, (fb >= 0) == keep_inside
        if ina:
            out.append(a)
        if ina != inb:
            t = fa / (fa - fb)
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def poly_area(poly):
    return abs(sum(poly[k][0] * poly[(k + 1) % len(poly)][1] - poly[(k + 1) % len(poly)][0] * poly[k][1]
                   for k in range(len(poly)))) / 2


def minus_hole(poly):
    """polígono convexo (x,z) menos o círculo -> pedaços convexos sem sobreposição."""
    if not HOLE:
        return [poly]
    if (max(p[0] for p in poly) <= _hx - _hr or min(p[0] for p in poly) >= _hx + _hr
            or max(p[1] for p in poly) <= _hz - _hr or min(p[1] for p in poly) >= _hz + _hr):
        return [poly]
    out, rest = [], poly
    for f in HOLE_EDGES:
        piece = clip_f(rest, f, False)
        if len(piece) >= 3 and poly_area(piece) > 1e-4:
            out.append(piece)
        rest = clip_f(rest, f, True)
        if len(rest) < 3:
            break
    removed["floors"] += poly_area(poly) - sum(poly_area(p) for p in out)
    return out


def add_floor(mesh, key, pts):
    y = pts[0][1]
    for piece in minus_hole([(x, z) for x, _, z in pts]):
        piece = [(x, y, z) for x, z in piece]
        faces[mesh].append((piece, floor_uvs(mesh, key, piece), (0, 1, 0)))


def add_wall(mesh, a, b, y0, y1, normal):
    segs = [(0.0, 1.0)]
    if HOLE:
        t0, t1 = 0.0, 1.0  # trecho do segmento dentro do polígono do buraco (Cyrus-Beck)
        for f in HOLE_EDGES:
            fa, fb = f(a), f(b)
            if fa < 0 and fb < 0:
                t0, t1 = 1.0, 0.0
                break
            if (fa < 0) != (fb < 0):
                t = fa / (fa - fb)
                if fa < 0:
                    t0 = max(t0, t)
                else:
                    t1 = min(t1, t)
        if t1 - t0 > 1e-6:
            removed["walls"] += 1
            segs = [s for s in ((0.0, t0), (t1, 1.0)) if s[1] - s[0] > 1e-6]
    for s0, s1 in segs:
        pa = (a[0] + (b[0] - a[0]) * s0, a[1] + (b[1] - a[1]) * s0)
        pb = (a[0] + (b[0] - a[0]) * s1, a[1] + (b[1] - a[1]) * s1)
        pts = [(pa[0], y0, pa[1]), (pb[0], y0, pb[1]), (pb[0], y1, pb[1]), (pa[0], y1, pa[1])]
        faces[mesh].append((pts, wall_uvs(mesh, pts), normal))


# topos: runs por linha (corta na grade de P para pisos do atlas), juntando linhas iguais
key = base.astype(np.int16) * 3 + paint
on_period_x = np.isclose(np.mod(xs[:-1], P), 0)
on_period_z = np.isclose(np.mod(zs[:-1], P), 0)
open_runs = {}


def close_run(run, j_end):
    (i0, i1, k), j0 = run
    b, pnt = divmod(k, 3)
    mesh = MESH[b]
    y = float(HEIGHT[b])
    x0, x1, z0, z1 = xs[i0], xs[i1], zs[j0], zs[j_end]
    pts = [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)]
    region = "white" if pnt == WHITE else "yellow" if pnt == YELLOW else FLOOR_REGION.get(b)
    add_floor(mesh, region, pts)


for j in range(nz):
    row = key[j]
    cut = np.empty(nx, bool)
    cut[0] = True
    cut[1:] = row[1:] != row[:-1]
    cut |= on_period_x & (row // 3 != WALK)
    starts = np.flatnonzero(cut)
    ends = np.append(starts[1:], nx)
    zbreak = on_period_z[j]
    now = {}
    for s, e in zip(starts.tolist(), ends.tolist()):
        k = int(row[s])
        if k // 3 == NONE:
            continue
        rk = (s, e, k)
        if rk in open_runs and not (zbreak and k // 3 != WALK):
            now[rk] = open_runs.pop(rk)
        else:
            now[rk] = j
    for rk, j0 in open_runs.items():
        close_run((rk, j0), j)
    open_runs = now
for rk, j0 in open_runs.items():
    close_run((rk, j0), nz)

# paredes: entre células de alturas diferentes, na célula mais alta, descendo até o vizinho
H = HEIGHT[base]
Hp = np.pad(H, 1)
Bp = np.pad(base, 1)


def walls_axis(hA, hB, bA, coord_line, spans, make):
    """hA: altura do lado dono (n_lines x n_cells); gera segmentos juntando células seguidas iguais."""
    for li in range(hA.shape[0]):
        diff = hA[li] > hB[li] + 1e-6
        if not diff.any():
            continue
        idx = np.flatnonzero(diff)
        s = idx[0]
        prev = idx[0]
        sig = (hA[li][s], hB[li][s], bA[li][s])
        for i in list(idx[1:]) + [None]:
            nsig = None if i is None else (hA[li][i], hB[li][i], bA[li][i])
            if i is not None and i == prev + 1 and nsig == sig:
                prev = i
                continue
            make(li, s, prev + 1, sig)
            if i is not None:
                s, prev, sig = i, i, nsig


# fronteiras verticais em x: linha i (0..nx) entre coluna i-1 e i
hl, hr = Hp[1:-1, :-1], Hp[1:-1, 1:]  # (nz, nx+1)
bl, br = Bp[1:-1, :-1], Bp[1:-1, 1:]


def mk_x_left(i, j0, j1, sig):  # dono à esquerda, normal +x
    ha, hb, b = sig
    x = xs[i]
    add_wall(MESH[int(b)], (x, zs[j0]), (x, zs[j1]), float(hb), float(ha), (1, 0, 0))


def mk_x_right(i, j0, j1, sig):  # dono à direita, normal -x
    ha, hb, b = sig
    x = xs[i]
    add_wall(MESH[int(b)], (x, zs[j0]), (x, zs[j1]), float(hb), float(ha), (-1, 0, 0))


walls_axis(hl.T, hr.T, bl.T, xs, zs, mk_x_left)
walls_axis(hr.T, hl.T, br.T, xs, zs, mk_x_right)
ht, hbm = Hp[:-1, 1:-1], Hp[1:, 1:-1]  # (nz+1, nx) cima (z menor) / baixo
bt, bbm = Bp[:-1, 1:-1], Bp[1:, 1:-1]


def mk_z_top(j, i0, i1, sig):  # dono em z menor, normal +z
    ha, hb, b = sig
    z = zs[j]
    add_wall(MESH[int(b)], (xs[i0], z), (xs[i1], z), float(hb), float(ha), (0, 0, 1))


def mk_z_bot(j, i0, i1, sig):
    ha, hb, b = sig
    z = zs[j]
    add_wall(MESH[int(b)], (xs[i0], z), (xs[i1], z), float(hb), float(ha), (0, 0, -1))


walls_axis(ht, hbm, bt, zs, xs, mk_z_top)
walls_axis(hbm, ht, bbm, zs, xs, mk_z_bot)

# ---------------- AvenueFinish (giradas) ----------------


def corners(p):
    x, _, z = p["pos"]
    w, l = p["size"][0], p["size"][2]
    t = math.radians(p["rotY"])
    c, s = math.cos(t), math.sin(t)
    out = []
    for lx, lz in ((-w / 2, -l / 2), (w / 2, -l / 2), (w / 2, l / 2), (-w / 2, l / 2)):
        out.append((x + lx * c + lz * s, z - lx * s + lz * c))
    return out


def clip(poly, axis, val, keep_greater):
    out = []
    n = len(poly)
    for k in range(n):
        a, b = poly[k], poly[(k + 1) % n]
        ina = (a[axis] >= val) if keep_greater else (a[axis] <= val)
        inb = (b[axis] >= val) if keep_greater else (b[axis] <= val)
        if ina:
            out.append(a)
        if ina != inb:
            t = (val - a[axis]) / (b[axis] - a[axis])
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def area2(poly):
    return sum(poly[k][0] * poly[(k + 1) % len(poly)][1] - poly[(k + 1) % len(poly)][0] * poly[k][1] for k in range(len(poly)))


def add_clipped(mesh, region, poly, y):
    """polígono convexo (x,z) cortado na grade de P studs -> pisos com UV no tile."""
    mnx, mxx = min(p[0] for p in poly), max(p[0] for p in poly)
    mnz, mxz = min(p[1] for p in poly), max(p[1] for p in poly)
    for tx in range(math.floor(mnx / P), math.floor(mxx / P) + 1):
        for tz in range(math.floor(mnz / P), math.floor(mxz / P) + 1):
            c = poly
            for axis, val, g in ((0, tx * P, True), (0, (tx + 1) * P, False), (1, tz * P, True), (1, (tz + 1) * P, False)):
                c = clip(c, axis, val, g)
                if len(c) < 3:
                    break
            if len(c) >= 3 and abs(area2(c)) > 1e-4:
                add_floor(mesh, region, [(x, y, z) for x, z in c])


def top_of(p):
    if p.get("shape") == "Cylinder":
        return p["pos"][1] + p["size"][0] / 2
    return p["pos"][1] + p["size"][1] / 2


finish_count = {}
for p in finish:
    n = p["name"]
    finish_count[n] = finish_count.get(n, 0) + 1
    y = top_of(p)
    if n == "AvenueJoin":
        r = p["size"][1] / 2
        cx, cz = p["pos"][0], p["pos"][2]
        disk = [(cx + r * math.cos(2 * math.pi * k / 24), cz + r * math.sin(2 * math.pi * k / 24)) for k in range(24)]
        add_clipped("StreetAsphalt", "road", disk, y)
        for k in range(24):  # borda do disco: sem ela a ponta da avenida fica aberta sobre a rua (costura escura)
            a, b = disk[k], disk[(k + 1) % 24]
            add_wall("StreetAsphalt", a, b, 0.0, y, ((a[0] + b[0]) / 2 - cx, 0, (a[1] + b[1]) / 2 - cz))
        continue
    poly = corners(p)
    if n == "Avenue":
        add_clipped("StreetAsphalt", "road", poly, y)
        cx, cz = p["pos"][0], p["pos"][2]
        for k in range(4):  # 4 lados (pontas também: a avenida 0.3375 fica acima da rua 0.15), normal para fora
            a, b = poly[k], poly[(k + 1) % 4]
            add_wall("StreetAsphalt", a, b, 0.0, y, ((a[0] + b[0]) / 2 - cx, 0, (a[1] + b[1]) / 2 - cz))
    elif n == "TwoWayDivider":
        add_floor("StreetAsphalt", "white", [(x, y, z) for x, z in poly])
    elif n == "Curb":
        add_floor("StreetWalk", None, [(x, y, z) for x, z in poly])
        for k in range(4):
            a, b = poly[k], poly[(k + 1) % 4]
            o = poly[(k + 2) % 4]
            mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            add_wall("StreetWalk", a, b, 0.0, y, (mx - o[0], 0, mz - o[1]))
    else:
        raise RuntimeError("AvenueFinish desconhecido: " + n)

# ---------------- blocos ----------------


def tris(fs):
    return sum(len(f[0]) - 2 for f in fs)


def split(fs):
    cen = np.array([[sum(p[0] for p in f[0]) / len(f[0]), sum(p[2] for p in f[0]) / len(f[0])] for f in fs])
    mn, mx = cen.min(0), cen.max(0)
    ext = np.array([max(p[0] for f in fs for p in f[0]) - min(p[0] for f in fs for p in f[0]),
                    max(p[2] for f in fs for p in f[0]) - min(p[2] for f in fs for p in f[0])])
    if tris(fs) <= MAX_TRIS and ext.max() <= MAX_EXTENT:
        return [fs]
    axis = int(np.argmax(mx - mn))
    med = float(np.median(cen[:, axis]))
    a = [f for f, c in zip(fs, cen) if c[axis] < med]
    b = [f for f, c in zip(fs, cen) if c[axis] >= med]
    if not a or not b:
        half = len(fs) // 2
        order = np.argsort(cen[:, axis])
        a = [fs[i] for i in order[:half]]
        b = [fs[i] for i in order[half:]]
    return split(a) + split(b)


# ---------------- Blender ----------------
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 0.01  # 1 unidade = 1 cm no FBX = 1 stud no Roblox


def to_bl(p):
    return (p[0], -p[2], p[1])


def material(mesh):
    m = bpy.data.materials.new(mesh + "_Mat")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(FINAL, ATLAS[mesh]["png"]))
    tex.interpolation = "Linear"
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.9
    return m


skipped = [0]
col = bpy.data.collections.new("Ruas")
scene.collection.children.link(col)
os.makedirs(EXPORT, exist_ok=True)
for f in os.listdir(EXPORT):
    if f.endswith(".fbx"):
        os.remove(os.path.join(EXPORT, f))
manifest = {"scale_note": "1 unidade Blender = 1 stud; FBX em cm (unit scale 0.01) => 1 stud por unidade no Roblox",
            "folder": {"name": "Streets", "BakedMap": "GardenVillage", "BakedScale": 1.414, "StreetsLayoutVersion": 17},
            "textures": {k: ATLAS[k]["png"] for k in faces}, "colors": {k: ATLAS[k]["color"] for k in faces},
            "replaced": {"Road": len(roads), "Walk": len(walks), "Line": len(lines), "Asphalt": len(asphalt),
                         "Runway": len(runway), "AvenueFinish": finish_count, "PortRects": len(port)},
            "blocks": []}

for mesh_name, fs in faces.items():
    if not fs:  # tipo sem nenhuma face (ex.: tudo dentro do buraco) -> sem bloco
        continue
    mat = material(mesh_name)
    blocks = [b for b in split(fs) if b]
    blocks.sort(key=lambda b: (round(np.mean([p[2] for f in b for p in f[0]]) / 200), np.mean([p[0] for f in b for p in f[0]])))
    for n, bfs in enumerate(blocks, 1):
        name = f"{mesh_name}_{n}"
        allp = [p for f in bfs for p in f[0]]
        mn = [min(p[k] for p in allp) for k in range(3)]
        mx = [max(p[k] for p in allp) for k in range(3)]
        cen = [(mn[k] + mx[k]) / 2 for k in range(3)]
        bm = bmesh.new()
        uvl = bm.loops.layers.uv.new("UVMap")
        vmap = {}

        def vert(p):
            k = (round(p[0], 3), round(p[1], 4), round(p[2], 3))
            v = vmap.get(k)
            if v is None:
                v = bm.verts.new(to_bl((p[0] - cen[0], p[1] - cen[1], p[2] - cen[2])))
                vmap[k] = v
            return v

        for pts, uvs, nrm in bfs:
            # sentido: normal (roblox) -> blender; inverte se a face olhar para o outro lado
            bp = [to_bl(p) for p in pts]
            nx_ = ny_ = nz_ = 0.0
            for k in range(len(bp)):
                a, b = bp[k], bp[(k + 1) % len(bp)]
                nx_ += (a[1] - b[1]) * (a[2] + b[2])
                ny_ += (a[2] - b[2]) * (a[0] + b[0])
                nz_ += (a[0] - b[0]) * (a[1] + b[1])
            want = to_bl(nrm)
            if nx_ * want[0] + ny_ * want[1] + nz_ * want[2] < 0:
                pts, uvs = pts[::-1], uvs[::-1]
            vs = [vert(p) for p in pts]
            if len(set(vs)) < 3:
                continue
            try:
                face = bm.faces.new(vs)
            except ValueError:  # face duplicada (ex.: curb sobre curb) -> ignora
                skipped[0] += 1
                continue
            for loop, uv in zip(face.loops, uvs):
                loop[uvl].uv = uv
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        ob.location = to_bl(cen)
        col.objects.link(ob)
        ntri = sum(len(p.vertices) - 2 for p in me.polygons)
        assert ntri <= MAX_TRIS + 500, (name, ntri)
        # export
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        fbx = os.path.join(EXPORT, name + ".fbx")
        bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                                 global_scale=1.0, apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                                 use_mesh_modifiers=True, mesh_smooth_type="FACE", use_triangles=True,
                                 path_mode="STRIP", embed_textures=False, bake_anim=False)
        manifest["blocks"].append({"name": name, "type": mesh_name, "fbx": "export/" + name + ".fbx", "tris": ntri,
                                   "center": [round(c, 4) for c in cen],
                                   "size": [round(mx[k] - mn[k], 4) for k in range(3)]})
        print(name, ntri, "tris", [round(mx[k] - mn[k], 1) for k in range(3)])

with open(os.path.join(HERE, "manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)

# inserir_ruas.luau: monta Workspace.BakedMap.Streets depois do upload (a tabela BLOCKS sai do manifest)
blocks_lua = "\n".join(
    f'\t{{ name = "{b["name"]}", kind = "{b["type"]}", center = Vector3.new({b["center"][0]}, {b["center"][1]}, {b["center"][2]}), '
    f'size = Vector3.new({b["size"][0]}, {b["size"][1]}, {b["size"][2]}) }},' for b in manifest["blocks"])
colors_lua = "\n".join(f"\t{k} = Color3.fromRGB({c[0]}, {c[1]}, {c[2]})," for k, c in manifest["colors"].items())
with open(os.path.join(HERE, "inserir_ruas.template.luau")) as f:
    lua = f.read().replace("--@BLOCKS@", blocks_lua).replace("--@COLORS@", colors_lua)
with open(os.path.join(HERE, "inserir_ruas.luau"), "w") as f:
    f.write(lua)

# ---------------- prints ----------------
os.makedirs(PREV, exist_ok=True)
ground = bpy.data.meshes.new("PrevGround")
gb = bmesh.new()
for x, y in ((-1300, -1150), (1300, -1150), (1300, 1150), (-1300, 1150)):
    gb.verts.new((x, y, 0.05))
gb.faces.new(gb.verts)
gb.to_mesh(ground)
gb.free()
gm = bpy.data.materials.new("PrevGrass")
gm.diffuse_color = (0.18, 0.35, 0.12, 1)
ground.materials.append(gm)
gob = bpy.data.objects.new("PrevGround (só print)", ground)
scene.collection.objects.link(gob)

scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "TEXTURE"
scene.render.film_transparent = False
world = bpy.data.worlds.new("W")
world.color = (0.55, 0.7, 0.9)
scene.world = world
scene.view_settings.view_transform = "Standard"


def shot(name, loc, rot, ortho=None, res=(1600, 1400)):
    cam = bpy.data.cameras.new(name)
    cam.clip_start, cam.clip_end = 0.5, 10000
    if ortho:
        cam.type = "ORTHO"
        cam.ortho_scale = ortho
    else:
        cam.lens = 35
    co = bpy.data.objects.new(name, cam)
    scene.collection.objects.link(co)
    co.location = loc
    co.rotation_euler = [math.radians(a) for a in rot]
    scene.camera = co
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = os.path.join(PREV, name + ".png")
    bpy.ops.render.render(write_still=True)


shot("cima_mapa", (0, 0, 3000), (0, 0, 0), ortho=2600)
shot("cima_zoom_avenida", (80, 525, 500), (0, 0, 0), ortho=160)  # roblox (80, -525)
shot("tres_quartos", (-400, 1200, 160), (78, 0, 200))  # roblox (-400, ?, -1200) olhando a cidade
shot("tres_quartos_perto", (40, 470, 12), (75, 0, 210))
if HOLE:  # buraco da safe zone visto do sul (roblox z maior)
    shot("tres_quartos_safezone", (_hx, -_hz - 330, 140), (65, 0, 0))
bpy.ops.wm.save_as_mainfile(filepath=BLEND)
print("OK faces duplicadas ignoradas", skipped[0], "buraco: area removida", round(removed["floors"]), "paredes cortadas", removed["walls"], {k: len([b for b in manifest["blocks"] if b["type"] == k]) for k in faces},
      {k: sum(b["tris"] for b in manifest["blocks"] if b["type"] == k) for k in faces})
