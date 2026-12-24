"""Base comum do retrabalho de arte. Rodar headless:
  blender --background --factory-startup --python meu_script.py
No script: sys.path.insert(0, <pasta lib>); import da_lib as da
Convencoes: Z para cima, FRENTE = -Y (o GLB chega virado 180 no Roblox), cores chapadas em atlas de paleta.
"""
import bpy, bmesh, math, os, json
from mathutils import Vector, Matrix, Euler

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def _lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

class Model:
    """Um modelo = varias pecas (objetos) com pivo proprio, um material, uma paleta."""
    def __init__(self, name):
        self.name, self.pal, self.parts = name, [], {}

    def color(self, hexc):
        hexc = hexc.upper().lstrip("#")
        if hexc not in self.pal: self.pal.append(hexc)
        return self.pal.index(hexc)

    def part(self, name, pivot=(0, 0, 0)):
        if name not in self.parts:
            self.parts[name] = {"pivot": Vector(pivot), "v": [], "f": [], "c": []}
        return name

    def add(self, part, verts, faces, color):
        """verts em coordenadas do MODELO. color = hex ou lista de hex por face."""
        p = self.parts[self.part(part)]
        n = len(p["v"]); p["v"] += [Vector(v) for v in verts]
        p["f"] += [tuple(i + n for i in f) for f in faces]
        cols = color if isinstance(color, list) else [color] * len(faces)
        p["c"] += [self.color(c) for c in cols]

    def _bm(self, part, bm, color, at, rot, scale):
        m = Matrix.LocRotScale(Vector(at), Euler(rot), Vector(scale))
        bm.verts.index_update(); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.add(part, [m @ v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], color)
        bm.free()

    def box(self, part, size, at, color, rot=(0, 0, 0), bevel=0.0):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=bevel, segments=1, affect="EDGES")
        self._bm(part, bm, color, at, rot, (1, 1, 1))

    def cyl(self, part, r, h, at, color, segs=12, r2=None, rot=(0, 0, 0), scale=(1, 1, 1)):
        """cilindro/cone no eixo Z local, centrado em at."""
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r if r2 is None else r2, depth=h)
        self._bm(part, bm, color, at, rot, scale)

    def ball(self, part, r, at, color, sub=2, scale=(1, 1, 1), rot=(0, 0, 0)):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
        self._bm(part, bm, color, at, rot, scale)

    def prism(self, part, pts, depth, color, axis="X", at=(0, 0, 0)):
        """extruda um poligono 2D. axis X: pts=(y,z); Y: pts=(x,z); Z: pts=(x,y). CCW."""
        n, d = len(pts), depth / 2
        def p3(a, b, t):
            return {"X": (t, a, b), "Y": (a, t, b), "Z": (a, b, t)}[axis]
        verts = [p3(a, b, -d) for a, b in pts] + [p3(a, b, d) for a, b in pts]
        faces = [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
        faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        bm = bmesh.new(); vs = [bm.verts.new(v) for v in verts]
        for f in faces: bm.faces.new([vs[i] for i in f])
        self._bm(part, bm, color, at, (0, 0, 0), (1, 1, 1))

    def loft(self, part, rings, color, cap=True):
        """aneis de pontos (mesmo tamanho, ou 1 ponto = ponta). color = hex ou f(j, s)->hex."""
        verts, idx, faces, cols = [], [], [], []
        for ring in rings:
            idx.append(list(range(len(verts), len(verts) + len(ring)))); verts += ring
        col = color if callable(color) else (lambda j, s: color)
        for j, (a, b) in enumerate(zip(idx, idx[1:])):
            for s in range(max(len(a), len(b))):
                q = (s + 1) % max(len(a), len(b))
                if len(a) == 1: faces.append((a[0], b[q], b[s]))
                elif len(b) == 1: faces.append((a[s], a[q], b[0]))
                else: faces.append((a[s], a[q], b[q], b[s]))
                cols.append(col(j, s))
        if cap:
            for j, e in ((0, idx[0][::-1]), (len(rings) - 2, idx[-1])):
                if len(e) > 1: faces.append(tuple(e)); cols.append(col(j, 0))
        self.add(part, verts, faces, cols)

    # ---------- saida ----------
    def build(self):
        sc = bpy.context.scene
        n = max(1, len(self.pal)); cell = 8
        img = bpy.data.images.new(self.name + "_Palette", n * cell, cell, alpha=True)
        px = []
        for _ in range(cell):
            for h in self.pal or ["FFFFFF"]:
                px += [int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, 1.0] * cell
        img.pixels = px; img.pack()
        mat = bpy.data.materials.new(self.name + "_Mat"); mat.use_nodes = True
        nt = mat.node_tree; bsdf = nt.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = 0.8
        tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img; tex.interpolation = "Closest"
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"]); nt.nodes.active = tex
        root = bpy.data.objects.new(self.name, None); sc.collection.objects.link(root)
        self.objects = {}
        for pname, p in self.parts.items():
            if not p["f"]: continue
            me = bpy.data.meshes.new(f"{self.name}_{pname}")
            me.from_pydata([v - p["pivot"] for v in p["v"]], [], p["f"]); me.update()
            uv = me.uv_layers.new(name="UVMap")
            for poly, ci in zip(me.polygons, p["c"]):
                for li in poly.loop_indices: uv.data[li].uv = ((ci + 0.5) / n, 0.5)
            me.materials.append(mat)
            o = bpy.data.objects.new(f"{self.name}_{pname}", me); o.location = p["pivot"]
            o.parent = root; sc.collection.objects.link(o); self.objects[pname] = o
        self.image = img
        return self

    def stats(self):
        dg = []
        lo, hi, parts = Vector((1e9,) * 3), Vector((-1e9,) * 3), {}
        for pname, p in self.parts.items():
            if not p["f"]: continue
            a = Vector([min(v[i] for v in p["v"]) for i in range(3)])
            b = Vector([max(v[i] for v in p["v"]) for i in range(3)])
            lo = Vector(map(min, lo, a)); hi = Vector(map(max, hi, b))
            parts[pname] = {"pivot": [round(x, 4) for x in p["pivot"]], "center": [round(x, 4) for x in (a + b) / 2],
                            "size": [round(x, 4) for x in b - a], "tris": sum(len(f) - 2 for f in p["f"])}
        allv = [v for p in self.parts.values() for v in p["v"]]
        return {"name": self.name, "axes": "blender Z-up, front -Y", "size": [round(x, 4) for x in hi - lo],
                "min": [round(x, 4) for x in lo], "max": [round(x, 4) for x in hi],
                "radius": round(max(math.hypot(v.x, v.y) for v in allv), 4),
                "tris": sum(p["tris"] for p in parts.values()), "colors": self.pal, "parts": parts}

    def export(self, folder, max_tris):
        """grava <name>.blend, .glb, _Palette.png, .json. Falha se estourar o orcamento de triangulos."""
        os.makedirs(folder, exist_ok=True)
        st = self.stats(); base = os.path.join(folder, self.name)
        assert st["tris"] <= max_tris, f"{self.name}: {st['tris']} tris > {max_tris}"
        self.image.filepath_raw = base + "_Palette.png"; self.image.file_format = "PNG"; self.image.save()
        bpy.ops.wm.save_as_mainfile(filepath=base + ".blend", compress=True)
        bpy.ops.export_scene.gltf(filepath=base + ".glb", export_format="GLB")
        with open(base + ".json", "w") as f: json.dump(st, f, indent=1)
        return st

# ---------- previas ----------
VIEWS = [("frente", 0, 8), ("costas", 180, 8), ("esquerda", -90, 8), ("direita", 90, 8), ("topo", 0, 89), ("3-4", 35, 32)]

def _setup_render(res, bg):
    sc = bpy.context.scene; sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading; sh.light = "STUDIO"; sh.color_type = "TEXTURE"; sh.show_cavity = True; sh.show_shadows = False
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    if not sc.world: sc.world = bpy.data.worlds.new("w")
    sc.world.color = bg
    cam = sc.camera
    if not cam:
        cam = bpy.data.objects.new("da_cam", bpy.data.cameras.new("da_cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"
    return sc, cam

def bounds():
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in bpy.context.scene.objects if o.type == "MESH" and not o.hide_render for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
    return lo, hi

def shoot(path, yaw, pitch, res=360, center=None, span=None, bg=(0.3, 0.3, 0.3)):
    sc, cam = _setup_render(res, bg)
    lo, hi = bounds()
    c = Vector(center) if center is not None else (lo + hi) / 2
    s = span or (hi - lo).length * 0.92
    y, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(y) * math.cos(p), -math.cos(y) * math.cos(p), math.sin(p)))
    cam.location = c + d * s * 4; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = s; cam.data.clip_end = s * 12
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)

def grid(paths, out, cols=3):
    """cola PNGs do mesmo tamanho numa folha."""
    ims = [bpy.data.images.load(p) for p in paths]
    w, h = ims[0].size; rows = math.ceil(len(ims) / cols)
    sheet = [0.15] * (w * cols * h * rows * 4)
    for k, im in enumerate(ims):
        px = list(im.pixels); cx, cy = (k % cols) * w, (rows - 1 - k // cols) * h
        for r in range(h):
            a = ((cy + r) * w * cols + cx) * 4
            sheet[a:a + w * 4] = px[r * w * 4:(r + 1) * w * 4]
    res = bpy.data.images.new("sheet", w * cols, h * rows, alpha=True); res.pixels = sheet
    res.filepath_raw = out; res.file_format = "PNG"; res.save()
    for im in ims: bpy.data.images.remove(im)
    bpy.data.images.remove(res)
    for p in paths: os.remove(p)

def preview(out, res=360, span=None, center=None):
    """prancha 3x2 igual as referencias: frente, costas, esquerda / direita, topo, 3/4."""
    os.makedirs(os.path.dirname(out), exist_ok=True)
    tmp = []
    for i, (n, yaw, pitch) in enumerate(VIEWS):
        p = f"{out}.{i}.png"; shoot(p, yaw, pitch, res, center, span); tmp.append(p)
    grid(tmp, out)
