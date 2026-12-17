# Gera assets/ui/icons_novos/shop_slab.png: o botao SHOP (placa + texto) igual a previa, fundo transparente, 4x.
import re, subprocess, sys, pathlib
sys.argv = ["x"]
import gerar_uis as g
W, H, P = 200, 84, 12
mid = (H - 8) / 2
text = g.t(119, mid, "SHOP", 36, "c").replace("font-size:36px;", "font-size:36px;-webkit-text-stroke:6px #000;")
css = re.sub(r"@media[^{]*reduced[^{]*\{.*?\}\s*\}", "", g.CSS, flags=re.S)
here = pathlib.Path(__file__).parent
CHROME = "C:/Program Files/Google/Chrome/Application/chrome.exe"
def shot(name, inner):
    html = ('<!doctype html><meta charset="utf-8"><link href="https://fonts.googleapis.com/css2?family=Montserrat:wght@900&display=swap" rel="stylesheet">'
            f'<style>{css} html,body{{background:transparent!important;margin:0;padding:0}} .sl{{position:absolute}}</style>'
            f'<div style="position:relative;width:{W+2*P}px;height:{H+2*P}px">{inner}</div>')
    (here / f"{name}.html").write_text(html, encoding="utf-8")
    out = here.parent / f"assets/ui/icons_novos/{name}.png"
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--default-background-color=00000000",
        "--force-device-scale-factor=4", f"--window-size={W+2*P},{H+2*P}", "--virtual-time-budget=6000",
        f"--screenshot={out}", (here / f"{name}.html").as_uri()], check=True)
    print(out)
# placa sem texto; texto sozinho (vai por cima da cesta)
shot("shop_slab", g.slab(P, P, W, H, "red", "", 18, "k", "", False))
shot("shop_text", f'<div class="sl k" style="left:{P}px;top:{P}px;width:{W}px;height:{H}px;background:none">{text}</div>')
