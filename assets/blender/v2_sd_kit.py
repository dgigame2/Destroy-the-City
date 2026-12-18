# Kit comum dos modelos v2 (Shark e BabyDragon). Usado por build_v2_shark.py e build_v2_dragon.py.
# Fluxo: pecas fechadas (Part) com cor por face -> objetos com UV de paleta (blocos 8 px) ->
#   uniao booleana (sem faces internas) -> decalques (olho, guelra, boca) juntados -> export GLB/FBX/.blend
#   -> previas (fundo azul-ardosia, luz de estudio) e comparacao com recorte da referencia.
# Eixos: frente +X, cima +Z, lateral Y. 1 unidade = 1 stud.
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lerp(a, b, f):
    return a + (b - a) * f


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# ---------------- malha por pecas ----------------
class Part:
    """poligonos com cor por face. closed=True entra na uniao booleana; False = decalque (juntado depois)."""

    def __init__(s, name, closed=True):
        s.name, s.closed = name, closed
        s.v, s.f, s.c = [], [], []

    def vert(s, p):
        s.v.append(Vector(p))
        return len(s.v) - 1

    def newell(s, ids):
        n = Vector((0, 0, 0))
        m = len(ids)
        for i in range(m):
            a, b = s.v[ids[i]], s.v[ids[(i + 1) % m]]
            n.x += (a.y - b.y) * (a.z + b.z)
            n.y += (a.z - b.z) * (a.x + b.x)
            n.z += (a.x - b.x) * (a.y + b.y)
        return n.normalized() if n.length > 1e-12 else Vector((0, 0, 1))

    def center(s, ids):
        return sum((s.v[i] for i in ids), Vector()) / len(ids)

    def face(s, ids, col, out=None):
        ids = list(ids)
        if out is not None and s.newell(ids).dot(Vector(out)) < 0:
            ids.reverse()
        if callable(col):
            col = col(s.newell(ids), s.center(ids))
        s.f.append(ids)
        s.c.append(tuple(col))
        return len(s.f) - 1


def loft(p, rings, col, cap0=True, cap1=True):
    """rings: listas de pontos (mesma quantidade, mesma ordem em volta). col(k, i, n, c) ou cor."""
    R = [[p.vert(v) for v in ring] for ring in rings]
    n = len(R[0])
    cens = [sum((Vector(v) for v in ring), Vector()) / n for ring in rings]
    for i in range(len(R) - 1):
        cen = (cens[i] + cens[i + 1]) / 2
        for k in range(n):
            k2 = (k + 1) % n
            ids = [R[i][k], R[i][k2], R[i + 1][k2], R[i + 1][k]]
            cf = col if not callable(col) else (lambda nn, cc, k=k, i=i: col(k, i, nn, cc))
            p.face(ids, cf, p.center(ids) - cen)
    if cap0:
        cf = col if not callable(col) else (lambda nn, cc: col(-1, 0, nn, cc))
        p.face(R[0], cf, cens[0] - cens[1])
    if cap1:
        cf = col if not callable(col) else (lambda nn, cc: col(-2, len(R) - 1, nn, cc))
        p.face(R[-1], cf, cens[-1] - cens[-2])
    return R


def cbox(p, center, size, bevel, col, taper=(1.0, 1.0), skew=(0.0, 0.0), rot=None):
    """caixa chanfrada. taper = escala X/Y da face de baixo; skew = deslocamento X/Y da face de cima.
    col(n, c) ou cor."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        top = v.co.z > 0
        fx, fy = (1.0, 1.0) if top else taper
        sx, sy = skew if top else (0.0, 0.0)
        v.co = Vector((v.co.x * size[0] * fx + sx, v.co.y * size[1] * fy + sy, v.co.z * size[2]))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=bevel, segments=1, affect="EDGES",
                        profile=0.5)
    M = rot.to_4x4() if rot is not None else Matrix.Identity(4)
    c0 = Vector(center)
    base = len(p.v)
    bm.verts.index_update()
    for v in bm.verts:
        p.v.append(M @ v.co + c0)
    for f in bm.faces:
        ids = [base + v.index for v in f.verts]
        p.face(ids, col, p.center(ids) - c0)
    bm.free()


def _area2(pts):
    return sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1]
               for i in range(len(pts))) / 2


def offset_poly(pts, d):
    """desloca o contorno 2D para dentro por d (pontas em esquadria, limitadas)."""
    if _area2(pts) < 0:
        pts = pts[::-1]
        rev = True
    else:
        rev = False
    n = len(pts)
    out = []
    for k in range(n):
        a, b, c = Vector(pts[k - 1]), Vector(pts[k]), Vector(pts[(k + 1) % n])
        e1, e2 = (b - a).normalized(), (c - b).normalized()
        n1, n2 = Vector((-e1.y, e1.x)), Vector((-e2.y, e2.x))
        m = (n1 + n2)
        if m.length < 1e-6:
            m = n1
        m.normalize()
        cosh = max(m.dot(n1), 0.35)
        q = b + m * (d / cosh)
        out.append((q.x, q.y))
    return out[::-1] if rev else out


def slab(p, outline, origin, A, B, thick, col, inset=0.05, edge=0.45):
    """placa grossa chanfrada: contorno 2D (a, b) no plano origin + A*a + B*b; thick(a, b) = meia espessura.
    Faces: borda (lateral), chanfros e duas tampas grandes. col(n, c) ou cor."""
    A, B = Vector(A), Vector(B)
    N = A.cross(B).normalized()
    origin = Vector(origin)
    P = lambda a, b: origin + A * a + B * b
    if _area2(outline) < 0:
        outline = outline[::-1]
    inner = offset_poly(outline, inset)
    n = len(outline)
    ep, em, ip, im = [], [], [], []
    for (a, b), (ia, ib) in zip(outline, inner):
        t, ti = thick(a, b), thick(ia, ib)
        ep.append(p.vert(P(a, b) + N * t * edge))
        em.append(p.vert(P(a, b) - N * t * edge))
        ip.append(p.vert(P(ia, ib) + N * ti))
        im.append(p.vert(P(ia, ib) - N * ti))
    for k in range(n):
        k2 = (k + 1) % n
        da, db = outline[k2][0] - outline[k][0], outline[k2][1] - outline[k][1]
        o = (A * db - B * da).normalized()  # para fora no plano (contorno anti-horario)
        p.face([ep[k], ep[k2], em[k2], em[k]], col, o)
        p.face([ep[k], ep[k2], ip[k2], ip[k]], col, o * 0.6 + N)
        p.face([em[k], em[k2], im[k2], im[k]], col, o * 0.6 - N)
    p.face(ip, col, N)
    p.face(im, col, -N)
    return P, N


def frame(T, hint=Y):
    T = Vector(T).normalized()
    Nn = T.cross(hint)
    if Nn.length < 1e-4:
        Nn = T.cross(X)
    Nn.normalize()
    S = Nn.cross(T).normalized()
    return S, Nn


def pyramid(p, base, axis, r, sides, col, twist=0.0, squash=1.0, bend=None, mid=0.55, hint=None):
    """espinho/chifre/dente fechado: anel da base (tampa), anel do meio opcional (bend), ponta.
    squash achata o anel na direcao S (lateral)."""
    base, ax = Vector(base), Vector(axis)
    T = ax.normalized()
    S, Nn = frame(T, hint if hint is not None else (Y if abs(T.y) < 0.9 else X))

    def ring(c, rr):
        return [p.vert(c + (S * math.cos(2 * math.pi * k / sides + twist) * squash +
                            Nn * math.sin(2 * math.pi * k / sides + twist)) * rr) for k in range(sides)]

    r0 = ring(base, r)
    p.face(r0, col, -T)
    last = r0
    if bend is not None:
        c1 = base + ax * mid + Vector(bend)
        r1 = ring(c1, r * (1 - mid) * 1.05)
        for k in range(sides):
            k2 = (k + 1) % sides
            ids = [r0[k], r0[k2], r1[k2], r1[k]]
            p.face(ids, col, p.center(ids) - (base + c1) / 2)
        last = r1
        lc = c1
    else:
        lc = base
    tp = p.vert(base + ax)
    for k in range(sides):
        k2 = (k + 1) % sides
        ids = [last[k], last[k2], tp]
        p.face(ids, col, p.center(ids) - (lc + p.v[tp]) / 2)


# ---------------- decalques projetados na superficie ----------------
def bvh_of(parts):
    v, f = [], []
    for p in parts:
        b = len(v)
        v += [tuple(x) for x in p.v]
        f += [tuple(i + b for i in fc) for fc in p.f]
    return BVHTree.FromPolygons(v, f)


def surf(bvh, origin, direction):
    loc, nrm, idx, dist = bvh.ray_cast(Vector(origin), Vector(direction).normalized(), 50.0)
    return loc, nrm


class Decal:
    """projetor num eixo: axis 'X', 'Y' ou 'Z', sign +1/-1 (lado de onde se olha).
    Coordenadas 2D (a, b) = os outros dois eixos: Y -> (x, z); X -> (y, z); Z -> (x, y).
    Cada ponto e projetado na superficie e afastado 'off' na normal."""

    def __init__(s, bvh, axis, sign, off=0.012):
        s.bvh, s.off = bvh, off
        s.ax = {"X": 0, "Y": 1, "Z": 2}[axis]
        s.other = [i for i in range(3) if i != s.ax]
        d = Vector((0, 0, 0))
        d[s.ax] = sign
        s.n = d

    def pt(s, a, b, extra=0.0):
        q = Vector((0, 0, 0))
        q[s.other[0]], q[s.other[1]] = a, b
        q[s.ax] = s.n[s.ax] * 6.0
        loc, nrm = surf(s.bvh, q, -s.n)
        assert loc is not None, "decalque sem superficie em %s" % (tuple(q),)
        return loc + nrm.normalized() * (s.off + extra)

    def disk(s, p, r, seg, col, ca=0.0, cb=0.0, sx=1.0, rot=0.0, extra=0.0, dome=0.0):
        ring = [p.vert(s.pt(ca + r * sx * math.cos(2 * math.pi * k / seg + rot),
                            cb + r * math.sin(2 * math.pi * k / seg + rot), extra)) for k in range(seg)]
        cc = p.vert(s.pt(ca, cb, extra + dome))
        for k in range(seg):
            p.face([ring[k], ring[(k + 1) % seg], cc], col, s.n)

    def strip(s, p, pts, w, col, extra=0.0):
        """faixa (linha grossa) passando pelos pontos 2D."""
        L, R = [], []
        m = len(pts)
        for i in range(m):
            a = Vector(pts[max(i - 1, 0)])
            b = Vector(pts[min(i + 1, m - 1)])
            t = (b - a).normalized()
            nn = Vector((-t.y, t.x)) * (w / 2)
            P = Vector(pts[i])
            L.append(p.vert(s.pt(P.x + nn.x, P.y + nn.y, extra)))
            R.append(p.vert(s.pt(P.x - nn.x, P.y - nn.y, extra)))
        for i in range(m - 1):
            p.face([L[i], L[i + 1], R[i + 1], R[i]], col, s.n)

    def poly(s, p, pts, col, extra=0.0):
        ids = [p.vert(s.pt(a, b, extra)) for (a, b) in pts]
        p.face(ids, col, s.n)


# ---------------- objetos, paleta, uniao ----------------
PX, COLS = 8, 8


def transform_parts(parts, center, scale):
    for p in parts:
        p.v = [(v - center) * scale for v in p.v]


def make_palette(name, path, colors):
    pal = []
    for c in colors:
        if c not in pal:
            pal.append(c)
    rows = (len(pal) + COLS - 1) // COLS
    PW, PH = COLS * PX, rows * PX
    img = bpy.data.images.new(name, PW, PH, alpha=False)
    px = np.zeros((PH, PW, 4), dtype=np.float32)
    px[..., 3] = 1.0
    for ci, c in enumerate(pal):
        y, x = (ci // COLS) * PX, (ci % COLS) * PX
        px[y:y + PX, x:x + PX, :3] = np.array(c, dtype=np.float32) / 255.0
    img.pixels.foreach_set(px.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    idx = {c: i for i, c in enumerate(pal)}

    def uv_of(c):
        ci = idx[c]
        return ((ci % COLS * PX + PX * 0.5) / PW, ((ci // COLS) * PX + PX * 0.5) / PH)

    mat = bpy.data.materials.new(name + "_Mat")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.75
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25
    return img, mat, uv_of, pal


def part_object(p, mat, uv_of, coll):
    me = bpy.data.meshes.new(p.name)
    me.from_pydata([tuple(v) for v in p.v], [], [tuple(f) for f in p.f])
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly, col in zip(me.polygons, p.c):
        uv = uv_of(col)
        for li in poly.loop_indices:
            uvl.data[li].uv = uv
    me.materials.append(mat)
    ob = bpy.data.objects.new(p.name, me)
    coll.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    if p.closed:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    for f in bm.faces:
        f.smooth = False
    bm.to_mesh(me)
    bm.free()
    return ob


def clean_mesh(ob, recalc=True):
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-5)
    bad = [f for f in bm.faces if f.calc_area() < 1e-9]
    if bad:
        bmesh.ops.delete(bm, geom=bad, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    for f in bm.faces:
        f.smooth = False
    bm.to_mesh(me)
    bm.free()


def non_manifold(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    n = sum(1 for e in bm.edges if not e.is_manifold)
    bm.free()
    return n


def union_into(base, others, coll_tmp):
    if not others:
        return
    for o in others:
        for c in list(o.users_collection):
            c.objects.unlink(o)
        coll_tmp.objects.link(o)
    mod = base.modifiers.new("Union", "BOOLEAN")
    mod.operation = "UNION"
    mod.operand_type = "COLLECTION"
    mod.collection = coll_tmp
    mod.solver = "EXACT"
    try:
        mod.use_self = True
    except AttributeError:
        pass
    with bpy.context.temp_override(object=base, active_object=base):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    for o in others:
        me = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.meshes.remove(me)


def join(base, others):
    if not others:
        return
    with bpy.context.temp_override(active_object=base, object=base,
                                   selected_editable_objects=[base] + others, selected_objects=[base] + others):
        bpy.ops.object.join()


def assemble(asset, groups, parts_all, palette_path, coll_name):
    """groups: [(nome_obj, [partes fechadas], [decalques], pivo ou None)]. Devolve objetos e paleta."""
    cols = []
    for p in parts_all:
        cols += p.c
    img, mat, uv_of, pal = make_palette(asset + "_Palette", palette_path, cols)
    coll = bpy.data.collections.new(coll_name)
    bpy.context.scene.collection.children.link(coll)
    tmp = bpy.data.collections.new("_tmp_union")
    bpy.context.scene.collection.children.link(tmp)
    objs = []
    for (oname, closed, decals, pivot) in groups:
        obs = [part_object(p, mat, uv_of, coll) for p in closed]
        base = obs[0]
        union_into(base, obs[1:], tmp)
        clean_mesh(base, recalc=True)
        nm = non_manifold(base)
        dobs = [part_object(p, mat, uv_of, coll) for p in decals]
        join(base, dobs)
        clean_mesh(base, recalc=False)
        base.name = oname
        base.data.name = oname
        if pivot is not None:
            pv = Vector(pivot)
            for v in base.data.vertices:
                v.co -= pv
            base.location = pv
        objs.append((base, nm))
    bpy.data.collections.remove(tmp)
    img.pack()
    return objs, pal, img, mat


def tri_count(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


def export_all(objs, glb, fbx, blend):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_apply=True)
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, object_types={"MESH"}, apply_unit_scale=True,
                             apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
                             mesh_smooth_type="FACE", path_mode="STRIP")
    bpy.ops.wm.save_as_mainfile(filepath=blend, copy=True, compress=True)


# ---------------- previas ----------------
def save_np(arr, path):
    h, w = arr.shape[:2]
    im = bpy.data.images.new("tmp_out", w, h, alpha=True)
    im.pixels.foreach_set(arr.astype(np.float32).ravel())
    im.filepath_raw = path
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def load_np(path):
    im = bpy.data.images.load(path)
    w, h = im.size
    a = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)


def srgb2lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


class Studio:
    def __init__(s, bg_hex="#456087"):
        sc = bpy.context.scene
        s.scene = sc
        for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
            try:
                sc.render.engine = eng
                break
            except TypeError:
                pass
        try:
            sc.eevee.taa_render_samples = 32
        except AttributeError:
            pass
        sc.view_settings.view_transform = "Standard"
        world = bpy.data.worlds.new("V2World")
        world.use_nodes = True
        nt = world.node_tree
        bg = nt.nodes.get("Background")
        bg.inputs[0].default_value = (0.85, 0.88, 1.0, 1.0)
        bg.inputs[1].default_value = 0.3
        bg2 = nt.nodes.new("ShaderNodeBackground")
        r, g, b = (srgb2lin(x) for x in hexc(bg_hex))
        bg2.inputs[0].default_value = (r, g, b, 1.0)
        lp = nt.nodes.new("ShaderNodeLightPath")
        mix = nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
        nt.links.new(bg.outputs[0], mix.inputs[1])
        nt.links.new(bg2.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], nt.nodes.get("World Output").inputs[0])
        sc.world = world
        for nm, dvec, en in (("Key", Vector((-0.25, -0.45, 1.0)), 3.4), ("Fill", Vector((0.6, -0.8, 0.1)), 0.5)):
            ld = bpy.data.lights.new(nm, "SUN")
            ld.energy = en
            ld.angle = math.radians(25)
            lo = bpy.data.objects.new(nm, ld)
            lo.rotation_euler = dvec.normalized().to_track_quat("Z", "Y").to_euler()
            sc.collection.objects.link(lo)
        s.cam_d = bpy.data.cameras.new("Cam")
        s.cam_d.type = "ORTHO"
        s.cam_d.clip_end = 400.0
        s.cam = bpy.data.objects.new("Cam", s.cam_d)
        sc.collection.objects.link(s.cam)
        sc.camera = s.cam

    def shot(s, path, dv, target, scale, rx=900, ry=720):
        sc = s.scene
        sc.render.resolution_x, sc.render.resolution_y = rx, ry
        s.cam_d.ortho_scale = scale
        s.cam.location = Vector(target) + Vector(dv).normalized() * 50
        s.cam.rotation_euler = (Vector(target) - s.cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)


VIEWS = {"frente": Vector((1, 0.0001, 0.06)), "lado": Vector((0.0001, -1, 0.04)), "tras": Vector((-1, 0.0001, 0.06)),
         "cima": Vector((0.0001, 0.0001, 1)), "tres_quartos": Vector((0.8, -1, 0.55))}


def previews(prefix, prev_dir, objs, scale, ref, crop, cmp_dv, cmp_scale, cmp_shift=Vector()):
    os.makedirs(prev_dir, exist_ok=True)
    st = Studio()
    vs = []
    for o in objs:
        vs += [o.matrix_world @ v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    tgt = (mn + mx) / 2
    for nm, dv in VIEWS.items():
        st.shot(os.path.join(prev_dir, "%s_%s.png" % (prefix, nm)), dv, tgt, scale)
    if ref and os.path.exists(ref):
        r = load_np(ref)
        H = r.shape[0]
        x0, y0, x1, y1 = crop
        r = r[H - y1:H - y0, x0:x1]
        fp = os.path.join(prev_dir, "_tmp_cmp_%s.png" % prefix)
        st.shot(fp, cmp_dv, tgt + cmp_shift, cmp_scale, x1 - x0, y1 - y0)
        mine = load_np(fp)
        os.remove(fp)
        save_np(np.concatenate([r, mine], axis=1), os.path.join(prev_dir, "%s_comparacao.png" % prefix))
