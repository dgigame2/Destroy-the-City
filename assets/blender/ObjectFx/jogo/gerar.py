# rigs.json -> src/shared/Config/ObjectFxRigs.luau. Uso: python assets/blender/ObjectFx/jogo/gerar.py
import json, os
H = os.path.dirname(os.path.abspath(__file__)); D = json.load(open(H + "/rigs.json"))
R = json.load(open(H + "/../../DragaoRoxo/jogo/rig.json"))  # Baby Dragon novo, com ossos: feito em DragaoRoxo/src/jogo.py
D["BabyDragon"] = {"Unit": R["Unit"], "Half": R["Half"], "Parts": [{"Name": "corpo", "Pivot": [0, 0, 0], "Offset": [0, 0, 0], "Size": R["Size"]}]}
n = lambda v: f"{v:.3f}".rstrip("0").rstrip(".").replace("-0", "0", 1) if abs(v) < .0005 else f"{v:.3f}".rstrip("0").rstrip(".")
v3 = lambda v: "Vector3.new(" + ", ".join(n(x) for x in v) + ")"
o = ["--!strict", "-- GERADO por assets/blender/ObjectFx/jogo/gerar.py (não editar à mão): bonecos dos Objetos feitos no Blender.", "-- Medidas em unidades do Blender (Unit = maior lado); frente = +X. Pivot = junta em relação à peça de cima.",
     "-- stylua: ignore", "export type Part = { Name: string, Mesh: string, Parent: string?, Pivot: Vector3, Offset: Vector3, Size: Vector3 }", "export type Rig = { Unit: number, Half: number, Tip: Vector3?, Tinted: boolean?, Parts: { Part } }", "local rigs: { [string]: Rig } = {"]
for k, r in D.items():
    o.append(f"\t{k} = {{ Unit = {n(r['Unit'])}, Half = {n(r['Half'])}," + (f" Tip = {v3(r['Tip'])}," if "Tip" in r else "") + (" Tinted = true," if r.get("Tinted") else "") + " Parts = {")
    for p in r["Parts"]:
        m = f"M_DX_{k}_{p['Name']}" if r["Unit"] != 1 else f"M_DX_{k}"
        o.append(f"\t\t{{ Name = \"{p['Name']}\", Mesh = \"{m}\"," + (f" Parent = \"{p['Parent']}\"," if p.get("Parent") else "") + f" Pivot = {v3(p['Pivot'])}, Offset = {v3(p['Offset'])}, Size = {v3(p['Size'])} }},")
    o.append("\t} },")
o += ["}", "return table.freeze(rigs)", ""]; s = "\n".join(o).replace("-- stylua: ignore\nexport", "export").replace("local rigs", "-- stylua: ignore\nlocal rigs")
open(H + "/../../../../src/shared/Config/ObjectFxRigs.luau", "w", encoding="utf8", newline="\n").write(s)
