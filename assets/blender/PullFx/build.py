"""blender -b --factory-startup --python build.py
Gera PullFx.blend (curvas editaveis + pecas + 3 cenas animadas a 60 FPS), FBX por peca, pull_fx.json e confere os limites."""
import bpy, json, math, os, re, sys
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pull_core as P, pull_mesh as M, stage
HERE = os.path.dirname(os.path.abspath(__file__))
from render import STATES

bpy.ops.wm.read_factory_settings(use_empty=True)
main = bpy.context.scene; main.name = "Pecas"
curves = bpy.data.collections.new("Curvas_Editaveis"); main.collection.children.link(curves)
meshes = M.build(curves); curves.hide_render = True

# FBX por peca + medidas
info = {}
for i, (name, me) in enumerate(meshes.items()):
    o = bpy.data.objects.new(name, me); main.collection.objects.link(o); o.color = (0, 0, 0, 1)
    lo, hi = (Vector([f(v.co[k] for v in me.vertices) for k in range(3)]) for f in (min, max))
    c, s = (lo + hi) / 2, hi - lo
    info[name] = {"tris": len(me.polygons), "size": [round(x, 4) for x in s], "center": [round(x, 4) for x in c],
                  "robloxSize": [round(s.x, 4), round(s.z, 4), round(s.y, 4)], "robloxCenter": [round(c.x, 4), round(c.z, 4), round(-c.y, 4)]}
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(HERE, name + ".fbx"), use_selection=True, object_types={"MESH"},
                             apply_scale_options="FBX_SCALE_UNITS", path_mode="COPY", embed_textures=True, bake_anim=False)
    o.location = ((i % 3) * 2.6, -(i // 3) * 2.6, 0)

# limites em todas as formas: nada toca o chao; a succao e a explosao nao passam do alcance
src = open(os.path.join(HERE, "..", "..", "..", "src", "shared", "Config", "TornadoConfig.luau"), encoding="utf8").read()
forms = re.findall(r'From = (\d+),\s*Name = "([^"]+)",.*?Height = ([\d.]+)', src, re.S)
assert len(forms) == 14, forms
report, V = [], {n: [v.co.copy() for v in me.vertices] for n, me in meshes.items()}
for lvl, name, tall in forms:
    R, tall = 6 * 1.102 ** (int(lvl) - 1), float(tall)
    low, far = 1e9, {"tap": 0, "release": 0}
    for state, (a, b) in STATES.items():
        for f in range(round((b - a) * 60) + 1):
            t = a + f / 60
            ps = {"tap": lambda: P.tap(t, R, tall), "charge": lambda: P.charging(t, R), "release": lambda: P.release(t, R, tall)}[state]()
            for p in ps:
                if p["alpha"] <= 0.02: continue
                for co in V[p["mesh"]]:
                    w = p["m"] @ co; low = min(low, w.z)
                    if state in far: far[state] = max(far[state], math.hypot(w.x, w.y))
    rt, rc = P.reach_of(R, 0), P.reach_of(R, 1)
    report.append({"form": name, "level": int(lvl), "radius": round(R, 1), "lowestStuds": round(low, 2),
                   "tapFar": round(far["tap"], 1), "tapReach": round(rt, 1), "releaseFar": round(far["release"], 1), "releaseReach": round(rc, 1)})
    print(report[-1])
bad = [r for r in report if r["lowestStuds"] < 0.6 or r["tapFar"] > r["tapReach"] * 1.02 or r["releaseFar"] > r["releaseReach"] * 1.02]

# cenas animadas, 1 chave por quadro a 60 FPS
for state, (a, b) in STATES.items():
    sc = bpy.data.scenes.new({"tap": "A_Toque", "charge": "B_Carga", "release": "C_Soltar"}[state])
    bpy.context.window.scene = sc; tor = stage.studio(sc); objs = {}
    sc.frame_start, sc.frame_end = 0, round((b - a) * 60) - 1
    for f in range(sc.frame_end + 1):
        t = a + f / 60
        ps = {"tap": lambda: P.tap(t, stage.R), "charge": lambda: P.charging(t, stage.R), "release": lambda: P.release(t, stage.R)}[state]()
        M.apply(objs, ps, sc.collection, meshes); stage.spin(tor, t)
        for o in [*objs.values(), *(x[0] for x in tor)]:
            o.rotation_mode = "QUATERNION"
            for path in ("location", "rotation_quaternion", "scale", "color"): o.keyframe_insert(path, frame=f)
            if o in objs.values(): o.hide_render = False
    sc.frame_set(0)
bpy.context.window.scene = main
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "PullFx.blend"), compress=True)

doc = {
    "leia": "Fonte unica: pull_core.py. Tempos em segundos desde soltar (toque/soltar) ou desde apertar (carga). R = raio do tornado (Tornado.radius), T = Forms.Height, alcance = Pvp (1.5R+6)*lerp(1,1.5,carga).",
    "curvas": "Listas [tempo, valor] com smoothstep entre vizinhos; fora das pontas segura o valor.",
    "eixos": "Blender: +X frente, +Z cima, angulo anti-horario visto de cima. Roblox: aim = CFrame com RightVector = direcao do ataque e UpVector = Y; mesma mao, entao CFrame.Angles(0, theta, 0) com theta positivo = sentido do tornado (SpinDir -1 no plano X/Z).",
    "pose": [
        "Peca = MeshPart ancorado, CanCollide/CanQuery/CanTouch/CastShadow false, pool por malha.",
        "S = Vector3(sx, sz, sy) (escalas da pose na ordem do Roblox); Size = robloxSize * S (por eixo).",
        "CFrame = CFrame.new(pe do funil) * aim * CFrame.new(pivoX, pivoAltura, 0) * CFrame.Angles(0, theta, 0) * CFrame.Angles(0, 0, rad(tilt)) * CFrame.new(robloxCenter * S)",
        "Transparency = 1 - alpha"],
    "succao": [
        "Tudo gira no eixo do tornado. e = clamp((t - delay)/(0.2 - delay), 0, 1)^power",
        "r = lerp(r0*k, r1, e), k = 1 no toque e lerp(0.8, 1, carga) ao soltar; theta = rad(ang + extra*e) + ln(r0*k/r)/pitch[malha]",
        "pivo = eixo, altura lerp(h0, h1, e)*T*R; escala (r, r, r*fat)*R em (x, y, z do Blender); alpha = curva suction.alpha em t - delay*(1-e)",
        "ang 0 = direcao do ataque, positivo = esquerda. O alcance do golpe nao muda; so o desenho fica perto do funil"],
    "carga": [
        "anel: pivo no eixo, altura h*R, escala r*R*tighten(t), theta = rad(phase) + giro*speed; giro += spin(t)*dt (integrar, nunca giro = spin*t)",
        "flash(t): cor da peca vai para branco (x0.6) e brilho x(1+0.35*flash). As curvas param em 1.15 s: depois disso o laco e estavel e o flash nao repete",
        "threads: x = t/loop + i/count; p = frac(x); s = lerp(from,to,p^1.4)*R; alpha = curva * sin(pi*p); theta = rad(i*360/count + floor(x)*47) + ln(from*R/s)/pitch",
        "carga menor que o tempo do servidor: usar Pvp.pullCharge so para soltar; as curvas usam o tempo segurando"],
    "soltar": [
        "quantidade de fitas = round(lerp(5, 8, carga)) na ordem da lista; ReleaseSpiral = round(lerp(1, 3, carga)); o raio inicial e a onda interpolam com a carga",
        "ReleaseSpiral: e = (t/0.2)^1.4; s = lerp(r,e)*R; escala (s, s, tall*R); altura lerp(h,e)*R; theta = rad(phase + spin*e); alpha x min(carga*1.5, 1)"],
    "ondaDeChoque": [
        "comeca em t = 0.2 exato. Para cada onda com carga >= minCharge: b = (t - 0.2 - delay) * seconds/(seconds - delay); some quando b >= seconds",
        "r, push, band = lerp(tap, charged, carga); k = min(1, 0.98*alcance/((r+push)*R)); g = scale(b)",
        "pivo = (push*k*R*g a frente, altura h*T*R); escala (r*k*R*g, r*k*R*g, band*k*R*band(b)); tilt levanta a frente",
        "fios (ShockWave_Threads): mesmo pivo e tilt, giro extra rad(threadSpin)*b/seconds, escala horizontal x threadLead(b)"],
    "material": {
        "fitas e fios": "SurfaceAppearance com ColorMap = WindRibbon_Color.png (RGBA) e AlphaMode Transparency, emissivo se disponivel; reserva: Neon #DFF7FF sem textura (a malha ja e afilada). Escolher no Studio na fase 2.",
        "ShockWave": "igual, com ShockWave_Color.png (a transparencia das bordas vem da textura; malha ja tem os dois lados); reserva: Neon #8CDCFF com Transparency minima 0.6"},
    "qualidade": {"alta": {"tap": 7, "aneis": 4, "threads": 4, "soltar": "8 + 3"}, "baixa": {"tap": 4, "aneis": 3, "threads": 2, "soltar": "5 + 1"},
                  "nota": "cortar do fim da lista; a primeira onda de choque aparece sempre; na baixa cortar a segunda onda"},
    "pecas": info, "numeros": P.CFG, "conferencia": report,
}
json.dump(doc, open(os.path.join(HERE, "pull_fx.json"), "w", encoding="utf8"), ensure_ascii=False, indent=1)
print("TRIS", {k: v["tris"] for k, v in info.items()}); print("FORA DO LIMITE", bad)
