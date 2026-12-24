# Pagina local com tudo, item por item. Uso: python previews/galeria.py  ->  previews/galeria.html
import glob, os
os.chdir(os.path.dirname(os.path.abspath(__file__)))

def one(pat):
    f = sorted(glob.glob(pat))
    return f[0].replace("\\", "/") if f else None

def media(path, label):
    if not path:
        return f"<figure><figcaption>{label}: não existe</figcaption></figure>"
    tag = (f'<video src="{path}" autoplay loop muted controls></video>' if path.endswith(".mp4")
           else f'<a href="{path}"><img src="{path}" loading="lazy"></a>')
    return f"<figure>{tag}<figcaption>{label}</figcaption></figure>"

out = ["<!doctype html><meta charset=utf-8><title>Prévias do retrabalho visual</title>",
       "<style>body{background:#222;color:#eee;font:14px sans-serif;margin:16px}"
       "section{display:flex;gap:12px;flex-wrap:wrap;border-bottom:1px solid #555;padding:8px 0}"
       "h3{width:100%;margin:4px 0}figure{margin:0}img,video{max-width:460px;width:100%}"
       "a{color:#8cf}</style>",
       '<p><a href="#obj">Objects</a> · <a href="#tor">Tornados e skins</a> · <a href="#vfx">VFX das skills</a></p>',
       '<h2 id=obj>Objects (33)</h2><p>Água, fogo, raios e poeira nos vídeos são provisórios, não são o VFX final.</p>']
for n in range(1, 34):
    model = one(f"objects/O{n:02}_*.png")
    name = os.path.basename(model)[:-4]
    out.append(f"<section><h3>{name}</h3>" + media(model, "modelo") + media(one(f"anim/O{n:02}_*.mp4"), "animação")
               + media(one(f"anim/O{n:02}_*.png"), "quadros") + "</section>")
out.append("<h2 id=tor>Tornados (14) e skins (42)</h2><p>As skins usam a mesma animação do tornado base.</p>")
for n in range(1, 15):
    base = one(f"tornados/T{n:02}_*.png")
    out.append(f"<section><h3>{os.path.basename(base)[:-4]}</h3>" + media(base, "modelo")
               + media(one(f"anim/T{n:02}.mp4"), "idle")
               + "".join(media(one(f"tornados/{s}{n:02}_*.png"), t) for s, t in (("C", "Candy"), ("G", "Galaxy"), ("P", "Paintball")))
               + "</section>")
out.append("<h2 id=vfx>VFX das skills dos tornados (14)</h2>")
for n in range(1, 15):
    normal = one(f"vfx/Q{n:02}_*.png")
    out.append(f"<section><h3>{os.path.basename(normal)[:-4]}</h3>" + media(normal, "normal")
               + "</section>")
out.append("<section><h3>Versão Galaxy (roxa) das 14</h3>" + media("vfx/_galaxy.png", "Galaxy") + "</section>")
open("galeria.html", "w", encoding="utf-8").write("\n".join(out))
print("ok", sum(s.count("não existe") for s in out), "faltando")
