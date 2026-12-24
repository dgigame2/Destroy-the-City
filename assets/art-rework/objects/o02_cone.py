# Exemplo de uso da base: O02 Cone. Objects: maior lado ~4 unidades, pivo do modelo no centro da extensao.
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "lib"))
import da_lib as da

da.reset()
m = da.Model("O02_Cone")
m.box("Base", (2.6, 2.6, 0.35), (0, 0, -1.82), "2B2A30", bevel=0.17)
m.cyl("Base", 1.1, 0.12, (0, 0, -1.6), "2B2A30", segs=14)
m.part("Bands", (0, 0, 0))
def cone_r(z): return 0.98 + (0.3 - 0.98) * (z + 1.65) / 3.65
for z0, z1, c in [(-1.65, -0.75, "F2701D"), (-0.75, -0.1, "F4F2EC"), (-0.1, 0.6, "F2701D"), (0.6, 1.2, "F4F2EC"), (1.2, 2.0, "F2701D")]:
    m.cyl("Bands" if c == "F4F2EC" else "Body", cone_r(z0), z1 - z0, (0, 0, (z0 + z1) / 2), c, segs=14, r2=cone_r(z1))
m.cyl("Body", 0.17, 0.02, (0, 0, 2.01), "7A3310", segs=14)
m.build()
out = os.path.join(da.ROOT, "objects", "O02_Cone")
print(m.export(out, 1500)["tris"])
da.preview(os.path.join(da.ROOT, "previews", "objects", "O02_Cone.png"))
