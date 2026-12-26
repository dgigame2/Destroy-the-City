"""Poe o texto (letra no estilo NOOB/PRO da referencia) nas thumbs de com_contorno/ e salva em prontas/."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."); W, H = 2720, 1530
F = r"C:\Windows\Fonts\comicbd.ttf"; PRETO = (14, 12, 20)

def letra(c, t):
    f = ImageFont.truetype(F, t); g = round(t * .035); m = Image.new("L", (t * 2, t * 2))
    ImageDraw.Draw(m).text((t // 2, t // 4), c, font=f, fill=255, stroke_width=g, stroke_fill=255)
    m = m.filter(ImageFilter.MedianFilter(13))  # tira o risco que o contorno da fonte deixa no L
    m = m.transform(m.size, Image.AFFINE, (1, .09, -.09 * t, 0, 1, 0), Image.BICUBIC)
    return m.crop((m.getbbox()[0], 0, m.getbbox()[2], m.height))

LAVA = ((255, 226, 60), (232, 24, 20), (70, 6, 12)); GELO = ((255, 255, 255), (96, 214, 255), (10, 44, 104))

def engorda(m, b):
    r = np.asarray(m)
    for i in range(32):
        s = Image.new("L", m.size); s.paste(m, (round(b * math.cos(i * math.pi / 16)), round(b * math.sin(i * math.pi / 16)))); r = np.maximum(r, np.asarray(s))
    return Image.fromarray(r)

def pintar(q, cor, b1, b2, fundo):
    """Mascara -> degrade de cor, borda branca, borda escura e, se fundo > 0, espessura 3D para baixo."""
    topo, base, escuro = cor; x0, y0, x1, y1 = q.getbbox(); r = Image.new("RGBA", q.size)
    u = np.clip((np.arange(q.height) - y0) / (y1 - y0), 0, 1)[:, None]; g = np.asarray(topo) * (1 - u) + np.asarray(base) * u
    g = Image.fromarray(np.repeat(g[:, None], q.width, 1).astype("uint8")); branca, fora = (engorda(q, b).filter(ImageFilter.GaussianBlur(1.3)) for b in (b1, b1 + b2))
    for k in range(fundo, -1, -4): r.paste(escuro + (255,), (0, k), fora)
    r.paste((255, 255, 255, 255), (0, 0), branca); r.paste(g, (0, 0), q)
    return r

def palavra(w, alt, ang=0, cor=None):
    """Camada RGBA da palavra com letras de `alt` px de altura."""
    t = round(alt * 1.28); x, pos, ant = t // 2, [], None
    for c in w:
        if c == " ": x += round(t * .32); ant = None; continue
        m = letra(c, t); a = np.asarray(m) > 128
        if ant is not None:
            r = np.where(ant.any(1), ant.shape[1] - ant[:, ::-1].argmax(1), -9999); l = np.where(a.any(1), a.argmax(1), 9999)
            k = (l - r).min() + ant.shape[1]; x += round(t * .035) - min(k, round(a.shape[1] * .3))  # folga real entre as formas
        pos.append((m, x)); x += m.width; ant = a
    q = Image.new("L", (x + t // 2, t * 2))
    for m, px in pos: q.paste(255, (px, 0), m)
    if cor:
        r = pintar(q, cor, round(alt * .05), round(alt * .065), round(alt * .1))
        if ang: r = r.rotate(ang, Image.BICUBIC, expand=True)
        return r.crop(r.getbbox())
    b = max(3, round(alt * .075))
    disco = q
    for i in range(32):
        s = Image.new("L", q.size); s.paste(q, (round(b * math.cos(i * math.pi / 16)), round(b * math.sin(i * math.pi / 16)))); disco = Image.fromarray(np.maximum(np.asarray(disco), np.asarray(s)))
    r = Image.new("RGBA", q.size); r.paste(PRETO + (255,), (0, 0), disco); r.paste((255, 255, 255, 255), (0, 0), q)
    if ang: r = r.rotate(ang, Image.BICUBIC, expand=True)
    return r.crop(r.getbbox())

def seta(p0, p1, p2, e):
    """Seta vermelha curva (Bezier) com borda branca e preta."""
    pts = [tuple((1-u)**2*a + 2*u*(1-u)*b + u*u*c for a, b, c in zip(p0, p1, p2)) for u in np.linspace(0, 1, 60)]
    dx, dy = p2[0]-p1[0], p2[1]-p1[1]; n = math.hypot(dx, dy); dx, dy = dx/n, dy/n
    q = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(q)
    for cor, k in ((PRETO, e*.62), ((255, 255, 255), e*.34), ((240, 28, 40), 0)):
        for i, (x, y) in enumerate(pts[:-4]):
            r = e * (.22 + .3 * i / 60) + k; d.ellipse((x-r, y-r, x+r, y+r), fill=cor)
        c = (p2[0]-dx*e*.6, p2[1]-dy*e*.6); s = e*1.25 + k*1.5
        d.polygon([(c[0]+dx*s*1.15, c[1]+dy*s*1.15)] + [(c[0]-dx*s*.6+j*dy*s, c[1]-dy*s*.6-j*dx*s) for j in (1, -1)], fill=cor)
    return q

def seta_boa(p0, p1, p2, e):
    """Seta em curva: rabo fino que engrossa, ponta larga de cantos redondos, degrade e bordas."""
    u = np.linspace(0, 1, 80)[:, None]; p0, p1, p2 = (np.asarray(p, float) for p in (p0, p1, p2))
    c = (1-u)**2*p0 + 2*u*(1-u)*p1 + u*u*p2; d = 2*(1-u)*(p1-p0) + 2*u*(p2-p1); d /= np.hypot(d[:, :1], d[:, 1:]); n = np.stack([-d[:, 1], d[:, 0]], 1)
    k = 66; l = e * (.16 + .36 * u[:k]); D, N, B = d[-1], n[-1], c[k-1]; N = n[k-1]
    pts = np.concatenate([c[:k] + n[:k]*l, [B + N*e*1.15 - d[k-1]*e*.25, p2, B - N*e*1.15 - d[k-1]*e*.25], (c[:k] - n[:k]*l)[::-1]])
    m = Image.new("L", (W, H)); ImageDraw.Draw(m).polygon([tuple(v) for v in pts], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(e * .13)).point(lambda v: max(0, min(255, (v - 118) * 12)))
    return pintar(m, ((255, 92, 70), (222, 10, 28), PRETO), round(e * .17), round(e * .17), 0)

def limpar(im, base, caixas):
    """Troca so a forma do texto antigo pela cena original sem texto, com a cor igualada aos poucos em volta."""
    a = np.asarray(im).astype(float); o = np.asarray(Image.open(os.path.join(A, base)).convert("RGB").resize((W, H), Image.LANCZOS)).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    velho = (a.min(2) > 225) | ((r < 45) & (g < 45) & (b < 70)) | ((r < 110) & (g < 30) & (b < 45)) | ((r > 190) & (g < 150) & (b < 75))
    cx = np.zeros((H, W), bool)
    for x0, y0, x1, y1 in caixas: cx[y0:y1, x0:x1] = True
    m = Image.fromarray(((velho & cx) * 255).astype("uint8")).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.MaxFilter(25))
    dentro = np.asarray(m) > 0; m = np.asarray(m.filter(ImageFilter.GaussianBlur(4))).astype(float)[..., None] / 255
    bl = lambda z: np.asarray(Image.fromarray(z.astype("float32")).resize((40, 22), Image.BOX).resize((W, H), Image.BILINEAR))
    lim = (~dentro) & (np.abs(a - o).max(2) < 70); peso = bl(lim.astype(float)) + 1e-3
    cor = np.stack([bl((a - o)[..., k] * lim) / peso for k in range(3)], 2)
    return Image.fromarray((a * (1 - m) + np.clip(o + cor, 0, 255) * m).astype("uint8"))

# nome: [(palavra, centro x, centro y, altura, angulo)], setas
T = {
 "torre": ([], []),
 "mesma_rua": ([("LVL 1", 690, 885, 150, 0, GELO), ("LVL 24", 2045, 1335, 270, 5, LAVA)], []),
 "caminho": ([("YOU!", 430, 700, 235, 5)], [((875, 660), (1075, 760), (800, 1050), 70, seta_boa)]),
 "engole_tudo": ([], []), "arremesso": ([], []), "casa_partida": ([], []),
 "you": ([("YOU!", 400, 1235, 235, 4)], [((850, 1300), (1040, 1400), (1215, 1185), 60, seta)]),
 "lvl1_lvl999": ([("LVL 1", 505, 700, 160, 0, GELO), ("LVL 999", 2150, 1190, 235, 6, LAVA)], []),
 "buraco_negro": ([("HELP!", 520, 1340, 240, 5)], []),
 "batalha": ([], []),
 "funil": ([("WHOA!", 430, 230, 195, 5)], []),
}
LIMPA = {"you": ("para_ia/1_rip_the_tower_sem_texto.png", [(55, 1060, 790, 1360), (740, 1170, 1250, 1390)]),
         "lvl1_lvl999": ("para_ia/2_lvl1_to_lvl24_sem_texto.png", [(290, 610, 720, 790), (1620, 990, 2720, 1370)])}
if __name__ == "__main__":
    os.makedirs(os.path.join(A, "prontas"), exist_ok=True)
    folha = Image.new("RGB", (4 * 724 - 4, 3 * 409 - 4), "#15171c")
    for i, (n, (ps, ss)) in enumerate(T.items()):
        f = os.path.join(A, "prontas", n + ".png")
        if sys.argv[1:] and n not in sys.argv[1:]: folha.paste(Image.open(f).resize((720, 405), Image.LANCZOS), (i % 4 * 724, i // 4 * 409)); continue  # so refaz as pedidas
        im = Image.open(os.path.join(A, "com_contorno", n + ".jpg")).convert("RGB"); assert im.size == (W, H), (n, im.size)
        if n in LIMPA: im = limpar(im, *LIMPA[n])
        for *s, fn in ss: c = fn(*s); im.paste(c, (0, 0), c)
        for w, x, y, alt, ang, *cor in ps:
            c = palavra(w, alt, ang, *cor); p = tuple(max(45, min(v - k // 2, L - 45 - k)) for v, k, L in ((x, c.width, W), (y, c.height, H))); im.paste(c, p, c)
            if p[0] < 0 or p[1] < 0 or p[0] + c.width > W or p[1] + c.height > H: print("SAI DA TELA", n, w, p, c.size)
        im.resize((1920, 1080), Image.LANCZOS).save(os.path.join(A, "prontas", n + ".png"), compress_level=3); folha.paste(im.resize((720, 405), Image.LANCZOS), (i % 4 * 724, i // 4 * 409))
    folha.save(os.path.join(A, "prontas/_todas_juntas.jpg"), quality=93)
