"""Corpo do Dust Devil feito de VENTO PINTADO: camadas concêntricas de pinceladas com fundo transparente, todas na mesma hélice.
De dentro para fora: miolo escuro (fundo), três faixas claras, riscos finos, véu de poeira. Cada camada tem raio próprio e a
mesma inclinação, então uma nunca cruza a outra; a ordem dos triângulos (dentro -> fora) é a ordem em que o Roblox desenha.
python corpo.py [atlas.png] -> grava roblox/src/Corpo.json (pé em y = 0, boca em y = 1; raio em alturas)."""
import base64, json, os, sys
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
C = json.load(open(f'{RAIZ}/conceito.json', encoding='utf-8'))
ASPECTO, PERFIL, VOLTAS = C['forma']['raio_boca'], np.array(C['perfil'], float), C['forma']['voltas']
FAIXAS, SEG = 3, 32                      # hélices; lados por volta
F, M, O, A, P, CR = [np.array(C['cores'][n], float) for n in ('escuro_sombra', 'escuro', 'medio_sombra', 'medio', 'claro', 'neon')]
rng = np.random.default_rng(11)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------- pintura ----------
def fios(h, w, ny, nx):
    """Ruído esticado no comprido: cada linha é um fio de vento."""
    g = rng.random((ny + 1, nx + 2))
    x = np.linspace(0, nx, w); i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
    g = g[:, i] * (1 - f) + g[:, i + 1] * f
    y = np.linspace(0, ny - .001, h); j = y.astype(int); f = suave(0, 1, y - j)[:, None]
    return g[j] * (1 - f) + g[j + 1] * f


def grade(h, w):
    return np.meshgrid((np.arange(w) + .5) / w, 1 - 2 * (np.arange(h) + .5) / h)      # x 0..1 (cauda -> ponta), y +1 em cima


def tons(val, cores, cortes):
    img = np.zeros(val.shape + (3,)) + cores[-1]
    for cor, corte in list(zip(cores, cortes))[::-1]:
        k = suave(corte - .04, corte + .04, val)[..., None]
        img = img * (1 - k) + cor * k
    return img


def faixa(h, w, cores, pe, rasgo=.74, corta=(.42, -.12, -.55)):
    x, y = grade(h, w)
    n = fios(h, w, 22, 8)
    larg = (suave(0, .02, x) if pe else suave(0, .3, x) ** .8) * suave(1, .76, x) ** .75
    a = suave(0, .12, (1.02 - .66 * fios(h, w, 24, 8) ** 1.3) * larg - np.abs(y))
    a *= 1 - suave(rasgo, rasgo + .07, fios(h, w, 24, 6)) * suave(.8, .5, np.abs(y))              # rasgos compridos: aparece o fundo
    return np.dstack([tons(y * .85 + (n - .5) * 1.1, cores, corta), a * 255 * (1 - .45 * suave(.5, .8, fios(h, w, 20, 5)) * suave(.3, -.6, y))])


def risco(h, w):
    x, y = grade(h, w)
    larg = x ** .6 * suave(1, .93, x)
    a = suave(0, .25, larg - np.abs(y)) * suave(0, .1, x - .4 * fios(h, w, 7, 1))
    return np.dstack([tons(y, (CR, CR, P, P), (.3, -.2, -.6)), a * 255])


def veu(h, w):
    x, y = grade(h, w)
    n = fios(h, w, 12, 7)
    a = suave(.5, .85, n) * suave(1, .6, np.abs(y)) * suave(0, .25, x) * suave(1, .7, x)
    return np.dstack([tons(n - .5, (CR, P, P, A), (.35, .1, 0)), a * 205])


W, H = 1024, 512
atlas, onde, topo = np.zeros((H, W, 4)), {}, 0
atlas[..., :3] = P
for nome, h, fn in (('f0', 88, lambda h: faixa(h, W, (CR, P, A, O), True)), ('f1', 88, lambda h: faixa(h, W, (P, P, A, O), True)),
                    ('f2', 88, lambda h: faixa(h, W, (CR, P, A, O), True)), ('dentro', 72, lambda h: faixa(h, W, (P, A, O, O), False, .74)),
                    ('risco', 40, lambda h: risco(h, W)), ('veu', 96, lambda h: veu(h, W))):
    atlas[topo:topo + h] = fn(h)
    onde[nome] = ((topo + 1) / H, (topo + h - 1) / H)
    topo += h + 6
# miolo: escuro, com fios um pouco mais claros. Metade de cima da imagem = fora, metade de baixo = dentro da boca
mw, mh = 512, 128
x, y = grade(mh, mw)
volta = np.minimum(1, np.minimum(x, 1 - x) * 12)[..., None]                                       # emenda da volta
def fundo(cores, cortes):
    n = fios(mh, mw, 34, 4)
    n = n * volta[..., 0] + .4 * (1 - volta[..., 0])
    return np.dstack([tons(n, cores, cortes), np.full((mh, mw), 255.)])
miolo = np.vstack([fundo((O, M, M, F), (.72, .5, .3)), fundo((O, M, M, F), (.66, .45, .3))])


# ---------- malha ----------
_s = np.linspace(0, 1, 201)
_r = np.interp(_s, *PERFIL.T)
_r = np.convolve(np.pad(_r, 12, mode='reflect', reflect_type='odd'), np.hanning(27)[1:-1] / np.hanning(27).sum(), 'valid')
raio = lambda s: (np.interp(s, _s, _r) + 1.6 * np.maximum(s - .94, 0)) * ASPECTO                  # acima da borda o vento abre


# altura ao longo da hélice: sobe reto e se deita perto da boca, então as faixas afinam e se enrolam na borda
altura = lambda x: np.where(x < .76, x, .76 + .4 * (1 - np.exp(-(np.maximum(x, .76) - .76) / .4)))
FIM = 1.22


class Malha:
    def __init__(self):
        self.v, self.n, self.u, self.l, self.t = [], [], [], [], []

    def pano(self, th, s, r, u, v, camada, dentro=False):
        """Grade [ao longo, através]. Normal puxada para cima: luz parecida na volta toda, sem cara de peça maciça."""
        k, (a, b) = len(self.v), th.shape
        self.v += np.stack([r * np.cos(th), s, -r * np.sin(th)], -1).reshape(-1, 3).tolist()
        n = np.stack([np.cos(th), np.full_like(th, 1.1), -np.sin(th)], -1) / np.hypot(1, 1.1)
        self.n += (n * ([-1, 1, -1] if dentro else [1, 1, 1])).reshape(-1, 3).tolist()
        self.u += np.stack([u, v], -1).reshape(-1, 2).tolist()
        self.l += [camada] * (a * b)
        for i in range(a - 1):
            for j in range(b - 1):
                p, q = k + i * b + j, k + (i + 1) * b + j
                self.t += [p, q + 1, q, p, p + 1, q + 1] if dentro else [p, q, q + 1, p, q + 1, p + 1]

    def dados(self):
        arr = lambda x, c: [round(float(k), c) for l in x for k in l]
        return dict(V=arr(self.v, 5), N=arr(self.n, 3), U=arr(self.u, 5), L=self.l, T=self.t)


CORDA = lambda s: 1 - suave(.05, .45, s)                 # 1 no pé: ali as três faixas viram fios de corda
parede = lambda s: .78 + .13 * suave(.68, .95, s)        # raio do miolo: encosta nas faixas na borda, para a boca não virar vaso liso
parede_dentro = lambda s: parede(s) - .06 * suave(.9, .6, s)
# miolo opaco: segura a profundidade e esconde o lado de trás das camadas
fundo_m = Malha()
x = np.linspace(0, .96, 27)
U, X = np.meshgrid(np.linspace(0, 1, SEG + 1), x, indexing='ij')
S = altura(X)
giro = 2 * np.pi * (U + X * VOLTAS)                      # a coluna da textura sobe em hélice junto das faixas
fundo_m.pano(giro, S, raio(S) * (parede(S) - .16 * CORDA(S)), U, .5 * (1 - X) * .98 + .004, 0)
S2 = np.maximum(S, .35)
fundo_m.pano(giro, S2, raio(S2) * parede_dentro(S2), U, .5 + .5 * (1 - X) * .98 + .004, 0, dentro=True)

vfx = Malha()


def fita(nome, t0, t1, desl, larg, r, camada, dentro=False, passo=SEG, barriga=.05, abre=.02):
    """Pincelada na hélice: t = voltas; desl = posição entre as faixas (0..1); larg em passos de faixa."""
    n = max(int((t1 - t0) * passo), 6)
    t, f = np.linspace(t0, t1, n + 1), np.linspace(-1, 1, 3 if dentro else 5)
    T, Fz = np.meshgrid(t, f, indexing='ij')
    passo_s = 1 / (FAIXAS * VOLTAS)
    s = altura(np.maximum(T / VOLTAS + larg * passo_s * Fz / 2, 0))
    th = 2 * np.pi * (T - desl / FAIXAS)
    v0, v1 = onde[nome]
    q = (r(s) if callable(r) else r) + (barriga + .16 * CORDA(s)) * (1 - Fz ** 2) - abre * Fz
    vfx.pano(th, s, raio(s) * q, (T - t0) / (t1 - t0), v1 + (v0 - v1) * (Fz + 1) / 2, camada, dentro)


fim = lambda k: VOLTAS * (FIM - .06 * k)
for k in range(FAIXAS):                                  # redemoinho pintado na parede de dentro, à frente do miolo
    fita('dentro', VOLTAS * .4, fim(k) - .1, k + .5, .75, lambda s: parede_dentro(s) - .05, 0, dentro=True, barriga=0)
riscos = [(k, t0, comp) for k, (t0, comp) in enumerate(((.25, .7), (.6, .8), (1.0, .85), (1.4, .8), (1.85, .85), (2.3, .8)))]
riscos = [(k, t0 * VOLTAS / 2.6, comp) for k, t0, comp in riscos]
arcos = ((.85, .55, 1.55, .0), (1.2, .62, 1.45, .5), (1.55, .7, 1.36, .15), (1.95, .72, 1.3, .7))   # vento solto: grandes, longe do corpo, na mesma inclinação
for avesso in (True, False):                             # o avesso vem antes: a pincelada dá a volta por trás em vez de cortar na lateral
    if avesso:
        for k in range(FAIXAS):
            fita('veu', .9 + .12 * k, fim(k) - .1, k, 1.0, 1.2, 2, avesso, barriga=.02)
        for k, t0, comp in riscos:
            fita('risco', t0, t0 + comp, k * 1.24, .22, 1.13 + .22 * CORDA(np.array(t0 / VOLTAS)), 1, avesso, barriga=0)
    if avesso:
        for t0, comp, rr, d in arcos:
            fita('risco', t0, t0 + comp, d * 3, .4, rr, 1, avesso, barriga=0)
    for k in range(FAIXAS):
        fita('dentro' if avesso else f'f{k}', 0, fim(k), k, (1.05, .85, .62)[k], (.98, .95, 1.03)[k], 0, avesso, abre=.075)
    if not avesso:
        for k, t0, comp in riscos:
            fita('risco', t0, t0 + comp, k * 1.24, .22, 1.13 + .22 * CORDA(np.array(t0 / VOLTAS)), 1, barriga=0)
        for k in range(FAIXAS):
            fita('veu', .9 + .12 * k, fim(k) - .1, k, 1.0, 1.2, 2, barriga=.02)
        for t0, comp, rr, d in arcos:
            fita('risco', t0, t0 + comp, d * 3, .4, rr, 1, barriga=0)

b64 = lambda im: base64.b64encode(np.clip(im, 0, 255).astype(np.uint8).tobytes()).decode()
json.dump(dict(Miolo=fundo_m.dados(), Vfx=vfx.dados(), Imagens=dict(Miolo=dict(L=mw, A=2 * mh, Dados=b64(miolo)), Vfx=dict(L=W, A=H, Dados=b64(atlas)))),
          open(f'{RAIZ}/roblox/src/Corpo.json', 'w'))
print('RESULT miolo', len(fundo_m.t) // 3, 'tris; vfx', len(vfx.t) // 3, 'tris; atlas usado', topo, 'de', H)
if len(sys.argv) > 1:
    from PIL import Image
    al = atlas[..., 3:] / 255
    Image.fromarray(np.vstack([atlas[..., :3] * al + np.array([60, 40, 30]) * (1 - al), np.hstack([miolo[..., :3]] * 2)]).astype(np.uint8)).save(sys.argv[1])
