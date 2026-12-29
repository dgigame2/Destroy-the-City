# Explosao_6x6.png (fogo) -> Explosao_6x6_roxa.png, a do Mini Black Hole: laranja vira roxo e a fumaça fica lilás.
import os; from PIL import Image; import numpy as np
J = os.path.dirname(os.path.abspath(__file__)); im = Image.open(J + "/../Explosao_6x6.png").convert("RGBA"); a = im.getchannel("A"); h, s, v = [np.array(c).astype(float) for c in im.convert("RGB").convert("HSV").split()]
d = h * 360 / 255; d = np.where(d > 180, d - 360, d); n = np.clip(268 + d * .6, 255, 310) * 255 / 360; s2 = np.where(s < 70, np.maximum(s, 34), s * .85); v2 = np.where(s < 70, v, np.minimum(255, v * 1.05))
o = Image.merge("HSV", [Image.fromarray(c.astype("uint8")) for c in (n, s2, v2)]).convert("RGB"); o.putalpha(a); o.save(J + "/Explosao_6x6_roxa.png")
t = Image.new("RGBA", (600, 600), (90, 140, 200, 255)); t.alpha_composite(o.resize((600, 600))); t.save("C:/Users/Win11-User/AppData/Local/Temp/claude/s/714024969565/scratchpad/w/tex/roxa.png")
