"""Peças comuns de qualquer tornado (Blender 5.2, headless). Forma e cores vêm de ../conceito.json.

Ideia central: no funil r = R * (z/H)^P, escalar uma peça em volta do pé por (s^P, s^P, s)
devolve uma peça que ainda encosta no MESMO funil, só que mais alta. Se a peça segue a espiral
logarítmica theta = K * ln(z), girar K * ln(s) a faz deslizar no próprio trilho: o ar sobe de verdade.
"""
import bpy, json, os
import numpy as np
from math import pi, tau, sin, cos, log, exp, atan2, sqrt
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONCEITO = json.load(open(f'{ROOT}/conceito.json', encoding='utf-8'))
H = 10.0
R, P = H * CONCEITO['forma']['raio_boca'], CONCEITO['forma']['curva']   # raio da boca, curva do funil
K = CONCEITO['forma']['espiral']   # radianos por unidade de ln(z): inclinação das faixas
_c, _p = CONCEITO['cores'], CONCEITO['poeira']
PAL = dict(light=_c['claro'], mid=_c['claro_sombra'], teal=_c['medio'], dark=_c['escuro'], deep=_c['escuro_sombra'],
           dust=_p['medio'], dust_dark=_p['escuro'])


def lin(c):
    c = np.asarray(c, float) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def radius(z):
    return R * (np.maximum(z, 0) / H) ** P


# ---------- texturas ----------
def noise(w, h, fx, fy, seed):
    """Ruído suave que repete nos dois eixos; fx, fy = células."""
    g = np.random.default_rng(seed).random((fy, fx))
    x, y = np.arange(w) / w * fx, np.arange(h) / h * fy
    xi, yi = x.astype(int), y.astype(int)
    a, b = x - xi, y - yi
    a, b = a * a * (3 - 2 * a), (b * b * (3 - 2 * b))[:, None]
    q = lambda j, i: g[np.ix_(j % fy, i % fx)]
    return (q(yi, xi) * (1 - a) + q(yi, xi + 1) * a) * (1 - b) + (q(yi + 1, xi) * (1 - a) + q(yi + 1, xi + 1) * a) * b


def brush(path, light, mid, tint, dark, seed=1, w=512, h=256, edge=True):
    """Pincelada: riscos compridos no sentido do ar, topo claro, sombra embaixo. x = ao longo, y = largura."""
    v = np.linspace(0, 1, h)[:, None] * np.ones((1, w))
    u = np.ones((h, 1)) * np.linspace(0, 1, w)
    n = .7 * noise(w, h, 2, 4, seed) + .3 * noise(w, h, 3, 11, seed + 1)
    tone = v * .8 + (n - .5) * .75 + .1
    tone = (np.floor(tone * 5) + smooth(.38, .62, tone * 5 % 1)) / 5  # degraus: pintura chapada, não degradê
    c = lin(mid) + (lin(light) - lin(mid)) * smooth(.45, .72, tone)[..., None]
    c = c + (lin(tint) - c) * (.55 * smooth(.56, .7, noise(w, h, 2, 6, seed + 5)))[..., None]
    c = c + (lin(dark) - c) * (.75 * smooth(.34, .1, tone))[..., None]
    if edge:  # linha escura fina só na borda de baixo, como no conceito
        c = c + (lin(dark) - c) * (.8 * smooth(.1, .03, v))[..., None]
    if edge:  # fio claro na borda de cima: é ele que separa uma lâmina da outra de longe
        c = c + (lin((250, 254, 253)) - c) * (smooth(.84, .9, v) * smooth(0, .3, u))[..., None]
    c = c + (lin(mid) - c) * (.55 * smooth(.25, 0, u))[..., None]  # cauda some na cor do corpo
    im = bpy.data.images.new(os.path.basename(path), w, h)
    s = np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 0) ** (1 / 2.4) - .055)
    im.pixels.foreach_set(np.dstack([s, np.ones((h, w))]).astype(np.float32).ravel())
    im.filepath_raw, im.file_format = path, 'PNG'
    im.save()
    return im


def material(name, image=None, color=None, alpha=1.0):
    """Material fosco. A transparência vem da cor do objeto (alpha), igual a MeshPart.Transparency."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 1
    b.inputs['Specular IOR Level'].default_value = 0
    if image:
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = image
        nt.links.new(t.outputs['Color'], b.inputs['Base Color'])
        nt.links.new(t.outputs['Color'], b.inputs['Emission Color'])
        b.inputs['Emission Strength'].default_value = .28  # Roblox: luz ambiente alta, sombra nunca preta
    else:
        c = (*lin(color), 1)
        b.inputs['Base Color'].default_value = c
        b.inputs['Emission Color'].default_value = c
        b.inputs['Emission Strength'].default_value = .28
    o = nt.nodes.new('ShaderNodeObjectInfo')
    nt.links.new(o.outputs['Alpha'], b.inputs['Alpha'])
    m.surface_render_method = 'DITHERED'
    return m


# ---------- malhas ----------
def mesh(name, verts, faces, uvs=None, mat=None, shade=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if uvs is not None:
        l = me.uv_layers.new(name='UVMap')
        idx = np.empty(len(me.loops), int)
        me.loops.foreach_get('vertex_index', idx)
        l.data.foreach_set('uv', np.asarray(uvs, np.float32)[idx].ravel())
    if shade:
        me.shade_smooth()
    if mat:
        me.materials.append(mat)
    me.update()
    return me


def obj(name, me, coll=None):
    o = bpy.data.objects.new(name, me)
    (coll or bpy.context.scene.collection).objects.link(o)
    return o


def grid_faces(n, m, off=0, wrap=False, flip=False):
    f = []
    for i in range(n - 1):
        for j in range(m if wrap else m - 1):
            a, b = off + i * m + j, off + i * m + (j + 1) % m
            q = (a, b, b + m, a + m)
            f.append(q[::-1] if flip else q)
    return f


def gust(name, lo=.55, width=.16, bulge=.07, lift=.05, k=K, seg=17, head=.8, mat=None, rad=1.0, p=P, wob=0.0, seed=0):
    """Rajada: lâmina afilada nas duas pontas que segue a espiral do funil. Coordenadas normalizadas:
    topo da peça em z = 1. Seção em lente (fora curva, dentro quase reta): fechada, sem transparência.
    lo: onde a cauda começa. width: largura em ln(z). bulge: barriga. lift: quanto a borda de baixo descola."""
    U = np.linspace(0, 1, seg)
    vo, vi = np.array([-1, -.45, .3, 1]), np.array([0.])
    rnd = np.random.default_rng(seed).random(3) * tau
    verts, uvs = [], []
    for u in U:
        # cauda longa e fina, barriga perto da cabeça, cabeça curta
        w = (np.sin(pi * u ** (log(.5) / log(head))) ** 1.4) if 0 < u < 1 else 0
        w = max(w, .012)
        mid = log(lo) * (1 - u) - width * .55
        th = k * mid  # o ângulo NÃO recebe a ondulação: senão a malha dobra sobre si mesma
        mid += wob * .5 * width * sin(3.1 * u * pi + rnd[0]) * w
        for v, side in [(v, 1) for v in vo] + [(v, -1) for v in vi]:
            z = exp(mid + v * width * .5 * w)
            r = z ** p * rad
            r *= 1 + w * (bulge * (1 - v * v) + lift * (1 - v) * .5) if side > 0 else 1 + w * (lift * (1 - v) * .5 - .012)
            verts.append((r * cos(th), r * sin(th), z))
            uvs.append((u, .02 + .96 * (v + 1) / 2 if side > 0 else .05 + .3 * (v + 1) / 2))
    m = len(vo) + len(vi)
    f = grid_faces(seg, m, wrap=True, flip=False)
    f += [tuple(range(m))[::-1], tuple((seg - 1) * m + j for j in range(m))]
    return mesh(name, verts, f, uvs, mat)


def anel(name, lo=.76, alto=.14, fundo=.17, k=24, seg=27, mat=None, p=P):
    """Anel grosso que dá uma volta no funil: face de fora em pé, saliente, com topo, fundo e espessura de verdade.
    Cada face tem vértices próprios: quina seca, e a de baixo fica na sombra. alto: altura em ln(z). fundo: espessura, fração do raio."""
    verts, uvs, faces = [], [], []
    for u in np.linspace(0, 1, seg):
        w = max(float(smooth(0, .3, u) * (1 - smooth(.86, 1, u))), .02)
        mid = log(lo) * (1 - u) - alto * .55
        th, r = k * mid, exp(mid) ** p * (1 + .05 * w)
        zt, zb, ri = exp(mid + alto * .5 * w), exp(mid - alto * .5 * w), r * (1 - fundo * w)
        ot, ob, ib, it = (r * 1.03, zt), (r, zb), (ri, zb), (ri, zt)
        for (a, va), (b, vb) in (((ob, .34), (ot, .98)), ((ot, .98), (it, .9)), ((it, .1), (ib, .1)), ((ib, .1), (ob, .1))):
            for (rr, z), v in ((a, va), (b, vb)):
                verts.append((rr * cos(th), rr * sin(th), z))
                uvs.append((u, v))
    for i in range(seg - 1):
        for f in range(4):
            a, b = i * 8 + f * 2, (i + 1) * 8 + f * 2
            faces.append((a, b, b + 1, a + 1))
    return mesh(name, verts, faces, uvs, mat)


def shell(name, z0=.02, z1=1.0, rad=.9, seg=40, rings=18, mat=None, p=P, close=False, fn=None):
    """Funil liso (núcleo) em coordenadas normalizadas. fn(theta, z) multiplica o raio."""
    verts, uvs = [], []
    for i in range(rings):
        t = i / (rings - 1)
        z = z0 + (z1 - z0) * t ** 1.25
        for j in range(seg + 1):
            a = tau * j / seg
            r = rad * z ** p * (fn(a, z) if fn else 1)
            verts.append((r * cos(a), r * sin(a), z))
            uvs.append((j / seg, t))
    return mesh(name, verts, grid_faces(rings, seg + 1), uvs, mat)


def wall(name, mat, teeth=10, sub=5, rings=9, z0=.38, rad=.85):
    """Parede de dentro, normais para DENTRO. As colunas seguem a hélice e o topo termina em línguas de vento
    pontudas, de alturas diferentes, que abrem para fora: o funil nunca acaba num corte reto."""
    seg, verts, uvs = teeth * sub, [], []
    prof = [0, .1, .4, 1, .35]        # crista: sobe curva, ponta, volta rápido
    for i in range(rings):
        t = i / (rings - 1)
        for j in range(seg + 1):
            tooth = (j // sub) % teeth
            crest = (.05 + .05 * (tooth * 3 % teeth) / teeth) * prof[j % sub]
            top = .87 + crest
            z = z0 * (top / z0) ** t
            a = tau * j / seg + K * log(z) + 5 * crest * smooth(.6, 1, t)   # a ponta tomba no sentido do giro
            r = rad * z ** P * (1 + .9 * max(z - .86, 0) ** 1.3)
            verts.append((r * cos(a), r * sin(a), spill(z)[0]))
            uvs.append((t, 3 * j / seg))
    return mesh(name, verts, grid_faces(rings, seg + 1), uvs, mat)


def leaf(name, mat, stations=5):
    """Folha com nervura, dobrada no meio e curvada. Comprimento 2 (x de -1 a 1); metade clara, metade escura."""
    verts, uvs, faces = [(-1, 0, 0)], [(0, .5)], []
    for i in range(1, stations):
        u = i / stations
        w, z = .46 * sin(pi * u) ** .9 * (1.3 - .6 * u), .34 * sin(pi * u)
        x = 2 * u - 1
        verts += [(x, w, z + .16 * w), (x, 0, z - .10), (x, -w, z + .16 * w), (x, 0, z - .16)]
        uvs += [(u, 1), (u, .5), (u, 0), (u, .25)]
    verts.append((1.1, 0, -.12))
    uvs.append((1, .5))
    n = stations - 1
    ring = lambda i: [1 + 4 * i + j for j in range(4)]
    for j in range(4):
        faces.append((0, ring(0)[(j + 1) % 4], ring(0)[j]))
        faces.append((len(verts) - 1, ring(n - 1)[j], ring(n - 1)[(j + 1) % 4]))
        for i in range(n - 1):
            faces.append((ring(i)[j], ring(i)[(j + 1) % 4], ring(i + 1)[(j + 1) % 4], ring(i + 1)[j]))
    return mesh(name, verts, faces, uvs, mat, shade=False)


def lasca(name, mat):
    """Lasca facetada (pedra, gelo, cristal, brasa): prisma torto de 5 lados com duas pontas. Comprimento 2, como a folha."""
    n, verts, uvs, faces = 5, [(-1, 0, 0)], [(0, .5)], []
    for x, r in ((-.35, .34), (.3, .42)):
        for j in range(n):
            a, q = tau * j / n + x, r * (1 + .25 * sin(j * 2.4 + x))
            verts.append((x + .12 * sin(j * 3.1), q * cos(a), q * sin(a)))
            uvs.append(((x + 1) / 2, j % 2))      # lados alternam claro e escuro
    verts.append((1.1, .06, 0))
    uvs.append((1, 1))
    for j in range(n):
        a, b = 1 + j, 1 + (j + 1) % n
        faces += [(0, b, a), (a, b, b + n, a + n), (a + n, b + n, len(verts) - 1)]
    return mesh(name, verts, faces, uvs, mat, shade=False)


def pedra(name, mat):
    """Pedra facetada, gorda e torta: icosaedro amassado, 20 faces. Metade das faces pega o tom claro."""
    g = (1 + sqrt(5)) / 2
    base = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]
    faces = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
             (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    rnd, verts, uvs, tri = np.random.default_rng(4).uniform(.78, 1.12, 12), [], [], []
    for f in faces:                             # cada face com vértices próprios: quina seca
        p = [np.array(base[i]) / 1.902 * rnd[i] * (.95, .74, .66) for i in f]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        tri.append(tuple(range(len(verts), len(verts) + 3)))
        verts += p
        uvs += [(.5, .85 if n[2] + .4 * n[1] > 0 else .15)] * 3
    return mesh(name, verts, tri, uvs, mat, shade=False)


def graveto(name, mat):
    """Galho seco: um talo torto com três pontas. Prismas de 3 lados, 24 faces."""
    verts, faces = [], []
    for a, b, w in (((-1, 0, 0), (-.1, .1, .04), .075), ((-.1, .1, .04), (1.05, -.06, -.04), .065),
                    ((-.35, .06, .02), (.12, .62, .2), .05), ((.2, .05, 0), (.62, -.5, .16), .05)):
        a, b = np.array(a, float), np.array(b, float)
        d = (b - a) / np.linalg.norm(b - a)
        s = np.cross(d, (0, 0, 1)); s /= np.linalg.norm(s)
        q, k = np.cross(d, s), len(verts)
        verts += [a + w * (s * cos(tau * j / 3) + q * sin(tau * j / 3)) for j in range(3)] + [b]
        faces += [(k + j, k + (j + 1) % 3, k + 3) for j in range(3)] + [(k + 2, k + 1, k)]
    return mesh(name, verts, faces, [(.5, .5)] * len(verts), mat, shade=False)


def tabua(name, mat):
    """Tábua arrancada: comprida, com uma ponta lascada. Comprimento 2; face de cima clara, o resto escuro."""
    cima = [(-1, -.2), (.8, -.2), (1.05, -.06), (.72, .02), (.94, .2), (-.86, .2)]      # contorno; a ponta direita é a quebrada
    n, verts, uvs, faces = len(cima), [], [], []
    for z, v in ((.055, .85), (-.055, .15)):
        verts += [(x, y, z) for x, y in cima]; uvs += [(.5, v)] * n
    faces += [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for j in range(n):                          # bordas com vértices próprios: quina seca
        a, b, k = cima[j], cima[(j + 1) % n], len(verts)
        verts += [(*a, .055), (*a, -.055), (*b, -.055), (*b, .055)]; uvs += [(.5, .15)] * 4
        faces.append((k, k + 1, k + 2, k + 3))
    return mesh(name, verts, faces, uvs, mat, shade=False)


ASSINATURAS = dict(tabua=tabua, folha=leaf, lasca=lasca, pedra=pedra)   # malha nova do conceito: escrever a função acima e somar aqui


# ---------- cena ----------
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'BLENDER_EEVEE'
    s.eevee.taa_render_samples = 16
    s.render.resolution_x = s.render.resolution_y = 640
    s.view_settings.view_transform = 'Standard'
    s.render.fps = 30
    w = bpy.data.worlds.new('W')
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (*lin((150, 160, 172)), 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = .75
    sun = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN'))
    sun.data.energy, sun.data.angle = 2.6, .1
    sun.rotation_euler = (.75, .1, .6)
    s.collection.objects.link(sun)
    return s


def ground(color=(118, 152, 92), size=80):
    me = mesh('Chao', [(-size, -size, 0), (size, -size, 0), (size, size, 0), (-size, size, 0)], [(0, 1, 2, 3)],
              mat=material('Chao', color=color), shade=False)
    return obj('Chao', me)


VIEWS = dict(player=((0, -17.5, 25), (0, 0, 5.2), 33), front=((0, -34, 6), (0, 0, 5.6), 27), game=((0, -24, 17.5), (0, 0, 4.2), 32), top=((0, -.01, 36), (0, 0, 0), 24),
             close=((-3.0, -14.0, 9.5), (0, 0, 6.8), 34), high=((-15, -21, 18), (0, 0, 5.0), 27), wide=((0, -44, 16), (0, 0, 4.0), 34))


def camera(view='front'):
    s = bpy.context.scene
    c = s.camera or bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam'))
    if not s.camera:
        s.collection.objects.link(c)
        s.camera = c
    pos, aim, fov = VIEWS[view]
    c.location = pos
    c.rotation_euler = (Vector(aim) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    c.data.angle = np.radians(fov)
    c.data.clip_end = 300
    return c


def still(path, view=None, size=640):
    s = bpy.context.scene
    if view:
        camera(view)
    s.render.resolution_x = s.render.resolution_y = size
    s.render.image_settings.media_type = 'IMAGE'
    s.render.image_settings.file_format = 'PNG'
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)


def tris(objs=None):
    dg = bpy.context.evaluated_depsgraph_get()
    n = 0
    for o in objs or bpy.context.scene.objects:
        if o.type in ('MESH', 'CURVE') and o.name != 'Chao':
            me = o.evaluated_get(dg).to_mesh()
            me.calc_loop_triangles()
            n += len(me.loop_triangles)
    return n


def spill(s):
    """Altura e raio (em H e R) de uma peça na altura s. Passou da boca (s > 1): quase não sobe mais e abre: derrama."""
    if s <= 1:
        return s, s ** P
    e = s - 1
    return 1 + .22 * (1 - exp(-3 * e)), s ** (P - .1)


def place(o, s, phi, xy=(0, 0), tilt=None, k_r=1.0):
    """Põe uma peça normalizada na altura s do funil (s = 1: boca)."""
    h, q = spill(s)
    M = Matrix.Translation((xy[0], xy[1], 0))
    if tilt is not None:
        M = M @ tilt
    o.matrix_basis = M @ Matrix.Rotation(phi, 4, 'Z') @ Matrix.Diagonal((q * R * k_r, q * R * k_r, H * h, 1))
