"""Três cores chapadas e separadas (branco, azul claro, azul escuro), espalhadas do pé ao topo: cada lâmina recebe UMA cor.
As lâminas de números vizinhos ficam em alturas vizinhas, então alternar a cor por número mistura as três em qualquer altura.
python cores.py -> grava roblox/src/Cores.json (texturas e qual lâmina usa qual)."""
import base64, json, os
import numpy as np

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'roblox', 'src')
ESCURO, ESCURO2, AZUL, AZUL2, BRANCO, GELO = [np.array(c, float) for c in
    ((52, 84, 98), (74, 110, 122), (132, 172, 180), (104, 146, 156), (255, 255, 255), (206, 224, 226))]
W, A = 128, 64
u, v = np.meshgrid((np.arange(W) + .5) / W, 1 - (np.arange(A) + .5) / A)   # linha 0 = borda de cima (v = 1)


def lamina(cor, sombra):
    """Cor chapada com a faixa de baixo na sombra. Corte seco, sem degradê."""
    return np.where((v < .3)[..., None], sombra, cor)


def listras(x):
    """Parede e núcleo: escuro, com uma faixa azul e um risco branco por volta de desenho."""
    c = np.where(((x > .3) & (x < .52))[..., None], ESCURO2, ESCURO)
    c = np.where(((x > .66) & (x < .86))[..., None], AZUL, c)
    return np.where((x >= .86)[..., None], BRANCO, c)


T = {
    'escura': lamina(ESCURO2, ESCURO), 'azul': lamina(AZUL, AZUL2), 'branca': lamina(BRANCO, GELO),
    'parede': np.where((u > .95)[..., None], BRANCO, listras(v)),      # u = altura: a ponta da crista é branca
    'nucleo': listras((2 * (u - .57 * v)) % 1),                         # riscos na mesma hélice das lâminas
}
# 'neon' = sem textura, material Neon branco: é assim que o Breeze do jogo mantém o branco limpo na sombra
MAPA = dict(Larga=['azul', 'escura', 'branca'], Media=['escura', 'branca', 'azul'], Coroa=['escura', 'azul', 'branca'],
            Dentro=['escura', 'azul', 'escura', 'branca'], Fundo=['escura', 'azul'], Gancho=['neon', 'escura', 'neon'],
            Aro=['neon', 'escura', 'azul'], Vaso=['parede'], Nucleo=['nucleo'])
b64 = lambda c: base64.b64encode(np.dstack([c, np.full((A, W), 255.)]).astype(np.uint8).tobytes()).decode()
json.dump({'L': W, 'A': A, 'Texturas': {n: b64(c) for n, c in T.items()}, 'Mapa': MAPA}, open(f'{SRC}/Cores.json', 'w'))
