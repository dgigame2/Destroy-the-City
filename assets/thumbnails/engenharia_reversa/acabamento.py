"""Acabamento igual para todas as capas, a partir de base/<n>.png e _mask: brilho, luz de borda e contorno fino (preto + branco)."""
import numpy as np
from PIL import Image, ImageChops, ImageEnhance, ImageFilter
def cresce(a, px):
    """Dilatação octogonal exata: alterna cruz e quadrado."""
    for i in range(px):
        q = np.pad(a, 1, mode="edge"); n = q[1:-1, 1:-1] | q[:-2, 1:-1] | q[2:, 1:-1] | q[1:-1, :-2] | q[1:-1, 2:]
        a = n if i % 5 in (0, 2, 3) else n | q[:-2, :-2] | q[2:, 2:] | q[:-2, 2:] | q[2:, :-2]
    return a
def ilhas(q, valor, menor):
    """Pinta com o valor oposto as manchas de `valor` menores que `menor` (em pixels de 1/8)."""
    a = np.asarray(q) > 128; a = a if valor else ~a; visto = np.zeros_like(a); fora = np.asarray(q).copy(); h, w = a.shape
    for y0, x0 in zip(*np.nonzero(a)):
        if visto[y0, x0]: continue
        fila = [(y0, x0)]; visto[y0, x0] = True
        for y, x in fila:
            for v, u in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= v < h and 0 <= u < w and a[v, u] and not visto[v, u]: visto[v, u] = True; fila.append((v, u))
        if len(fila) < menor: fora[tuple(np.array(fila).T)] = 0 if valor else 255
    return Image.fromarray(fora)
def silhueta(a, fechar=9, abrir=3):
    a = ~cresce(~cresce(a, fechar), fechar); a = cresce(~cresce(~a, abrir), abrir)  # fecha vãos entre as faixas, solta lascas
    p = Image.fromarray((a * 255).astype(np.uint8)); p = p.resize((p.width // 8, p.height // 8), Image.BOX).point(lambda v: 255 if v > 128 else 0); c = ilhas(p, True, 60); f = ilhas(c, False, 160)
    g = lambda x, y, k: np.asarray(ImageChops.subtract(x, y).filter(ImageFilter.MaxFilter(k)).resize(a.shape[::-1])) > 128
    return (a & ~g(p, c, 5)) | g(f, c, 3)
def liso(a): return Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)).point(lambda v: max(0, min(255, (v - 104) * 5)))
A = lambda im: np.asarray(im).astype(np.float32) / 255
def acabar(n, pasta="base", preto=5, branco=7, sem_linha=()):  # sem_linha: assuntos (0 = o mais longe) que ficam só com a luz de borda
    im = Image.open(f"{pasta}/{n}.png").convert("RGB"); d = np.rint(np.asarray(Image.open(f"{pasta}/{n}_id.png").convert("L")) / 12).astype(int); o = A(im)
    N = [i for i in range(1, d.max() + 1) if (d == i).sum() > 1500]; S = [silhueta(d == i) for i in N]; f = A(im.filter(ImageFilter.GaussianBlur(16))); s = f.max(2, keepdims=True) - f.min(2, keepdims=True)
    o = 1 - (1 - o) * (1 - f * s * .32 * (d > 0)[..., None])  # brilho do que é colorido
    c = f / np.maximum(f.max(2, keepdims=True), .01)
    for a in S:  # luz de borda em cada assunto, virada para o sol
        b = A(liso(a).filter(ImageFilter.GaussianBlur(9))); gy, gx = np.gradient(b); lado = np.clip((gy - gx * .35) * 26, 0, 1)[..., None]; o = 1 - (1 - o) * (1 - (.45 * c + .55) * lado * a[..., None] * .5)
    im = Image.fromarray((o * 255).clip(0, 255).astype(np.uint8)); r = im.copy()
    for i, a in enumerate(S):  # do mais longe ao mais perto: a linha da frente cobre a de trás
        frente = np.zeros_like(a)
        for k in S[i + 1:]: frente |= k
        if N[i] - 1 not in sem_linha: r.paste("#ffffff", (0, 0), liso(cresce(a, preto + branco) & ~frente)); r.paste("#14101c", (0, 0), liso(cresce(a, preto) & ~frente))
        r.paste(im, (0, 0), liso(a & ~frente))
    return ImageEnhance.Contrast(ImageEnhance.Color(r).enhance(1.12)).enhance(1.05)
