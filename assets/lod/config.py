# cidade_lod.json -> src/shared/Config/CityLodConfig.luau (tamanho e centro de cada versao, em studs)
import json, os
HERE = os.path.dirname(os.path.abspath(__file__)); D = json.load(open(os.path.join(HERE, "cidade_lod.json")))
f = lambda v: "{ " + ", ".join(f"{x:g}" for x in v) + " }"
L = ["--!strict", "-- GERADO por assets/lod/config.py (não editar à mão).", "-- Versões simples dos modelos da cidade: tamanho e centro de cada malha, no espaço do modelo (frente -Z).",
     "-- Page/Card = página de textura das malhas e do PNG reto (assets/lod/malha_N.png e placa_N.png).", "",
     "export type Piece = { Size: { number }, Center: { number } }", "", "local C: { [string]: { [string]: any } } = {"]
for k, e in sorted(D.items()):
    L.append(f"\t{k} = {{"); L.append(f"\t\tPage = {e['page']},"); L.append(f"\t\tCard = {e['card']},")
    for lv in ("Det", "Mid", "Far", "PngF", "PngR"): L.append(f"\t\t{lv} = {{ Size = {f(e[lv]['size'])}, Center = {f(e[lv]['center'])} }},")
    L.append("\t},")
L += ["}", "", "return table.freeze(C)", ""]
open(os.path.join(HERE, "..", "..", "src/shared/Config/CityLodConfig.luau"), "w", encoding="utf8", newline="\n").write("\n".join(L)); print(len(D), "modelos")
