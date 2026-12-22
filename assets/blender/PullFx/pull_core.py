"""PULL VFX: numeros (CFG, exportado em pull_fx.json) e pose de cada peca no tempo t. Matematica pura: o Luau repete isto.
Eixos: +X = frente do tornado, +Z = cima, angulo positivo = anti-horario visto de cima (sentido do tornado).
As fitas sao arcos de espiral logaritmica com o pivo no centro: girar theta e escalar exp(-b*theta) faz a fita
rigida deslizar ao longo da propria espiral."""
import math
from mathutils import Matrix, Vector

CFG = {
    "pullSeconds": 0.2, "tapSeconds": 0.15, "maxHold": 1.0, "holdReach": 1.5, "reach": 1.5, "reachExtra": 6.0,
    "colors": {"wind": [223, 247, 255], "burst": [140, 220, 255], "peak": [255, 255, 255]},
    "pitch": {"WindRibbon_Short": 0.55, "WindRibbon_Long": 0.38},  # b da espiral de cada malha
    # succao: tudo gira em volta do eixo, abracando o funil. e = (t/0.2)^power; raio = lerp(r0, r1, e)
    "suction": {"power": 1.9, "alpha": [[0, 0], [0.02, 0.8], [0.06, 1], [0.17, 1], [0.20, 0.7], [0.225, 0]]},
    # ang = graus da ponta de fora (0 = frente); r0/r1 x raio; h0/h1 x altura da forma (raio x Forms.Height);
    # as da frente nascem um pouco mais longe: so insinuam a direcao. Ordem = prioridade (qualidade baixa corta do fim)
    "tap": {
        "fat": 1.1,  # largura da fita (eixo de cima) x isto
        "ribbons": [
            {"mesh": "WindRibbon_Long", "ang": -50, "r0": 1.40, "r1": 0.62, "h0": 0.50, "h1": 0.60, "tilt": 8, "extra": 20, "delay": 0.000},
            {"mesh": "WindRibbon_Long", "ang": 40, "r0": 1.30, "r1": 0.50, "h0": 0.36, "h1": 0.48, "tilt": -6, "extra": 30, "delay": 0.000},
            {"mesh": "WindRibbon_Long", "ang": 165, "r0": 1.12, "r1": 0.58, "h0": 0.62, "h1": 0.68, "tilt": 9, "extra": 10, "delay": 0.008},
            {"mesh": "WindRibbon_Long", "ang": 95, "r0": 1.15, "r1": 0.42, "h0": 0.24, "h1": 0.38, "tilt": 5, "extra": 30, "delay": 0.012},
            {"mesh": "WindRibbon_Short", "ang": 5, "r0": 1.50, "r1": 0.66, "h0": 0.70, "h1": 0.72, "tilt": 10, "extra": 0, "delay": 0.005},
            {"mesh": "WindRibbon_Short", "ang": -100, "r0": 1.12, "r1": 0.46, "h0": 0.34, "h1": 0.50, "tilt": -5, "extra": 20, "delay": 0.016},
            {"mesh": "WindRibbon_Short", "ang": -30, "r0": 1.45, "r1": 0.50, "h0": 0.32, "h1": 0.44, "tilt": 4, "extra": 0, "delay": 0.016},
        ],
        "minRibbons": 4,
    },
    "charge": {
        # raio = r x raio do tornado x tighten(t); altura = h x raio
        "rings": [
            {"r": 0.80, "h": 0.32, "tilt": 6, "phase": 0, "speed": 1.0},
            {"r": 0.98, "h": 0.68, "tilt": -7, "phase": 130, "speed": 0.85},
            {"r": 0.88, "h": 0.50, "tilt": 8, "phase": 250, "speed": 1.15},
            {"r": 1.06, "h": 0.88, "tilt": 6, "phase": 60, "speed": 0.95},
        ],
        "minRings": 3,
        "spin": [[0, 3], [0.30, 4], [0.60, 8], [0.85, 13], [1.0, 15], [1.15, 11]],  # rad/s; integrar com dt
        "tighten": [[0.15, 1.12], [0.30, 1.12], [0.60, 1.2], [0.85, 0.95], [0.97, 0.88], [1.02, 1.08], [1.15, 0.95]],
        "alpha": [[0.10, 0], [0.15, 0.06], [0.30, 0.38], [0.60, 0.62], [0.85, 0.9], [1.0, 1], [1.15, 0.85]],
        "flash": [[0.93, 0], [1.0, 1], [1.12, 0]],  # 0..1: cor vai para branco e brilho x(1+flash). Uma vez so
        "threads": {"mesh": "WindRibbon_Short", "count": 4, "minCount": 2, "loop": 0.36, "from": 1.40, "to": 0.45,
                    "h": 0.42, "tilt": 8, "alpha": [[0.58, 0], [0.72, 0.8], [1.0, 1], [1.15, 0.75]]},
        "releaseFade": 0.06,  # ao soltar: aneis fecham (x0.75) e somem neste tempo
    },
    "release": {
        "fat": 0.95,
        "ribbons": [
            {"mesh": "WindRibbon_Long", "ang": -55, "r0": 1.85, "r1": 0.62, "h0": 0.30, "h1": 0.62, "tilt": 7, "extra": 60, "delay": 0.000},
            {"mesh": "WindRibbon_Long", "ang": 35, "r0": 1.75, "r1": 0.66, "h0": 0.42, "h1": 0.76, "tilt": -5, "extra": 70, "delay": 0.000},
            {"mesh": "WindRibbon_Long", "ang": 130, "r0": 1.45, "r1": 0.55, "h0": 0.24, "h1": 0.52, "tilt": 6, "extra": 60, "delay": 0.000},
            {"mesh": "WindRibbon_Long", "ang": -140, "r0": 1.40, "r1": 0.70, "h0": 0.52, "h1": 0.84, "tilt": 8, "extra": 50, "delay": 0.010},
            {"mesh": "WindRibbon_Long", "ang": -10, "r0": 1.85, "r1": 0.52, "h0": 0.20, "h1": 0.44, "tilt": 0, "extra": 50, "delay": 0.010},
            {"mesh": "WindRibbon_Short", "ang": 55, "r0": 1.80, "r1": 0.68, "h0": 0.60, "h1": 0.80, "tilt": 8, "extra": 40, "delay": 0.005},
            {"mesh": "WindRibbon_Short", "ang": -40, "r0": 1.90, "r1": 0.72, "h0": 0.66, "h1": 0.86, "tilt": 9, "extra": 40, "delay": 0.015},
            {"mesh": "WindRibbon_Short", "ang": 180, "r0": 1.35, "r1": 0.48, "h0": 0.34, "h1": 0.56, "tilt": -5, "extra": 40, "delay": 0.015},
        ],
        "minRibbons": 5,
        "spirals": {"phases": [-70, 50, 170], "minCount": 1, "spin": 200, "r": [1.2, 0.72], "h": [0.22, 0.42], "tall": 0.95,
                    "alpha": [[0.02, 0], [0.08, 0.8], [0.17, 0.95], [0.20, 0.6], [0.225, 0]]},
    },
    # onda de choque: anel suspenso que abre do funil; faixa larga na frente, some atras. b = t - 0.2
    # r = raio final e push = quanto o centro anda para a frente (x raio do tornado); h x altura da forma; tilt levanta a frente
    "shock": {
        "waves": [
            {"tap": {"r": 1.22, "push": 0.26, "band": 1.0}, "charged": {"r": 1.80, "push": 0.40, "band": 1.35}, "h": 0.52, "tilt": 9, "delay": 0.0, "minCharge": 0},
            {"tap": {"r": 0.90, "push": 0.18, "band": 0.7}, "charged": {"r": 1.40, "push": 0.30, "band": 1.0}, "h": 0.74, "tilt": 14, "delay": 0.04, "minCharge": 0.5},
        ],
        "seconds": 0.24,  # fim de todas as ondas; as com delay correm mais curtas
        "scale": [[0, 0.36], [0.04, 0.68], [0.08, 0.88], [0.16, 0.97], [0.24, 1]],
        "band": [[0, 0.5], [0.04, 1], [0.08, 1.15], [0.16, 0.8], [0.24, 0.35]],  # altura da faixa
        "alpha": [[0, 0.85], [0.04, 0.95], [0.08, 1], [0.16, 0.45], [0.24, 0]],
        "threadLead": [[0, 1.0], [0.08, 1.03], [0.24, 0.90]],  # raio dos fios / raio da onda: ficam para tras no fim
        "threadSpin": 70,  # graus que os fios giram durante a onda
        "flash": [[0, 0.7], [0.06, 0.35], [0.12, 0]],
    },
}


def lerp(a, b, t):
    return a + (b - a) * t


def curve(keys, t):
    """Keys [tempo, valor], interpolacao suave (smoothstep) entre vizinhos; fora das pontas segura o valor."""
    if t <= keys[0][0]:
        return keys[0][1]
    for (t0, v0), (t1, v1) in zip(keys, keys[1:]):
        if t < t1:
            k = (t - t0) / (t1 - t0)
            return lerp(v0, v1, k * k * (3 - 2 * k))
    return keys[-1][1]


def spin_angle(t, step=1 / 240):
    n = max(int(round(t / step)), 0)
    return sum(curve(CFG["charge"]["spin"], (i + 0.5) * step) for i in range(n)) * step


def pose(pivot, theta, tilt, scale):
    # -tilt em Y: a ponta de fora (+X local) sobe com tilt positivo
    return Matrix.Translation(pivot) @ Matrix.Rotation(theta, 4, "Z") @ Matrix.Rotation(-math.radians(tilt), 4, "Y") @ Matrix.Diagonal((*scale, 1))


HIDE = Matrix.Diagonal((1e-4, 1e-4, 1e-4, 1))


def piece(name, mesh, m=HIDE, alpha=0.0, flash=0.0):
    return {"name": name, "mesh": mesh, "m": m, "alpha": alpha, "flash": flash}


def reach_of(R, charge):
    return (R * CFG["reach"] + CFG["reachExtra"]) * lerp(1, CFG["holdReach"], charge)


def suck(name, rb, t, R, tall, fat, r0k=1.0):
    c = CFG["suction"]
    if t < rb["delay"] or t > c["alpha"][-1][0]:
        return piece(name, rb["mesh"])
    e = min((t - rb["delay"]) / (CFG["pullSeconds"] - rb["delay"]), 1) ** c["power"]
    r0 = rb["r0"] * r0k
    r = lerp(r0, rb["r1"], e)
    theta = math.radians(rb["ang"] + rb["extra"] * e) + math.log(r0 / r) / CFG["pitch"][rb["mesh"]]
    s = r * R
    m = pose(Vector((0, 0, lerp(rb["h0"], rb["h1"], e) * tall * R)), theta, rb["tilt"], (s, s, s * fat))
    return piece(name, rb["mesh"], m, curve(c["alpha"], t - rb["delay"] * (1 - e)))


def shock(t, R, tall, charge):
    c, out = CFG["shock"], []
    for i, w in enumerate(c["waves"]):
        b = t - CFG["pullSeconds"] - w["delay"]
        if b < -1e-6 or charge < w["minCharge"] or b >= c["seconds"] - w["delay"]:
            out += [piece(f"Shock{i}", "ShockWave"), piece(f"ShockThreads{i}", "ShockWave_Threads")]
            continue
        b *= c["seconds"] / (c["seconds"] - w["delay"])
        r, push, band = (lerp(w["tap"][k], w["charged"][k], charge) for k in ("r", "push", "band"))
        # formas grandes: a crista (r + push) nunca passa do alcance do golpe
        k = min(1, 0.98 * reach_of(R, charge) / ((r + push) * R))
        grow = curve(c["scale"], b)
        s, z = r * k * R * grow, band * k * R * curve(c["band"], b)
        pivot = Vector((push * k * R * grow, 0, w["h"] * tall * R))
        al, f, lead = curve(c["alpha"], b), curve(c["flash"], b), curve(c["threadLead"], b) * s
        out.append(piece(f"Shock{i}", "ShockWave", pose(pivot, 0, w["tilt"], (s, s, z)), al, f))
        m = pose(pivot, 0, w["tilt"], (1, 1, 1)) @ Matrix.Rotation(math.radians(c["threadSpin"]) * b / c["seconds"], 4, "Z")
        out.append(piece(f"ShockThreads{i}", "ShockWave_Threads", m @ Matrix.Diagonal((lead, lead, z, 1)), al, f))
    return out


def tap(t, R, tall=1.62):
    """tall = Forms.Height da forma."""
    c = CFG["tap"]
    return [suck(f"Tap{i}", rb, t, R, tall, c["fat"]) for i, rb in enumerate(c["ribbons"])] + shock(t, R, tall, 0)


def charging(t, R, fade=0.0):
    """t = segundos segurando; fade 0..1 = soltou."""
    c, out, a = CFG["charge"], [], spin_angle(t)
    tight, flash = curve(c["tighten"], t) * (1 - 0.25 * fade), curve(c["flash"], t)
    for i, r in enumerate(c["rings"]):
        s = r["r"] * R * tight
        al = curve(c["alpha"], t) * (1 - fade)
        m = pose(Vector((0, 0, r["h"] * R)), math.radians(r["phase"]) + a * r["speed"], r["tilt"], (s, s, s))
        out.append(piece(f"Ring{i}", "ChargeSpiral", m, al, flash) if al > 0 else piece(f"Ring{i}", "ChargeSpiral"))
    th = c["threads"]
    for i in range(th["count"]):
        x = t / th["loop"] + i / th["count"]
        p = x % 1
        al = curve(th["alpha"], t) * math.sin(math.pi * p) * (1 - fade)
        s = lerp(th["from"], th["to"], p ** 1.4) * R
        ang = math.radians(i * 360 / th["count"] + math.floor(x) * 47) + math.log(th["from"] * R / s) / CFG["pitch"][th["mesh"]]
        name = f"Thread{i}"
        out.append(piece(name, th["mesh"], pose(Vector((0, 0, th["h"] * R)), ang, th["tilt"], (s, s, s)), al, flash) if al > 0.001 else piece(name, th["mesh"]))
    return out


def release(t, R, tall=1.62, charge=1.0, held=1.3):
    """t = segundos depois de soltar (t < 0 = ainda segurando). charge 0..1 interpola quantidade, tamanho e onda."""
    c, sp = CFG["release"], CFG["release"]["spirals"]
    out = charging(held + min(t, 0), R, min(max(t, 0) / CFG["charge"]["releaseFade"], 1))
    n = round(lerp(5, len(c["ribbons"]), charge))
    for i, rb in enumerate(c["ribbons"][:n]):
        out.append(suck(f"Rel{i}", rb, t, R, tall, c["fat"], lerp(0.8, 1, charge)))
    al = curve(sp["alpha"], t) * min(charge * 1.5, 1)
    e = min(max(t, 0) / CFG["pullSeconds"], 1) ** 1.4
    for i, ph in enumerate(sp["phases"][:round(lerp(1, 3, charge))]):
        s = lerp(*sp["r"], e) * R
        m = pose(Vector((0, 0, lerp(*sp["h"], e) * R)), math.radians(ph + sp["spin"] * e), 0, (s, s, sp["tall"] * R))
        out.append(piece(f"Spiral{i}", "ReleaseSpiral", m, al) if al > 0 else piece(f"Spiral{i}", "ReleaseSpiral"))
    return out + shock(t, R, tall, charge)
