# Gera as texturas finais das ruas únicas (Python do sistema, precisa de Pillow; o Python do Blender não tem).
#   python gen_texturas.py
# Saída: textura/final/*.png + textura/final/atlas.json (lido por build_ruas.py).
#
# Escolha (MeshPart só tem 1 textura): ATLAS por malha, sem textura assada por bloco.
#  - StreetAsphalt: atlas 1024 com 4 células de 512 px: rua bege, asfalto cinza (pátios), branco, amarelo.
#    Cada célula de piso tem o tile (PERIOD studs = 448 px) + 32 px de borda repetida (mip sem sangrar).
#    A malha é cortada na grade de PERIOD studs para cada quad caber numa célula; as faixas (Line) viram
#    quads recortados no piso com UV dentro da célula branca/amarela (nítidas, sem depender de resolução).
#  - StreetRunway: mesmo esquema (piso escuro, branco, amarelo). As faixas da pista vêm das Line do jogo.
#  - StreetWalk: tile da calçada sozinho (UV repete, 16 studs por tile), sem atlas.
import json, os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "textura")
OUT = os.path.join(SRC, "final")
PERIOD = 32  # studs por repetição do piso no atlas
CELL, GUT = 512, 32  # célula do atlas e borda repetida
TILE = CELL - 2 * GUT  # 448 px por PERIOD studs (14 px/stud)

COLORS = {
    "road": (196, 174, 142),  # MapConfig GardenVillage Road
    "lot": (176, 170, 160),  # Asphalt (pátios/estacionamentos)
    "runway": (84, 86, 96),  # Runway
    "walk": (236, 232, 222),  # Walk
    "white": (250, 248, 240),  # RoadLine
    "yellow": (236, 196, 70),  # faixa amarela
}


def recolor(img, target):
    """Mantém o ruído do tile e põe a média exatamente na cor do jogo."""
    img = img.convert("RGB")
    px = list(img.getdata())
    n = len(px)
    mean = [sum(p[c] for p in px) / n for c in range(3)]
    k = [target[c] / mean[c] for c in range(3)]
    return img.point(
        [min(255, round(i * k[0])) for i in range(256)]
        + [min(255, round(i * k[1])) for i in range(256)]
        + [min(255, round(i * k[2])) for i in range(256)]
    )


def floor_cell(tile16, target):
    """Tile de 16 studs (512 px) -> célula 512 px: PERIOD studs em 448 px + borda de 32 px repetida."""
    reps = PERIOD // 16
    period = Image.new("RGB", (512 * reps, 512 * reps))
    for i in range(reps):
        for j in range(reps):
            period.paste(tile16, (i * 512, j * 512))
    big = Image.new("RGB", (period.width * 3, period.height * 3))
    for i in range(3):
        for j in range(3):
            big.paste(period, (i * period.width, j * period.height))
    small = big.resize((TILE * 3, TILE * 3), Image.LANCZOS)  # redimensiona com vizinhos: continua tileável
    cell = small.crop((TILE - GUT, TILE - GUT, 2 * TILE + GUT, 2 * TILE + GUT))
    return recolor(cell, target)


def atlas(cells):
    img = Image.new("RGB", (1024, 1024), COLORS["white"])
    for (cx, cy), content in cells.items():
        if isinstance(content, tuple):
            content = Image.new("RGB", (CELL, CELL), content)
        img.paste(content, (cx * CELL, cy * CELL))
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    asfalto = Image.open(os.path.join(SRC, "asfalto_tile.png")).convert("RGB")
    assert asfalto.size == (512, 512)
    gray = asfalto.convert("L").convert("RGB")

    # célula (coluna, linha) em px de imagem (linha 0 = topo)
    asph = {(0, 0): floor_cell(asfalto, COLORS["road"]), (1, 0): floor_cell(gray, COLORS["lot"]),
            (0, 1): COLORS["white"], (1, 1): COLORS["yellow"]}
    atlas(asph).save(os.path.join(OUT, "streets_asfalto_atlas.png"), optimize=True)

    run = {(0, 0): floor_cell(gray, COLORS["runway"]), (1, 0): COLORS["white"],
           (0, 1): COLORS["yellow"], (1, 1): floor_cell(gray, COLORS["runway"])}
    atlas(run).save(os.path.join(OUT, "streets_runway_atlas.png"), optimize=True)

    walk = Image.open(os.path.join(SRC, "calcada_tile.png")).convert("RGB")
    recolor(walk, COLORS["walk"]).save(os.path.join(OUT, "streets_calcada.png"), optimize=True)

    def cell_uv(cx, cy):
        # retângulo do piso (sem a borda) em UV Blender (v para cima)
        x0, y0 = cx * CELL + GUT, cy * CELL + GUT
        return [x0 / 1024, 1 - (y0 + TILE) / 1024, (x0 + TILE) / 1024, 1 - y0 / 1024]

    def solid_uv(cx, cy):
        u, v = (cx * CELL + CELL / 2) / 1024, 1 - (cy * CELL + CELL / 2) / 1024
        return [u, v, u, v]

    meta = {
        "period": PERIOD,
        "StreetAsphalt": {"png": "streets_asfalto_atlas.png", "road": cell_uv(0, 0), "lot": cell_uv(1, 0),
                          "white": solid_uv(0, 1), "yellow": solid_uv(1, 1), "color": COLORS["road"]},
        "StreetRunway": {"png": "streets_runway_atlas.png", "runway": cell_uv(0, 0), "port": cell_uv(0, 0),
                         "white": solid_uv(1, 0), "yellow": solid_uv(0, 1), "color": COLORS["runway"]},
        "StreetWalk": {"png": "streets_calcada.png", "wrap": 16, "color": COLORS["walk"]},
    }
    with open(os.path.join(OUT, "atlas.json"), "w") as f:
        json.dump(meta, f, indent=1)
    for n in ("streets_asfalto_atlas.png", "streets_runway_atlas.png", "streets_calcada.png"):
        p = os.path.join(OUT, n)
        im = Image.open(p)
        assert im.size[0] <= 1024 and im.size[1] <= 1024
        print(n, im.size, os.path.getsize(p) // 1024, "KB")


if __name__ == "__main__":
    main()
