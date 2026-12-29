# destrocos.json + aviao.json -> src/shared/Config/ObjectFxTakes.luau (movimentos assados no Blender). Uso: python assets/blender/ObjectFx/gerar.py
import json, os
H = os.path.dirname(os.path.abspath(__file__)); D = json.load(open(H + "/destrocos.json")); P = json.load(open(H + "/aviao.json"))
n = lambda v: (f"{v:.3f}".rstrip("0").rstrip(".") or "0").replace("-0", "0") if abs(v) < .0005 else f"{v:.3f}".rstrip("0").rstrip(".")
row = lambda r: "{ " + ", ".join(n(v) for v in r) + " }"
o = ["--!strict", "-- GERADO por assets/blender/ObjectFx/gerar.py (não editar à mão): movimentos feitos no Blender para os efeitos dos Objetos.", "-- Debris: por pedaço, chaves { x, y, z, qx, qy, qz, qw } a `Fps` por segundo, com o raio da explosão = 1.", "-- Plane: chaves { caminho 0..1, altura em aviões, nariz, inclinação, guinada (rad) }.", "-- stylua: ignore", "return table.freeze({", f"\tDebris = {{ Fps = {D['fps']}, Tracks = {{"]
for t in D["tracks"]: o.append(f"\t\t{{ Mesh = \"M_{t['mesh']}\", Size = {t['size']}, Keys = {{ " + ", ".join(row(k) for k in t["keys"]) + " } },")
o += ["\t} },", f"\tPlane = {{ Fps = {P['fps']}, Keys = {{ " + ", ".join(row(k) for k in P["rows"]) + " } },", "})", ""]
open(H + "/../../../src/shared/Config/ObjectFxTakes.luau", "w", encoding="utf8", newline="\n").write("\n".join(o))
