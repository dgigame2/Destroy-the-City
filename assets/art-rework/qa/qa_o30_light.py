# same neon simulation as objects/b_neon.py, light background + 96 px, written only under qa/
import os
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(ROOT + "/objects/b_neon.py", encoding="utf-8").read()
for tag, rgb in (("light", "(0.75, 0.8, 0.86, 1)"), ("dark", "(0.012, 0.016, 0.023, 1)")):
    s = src.replace("(0.09, 0.09, 0.11, 1)", rgb).replace('"previews", "objects", f"_n{i}.png"', f'"..", "qa", "renders", "objB_r5", f"_n{{i}}_{tag}.png"').replace('"previews", "objects", name + ".png"', f'"..", "qa", "renders", "objB_r5", "neon_{tag}.png"').replace("resolution_y = 420", "resolution_y = 96").replace("resolution_x = sc", "resolution_x = sc").replace('os.path.join(da.ROOT, ', 'os.path.join(da.ROOT, ')
    s = s.replace('"..", "qa"', '"qa"')
    exec(compile(s, "neon", "exec"), {"__file__": ROOT + "/objects/b_neon.py"})
