# Caixas 3D: corpo e tampa (dobradiça atrás) separados, uma malha por cor. Uma função por caixa, em crates.py.
# Usado por build.py e crates.py.
# Frente = -Y, Z para cima, 1 unidade = 1 stud. Referências: assets/crates_concept/
import bpy, bmesh, json, math, os, sys
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
CRATE, OUT = args[0], os.path.abspath(args[1])
os.makedirs(OUT, exist_ok=True)

SEAM = 2.7  # altura da junta
HINGE = (0.0, 2.08, SEAM)
FLAG = (0.74, -0.1, 4.45)
LINE = 0.05  # contorno (casco invertido)
COLORS = {}  # cor -> hex; cada caixa preenche a sua

bpy.ops.wm.read_factory_settings(use_empty=True)
groups = {}  # (peça, cor) -> bmesh


def bucket(piece, color):
    key = (piece, color)
    if key not in groups:
        groups[key] = bmesh.new()
    return groups[key]


CAVITY, CEILING = 1.66, SEAM + 0.8  # meia largura e teto do vão da tampa


def carve(bm):
    """Tira do canto o pedaço que apareceria dentro da caixa aberta."""
    objs = []
    cut = bmesh.new()
    bmesh.ops.create_cube(cut, size=1.0)
    bmesh.ops.scale(cut, vec=(2 * CAVITY, 2 * CAVITY, 20), verts=cut.verts)
    bmesh.ops.translate(cut, vec=(0, 0, CEILING - 10), verts=cut.verts)
    for source in (bm, cut):
        me = bpy.data.meshes.new("carve")
        source.to_mesh(me)
        objs.append(bpy.data.objects.new("carve", me))
        bpy.context.scene.collection.objects.link(objs[-1])
    cut.free()
    mod = objs[0].modifiers.new("b", "BOOLEAN")
    mod.operation, mod.solver, mod.object = "DIFFERENCE", "EXACT", objs[1]
    done = objs[0].evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    bm.clear()
    bm.from_mesh(done)
    for ob in objs:
        bpy.data.objects.remove(ob)


def commit(bm, piece, color, line=True, hollow=False, recalc=True):
    """Junta a peça no balde da cor e cria o contorno dela."""
    if hollow:
        carve(bm)
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    if line:
        hull = bm.copy()
        moves = [(v, v.normal * LINE * max(1.0, min(v.calc_shell_factor(), 1.5))) for v in hull.verts]
        for v, d in moves:
            v.co += d
        bmesh.ops.reverse_faces(hull, faces=hull.faces)
        merge(hull, bucket(piece, "Outline"))
    merge(bm, bucket(piece, color))


def merge(src, dst):
    me = bpy.data.meshes.new("tmp")
    src.to_mesh(me)
    src.free()
    dst.from_mesh(me)
    bpy.data.meshes.remove(me)


def bevel(bm, r, segs):
    if r > 0:
        sharp = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.6]
        bmesh.ops.bevel(bm, geom=sharp, offset=r, segments=segs, profile=0.5, affect="EDGES", clamp_overlap=True)


def box(piece, color, at, size, r=0.06, segs=1, line=False, rot=None, hollow=False):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bevel(bm, r, segs)
    if rot:
        bmesh.ops.transform(bm, matrix=rot, verts=bm.verts)
    bmesh.ops.translate(bm, vec=at, verts=bm.verts)
    commit(bm, piece, color, line, hollow)


def plate(piece, color, pts, depth, frame, r=0.05, segs=1, line=True):
    """Polígono (u, v) com espessura. frame = matriz que leva (u, v, fora) ao lugar."""
    bm = bmesh.new()
    vs = [bm.verts.new((u, v, 0)) for u, v in pts]
    f = bm.faces.new(vs)
    ext = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(0, 0, depth), verts=[g for g in ext["geom"] if isinstance(g, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if r > 0:
        top = [e for e in bm.edges if all(v.co.z > depth - 1e-5 for v in e.verts)]
        bmesh.ops.bevel(bm, geom=top, offset=r, segments=segs, profile=0.5, affect="EDGES", clamp_overlap=True)
    bmesh.ops.transform(bm, matrix=frame, verts=bm.verts)
    commit(bm, piece, color, line)


def rounded(pts, r, n=3):
    """Arredonda os cantos de um polígono."""
    out = []
    for i, p in enumerate(pts):
        p, a, b = Vector(p), Vector(pts[i - 1]), Vector(pts[(i + 1) % len(pts)])
        k = min(r, (a - p).length * 0.45, (b - p).length * 0.45)
        s, e = p + (a - p).normalized() * k, p + (b - p).normalized() * k
        for j in range(n + 1):
            t = j / n
            out.append(tuple(s * (1 - t) ** 2 + p * 2 * t * (1 - t) + e * t * t))
    return out


def disc(cx, cy, r, n=14):
    return [(cx + r * math.cos(i / n * math.tau), cy + r * math.sin(i / n * math.tau)) for i in range(n)]


def front(z, y):  # u = +X, v = +Z, fora = -Y
    return Matrix(((1, 0, 0, 0), (0, 0, -1, y), (0, 1, 0, z), (0, 0, 0, 1)))


def side(sign, x, z):  # u = +Y (trás), v = +Z, fora = +-X
    return Matrix(((0, 0, sign, x * sign), (1, 0, 0, 0), (0, 1, 0, z), (0, 0, 0, 1)))


# ---------- formas extras ----------
def move(x=0, y=0, z=0, rx=0, ry=0, rz=0):
    r = [Matrix.Rotation(math.radians(a), 4, k) for a, k in ((rz, "Z"), (ry, "Y"), (rx, "X"))]
    return Matrix.Translation((x, y, z)) @ r[0] @ r[1] @ r[2]


def lathe(piece, color, profile, frame, n=16, line=True, scale=(1, 1, 1), phase=0.0):
    """Gira (raio, altura) em torno do Z. Raio 0 = polo."""
    bm, rows = bmesh.new(), []
    for r, z in profile:
        if r < 1e-6:
            rows.append([bm.verts.new((0, 0, z))])
        else:
            rows.append([bm.verts.new((r * math.cos((i + phase) / n * math.tau), r * math.sin((i + phase) / n * math.tau), z)) for i in range(n)])
    for a, b in zip(rows, rows[1:]):
        for i in range(n):
            j = (i + 1) % n
            f = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            f = list(dict.fromkeys(f))
            if len(f) > 2:
                bm.faces.new(f)
    for row in (rows[0], rows[-1]):
        if len(row) > 1:
            bm.faces.new(row)
    bmesh.ops.transform(bm, matrix=frame @ Matrix.Diagonal((*scale, 1)), verts=bm.verts)
    commit(bm, piece, color, line)


def ball(piece, color, at, r, line=True, n=14, scale=(1, 1, 1), rot=None):
    m = max(4, n // 2)
    prof = [(r * math.sin(i / m * math.pi), -r * math.cos(i / m * math.pi)) for i in range(m + 1)]
    prof[0], prof[-1] = (0, -r), (0, r)
    lathe(piece, color, prof, Matrix.Translation(at) @ (rot or Matrix()), n, line, scale)


def cyl(piece, color, frame, r, z0, z1, n=14, line=True, b=0.04, r2=None):
    r2 = r if r2 is None else r2
    lathe(piece, color, [(max(r - b, 0.01), z0), (r, z0 + b), (r2, z1 - b), (max(r2 - b, 0.01), z1)], frame, n, line)


def tube(piece, color, pts, r, n=8, closed=False, line=True):
    pts = [Vector(p) for p in pts]
    k = len(pts)
    rad = r if isinstance(r, (list, tuple)) else [r] * k
    bm, rows, up = bmesh.new(), [], None
    for i, p in enumerate(pts):
        a = pts[i - 1] if (i or closed) else p
        b = pts[(i + 1) % k] if (i < k - 1 or closed) else p
        t = (b - a).normalized()
        if up is None:
            up = t.orthogonal().normalized()
        up = (up - t * up.dot(t)).normalized()
        w = t.cross(up)
        rows.append([bm.verts.new(p + (up * math.cos(q / n * math.tau) + w * math.sin(q / n * math.tau)) * rad[i]) for q in range(n)])
    for i in range(k if closed else k - 1):
        a, b = rows[i], rows[(i + 1) % k]
        for q in range(n):
            bm.faces.new((a[q], a[(q + 1) % n], b[(q + 1) % n], b[q]))
    if not closed:
        bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    commit(bm, piece, color, line)


def curve(pts, k=3):
    """Suaviza um caminho (Catmull-Rom); cada ponto pode ter o raio junto."""
    p = [Vector(q) for q in pts]
    out = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for j in range(k):
            t = j / k
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [p[-1]]


def horn(piece, color, pts, k=3, n=8, line=True):  # (x, y, z, raio)
    c = curve(pts, k)
    tube(piece, color, [q[:3] for q in c], [max(q[3], 0.005) for q in c], n, False, line)


def torus(piece, color, frame, R, r, n=24, m=8, line=True, sx=1.0, sy=1.0):
    tube(piece, color, [frame @ Vector((R * sx * math.cos(i / n * math.tau), R * sy * math.sin(i / n * math.tau), 0)) for i in range(n)], r, m, True, line)


def taper(piece, color, frame, base, top, h, r=0.05, line=True):
    """Tronco de pirâmide: base (x, y) -> topo (x, y)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        s = top if v.co.z > 0 else base
        v.co = Vector((v.co.x * s[0], v.co.y * s[1], (v.co.z + 0.5) * h))
    bevel(bm, r, 2)
    bmesh.ops.transform(bm, matrix=frame, verts=bm.verts)
    commit(bm, piece, color, line)


def stroke(pts, w):
    """Linha quebrada -> polígono. w = largura, ou uma por ponto (0 = ponta)."""
    pts = [Vector(p) for p in pts]
    ws = w if isinstance(w, (list, tuple)) else [w] * len(pts)
    left, right = [], []
    for i, p in enumerate(pts):
        d1 = (p - pts[i - 1]).normalized() if i else (pts[1] - p).normalized()
        d2 = (pts[i + 1] - p).normalized() if i < len(pts) - 1 else d1
        nrm = Vector((-(d1 + d2).y, (d1 + d2).x)).normalized()
        k = ws[i] / 2 / max(nrm.dot(Vector((-d1.y, d1.x))), 0.5)
        if ws[i] < 1e-6:
            left.append(tuple(p))
        else:
            left.append(tuple(p + nrm * k)); right.append(tuple(p - nrm * k))
    return left + right[::-1]


def oval(cx, cy, rx, ry, n=18, turn=0.0):
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    out = []
    for i in range(n):
        x, y = rx * math.cos(i / n * math.tau), ry * math.sin(i / n * math.tau)
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


def rect(x0, y0, x1, y1, r=0.0, n=2):
    pts = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    return rounded(pts, r, n) if r else pts


def star(cx, cy, r, inner=0.28, n=4):
    return [(cx + (r if i % 2 == 0 else r * inner) * math.sin(i / (2 * n) * math.tau),
             cy + (r if i % 2 == 0 else r * inner) * math.cos(i / (2 * n) * math.tau)) for i in range(2 * n)]


def ink(piece, color, pts, depth, frame, r=0.04):  # desenho com contorno
    plate(piece, color, pts, depth, frame, r, 1, True)


def flat(piece, color, pts, depth, frame):  # detalhe por cima, sem contorno
    plate(piece, color, pts, depth, frame, 0, 1, False)


TOP = SEAM + 1.0
FRONT = front(0, -1.86)
QUARTERS = [Matrix.Rotation(k * math.pi / 2, 4, "Z") for k in range(4)]


def base(planks="h", lid_frame="Frame", lid_top="Wall", latch=True, corners=True, lid=True):
    """A caixa sem enfeite: mesmas medidas da Neighborhood."""
    box("Body", "Wall", (0, 0, SEAM / 2), (3.9, 3.9, SEAM), 0.05, 1, True)
    del groups[("Body", "Wall")]  # só o contorno; o corpo de verdade é vazado
    for turn in QUARTERS:
        def wall(color, at, size, r=0.0):
            box("Body", color, turn @ Vector(at), size, r, 1, False, turn)
        wall("Groove", (0, -1.72, 1.35), (3.4, 0.14, 2.5))
        wall("Inside", (0, -1.62, 1.4), (3.3, 0.08, 2.4))
        if planks == "h":
            h = (2.56 - 0.3) / 4
            for i in range(4):
                wall("Wall", (0, -1.80, 0.3 + h * (i + 0.5)), (3.1, 0.13, h - 0.05), 0.035)
        elif planks == "v":
            for i in range(7):
                wall("Wall", ((i - 3) * 0.44, -1.80, 1.43), (0.3, 0.16, 2.3), 0.05)
        else:
            wall("Wall", (0, -1.80, 1.43), (3.1, 0.13, 2.26), 0.02)
        wall("Frame", (0, -1.80, 0.2), (3.4, 0.32, 0.36), 0.05)
        wall("Frame", (0, -1.77, 2.6), (3.5, 0.36, 0.2), 0.05)
        for x in (-1.7, 1.7):
            wall("Frame", (x, -1.8, 1.36), (0.52, 0.34, 2.6), 0.05)
        if corners:
            box("Body", "Trim", turn @ Vector((-1.68, -1.68, 0.36)), (1.0, 1.0, 0.96), 0.2, 3, True)
    box("Body", "Inside", (0, 0, 1.65), (3.3, 3.3, 0.1), 0)
    flat("Body", "Glow", rect(-1.35, -1.35, 1.35, 1.35, 0.5, 3), 0.05, Matrix.Translation((0, 0, 1.7)))
    if latch:
        u = [(-0.44, 2.44), (-0.44, 2.02), (-0.3, 1.88), (0.3, 1.88), (0.44, 2.02), (0.44, 2.44), (0.23, 2.44),
             (0.23, 2.12), (-0.23, 2.12), (-0.23, 2.44)]
        plate("Body", "Metal", rounded(u, 0.05, 2), 0.3, FRONT, 0.05, 2)
        F2 = front(0, -1.9)
        if latch is True:
            plate("Lid", "Metal", rect(-0.19, 2.18, 0.19, 2.9, 0.07), 0.28, F2, 0.05, 2)
            plate("Lid", "Metal", rect(-0.46, 2.78, 0.46, 3.3, 0.12, 3), 0.42, F2, 0.09, 2)
    for x in (-0.95, 0.95):
        box("Body", "Metal", (x, 1.98, SEAM - 0.24), (0.62, 0.22, 0.44), 0.06, 2, True)
        cyl("Body", "Metal", Matrix.Translation((x, HINGE[1], SEAM)) @ Matrix.Rotation(math.pi / 2, 4, "Y"), 0.14, -0.35, 0.35, 12, True, 0.02)
    if not lid:
        return
    box("Lid", "Wall", (0, 0, (SEAM + TOP) / 2), (3.9, 3.9, 1.0), 0.05, 1, True)
    del groups[("Lid", "Wall")]
    for turn in QUARTERS:
        box("Lid", lid_frame, turn @ Vector((0, -1.8, SEAM + 0.5)), (3.5, 0.32, 0.98), 0.08, 2, False, turn)
        box("Lid", "Inside", turn @ Vector((0, -1.61, SEAM + 0.44)), (3.3, 0.08, 0.84), 0, 1, False, turn)
        box("Lid", "Trim", turn @ Vector((-1.68, -1.68, SEAM + 0.55)), (1.0, 1.0, 1.06), 0.2, 3, True, None, True)
    box("Lid", lid_top, (0, 0, TOP - 0.13), (3.4, 3.4, 0.16), 0)
    box("Lid", "Inside", (0, 0, TOP - 0.24), (3.3, 3.3, 0.1), 0)


def finish():
    # ---------- objetos ----------
    def linear(c):
        c = int(c, 16) / 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    objs, tris, data = {}, 0, {}
    for (piece, color), bm in groups.items():
        bmesh.ops.triangulate(bm, faces=bm.faces)
        me = bpy.data.meshes.new(f"{piece}_{color}")
        bm.to_mesh(me)
        ob = bpy.data.objects.new(me.name, me)
        bpy.context.scene.collection.objects.link(ob)
        hexa = COLORS[color]
        m = bpy.data.materials.get(color) or bpy.data.materials.new(color)
        m.use_nodes = True
        m.use_backface_culling = True
        b = m.node_tree.nodes["Principled BSDF"]
        rgb = tuple(linear(hexa[i:i + 2]) for i in (0, 2, 4)) + (1,)
        b.inputs["Base Color"].default_value = rgb
        b.inputs["Roughness"].default_value = 0.55
        if color.startswith("Glow") or color == "Outline":
            b.inputs["Emission Color"].default_value = rgb
            b.inputs["Emission Strength"].default_value = 1.0
        me.materials.append(m)
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(38))
        objs[me.name] = ob
        tris += len(me.polygons)
        # dados crus para montar em memória no Studio: (x, z, -y) = eixos do Roblox, frente = +Z
        loops = [[round(v, 3) for v in (n.vector.x, n.vector.z, -n.vector.y)] for n in me.corner_normals]
        data[me.name] = {
            "color": hexa,
            "v": [[round(v.co.x, 3), round(v.co.z, 3), round(-v.co.y, 3)] for v in me.vertices],
            "t": [list(p.vertices) for p in me.polygons],
            "n": [[loops[i] for i in p.loop_indices] for p in me.polygons],
        }
    to_rbx = lambda p: [p[0], p[2], -p[1]]
    json.dump({"hinge": to_rbx(HINGE), "flag": to_rbx(FLAG) if ("Flag", "Red") in groups else None, "parts": data}, open(os.path.join(OUT, "mesh.json"), "w"),
              separators=(",", ":"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, CRATE + ".glb"), export_format="GLB")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, CRATE + ".blend"))
    print("TRIS", tris, {k: len(v["t"]) for k, v in data.items()})

    # ---------- fotos ----------
    if "render" in args:
        sc = bpy.context.scene
        sc.render.engine = "BLENDER_EEVEE"
        sc.eevee.taa_render_samples = 16
        sc.view_settings.view_transform = "Standard"
        sc.render.resolution_x, sc.render.resolution_y = 560, 600
        w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
        w.node_tree.nodes["Background"].inputs[0].default_value = (0.83, 0.84, 0.86, 1)
        w.node_tree.nodes["Background"].inputs[1].default_value = 0.75
        sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sun.data.energy = 2.2; sun.data.angle = 0.3
        sun.rotation_euler = (math.radians(38), math.radians(-14), 0); sc.collection.objects.link(sun)
        cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.lens = 85
        sc.collection.objects.link(cam); sc.camera = cam
        def shot(name, yaw, pitch, opened, dist=17.5, at=(0, 0, 2.6)):
            R = Matrix.Translation(HINGE) @ Matrix.Rotation(math.radians(-opened), 4, "X") @ Matrix.Translation(-Vector(HINGE))
            for n, o in objs.items():
                o.matrix_world = R if n.startswith(("Lid", "Flag")) else Matrix()
            t = Vector(at); a, p = math.radians(yaw), math.radians(pitch)
            cam.location = t + Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p))) * dist
            cam.rotation_euler = (t - cam.location).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = os.path.join(OUT, name + ".png")
            bpy.ops.render.render(write_still=True)
        shot("a_fechada", 32, 24, 0)
        shot("b_aberta", 32, 24, 100, 19, (0, 0.6, 3.0))
        shot("c_lado", 90, 4, 50, 19, (0, 0.6, 3.0))
        shot("d_frente", 0, 4, 0)
        shot("e_costas", 180, 4, 0)
        shot("f_topo", 0, 89, 0)
