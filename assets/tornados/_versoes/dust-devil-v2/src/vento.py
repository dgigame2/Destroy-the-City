"""Pinceladas de vento com fundo transparente, nas três cores do conceito.json, para as cascas que giram em volta do funil.
u = volta do funil (emenda sem corte), v = altura. Cada pincelada: cabeça cheia, cauda rasgada (pincel seco), borda seca.
python vento.py -> grava roblox/src/Vento.json"""
import base64, json, os
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SAIDA = f'{RAIZ}/roblox/src/Vento.json'
CONCEITO = json.load(open(f'{RAIZ}/conceito.json', encoding='utf-8'))
W, A = 1024, 256
u, v = np.meshgrid((np.arange(W) + .5) / W, 1 - (np.arange(A) + .5) / A)
rng = np.random.default_rng(7)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def pincelada(img, u0, v0, comp, sobe, larg, cor, fio):
    x = ((u - u0) % 1) / comp                                  # 0 = cauda, 1 = cabeça
    y = (v - v0 - sobe * (x + .25 * x * x)) / larg             # -1..1 na largura
    corpo = np.clip(x, 0, 1) ** .55 * np.clip((1 - x) * 5, 0, 1) ** .6
    fios = np.interp(y, np.linspace(-1, 1, 15), rng.random(15))  # cada fio do pincel acaba num ponto da cauda
    a = suave(0, .16, corpo - np.abs(y)) * suave(0, .1, x - .5 * fios ** 1.5) * (x < 1)
    vao = np.interp(y, np.linspace(-1, 1, 19), rng.random(19))   # riscos vazios no meio, só na metade de trás
    a = a * (1 - suave(.72, .8, vao) * suave(.7, .45, x))
    c = np.where((y > .45)[..., None], fio, cor)
    img[..., :3] = img[..., :3] * (1 - a[..., None]) + c * a[..., None]
    img[..., 3] = np.maximum(img[..., 3], a)


def folha(cores, fundo, n, larg):
    img = np.zeros((A, W, 4))
    img[..., :3] = fundo
    for i in range(n):
        comp, sobe = rng.uniform(.28, .6), rng.uniform(.14, .26)
        l = rng.uniform(*larg)
        v0 = .06 + l + (1 - .12 - 2 * l - sobe * 1.25) * ((i * .7549 + .1) % 1)
        cor, fio = cores[i % len(cores)]
        pincelada(img, (i * .5698 + rng.uniform(0, .06)) % 1, v0, comp, sobe, l, np.array(cor, float), np.array(fio, float))
    img[..., 3] *= 255
    return base64.b64encode(np.clip(img, 0, 255).astype(np.uint8).tobytes()).decode(), img


ESCURO, MEDIO, CLARO = [CONCEITO['vento'][n] for n in ('escuro', 'medio', 'claro')]
P_ESCURO, P_MEDIO, P_CLARO = [CONCEITO['poeira'][n] for n in ('escuro', 'medio', 'claro')]
vento, a = folha([(ESCURO, MEDIO), (MEDIO, CLARO), (CLARO, CLARO), (ESCURO, ESCURO), (MEDIO, MEDIO), (CLARO, CLARO)], MEDIO, 24, (.03, .085))
poeira, b = folha([(P_MEDIO, P_CLARO), (P_ESCURO, P_MEDIO), (P_CLARO, P_CLARO)], P_MEDIO, 12, (.05, .11))
json.dump({'L': W, 'A': A, 'Vento': vento, 'Poeira': poeira}, open(SAIDA, 'w'))
if __name__ == '__main__':
    import sys
    from PIL import Image
    if len(sys.argv) > 1:
        xx = (np.add.outer(np.arange(A) // 16, np.arange(W) // 16) % 2 * 30 + 90)[..., None]
        im = [c[..., :3] * c[..., 3:] / 255 + xx * (1 - c[..., 3:] / 255) for c in (a, b)]
        Image.fromarray(np.vstack(im).astype(np.uint8)).save(sys.argv[1])
