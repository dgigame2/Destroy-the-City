# Chão único do GardenVillage (escala do Run 1.414), a partir de grid_export.txt (exportado do Studio:
# CityWorld.layout + CityTerrain, LayoutVersion 16). Rodar:
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --factory-startup --background --python build_chao_unico.py
# Saída (nesta pasta): ChaoUnico.blend, export/ChaoUnico_<col><lin>.fbx/.glb, ChaoGrama.png, manifest.json, prev/*.png
#
# Coordenadas: 1 unidade Blender = 1 stud. Roblox (x, y, z) -> Blender (x, -z, y).
# O que entra: chão base (Lot/Wild/Sand/Meadow/Base/Slope + campo de fora + baía/inlet como depressão).
# O que NÃO entra: ruas, calçadas, asfalto, pista, praça, Bank, SafeZone, água, espuma, cais, prédios.
# Embaixo das peças por cima (rua/calçada/praça) o chão fica em 0.05 (escondido por elas).

import bpy, bmesh, json, math, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "export")
PREV = os.path.join(HERE, "prev")
os.makedirs(OUT, exist_ok=True)
os.makedirs(PREV, exist_ok=True)

# ---------------- dados ----------------
sec = {}
GRID = os.environ.get("CHAO_GRID", "grid_export_v17.txt")  # v16: grid_export.txt (saída antiga em v16/)
for line in open(os.path.join(HERE, GRID), encoding="utf8").read().split("\n"):
    if line:
        sec[line[0]] = line[2:]
J = json.loads(sec["J"])
W, D, C = J["Width"], J["Depth"], J["Cell"]
HX, HZ = W * C / 2, D * C / 2  # 1290, 1119
HV = J["HeightValues"]
LOT = J["Heights"]["Lot"]  # 0.05
SAND = J["Heights"]["Sand"]  # 0.1
WATER_FLOOR = -1.0  # topo da Base embaixo do rio (Water -0.6 - SunkLayer 0.4)
DEEP = -J["BaseDepth"]  # -18: fundo do inlet/baía (igual à Base atual)
EXT = 2000  # campo de fora: 2000 studs além da grade (= 1º anel de SeaTile do outerSea)
XMIN, XMAX, ZMIN, ZMAX = -HX - EXT, HX + EXT, -HZ - EXT, HZ + EXT  # ±3290, ±3119
XCUTS = [XMIN, -1645.0, 0.0, 1645.0, XMAX]  # blocos <= 1645 x 1560 (limite de peça 2048)
ZCUTS = [ZMIN, -1559.0, 0.0, 1560.0, ZMAX]
TILE = 24.0  # studs por repetição da textura


def rects(key):
    s = sec.get(key, "")
    return [tuple(float(v) for v in r.split(",")) for r in s.split(";") if r]


H = np.full((D, W), LOT, dtype=np.float64)
CLS = np.zeros((D, W), dtype=np.int8)  # 0 grama, 1 areia, 2 mato, 3 fundo d'água
for x0, z0, x1, z1, k in rects("H"):
    H[int(z0):int(z1), int(x0):int(x1)] = HV[int(k)]
for x0, z0, x1, z1 in rects("S"):
    H[int(z0):int(z1), int(x0):int(x1)] = SAND
    CLS[int(z0):int(z1), int(x0):int(x1)] = 1
for x0, z0, x1, z1 in rects("D"):
    CLS[int(z0):int(z1), int(x0):int(x1)] = 2
for x0, z0, x1, z1, k in rects("Q"):
    H[int(z0):int(z1), int(x0):int(x1)] = WATER_FLOOR
    CLS[int(z0):int(z1), int(x0):int(x1)] = 3
for x0, z0, x1, z1 in rects("I"):
    H[int(z0):int(z1), int(x0):int(x1)] = DEEP
    CLS[int(z0):int(z1), int(x0):int(x1)] = 3

# cantos por célula: [c00 (x,z), c10 (x+1,z), c01 (x,z+1), c11 (x+1,z+1)]
CORN = np.repeat(H[:, :, None], 4, axis=2)
ramps = 0
for cx, cz, fx, fz, lo, hi, dx, dz in rects("R"):
    ix0 = int(round((cx - fx / 2 + HX) / C)); ix1 = int(round((cx + fx / 2 + HX) / C))
    iz0 = int(round((cz - fz / 2 + HZ) / C)); iz1 = int(round((cz + fz / 2 + HZ) / C))
    for iz in range(iz0, iz1):
        for ix in range(ix0, ix1):
            c = [lo, lo, lo, lo]
            if dz > 0: c[2] = c[3] = hi
            elif dz < 0: c[0] = c[1] = hi
            elif dx > 0: c[1] = c[3] = hi
            else: c[0] = c[2] = hi
            CORN[iz, ix] = c
            ramps += 1

# ---------------- geometria ----------------
verts, vkey = [], {}


def V(x, z, h):
    """vértice em coordenadas Roblox (x, z) e altura h; deduplica pela posição"""
    k = (round(x * 100), round(z * 100), round(h * 1000))
    i = vkey.get(k)
    if i is None:
        i = len(verts)
        vkey[k] = i
        verts.append((x, -z, h))
    return i


def GV(ix, iz, h):
    return V(ix * C - HX, iz * C - HZ, h)


faces, fmat = [], []  # mat: 0 topo, 1 parede de grama, 2 parede de terra (água), 3 fundo
def face(idx, mat):
    out = []
    for i in idx:
        if not out or out[-1] != i:
            out.append(i)
    if len(out) > 1 and out[0] == out[-1]:
        out.pop()
    if len(set(out)) >= 3:
        faces.append(out)
        fmat.append(mat)


# topos
for iz in range(D):
    for ix in range(W):
        c = CORN[iz, ix]
        m = 3 if CLS[iz, ix] == 3 else 0
        face([GV(ix, iz, c[0]), GV(ix, iz + 1, c[2]), GV(ix + 1, iz + 1, c[3]), GV(ix + 1, iz, c[1])], m)


def wall_mat(a, b):
    return 2 if (CLS[a] == 3 or CLS[b] == 3) else 1


# paredes entre vizinhas (x) e (z)
for iz in range(D):
    for ix in range(W - 1):
        L, R = CORN[iz, ix], CORN[iz, ix + 1]
        if abs(L[1] - R[0]) > 1e-6 or abs(L[3] - R[2]) > 1e-6:
            face([GV(ix + 1, iz, L[1]), GV(ix + 1, iz, R[0]), GV(ix + 1, iz + 1, R[2]), GV(ix + 1, iz + 1, L[3])],
                 wall_mat((iz, ix), (iz, ix + 1)))
for iz in range(D - 1):
    for ix in range(W):
        A, B = CORN[iz, ix], CORN[iz + 1, ix]
        if abs(A[2] - B[0]) > 1e-6 or abs(A[3] - B[1]) > 1e-6:
            face([GV(ix, iz + 1, A[2]), GV(ix + 1, iz + 1, A[3]), GV(ix + 1, iz + 1, B[1]), GV(ix, iz + 1, B[0])],
                 wall_mat((iz, ix), (iz + 1, ix)))

# borda da grade: célula fora da altura do campo (0.05) ganha parede até o campo
port = J["Harbor"]
def outside_h(ix_edge, side):
    # sul, colunas do porto: continua na baía (fundo -18)
    return DEEP if side == "S" and port[0] <= ix_edge < port[2] else LOT
for ix in range(W):
    for iz, side, a, b in ((0, "N", 0, 1), (D - 1, "S", 2, 3)):
        c, o = CORN[iz, ix], outside_h(ix, side)
        zz = iz if side == "N" else iz + 1
        if abs(c[a] - o) > 1e-6 or abs(c[b] - o) > 1e-6:
            face([GV(ix, zz, o), GV(ix + 1, zz, o), GV(ix + 1, zz, c[b]), GV(ix, zz, c[a])], 1)
for iz in range(D):
    for ix, side, a, b in ((0, "W", 0, 2), (W - 1, "E", 1, 3)):
        c = CORN[iz, ix]
        xx = ix if side == "W" else ix + 1
        if abs(c[a] - LOT) > 1e-6 or abs(c[b] - LOT) > 1e-6:
            face([GV(xx, iz, LOT), GV(xx, iz + 1, LOT), GV(xx, iz + 1, c[b]), GV(xx, iz, c[a])], 1)


# campo de fora: 4 faixas (N, W, E, S com a baía) costuradas nos vértices da borda da grade
def border(ix0, ix1, iz, h=LOT):
    step = 1 if ix1 >= ix0 else -1
    return [GV(ix, iz, h) for ix in range(ix0, ix1 + step, step)]


def borderz(ixc, iz0, iz1, h=LOT):
    step = 1 if iz1 >= iz0 else -1
    return [GV(ixc, iz, h) for iz in range(iz0, iz1 + step, step)]


# N: z de ZMIN até -HZ
face([V(XMIN, ZMIN, LOT), V(XMIN, -HZ, LOT)] + border(0, W, 0) + [V(XMAX, -HZ, LOT), V(XMAX, ZMIN, LOT)], 0)
# W: x de XMIN até -HX, z de -HZ até HZ
face([V(XMIN, -HZ, LOT), V(XMIN, HZ, LOT)] + borderz(0, D, 0), 0)
# E
face([V(XMAX, HZ, LOT), V(XMAX, -HZ, LOT)] + borderz(W, 0, D), 0)

# baía (CityConfig.GardenBay): linha da costa diagonal entre as linhas de corte
left, right = port[0] * C - HX, port[2] * C - HX  # -204, 594
west = [(left - b[1], HZ + b[0]) for b in J["GardenBay"]]
east = [(right + b[2], HZ + b[0]) for b in J["GardenBay"]]
BAY_END = HZ + J["GardenBay"][-1][0]
# S: campo com o recorte da baía
south = border(W, port[2], D)  # borda da grade de leste até a coluna do porto (x=594)
south += [V(x, z, LOT) for (x, z) in east[1:]]
south += [V(x, z, LOT) for (x, z) in reversed(west[1:])]
south += border(port[0], 0, D)  # x=-204 até a quina oeste
face([V(XMIN, HZ, LOT), V(XMIN, ZMAX, LOT), V(XMAX, ZMAX, LOT), V(XMAX, HZ, LOT)] + south, 0)
# fundo da baía (-18), costurado no fundo do inlet na borda da grade
floor = border(port[0], port[2], D, DEEP) + [V(x, z, DEEP) for (x, z) in east[1:]] + \
        [V(x, z, DEEP) for (x, z) in reversed(west[1:])]
face(floor, 3)
# paredes da costa da baía
for pts in (west, east):
    for (xa, za), (xb, zb) in zip(pts, pts[1:]):
        face([V(xa, za, LOT), V(xb, zb, LOT), V(xb, zb, DEEP), V(xa, za, DEEP)], 2)
# fecho do fundo da baía (linha z = BAY_END)
face([V(west[-1][0], BAY_END, LOT), V(east[-1][0], BAY_END, LOT), V(east[-1][0], BAY_END, DEEP),
      V(west[-1][0], BAY_END, DEEP)], 2)

print("raw verts", len(verts), "faces", len(faces), "ramp cells", ramps)

# ---------------- cena ----------------
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
me = bpy.data.meshes.new("ChaoUnico_raw")
me.from_pydata(verts, [], faces)
me.update()
mats = []
for name, rgb in (("Topo", (0.48, 0.8, 0.32)), ("ParedeGrama", (0.42, 0.7, 0.28)),
                  ("ParedeTerra", (0.59, 0.38, 0.24)), ("Fundo", (0.5, 0.33, 0.2))):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    me.materials.append(m)
    mats.append(m)
for p, mi in zip(me.polygons, fmat):
    p.material_index = mi

bm = bmesh.new()
bm.from_mesh(me)
bm.normal_update()
# topo virado para cima (+Z Blender)
for f in bm.faces:
    if f.material_index in (0, 3) and f.normal.z < 0:
        f.normal_flip()
bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces if f.material_index in (1, 2)])
# cortes dos blocos ANTES do dissolve; os vértices da costura não entram no dissolve, então os dois
# lados guardam os mesmos vértices (sem vão) e cada grupo de blocos pode rodar num processo separado
for x in XCUTS[1:-1]:
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(x, 0, 0), plane_no=(1, 0, 0))
for z in ZCUTS[1:-1]:
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, -z, 0), plane_no=(0, 1, 0))


def block_of(x, z):
    bi = next(i for i in range(4) if x < XCUTS[i + 1] or i == 3)
    bj = next(j for j in range(4) if z < ZCUTS[j + 1] or j == 3)
    return "%d%d" % (bi, bj)


# CHAO_BLOCKS="11,12" = só esses blocos (build paralelo); vazio = todos
ONLY = set(b for b in os.environ.get("CHAO_BLOCKS", "").split(",") if b)
PART = os.environ.get("CHAO_PART", "")
if ONLY:
    drop = []
    for f in bm.faces:
        c = f.calc_center_median()
        if block_of(c.x, -c.y) not in ONLY:
            drop.append(f)
    bmesh.ops.delete(bm, geom=drop, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')


def on_seam(v):
    return any(abs(v.co.x - x) < 1e-4 for x in XCUTS[1:-1]) or any(abs(-v.co.y - z) < 1e-4 for z in ZCUTS[1:-1])


seam = set(v for v in bm.verts if on_seam(v))
n0 = len(bm.faces)
bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(0.5), use_dissolve_boundaries=False,
                         verts=[v for v in bm.verts if v not in seam],
                         edges=[e for e in bm.edges if not (e.verts[0] in seam and e.verts[1] in seam)],
                         delimit={'MATERIAL'})
print("faces", n0, "-> after dissolve", len(bm.faces))
bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='BEAUTY', ngon_method='BEAUTY')
print("tris total", len(bm.faces))
bm.to_mesh(me)
bm.free()

# ---------------- cor por zona (vertex color, multiplica a textura) ----------------
DIST = J["Districts"]
STEP = J["DistrictStep"]
G = sec["G"].split("/")
# tons perto de branco: a textura já é a grama; o tom só varia o bairro ("mistura por zona")
TINT = {
    "": (1.0, 1.0, 1.0), "Suburb": (1.04, 1.04, 0.98), "Apartments": (0.98, 1.0, 0.98),
    "Downtown": (0.92, 0.95, 0.92), "Financial": (0.9, 0.94, 0.94), "Parking": (0.94, 0.94, 0.9),
    "Commercial": (0.96, 0.98, 0.92), "Stadium": (0.96, 1.04, 0.94), "StadiumParking": (0.94, 0.96, 0.9),
    "Industrial": (0.96, 0.92, 0.84), "Market": (1.02, 1.0, 0.9), "UpperCity": (0.94, 1.02, 0.98),
    "Airport": (1.0, 0.98, 0.88), "Park": (0.92, 1.06, 0.9), "Refinery": (0.94, 0.9, 0.82),
    "Port": (0.96, 0.96, 0.94),
}
GW, GD = len(G[0]), len(G)


def tint_at(x, z):
    gx = (x + HX) / (C * STEP) - 0.5
    gz = (z + HZ) / (C * STEP) - 0.5
    gx, gz = min(max(gx, 0), GW - 1), min(max(gz, 0), GD - 1)
    x0, z0 = int(gx), int(gz)
    x1, z1 = min(x0 + 1, GW - 1), min(z0 + 1, GD - 1)
    tx, tz = gx - x0, gz - z0
    def t(ix, iz):
        return np.array(TINT.get(DIST[ord(G[iz][ix]) - 65], (1, 1, 1)))
    c = (t(x0, z0) * (1 - tx) + t(x1, z0) * tx) * (1 - tz) + (t(x0, z1) * (1 - tx) + t(x1, z1) * tx) * tz
    # fora da grade: campo neutro
    if abs(x) > HX or abs(z) > HZ:
        c = np.array([1.0, 1.0, 1.0])
    return c


def clamp1(v):
    return tuple(min(max(float(a), 0.0), 1.0) for a in v)

col = me.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER')
uv = me.uv_layers.new(name="UVMap")
WALL_GRASS = np.array((0.86, 0.86, 0.8))
WALL_DIRT = np.array((0.72, 0.5, 0.38))
FLOOR = np.array((0.62, 0.45, 0.34))
TINT_SCALE = 1 / 1.06  # cabe em 0..1 (tom máx 1.06)
for p in me.polygons:
    mi = p.material_index
    n = p.normal
    for li in p.loop_indices:
        v = me.vertices[me.loops[li].vertex_index].co
        x, z, y = v.x, -v.y, v.z
        if mi == 0:
            c = tint_at(x, z) * TINT_SCALE
        elif mi == 1:
            c = WALL_GRASS
        elif mi == 2:
            c = WALL_DIRT
        else:
            c = FLOOR
        col.data[li].color = (*clamp1(c), 1.0)
        if abs(n.z) > 0.5:
            uv.data[li].uv = (x / TILE, -z / TILE)
        elif abs(n.x) > abs(n.y):
            uv.data[li].uv = (-z / TILE, y / TILE)
        else:
            uv.data[li].uv = (x / TILE, y / TILE)

# ---------------- textura tileável (grama) ----------------
def periodic_noise(n, scale, seed):
    rng = np.random.default_rng(seed)
    f = np.fft.fft2(rng.standard_normal((n, n)))
    ky = np.fft.fftfreq(n)[:, None]
    kx = np.fft.fftfreq(n)[None, :]
    k = np.sqrt(kx * kx + ky * ky)
    filt = np.exp(-(k * scale) ** 2)
    r = np.real(np.fft.ifft2(f * filt))
    return (r - r.mean()) / (r.std() + 1e-9)

N = 512
big = periodic_noise(N, 40, 1)
mid = periodic_noise(N, 10, 2)
fine = periodic_noise(N, 2, 3)
base = np.array([122, 204, 82]) / 255.0  # Biome.Ground[1] do GardenVillage
dark = np.array([110, 194, 74]) / 255.0  # Biome.Ground[2]
m = np.clip(0.5 + 0.22 * big + 0.12 * mid, 0, 1)[..., None]
img = base * (1 - m) + dark * m
img = img * (1 + 0.035 * fine[..., None] + 0.02 * mid[..., None])
img = np.clip(img, 0, 1)
tex_path = os.path.join(HERE, "ChaoGrama.png")
if os.path.exists(tex_path):
    # já enviada ao Roblox (id 80289202172381): reaproveita o arquivo, não regrava
    im = bpy.data.images.load(tex_path)
    im.name = "ChaoGrama"
else:
    rgba = np.concatenate([img, np.ones((N, N, 1))], axis=2)
    im = bpy.data.images.new("ChaoGrama", N, N, alpha=False)
    im.colorspace_settings.name = 'sRGB'
    # Blender guarda as linhas de baixo para cima; como é tileável não importa
    im.pixels = rgba[::-1].astype(np.float32).ravel()
    im.filepath_raw = tex_path
    im.file_format = 'PNG'
    im.save()

# material único de exportação: textura x vertex color
mat = bpy.data.materials.new("ChaoUnico")
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes.get("Principled BSDF")
ti = nt.nodes.new("ShaderNodeTexImage"); ti.image = im
va = nt.nodes.new("ShaderNodeVertexColor"); va.layer_name = "Col"
mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'
mix.inputs[0].default_value = 1.0
nt.links.new(ti.outputs["Color"], mix.inputs[6])
nt.links.new(va.outputs["Color"], mix.inputs[7])
nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 1.0

# ---------------- separa em blocos ----------------
src = bpy.data.objects.new("ChaoUnico_all", me)
bpy.context.scene.collection.objects.link(src)
coll = bpy.data.collections.new("ChaoUnico")
bpy.context.scene.collection.children.link(coll)

manifest = {"Map": J["Map"], "Scale": J["Scale"], "LayoutVersion": J["LayoutVersion"], "TileStuds": TILE,
            "Texture": "ChaoGrama.png", "Note": "coordenadas Roblox (studs); Center/Size = caixa do bloco no mundo",
            "Blocks": []}
centers = me.polygons
cx_all = np.array([p.center.x for p in me.polygons])
cz_all = np.array([-p.center.y for p in me.polygons])
for bi in range(4):
    for bj in range(4):
        x0, x1, z0, z1 = XCUTS[bi], XCUTS[bi + 1], ZCUTS[bj], ZCUTS[bj + 1]
        sel = np.where((cx_all >= x0) & (cx_all < x1) & (cz_all >= z0) & (cz_all < z1))[0]
        name = "ChaoUnico_%d%d" % (bi, bj)
        if ONLY and ("%d%d" % (bi, bj)) not in ONLY:
            continue
        bm = bmesh.new()
        bm.from_mesh(me)
        keep = set(sel.tolist())
        bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        nm = bpy.data.meshes.new(name)
        bm.to_mesh(nm)
        bm.free()
        nm.materials.clear()
        nm.materials.append(mat)
        for p in nm.polygons:
            p.material_index = 0
        co = np.array([v.co[:] for v in nm.vertices])
        lo, hi = co.min(0), co.max(0)
        ctr = (lo + hi) / 2
        for v in nm.vertices:
            v.co.x -= ctr[0]; v.co.y -= ctr[1]; v.co.z -= ctr[2]
        ob = bpy.data.objects.new(name, nm)
        ob.location = ctr
        coll.objects.link(ob)
        # Roblox: Center = (x, y, z) com z = -y Blender; Size = (dx, dy(altura), dz)
        manifest["Blocks"].append({
            "Name": name, "Tris": len(nm.polygons), "Verts": len(nm.vertices),
            "Center": [round(float(ctr[0]), 3), round(float(ctr[2]), 3), round(float(-ctr[1]), 3)],
            "Size": [round(float(hi[0] - lo[0]), 3), round(float(hi[2] - lo[2]), 3), round(float(hi[1] - lo[1]), 3)],
            "Cut": [x0, z0, x1, z1],
        })
bpy.data.objects.remove(src)
bpy.data.meshes.remove(me)

manifest["TotalTris"] = sum(b["Tris"] for b in manifest["Blocks"])
json.dump(manifest, open(os.path.join(HERE, ("manifest_part_%s.json" % PART) if PART else "manifest.json"), "w"), indent=1)
for b in manifest["Blocks"]:
    print(b["Name"], b["Tris"], b["Size"])
print("TOTAL", manifest["TotalTris"])

# ---------------- exporta ----------------
for ob in coll.objects:
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    loc = ob.location.copy()
    ob.location = (0, 0, 0)  # cada arquivo centrado; a posição vai no manifest
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, ob.name + ".fbx"), use_selection=True,
                             object_types={'MESH'}, axis_forward='-Z', axis_up='Y', apply_unit_scale=True,
                             bake_space_transform=True, path_mode='COPY', embed_textures=True,
                             colors_type='SRGB', mesh_smooth_type='FACE')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, ob.name + ".glb"), use_selection=True,
                              export_format='GLB', export_yup=True, export_vertex_color='ACTIVE')
    ob.location = loc

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, ("parts/ChaoUnico_part_%s.blend" % PART) if PART else "ChaoUnico.blend"))
print("OK")
