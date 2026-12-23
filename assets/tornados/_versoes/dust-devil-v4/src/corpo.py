"""Corpo do Dust Devil: UMA superfície contínua do pé à boca, com três faixas em hélice.
Cada faixa é um degrau da própria malha (saltada, beirada, recuo, sulco escuro), então nenhuma peça tem como atravessar outra.
python corpo.py -> grava roblox/src/Corpo.json (pé em y = 0, boca em y = 1; raio em alturas)."""
import json, os
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
C = json.load(open(f'{RAIZ}/conceito.json', encoding='utf-8'))
ASPECTO, PERFIL, VOLTAS = C['forma']['raio_boca'], np.array(C['perfil'], float), C['forma']['voltas']
FAIXAS, SEG = 3, 28                      # hélices; lados por volta
# paleta: cada tira da malha aponta para uma cor
F, M, O, A, P, CR = range(6)
CORES = [C['cores'][n] for n in ('escuro_sombra', 'escuro', 'medio_sombra', 'medio', 'claro', 'neon')]


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


_s = np.linspace(0, 1, 201)
_r = np.interp(_s, *PERFIL.T)
_r = np.convolve(np.pad(_r, 12, mode='reflect', reflect_type='odd'), np.hanning(27)[1:-1] / np.hanning(27).sum(), 'valid')   # sem quina entre os pontos do perfil
raio = lambda s: np.interp(s, _s, _r) * ASPECTO


class Malha:
    def __init__(self):
        self.v, self.n, self.u, self.t = [], [], [], []

    def tira(self, a, b, cor, dentro=False):
        """Liga duas linhas de pontos com quina seca nas bordas e lisa ao longo da faixa."""
        d = np.cross(a[1:] - a[:-1], b[:-1] - a[:-1]) + np.cross(b[1:] - b[:-1], b[1:] - a[1:])
        ok = np.linalg.norm(np.cross(a[1:] - a[:-1], b[:-1] - a[:-1]), axis=1) + np.linalg.norm(np.cross(b[1:] - b[:-1], b[1:] - a[1:]), axis=1) > 1e-7
        n = np.zeros_like(a)
        n[:-1] += d; n[1:] += d
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        k = len(self.v)
        for i in range(len(a)):
            self.v += [a[i], b[i]]
            self.n += [-n[i], -n[i]] if dentro else [n[i], n[i]]
            self.u += [cor, cor]
        for i in np.nonzero(ok)[0]:
            p, q, r, s = k + 2 * i, k + 2 * i + 2, k + 2 * i + 3, k + 2 * i + 1
            self.t += [p, r, q, p, s, r] if dentro else [p, q, r, p, r, s]

    def dados(self):
        return dict(V=[round(float(c), 5) for v in self.v for c in v], N=[round(float(c), 3) for n in self.n for c in n], C=[int(c) for c in self.u], T=[int(i) for i in self.t])


def ponto(th, s, r):
    return np.stack([r * np.cos(th), s, -r * np.sin(th)], -1)


corpo = Malha()
CORDA = lambda s: 1.9 - .9 * suave(.05, .5, s)           # no pé os degraus são mais fundos: vira três fios trançados
for k in range(FAIXAS):
    i = np.arange(-SEG * (k + 1) // FAIXAS - 1, int(np.ceil(VOLTAS * SEG)) + 2)
    th = 2 * np.pi * i / SEG
    alt = lambda f: (th / (2 * np.pi) + (k + f) / FAIXAS) / VOLTAS
    larga = (.62, .52, .44)[k] + .07 * np.sin(th * .55 + 2.1 * k)          # a faixa engorda e afina devagar enquanto sobe
    face, beira = (A, P, O)[k], (P, CR, A)[k]
    # (posição na faixa, raio, cor da tira que vai daqui até a próxima linha)
    linhas = [(0, .8, M), (0, 1.05, O if face != O else M), (.09, 1.13, face), (larga - .1, 1.11, beira), (larga, 1.05, O if k == 1 else M), (larga, .92, M),
              (larga + .5 * (1 - larga), .9, F), (larga + .5 * (1 - larga), .8, F), (1, .8, None)]
    pts = []
    for f, r, _ in linhas:
        s = np.clip(alt(f), 0, 1)
        q = 1 + (r - 1) * CORDA(s)
        q = q + (1.02 - q) * suave(.86, .95, s)            # perto da boca os degraus acabam, por baixo da borda
        pts.append(ponto(th, s, raio(s) * q))
    for (a, b), (_, _, cor) in zip(zip(pts, pts[1:]), linhas):
        corpo.tira(a, b, cor)
    # parede de dentro: mesma hélice, com um degrau que pega luz; abre perto da boca para a borda ficar fina
    pts = []
    for f, r in ((0, .82), (0, 1), (.55, 1), (.55, .82), (1, .82)):
        s = np.clip(alt(f), .3, 1)
        r = r + (1 - r) * suave(.72, .92, s)          # o degrau some antes da borda: cortado nela, vira um dente
        pts.append(ponto(th, s, raio(s) * (.73 + .27 * suave(.86, .99, s)) * r))
    for a, b, cor in zip(pts, pts[1:], (O, M, F, F)):
        corpo.tira(a, b, cor, dentro=True)
# borda da boca: um aro só, fechado
th = 2 * np.pi * np.arange(SEG + 1) / SEG
aro = [ponto(th, np.full(SEG + 1, s), raio(np.ones(SEG + 1)) * r) for s, r in ((.935, 1.0), (.94, 1.06), (.955, 1.09), (1.0, 1.1), (1.0, 1.0), (.93, .92))]
for a, b, cor in zip(aro, aro[1:], (M, O, P, O, M)):
    corpo.tira(a, b, cor)

# fios de vento: arcos finos por fora, na mesma inclinação das faixas. Raio maior que a faixa mais saltada: nunca encostam.
vento = Malha()
for j, (s0, volta, r, larg) in enumerate(((.16, .75, 1.75, .018), (.36, .8, 1.36, .022), (.56, .85, 1.27, .026), (.74, .8, 1.25, .028))):
    x = np.linspace(0, 1, 25)
    th = 2 * np.pi * (volta * x + j * .37)
    s = s0 + volta * x / VOLTAS * .8
    w = larg * np.sin(np.pi * np.clip(x, .001, .999)) ** .7 / 2
    vento.tira(ponto(th, s - w, raio(s) * r), ponto(th, s + w, raio(s) * r), CR if j == 3 else P)

json.dump(dict(Cores=CORES, Corpo=corpo.dados(), Vento=vento.dados()), open(f'{RAIZ}/roblox/src/Corpo.json', 'w'))
R = np.linalg.norm(np.array(corpo.v)[:, [0, 2]], axis=1)
print('RESULT Corpo', len(corpo.t) // 3, 'tris; Vento', len(vento.t) // 3, 'tris; raio max', round(R.max(), 3))
