# As 17 animações pedidas (docs/PLANO-ANIMACOES-OBJETOS.md).
# Uso: SAIDA=<pasta> blender -b --factory-startup -P cenas.py -- <Objeto> [tempos de prévia em s]
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
MODELS = os.path.join(ART, "review-r2", "roblox-models"); A = sys.argv[sys.argv.index("--") + 1:]; NAME = A[0]; PREVIEW = [float(v) for v in A[1:]]
sin, cos, pi = math.sin, math.cos, math.pi
def fly(o, keys):
    for t, p, r, s in keys: key(o, t, p, r, s)
def orbit(o, t1, s=.55, a0=-250, a1=-50, z=9, R=11, t0=0):  # volta em torno do tornado antes de atacar
    n = max(2, round((t1 - t0) * 10))
    for i in range(n + 1): u = i / n; a = math.radians(a0 + (a1 - a0) * u); key(o, t0 + (t1 - t0) * u, T0 + V((cos(a) * R, sin(a) * R, z + sin(u * 5) * .6)), (sin(u * 6) * 8, 6, (a1 - a0) * u - (a1 - a0)), s)
def hit(b, t, size, z=None, power=15, wind=(5, 0, 0), bits=7, shake=1, tint=None, tremble=.25):  # prédio treme, explode e desmancha
    b.tremble(max(0, t - tremble), t); p = V((b.p.x, b.p.y - 1, z if z is not None else 0)); boom(p, size, t, bits, shake, tint, flat=p.z < 2); b.crumble(t + .04, p + V((0, 0, 1)), power, .8, wind)

def Excavator():
    B = city(); tornado()
    G = {"giro": (("Slew", "counterweight", "Vent", "vent", "Cab "), (3.8, 7.1, 6.9), ""), "lanca": (("main boom", "Boom cylinder", "Pivot cap"), (4.1, 7.4, 7.3), "giro"), "braco": (("Outer dipper", "Stick", "piston"), (5.2, 7.4, 9.5), "lanca"), "pa": (("bucket", "Bucket"), (6.8, 7.4, 8.3), "braco")}
    o, P = orbital("Excavator", 14, 0, G); h = o["half"] - .3; orbit(o, .6, .5)
    fly(o, [(.95, (-13, -4, 19), (0, -22, -8), .85), (1.25, (-7, -2, h + .2), (0, 6, 0), 1), (1.33, (-6.6, -2, h - .5), (0, 0, 0), (1.12, 1.12, .82)), (1.45, (-6.4, -2, h), (0, 0, 0), 1), (1.95, (-5.6, -2, h), (0, -5, 0), 1), (2.12, (-3.8, -2, h), (0, 5, 0), 1), (2.4, (-2.5, -2, h), (0, 0, 0), 1), (2.95, (7.5, -3, h), (0, 0, 0), 1), (4.2, (12.5, -3, h), (0, 0, 0), 1), (5.4, (12.5, -3, h), (0, 0, 0), 1)])
    for n, seq in {"lanca": [(0, 0), (1.2, -14), (1.36, 8), (1.6, -22), (1.95, -34), (2.1, 30), (2.35, 24), (2.8, 6), (3.6, 6), (3.95, -28), (4.12, 34), (4.4, 26), (4.62, -30), (5.4, -34)], "braco": [(0, 0), (1.6, -30), (1.95, -42), (2.1, 6), (2.8, -34), (3.6, -34), (3.95, -30), (4.12, 4), (4.4, 26), (4.62, -26), (5.4, -20)], "pa": [(0, 0), (1.95, -30), (2.1, 20), (2.8, -10), (3.95, -28), (4.12, 10), (4.4, 60), (4.62, -40), (5.4, -20)]}.items():
        for t, a in seq: key(P[n], t, r=(0, a, 0))
    for t, a in [(0, 0), (2.55, 0), (2.85, 55), (3.05, -20), (3.55, -378), (3.8, -360), (5.4, -360)]: key(P["giro"], t, r=(0, 0, a))
    g = (-6.6, -2, .15); ring(g, 13, 1.3, .55); dust(g, 9, 1.3, 16, 2.2); debris(g, 14, 1.3, 7, ("a39a92", "7d756e")); shakes.append((1.3, 1.3, .4))
    smoke(o, 1.5, 4.0, 14, .7, "5b5f70", .8, (-4, 1.5, 4.5))
    hit(B[0], 2.1, 5.5, power=17); hit(B[1], 3.12, 5, power=20, wind=(9, 0, 0)); hit(B[2], 3.42, 6.5, power=16)
    for i in range(5): a = 2.95 + i * .13; ring((8.5 + i, -3, 3.5), 11, a, .28, "ffe9a8", .5)
    d = (19.5, -3, .3); dust(d, 6, 4.12, 14, 1.8, "b98a5a"); star(d, 5, 4.12); shakes.append((4.12, 1.2, .35))
    for i in range(12): spit(d, (rnd.uniform(-5, 5), rnd.uniform(-7, 2), rnd.uniform(16, 25)), 4.56 + i * .035, 1.25, 1.9, 2, 2.2)
    sparks((19.5, -3, 3), 8, 4.58, 14); return 5.4

def cash(o, slot, ts, n, size=1.35):  # Scrap jorra da máquina, faz um arco e é sugado pelo tornado
    for t in ts:
        for i in range(n):
            tt = t + i * .035; m = at(o, tt); a = m @ V(slot); out = (m.to_3x3() @ V((1, 0, .75))).normalized(); q = a + out * rnd.uniform(5, 8) + V([rnd.uniform(-1.8, 1.8) for _ in range(3)]); w = [rnd.uniform(-500, 500) for _ in range(3)]; a1 = math.atan2(q.y - T0.y, q.x - T0.x); R1 = (q - T0).to_2d().length; z1 = q.z
            def path(u, _, a=a, q=q, w=w, a1=a1, R1=R1, z1=z1):
                if u < .42: k = u / .42; p = a.lerp(q, 1 - (1 - k) ** 2.2) + V((0, 0, sin(k * pi) * 1.0)); s = size * min(1, .35 + k * 2.4)
                else: k = min(1, (u - .42) / .58); R = R1 * (1 - k) ** .8 + 1.2; an = a1 + k * k * 7; p = T0 + V((cos(an) * R, sin(an) * R, z1 + (15 - z1) * k)); s = size * (1 - k * .55) * (1 if k < .93 else .3)
                return p, (w[0] * u, w[1] * u, w[2] * u), s
            c = obj("Scrap", SCRAP[(i + int(t * 10)) % 5]); bake(c, tt, tt + 1.25, path)
        p = at(o, t) @ V(slot); star(p, 3.2, t, .13); sparks(p, 5, t, 9, size=.12)
def ATM():
    city((-14, -40, 21), (-15.5, 0, 8), False, 36); tornado(); o, P = orbital("ATM", 6.5)
    n = 48
    for i in range(n + 1): u = i / n; a = -100 + 62 * sin(u * pi * 2 - pi / 2) * .5 + 10; ar = math.radians(a); key(o, u * 4.6, T0 + V((cos(ar) * 13.5 + 3, sin(ar) * 13.5, 9 + sin(u * 12) * .5)), (0, 6 * sin(u * 9), -62 + 26 * sin(u * 6)), None)
    key(o, 0, s=1); ts = (.6, 1.75, 2.9)
    for t in ts:
        for dt, s in ((-.22, (1, 1, 1)), (-.08, (1.13, 1.13, .84)), (.03, (.9, .9, 1.2)), (.14, (1.07, 1.07, .93)), (.3, (1, 1, 1))): key(o, t + dt, s=s)
    cash(o, (2.4, 0, -.9), ts, 9); return 4.6
def BankVault():
    city((-13, -42, 22), (-15, 0, 7.6), False, 36); tornado()
    o, P = orbital("BankVault", 7.5, 0, {"porta": (("door", "handwheel", "spoke", "boss", "Valve", "Keypad", "Key row", "hinge"), (.3, .8, 8.1), ""), "volante": (("handwheel", "spoke", "boss"), (.6, 2.1, 8.1), "porta")}); n = 48
    for i in range(n + 1): u = i / n; a = math.radians(-92 + 26 * sin(u * 6 - 1.5)); key(o, u * 4.8, T0 + V((cos(a) * 14 + 5, sin(a) * 14, 9.2 + sin(u * 11) * .5)), (0, 5 * sin(u * 8), -58 + 16 * sin(u * 6)), None)
    inside = obj("Dentro", mesh("Dentro", lambda bm: bmesh.ops.create_cube(bm, size=1), paint("ffb52e", .5, 1.2)), o); inside.location = V(P["porta"]["pivot"]) + V((-.32, 2.05, 0)); inside.scale = (.1, 3.9, 4.1)
    for t, a in [(0, 0), (.5, 0), (.95, 360), (4.0, 360), (4.5, 0)]: key(P["volante"], t, r=(a, 0, 0))
    for t, a in [(0, 0), (.95, 0), (1.15, -128), (1.27, -112), (1.4, -118), (3.6, -118), (3.9, 0), (3.98, -5), (4.05, 0), (4.8, 0)]: key(P["porta"], t, r=(0, 0, a))
    key(o, 0, s=1); ts = (1.12, 1.75, 2.4, 3.05)
    for t in ts + (3.9,):
        for dt, s in ((-.14, (1, 1, 1)), (-.05, (1.1, 1.1, .88)), (.04, (.92, .92, 1.14)), (.2, (1, 1, 1))): key(o, t + dt, s=s)
    cash(o, (3.3, 0, 0), ts, 11, 1.45); return 4.8

def container(c): return mesh("Container", lambda bm: (bmesh.ops.create_cube(bm, size=1), [setattr(v, "co", V((v.co.x * 5.4, v.co.y * 2.5, v.co.z * 2.7))) for v in bm.verts], bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.14, segments=1, affect="EDGES")), paint(c, .6))
def Crane():
    B = city((-2, -74, 38), (4, 0, 13)); tornado(); o, P = gltf(BL + "/Crane.glb", 24, -90); bpy.context.view_layer.update(); pts = [c.matrix_world @ v.co for c in o.children for v in c.data.vertices]; mx = max(p.x for p in pts); hook = [p for p in pts if p.x > mx * .7]; tip = V((sum(p.x for p in hook) / len(hook), 0, min(p.z for p in hook)))
    orbit(o, .5, .3); stops = [(1.45, 2.05), (2.55, 3.05), (3.6, 4.15)]
    for (b, (ta, td), col) in zip(B, stops, ("e2543a", "f0b23a", "3f7be0")):
        x = b.p.x - tip.x; z = b.h + 5 - tip.z; first = b is B[0]
        if first: key(o, 1.0, (x - 6, 5, z + 4), (0, -10, 0), .8)
        key(o, ta, (x, 5, z), (0, 5 if not first else 0, 0), 1); key(o, ta + .22, (x, 5, z), (0, -3, 0), 1); key(o, td, (x, 5, z), (0, 0, 0), 1); key(o, td + .1, (x, 5, z + .9), (0, -2.5, 0), 1)
        c = obj("Carga", container(col)); g0 = max(.6, ta - .75); drop = td + .48; top = V((b.p.x, 5, tip.z + z - 2)); land = V((b.p.x, b.p.y - 1, b.h * .75)); M = at(o, td)
        steps = round((td - g0) * FPS)
        for i in range(steps + 1): t = g0 + (td - g0) * i / steps; m = at(o, t); key(c, t, m @ tip - V((0, 0, 2 * m.to_scale().x)), (0, sin(t * 6) * 9 * (1 - i / steps * .7), 0), m.to_scale().x * 1.25 * smooth(i / 6))
        a = c.location.copy()
        for i in range(1, 16): u = i / 15; key(c, td + .48 * u, a.lerp(land, u) * 1 + V((0, 0, (a.z - land.z) * (u - u * u))), (u * 35, u * 50, 0), 1.25)
        linear(c); span(c, g0, drop); b.tremble(drop, drop + .12); p = (b.p.x, b.p.y - 2, 0); boom(p, 8.5, drop, 10, 1.6); boom((b.p.x - 4, -3, 2), 5, drop + .12, 0, .5, flat=False); boom((b.p.x + 4, -3, 3), 5.5, drop + .2, 0, .5, flat=False); b.crumble(drop + .05, V(p) + V((0, 0, b.h * .4)), 18, .8); ring(p, 26, drop + .05, .7, "ffd98a", .6)
    fly(o, [(4.7, (18, 8, 22), (0, -8, 0), .9), (5.3, (4, 14, 34), (0, -16, 30), .4)]); return 5.3
def CargoShip():
    B = city((-2, -66, 36), (5, 0, 9)); tornado(); o, P = ship(27, 90); orbit(o, .7, .3); k = [(1.25, (-9, 5, 22), (-8, -8, 0), .8)]
    for i in range(9): t = 1.6 + i * .32; k.append((t, (-7 + i * 3.1, 5, 21 + sin(i * 1.7) * .8), (9 * (-1) ** i, 4 * cos(i * 1.4), 0), 1))
    k += [(4.7, (32, 9, 25), (-18, -14, 14), .9), (5.3, (48, 16, 36), (-26, -20, 28), .6)]; fly(o, k); smoke(o, .9, 4.6, 26, 1.7, "ffffff", .7, (-12, 0, -2)); smoke(o, .9, 4.6, 14, 1.0, "8b90a3", 1, (-10.5, 0, 6))
    cols = ("e2543a", "f0b23a", "3f7be0", "9b5ae0", "37b56a"); shots = [(1.6, 0, -1.5, .1), (1.85, 0, 1.5, .55), (2.15, 1, -2, .1), (2.4, 0, 6.5, 0), (2.65, 1, 1.5, .5), (2.95, 2, -2, .15), (3.2, 1, 6, 0), (3.45, 2, 1.5, .5), (3.8, 2, 0, .8)]; done = set()
    for i, (t, bi, dx, hz) in enumerate(shots):
        b = B[bi]; c = obj("Container", container(cols[i % 5])); a = at(o, t) @ V((rnd.uniform(-4, 6), 0, 2.5)); e = V((b.p.x + dx, -1.5, b.h * hz * .8 + .6)); T = .8; w = (rnd.uniform(200, 420), rnd.uniform(200, 420), 90)
        bake(c, t, t + T, lambda u, _, a=a, e=e, w=w: (a.lerp(e, u) + V((0, -3 * sin(pi * u), 9 * 4 * u * (1 - u) * .5)), (w[0] * u, w[1] * u, w[2] * u), .5 + .75 * smooth(u * 3))); smoke(c, t + .08, t + T, 8, .75, "ffffff", .5); star(a, 4, t, .1); last = i == 8
        boom(e, 9 if last else 5.5, t + T, 11 if last else 6, 2 if last else 1, flat=e.z < 3); n = [s[1] for s in shots].index(bi)
        if i == max(j for j, s in enumerate(shots) if s[1] == bi and s[3] > 0): b.tremble(shots[n][0] + T, t + T, .22); b.crumble(t + T + .04, e, 16)
    ring((30, 0, .3), 30, 4.62, .8, "ffd98a", .7); return 5.5

def splash(p, R, t, n=26):  # coluna d'água: jato central, coroa e gotas
    for i in range(n):
        a = i * 2.4; core = i < 9; v = V((cos(a), sin(a) * .8, 0)) * R * (.35 if core else 1.25) * rnd.uniform(.6, 1.1) + V((0, 0, R * (rnd.uniform(2.4, 4.2) if core else rnd.uniform(1.3, 2.4)))); q = V(p); s = R * (.42 if core else .27) * rnd.uniform(.7, 1.2); c = rnd.choice(("39c8ff", "8fe6ff", "ffffff", "1fa3f0")); o = obj("Agua", puff_mesh(c)); d = [math.degrees(x) for x in v.to_track_quat("X", "Z").to_euler()]
        bake(o, t + rnd.uniform(0, .05), t + 1.05, lambda u, _: (q + v * u * .95 + V((0, 0, -R * 3.3 * u * u)), (d[0], d[1] + u * 60, d[2]), V((1.5, .85, .85)) * max(TINY, s * min(1, .3 + u * 5) * (1 - u ** 2.5))))
    ring(p, R * 3.2, t, .7, "8fe6ff", .95); ring(p, R * 2.2, t + .1, .6, "ffffff", .9); sparks(p, R * 3, t, 16, "bff2ff", .2, .5, 1.2)
def Submarine():
    B = city(); tornado(); o, P = orbital("Submarine", 13, 0, {"helice": (("Propeller",), (-9.35, -5, .8), "")}); orbit(o, .7, .5); fly(o, [(1.15, (-13, -4, 11), (0, -12, 0), .9), (1.5, (-10, -4, 9.5), (0, 3, 0), 1), (1.85, (-10.6, -4, 9.8), (0, -2, 0), 1), (1.97, (-12.4, -4, 10.2), (0, -9, 0), 1), (2.3, (-11, -4, 9.6), (0, 2, 0), 1), (4.4, (-14, -5, 11), (0, 0, 0), .8)]); [key(P["helice"], t, r=(t * 900, 0, 0)) for t in (0, 4.4)]; linear(P["helice"])
    smoke(o, .8, 1.9, 14, .55, "bff2ff", .8, (-7, 0, 0))
    torp = obj("Torpedo"); body = obj("c", mesh("c", tube(14, .75, .75), paint("f04a35", .4)), torp); body.scale.x = 3.4; n = obj("n", mesh("n", tube(14, .75, .2), paint("fff3d6", .4)), torp); n.location.x = 3.4; n.scale.x = 1.1; nn = obj("n2", mesh("n2", lambda bm: bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.75), paint("2b3354")), torp); nn.scale.x = .5
    for i in range(4): f = slab("aleta", 0, 0, 0, 1.1, .12, 2.3, "ffc93a"); f.parent = torp; f.location = (.2, 0, 0); f.rotation_euler = (i * pi / 4 * 2 + pi / 4, 0, 0)
    t0, hits = 1.9, [(2.5, B[0], 6), (2.92, B[1], 7), (3.36, B[2], 10)]
    for i in range(45): t = t0 + i / 30; x = -4 + (t - t0) ** 1.25 * 20.5; key(torp, t, (x, -1.5, 9 - 5 * smooth((t - t0) * 1.6) + sin(t * 14) * .3), (t * 500, 4, 0), min(1, .3 + i * .2))
    linear(torp); span(torp, t0, 3.36); star((-4, -4, 9.3), 6, t0, .14, "bff2ff"); ring((-4, -4, 9), 7, t0, .4, "bff2ff"); smoke(torp, t0 + .05, 3.36, 40, .8, "c9f4ff", .55); smoke(torp, t0 + .05, 3.36, 20, .5, "39c8ff", .5)
    for t, b, s in hits: hit(b, t, s * .85, z=2 if s < 10 else 0, power=17, shake=1 if s < 10 else 2); splash((b.p.x, -2.5, .4), s * .85, t + .03, 26 if s < 10 else 40)
    return 4.6
def Train():
    B = city((-1, -66, 34), (4, 0, 9)); tornado(); o, P = gltf(MODELS + "/DE_Train_Art.glb", 22, -90); h = o["half"] + .4; orbit(o, .6, .35)
    for y in (-4.6, -1.6):
        r = slab("Trilho", 12, y, .3, 1, .35, .35, "ffd84a"); r.data.materials[0] = paint("ffcf3a", .4, 1.4); bake(r, .7, 3.9, lambda u, _, y=y: (V((-14 + 31 * smooth(u * 4.5), y, .3)), None, (max(.01, 62 * smooth(u * 4.5)), .35, .35)))
    for i in range(22): d = slab("Dormente", 0, 0, 0, 1, 1, 1, "8a5a34"); t = .75 + i * .028; bake(d, t, 3.9, lambda u, _, i=i: ((-14 + i * 2.9, -3.1, .16), None, (.9, 4.6 * smooth(u * 14), .25)))
    fly(o, [(1.0, (-17, -6, 15), (0, -14, 0), .8), (1.35, (-13, -3.1, h), (0, 5, 0), 1), (1.6, (-11.5, -3.1, h), (0, -3, 0), 1), (1.85, (-10, -3.1, h), (0, 0, 0), 1), (2.35, (-4, -3.1, h), (0, 2, 0), 1), (2.9, (9, -3.1, h), (0, 0, 0), 1), (3.45, (22, -3.1, h + .4), (0, -4, 0), 1)]); span(o, 0, 3.47); shakes.append((1.35, .9, .3)); dust((-13, -3, .2), 8, 1.35, 12, 1.7)
    smoke(o, 1.5, 3.4, 30, 1.5, "f2f2f7", .9, (6, 0, 5)); [sparks((at(o, t) @ V((8 - i % 2 * 14, -1.5, -5))), 5, t, 5, "ffb52e", .14, .3) for i, t in enumerate([1.9 + k * .1 for k in range(15)])]
    for t, b in ((2.42, B[0]), (2.98, B[1])): hit(b, t, 7.5, power=19, wind=(12, 0, 0), bits=9, shake=1.4)
    b = B[2]; b.tremble(3.2, 3.45, .3); boom((27, -3, 0), 13, 3.45, 16, 3); boom((20, -4, 0), 8, 3.55, 6, 1); boom((33, -2, 4), 8.5, 3.62, 6, 1, flat=False); boom((26, -5, 9), 7.5, 3.74, 0, .8, flat=False); b.crumble(3.49, (24, -2, 4), 24, .8, (6, 0, 0)); ring((26, -2, .4), 42, 3.47, .9, "ffd98a", .8); ring((26, -2, .4), 30, 3.6, .8, "ffffff", .6); dust((26, -2, .3), 19, 3.5, 24, 3.6); debris((25, -3, 3), 26, 3.47, 12, ("e2342c", "f4f5fa", "39404f"), 2.4, dur=1.9); return 5.2

def cracks(p, R, t, n=9, color="2b2f3d", glow=None):
    for i in range(n):
        a = math.tau * (i + rnd.random() * .5) / n; q = V(p); L = 0
        for j in range(4):
            l = R / 4 * rnd.uniform(.8, 1.2); d = V((cos(a), sin(a), 0)); w = .85 * (1 - j / 4.6) * R / 16; m = slab("Racha", 0, 0, 0, 1, 1, 1, color); m.data.materials[0] = paint(glow or color, .9, 2.2 if glow else 0); s = q.copy(); tt = t + j * .045
            bake(m, tt, tt + 2.6, lambda u, _: (s + d * l / 2 * min(1, u * 26) + V((0, 0, .1)), (0, 0, math.degrees(a)), (max(.01, l * 1.08 * min(1, u * 26)), w * (1 if u < .8 else (1 - u) * 5), .06))); q = q + d * l; a += rnd.uniform(-.6, .6)
def Skyscraper():
    B = city((-1, -74, 38), (4, 0, 13), lens=33); tornado(); o, P = gltf(BL + "/Skyscraper.glb", 40); h = o["half"]; orbit(o, .5, .16); fly(o, [(.95, (-6, 0, 48), (0, -30, 60), .5), (1.2, (6, -4, 78), (0, 0, 90), .9)]); c = (10.5, -4, .15); t = 1.95
    sh = fade("Sombra", DISC, .9, t, lambda u, _: ((10.5, -4, .14), None, (2 + 5 * u, 2 + 5 * u, 1), (.02, .03, .10, .2 + .5 * u))); fade("Alvo", RING, .9, t, lambda u, _: ((10.5, -4, .16), (0, 0, u * 200), (16 - 9 * u, 16 - 9 * u, 1), (1, .12, .05, .9)))
    fly(o, [(1.45, (10.5, -4, 74), (0, 0, 90), 1), (t, (10.5, -4, h - 2.2), (0, 0, 90), (.94, .94, 1.08))]); [setattr(k, "interpolation", "QUAD") or setattr(k, "easing", "EASE_IN") for f in curves(o) if f.data_path == "location" for k in f.keyframe_points if abs(k.co[0] - fr(1.45)) < 1]
    fly(o, [(t + .07, (10.5, -4, h - 4.2), (0, 0, 90), (1.22, 1.22, .8)), (t + .2, (10.5, -4, h - 2.4), (0, 0, 90), (.95, .95, 1.06)), (t + .34, (10.5, -4, h - 3), (0, 0, 90), 1), (2.9, (10.5, -4, h - 3), (0, 0, 90), 1), (3.1, (10.5, -4, h - 3), (1.5, 1.5, 90), 1), (3.3, (10.5, -4, h - 3.4), (-1.5, -1, 91), 1), (4.1, (10.5, -4, -h - 3), (2, 3, 94), 1)])
    for i in range(14): x, y = rnd.uniform(-4, 4), rnd.uniform(-4, 4); L = rnd.uniform(9, 20); fade("Vento", RAY, 1.5 + i * .02, t, lambda u, _: ((10.5 + x, -4 + y, 78 - 66 * u * u), (0, -90, 0), (L, .12, .12), (1, 1, 1, .8 * (1 - u * .4))))
    shakes.append((t, 3.6, .9)); light((10.5, -14, 8), t, 24000, (1, .9, .7))
    for i, (R, co, a) in enumerate(((34, "ffffff", .95), (46, "ffe2a6", .8), (26, "ffffff", .8))): ring(c, R, t + i * .1, .85, co, a, up=1.7)
    dust(c, 15, t, 26, 3.6, up=.3, dur=1.3); dust(c, 27, t + .1, 30, 3.2, "e6dccb", .14, 1.4); debris(c, 25, t, 20, ("a39a92", "7d756e", "6c7286", "c9cfdd"), 2.4, dur=2); cracks((10.5, -4, .1), 24, t, 12)
    for b, d in zip(B, (.1, .07, .22)): b.tremble(t, t + d, .3); b.crumble(t + d, (10.5, -4, 0), 24, .75)
    for tt in (3.35, 3.6, 3.85): dust(c, 9, tt, 14, 2.6, "d9c4a0", .35, 1.0); shakes.append((tt, .8, .3))
    return 4.8

def gun(o, muzzle, target, t0, t1, rate, w=.26, spread=1.6):
    n = round((t1 - t0) * rate); side = 1
    for i in range(n):
        t = t0 + i / rate; side = -side; a = at(o, t) @ V((muzzle[0], muzzle[1] * side, muzzle[2])); e = V(target) + V((rnd.uniform(-1, 1) * spread, 0, rnd.uniform(-1, 1) * spread * 1.6)); bolt(a, e, t, .13, w); star(a, 2.1, t, .07)
        if i % 2 == 0: sparks(e, 4, t + .12, 5, "ffd84a", .13, .28); dust(e, 1.4, t + .12, 4, .9, "e6dccb", .6, .5)
def Helicopter():
    B = city(); tornado(); o, P = orbital("Helicopter", 14, 0, {"rotor": (("main rotor", "Visible rotor", "Rotor hub"), (.7, 0, 3.1), ""), "cauda": (("Tail rotor",), (-3.35, .5, 2.4), "")}); [key(P["rotor"], t, r=(0, 0, t * 1500)) for t in (0, 5.6)]; [key(P["cauda"], t, r=(0, t * 1900, 0)) for t in (0, 5.6)]; linear(P["rotor"]); linear(P["cauda"])
    orbit(o, .7, .5); fly(o, [(1.25, (-12, -9, 20), (-14, -8, 4), .9), (1.65, (-9, -9, 16.5), (4, 13, 12), 1), (2.3, (-6, -9.5, 15.5), (0, 15, 14), 1), (2.75, (1, -11, 16), (12, 11, 12), 1), (3.4, (5.5, -11, 15), (0, 16, 14), 1), (3.85, (12, -12, 17), (12, 10, 10), 1), (4.6, (16.5, -11.5, 17), (0, 13, 16), 1), (5.0, (22, -8, 21), (-22, -8, 26), .95), (5.6, (34, 2, 31), (-30, -14, 50), .6)])
    for (t0, t1), b in zip(((1.6, 2.35), (2.75, 3.42), (3.85, 4.62)), B): gun(o, (5, 1.5, -2.6), (b.p.x - b.w * .35, b.p.y - 3, b.h * .5), t0, t1, 15); b.tremble(t0 + .15, t1 + .1, .14); boom((b.p.x, b.p.y - 2, 0), 5.5 if b.h < 15 else 7.5, t1 + .1, 8, 1.2); b.crumble(t1 + .14, (b.p.x - 3, -2, b.h * .4), 15)
    for i in range(7): t = 1.5 + i * .5; p = at(o, t).translation; ring((p.x, p.y, .2), 8, t, .6, "ffffff", .25)
    return 5.6
def Jet():
    B = city((-1, -64, 32), (5, 0, 9)); tornado(); o, P = orbital("Jet", 13); orbit(o, .6, .5); fly(o, [(1.15, (-22, -14, 24), (-34, -14, 6), .9), (1.6, (-16, -8, 15), (18, 20, 10), 1), (2.1, (-6, -2.6, 7.5), (-6, 7, 4), 1), (2.6, (4, -2.2, 6.6), (4, 0, 0), 1), (3.15, (17, -2.2, 6.4), (-5, -2, 0), 1), (3.75, (30, -2.2, 8.4), (6, -10, 0), 1), (4.2, (41, 0, 18), (30, -38, 6), .95), (4.7, (52, 8, 36), (70, -50, 20), .7)])
    trail(o, 1.0, 4.5, 60, .55, .98, .5, .22, (-5.6, 0, .2), .05)
    for y in (-5.6, 5.6):
        for i in range(46): t = 1.2 + i * .07; a, b = at(o, t) @ V((-1.5, y, 0)), at(o, t + .08) @ V((-1.5, y, 0)); d = b - a; r = [math.degrees(v) for v in d.to_track_quat("X", "Z").to_euler()]; L = d.length; fade("Rastro", RAY, t + .07, t + .55, lambda u, _: (a, r, (L, .16 * (1 - u) + .01, .16 * (1 - u) + .01), (.75, .95, 1, .8 * (1 - u))))
    for t, b, s in ((2.42, B[0], 7), (3.0, B[1], 7), (3.58, B[2], 9)): hit(b, t, s, z=1, power=19, wind=(11, 0, 3), bits=9, shake=1.5); boom((b.p.x + 4, -4, 5), s * .6, t + .13, 0, .4, flat=False); ring((b.p.x - 3, -2, 7), 9, t, .35, "ffffff", .8)
    return 5.0
def mini(k=1):  # foguetinho do barrage
    e = obj("Foguetinho"); parts = [(tube(10, .42, .42), "f4f5fa", 0, 1.7), (tube(10, .42, .05), "f0384a", 1.7, .9), (tube(10, .3, .45), "39404f", -.25, .3)]
    for f, c, x, L in parts: q = obj("f", mesh("f", f, paint(c, .4)), e); q.location.x = x; q.scale.x = L
    for i in range(3): q = slab("al", 0, 0, 0, .7, .08, .9, "f0384a"); q.parent = e; a = i * math.tau / 3; q.location = (.25, -sin(a) * .6, cos(a) * .6); q.rotation_euler = (a, 0, 0)
    return e
def Rocket():
    B = city((-2, -68, 38), (5, 0, 12)); tornado(); o, P = orbital("Rocket", 15); orbit(o, .7, .45); fly(o, [(1.2, (-11, -2, 15), (0, -8, 0), .95), (1.6, (-9, -2, 17), (0, 6, 0), 1), (3.5, (-8, -2, 18), (0, 12, 0), 1), (3.75, (-8.4, -2, 16.6), (0, -4, 0), (1.12, 1.12, .84)), (4.3, (-6, -2, 34), (0, 6, 0), (.9, .9, 1.12)), (4.9, (-2, -2, 62), (0, 8, 0), .9)])
    trail(o, .9, 4.7, 60, 1.1, 1.0, .75, .4, (0, 0, -7.8), .22); tg = []
    for i in range(14): b = B[min(2, i * 3 // 14)]; tg.append(V((b.p.x + rnd.uniform(-4, 4), rnd.uniform(-5, -1.5), rnd.choice((.2, b.h * .35, b.h * .7)))))
    for i, e in enumerate(tg):
        t = 1.6 + i * .125; T = 1.0 + (i % 3) * .08; a = at(o, t) @ V((1.2, -2.4 if i % 2 else 2.0, 1.5 + i % 4)); m = mini(); c1 = a + V((rnd.uniform(-3, 5), (-9 if i % 2 else 7) * rnd.uniform(.7, 1.1), rnd.uniform(9, 15))); c2 = e + V((rnd.uniform(-9, -3), rnd.uniform(-5, 1), rnd.uniform(10, 16)))
        P_ = lambda u: a * (1 - u) ** 3 + c1 * 3 * u * (1 - u) ** 2 + c2 * 3 * u * u * (1 - u) + e * u ** 3
        def path(u, _): v = u ** 1.25; d = P_(min(1, v + .02)) - P_(max(0, v - .02)); q = d.to_track_quat("X", "Z").to_euler(); return P_(v), [math.degrees(z) for z in q], 1.35 * min(1, .3 + u * 4)
        bake(m, t, t + T, path); star(a, 3, t, .09); smoke(m, t + .04, t + T, 13, .62, "f2f2f7", .6, spread=.25); trail(m, t + .04, t + T, 9, .42, 1, .5, .16, (-.6, 0, 0), .05)
        boom(e, 5.2 + (i % 3), t + T, 4, .9, flat=e.z < 2)
        lasts = {4: 0, 9: 1, 13: 2}
        if i in lasts: b = B[lasts[i]]; b.tremble(t + T - .5, t + T, .2); b.crumble(t + T + .04, (e.x, e.y, b.h * .35), 17)
    boom((30, -3, 0), 10, 4.38, 12, 2); ring((28, -2, .3), 32, 4.4, .8, "ffd98a", .7); return 5.6
def Satellite():
    B = city((-2, -72, 38), (5, 0, 16), lens=32); tornado(); o, P = orbital("Satellite", 17, 0, {"prato": (("Dish", "Reflector", "Feed", "dish"), (0, 0, 0), "")}); orbit(o, .6, .35); t0, t1 = 2.0, 4.1
    fly(o, [(1.2, (-4, 0, 30), (0, 40, -40), .9), (1.55, (-1, 0, 31.5), (0, 50, -46), 1), (2.0, (0, 0, 32), (0, 48, -40), 1), (2.08, (-.6, 0, 33.5), (0, 44, -40), 1), (4.1, (24, 0, 31.5), (0, 54, -40), 1), (4.9, (34, 6, 46), (0, 20, 50), .6)])
    def spots(t): p = at(o, t).translation + V((.6, 0, -2.2)); u = (t - t0) / (t1 - t0); return p, V((-5 + 41 * u, -1.2 + sin(u * 20) * .5, .2))
    p, _ = spots(1.95)
    for i in range(26): t = 1.25 + i * .028; q = V([rnd.gauss(0, 1) for _ in range(3)]).normalized() * 7; c = at(o, t + .35).translation + V((.6, 0, -2.2)); fade("Carga", SPARK, t, t + .35, lambda u, _: (c + q * (1 - u) ** 1.5, None, .1 + .32 * (1 - u), (.15, .8, 1, 1)))
    fade("Mira", RAY, 1.55, t0, lambda u, t: ((lambda a, b: (a, [math.degrees(v) for v in (b - a).to_track_quat("X", "Z").to_euler()], ((b - a).length, .07, .07), (1, .1, .1, .5 + .5 * (int(t * 20) % 2))))(at(o, t).translation + V((.6, 0, -2.2)), V((-5, -1.2, .2)))))
    for c, w, a, k in (("0b7cff", 1.7, .30, 0), ("22c8ff", 1.05, .75, 1), ("ffffff", .5, 1, 2)):
        def beam(u, t): A_, e = spots(t); d = e - A_; g = smooth(u * 14) * (1 if u < .95 else (1 - u) * 20); r = w * g * (1 + .16 * sin(t * 70 + k)) + .005; return A_ - V((0, k * .05, 0)), [math.degrees(v) for v in d.to_track_quat("X", "Z").to_euler()], (d.length, r, r), (*lin(c), a)
        fade("Laser", RAY, t0, t1, beam); fade("Boca", SPARK, 1.4, t1, lambda u, t: (at(o, t).translation + V((.6, -k * .1, -2.2)), None, max(.01, w * (1.7 * smooth((t - 1.4) / .6) if t < t0 else 1.5 + .25 * sin(t * 60)) * (1 if u < .97 else .2)), (*lin(c), a)))
        fade("Impacto", SPARK, t0, t1, lambda u, t: (spots(t)[1] + V((0, -k * .1, .3)), None, (w * 2.4 * (1 + .2 * sin(t * 55)), w * 2.4, w * 1.5), (*lin(c), a)))
    for i in range(31):
        t = t0 + i * (t1 - t0) / 31; e = spots(t)[1]; sparks(e, 7, t, 4, rnd.choice(("9beaff", "ffd84a", "ffffff")), .16, .4, 1.4); ring(e, 5.5, t, .35, "7fe0ff", .5) if i % 3 == 0 else None
        s = slab("Queimado", 0, 0, 0, 1, 1, 1, "2b2f3d"); s.data.materials[0] = paint("ff7a1a", .9, 3) if i % 2 else paint("2b2130", 1); bake(s, t, t + (1.0 if i % 2 else 2.2), lambda u, _, e=e: ((e.x, e.y, .12 + (i % 2) * .03), (0, 0, i * 40), (1.9, (1.7 if i % 2 == 0 else .8) * (1 - u ** 3) + .01, .05)))
        if i % 2: flame(e, (rnd.uniform(-2, 2), 0, 3), t, .9, .9, .8, .75, 1.7, 2)
    for b in B: t = t0 + (b.p.x + 5) / 41 * (t1 - t0); hit(b, t, 6.5 if b.h < 15 else 9, power=16, wind=(4, 0, 2), shake=1.4, tremble=.35); ring((b.p.x, -1, .2), 18, t, .6, "7fe0ff", .9); sparks((b.p.x, -3, 4), 13, t, 14, "9beaff", .22, .5)
    boom((36, -2, 0), 8, t1, 8, 1.5); return 5.2
def Meteor():
    B = city((-1, -72, 38), (4, 0, 13), lens=33); tornado(); o, P = gltf(MODELS + "/DE_Meteor_Art.glb", 13); orbit(o, .55, .35); c = V((15, -3, 0)); a = V((-32, 12, 78)); t0, t = 1.35, 2.55; key(o, .95, (-10, 0, 40), (90, 200, 0), .7); key(o, 1.2, (-14, 6, 82), (120, 300, 0), 1); 
    for i in range(37): u = i / 36; key(o, t0 + (t - t0) * u, a.lerp(c + V((0, 0, 3)), u ** 1.35), (200 + u * 300, 300 + u * 420, 0), 1)
    linear(o); span(o, 0, t + .02)
    fade("Sombra", DISC, 1.0, t, lambda u, _: (c + V((0, 0, .14)), None, (3 + 7 * u, 3 + 7 * u, 1), (.02, .02, .06, .15 + .5 * u))); [fade("Alvo", RING, 1.0, t, lambda u, tt, k=k: (c + V((0, 0, .17)), (0, 0, u * 90), (k * (1 + .06 * sin(tt * 22)),) * 2 + (1,), (1, .16, .03, .95 * min(1, u * 5)))) for k in (16, 10)]
    trail(o, t0, t, 60, 4.6, 1.02, .85, .55, (0, 0, 0), .35); smoke(o, t0, t, 22, 3.0, "6a5b78", 1.1, spread=1.5); [flame(at(o, t0 + i * .05).translation + V((3, -3, -4)), (0, 0, 0), t0 + i * .05, .12, 4.4, 1.05, .4) for i in range(24)]
    p = tuple(c); shakes.append((t, 4, 1.0)); boom(p, 15, t, 18, 0); [boom((c.x + x, c.y + y, z), s, t + d, 4, 0, flat=False) for x, y, z, s, d in ((-10, -2, 1, 8, .1), (10, -2, 1, 8.5, .14), (-4, -4, 9, 8, .22), (6, -4, 8, 7.5, .3), (0, -7, 1, 8, .18))]
    for i, (R, co) in enumerate(((44, "ffffff"), (34, "ffb347"), (52, "ffd98a"))): ring(p, R, t + i * .09, .9, co, .9, up=1.6)
    cracks(c + V((0, 0, .06)), 22, t + .03, 12, "2b2130", "ff6a12"); dust(p, 26, t + .05, 30, 3.6, "cdbba4", .2, 1.5); k = fade("Cratera", DISC, t, 5, lambda u, _: (c + V((0, 0, .15)), None, (8.5 * min(1, u * 14),) * 2 + (1,), (.03, .02, .04, 1))); fade("Lava", DISC, t, 5, lambda u, tt: (c + V((0, 0, .17)), None, (6.6 * min(1, u * 14),) * 2 + (1,), (1, .16 + .1 * sin(tt * 9), .01, 1 - .6 * u)))
    debris(c + V((0, 0, 2)), 28, t, 18, ("3a3140", "5a4a55", "ff7a1a", "2b2130"), 2.6, dur=2.1)
    for i in range(12): d = V((cos(i * 2.4), sin(i * 2.4), 1.7)).normalized() * rnd.uniform(18, 27); q = obj("Brasa", piece("DX_Pedra", "3a3140")); toss(q, c + V((0, 0, 2)), d, t, 1.4, 1.5); trail(q, t + .05, t + 1.0, 9, .8, .95, .8, .35)
    for b, d in zip(B, (.16, .03, .18)): b.tremble(max(0, t - .4), t + d, .2); b.crumble(t + d, c, 26, .8)
    return 5.0
def MiniBlackHole():
    B = city((-1, -68, 36), (6, 0, 12)); tornado(); o, P = gltf(BL + "/MiniBlackHole.glb", 11); [ch.data.materials.__setitem__(0, paint("06030d", 1)) for ch in o.children if "Sphere" in ch.name]; c = V((16, -5, 13)); orbit(o, .6, .5); te = 4.45
    fly(o, [(1.2, (2, -5, 17), (10, 12, 300), .8), (1.55, c, (14, 8, 420), .55), (1.72, c, (14, 8, 520), 1.35), (1.9, c, (14, 8, 640), 1.12), (4.0, c, (14, 8, 2300), 1.45), (te - .08, c, (14, 8, 2900), 1.6), (te + .06, c, (14, 8, 3100), .05)]); span(o, 0, te + .06); tilt = Euler((math.radians(16), math.radians(8), 0)).to_matrix()
    for j, (r0, r1, col, a, w) in enumerate(((7, 9.6, "b06bff", .9, 500), (9.8, 11.4, "6a2cf0", .8, 380), (11.6, 14.5, "ff7ae6", .5, 290), (14.8, 18, "4a1fb8", .4, 210))):
        def arc(bm):
            for q in range(3):
                pr = None
                for k in range(25):
                    u = k / 24; an = q * math.tau / 3 + u * 1.9; th = (r1 - r0) * .5 * sin(pi * u) ** .7; m_ = (r0 + r1) / 2 - u * (r1 - r0) * .5; ro = [bm.verts.new((cos(an) * (m_ + s * th), sin(an) * (m_ + s * th), 0)) for s in (-1, 1)]
                    if pr: bm.faces.new([pr[0], pr[1], ro[1], ro[0]])
                    pr = ro
        d = obj("Disco", mesh("Disco", arc, GLOW)); d.visible_shadow = False; bake(d, 1.6, te, lambda u, t: (c, [math.degrees(v) for v in (Matrix(tilt) @ Matrix.Rotation(-math.radians(w) * t, 3, "Z")).to_euler()], max(.01, smooth((t - 1.6) * 3) * (1 if t < 4.1 else max(.02, 1 - ((t - 4.1) / .35) ** 2))), (*lin(col), a)))
    fade("Borda", SPARK, 1.6, te, lambda u, t: (c + V((0, 1.5, 0)), None, (3.9 + .2 * sin(t * 25)) * smooth((t - 1.6) * 4) * (1 + u * .25), (*lin("d9a8ff"), .9)))
    def suck(o_, p0, t, dur, s=1, w=(0, 0, 0), hold=False, r0=None):
        p0 = V(p0); q = p0 - c; h0 = q.to_2d().length; a0 = math.atan2(q.y, q.x)
        if hold: key(o_, 0, p0 if r0 is None else r0, (0, 0, 0), s)
        n = round(dur * FPS); base_ = V() if r0 is None else p0 - r0
        for i in range(n + 1): u = i / n; e = u ** 1.7; R = h0 * (1 - e) + .3; a = a0 + e * 5.2; z = c.z + q.z * (1 - e) + sin(e * pi) * 2; key(o_, t + dur * u, V((c.x + cos(a) * R, c.y + sin(a) * R * (1 - .25 * e), z)) - base_, (w[0] * u, w[1] * u, w[2] * u), max(TINY, s * (1 - .85 * u ** 3)))
        linear(o_); span(o_, 0 if hold else t, t + dur)
    for b, t in zip(B, (2.15, 1.95, 2.45)):
        b.tremble(1.65, t, .25); order = sorted(b.cells, key=lambda k: -k[1].z)
        for i, (q, l) in enumerate(order): suck(q, V((b.p.x, b.p.y, 0)) + l, t + i / len(order) * 1.1 + rnd.uniform(0, .1), rnd.uniform(.85, 1.1), 1, [rnd.uniform(-400, 400) for _ in range(3)], True, l)
    for i in range(46): a = rnd.uniform(0, 7); R = rnd.uniform(14, 26); q = obj("Entulho", piece(rnd.choice(list(SCRAPS)), rnd.choice(("a39a92", "58c934", "6c7286", "8a5a34")))); suck(q, (c.x + cos(a) * R, c.y + sin(a) * R * .7, .5), 1.8 + i * .045, .9, rnd.uniform(.8, 1.9), [rnd.uniform(-500, 500) for _ in range(3)])
    for i in range(34): a = rnd.uniform(0, 7); z = rnd.uniform(-8, 10); t = 1.7 + i * .075; col = lin(rnd.choice(("e2b6ff", "ffffff", "b06bff"))); fade("Fio", DART, t, t + .5, lambda u, _: (lambda R, an: (c + V((cos(an) * R, sin(an) * R, z * (1 - u))), (0, 0, math.degrees(an) + 70), (4.5 * (1 - u) + .3, .13, .13), (*col, .9)))(20 * (1 - u) ** 1.2 + 3, a + u * 2.4))
    [ring(c, 20, 1.75 + i * .5, .5, "b06bff", .5) for i in range(5)]; shakes.extend([(1.7 + i * .3, .45, .35) for i in range(9)]); shakes.append((te + .06, 3.4, .8)); star(c, 20, te + .04, .16, "f2d9ff")
    boom((16, -6, 5), 12, te + .06, 14, 0, tint=.17, flat=False); boom((8, -6, 6), 7, te + .16, 0, 0, tint=.17, flat=False); boom((25, -6, 7), 7.5, te + .2, 0, 0, tint=.17, flat=False); [ring((16, -5, .3), R, te + .08 + i * .09, .8, k, .9, up=1.6) for i, (R, k) in enumerate(((40, "ffffff"), (32, "b06bff"), (48, "6a2cf0")))]; sparks(c, 28, te + .06, 26, "d9a8ff", .35, .7, 1); dust((16, -4, .2), 20, te + .1, 20, 2.8); return 5.9

def Cow():
    B = city(); tornado(); o, P = gltf(BL + "/Cow.glb", 10); h = o["half"]; orbit(o, .6, .5); fly(o, [(.95, (-12, -4, h), (0, 0, 0), 1), (1.12, (-12, -4, h - 1.4), (0, 6, 0), (1.18, 1.18, .68))]); t = 1.12; x = -12; shakes.append((.95, .5, .2)); dust((-12, -4, .2), 6, .95, 9, 1.3)
    for i, (b, s) in enumerate(zip(B, (8.5, 9, 12))):
        te = t + (.78, .72, .95)[i]; top = max(26, b.h + 15); X = b.p.x; spin = 360 if i == 2 else 0
        fly(o, [(t + .1, (x + (X - x) * .1, -3.5, h + 6), (0, -30, 0), (.85, .85, 1.3)), ((t + te) / 2 + .05, (x + (X - x) * .6, -3, top), (0, -5 - spin * .5, 0), 1.05), (te, (X, -3, h + .4), (0, 14 - spin, 0), (.88, .88, 1.25)), (te + .07, (X, -3, h - 1.6), (0, -spin, 0), (1.35, 1.35, .6)), (te + .26, (X, -3, h - .9), (0, -spin, 0), (1.12, 1.12, .82))]); key(o, te + .261, r=(0, 0, 0)); p = (X, -2, 0)
        b.tremble(te - .3, te - .05); b.crumble(te - .05, (X, -2, b.h), 19, .5); boom(p, s, te, 10, 1.8 if i < 2 else 2.8); [boom((X + d, -4, 1.5), s * .55, te + .12, 0, 0, flat=False) for d in (-s * .8, s * .8)]; ring(p, s * 3.4, te + .05, .7, "ffffff", .9, up=1.5); dust(p, s * 1.8, te + .02, 16, 2.3); cracks((X, -3, .1), s * 1.7, te, 8)
        for k in range(12): a = k * 2.4; toss(obj("Leite", puff_mesh("ffffff")), (X, -3, 2), V((cos(a), sin(a), 2.0)).normalized() * rnd.uniform(14, 24), te, 1.0, rnd.uniform(.35, .75))
        t = te + .26; x = X
    fly(o, [(t + .5, (34, -4, h), (0, 0, 0), 1), (t + 1.2, (34, -4, h), (0, 0, 0), 1)]); return t + 1.25
def Shark():
    from rig_shark import shark, swim
    B = city(); tornado(); o, ar = shark(); orbit(o, .7, .5); t = 1.15; fly(o, [(1.15, (-13, -5, 5), (0, -16, 0), .9)]); splash((-13, -5, .3), 3.6, 1.2, 18); fly(o, [(1.38, (-14, -5, 3.4), (0, -38, 0), (.92, 1.08, 1.08))]); t = 1.38; x = -14; bites = []
    for i, (b, s) in enumerate(zip(B, (6.5, 6.5, 9))):
        k = 1.45 + i * .12; te = t + (1.05, .95, 1.0)[i]; X = b.p.x - 6.6 * k; H = b.h * .5 + 2.2; bites.append(te)  # o focinho para no meio do prédio, com a boca em volta da quina
        fly(o, [(t + .24, (x + (X - x) * .15, -5, 14), (0, -46, 0), (k * 1.1, k * .95, k * .95)), (t + .58, (x + (X - x) * .55, -5, 22 + i * 2), (0, 0, 0), k), (te - .08, (X - 1.5, -2.7, H + 1.6), (0, 26, 0), (k * 1.06, k, k)), (te + .06, (X, -2.7, H), (0, 14, 0), (k * .9, k * 1.06, k * 1.06))]); b.tremble(te - .06, te + .42, .5)
        for n in range(5): key(o, te + .13 + n * .06, (X, -2.7, H), (15 * (-1) ** n, 10, 11 * (-1) ** n), k)  # sacode com o prédio nos dentes
        star((b.p.x + 1.5, -7, H - 1), 4, te, .12, "ffffff"); sparks((b.p.x - 3, -7, H), 11, te, 12, "ffffff", .16)
        tb = te + .44; b.crumble(tb, (X + 6, -2, H), 18, .8, (5, 0, 0)); boom((b.p.x, -2, 1), s, tb, 9, 1.4 if i < 2 else 2.4); splash((b.p.x, -3, .4), s, tb + .02, 28 if i < 2 else 42); key(o, tb + .02, (X, -5, H), (0, -10, 0), k); t = tb + .02; x = X
    fly(o, [(t + .45, (34, -6, 22), (0, -20, 0), 1.6), (t + 1.05, (54, -2, 10), (0, 45, 0), 1.2)])
    def bite(q):  # abre no mergulho, fecha de uma vez no golpe, segura mordendo e solta
        g = 0
        for te in bites: g = max(g, smooth((q - te + .62) / .36) * (1 - clamp((q - te + .03) / .08)), .42 * clamp((q - te - .03) / .04) * (1 - clamp((q - te - .42) / .1)))
        return max(g, .55 * smooth((q - t - .15) / .2) * (1 - smooth((q - t - .5) / .15)))
    swim(ar, t + 1.2, bite, lambda q: 1.25 if q > 1.15 else .8); return t + 1.2
def SharkRig():  # só o tubarão, de perto, para mostrar o esqueleto
    from rig_shark import shark, swim
    city((13, -30, 12), (1.5, 0, 8.6), False, 38); o, ar = shark(); o["y"] = 0
    for i in range(41): q = i * .1; key(o, q, (sin(q * 1.6) * .5, 0, 8.6 + sin(q * 2.4) * .35), (0, sin(q * 2.4 + 1) * 3, -8 + sin(q * 1.6) * 5), 1)
    swim(ar, 4, lambda q: max([smooth((q - a) / .45) * (1 - clamp((q - a - .75) / .1)) for a in (.7, 2.4)])); return 4.0

def BabyDragon():
    B = city(); tornado(); o, P = gltf(BL + "/BabyDragon.glb", 13, 0, {"asaE": (("WingL",), (0, 0, 0), ""), "asaD": (("WingR",), (0, 0, 0), "")}); t0, t1 = 1.75, 4.1
    for g in ("asaE", "asaD"):
        e = P[g]; m = e.children[0]; ys = [v.co for v in m.data.vertices]; side = 1 if sum(v.y for v in ys) > 0 else -1; root = V((sum(v.x for v in ys) / len(ys), min((v.y for v in ys), key=abs), min(v.z for v in ys) + .3)); d = root.copy(); [setattr(v, "co", v.co - d) for v in m.data.vertices]; e.location = e.location + d
        for i in range(90): t = i / 15; key(e, t, r=(side * (-12 + 42 * sin(t * 15)), 0, 0))
    orbit(o, .7, .5); fly(o, [(1.15, (-14, -8, 17), (0, -10, 0), .95), (1.45, (-13.5, -8, 17.5), (0, -34, 0), (1.12, 1.12, 1.16)), (1.68, (-13.2, -8, 17), (0, -38, 0), (1.18, 1.18, 1.2)), (1.8, (-11.5, -8, 15.5), (0, 22, 6), (1.08, .98, .98)), (2.5, (-7, -8.5, 15), (4, 20, 12), 1), (3.3, (3, -9, 15), (-4, 20, 12), 1), (4.1, (13, -9, 16.5), (4, 14, 14), 1), (4.5, (13, -9, 18), (0, -12, 6), 1), (5.4, (13, -9, 18.5), (0, 0, 0), 1)]); mouth = V((6.2, 0, .6))
    c = at(o, 1.6) @ mouth
    for i in range(18): t = 1.2 + i * .025; q = V((rnd.uniform(1, 6), rnd.uniform(-4, 4), rnd.uniform(-4, 4))); fade("Ar", SPARK, t, t + .3, lambda u, _: (c + q * (1 - u), None, .22 * (1 - u) + .05, (1, .55, .1, 1)))
    aim = lambda t: V((B[0].p.x - 3 + (B[2].p.x + 3 - B[0].p.x) * smooth((t - t0) / (t1 - t0)), -2.2, 2.5)); n = 230
    for i in range(n):  # jato em 3 camadas: miolo branco, corpo laranja, ponta vermelha com fumaça
        t = t0 + (t1 - t0) * i / n; m = at(o, t) @ mouth; e = aim(t); d = e - m; L = d.length; lay = i % 3; sp = (.03, .10, .16)[lay]; v = (d.normalized() + V([rnd.gauss(0, 1) for _ in range(3)]) * sp) * L * (2.7, 2.5, 2.2)[lay]; life = (.42, .62, .8)[lay]; flame(m, v * 1.12, t, life, (.6, 1.05, 1.25)[lay], (1.12, .95, .82)[lay], (.35, .62, .72)[lay], (2.6, 3.3, 3.4)[lay], (0, 1.5, 4)[lay])
    for i in range(60): t = t0 + .3 + i * .042; e = aim(t - .2); flame((e.x + rnd.uniform(-4, 3), rnd.uniform(-5, 0), .5), (rnd.uniform(-3, 3), 0, rnd.uniform(4, 9)), t, rnd.uniform(.7, 1.1), rnd.uniform(1.1, 2.0), .85, .8, 1.9, 4)
    for i in range(16): t = t0 + .1 + i * .14; m = at(o, t) @ mouth; sparks(m + V((2, 0, -1)), 9, t, 4, "ffb52e", .13, .5); sparks(aim(t) + V((0, 0, 1)), 9, t + .15, 5, "ff8a1a", .18, .6, 1.6)
    for d in (.0, .8, 1.6): light(at(o, t0 + d) @ mouth + V((6, -6, -3)), t0 + d + .3, 6000, (1, .45, .12), .9)
    for b, t in zip(B, (2.5, 3.2, 4.0)): b.tremble(t - .5, t, .2); boom((b.p.x, -2.5, 0), 6.5 if b.h < 15 else 9, t, 8, 1.4); b.crumble(t + .04, (b.p.x - 3, -2, 1), 16)
    for i in range(26): x = rnd.uniform(-1, 34); t = 2.4 + (x + 1) / 35 * 1.8; [flame((x, rnd.uniform(-5, 1), .3), (0, 0, 4), t + k * .32, .7, rnd.uniform(.7, 1.3), .8, .6, 1.4, 2) for k in range(4) if t + k * .32 < 5]
    smoke(o, 4.35, 4.9, 6, .5, "8b90a3", .8, tuple(mouth)); return 5.4
dur = globals()[NAME](); print("DUR", NAME, round(dur, 2), len(bpy.data.objects), flush=True); finish(NAME, dur, PREVIEW)
