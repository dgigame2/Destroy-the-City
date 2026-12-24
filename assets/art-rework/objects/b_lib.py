# Helpers dos Objects O17-O33 (sobre lib/da_lib.py).
import sys, os, math
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "lib"))
import bpy, bmesh
import da_lib as da
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

PI, TAU = math.pi, math.tau
RX, RY = (PI / 2, 0, 0), (0, PI / 2, 0)   # cilindro deitado em Y / em X

def circ(n, i, off=0.0):
    a = TAU * i / n + off
    return math.cos(a), math.sin(a)

def ry(y, rx, rz, cz=0.0, n=12, cx=0.0, off=None):
    """anel no plano XZ (loft ao longo de Y)."""
    off = PI / n if off is None else off
    if rx <= 0: return [Vector((cx, y, cz))]
    return [Vector((cx + rx * c, y, cz + rz * s)) for c, s in (circ(n, i, off) for i in range(n))]

def rz(z, rx, ry_, cx=0.0, cy=0.0, n=12, off=None):
    off = PI / n if off is None else off
    if rx <= 0: return [Vector((cx, cy, z))]
    return [Vector((cx + rx * c, cy + ry_ * s, z)) for c, s in (circ(n, i, off) for i in range(n))]

def bar(m, part, p0, p1, r, color, segs=6, r2=None):
    p0, p1 = Vector(p0), Vector(p1); d = p1 - p0
    rot = d.to_track_quat("Z", "Y").to_euler()
    m.cyl(part, r, d.length, (p0 + p1) / 2, color, segs=segs, r2=r2, rot=rot)

def strip(m, part, pts, widths, th, color, side=None):
    """fita/chama/cauda: secao losango ao longo de pts; largura 0 = ponta. color = hex ou f(j,s)."""
    pts = [Vector(p) for p in pts]; rings = []
    for i, (p, w) in enumerate(zip(pts, widths)):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        s = Vector(side) if side else t.cross(Vector((0, 0, 1)))
        s = (s - t * s.dot(t)).normalized(); u = t.cross(s)
        if w <= 0: rings.append([p]); continue
        k = th if not callable(th) else th(i)
        rings.append([p + s * w / 2, p + u * k / 2, p - s * w / 2, p - u * k / 2])
    m.loft(part, rings, color)

def octa(m, part, r, at, color):
    at = Vector(at)
    m.loft(part, [[at - Vector((0, 0, r))], [at + Vector((r * c, r * s, 0)) for c, s in (circ(4, i) for i in range(4))],
                  [at + Vector((0, 0, r))]], color, cap=False)

def mirror(pts):
    return [Vector((-p[0], p[1], p[2])) for p in pts]

def finish(m, extra=None, size=4.0, post=None):
    """centraliza, escala para maior lado = size, normais para fora, exporta e gera previa."""
    allv = [v for p in m.parts.values() for v in p["v"]]
    lo = Vector([min(v[i] for v in allv) for i in range(3)]); hi = Vector([max(v[i] for v in allv) for i in range(3)])
    c, k = (lo + hi) / 2, size / max(hi - lo)
    for mm in [m] + ([extra] if extra else []):
        for p in mm.parts.values():
            p["v"] = [(v - c) * k for v in p["v"]]; p["pivot"] = (p["pivot"] - c) * k
            bm = bmesh.new(); vs = [bm.verts.new(v) for v in p["v"]]
            fs = [bm.faces.new([vs[i] for i in f]) for f in p["f"]]
            bmesh.ops.recalc_face_normals(bm, faces=[f for i, f in enumerate(fs) if i not in p.get("open", ())]); bm.verts.index_update()
            p["f"] = [tuple(v.index for v in f.verts) for f in fs]; bm.free()
    folder = os.path.join(da.ROOT, "objects", m.name)
    if extra:
        da.reset(); extra.build(); extra.export(folder, 300)
    da.reset(); m.build()
    if post: post(m)
    st = m.export(folder, 1500)
    print("STAT", m.name, st["tris"], st["size"], len(st["colors"]), list(st["parts"]))
    sc = bpy.context.scene; sc.display.shading.show_backface_culling = True
    if post: sc.display.shading.show_specular_highlight = False
    da.preview(os.path.join(da.ROOT, "previews", "objects", m.name + ".png"))

def run(fns):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for k, f in fns.items():
        if not args or k in args:
            da.reset(); f()

def plate(m, part, pts, th, color):
    """poligono plano 3D (convexo ou nao) com espessura th; fechado."""
    pts = [Vector(p) for p in pts]; n = len(pts)
    nr = Vector((0, 0, 0))
    for a, b in zip(pts, pts[1:] + pts[:1]): nr += a.cross(b)
    d = nr.normalized() * th / 2
    verts = [p - d for p in pts] + [p + d for p in pts]
    faces = [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    m.add(part, verts, faces, color)

def surface(m, part):
    p = m.parts[part]
    return BVHTree.FromPolygons([v.copy() for v in p["v"]], [list(f) for f in p["f"]])

def hit(bvh, origin, d, off):
    d = Vector(d).normalized()
    loc, nor, _, _ = bvh.ray_cast(Vector(origin) + d * 20, -d)
    return loc + (nor if nor.dot(d) > 0 else -nor) * off

def sheet(m, part, verts, faces, color):
    """faces abertas com orientacao ja correta (CCW vista de fora)."""
    p = m.parts[part]; n = len(p["f"])
    m.add(part, verts, faces, color)
    p.setdefault("open", set()).update(range(n, len(p["f"])))

def decal(m, part, bvh, origin, d, radii, color, off=0.035, turn=0.0):
    """mancha irregular colada na superficie (8 pontos, 2 aneis, 24 tris)."""
    d = Vector(d).normalized()
    a = d.orthogonal().normalized(); a.rotate(Matrix.Rotation(turn, 3, d)); b = d.cross(a)
    V = [hit(bvh, origin, d, off)]
    for k in (0.55, 1.0):
        for i, r in enumerate(radii):
            c, s = circ(8, i)
            V.append(hit(bvh, origin, d + (a * c + b * s) * r * k, off))
    F = []
    for i in range(8):
        q = (i + 1) % 8
        F += [(0, 1 + i, 1 + q), (1 + i, 9 + i, 9 + q), (1 + i, 9 + q, 1 + q)]
    sheet(m, part, V, F, color)

def xform(m, names, about, k=1.0, move=(0, 0, 0)):
    about, move = Vector(about), Vector(move)
    for n in names:
        p = m.parts[n]
        p["v"] = [about + (v - about) * k + move for v in p["v"]]
        p["pivot"] = about + (p["pivot"] - about) * k + move

def shell(m, part, rings, color):
    """loft do avesso (faces para dentro): com backface culling so aparece a borda em volta do que esta dentro."""
    tmp = da.Model("tmp"); tmp.loft("a", rings, "000000", cap=False); p = tmp.parts["a"]
    bm = bmesh.new(); vs = [bm.verts.new(v) for v in p["v"]]
    fs = [bm.faces.new([vs[i] for i in f]) for f in p["f"]]
    bmesh.ops.recalc_face_normals(bm, faces=fs); bm.verts.index_update()
    sheet(m, part, p["v"], [tuple(v.index for v in f.verts)[::-1] for f in fs], color)
    bm.free()

def cull(m):
    """grava o culling no .blend/.glb (no Roblox: DoubleSided = false, que e o padrao)."""
    bpy.data.materials[m.name + "_Mat"].use_backface_culling = True
    bpy.context.scene.display.shading.show_backface_culling = True
