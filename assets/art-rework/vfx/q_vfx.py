"""Gera os VFX Q01-Q14:  blender --background --factory-startup --python-exit-code 1 --python q_vfx.py -- Q06 Q08
(sem argumentos = todos). Depois: python folha.py"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vfx_lib as v
from vfx_lib import Fx, K, P, polar, Vector, da

FOAM = ("FFFFFF", "DDF6FA", "A9DCE6")

def fade_ring(t1, a=.0, t0=0.0, i=.12, o=.15):
    return [K(t0, a=1), K(t0 + i, a=a), K(t1 - o), K(t1, a=1)]

def spin(t0, t1, dps, a0=0.0): return (0, 0, a0 - dps * (t1 - t0))  # horario visto de cima

def q01():
    f = Fx(1, "Q01_Wind_Burst"); T = f.c["T"]; ice, blue = ("FFFFFF", "DCF0FF", "A9CFE8"), ("CFE8F8", "9FCDEC", "76ADD2")
    # foice de vento: lamina curva em pe, ponta para a frente; 1 malha, 3 instancias
    f.part("Foice", (0, 0, .6)); rad = lambda u: Vector((math.sin(math.radians(-105 + 210 * u)), -math.cos(math.radians(-105 + 210 * u)), .25))
    f.ribbon("Foice", [P(.92 * math.cos(math.radians(a)), -.8 * math.sin(math.radians(a)), .6 + .1 * math.sin(math.radians(a * 1.7))) for a in range(-105, 106, 15)], .2, .13, ice, up=rad)
    f.part("Cauda", (0, 0, .6))
    for k, (r, z, L) in enumerate([(-.45, .72, 1.0), (.42, .5, .98), (-.12, .92, .9), (.15, .3, .92)]):
        f.ribbon("Cauda", [P(.45 - (L + .4) * i / 9, r * (1 - .55 * (i / 9)) + .09 * math.sin(i * 1.1 + k), .6 + (z - .6) * (.4 + .6 * i / 9) + .05 * math.sin(i * 1.3 + k)) for i in range(10)], .075, .05, blue if k % 2 else ice, peak=.35)
    f.marker("Zona", 1.15, "1FA2FF", 12, .62, .1)
    f.inst("Limite", "Zona", "zone1", fade_ring(T), low=True)
    for n, off, s, roll, a, low in [("Foice1", .02, 1.0, 0, 0, True), ("Foice2", -.12, .74, 32, 0, True), ("Foice3", -.32, .5, -38, .1, False)]:
        p = lambda d: P(off + d, 0, .6)
        f.inst(n, "Foice", "zone1", [K(0, p(-.35), (0, roll, 0), (.35, .35, .5), .6), K(.1, p(-.3), None, (.75 * s, .5 * s, .9 * s), 0), K(.28, p(0), (0, roll * .6, 0), s),
            K(.6, p(.06), (0, -roll * .6 + 6, 0), None, a), K(.95, p(-.04), (0, roll * .8 - 5, 0), (s * .96, s * 1.05, s * .9)), K(1.18, p(0), None, (s * .92, s * 1.08, s * .85), a), K(1.31, None, None, (s * .85, s * 1.1, s * .75), a + .05), K(T, None, None, (s * .6, s * 1.1, s * .3), 1)], low=low)
    f.inst("Cauda", "Cauda", "zone1", [K(0, P(.1, 0, .6), None, (.4, .2, .5), 1), K(.14, a=.1, s=(.7, .5, .8)), K(.4, P(0, 0, .6), (0, 14, 0), 1), K(.85, r=(0, -16, 0)), K(1.31, r=(0, 8, 0), a=.15), K(T, s=(1, .95, .5), a=1)])
    f.finish([(.05, "compressao"), (.2, "forma a rajada"), (.5, "avanco"), (.85, "voo"), (1.15, "alonga"), (1.32, "some (sem estouro)")],
        {"max_vivas": 12, "low": 0, "o_que": "riscos finos atras da cauda, vida 0,25 s"},
        ["Sem explosao final (NoEndFx).", "A malha segue o centro do dano (Hit: 0,3R a 4R na frente do ponto do desenho antigo), nao Skills.drawn."], h=1.6)

def q02():
    path = lambda t: (0, -3.0 * min(t, 1.4) / 1.4); f = Fx(2, "Q02_Dust_Dash", path); T = f.c["T"]
    sand, dark = ("F4E2BE", "DEC496", "B08A55"), ("E2C48E", "C09A62", "8E6A3C")
    f.soft = ["Saia", "Coroa", "Nuvem", "Arrasto"]; s1, s2, s3 = "EBD3A2", "DEC38F", "D0B07A"
    f.bank("Saia", .86, 11, .27, [s1, s3, s2], inner=.1, big=2, groups=4); f.bank("Saia", .6, 5, .18, [s3, s2], z=.3, big=9, groups=2)
    f.part("Arrasto", (0, 0, 0))  # quatro fitas inclinadas para tras, duas de cada lado
    for sg in (-1, 1):
        for z, r, L, w in ((.2, .62, .8, .2), (.5, .5, .84, .18)):
            f.ribbon("Arrasto", [P(.5 - (L + .5) * i / 8, sg * r * math.sin(.35 + 1.45 * (i / 8) ** .6) * (1 - .35 * (i / 8) ** 2), z * (.5 + 1.0 * i / 8)) for i in range(9)], w, .07, s1 if z < .5 else s2, peak=.6)
    f.puff("Nuvem", (0, 0, 0), .32, s1, sq=(1, 1.5, .75), j=.1, rot=0); f.puff("Nuvem", (.3, .2, -.05), .24, s3, 1, (1, 1.4, .7), rot=0); f.puff("Nuvem", (-.28, .1, .08), .22, s2, 1, (1, 1.4, .7), rot=0)
    f.bank("Coroa", 1, 13, .2, [s1, s2, s3], inner=.1); f.petals("Coroa", 9, [s1, s3], .25, 1, .5, .075, .06, curl=-40)
    for k in range(9): f.chunk("Torroes", polar(.8 + .12 * (k % 3) / 2, 40 * k + 9, .1 + .05 * (k % 2)), .08, ("B58A58", "8E6A3C", "644826"))
    f.marker("Zona", .9, "FFA31A", 12, .62, .1)
    f.inst("Limite", "Zona", "caster", fade_ring(T))
    f.inst("Saia", "Saia", "caster", [K(0, s=(1.1, 1.1, .3), a=.15), K(.14, r=(0, 0, -50), s=(.72, .72, 1.25)), K(.3, r=(0, 0, -110), s=(1, 1.04, .9)), K(1.25, r=(0, 0, -520), s=1), K(T - .01, r=(0, 0, -580), s=(.8, .8, 1.3))])
    f.inst("Arrasto", "Arrasto", "caster", [K(.1, s=(.6, .3, .6), a=.6), K(.3, s=1, a=.25), K(.7, s=(1.04, .95, 1.15)), K(1.05, s=1), K(1.28, s=(.95, 1, .8)), K(T, s=(.7, .6, .5), a=1)])
    for k in range(3):  # rastro: poeira que fica para tras, sobe e some ate 1,7R atras (decoracao translucida, nao marca dano)
        ks, t = [], .2 + .16 * k
        while t + .46 < T:
            x = .25 * math.sin(3 * t + 2 * k); ks += [K(t, P(-.35, x, .2), (0, 0, 12 * (k - 1)), .5, .1), K(t + .2, P(-.85, x * 1.2, .35), None, 1.1, .2), K(t + .44, P(-1.3, x * 1.3, .62), None, 1.15, .95), K(t + .455, P(-.35, x, .2), None, .05)]; t += .48
        f.inst(f"Nuvem{k + 1}", "Nuvem", "caster", ks, low=k < 1, decor=True)
    f.inst("Coroa", "Coroa", "burst", [K(T, s=(.5, .5, .6), a=.1), K(T + .12, r=(0, 0, -14), s=(1.25, 1.25, 1.5)), K(T + .25, r=(0, 0, -20), s=(1.5, 1.5, 1.1)), K(T + .5, r=(0, 0, -26), s=(1.5, 1.5, .25), a=1)])
    f.inst("Torroes", "Torroes", "burst", [K(T, s=(.5, .5, 1)), K(T + .14, P(0, 0, .45), (0, 0, -20), (1.1, 1.1, 1.4)), K(T + .28, P(0, 0, .42), None, (1.4, 1.4, 1.4)), K(T + .5, P(0, 0, 0), (0, 0, -40), (1.55, 1.55, .6))], low=False)
    f.finish([(.12, "comprime"), (.35, "arranca"), (.75, "arrasto"), (1.2, "fim da corrida"), (T + .02, "contato"), (T + .22, "coroa 1,5R"), (T + .4, "assenta")],
        {"max_vivas": 20, "low": 6, "o_que": "poeira solta no mundo atras do pe, vida 0,4 s, cor DEC496"},
        ["O tornado e quem corre (SpeedBoost 2,6); o caminho da previa (3R) e so ilustracao, a peca segue o caster.", "O bonus por destruidos nao muda o raio: variar so a altura da Coroa."], h=1.7)

def q03():
    f = Fx(3, "Q03_Vortex_Slam"); T = f.c["T"]; w, s = ("F2F5FB", "C8D2E6", "8C9BB8"), ("A9B7D0", "7D8DAA", "566480")
    for k in range(6): f.spiral("Bracos", 2.12, .5, 60 * k, -150, .06, .3, .15 if k % 2 else .1, .09, w if k % 2 else s, n=11, peak=.55)
    for k in range(3): f.spiral("Funil", .5, 1.25, 120 * k, -260, .08, 1.25, .12, .08, [w, s, w][k], n=13)
    for k in range(10): f.chunk("Detritos", polar(1.75 + .3 * (k % 3) / 2, 36 * k + 10 * (k % 2), .12 + .2 * (k % 4)), .12, [("9A8A78", "74675A", "4E453D"), s][k % 2], 1.3)
    f.petals("Coroa", 13, [w, s], .2, 1, .5, .065, .05, curl=-62, seg=7)
    f.roll("Onda", 1, .13, .2, w, 13, seg=39)
    f.marker("Zona", 2.2, "3F86FF", 22)
    f.inst("Limite", "Zona", "caster", fade_ring(T))
    f.inst("Bracos", "Bracos", "caster", [K(0, s=(1, 1, .3), a=1), K(.25, r=spin(0, .25, 90), s=1, a=0), K(1.2, r=(0, 0, -200)), K(1.8, r=(0, 0, -370), s=(.86, .86, 1.3)), K(2.3, r=(0, 0, -560), s=(.55, .55, 1.6)), K(T, r=(0, 0, -640), s=(.35, .35, .5))])
    f.inst("Funil", "Funil", "caster", [K(.35, s=(1.5, 1.5, .1), a=1), K(.8, r=(0, 0, -170), s=(1.4, 1.4, .55), a=0), K(1.5, r=(0, 0, -450), s=(1.05, 1.05, 1)), K(2.25, r=(0, 0, -800), s=(.75, .75, 1.35)), K(2.4, r=(0, 0, -880), s=(.8, .8, 1.4)), K(T, r=(0, 0, -940), s=(1.1, 1.1, .1))])
    for n, t0, t1 in (("Detritos1", .25, 1.45), ("Detritos2", 1.0, 2.45)):
        f.inst(n, "Detritos", "caster", [K(t0, r=(0, 0, 0), s=(1, 1, .3), a=0), K((t0 + t1) / 2, P(0, 0, .15), (0, 0, -130), (.75, .75, 1)), K(t1, P(0, 0, .5), (0, 0, -330), (.2, .2, 1.2))], low=t0 < 1)
    f.inst("Onda", "Onda", "burst", [K(T, s=(.5, .5, 1)), K(T + .12, s=(1.9, 1.9, 1.6)), K(T + .24, s=(2.45, 2.45, .9)), K(T + .4, s=(2.5, 2.5, .1), a=1)])
    f.inst("Coroa", "Coroa", "burst", [K(T, s=(.5, .5, 1)), K(T + .14, r=(0, 0, -12), s=(1.8, 1.8, 1.8)), K(T + .28, r=(0, 0, -18), s=(2.4, 2.4, 1.3)), K(T + .5, r=(0, 0, -24), s=(2.45, 2.45, .3), a=1)])
    f.finish([(.2, "zona aparece"), (.8, "suga"), (1.6, "funil baixo"), (2.25, "comprime"), (T + .03, "bate"), (T + .2, "solta 2,5R"), (T + .4, "some")],
        {"max_vivas": 16, "low": 5, "o_que": "poeira clara indo para o centro; mais emissao conforme destruidos (nunca mais raio)"},
        ["O funil original fica inteiro no centro; Funil e um segundo anel baixo em volta."], h=1.9)

def zig(f, part, a, b, n, w, color, amp, h=None, seed=0):
    """raio em zigue-zague"""
    a, b = Vector(a), Vector(b); R = f.rnd; pts = [a]
    for i in range(1, n): pts.append(a.lerp(b, i / n) + Vector((R.uniform(-1, 1), R.uniform(-1, 1), 0)) * amp)
    f.ribbon(part, pts + [b], w, h or w * 1.6, color, up=(.3, 1, .2) if abs((b - a).z) > .3 else (0, 0, 1), peak=.15, flat=False)

def q04():
    f = Fx(4, "Q04_Thunder_Strike", seed=44); T = f.c["T"]; cl, el = ("6F7DB4", "434D7C", "262C50"), ("FFFFFF", "D8F0FF", "8CC8FF"); rock = ("6E7490", "4A4F6A", "2E3148")
    f.part("Nuvem", (0, 0, 3.2))
    for x, y, z, r in [(0, 0, 3.4, .58), (.5, .1, 3.2, .44), (-.5, .15, 3.22, .46), (.1, .5, 3.18, .4), (-.05, -.5, 3.2, .42)]: f.puff("Nuvem", (x, y, z), r, cl, sq=(1, 1, .72), j=.05)
    for k in range(4): f.puff("Nuvem", polar(.78, 90 * k + 30, 3.06), .27, cl, sub=1)
    f.part("Carga", (0, 0, 3.0))
    for k in range(3): zig(f, "Carga", polar(1.12, 120 * k + 40, 3.15), polar(.15, 120 * k + 75, 2.78), 5, .05, el, .12)
    f.part("Raio", (0, 0, 3.0)); R = f.rnd
    main = [Vector(p) for p in [(0, 0, 3.0), (-.34, .06, 2.45), (.16, -.04, 2.32), (-.3, .06, 1.72), (.24, -.04, 1.56), (-.2, .04, .92), (.16, -.02, .78), (0, 0, 0)]]
    f.glow = ["Raio", "Estouro", "Carga"]; fr = Vector((.2, 1, .1)).normalized()
    f.ribbon("Raio", main, .25, .03, "3D9BFF", up=fr, peak=.2); f.ribbon("Raio", [p - fr * .1 * (1 - i / 7) for i, p in enumerate(main)], .15, .24, "FFFFFF", up=fr, peak=.2)  # miolo branco atravessa a borda azul
    for i, d in ((1, (-.45, .1, -.5)), (2, (.55, -.1, -.6)), (5, (-.5, .15, -.4))):
        a = main[i]; m = a + Vector(d) * .5 + Vector((0, .08, .1)); f.ribbon("Raio", [a - Vector(d) * .1, a, m, a + Vector(d)], .1, .13, "6FC0FF", up=(.2, 1, .1), peak=.3)
    for k in range(9): r = [1, .72, .86][k % 3]; f.spike("Estouro", polar(.12, 40 * k, .02), polar(.95 * r, 40 * k + 5, .12 + .42 * (k % 2)), .12, ["FFFFFF", "6FC0FF", "FFFFFF"][k % 3])
    for k in range(6): zig(f, "Fissura", polar(.1, 60 * k, .02), polar(.97 - .15 * (k % 2), 60 * k + 14, .02), 5, .035, ("AAD7FF", "4F8CFF", "2E55C8"), .06, .02)
    for k in range(8): f.chunk("Pedras", polar(.8 + .1 * (k % 2), 45 * k + 8, .08), .1, rock)
    f.marker("Zona", 1.6, "2E86FF", 14, .7, .15)
    for k in range(8): f.surface("Zona", [polar(1.05, 45 * k + 8, .03), polar(1.3, 45 * k + 3, .03), polar(1.3, 45 * k + 13, .03)], [(0, 1, 2)], "5B9BFF")
    f.inst("Alvo", "Zona", "zone1", [K(0, s=(1, 1, 1), a=.5), K(.06, a=0), K(T), K(T + .12, a=1)])
    z = lambda h=0: P(0, 0, 3.2 + h)
    f.inst("Nuvem", "Nuvem", "zone1", [K(0, z(.4), s=.2), K(.12, z(.15), (0, 0, -10), .62), K(.3, z(.12), (0, 0, -22), (.66, .66, .58)), K(T + .02, z(.2), None, (.68, .68, .68)), K(T + .2, z(.2), (0, 0, -34), .62, 0), K(T + .45, z(.35), (0, 0, -50), (.45, .45, .2), 1)])
    f.inst("Carga", "Carga", "zone1", [K(.1, P(0, 0, 3.15), s=(.7, .7, 1), a=1), K(.12, a=0), K(.17, r=(0, 0, 0)), K(.18, r=(0, 0, 50)), K(.25), K(.26, r=(0, 0, 100)), K(T, s=(.7, .7, 1.3)), K(T + .02, a=1)], low=False)
    f.inst("Raio", "Raio", "zone1", [K(.27, P(0, 0, 3.0), s=(.5, .5, .12)), K(T, s=1), K(T + .08, s=(1.25, 1.25, 1)), K(T + .1, r=(0, 0, 150), s=(.8, .8, 1)), K(T + .17, s=(.5, .5, 1)), K(T + .22, s=(.15, .15, 1), a=.6)])
    f.inst("Estouro", "Estouro", "burst", [K(T, s=(.4, .4, .6)), K(T + .06, s=(1.55, 1.55, 1.7)), K(T + .16, r=(0, 0, -6), s=(1.6, 1.6, .9)), K(T + .28, s=(1.6, 1.6, .05), a=.5)])
    f.inst("Fissura", "Fissura", "burst", [K(T, s=(.5, .5, 1)), K(T + .07, s=(1.6, 1.6, 1)), K(T + .3, a=0), K(T + .6, a=1)], low=False)
    f.inst("Pedras", "Pedras", "burst", [K(T, s=(.4, .4, 1)), K(T + .15, P(0, 0, .6), (0, 0, -15), (1.1, 1.1, 1)), K(T + .28, P(0, 0, .55), None, (1.4, 1.4, 1)), K(T + .5, P(0, 0, 0), (0, 0, -30), (1.65, 1.65, .8))], low=False)
    f.finish([(.05, "aviso 1,6R"), (.22, "carrega"), (.32, "desce"), (T + .01, "contato"), (T + .09, "pico"), (T + .22, "decai"), (T + .42, "nuvem some")],
        {"max_vivas": 14, "low": 5, "o_que": "faiscas azuis no contato, vida 0,3 s, sem PointLight no Low"},
        ["Nuvem e raio nascem sobre o alvo, nao no tornado (prancha desenha saindo do tornado).", "Um unico pico claro; sem tremida."], h=3.6)

def orbit(r, z, a0, dps, t0, t1, step, rot0=0.0):
    n = max(1, round((t1 - t0) / step)); return [(t0 + (t1 - t0) * i / n, polar(r, a0 - dps * (t1 - t0) * i / n, z), (0, 0, rot0 + a0 - dps * (t1 - t0) * i / n)) for i in range(n + 1)]

def q05():
    f = Fx(5, "Q05_Eye_Of_The_Storm"); T = f.c["T"]; a, b = ("9FB2E0", "6479B6", "3B4A7C"), ("7C8CC4", "465A96", "2C3A66")
    for x, y, r, c in [(-.16, -.62, .46, b), (.08, .08, .68, a)]: f.puff("Nuvem", (x, y, 0), r, c, sq=(.95, 1.15, .4), j=.09)
    f.puff("Nuvem", (-.2, .74, -.02), .36, b, 1, (1, 1.2, .45)); f.puff("Nuvem", (.36, -.5, .02), .3, a, 1, (1, 1.2, .45)); f.puff("Nuvem", (-.42, .3, -.03), .28, a, 1, (1, 1.2, .45))
    f.soft = ["Nuvem"]
    for k in range(6): f.spiral("Topo", 2.45, .85, 60 * k, -135, .0, .32, .2 if k % 2 else .13, .12, a if k % 2 else b, n=9, peak=.45)
    R = f.rnd
    for k in range(50):
        r, g = 2.6 * math.sqrt((k + .5) / 50), k * 137.5; L = R.uniform(1.4, 1.8); p = polar(r, g, R.uniform(.35, .85))
        f.streak("Chuva", p + polar(L * math.tan(math.radians(R.uniform(15, 20))), g - 90, L), p, .032, ("BFE2FF", "5AA2FF", "2F74F0"))
    f.marker("Zona", 2.8, "3A8CFF", 26, .64, .14)
    f.inst("Limite", "Zona", "caster", fade_ring(T, i=.2, o=.25))
    for k in range(4):
        tr = orbit(1.92, 2.08, 90 * k, 34, .35, 6.5, .45); ks = [K(0, polar(1.0, 90 * k + 40, 2.35), (0, 0, 90 * k + 40), .15), K(.2, polar(1.45, 90 * k + 18, 2.2), (0, 0, 90 * k + 18), .6)]
        g = (1.08, .74, .96, .84)[k]; ks += [K(t, p, r, g) for t, p, r in tr]; e = tr[-1]
        ks += [K(6.75, polar(1.95, 90 * k - 217, 2.15), (0, 0, 90 * k - 217), (.7, .7, .6), .2), K(T, polar(2.0, 90 * k - 225, 2.25), (0, 0, 90 * k - 225), (.3, .3, .2), 1)]
        f.inst(f"Nuvem{k + 1}", "Nuvem", "caster", ks)
    f.inst("Topo", "Topo", "caster", [K(.3, P(0, 0, 2.25), s=(.5, .5, .3), a=1), K(.8, P(0, 0, 2.3), (0, 0, -30), 1, 0), K(6.3, None, (0, 0, -360)), K(6.9, P(0, 0, 2.35), (0, 0, -395), (1, 1, .2), 1)], low=False)
    for n, off in (("Chuva1", 0.0), ("Chuva2", .15)):  # duas laminas alternadas, ciclo 0,3 s
        ks, t, i = [K(.3 + off, P(0, 0, .15), (0, 0, 0), 1, .1)], .3 + off, 0
        while t + .3 < T - .05:
            i += 1; ks += [K(t + .28, P(0, 0, -.75), (0, 0, 77 * (i - 1) + 8)), K(t + .3, P(0, 0, .15), (0, 0, 77 * i))]; t += .3
        f.inst(n, "Chuva", "caster", ks, low=off == 0)
    f.finish([(.12, "nuvens juntam"), (.45, "chuva comeca"), (2.0, "ativa 2,8R"), (4.0, "pico"), (6.4, "segue"), (6.8, "dissolve")],
        {"max_vivas": 30, "low": 0, "o_que": "respingo no chao; a chuva ja e malha (nao somar emissor de chuva)"},
        ["Centro aberto so para leitura: o dano vale no disco inteiro, por isso chove no meio tambem.", "Sem explosao final."], h=2.7)

def q06():
    f = Fx(6, "Q06_Tidal_Surge", seed=61); T = f.c["T"]; br, md, dp, wi = ("A4F0EA", "62D0D2", "38A8B8"), ("5CCAD2", "2A9DB2", "1A7C98"), ("2A93AC", "13708E", "0C4A68"), FOAM
    # 7 poses do mesmo perfil parametrico; so uma aparece por vez: (altura, enrolar em graus, avanco do pe, meia largura)
    poses = [(.3, 8, .30, .80), (.75, 25, .30, .92), (1.15, 60, .28, 1.0), (1.25, 115, .30, 1.0), (1.08, 160, .34, 1.0), (.66, 150, .44, 1.0), (.28, 60, .46, 1.0)]
    N = 14; f.soft = ["Splash", "Espuma"]
    for k, (H, curl, foot, half) in enumerate(poses):
        m = f"Onda{k + 1}"; f.part(m); V, F, C = [], [], []
        for i in range(N + 1):
            u = -1 + 2 * i / N; e = max(0, 1 - abs(u) ** 3.4) ** .6; h = H * e * (1 + .07 * math.sin(3 * u + 1)) + .012; c = math.radians(curl * (.45 + .55 * e) * (1 + .18 * u))
            y0 = .55 - .47 * u * u; rho = .27 * h; cy, cz = y0 - .02, h - rho
            pr = [(y0 - (.44, .5, .6, .62, .62, .62, .62)[k] * (.35 + .65 * e), 0), (y0 - .36 * e, .34 * h), (y0 - .16 * e, .78 * h)]
            pr += [(cy + rho * 1.15 * math.sin(c * g) * (1 + .35 * g), cz + rho * math.cos(c * g)) for g in ((0, 1.2, 1.25) if i % 6 == 2 else (0, .95, 1.0) if i % 3 == 2 else (0, .3, .8))]  # crista e labio: a espuma desce em dentes
            pr += [(cy + rho * .75 * math.sin(c * .55), cz + rho * .5 * math.cos(c * .55)), (y0 - .03 * e, .42 * h), (y0 + foot * (.3 + .7 * e) * .78, .1 * h), (y0 + foot * (.3 + .7 * e), 0)]
            V += [P(a, u * half, z) for a, z in pr]
        n = len(pr)
        for i in range(N):
            for j in range(n - 1):
                a, b = i * n + j, (i + 1) * n + j; F += [(a, a + 1, b + 1), (a, b + 1, b)]
                C += [[dp, md, br, wi, md, br, md, dp, dp][j]] * 2  # degrade por altura; espuma so na crista, azul entre os dentes
        if normal_up(V, F): F = [tuple(reversed(x)) for x in F]
        f.add(m, V, F, C)
    for k, (r, L) in enumerate([(-.62, .8), (-.25, .98), (.12, .9), (.5, .85)]):
        f.ribbon("Esteira", [P(.05 - L * i / 5, r + .07 * math.sin(i * 2 + k), .03) for i in range(6)], .08, .04, wi if k % 2 else br, peak=.3)
    for k in range(12):  # coroa de agua: linguas finas em parabola, pontas caindo para fora, alturas variadas + gotas soltas
        q = k % 3; a = 30 * k + f.rnd.uniform(-9, 9); f.tongue("Splash", polar(.3 + .08 * q, a, 0), polar(.86 + .05 * q, a + 12, (.3, .2, .12)[q] * f.rnd.uniform(.8, 1.2)), .06, [wi, br, md][q], 4, .8)
    for k in range(7): f.puff("Splash", polar(.55 + .3 * (k % 3) / 2, 51 * k + 20, .5 + .13 * (k * 2 % 5) / 2), .05 + .015 * (k % 2), wi if k % 2 else br, 1, (.8, .8, 1.4))
    f.foam("Espuma", 1, (3, 2, 3, 2, 2, 3, 2, 3, 2), .17, [wi, br]); f.foam("Espuma", .62, (1, 2, 1, 2), .11, [br, wi])
    for k in range(9): f.chunk("Gotas", polar(.68 + .15 * (k % 2), 40 * k + 15, .2 * (k % 3)), .07, br, 1.4)
    f.marker("Zona", 1.2, "00CFE6", 14, .62, .11)
    f.inst("Limite", "Zona", "zone1", fade_ring(T))
    cut = [0, .16, .32, .5, .72, .95, 1.15, T]; sc = [(.7, 1.0), (1.0, 1.05), (1.0, 1.05), (1.02, 1.0), (1.0, .98), (1.0, 1.0), (1.0, 1.0)]
    for k in range(7):  # troca seca de pose; dentro de cada uma a altura continua a curva
        H = [p[0] for p in poses]; h0 = 1 if k == 0 else (H[k - 1] + H[k]) / 2 / H[k]; h1 = (H[k] + H[k + 1]) / 2 / H[k] if k < 6 else .55
        f.inst(f"Onda{k + 1}", f"Onda{k + 1}", "zone1", [K(cut[k], P((.3, .2, .06, 0, 0, 0, 0)[k]), s=(sc[k][0], 1, h0 if k else .3)), K((cut[k] + cut[k + 1]) / 2, P((.24, .13, .03, 0, 0, 0, 0)[k]), s=(1, 1, 1)), K(cut[k + 1] - .002, P((.2, .06, 0, 0, 0, 0, 0)[k]), s=(1, 1, h1))])
    f.inst("Esteira", "Esteira", "zone1", [K(.36, s=(1, .4, 1), a=.6), K(.6, s=1, a=0), K(1.2, s=(1.05, 1, 1)), K(T, a=1)], low=False)
    f.inst("Splash", "Splash", "burst", [K(T - .001 + .001, s=(.6, .45, .5)), K(T + .1, s=(1.15, 1.15, 1.15)), K(T + .22, s=(1.45, 1.45, 1.0)), K(T + .42, s=(1.5, 1.5, .25)), K(T + .5, s=(1.5, 1.5, .05), a=1)])
    f.inst("Espuma", "Espuma", "burst", [K(T, s=(.6, .6, 1)), K(T + .22, s=(1.5, 1.5, 1.2)), K(T + .5, P(-.0, 0, 0), None, (1.5, 1.5, .8), 0), K(T + .8, P(-.12, 0, 0), None, (1.36, 1.36, .2), 1)])
    f.inst("Gotas", "Gotas", "burst", [K(T, s=(.4, .4, 1)), K(T + .18, P(0, 0, .85), (0, 0, 20), 1.1), K(T + .32, P(0, 0, .75), None, 1.35), K(T + .58, P(0, 0, -.1), (0, 0, 40), (1.6, 1.6, 1))], low=False)
    f.finish([(.08, "agua sobe a frente"), (.26, "cresce"), (.42, "parede"), (.62, "dobra"), (.85, "labio cai"), (1.08, "quebra"), (1.28, "lamina de espuma"), (T + .14, "impacto 1,5R"), (T + .5, "recua")],
        {"max_vivas": 18, "low": 5, "o_que": "spray na crista, vida 0,3 s"},
        ["A zona do servidor nasce CENTRADA no tornado; a onda e desenhada na metade da frente dela, entao nunca passa pelo caster.", "Onda1..7 sao poses: so uma visivel por vez (troca de Transparency, sem fade)."], h=2.0, max_tris=4000)

def normal_up(V, F):
    """True se a encosta de tras (face 0) esta virada para baixo"""
    from mathutils.geometry import normal
    m = len(F) // 2; m -= m % 18; return normal([V[i] for i in F[m]]).z < 0

def q07():
    f = Fx(7, "Q07_Inferno_Spiral"); T = f.c["T"]; fl, rd = ("FFD24A", "FF8A26", "E0481C"), ("FF8A26", "E0481C", "A62A18"); co, dk = ("A83A22", "7A2418", "431818"), ("C8431E", "9A2A18", "5A1A14")
    prof = [(.2, 0), (.23, .36), (.32, .6), (.44, .88), (.6, 1.12)]; ring = lambda r, z, j, g=0: [polar(r * (1 + .1 * (s % 2)) + g, 45 * s - 34 * j, z) for s in range(8)]
    f.loft("Nucleo", [ring(r, z, j) for j, (r, z) in enumerate(prof[:2])], lambda j, s: co if s % 3 else dk, cap=False)
    bowl = ring(*prof[4], 4) + [polar(r, 45 * s - 136, z) for r, z in ((.44, .9), (.16, .4)) for s in range(8)]  # miolo aberto, visto de cima
    f.surface("Nucleo", bowl, [(8 * j + s, 8 * j + (s + 1) % 8, 8 * j + 8 + (s + 1) % 8, 8 * j + 8 + s) for j in (0, 1) for s in range(8)] + [tuple(range(16, 24))], [("FFA62A", "E0581C", "A83A18")] * 8 + [("8E2C18", "5A1A12", "2E0E0C")] * 8 + ["1E0A0A"])
    f.loft("Chamas", [ring(r, z, j + 1, .015) for j, (r, z) in enumerate(prof[1:])], lambda j, s: (("F2661C", "D9441A"), ("FF9A26", "F2701C"), ("FFD84A", "FFB02A"))[j][s % 2], cap=False)  # parede de fogo (Neon): escuro so no terco de baixo
    f.glow = ["Chamas"]
    for k in range(4): f.spiral("Chamas", .28, .74, 90 * k, -230, .04, 1.32 + .14 * (k % 2), .12, .08, fl if k % 2 else rd, n=12, peak=.6)
    for k in range(6): f.spike("Chamas", polar(.5, 60 * k, 1.0), polar(.72, 60 * k - 24, 1.36 + .18 * (k % 2)), .11, fl if k % 2 else rd, 3)
    # brasa: trecho de faixa ao longo de y; cada fogo encosta no vizinho e vira um rastro continuo, sempre dentro dos 0,63R
    f.part("Fogo", (0, 0, 0)); ys = [-.6, -.36, -.12, .12, .36, .6]
    for w, z, c in ((1, .02, ["431818", "5A1A14"]), (.52, .05, ["FF7A1A", "FFA62A", "F2551A"])):
        wl, wr = [[w * f.rnd.uniform(.26, .4) for _ in ys] for _ in "lr"]
        if w == 1: wl[0] = wl[-1] = wr[0] = wr[-1] = .24
        V = [Vector((x, y, z)) for y, a, b in zip(ys, wl, wr) for x in (-a, b)]; f.surface("Fogo", V, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(5)], [c[i % len(c)] for i in range(5)])
    for k, (x, y, h) in enumerate([(.05, -.46, .4), (-.14, -.2, .52), (.13, .04, .62), (-.08, .26, .44), (.1, .47, .34)]): f.spike("Fogo", (x, y, .02), (x * .4, y + .12, h), .14, fl if k % 2 == 0 else rd, 3)
    f.petals("Coroa", 15, [fl, rd, fl], .3, 1, .66, .11, .09, curl=-34, seg=5, peak=.25)
    f.loop("Coroa", .8, .07, .1, fl, 20, .05)
    f.marker("Zona", .9, "FF6A10", 12, .62, .1)
    f.inst("Limite", "Zona", "zone1", fade_ring(T))
    n = 0; t = 0.0
    while t < T - 1e-6:  # SkillService: um fogo a cada 0,4 s, raio 0,7 x zona, dura TrailSeconds
        x, y, r = v.zones(f.c, t)[0]; a, b = [Vector(v.zones(f.c, q)[0][:2]) for q in (max(t - .05, 0), t + .05)]; yaw = math.degrees(math.atan2((b - a).y, (b - a).x)) + 90; f.trail.append((x, y, round(r * .7, 3), round(t, 2), round(t + f.c["TrailSeconds"], 2))); n += 1
        f.inst(f"Fogo{n}", "Fogo", "origin", [K(t, (x, y, 0), (0, 0, yaw + 180 * (n % 2)), (.3, .3, .3)), K(t + .15, None, None, (1, 1, 1.2)), K(t + 1.0, None, None, (1, 1, .85)), K(t + 2.4, None, None, (1, 1, .3)), K(t + 3.0, None, None, (.85, .85, .05), .8)])
        t += .4
    def body(d): return [K(0, s=(.25, .25, .1), r=(0, 0, 0))] + [K(t, None, (0, 0, -d * t), s) for t, s in [(.12, (.7, .7, .5)), (.3, (1, 1, 1.08)), (.7, (.94, .94, 1)), (1.1, (1, 1, 1.08)), (1.5, (.94, .94, 1)), (1.9, (1, 1, 1.08)), (2.2, (1, 1, 1)), (2.4, (.7, .7, 1.25)), (T, (1.0, 1.0, .3))]]
    f.inst("Nucleo", "Nucleo", "zone1", body(540)); f.inst("Chamas", "Chamas", "zone1", body(540))
    f.inst("Coroa", "Coroa", "burst", [K(T, s=(.5, .5, .8)), K(T + .12, r=(0, 0, -14), s=(1.45, 1.45, 1.7)), K(T + .25, r=(0, 0, -22), s=(1.8, 1.8, 1.2)), K(T + .5, r=(0, 0, -30), s=(1.8, 1.8, .15), a=.9)])
    f.finish([(.1, "solta a chama"), (.45, "mini funil"), (1.1, "zigue-zague"), (1.9, "viagem"), (2.4, "compacta"), (T + .18, "coroa 1,8R"), (3.6, "brasas"), (4.9, "apaga")],
        {"max_vivas": 22, "low": 6, "o_que": "brasas subindo do mini funil e do fogo; fumaca so 3 baforadas finas no burst"},
        ["Rastro = 7 fogos fixos (x, y, r, inicio, fim em rastro_de_fogo). O servidor solta no tick de 0,2 s: criar o fogo pelo relogio do cliente erra ate 0,2 s."], h=2.2)

def q08():
    f = Fx(8, "Q08_Black_Hole"); T = f.c["T"]; vo, ni, li = ("B98AE6", "783CAA", "43206E"), ("6A54B8", "3A2A7C", "1C1440"), ("F0E4FF", "B9A6FF", "8A62D8"); Z = .42
    # tudo com zona = 1: a escala da instancia e o raio real (1 -> 3)
    f.part("Nucleo", (0, 0, Z)); f.puff("Nucleo", (0, 0, Z), .25, ("140A24", "0D0816", "060309"), 2, (1, 1, 1), 0)
    f.part("Disco", (0, 0, Z)); f.part("Halo", (0, 0, Z))
    f.loop("Disco", .4, .05, .035, li, 20, Z)
    for k in range(6): f.spiral("Disco", .78, .3, 60 * k, -170, Z - .02, Z, .085, .05, vo if k % 2 else ni, n=10, peak=.55)
    for k in range(5): f.spiral("Halo", .98, .42, 72 * k + 20, -150, Z - .1, Z + .02, .032, .03, li if k % 2 else vo, n=9, peak=.6)
    f.part("Lascas", (0, 0, Z))
    for k in range(10): f.chunk("Lascas", polar(.82 + .12 * (k % 2), 36 * k, Z + .05 * (k % 3 - 1)), .05, ni if k % 3 else vo, 1.4)
    f.loop("Onda", 1, .05, .1, li, 32)
    f.petals("Onda", 14, [vo, li], .3, .95, .3, .045, .05, curl=-48, seg=5)
    f.marker("Zona", 1.0, "B04DFF", 18, .64, .1, e=.02); f.marker("ZonaG", 1.0, "B04DFF", 26, .64, .065, e=.011)  # duas larguras: o tracado cresce 3x junto com a zona
    f.inst("Limite", "Zona", "zone1", [K(0, s=1, a=1), K(.12, s=(1.048, 1.048, 1), a=0), K(1.5, s=(1.6, 1.6, 1))]); f.inst("LimiteG", "ZonaG", "zone1", [K(1.501, s=(1.6, 1.6, 1), a=0), K(4.85, s=(2.94, 2.94, 1)), K(T, s=(3, 3, 1), a=1)])
    g = lambda t: 1 + 2 * t / T; z = lambda s: P(0, 0, Z * s)
    def grow(dps, end, a0=0): return [K(0, z(1), (0, 0, a0), .1), K(.35, z(1.1), (0, 0, a0 - dps * .35), g(.35))] + [K(t, z(g(t)), (0, 0, a0 - dps * t * (1 + .06 * t)), g(t)) for t in (1.5, 3.0, 4.0, 4.7)] + end
    f.inst("Nucleo", "Nucleo", "zone1", [K(0, z(1), None, .05), K(.35, z(1.1), None, 1.2), K(4.0, z(2.6), None, 2.7), K(4.7, z(2.88), None, 2.95), K(4.9, z(2.6), None, 1.1), K(T, z(2.4), None, .15)])
    f.inst("Disco", "Disco", "zone1", grow(110, [K(4.9, z(2.6), (0, 0, -900), 1.3), K(T, z(2.4), (0, 0, -1010), .25)]))
    f.inst("Halo", "Halo", "zone1", grow(70, [K(4.9, z(2.6), (0, 0, -640), 1.5), K(T, z(2.4), (0, 0, -730), .3)]))
    for n, t0 in (("Lascas1", .4), ("Lascas2", 1.3)):  # espirala para dentro em ciclos de 1,8 s
        ks, t, i = [], t0, 0
        while t + 1.75 < 4.9:
            ks += [K(t, z(g(t)), (0, 0, 50 * i), g(t), .0), K(t + 1.2, z(g(t + 1.2)), (0, 0, 50 * i - 160), g(t + 1.2) * .62), K(t + 1.74, z(g(t + 1.74)), (0, 0, 50 * i - 330), g(t) * .15)]; t += 1.8; i += 1
        f.inst(n, "Lascas", "zone1", ks, low=t0 < 1)
    f.inst("Onda", "Onda", "burst", [K(T, P(0, 0, .8), s=(.4, .4, 1)), K(T + .12, P(0, 0, .4), (0, 0, -12), (2.6, 2.6, 2.4)), K(T + .25, P(0, 0, .15), (0, 0, -20), (3.45, 3.45, 1.6)), K(T + .5, P(0, 0, .02), (0, 0, -28), (3.5, 3.5, .15), 1)])
    f.finish([(.15, "nasce a 3R"), (.8, "raio 1,3R"), (2.2, "cresce"), (4.4, "pico 2,8R"), (4.88, "contrai"), (T + .1, "colapso"), (T + .24, "anel 3,5R"), (T + .42, "some")],
        {"max_vivas": 20, "low": 6, "o_que": "pontos lilas indo para o centro; sem distorcao de tela"},
        ["Singularidade separada: centro fixo a 3R na direcao do Q (o codigo nao tem Aim aqui); o caster nao muda.", "No fim a zona real (3R) encosta no eixo do caster: por isso so o Halo fino chega na borda; Disco e nucleo ficam em 78%."], h=2.8)

def q09():
    path = lambda t: (0, -2.4 * min(max((t - 1.3) / 1.9, 0), 1)); f = Fx(9, "Q09_Ashfall", path); T = f.c["T"]
    ash, sl, wh = ("C3C8D0", "A0A6AE", "70757C"), ("8A9098", "5A6068", "454B55"), ("F2F4F7", "D4D9E0", "A0A6AE")
    f.soft = ["Parede", "ParedeAlta"]
    R = f.rnd
    for part, n, r0, sz, cs in (("Parede", 6, 2.3, .5, ["7E858E", "9AA1AA", "8C939D"]), ("ParedeAlta", 5, 2.1, .4, ["B4BAC3", "CDD2D9", "A8AFB8"])):  # cada baforada = 4-5 bolas sobrepostas, como a nuvem da Q04; duas alturas
        for g in range(n):
            a = 360 * (g + R.uniform(-.14, .14)) / n
            for m, (dt, dr, dz, q) in enumerate(((0, 0, .3, 1), (.62, .08, .16, .72), (-.6, -.06, .2, .62), (.2, -.1, .82, .58), (-.95, .12, .06, .42))[:5 - g % 2]):
                q *= sz * R.uniform(.9, 1.1); f.puff(part, polar(min(r0 + dr + R.uniform(-.1, .1), 2.92 - q), a + math.degrees(dt * sz * 1.25 / r0) + R.uniform(-2, 2), sz * dz * 1.2 + .1), q, cs[(g + m) % 3], 1, (1, 1, .9), .09)
    for k, (r0, r1, a, z0, z1, w, c) in enumerate([(2.5, 2.7, 0, 1.0, 1.25, .1, ash), (2.7, 2.4, 130, 1.45, 1.7, .08, wh), (2.4, 2.6, 250, 1.95, 2.2, .11, sl), (2.1, 2.45, 60, 2.4, 2.5, .08, ash)]):
        f.spiral("Vento", r0, r1, a, -(105, 80, 95, 70)[k], z0, z1, w, .05, c, n=5)
    for k in range(48):  # cinza: riscos diagonais no sentido da queda
        r, a, z = .9 + 1.85 * math.sqrt((k + .5) / 48), 137.5 * k, R.uniform(.5, 2.5); f.streak("Cinza", polar(r, a, z + .4), polar(r, a - math.degrees(.34 / r), z), .05, ("FFFFFF", "E4E8EE", "4A505A")[k % 3])
    for k in range(10): f.chunk("Detritos", polar(1.7 + 1.0 * (k % 4) / 3, 36 * k, .25 + .45 * (k % 5)), .08, ("8A9098", "70757C", "454B55"), 1.2)
    f.petals("Sopro", 10, [ash, sl], .45, 1, .28, .1, .06, curl=-34, seg=5)
    f.marker("Zona", 3.0, "3FA8FF", 28, .64, .14)
    f.inst("Limite", "Zona", "caster", fade_ring(T, i=.2))
    f.inst("Parede", "Parede", "caster", [K(0, s=(.35, .35, .3)), K(.18, r=(0, 0, -20), s=(.75, .75, .9)), K(.35, r=(0, 0, -36), s=(1, 1, 1.15), a=.5), K(1.2, r=(0, 0, -72), s=(1, 1, .95)), K(2.1, r=(0, 0, -110), s=(1, 1, 1.15)), K(3.0, r=(0, 0, -148), s=(1, 1, .95)),
        K(T, r=(0, 0, -186), s=(1, 1, 1.2), a=.5), K(T + .3, r=(0, 0, -196), s=(1, 1, .8), a=.7), K(T + .6, r=(0, 0, -204), s=(1, 1, .25), a=1)])
    f.inst("ParedeAlta", "ParedeAlta", "caster", [K(.12, P(0, 0, .1), s=(.5, .5, .3)), K(.5, P(0, 0, .7), (0, 0, -40), 1, .5), K(1.5, P(0, 0, .95), (0, 0, -120), (1.05, 1.05, 1.1)), K(2.6, P(0, 0, .72), (0, 0, -205), (.98, .98, 1)), K(T, P(0, 0, .95), (0, 0, -300), (1.05, 1.05, 1.1), .5), K(T + .4, P(0, 0, .3), (0, 0, -325), (1.08, 1.08, .3), 1)])
    f.inst("Vento1", "Vento", "caster", [K(.1, s=(.5, .5, .3), a=.8), K(.45, r=(0, 0, -45), s=(1, 1, .9), a=.35), K(3.5, r=(0, 0, -480), s=1), K(T + .1, r=(0, 0, -530), s=(1, 1, .7), a=1)])
    f.inst("Vento2", "Vento", "caster", [K(.3, r=(0, 0, 90), s=(.5, .5, .3), a=.8), K(.7, r=(0, 0, 60), s=(.86, .86, .72), a=.5), K(3.4, r=(0, 0, -240)), K(T, r=(0, 0, -280), s=(.86, .86, .4), a=1)], low=False)
    for n, off in (("Cinza1", 0.0), ("Cinza2", .4)):
        ks, t, i = [K(.3 + off, P(0, 0, .3), (0, 0, 0), 1, 0)], .3 + off, 0
        while t + .8 < T + .15: i += 1; ks += [K(t + .78, P(0, 0, -.5), (0, 0, 60 * (i - 1) - 20)), K(t + .8, P(0, 0, .3), (0, 0, 60 * i))]; t += .8
        f.inst(n, "Cinza", "caster", ks, low=off == 0)
    f.inst("Detritos", "Detritos", "caster", [K(.25, s=(.5, .5, .2)), K(.8, r=(0, 0, -60), s=1), K(3.3, r=(0, 0, -400), s=(1, 1, 1.15)), K(T + .2, r=(0, 0, -470), s=(1.05, 1.05, .1))], low=False)
    f.inst("Sopro", "Sopro", "burst", [K(T, s=(1.6, 1.6, 1)), K(T + .22, r=(0, 0, -14), s=(2.85, 2.85, 1.8)), K(T + .5, r=(0, 0, -22), s=(3, 3, .3), a=1)])
    f.finish([(.12, "poeira junta"), (.35, "abre ate 3R"), (1.2, "tempestade"), (2.3, "segue o caster"), (3.4, "pico"), (T + .15, "ultimo sopro 3R"), (T + .4, "dissolve")],
        {"max_vivas": 40, "low": 10, "o_que": "poeira cinza semitransparente na parede (nada bege); Atmosphere/ColorCorrection so dentro da zona, opcional"},
        ["O caster e o Ash Twister inteiro do inicio ao fim; o centro fica livre.", "Codigo TEM burst de dano no fim (3R): mostrado como sopro, sem anel de choque."], h=2.9)

def q10():
    f = Fx(10, "Q10_Spiral_Devastation"); T = f.c["T"]; dp, md, lt = ("1FA79B", "0B8480", "07565C"), ("3CCBB8", "00A896", "0B7F7C"), ("8CEBDD", "3CCBB8", "1FA79B")
    rr, hh, S = [3.18, 2.95, 2.45, 1.85, 1.25, .7, .3], [.02, .3, .34, .28, .19, .1, .04], 24; V = []
    for j, (r, h) in enumerate(zip(rr, hh)): V += [polar(r, 15 * s - 16 * j, h * (1 + .16 * math.sin(s * math.pi / 3 + j))) for s in range(S)]
    V.append(Vector((0, 0, .02))); F, C = [], []
    for j in range(len(rr) - 1):
        for s in range(S):
            a, b, c, d = j * S + s, j * S + (s + 1) % S, (j + 1) * S + (s + 1) % S, (j + 1) * S + s; F += [(a, b, c), (a, c, d)]
            col = [md, dp, lt, md][(s // 2) % 4] if j < 3 else [dp, md, ("0B7F7C", "07565C", "063C48")][(s // 2) % 3] if j < 5 else ("07565C", "063C48", "052A36"); C += [col] * 2
    for s in range(S): F.append(((len(rr) - 1) * S + s, (len(rr) - 1) * S + (s + 1) % S, len(V) - 1)); C.append("031C28")
    f.surface("Agua", V, F, C)
    for k in range(5):
        f.ribbon("Espuma", [polar(3.05 - 2.6 * (i / 13) ** .85, 72 * k - 215 * i / 13, .36 - .27 * (i / 13) ** 1.6) for i in range(14)], .13 if k % 2 else .085, .08, FOAM, peak=.35)
    for k in range(4): f.spiral("Correntes", 2.7, .8, 90 * k + 30, -150, .37, .16, .07, .06, lt, n=9)
    for k in range(9): f.puff("Grumos", polar(2.88, 40 * k, .3), .13 + .04 * (k % 2), FOAM, 1, (1.2, 1.2, .7), .2)
    f.marker("Zona", 3.2, "D8FFF6", 32, .5, .05, 2, None)
    f.inst("Limite", "Zona", "zone1", fade_ring(T, .05, i=.2, o=.3))
    f.inst("Agua", "Agua", "zone1", [K(0, s=(.35, .35, .1)), K(.35, r=(0, 0, -30), s=(1, 1, .6)), K(1.2, r=(0, 0, -110), s=(1, 1, 1.1)), K(3.8, r=(0, 0, -480), s=(1, 1, 1.35)), K(4.5, r=(0, 0, -560), s=(1, 1, .6), a=0), K(T, r=(0, 0, -590), s=(.8, .8, .05), a=1)])
    f.inst("Espuma", "Espuma", "zone1", [K(.15, s=(.6, .6, .3), a=1), K(.5, r=(0, 0, -45), s=(1, 1, .7), a=0), K(1.2, r=(0, 0, -150), s=(1, 1, 1.15)), K(3.8, r=(0, 0, -720), s=(1, 1, 1.4)), K(4.5, r=(0, 0, -840), s=(.85, .85, .7)), K(T, r=(0, 0, -900), s=(.3, .3, .1), a=.6)])
    f.inst("Correntes", "Correntes", "zone1", [K(.4, s=(1, 1, .7), a=1), K(.8, r=(0, 0, -100), a=0), K(3.8, r=(0, 0, -980), s=(1, 1, 1.4)), K(4.7, r=(0, 0, -1180), s=(.5, .5, .4), a=1)], low=False)
    for n, t0 in (("Grumos1", .6), ("Grumos2", 1.5)):
        ks, t, i = [], t0, 0
        while t + 1.75 < 4.8: ks += [K(t, s=(1, 1, .4), r=(0, 0, 37 * i)), K(t + .9, s=(.8, .8, 1.2), r=(0, 0, 37 * i - 130)), K(t + 1.74, P(0, 0, -.02), s=(.14, .14, .4), r=(0, 0, 37 * i - 420)), ]; t += 1.8; i += 1
        f.inst(n, "Grumos", "zone1", ks, low=False)
    f.finish([(.15, "correntes surgem"), (.5, "organiza"), (1.6, "gira e suga"), (3.6, "pico 3,2R"), (4.5, "perde forca"), (4.85, "escoa (sem estouro)")],
        {"max_vivas": 16, "low": 0, "o_que": "gotas na borda; rastro curto so de orb realmente coletada"},
        ["O chao nao tem buraco: a borda sobe 0,45R e o centro fica rente ao solo, dando fundo sem furar o piso.", "Sem mira a zona (2R a frente, raio 3,2R) cobre o proprio caster."], h=2.9)

def coral(f, part, at, h, r, color, spread, depth, lean=0.0):
    R = f.rnd; base = Vector(at); f.part(part, base)
    def go(p, d, L, r, k):
        q = p + d * L; e = q + d * r * .8; ax = d.orthogonal().normalized(); bx = d.cross(ax)
        ring = lambda c, rad: [c + (ax * math.cos(i * 2 * math.pi / 5) + bx * math.sin(i * 2 * math.pi / 5)) * rad for i in range(5)]
        V = ring(p - d * r * .5, r) + ring(q, r * .74) + [e]
        f.solid(part, V, [(4, 3, 2, 1, 0)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)] + [(5 + i, 5 + (i + 1) % 5, 10) for i in range(5)], color)
        if k:
            a0 = R.uniform(0, 360)
            for j in range(2 if k < depth or depth < 3 else 3):
                side = polar(1, a0 + j * 360 / (2 if k < depth or depth < 3 else 3) + R.uniform(-25, 25)); go(q - d * r * .3, (d + side * spread + Vector((0, 0, .25))).normalized(), L * R.uniform(.62, .85), r * .7, k - 1)
    go(base, Vector((lean, 0, 1)).normalized(), h, r, depth)

def q11():
    f = Fx(11, "Q11_Coral_Crush", seed=5); T = f.c["T"]; rd, og, wi = ("FF9A80", "E75436", "A8342A"), ("FFC070", "F08C3A", "B85A22"), ("A8486A", "742848", "44142C"); tq = ("9AF0E4", "3CC8BC", "1C8C8C")
    R = f.rnd
    for k in range(8):  # rachaduras: borda escura larga + miolo coral
        pts = [polar(2.12 * (i / 6) * (1 - .1 * (k % 2)), 45 * k + R.uniform(-9, 9) * (i > 0), .02) for i in range(7)]
        f.ribbon("Rachaduras", pts, .13, 0, "44142C", flat=True, peak=.12); f.ribbon("Rachaduras", [p + Vector((0, 0, .015)) for p in pts[:-1]], .065, 0, "FF7A5A" if k % 2 else "9AF0E4", flat=True, peak=.15)
    coral(f, "CoralA", (0, 0, 0), .55, .17, rd, .85, 3); coral(f, "CoralB", (0, 0, 0), .42, .13, og, .75, 2); coral(f, "CoralC", (0, 0, 0), .4, .12, wi, 1.0, 2)
    for k in range(4): f.spiral("Agua", 2.1, 1.25, 90 * k, -125, .04, .16, .22, .16, tq, n=9, peak=.4); f.spiral("Agua", 2.14, 1.45, 90 * k + 34, -100, .1, .26, .075, .09, FOAM, n=8, peak=.4)
    f.soft = ["Splash"]
    f.foam("Splash", .98, (3, 2, 3, 2, 2, 3, 2, 2, 3), .1, [FOAM, tq])  # espuma: 9 pedacos de 2-3 bolhas
    for k in range(9): f.chunk("Splash", polar(.6 + .3 * (k % 4) / 3, 40 * k + 9, .25 + .4 * (k * 3 % 5) / 4), .035, FOAM if k % 2 else tq, 1.3)  # gotas
    for k in range(12): f.chunk("Lascas", polar(.72 + .16 * (k % 3) / 2, 30 * k + 7, .15 * (k % 3)), .075, [rd, ("C8C0B0", "948C80", "605A54"), og, wi][k % 4], 1.6)
    f.marker("Zona", 2.2, "FF4A2E", 20)
    f.inst("Limite", "Zona", "zone1", fade_ring(T))
    f.inst("Rachaduras", "Rachaduras", "zone1", [K(0, s=(.2, .2, 1)), K(.2, s=1), K(T + .3, a=0), K(T + .7, a=1)])
    f.inst("Agua", "Agua", "zone1", [K(.1, s=(.35, .35, .3), a=.4), K(.4, r=(0, 0, -50), s=(.9, .9, 1), a=0), K(1.2, r=(0, 0, -190), s=(1, 1, 1.4)), K(T, r=(0, 0, -240), s=(1, 1, .8)), K(T + .25, r=(0, 0, -260), s=(1.25, 1.25, .2), a=1)])
    # brotam em sequencia, do centro para fora, empurrando (inclinam para fora)
    spots = [("CoralA", 0, 0, 1.45, .22, True), ("CoralB", 1.2, 200, 1.6, .36, True), ("CoralC", 1.15, 75, 1.65, .42, True), ("CoralA", 1.25, 320, 1.0, .5, True), ("CoralB", 1.55, 130, 1.25, .62, False), ("CoralC", 1.55, 262, 1.25, .72, False), ("CoralB", 1.6, 20, 1.15, .82, False)]
    for i, (m, r, a, s, t0, low) in enumerate(spots):
        p = polar(r, a); q = polar(r, a, -.12); rot = (0, 0, a); big = (s, s, s); tilt = 9 if r else 0
        rot = (-tilt * math.sin(math.radians(a)) , tilt * math.cos(math.radians(a)), 53 * i)
        f.inst(f"Coral{i + 1}", m, "zone1", [K(t0, q, rot, (s * .4, s * .4, .05)), K(t0 + .16, p, None, (s * 1.05, s * 1.05, s * 1.2)), K(t0 + .26, None, None, big), K(1.25, None, None, big), K(T, None, None, (s * 1.08, s * 1.08, s * 1.12)), K(T + .18, None, None, (s, s, s * .9)), K(T + .55 + .03 * i, q, None, (s * .7, s * .7, .03))], low=low)
    f.inst("Splash", "Splash", "burst", [K(T, s=(1.2, 1.2, .6)), K(T + .14, s=(2.4, 2.4, 1.7)), K(T + .28, s=(3, 3, 1.3)), K(T + .5, s=(3, 3, .1), a=1)])
    f.inst("Lascas", "Lascas", "burst", [K(T, s=(1, 1, 1)), K(T + .2, P(0, 0, .9), (0, 0, 15), (2.3, 2.3, 1.5)), K(T + .36, P(0, 0, .75), None, (2.9, 2.9, 1.5)), K(T + .6, P(0, 0, 0), (0, 0, 30), (2.95, 2.95, .8))], low=False)
    f.finish([(.15, "fissura"), (.4, "brota"), (.75, "sobe"), (1.3, "recife cheio"), (T + .1, "choque"), (T + .26, "3R"), (T + .5, "afunda")],
        {"max_vivas": 16, "low": 5, "o_que": "bolhas na fissura e respingo no fim"},
        ["Area fixa: mirada ate 6R ou 3R a frente (o inset de trajetoria da prancha nao vale).", "Coral some afundando (escala Z), sem transparencia: mais barato no celular."], h=2.8, max_tris=4000)

def q12():
    f = Fx(12, "Q12_Crosswind_Collapse"); T = f.c["T"]; dk = ("2AACA4", "17807E", "0F5658"); wh = ("FFFFFF", "D6FAF6", "8EE0DA")
    for part, a, b in (("FunilA", ("7CEBE4", "3ED2CA", "20B2AA"), ("5CDCD4", "2CC4BC", "1CA49C")), ("FunilB", ("78E2EE", "3CCADA", "22AABC"), ("58D0DE", "2CB8C8", "1E9BAC"))):
        prof = [(.26, 0), (.32, .35), (.46, .8), (.68, 1.3), (.9, 1.8), (.97, 2.0)]
        f.loft(part, [[polar(r * (1 + .06 * (s % 2)), 36 * s - 40 * j, z) for s in range(10)] for j, (r, z) in enumerate(prof)] + [[polar(r, 36 * s - 40 * 5, z) for s in range(10)] for r, z in ((.78, 1.84), (.36, 1.1))] + [[Vector((0, 0, .7))]],
            lambda j, s: ("A6F5EC", "5CE0D6", "20B2AA") if j == 5 else ("0F6E6C", "0B5254", "083C40") if j == 6 else "052226" if j > 6 else [a, a, b][s % 3])  # escuro so dentro da boca
        for k in range(3):  # 3 faixas em pe, ~15% fora do cone, com vaos
            a0 = 120 * k; ang = lambda u: a0 - 200 * u; cone = lambda z: next(p[0] + (q[0] - p[0]) * (z - p[1]) / (q[1] - p[1]) for p, q in zip(prof, prof[1:]) if z <= q[1])
            f.ribbon(part, [polar(1.15 * cone(z) + .02, ang(i / 10), z) for i in range(11) for z in [.2 + .1 * k + 1.45 * i / 10]], .2, .07, wh if k != 1 else ("C8FFF8", "7CEBE0", "46CFC6"), up=lambda u: polar(1, ang(u)))
    f.part("Rastro", (0, 0, 0))  # atras do funil, no angulo 0 (posicao +x, anda para -y)
    for r, L, w, c in ((4.0, 40, .16, wh), (3.5, 32, .1, ("5CF0E0", "14C8BC", "0B8F8A")), (4.5, 30, .1, ("5CF0E0", "14C8BC", "0B8F8A"))):
        f.ribbon("Rastro", [polar(r, L * i / 9, .05) - Vector((4, 0, 0)) for i in range(10)], w, .12, c, peak=.2)
    f.petals("Cruzado", 10, [wh, ("7CEBE0", "32C8C0", "158F8C")], .2, .97, .5, .075, .06, curl=-65, seg=6)
    f.loop("Cruzado", 1, .04, .1, ("7CEBE0", "32C8C0", "158F8C"), 30)
    f.marker("Zona", 1.4, "00D9B8", 16, .66, .17); w = math.degrees(f.c["Spin"])
    for k, n in enumerate("AB"):
        a = f"zone{k + 1}"; f.inst("Limite" + n, "Zona", a, fade_ring(T))
        f.inst("Funil" + n, "Funil" + n, a, [K(0, s=(.4, .4, .1), r=(0, 0, 180 * k)), K(.3, r=(0, 0, 180 * k - 110), s=(1, 1, 1.08)), K(.5, r=(0, 0, 180 * k - 185), s=1), K(3.0, r=(0, 0, 180 * k - 1100)), K(4.2, r=(0, 0, 180 * k - 1680), s=(.88, .88, 1.12)), K(T, r=(0, 0, 180 * k - 1850), s=(1.0, 1.0, .8)), K(T + .12, s=(1.1, 1.1, .1), a=.8)])
        th = lambda t: 180 - 180 * k - w * t  # angulo da zona nos eixos daqui
        f.inst("Rastro" + n, "Rastro", a, [K(.25, r=(0, 0, th(.25)), s=1, a=1), K(.5, r=(0, 0, th(.5)), a=.2), K(3.0, r=(0, 0, th(3.0))), K(4.3, r=(0, 0, th(4.3)), a=1)], low=False, decor=True)
    f.inst("Cruzado", "Cruzado", "burst", [K(T, s=(.4, .4, 1)), K(T + .14, r=(0, 0, -25), s=(2.5, 2.5, 2.2)), K(T + .27, r=(0, 0, -40), s=(3.45, 3.45, 1.5)), K(T + .5, r=(0, 0, -52), s=(3.5, 3.5, .15), a=1)])
    f.finish([(.15, "dois lados, 4R"), (.7, "orbita"), (1.9, "gira junto"), (3.3, "comeca a fechar"), (4.1, "pinca"), (T + .05, "encontro"), (T + .24, "3,5R"), (T + .42, "some")],
        {"max_vivas": 14, "low": 0, "o_que": "poeira clara no pe de cada funil"},
        ["Cada funil segue a sua zona; o vao entre eles e vazio de proposito.", "Angulos no MUNDO (Skills.zones nao usa dir em Orbit)."], h=2.9)

def q13():
    f = Fx(13, "Q13_Fang_Storm"); T = f.c["T"]; ob, vi = ("7A62AE", "3E2C64", "20163A"), ("F0D4FF", "C070FF", "8A34D0"); w = math.degrees(f.c["Spin"])
    f.part("Presa", (0, 0, 0))  # angulo 0: posicao +x, voa para -y; base atras, ponta na frente curvada para fora
    rings = []
    for y, x, z, r in [(.6, -.1, 0, .16), (.42, -.1, .02, .33), (.12, -.05, .06, .31), (-.2, .03, .1, .23), (-.5, .15, .08, .12)]:
        rings.append([Vector((x + r * math.cos(a) * .72, y + r * .12 * math.sin(3 * a), z + r * 1.35 * math.sin(a))) for a in [math.radians(d) for d in (90, 10, -60, -120, 170)]])
    f.loft("Presa", rings + [[Vector((.3, -.74, .0))]], lambda j, s: vi if s in (0,) or (j == 0 and s == 2) else ob)
    f.ribbon("Presa", [Vector((-.02 - .16 * (i / 5) ** 2, .35 + .47 * i / 5, .3 - .12 * i / 5)) for i in range(6)], .08, .05, vi, peak=.3)
    for d in (10, 170): f.ribbon("Presa", [Vector((x + r * math.cos(math.radians(d)) * .78, y, z + r * 1.4 * math.sin(math.radians(d)))) for y, x, z, r in [(.62, -.1, 0, .2), (.42, -.1, .02, .33), (.12, -.05, .06, .31), (-.2, .03, .1, .23), (-.5, .15, .08, .12), (-.76, .3, 0, .0)]], .07, .06, vi, up=(0, 0, 1), peak=.4)  # arestas claras
    f.spike("Presa", (-.05, .3, -.25), (-.12, .72, -.38), .09, ob, 3)
    for k in range(18): f.chunk("Lascas", polar(1.55 + 1.35 * (k % 5) / 4, 20 * k + 5 * (k % 3), .35 + 2.1 * ((k * 7) % 18) / 18), .07 + .02 * (k % 3), vi if k % 4 == 0 else ob, 1.7)
    for k, (r, z, c) in enumerate([(1.75, .5, ob), (2.75, 1.0, vi), (2.1, 1.55, ob), (2.6, 2.1, vi)]): [f.spiral("Vento", r, r + .08, 97 * k + 180 * m, -42, z, z + .1, .045, .04, c, n=4) for m in (0, 1)]
    f.marker("Zona", .9, "DB45FF", 12, .66, .11)
    zs = [.75, 1.35, .95, 1.55, 1.1]
    for k in range(5):
        th = lambda t: 180 - 72 * k - w * t; a = f"zone{k + 1}"; z = zs[k]; ks = [K(0, P(0, 0, .15), (0, 0, th(0)), (.3, .3, .3)), K(.22, P(0, 0, z * .8), (8, 0, th(.22)), 1.05)]
        ks += [K(t, P(0, 0, z + .1 * math.sin(2 * t + k)), (9 * math.sin(1.7 * t + k), 10 * math.sin(1.3 * t + 2 * k), th(t)), 1) for t in (.5, 1.2, 1.9, 2.6, 3.3, 4.0, 4.5)]
        ks += [K(4.8, P(0, 0, z), (0, 0, th(4.8)), .75), K(T, P(0, 0, z * .9), (0, 0, th(T)), .12)]
        f.inst(f"Presa{k + 1}", "Presa", a, ks); f.inst(f"Limite{k + 1}", "Zona", a, fade_ring(T, o=.2))
    for n, d, a0, low in (("Lascas1", 215, 0, True), ("Lascas2", 150, 100, False)):
        f.inst(n, "Lascas", "caster", [K(.05, r=(0, 0, a0), s=(.5, .5, .15)), K(.6, r=(0, 0, a0 - d * .55), s=(1, 1, 1) if low else (.9, .9, .85)), K(4.4, r=(0, 0, a0 - d * 4.4)), K(T, r=(0, 0, a0 - d * T), s=(.3, .3, .7)), K(T + .15, r=(0, 0, a0 - d * T - 20), s=(.3, .3, .1), a=.8)], low=low, decor=True)
    f.inst("Vento", "Vento", "caster", [K(.2, s=(.6, .6, .3), a=.9), K(.7, r=(0, 0, -100), s=1, a=.65), K(4.4, r=(0, 0, -860)), K(T, r=(0, 0, -980), s=(.4, .4, .8), a=1)], low=False, decor=True)
    f.finish([(.12, "presas sobem"), (.5, "orbita"), (1.6, "acelera"), (2.9, "tempestade"), (4.4, "pico"), (4.8, "voltam"), (4.97, "recolhe (sem estouro)")],
        {"max_vivas": 18, "low": 0, "o_que": "nevoa roxa curta atras de cada presa"},
        ["5 presas = 5 zonas (0,9R a 2,2R). Lascas e Vento sao so decoracao: nao marcam dano.", "Sem rajada frontal e sem explosao final.", "Angulos no MUNDO."], h=2.9)

def q14():
    f = Fx(14, "Q14_Volcanic_Cataclysm", seed=14); T = f.c["T"]; ba, la, em = ("6A5856", "3E3232", "241C1E"), ("FFE07A", "FF9E28", "F04E1C"), ("FF9E28", "F04E1C", "B8321A"); R = f.rnd
    cut = [(0, 1.45), (1.35, 2.75), (2.65, 3.92)]
    def crack(pts, w0, w1):
        """borda de basalto + miolo de lava, dividida pelos 3 aneis"""
        n = len(pts)
        for g, (a, b) in enumerate(cut):
            seg = [i for i, p in enumerate(pts) if a - .3 <= p.length <= b]
            if len(seg) < 2: continue
            for i, j in zip(seg, seg[1:]):
                p, q = pts[i], pts[j]; s = (q - p).cross(Vector((0, 0, 1))).normalized(); wi, wj = [w0 + (w1 - w0) * x / (n - 1) for x in (i, j)]
                for m, k, z in (("Crosta", 2.1, .02), ("Lava", 1.0, .05)):
                    f.surface(f"{m}{g + 1}", [x + s * o * k + Vector((0, 0, z)) for x, o in ((p, wi), (q, wj), (q, -wj), (p, -wi))], [(0, 1, 2, 3)], "33292A" if m == "Crosta" else ("FFC848" if (i + g) % 2 else "FF8A26") if g < 2 else ("FF8A26" if i % 2 else "F04E1C"))
    vents, mains = [], []
    for k in range(7):
        a = 360 * k / 7 + R.uniform(-8, 8); L = 3.9 - .35 * (k % 2); pts = [Vector((0, 0, 0))]
        for i in range(1, 9): a += R.uniform(-13, 13); pts.append(polar(L * i / 8, a))
        crack(pts, .17, .05); vents.append(pts[4 + k % 3]); mains.append(pts)
        for i, sg in ((3, 1), (5, -1)):
            b = math.degrees(math.atan2(pts[i].y, pts[i].x)) + sg * 38; e = [pts[i]] + [pts[i] + polar(.42 * j, b + R.uniform(-14, 14)) for j in (1, 2, 3)]
            crack([p if p.length < 3.9 else p * (3.9 / p.length) for p in e], .1, .03)
    for k, pts in enumerate(mains):  # placas de basalto irregulares, encostadas nas fissuras
        for i, sg in ((2, 1), (4, -1), (6, 1)):
            z = R.uniform(.42, .56) if i < 7 else .34; d = (pts[i] - pts[i - 1]).normalized(); c = pts[i] + d.cross(Vector((0, 0, 1))) * sg * (z * .72 + .16); n = R.choice((5, 6, 6)); tx, ty = R.uniform(-.14, .14), R.uniform(-.14, .14)
            if c.length > 3.45: c *= 3.45 / c.length
            rim = [c + polar(z * R.uniform(.6, 1.05), 360 * (q + R.uniform(-.25, .25)) / n) for q in range(n)]; top = [c + (p - c) * .8 + Vector((0, 0, .15 + (p - c).x * tx + (p - c).y * ty)) for p in rim]
            f.add(f"Crosta{1 if c.length < 1.4 else 2 if c.length < 2.7 else 3}", rim + top, [tuple(range(n, 2 * n))] + [(q, (q + 1) % n, n + (q + 1) % n, n + q) for q in range(n)], ba)
    for pts in mains:  # brilho em 3 aneis: a luz corre do centro para a borda
        for i in range(8):
            p, q = pts[i], pts[i + 1]; o = (q - p).cross(Vector((0, 0, 1))).normalized(); wi, wj = [.24 - .15 * x / 8 for x in (i, i + 1)]
            f.surface(f"Brilho{1 + (i > 2) + (i > 5)}", [p + o * wi, q + o * wj, q - o * wj, p - o * wi], [(0, 1, 2, 3)], "FFF3A0" if i < 6 else "FFD84A")
    f.glow = ["Brilho1", "Brilho2", "Brilho3", "Jato"]
    f.puff("Lava1", (0, 0, .02), .36, la, 1, (1, 1, .35))
    for k, h in enumerate((.72, .9, .6)): f.tongue("Jato", polar(.1, 120 * k), polar(.42, 120 * k + 30, h), .13, lambda j, s: ("FFB52E", "FF8A26", "F2601C", "E0401A")[j] if j < 4 else "E0401A", 4, .3)
    f.tongue("Jato", (0, 0, 0), polar(.2, 80, 1.15), .15, lambda j, s: ("FFF3A0", "FFE75A", "FFD23A", "FFB02E")[j] if j < 4 else "FFD23A", 4, .3)  # miolo amarelo
    f.petals("Erupcao", 19, [la, em, la], .12, .97, .72, .05, .055, curl=-10, seg=6, jit=.2, peak=.22); f.loop("Erupcao", 1, .035, .09, em, 32)
    for k in range(7): f.spike("Coluna", polar(.35, 51 * k, 0), polar(.95 - .25 * (k % 2), 51 * k + 12, 2.0 + .8 * (k % 3) / 2), .24, la if k % 2 else em)
    for k in range(11): f.chunk("Bombas", polar(.72 + .2 * (k % 3) / 2, 33 * k, .12 * (k % 3)), .05, ba if k % 3 else em, 1.0)
    f.marker("Zona", 4.0, "FF7A00", 30, .64, .17)
    f.inst("Limite", "Zona", "caster", fade_ring(T))
    for g, (t0, t1) in enumerate([(0, .3), (.25, .7), (.55, 1.1)]):  # abre do centro para fora; lava apaga antes da crosta
        s0 = .15 if g == 0 else .82
        f.inst(f"Crosta{g + 1}", f"Crosta{g + 1}", "caster", [K(t0, s=(s0, s0, .1)), K(t1, s=(1, 1, 1.1)), K(2.4, s=1), K(T, s=(1, 1, 1.5)), K(T + .3, s=1, a=0), K(T + 1.0, s=(1, 1, .1), a=1)], low=True)
        f.inst(f"Lava{g + 1}", f"Lava{g + 1}", "caster", [K(t0 + .05, s=(s0, s0, 1), a=.5), K(t1 + .05, s=1, a=0), K(2.4), K(T, s=(1, 1, 1.6)), K(T + .25, s=1, a=0), K(T + .75, a=1)])
    for g in range(3):  # ondas de luz do centro para a borda; um anel aceso por vez
        ks = [K(w + .16 * g + d, P(0, 0, .07), s=(1, 1, 1), a=a) for w in (1.45, 2.2, 2.68) for d, a in ((0, 1), (.05, 0), (.11, .1), (.155, 1))]; f.inst(f"Brilho{g + 1}", f"Brilho{g + 1}", "caster", ks)
    for k, p in enumerate([vents[i] for i in (5, 6, 2)]):  # pequenas erupcoes em pontos fixos das fissuras; altura pulsa 2x por ciclo
        t, ks = .75 + .17 * k, []
        while t + .5 < T: g = 2 if t > 1.35 else 1; w = 1.15 * g ** .4; ks += [K(t + d, p, (0, 0, 80 * k + 60 * d), (w * x, w * x, h * g)) for d, x, h in ((0, .6, .05), (.12, 1, 1.0), (.22, .95, .55), (.33, 1, .95), (.46, .5, .05))]; t += .85 if g == 1 else .56
        f.inst(f"Jato{k + 1}", "Jato", "caster", ks, low=k < 1)
    f.inst("Coluna", "Coluna", "burst", [K(T, s=(.5, .5, .2)), K(T + .12, s=(1.1, 1.1, 1.15)), K(T + .26, r=(0, 0, -12), s=(1.35, 1.35, .9)), K(T + .45, r=(0, 0, -18), s=(1.4, 1.4, .05))])
    f.inst("Erupcao", "Erupcao", "burst", [K(T, s=(.3, .3, 1)), K(T + .16, r=(0, 0, -6), s=(3.4, 3.4, 2.6)), K(T + .32, r=(0, 0, -10), s=(4.9, 4.9, 1.9)), K(T + .6, r=(0, 0, -14), s=(5, 5, .15), a=.9)])
    f.inst("Bombas", "Bombas", "burst", [K(T, s=(1, 1, 1)), K(T + .25, P(0, 0, 1.6), (0, 0, 10), (3.2, 3.2, 2.5)), K(T + .45, P(0, 0, 1.3), None, (4.5, 4.5, 2.5)), K(T + .75, P(0, 0, 0), (0, 0, 20), (5.2, 5.2, 1.5))], low=False)
    f.finish([(.2, "racha"), (.7, "espalha"), (1.75, "fissuras 4R"), (2.42, "pulso no meio"), (2.58, "pulso na borda"), (T + .1, "erupcao"), (T + .3, "5R"), (T + .65, "esfria")],
        {"max_vivas": 24, "low": 8, "o_que": "brasas subindo dos pontos dos jatos; vapor fino, sem cortina"},
        ["Sem segundo tornado de magma e sem montanhas (TrailHidden).", "Rastro oculto de verdade no codigo: 4 s, 1x, raio 2,8R. Nao ha desenho dele aqui; a crosta some em 1 s.", "Sem mira as fissuras deslizam junto com o caster: e a regra da zona Self."], h=2.9, max_tris=4000)

if __name__ == "__main__":
    want = [a for a in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])] or [f"Q{i:02d}" for i in range(1, 15)]
    for q in want: da.reset(); globals()[q.lower()]()
