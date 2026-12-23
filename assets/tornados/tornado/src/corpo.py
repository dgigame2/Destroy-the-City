"""Corpo do Tornado (tempestade) feito só de VENTO PINTADO: pinceladas com fundo transparente em camadas concêntricas, todas na mesma hélice.
A densidade cai aos poucos de dentro para fora (fundo escuro -> faixas -> fios médios -> riscos -> véu),
para não existir uma linha onde "acaba o modelo e começa o efeito". Nada é opaco.
O Roblox reordena os triângulos dentro de uma malha, então só a ordem ENTRE malhas é garantida (GRUPOS): primeiro o fundo escuro,
que é só o lado de dentro da parede; depois todo o vento claro, onde a ordem não se nota por ser claro sobre claro.
python corpo.py [atlas.png] -> grava roblox/src/Corpo.json (pé em y = 0, boca em y = 1; raio em alturas)."""
import base64, json, os, sys
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
C = json.load(open(f'{RAIZ}/conceito.json', encoding='utf-8'))
ASPECTO, PERFIL, VOLTAS = C['forma']['raio_boca'], np.array(C['perfil'], float), C['forma']['voltas']
FAIXAS, SEG = 2, 40                      # hélices: duas, grossas e deitadas; lados por volta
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


def faixa(h, w, cores, pe, rasgo=.74, corta=(.42, -.12, -.5)):
    x, y = grade(h, w)
    n = fios(h, w, 22, 8)
    larg = (suave(0, .02, x) if pe else suave(0, .3, x) ** .8) * suave(1, .76, x) ** .75
    a = suave(0, .12, (1.02 - .66 * fios(h, w, 24, 8) ** 1.3) * larg - np.abs(y))
    a *= 1 - suave(rasgo, rasgo + .07, fios(h, w, 24, 6)) * suave(.8, .5, np.abs(y))              # rasgos compridos: aparece o fundo
    fio = .68 + .32 * suave(.25, .6, fios(h, w, 26, 6))                                                 # cada fio tem a própria opacidade
    solto = 1 - .55 * suave(.45, 1, np.abs(y))                                                        # e a beirada se desfaz
    return np.dstack([tons(y * .85 + (n - .5) * 1.1, cores, corta), a * 255 * np.maximum(fio * solto, .8 * suave(.6, .2, np.abs(y)) * fio)])


def solta(h, w, cores, corte, alfa):
    """Fios separados, sem faixa cheia: quanto maior o corte, mais vazio."""
    x, y = grade(h, w)
    n = fios(h, w, 20, 7)
    a = suave(corte, corte + .22, n) * suave(1, .55, np.abs(y)) * suave(0, .15, x) * suave(1, .8, x)
    return np.dstack([tons(y * .5 + (fios(h, w, 14, 6) - .5) * 1.2, cores, (.35, -.05, -.4)), a * 255 * alfa])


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


W, H = 1024, 768
atlas, onde, topo = np.zeros((H, W, 4)), {}, 0
atlas[..., :3] = P
for nome, h, fn in (('f0', 88, lambda h: faixa(h, W, (CR, P, A, O), True)), ('f1', 88, lambda h: faixa(h, W, (A, O, O, M), True)),
                    ('dentro', 72, lambda h: faixa(h, W, (A, O, O, M), False, .74)),
                    ('meio', 88, lambda h: solta(h, W, (P, A, A, O), .6, .5)),
                    ('escuro', 56, lambda h: solta(h, W, (O, M, M, F), .06, 1)),
                    ('risco', 40, lambda h: risco(h, W)), ('veu', 96, lambda h: veu(h, W))):
    atlas[topo:topo + h] = fn(h)
    onde[nome] = ((topo + 1) / H, (topo + h - 1) / H)
    topo += h + 6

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
RAIOS = ('Raio1', 'Raio2', 'Raio3')      # cada raio é uma malha: pisca sozinho
GRUPOS = ('Fundo', 'Vento') + RAIOS      # ordem de desenho
malhas = {g: Malha() for g in GRUPOS}
ESCURAS = ('escuro', 'dentro', 'f1')      # tudo que é escuro vai na malha de trás; claro sobre claro não mostra erro de ordem
LONGE = 1.13                             # essa malha fica 0,3 altura mais longe da câmera e pareceria menor


def fita(nome, t0, t1, desl, larg, r, camada, dentro=False, passo=SEG, barriga=.05, abre=.02, cantos=5):
    """Pincelada na hélice: t = voltas; desl = posição entre as faixas (0..1); larg em passos de faixa."""
    n = max(int((t1 - t0) * passo), 6)
    t, f = np.linspace(t0, t1, n + 1), np.linspace(-1, 1, 3 if dentro else cantos)
    T, Fz = np.meshgrid(t, f, indexing='ij')
    passo_s = 1 / (FAIXAS * VOLTAS)
    s = altura(np.maximum(T / VOLTAS + larg * passo_s * Fz / 2, 0))
    th = 2 * np.pi * (T - desl / FAIXAS)
    v0, v1 = onde[nome]
    q = (r(s) if callable(r) else r) + (barriga + .16 * CORDA(s)) * (1 - Fz ** 2) - abre * Fz
    g = 'Fundo' if nome in ESCURAS else 'Vento'
    malhas[g].pano(th, s, raio(s) * q * (LONGE if g == 'Fundo' else 1), (T - t0) / (t1 - t0), v1 + (v0 - v1) * (Fz + 1) / 2, camada, dentro)


fim = lambda k: VOLTAS * (FIM - .06 * k)
T0 = VOLTAS / 2.6
# (textura, começo, comprimento, posição entre as faixas, largura, raio, camada de giro, opções), de dentro para fora
frentes, avessos = [], []


def camada(nome, t0, t1, desl, larg, r, giro, avesso=None, **op):
    # o avesso das faixas é escuro e quase da mesma largura: a faixa vira a borda sem parecer cortada
    frentes.append((nome, t0, t1, desl, larg, r, giro, op))
    avessos.append((avesso or nome, t0, t1, desl, larg * (.35 if nome == 'meio' else .9 if avesso else .6), r, giro, {k: v for k, v in op.items() if k != 'cantos'}))


for k in range(FAIXAS):                                  # raio um pouco maior: esta malha fica mais longe da câmera
    fita('escuro', 0, fim(k) - .1, k + .4, 1.8, .97, 0, dentro=True, barriga=.02)
for k in range(FAIXAS):
    camada(f'f{k}', 0, fim(k), k, (1.15, .9)[k], (.95, .92)[k], 0, 'dentro', abre=.06)
for k in range(FAIXAS):
    camada('meio', .15, fim(k) - .05, k + .5, 1.0, 1.05, 0, 'dentro', barriga=.03, abre=.05, cantos=3)
for k, (t0, comp) in enumerate(((.25, .7), (.6, .8), (1.0, .85), (1.4, .8), (1.85, .85), (2.3, .8))):
    camada('risco', t0 * T0, t0 * T0 + comp, k * 1.24, .22, 1.12 + .22 * CORDA(np.array(t0 / 2.6)), 1, barriga=0, cantos=3)
for k in range(FAIXAS):
    camada('meio', .5, fim(k), k + .2, .9, 1.17, 1, 'dentro', barriga=.02, abre=.05, cantos=3)
for k in range(FAIXAS):
    camada('veu', .6 + .12 * k, fim(k) - .02, k, 1.1, 1.28, 2, barriga=.02, cantos=3)
for t0, comp, rr, d in ((.85, .55, 1.55, .0), (1.2, .62, 1.47, .5), (1.55, .7, 1.4, .15), (1.95, .72, 1.36, .7)):         # vento solto
    camada('risco', t0, t0 + comp, d * 3, .4, rr, 1, barriga=0, cantos=3)
for nome, *a, op in avessos[::-1]:
    fita(nome, *a, dentro=True, **op)
for nome, *a, op in frentes:
    fita(nome, *a, **op)


def relampago(m, t0, comp, seed, r=1.24, grosso=.014):
    """Raio em zigue-zague que corre por fora da parede, no rumo das faixas. Peça cheia (Neon), fina nas pontas, com um galho."""
    g = np.random.default_rng(seed)

    def traco(t, d, w):
        s = altura(t / VOLTAS) + d
        th, q, k = 2 * np.pi * t, raio(s) * r, len(m.v)
        for i in range(len(t)):
            for a, b in ((0, 1), (.9, -.5), (-.9, -.5)):                    # seção em triângulo: tem espessura de qualquer lado
                rr = q[i] + a * w[i]
                m.v.append([rr * np.cos(th[i]), s[i] + b * w[i], -rr * np.sin(th[i])]); m.n.append([np.cos(th[i]), 0, -np.sin(th[i])])
                m.u.append([0, 0]); m.l.append(1)
        for i in range(len(t) - 1):
            for j in range(3):
                p, p2 = k + i * 3 + j, k + i * 3 + (j + 1) % 3
                m.t += [p, p + 3, p2 + 3, p, p2 + 3, p2]

    n = 9
    t = t0 + comp * (np.arange(n) + np.r_[0, g.uniform(-.25, .25, n - 2), 0]) / (n - 1)
    d = np.where(np.arange(n) % 2, 1, -1) * g.uniform(.012, .034, n)
    w = grosso * np.r_[.15, np.linspace(.8, 1, 3), np.linspace(1, .5, n - 5), .1]
    traco(t, d, w)
    i = 4                                                                   # galho: sai de uma quina e desce
    tg = t[i] + comp * np.array([0, .07, .11, .2])
    traco(tg, d[i] - np.array([0, .035, .03, .075]) + (altura(t[i] / VOLTAS) - altura(tg / VOLTAS)), grosso * np.array([.7, .6, .45, .08]))


for nome, t0, comp, seed in zip(RAIOS, (.75, 1.25, 1.75), (.36, .34, .3), (3, 8, 21)):
    relampago(malhas[nome], t0, comp, seed)

b64 = lambda im: base64.b64encode(np.clip(im, 0, 255).astype(np.uint8).tobytes()).decode()
json.dump(dict({g: m.dados() for g, m in malhas.items()}, Grupos=GRUPOS, Imagem=dict(L=W, A=H, Dados=b64(atlas))), open(f'{RAIZ}/roblox/src/Corpo.json', 'w'))
print('RESULT', {g: len(m.t) // 3 for g, m in malhas.items()}, 'tris; atlas usado', topo, 'de', H)
if len(sys.argv) > 1:
    from PIL import Image
    al = atlas[..., 3:] / 255
    Image.fromarray((atlas[..., :3] * al + np.array([90, 130, 170]) * (1 - al)).astype(np.uint8)).save(sys.argv[1])
