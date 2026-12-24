# Monta assets/skills/DE_Crate_<Id>.rbxmx com as malhas já enviadas.
# python to_rbxmx.py <Id> <mesh.json do build> <ids.json: {"Body_Blue": [id, X, Y, Z do MeshSize], ...}>
# O MeshSize tem de ser o exato do asset (LoadAsset): arredondado, o Rojo recria a peça a cada Connect e a malha some.
import base64, json, os, struct, sys

crate, mesh_file, ids_file = sys.argv[1:4]
data, ids = json.load(open(mesh_file)), json.load(open(ids_file))
assert set(data["parts"]) == set(ids), set(data["parts"]) ^ set(ids)
HERE = os.path.dirname(os.path.abspath(__file__))


def vec(name, v):
    return f'<Vector3 name="{name}">' + "".join(f"<{a}>{x:.9g}</{a}>" for a, x in zip("XYZ", v)) + "</Vector3>"


def cframe(at, turned):  # o importador do Roblox gira a malha 180 graus em Y
    s = -1 if turned else 1
    rot = (s, 0, 0, 0, 1, 0, 0, 0, s)
    names = [f"R{i}{j}" for i in range(3) for j in range(3)]
    return "".join(f"<{a}>{x:.5f}</{a}>" for a, x in zip("XYZ", at)) + "".join(f"<{n}>{x}</{n}>" for n, x in zip(names, rot))


def attributes(values):  # AttributesSerialize: Vector3 = tipo 0x11
    raw = struct.pack("<I", len(values))
    for key, v in values.items():
        raw += struct.pack("<I", len(key)) + key.encode() + b"\x11" + struct.pack("<3f", *v)
    return base64.b64encode(raw).decode()


parts = []
for name, part in data["parts"].items():
    lo, hi = ([f(v[i] for v in part["v"]) for i in range(3)] for f in (min, max))
    mesh, *size = ids[name]
    at = [(h + l) / 2 for l, h in zip(lo, hi)]
    assert all(abs(h - l - s) < 0.01 for l, h, s in zip(lo, hi, size)), (name, size)
    material = 288 if name.split("_")[1].startswith("Glow") else 272  # Neon / SmoothPlastic
    parts.append(
        f'<Item class="MeshPart"><Properties><string name="Name">{name}</string>'
        f'<Content name="MeshID"><url>rbxassetid://{mesh}</url></Content>{vec("MeshSize", size)}{vec("size", size)}'
        f'<CoordinateFrame name="CFrame">{cframe(at, True)}</CoordinateFrame>'
        f'<Color3uint8 name="Color3uint8">{0xFF000000 | int(part["color"], 16)}</Color3uint8>'
        f'<token name="Material">{material}</token><bool name="Anchored">true</bool><bool name="CanCollide">false</bool>'
        '<bool name="CanTouch">false</bool><bool name="CanQuery">false</bool><bool name="CastShadow">false</bool>'
        "</Properties></Item>"
    )
pivots = {"Hinge": data["hinge"]} | ({"Flag": data["flag"]} if data.get("flag") else {})
out = os.path.join(HERE, "..", "skills", f"DE_Crate_{crate}.rbxmx")
with open(out, "w", encoding="utf-8", newline="\n") as f:
    f.write(
        f'<roblox version="4">\n<Item class="Model"><Properties><string name="Name">DE_Crate_{crate}</string>'
        f'<BinaryString name="AttributesSerialize">{attributes(pivots)}</BinaryString>'
        f'<OptionalCoordinateFrame name="WorldPivotData"><CFrame>{cframe((0, 0, 0), False)}</CFrame></OptionalCoordinateFrame>'
        "</Properties>\n" + "\n".join(parts) + "\n</Item>\n</roblox>\n"
    )
print(os.path.normpath(out), len(parts))
print('Agora rode tools/consertar_malhas_caixas.luau no Studio (Edit) e salve o place.')
