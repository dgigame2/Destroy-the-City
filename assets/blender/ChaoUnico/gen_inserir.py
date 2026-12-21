# Regera inserir_no_studio.luau a partir do manifest.json (usa a cópia v16 como modelo do resto do script).
import json, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
m = json.load(open(os.path.join(HERE, "manifest.json")))
src = open(os.path.join(HERE, "v16", "inserir_no_studio.luau"), encoding="utf8").read()
rows = "\n".join("\t%s = { Center = Vector3.new(%s, %s, %s), Size = Vector3.new(%s, %s, %s) }," %
                 (b["Name"], *b["Center"], *b["Size"]) for b in m["Blocks"])
src = re.sub(r"local LAYOUT_VERSION, MAP, SCALE = .*\n",
             'local LAYOUT_VERSION, MAP, SCALE = %d, "%s", %s\n' % (m["LayoutVersion"], m["Map"], m["Scale"]), src)
src = re.sub(r"local BLOCKS = \{\n.*?\n\}", lambda _: "local BLOCKS = {\n" + rows + "\n}", src, flags=re.S)
open(os.path.join(HERE, "inserir_no_studio.luau"), "w", encoding="utf8").write(src)
print("inserir OK v%d" % m["LayoutVersion"])
