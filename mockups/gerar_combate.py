# Previa dos botoes SKILL e ATTACK refeitos no mesmo estilo do menu da esquerda.
import os
import gerar_uis as g

W, H = 244, 64  # placa larga; o icone passa um pouco da borda direita


def stroke(txt):
    return txt.replace("font-size:25px;", "font-size:25px;-webkit-text-stroke:6px #000;")


def btn(x, y, color, name, cap, icon, tilt):
    inner = (g.slab(12, 9, 42, 42, "navy", cap, 9, "", "", True)
             + stroke(g.t(W / 2 - 2, (H - 8) / 2, name, 25, "c"))
             + g.i(icon, W - 26, (H - 8) / 2 - 2, 66, f"transform:rotate({tilt}deg);filter:drop-shadow(0 3px 0 #000);z-index:3;"))
    return g.sbtn(x, y, W, H, color, "", 28, inner, 18, icon, False)


def body():
    return (btn(24, 24, "purple", "SKILL", g.t(21, 20, "Q", 22), "skill", 10)
            + btn(24, 24 + 84, "cyan", "ATTACK", g.i("attack_mouse", 21, 20, 34), "blast", -8))


ANIM = """
.stage{isolation:isolate;overflow:visible}
.sl.k .t{background:linear-gradient(105deg,#fff 0 42%,#fff2a8 50%,#fff 58% 100%) 130% 0/300% 100% no-repeat;-webkit-background-clip:text;background-clip:text;color:transparent;animation:gleam 3.8s linear infinite}
@keyframes gleam{0%{background-position:130% 0}47%,100%{background-position:-30% 0}}
.sl.k:nth-child(2) .t{animation-delay:.8s}
.sl.k{transition:transform .12s cubic-bezier(.2,.8,.3,1)}.sl.k:hover{transform:scale(1.05)}.sl.k:active{transform:scale(.94)}
.sl.k:hover>img:last-of-type,.sl.k:hover img[style*="rotate"]{animation:hop .45s cubic-bezier(.2,.8,.3,1)}
@keyframes hop{0%{translate:0 0}40%{translate:0 -8px}100%{translate:0 0}}
"""
g.screens.clear()
g.screen("Botões de combate, PC", 200, body(), "sky", 420)
g.screen("Botões de combate, celular deitado", 200, body(), "night", 420)
html = ('<!doctype html><meta charset="utf-8"><title>SKILL e ATTACK</title>'
        '<link href="https://fonts.googleapis.com/css2?family=Montserrat:wght@900&display=swap" rel="stylesheet">'
        f"<style>{g.CSS}{ANIM}</style>{''.join(g.screens)}<script>{g.JS}</script>")
import re
html = re.sub(r"@media\(prefers-reduced-motion:reduce\)\{.*?\}\}?", "", html)
out = os.path.join(g.HERE, "combate.html")
open(out, "w", encoding="utf-8").write(html)
print(out)
