"""Tornado: rajadas que sobem pelo funil autossemelhante.
blender -b -P tornado.py -- still|anim|bake [vista] [saida] [chaves...]
Cada movimento é uma chave separada (ver ON) para os exercícios isolados."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tornado_lib import *
import tornado_lib as T

FPS, LOOP = 30, 8.0                      # todas as vidas dividem 8 s: o ciclo fecha sozinho
S0, S1 = .085, 1.32                      # nasce no pé, some depois de derramar pela boca
TILT = .6                                 # quanto a peça inclina junto com a curva (1 = a boca tomba)
TIP = {}                                  # ponta de cada aro neste quadro: (posição, ângulo, opacidade)
TORROES = 9                               # torrões de areia que saltam do pé e caem
CORE = {}                                 # malhas do núcleo em repouso
TRAIL = None                             # função do pé no tempo, quando anda
ON = dict(climb=1, spin=1, wave=1, breathe=1, wobble=1, dust=1, bits=1)
# nome: (quantas, vida em s, raio, fase, nasce em s, some em s, giro da espiral)
# Coroa e Aro só existem no alto: sem eles o topo tem as mesmas peças do pé espalhadas numa área muito maior e parece vazio
PERFIL = np.array(CONCEITO['perfil'])      # raio (em bocas) em cada altura: pé de corda, copo no alto
CORDA = 3.4                               # giro da espiral dos fios do pé
FAMILIES = dict(Corda=(24, 2.4, 1.0, 0, .06, .62, CORDA), Anel=(8, 2.0, 1.03, .5, .5, 1.1, K),   # saltado: abraça o corpo, que fica recuado e escuro
                Fundo=(3, 2.0, .76, .4, .68, .95, K),
                Coroa=(4, 2.0, .98, .9, .8, 1.2, K), Gancho=(3, 1.6, 1.3, 2.1, .2, S1, K), Dentro=(6, 2.0, .66, .7, .68, 1.0, K),
                Aro=(4, 2.0, 1.05, .2, .7, 1.2, 16))
ASS = CONCEITO['assinatura']
LEAVES, TIPS = ASS['soltas'], ASS['presas']                      # folhas soltas; caudas do aro que levam folha na ponta
rng = np.random.default_rng(11)


def build(core=True):
    tx = f'{ROOT}/texturas'
    os.makedirs(tx, exist_ok=True)
    a = material('Rajada', brush(f'{tx}/rajada_a.png', PAL['light'], PAL['teal'], PAL['mid'], PAL['deep'], 1))
    b = material('RajadaB', brush(f'{tx}/rajada_b.png', PAL['mid'], PAL['teal'], PAL['teal'], PAL['deep'], 7))
    aro = material('Aro', brush(f'{tx}/aro.png', PAL['light'], PAL['light'], PAL['mid'], PAL['teal'], 3))
    cr = material('Coroa', brush(f'{tx}/coroa.png', PAL['light'], PAL['mid'], PAL['mid'], PAL['teal'], 21))   # clara: o topo se destaca do corpo escuro
    d = material('Poeira', color=PAL['dust'])
    lv = np.linspace(0, 1, 32)[:, None] * np.ones((1, 32))
    px = np.where(lv[..., None] > .5, np.array(ASS['clara']), np.array(ASS['escura'])) / 255.
    px = np.where((np.abs(lv - .5) < .05)[..., None], np.array(ASS['detalhe']) / 255., px)   # nervura
    fi = bpy.data.images.new('assinatura.png', 32, 32)
    fi.pixels.foreach_set(np.dstack([px, np.ones((32, 32))]).astype(np.float32).ravel())
    fi.filepath_raw, fi.file_format = f'{tx}/assinatura.png', 'PNG'
    fi.save()
    g = material('Assinatura', fi)
    c = material('RajadaFundo', brush(f'{tx}/fundo.png', PAL['dark'], PAL['deep'], PAL['dark'], PAL['deep'], 9, edge=False))
    me = dict(Corda=anel('Corda', lo=.6, alto=.34, fundo=.42, k=CORDA, seg=11, p=1.0, mat=a), Anel=anel('Anel', lo=.78, alto=.2, fundo=.16, k=27, mat=a),
              Fundo=gust('Fundo', lo=.4, width=.5, bulge=.03, lift=.03, mat=c, wob=.4, seed=8, seg=15, head=.6),
              Larga=gust('Larga', lo=.42, width=.23, bulge=.06, lift=.07, mat=b, wob=.5, seed=1, seg=17, head=.64),
              Media=gust('Media', lo=.46, width=.13, bulge=.06, lift=.07, mat=a, wob=.7, seed=2, seg=15, head=.66),
              Gancho=gust('Gancho', lo=.55, width=.055, bulge=.06, lift=0, mat=a, wob=.4, seed=3, head=.55, seg=13),
              Coroa=gust('Coroa', lo=.6, width=.2, bulge=.06, lift=.08, mat=cr, wob=.6, seed=21, seg=15, head=.62),
              Aro=gust('Aro', lo=.78, width=.05, bulge=.05, lift=.02, k=16, mat=aro, wob=.8, seed=12, head=.55, seg=20),
              Dentro=gust('Dentro', lo=.4, width=.2, bulge=.0, lift=0, mat=a, wob=.4, seed=4, head=.6, seg=13))
    GRAVETO = graveto('Graveto', material('Graveto', color=CONCEITO['graveto']))
    TORRAO = pedra('Torrao', material('Torrao', color=CONCEITO['torrao']['clara']))
    parts = []
    for fam, (n, life, rad, ph, *_) in FAMILIES.items():
        for i in range(n):
            o = obj(f'{fam}_{i:02d}', me[fam])
            o['fam'], o['i'], o['c'] = fam, i, i * 2.39996 + ph
            o['j'], o['w'] = float(rng.uniform(-.25, .25)), 1 + .04 * (i % 3 - 1)
            parts.append(o)
    # a distância em ângulo entre duas lâminas nunca muda (mesma espiral). Vizinhas em ângulo ganham raios diferentes:
    # se dividirem o raio, uma atravessa a outra em serrilhado
    for j, o in enumerate(sorted((o for o in parts if o['fam'] in ('Larga', 'Media', 'Coroa')), key=lambda o: o['c'] % tau)):
        o['w'] = .84 * (.94 + .055 * (j % 5)) / FAMILIES[o['fam']][2]
    if core:
        n = noise(64, 64, 5, 4, 4)
        fn = lambda t, z: 1 + .10 * (n[int((z * 1.3) * 63) % 64, int((t / tau + .5 * z) * 63) % 64] - .5) * z
        im = bpy.data.images.new('nucleo.png', 4, 32)
        g01 = np.linspace(0, 1, 32)[:, None, None] * np.ones((1, 4, 1))
        px = np.array(PAL['deep']) / 255 * (1 - .55 * g01 ** 3) + np.array(PAL['dark']) / 255 * .55 * g01 ** 3
        im.pixels.foreach_set(np.dstack([px, np.ones((32, 4))]).astype(np.float32).ravel())
        im.filepath_raw, im.file_format = f'{tx}/nucleo.png', 'PNG'
        im.save()
        m = material('Nucleo', im)
        o = obj('Nucleo', shell('Nucleo', z0=.0, z1=.43, rad=.8, seg=14, rings=6, mat=m, fn=fn))
        # interior: só a parede do outro lado aparece. Fundo escuro e borda clara dão profundidade vista de cima
        im = brush(f'{tx}/vaso.png', PAL['teal'], PAL['dark'], PAL['teal'], PAL['deep'], 15, edge=False)
        px = np.empty(len(im.pixels), np.float32)
        im.pixels.foreach_get(px)
        px = px.reshape(im.size[1], im.size[0], 4)
        px[..., :3] *= (.42 + .62 * np.linspace(0, 1, im.size[0]) ** 1.3)[None, :, None]
        foam = (.8 * smooth(.86, 1, np.linspace(0, 1, im.size[0])))[None, :, None]   # crista clara: emenda com as lâminas
        px[..., :3] += (np.array(PAL['light']) / 255 - px[..., :3]) * foam
        im.pixels.foreach_set(np.clip(px, 0, 1).ravel())
        im.save()
        cu = material('Vaso', im)
        cu.use_backface_culling = True
        bowl = wall('Vaso', cu)
        bowl.flip_normals()
        for q in (o, obj('Vaso', bowl)):
            q['fam'] = 'Nucleo'
            CORE[q.name] = np.array([v.co[:] for v in q.data.vertices])
            parts.append(q)
    # poeira do chão: riscos que CONVERGEM para o pé (o ar entra por baixo)
    vs, U = [], np.linspace(0, 1, 13)
    for u in U:
        w = max(sin(pi * u ** .7) ** 1.2, .02) * .085
        r, th = exp(-.55 * u), 2.3 * u
        for v, z in ((-1, .0), (0, .05), (1, .0)):
            vs.append(((r + v * w) * cos(th), (r + v * w) * sin(th), z * w * 14))
    sk = mesh('Risco', vs, grid_faces(13, 3), mat=d)
    for i in range(5):
        o = obj(f'Risco_{i}', sk)
        o['fam'], o['i'], o['c'] = 'Risco', i, i * 2.39996
        parts.append(o)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1)
    puff = bpy.context.object.data
    bpy.data.objects.remove(bpy.context.object)
    puff.name = 'Tufo'
    puff.materials.append(material('Tufo', color=PAL['dust']))
    puff.shade_smooth()
    ds = material('Saia', brush(f'{tx}/saia.png', CONCEITO['poeira']['claro'], PAL['dust'], CONCEITO['poeira']['claro'], PAL['dust_dark'], 5))
    saia = gust('Saia', lo=.42, width=.3, bulge=.1, lift=.05, k=3.4, mat=ds, wob=.5, seed=6, seg=10, head=.62)
    for i in range(6):
        o = obj(f'Saia_{i}', saia)
        o['fam'], o['i'], o['c'] = 'Saia', i, i * 2.39996
        parts.append(o)
    for i in range(TORROES):
        o = obj(f'Torrao_{i:02d}', TORRAO)
        o['fam'], o['i'], o['c'] = 'Torrao', i, i * 2.39996
        parts.append(o)
    for i in range(12):
        o = obj(f'Tufo_{i:02d}', puff)
        o['fam'], o['i'], o['c'] = 'Tufo', i, i * 2.39996
        parts.append(o)
    lf = ASSINATURAS[ASS['malha']]('Assinatura', g)
    for i in range(LEAVES + TIPS):
        o = obj(f'Assinatura_{i:02d}', GRAVETO if i % 4 == 3 else lf)
        o['fam'], o['i'], o['c'] = 'Assinatura', i, i * 2.39996
        parts.append(o)
    return parts


def wave(h, t):
    """Espinha: duas ondas que sobem, pé preso. Deslocamento em unidades na altura h (0..1)."""
    if not ON['wave']:
        return np.zeros(2)
    w, a = tau * t / LOOP, .42 * h ** .8 * (1 - .3 * h)
    return a * np.array([sin(3 * w - 4.2 * h) + .5 * sin(2 * w - 2 * h + 1), .8 * cos(3 * w - 4.2 * h) + .5 * sin(2 * w - 2.4 * h)])


def spine(h, t, bend):
    c = wave(h, t)
    return c + bend(h, t) if bend else c


def pose(parts, t, bend=None, foot=(0, 0)):
    for o in parts:
        fam = o['fam']
        if fam in FAMILIES:
            n, life, rad, _, s0, s1, k = FAMILIES[fam]
            u = (o['i'] / n + o['j'] / n + (t / life if ON['climb'] else 0)) % 1
            # sobe rápido no pé e devagar na boca (raio maior, giro menor): junta peças em cima
            s = s0 * (s1 / s0) ** (.3 * u + .7 * (1 - (1 - u) ** 2))
            phi = k * log(s) + o['c'] + (0 if ON['climb'] else tau * round(LOOP / life * 1.6) * t / LOOP * ON['spin'])
            q = rad * o['w'] * np.interp(s, *PERFIL.T) * max(s, 1) ** .9 / s ** P
            if fam == 'Corda':   # três fios de verdade: as lâminas do mesmo fio seguem uma atrás da outra
                phi += tau / 3 * (o['i'] % 3) - o['c'] + tau * .6 * t
            if ON['breathe']:
                q *= 1 + .05 * sin(tau * 2 * t / LOOP + 5 * s)
            hc = min(s, 1.05) * .78
            alpha = float(smooth(0, .05, u) * (1 - smooth(.84, 1, u)))
            roll = Matrix.Rotation(.15 * sin(o['c'] * 1.7), 4, 'X') @ Matrix.Rotation(.15 * cos(o['c'] * 1.7), 4, 'Y') if fam == 'Anel' else Matrix.Rotation(.05 * sin(o['c'] * 3 + tau * 3 * t / LOOP), 4, 'X') if ON['wobble'] else Matrix()
        elif fam == 'Nucleo':
            bend_core(o, t, bend, foot)
            continue
        else:
            extra(o, fam, t, bend, foot)
            continue
        c = spine(hc, t, bend)
        d = (spine(hc + .12, t, bend) - spine(max(hc - .12, 0), t, bend)) / ((hc + .12 - max(hc - .12, 0)) * H)
        tilt = Matrix.Translation((0, 0, hc * H)) @ Vector((0, 0, 1)).rotation_difference(Vector((d[0] * TILT, d[1] * TILT, 1))).to_matrix().to_4x4() @ roll @ Matrix.Translation((0, 0, -hc * H))
        place(o, s, phi, (foot[0] + c[0], foot[1] + c[1]), tilt, q)
        if fam == 'Aro':
            TIP[o['i']] = o.matrix_basis @ Vector(o.data.vertices[-3].co), phi, alpha
        o.color = (1, 1, 1, alpha)


def bend_core(o, t, bend, foot):
    """Cada anel do núcleo segue a espinha na própria altura; gira em volta dela."""
    a = tau * 6 * t / LOOP if ON['spin'] else 0
    x, y, z = CORE[o.name].T
    c = np.array([spine(h, t, bend) for h in z])
    X = np.stack([(x * cos(a) - y * sin(a)) * R + c[:, 0] + foot[0], (x * sin(a) + y * cos(a)) * R + c[:, 1] + foot[1], z * H], 1)
    o.data.vertices.foreach_set('co', X.astype(np.float32).ravel())
    o.data.update()


def extra(o, fam, t, bend, foot):
    i, on = o['i'], ON['dust'] if fam in ('Risco', 'Tufo', 'Saia', 'Torrao') else ON['bits']
    if TRAIL and fam in ('Tufo', 'Saia'):  # a poeira nasce no pé e FICA onde nasceu (a saia vai meio junto)
        n, life, stay = (12, 1.6, 1.0) if fam == 'Tufo' else (6, 4 / 3, .55)
        old = TRAIL(max(t - (i / n + t / life) % 1 * life, 0))
        foot = [f + (g - f) * stay for f, g in zip(foot, old)]
    F = Matrix.Translation((foot[0], foot[1], .02))
    if fam == 'Risco':
        u = (i / 5 + t / 2) % 1
        r = 3.6 * exp(-1.5 * u)                       # fecha e acelera ao chegar no pé
        o.matrix_basis = F @ Matrix.Rotation(o['c'] + 1.5 * u * 2.3 / .55, 4, 'Z') @ Matrix.Diagonal((r, r, r * .5, 1))
        a = float(smooth(0, .25, u) * (1 - smooth(.8, 1, u))) * .85
    elif fam == 'Saia':
        u = (i / 6 + t / (4 / 3)) % 1
        r, z = 1.1 + 3.2 * u ** .8, .8 + 1.5 * sin(pi * min(u * .62, 1))   # abre e levanta em volta do pé
        o.matrix_basis = F @ Matrix.Rotation(o['c'] + 5.5 * u ** .8, 4, 'Z') @ Matrix.Diagonal((r, r, z, 1))
        a = float(smooth(0, .12, u) * (1 - smooth(.72, 1, u)))
    elif fam == 'Tufo':
        u = (i / 12 + t / 1.6) % 1
        r, a = .4 + 2.7 * u ** .7, .5 * float(1 - smooth(.5, 1, u))
        th = o['c'] + 5.2 * u
        k = .62 * sin(pi * u ** .6) * (.7 + .3 * sin(i * 5)) + 1e-3   # some encolhendo, sem transparência
        o.matrix_basis = F @ Matrix.Translation((r * cos(th), r * sin(th), .25 + 1.5 * u * (.5 + .5 * sin(i * 3) ** 2))) @ Matrix.Rotation(th, 4, 'Z') @ Matrix.Diagonal((k * .8, k * 1.7, k * .62, 1))
    elif fam == 'Torrao':
        u = (i / TORROES + t) % 1
        r, z = .5 + 2.3 * u, 6 * u * (1 - u) * (.6 + .4 * sin(i * 5) ** 2)
        th, k = o['c'] + 3.2 * u, (.2 + .16 * ((i * .73) % 1)) * float(smooth(0, .12, u) * (1 - smooth(.9, 1, u))) + 1e-3
        o.matrix_basis = F @ Matrix.Translation((r * cos(th), r * sin(th), z)) @ Matrix.Rotation(9 * u + i, 4, 'X') @ Matrix.Diagonal((k, k, k, 1))
        a = 1.0
    elif i >= LEAVES:   # folha presa na ponta da cauda (assinatura do Breeze): nasce e some junto com ela
        p, phi, vis = TIP[(i - LEAVES) * 2]
        k = .85 * ASS['tamanho'] * vis + 1e-3
        o.matrix_basis = Matrix.Translation(p) @ Matrix.Rotation(phi + pi / 2, 4, 'Z') @ Matrix.Rotation(.5 + .35 * sin(tau * 3 * t / LOOP + i), 4, 'X') @ Matrix.Translation((k * .8, 0, 0)) @ Matrix.Diagonal((k, k, k, 1))
        a = 1.0
    else:   # soltas: mais folhas no alto, onde o jogador olha; cada uma com órbita, tamanho e tombo próprios
        u = (i * .7549 + t / 4) % 1
        s = .3 + .84 * u ** .75
        far = 1.1 + .42 * ((i * .382) % 1)
        th, r = K * 1.05 * log(s) + i * .5698 * tau, radius(min(s, 1) * H) * far * (1 + .5 * max(s - .95, 0)) + .35
        c = spine(min(s, 1), t, bend)
        k = ASS['tamanho'] * (.44 + .28 * ((i * .73) % 1)) * float(smooth(0, .1, u) * (1 - smooth(.9, 1, u))) + 1e-3
        slim = .34 if ASS['finas'] and i % 4 == 3 else 1   # uma em cada quatro é fio de capim: mesma malha, mais fina e comprida
        o.matrix_basis = F @ Matrix.Translation((c[0] + r * cos(th), c[1] + r * sin(th), s * H)) @ Matrix.Rotation(th + pi / 2, 4, 'Z') @ Matrix.Rotation(.7 * sin(tau * (2 + i % 2) * t / LOOP * 2 + i), 4, 'X') @ Matrix.Rotation(.5 * sin(tau * 4 * t / LOOP + i * 2), 4, 'Y') @ Matrix.Diagonal((k * (1.5 if slim < 1 else 1), k * slim, k, 1))
        a = 1.0
    o.hide_render = not on
    o.color = (1, 1, 1, a)


def frames(parts, folder, view, t0=0, t1=LOOP, size=480, step=1, bend=None, foot=None, cam=None):
    os.makedirs(folder, exist_ok=True)
    camera(view)
    n = int(round((t1 - t0) * FPS))
    for f in range(0, n, step):
        t = t0 + f / FPS
        pose(parts, t, bend, foot(t) if foot else (0, 0))
        if cam:
            cam(t)
        still(f'{folder}/{f // step:04d}.png', None, size)


# ---------- andar: cada altura persegue o pé com mola própria (topo mais mole) ----------
NODES = np.linspace(0, 1, 6)


def springs(foot, t1, dt=1 / 240):
    """Devolve bend(h, t): atraso da altura h em relação ao pé. O pé manda, o topo chega depois e passa um pouco."""
    n = int(t1 / dt) + 2
    w, z = 10 / (.6 + .7 * NODES), .32               # mole em cima, passa do ponto ao frear
    lean = .34 * NODES ** 1.25                       # s de atraso: a 9 un/s a boca fica ~3 un para trás (~17 graus)
    x, v, out = np.zeros((len(NODES), 2)), np.zeros((len(NODES), 2)), np.zeros((n, len(NODES), 2))
    for i in range(n):
        vel = (np.array(foot((i + 1) * dt), float) - np.array(foot(i * dt), float)) / dt
        target = -lean[:, None] * np.clip(vel, -10, 10)
        v += (w[:, None] ** 2 * (target - x) - 2 * z * w[:, None] * v) * dt
        x += v * dt
        out[i] = x
    return lambda h, t: np.array([np.interp(h, NODES, out[min(int(t / dt), n - 1), :, k]) for k in (0, 1)])


def path(t):
    """Parado, corre para a direita, vira de repente, volta e para."""
    seg = [(0, 0), (.6, 0), (1.7, 9.5), (1.75, 9.5), (3.85, -9.5), (3.9, -9.5), (4.95, 0), (8, 0)]
    q = lambda s: np.interp(s, [a for a, _ in seg], [b for _, b in seg])
    return float(np.mean([q(t + d) for d in np.linspace(-.12, .12, 7)])), 0.0


SETS = {  # exercício: (chaves ligadas, segundos)
    'E1_rigido': ('spin', 3), 'E2_sobe': ('climb', 4), 'E3_espinha': ('wave', 4), 'E4_respira': ('climb breathe wobble', 4),
    'E5_poeira': ('climb dust', 4), 'E6_completo': ('climb spin wave breathe wobble dust bits', LOOP)}


def video(folder, out, fps=FPS):
    import subprocess
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-framerate', str(fps), '-i', f'{folder}/%04d.png', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', out], check=True)


if __name__ == '__main__':
    import tempfile, shutil, time
    A = sys.argv[sys.argv.index('--') + 1:]
    reset()
    bpy.context.scene.eevee.taa_render_samples = 12
    ground((108, 142, 84))
    parts = build()
    if A[0] == 'still':
        out = f'{ROOT}/renders/vistas'
        os.makedirs(out, exist_ok=True)
        t = float(A[2]) if len(A) > 2 else 0
        pose(parts, t)
        for v in A[1].split(','):
            still(f'{out}/{v}_{t:.2f}.png', v, 560)
        print('RESULT tris', tris(), 'pecas', len(parts))
    elif A[0] == 'bake':
        s = bpy.context.scene
        s.frame_start, s.frame_end = 0, int(LOOP * FPS) - 1
        camera('game')
        cores = [o for o in parts if o['fam'] == 'Nucleo']
        for core in cores:
            core.shape_key_add(name='Base')
        for f in range(0, int(LOOP * FPS) + 1, 2):
            pose(parts, f / FPS)
            for o in parts:
                if o in cores:
                    continue
                o.rotation_mode = 'QUATERNION'
                l, q, sc = o.matrix_basis.decompose()
                if 'q' in o:
                    p = o['q']
                    if p[0] * q.w + p[1] * q.x + p[2] * q.y + p[3] * q.z < 0:
                        q.negate()
                o['q'] = q[:]
                o.location, o.rotation_quaternion, o.scale = l, q, sc
                for d in ('location', 'rotation_quaternion', 'scale', 'color'):
                    o.keyframe_insert(d, frame=f)
        # núcleo: 24 formas ao longo do ciclo, ligadas em sequência
        n = 48
        for core, j in ((c, j) for c in cores for j in range(n + 1)):
            bend_core(core, j * LOOP / n, None, (0, 0))
            co = np.empty(len(core.data.vertices) * 3, np.float32)
            core.data.vertices.foreach_get('co', co)
            k = core.shape_key_add(name=f'curva_{j:02d}')
            k.data.foreach_set('co', co)
            c = j * LOOP * FPS / n
            for ff, vv in ((c - 5, 0), (c, 1), (c + 5, 0)):
                k.value = vv
                k.keyframe_insert('value', frame=ff)
        for im in bpy.data.images:
            if im.filepath:
                im.pack()
        bpy.ops.wm.save_as_mainfile(filepath=f'{ROOT}/animado.blend', compress=True)
        print('RESULT bake', len(parts))
    else:  # anim <nome> <vista> [tamanho]
        name, view, size = A[1], A[2], int(A[3]) if len(A) > 3 else 440
        t0, tmp = time.time(), tempfile.mkdtemp()
        out = f'{ROOT}/renders'
        os.makedirs(out, exist_ok=True)
        if name == 'andar':
            globals()['TRAIL'] = path
            for k in range(-9, 10):  # riscas no chão: dão a noção de velocidade
                m = mesh('r', [(k * 4 - .1, -40, .01), (k * 4 + .1, -40, .01), (k * 4 + .1, 40, .01), (k * 4 - .1, 40, .01)], [(0, 1, 2, 3)], mat=bpy.data.materials.get('Riscas') or material('Riscas', color=(92, 124, 72)), shade=False)
                obj('r', m)
            frames(parts, tmp, view, 0, LOOP, size, bend=springs(path, LOOP), foot=path)
        else:
            keys, sec = SETS[name]
            for k in ON:
                ON[k] = int(k in keys.split())
            frames(parts, tmp, view, 0, sec, size)
        video(tmp, f'{out}/{name}_{view}.mp4')
        shutil.rmtree(tmp)
        print('RESULT', name, view, round(time.time() - t0), 's')
