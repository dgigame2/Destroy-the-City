# Aplica as versoes aprovadas no projeto: Tornado (so paleta), Supertornado e Hurricane (malhas novas).
# Roda fora do Blender, uma vez. Atualiza SpinModelConfig, assets/skills/*.rbxmx e assets/malhas.luau.
import json, re

ROOT = r"C:\Users\Win11-User\Documents\DisasterEvolution"
CFG = ROOT + r"\src\shared\Config\SpinModelConfig.luau"
MALHAS = ROOT + r"\assets\malhas.luau"
files = {}

def sub(path, pattern, new, count=1):
    raw = files.get(path) or open(path, "rb").read().decode("utf-8")
    crlf = "\r\n" in raw
    s = raw.replace("\r\n", "\n")
    s, n = re.subn(pattern, new, s, count=count, flags=re.S)
    assert n >= 1, (path, pattern)
    files[path] = s.replace("\n", "\r\n") if crlf else s

def trail(model, light, tint):
    sub(CFG, rf"(\n\t{model} = \{{\n\t\tLight = )\{{[^}}]*\}},(\n\t\tTint = )\{{[^}}]*\}},",
        lambda m: f"{m.group(1)}{{ {light} }},{m.group(2)}{{ {tint} }},")

def palette(const, rbxmx, new):
    old = re.search(rf'local {const} = "rbxassetid://(\d+)"', open(MALHAS, encoding="utf-8").read()).group(1)
    sub(MALHAS, old, new, 0)
    sub(ROOT + rf"\assets\skills\{rbxmx}.rbxmx", old, new, 0)

# Tornado: mesma malha, paleta cinza
palette("STORM_PALETTE", "Tornado", "95527742579271")
trail("Tornado", "220, 227, 230", "138, 148, 156")

f = lambda v: f"{round(v, 4) + 0:g}"
braces = lambda v: "{ " + ", ".join(f(x) for x in v) + " }"
rot = "".join(f"<R{i}{j}>{int(i == j)}</R{i}{j}>" for i in range(3) for j in range(3))
vec = lambda name, v: f'<Vector3 name="{name}"><X>{f(v[0])}</X><Y>{f(v[1])}</Y><Z>{f(v[2])}</Z></Vector3>'

def model(name, source, tex, const, light, tint, spark, profile, parts):  # parts: nome -> (malha, transparencia, giro)
    info = json.load(open(ROOT + rf"\assets\blender\Recolor\{source}_pieces.json"))
    H = info[source + "_Outer"]["size"][1]
    xml = ['<roblox version="4">', f'<Item class="Model"><Properties><string name="Name">{name}</string>'
           f'<OptionalCoordinateFrame name="WorldPivotData"><CFrame><X>0</X><Y>0</Y><Z>0</Z>{rot}</CFrame></OptionalCoordinateFrame></Properties>']
    pieces = []
    for part, (mesh, alpha, speed) in parts.items():
        d = info[f"{source}_{part}"]
        c, s = d["center"], d["size"]
        c = (-c[0], c[1], -c[2])  # o importador gira 180 graus em Y
        sparks, base = part == "Sparks", part == "Base"
        texture = "" if sparks else f'<Content name="TextureID"><url>rbxassetid://{tex}</url></Content>'
        xml.append(f'<Item class="MeshPart"><Properties>\n<string name="Name">{part}</string><Content name="MeshID"><url>rbxassetid://{mesh}</url></Content>{texture}'
                   f'{vec("MeshSize", s)}{vec("size", s)}\n<CoordinateFrame name="CFrame"><X>{f(c[0])}</X><Y>{f(c[1])}</Y><Z>{f(c[2])}</Z>{rot}</CoordinateFrame>'
                   f'<Color3uint8 name="Color3uint8">{spark if sparks else 0xFFFFFFFF}</Color3uint8><token name="Material">{288 if sparks else 272}</token><float name="Transparency">{alpha}</float>\n'
                   '<bool name="Anchored">true</bool><bool name="CanCollide">false</bool><bool name="CanTouch">false</bool><bool name="CanQuery">false</bool><bool name="CastShadow">false</bool></Properties></Item>')
        y = 0 if base else H / 2
        flat = ", Flat = true" if base else ""
        pieces.append(f"\t\t\t{part} = {{ Origin = {braces((0, y, 0))}, Center = {braces((c[0], c[1] - y, c[2]))}, Speed = {f(speed)}{flat} }},")
    xml += ["</Item>", "</roblox>", ""]
    files[ROOT + rf"\assets\skills\{name}.rbxmx"] = "\n".join(xml)
    prof = [(round(t * 5.6 / H, 3), r) for t, r in profile] + [(1, profile[-1][1])]
    body = (f"\n\t{name} = {{\n\t\tLight = {{ {light} }},\n\t\tTint = {{ {tint} }},\n\t\tDustColor = DUST,\n\t\tHeight = {f(H)},\n\t\tProfile = {{\n"
            + "".join(f"\t\t\t{{ {a:g}, {b:g} }},\n" for a, b in prof) + "\t\t},\n\t\tPieces = {\n" + "\n".join(pieces) + "\n\t\t},\n\t},")
    dust = re.search(rf"\n\t{name} = \{{.*?DustColor = (\{{[^}}]*\}}),", open(CFG, encoding="utf-8").read().replace("\r\n", "\n"), flags=re.S).group(1)
    sub(CFG, rf"\n\t{name} = \{{\n.*?\n\t\}},", lambda m: body.replace("DUST", dust))
    ids = f"\n\t{name} = {{\n" + "".join(f'\t\t["{p}"] = {v[0]},\n' for p, v in parts.items()) + "\t},"
    sub(MALHAS, rf"\n\t{name} = \{{\n.*?\n\t\}},", lambda m: ids)
    sub(MALHAS, rf'(local {const} = "rbxassetid://)\d+', lambda m: m.group(1) + tex)

model("Supertornado", "SuperRoxo", "73818906566072", "SUPER_PALETTE", "188, 155, 234", "88, 55, 143", 0xFF45D6FF,
      [(0, .02), (.07, .44), (.16, .74), (.3, .98), (.45, 1.24), (.6, 1.55), (.74, 1.95), (.87, 2.36), (1, 2.7)],
      {"Outer": (82666518042710, 0, .5), "Inner": (98415355430113, 0, .5), "Base": (121310539365760, .05, 1),
       "Wind": (124959216911180, .15, 1), "Debris": (126664939649426, 0, 1), "Sparks": (73868347323716, 0, 1)})
model("Hurricane", "HurricaneAzul", "97885902452509", "HURRICANE_PALETTE", "169, 214, 247", "29, 81, 145", 0xFFBBE9FC,
      [(0, .02), (.07, .24), (.16, .36), (.3, .5), (.45, .72), (.6, 1.3), (.74, 2.4), (.87, 3.45), (1, 4.05)],
      {"Outer": (116081062668389, 0, .5), "Inner": (112736891223421, 0, .5), "Rain": (118469108674358, .25, 1),
       "Base": (100193544182336, .05, 1), "Wind": (130087614090080, .15, 1), "Debris": (109566248698859, 0, 1),
       "Sparks": (77658539103729, 0, .5)})

for path, text in files.items():
    open(path, "wb").write(text.encode("utf-8"))
print("ok", len(files))
