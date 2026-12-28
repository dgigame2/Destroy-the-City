# Junta os modelos otimizados num GLB: por modelo, uma malha "Base" com todas as cores fixas (textura paleta.png,
# um quadradinho por cor) + uma malha por papel que muda de cor ou de material. Gera tambem o CityNearConfig.
# Entram tambem as malhas das animacoes dos objetos (O_<objeto>_<n>), que o jogo montava vertice por vertice.
# Uso: blender -b --factory-startup -P assets/perto/montar.py -- <pasta json>
import bpy, sys, json, os, re, glob
import numpy as np
SRC = sys.argv[sys.argv.index("--") + 1]; HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, "..", "..")
SPECIAL = {"Light", "Water", "Window", "Glass", "Ice", "TowerGlass"}   # neon, reflexo ou transparencia (Builder)
t = open(os.path.join(ROOT, "src/shared/Config/MapConfig.luau"), encoding="utf8").read()
PAL = {}
for block in (t[t.index("local BASE"):t.index("local function palette")], t[t.index("Palette = palette({"):t.index("Biome = biome({")]):
    for r, l in re.findall(r"\n\t+(\w+) = \{ (\{.*?\}) \},", block): PAL[r] = [tuple(int(x) for x in c.split(",")) for c in re.findall(r"\{ ([\d, ]+) \}", l)]
fixed = lambda r: r not in SPECIAL and len(set(PAL[r])) == 1
D = {}
for f in sorted(glob.glob(SRC + "/*.json")): d = json.load(open(f)); D[d["k"]] = d
hexa = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)); colors = {}
def color(c, p): return colors.setdefault(hexa(c) if p else PAL[c][0], len(colors))
GR = {}
for k, d in D.items():
    p = d["src"] == "P"; g = GR[k] = {}
    for c, V, F, L in d["new"]: g.setdefault("Base" if p or fixed(c) else c, []).append((color(c, p) if p or fixed(c) else None, V, F, L))
motion = json.load(open(os.path.join(ROOT, "default.project.json"), encoding="utf8"))["tree"]["ReplicatedStorage"]["WindMotionClips"]; CLIPS = {}
for k, v in motion.items():
    if k[0] == "$": continue
    p = os.path.join(ROOT, v["$path"]); files = [p] if os.path.isfile(p) else sorted(glob.glob(p + "/*"))
    CLIPS[k] = json.loads("".join(open(f, encoding="utf8").read() for f in files))["meshes"]
    for sh in CLIPS[k]:
        for c in sh[2]: colors.setdefault(tuple(c), len(colors))
N, CELL = 32, 16; assert len(colors) <= N * N; px = np.ones((N * CELL, N * CELL, 4), np.float32)
for c, i in colors.items(): y, x = divmod(i, N); px[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL, :3] = [v / 255 for v in c]
bpy.ops.wm.read_factory_settings(use_empty=True)
im = bpy.data.images.new("paleta", N * CELL, N * CELL); im.pixels.foreach_set(px.ravel()); im.filepath_raw = os.path.join(HERE, "paleta.png"); im.file_format = "PNG"; im.save()
m = bpy.data.materials.new("paleta"); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 1
tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = im; nt.links.new(tx.outputs[0], b.inputs[0])
plain = bpy.data.materials.new("lisa"); out = []; total = 0; n3 = lambda v: "{ " + ", ".join(f"{x:.3f}".rstrip("0").rstrip(".") for x in v) + " }"
for k, g in sorted(GR.items()):
    out.append(f"\t{k} = {{")
    for name in sorted(g, key=lambda r: (r != "Base", r)):
        V, F, L, U = [], [], [], []
        for ci, v, f, l in g[name]:
            n = len(V); V += v; F += [[i + n for i in q] for q in f]; L += [x for q in l for x in q]
            uv = (0, 0) if ci is None else ((ci % N + .5) / N, (ci // N + .5) / N); U += [uv] * sum(len(q) for q in f)
        me = bpy.data.meshes.new(f"N_{k}_{name}"); me.from_pydata(V, [], F); assert len(me.polygons) == len(F)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", [x for u in U for x in u]); me.materials.append(m if name == "Base" else plain)
        me.polygons.foreach_set("use_smooth", [True] * len(F)); me.normals_split_custom_set(L); me.update()
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(me.name, me)); used = np.array([V[i] for q in F for i in q]); lo, hi = used.min(0), used.max(0); s, c = hi - lo, (lo + hi) / 2
        total += sum(len(q) - 2 for q in F); role = "" if name == "Base" else f'Role = "{name}", '
        out.append(f'\t\t{{ {role}Mesh = "{me.name}", Size = {n3((s[0], s[2], s[1]))}, Center = {n3((c[0], c[2], -c[1]))} }},')
    out.append("\t},")
for k, shapes in sorted(CLIPS.items()):
    for i, (V, F, C) in enumerate(shapes, 1):   # girado 180: o Roblox desvira ao importar; sombreado liso, como no jogo
        me = bpy.data.meshes.new(f"O_{k}_{i}"); me.from_pydata([(-v[0] / 1e4, -v[1] / 1e4, v[2] / 1e4) for v in V], [], [[q - 1 for q in f[:3]] for f in F]); assert len(me.polygons) == len(F)
        cell = [colors[tuple(C[f[3] - 1])] for f in F]
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", [x for c in cell for _ in range(3) for x in ((c % N + .5) / N, (c // N + .5) / N)]); me.materials.append(m)
        me.polygons.foreach_set("use_smooth", [True] * len(F)); me.update(); bpy.context.scene.collection.objects.link(bpy.data.objects.new(me.name, me))
bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "CidadePerto.glb"), export_format="GLB", export_yup=True)
open(os.path.join(ROOT, "src/shared/Config/CityNearConfig.luau"), "w", encoding="utf8", newline="\n").write('''--!strict
-- GERADO por assets/perto/montar.py (não editar à mão).
-- Modelos de perto otimizados: a malha sem Role tem as cores fixas na textura paleta.png; as com Role usam a cor da
-- paleta do mapa. Tamanho e centro no espaço do modelo (frente -Z). As malhas ficam em ReplicatedStorage.CityNear.

export type Piece = { Role: string?, Mesh: string, Size: { number }, Center: { number } }

local C: { [string]: { Piece } } = {
''' + "\n".join(out) + "\n}\n\nreturn table.freeze(C)\n")
print("GLB", len(D), "modelos", len(bpy.data.objects), "malhas", total, "tri", len(colors), "cores")
