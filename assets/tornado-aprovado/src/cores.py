"""Três cores chapadas e separadas (claro, médio, escuro do conceito.json), espalhadas do pé ao topo: cada lâmina recebe UMA cor.
As lâminas de números vizinhos ficam em alturas vizinhas, então alternar a cor por número mistura as três em qualquer altura.
python cores.py -> grava roblox/src/Cores.json (texturas e qual lâmina usa qual)."""
import base64, json, os
import numpy as np

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SRC = f'{RAIZ}/roblox/src'
C = json.load(open(f'{RAIZ}/conceito.json', encoding='utf-8'))['cores']
ESCURO, ESCURO2, MEDIO, MEDIO2, CLARO, CLARO2 = [np.array(C[n], float) for n in
    ('escuro_sombra', 'escuro', 'medio', 'medio_sombra', 'claro', 'claro_sombra')]
W, A = 128, 64
u, v = np.meshgrid((np.arange(W) + .5) / W, 1 - (np.arange(A) + .5) / A)   # linha 0 = borda de cima (v = 1)


def lamina(cor, sombra):
    """Cor chapada com a faixa de baixo na sombra. Corte seco, sem degradê."""
    return np.where((v < .3)[..., None], sombra, cor)


def listras(x):
    """Parede e núcleo: escuro, com uma faixa média e um risco claro por volta de desenho."""
    c = np.where(((x > .3) & (x < .52))[..., None], ESCURO2, ESCURO)
    c = np.where(((x > .66) & (x < .86))[..., None], MEDIO, c)
    return np.where((x >= .86)[..., None], CLARO, c)


def anel(cor, sombra):
    """Face de fora clara, lábio de baixo na sombra, fundo e lado de dentro escuros: é o que faz o anel saltar."""
    c = np.where((v < .47)[..., None], sombra, cor)
    return np.where((v < .3)[..., None], ESCURO, c)


T = {
    'funda': lamina(ESCURO, ESCURO), 'anel_ocre': anel(MEDIO2, ESCURO2), 'anel_medio': anel(MEDIO, MEDIO2), 'anel_claro': anel(CLARO, CLARO2),
    'escura': lamina(ESCURO2, ESCURO), 'media': lamina(MEDIO, MEDIO2), 'clara': lamina(CLARO, CLARO2),
    'parede': np.where((u > .95)[..., None], CLARO, listras(v)),      # u = altura: a ponta da crista é clara
    'nucleo': listras((2 * (u - .57 * v)) % 1),                         # riscos na mesma hélice das lâminas
}
# 'neon' = sem textura, material Neon na cor 'neon' do conceito: mantém a cor clara limpa mesmo na sombra
# cor acompanha a profundidade: corpo recuado escuro, anéis saltados claros e médios
MAPA = dict(Corda=['anel_ocre', 'anel_medio', 'anel_claro'], Anel=['anel_medio', 'anel_ocre', 'anel_medio', 'anel_claro'], Larga=['escura', 'funda', 'media'], Media=['funda', 'media', 'escura'], Coroa=['escura', 'media', 'clara'],
            Dentro=['funda', 'escura', 'funda', 'media'], Fundo=['funda', 'escura'], Gancho=['neon', 'escura', 'neon'],
            Aro=['neon', 'escura', 'media'], Vaso=['parede'], Nucleo=['nucleo'])
b64 = lambda c: base64.b64encode(np.dstack([c, np.full((A, W), 255.)]).astype(np.uint8).tobytes()).decode()
json.dump({'L': W, 'A': A, 'Texturas': {n: b64(c) for n, c in T.items()}, 'Mapa': MAPA}, open(f'{SRC}/Cores.json', 'w'))
