"""Três cenários do mapa que ainda não tinham capa: AIRPORT, MEGA PORT e DOWNTOWN.
blender -b --factory-startup -P cenas_novas.py -- <cena> <saida.png> [largura] [amostras]   (gera também <saida>_id.png)"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "cinco_apostas"))
import kit
from cenas_ref import *
kit.FORMAS.update({"reef": "Reefbreaker/Reefbreaker.glb", "fang": "ObsidianFang/ObsidianFang.glb"})
CORES = ["#e3262d", "#1f6fe0", "#ff8a1f", "#ffc928", "#22a65a"]


def container(loc, rot, cor, c=13, grupo="Hero_Cont"):
    """Container do porto: caixa com nervuras e portas."""
    base = Matrix.Translation(loc) @ Euler([math.radians(v) for v in rot]).to_matrix().to_4x4(); m, e = mat("cont" + cor, cor), mat("contb", "#f4f1ea")
    a = c * .42; p = [((0, 0, 0), (c, a, a), m)]
    p += [((-c / 2 + c * (i + .5) / 9, 0, 0), (c / 22, a * 1.07, a * 1.01), m) for i in range(9)]
    p += [((s * c / 2, 0, z * a / 2), (c * .03, a * 1.1, a * .09), e) for s in (-1, 1) for z in (-1, 1)]
    for l, d, mt in p: cubo(grupo, (0, 0, 0), d, mt).matrix_world = base @ Matrix.Translation(l)


def aeroporto():
    """AIRPORT: você puxa pelo rabo o avião que tenta decolar."""
    dia(); chao(); nuvem(-150, 330, 118, 20, 3); nuvem(90, 340, 150, 15, 6)
    cubo("Pista", (0, 1200, .1), (56, 3000, .4), mat("pista", "#6d707d"))
    for x in (-25, 25): cubo("Borda", (x, 1200, .35), (1, 3000, .2), mat("faixa4", "#ffffff"))
    for k in range(30): cubo("Faixa", (0, -60 + k * 26, .35), (2.2, 14, .2), mat("faixa4", "#ffffff"))
    por("ControlTower", (-64, 110, 0), 58, (0, 0, 20)); por("Hangar", (-96, 96, 0), 24, (0, 0, 30)); por("Hangar", (88, 120, 0), 24, (0, 0, -30)); por("Plane", (66, 74, 0), 12, (0, 0, -60))
    por("dust", (-15, 10, 0), 43, (0, 0, 40), "Hero"); por("Plane", (15, -14, 16), esc=1.15, rot=(-14, -24, -62), grupo="Hero")
    luz((0, -60, 40), 18000, "#ffffff", 8); cacos((-14, 4, 1), (8, 6, 2), 40, ["#8b5a3c", "#c98a2b", "#5f616e"], (.8, 2.6), 5); cacos((-4, -8, 20), (22, 7, 14), 16, ["#c98a2b", "#8b5a3c", "#6d707d"], (.7, 1.8), 4)
    camera((0, -84, 13), (0, 0, 21), 36)


def porto():
    """MEGA PORT: você sai do mar e leva containers e até o tubarão."""
    ceu("#ff4f8b", "#ffd08a", .5); sol((52, -18, 34), 3.6, "#ffe9cc"); cubo("Mar", (0, 0, -1), (6000, 6000, 2), mat("mar", "#1599d6", 0, .25)).visible_diffuse = False
    cubo("Doca", (62, 60, 1), (64, 300, 5), mat("doca", "#b9bcc6")); cubo("Beira", (30.5, 60, 3.2), (2, 300, 1.6), mat("beira", "#ffc928"))
    for i in range(3): por("Crane", (62, 60 + i * 60, 3.5), 46, (0, 0, 90))
    for i in range(9): container((44 + i % 3 * 14, 14 + i // 3 * 10, 6.5 + (i % 2) * 5.6), (0, 0, 0), CORES[i % 5], 13, "Pilha")
    por("Warehouse", (-90, 190, 0), 30, (0, 0, 40)); cubo("Costa", (-150, 230, 0), (180, 120, 5), mat("doca", "#b9bcc6"))
    por("reef", (-1, 12, -3), 44, (0, 0, 20), "Hero"); por("Shark", (-19.5, -20, 8), 8.6, (0, -28, 14), "Hero")
    container((17, -24, 7), (18, -24, 24), CORES[0], 12, "Hero_ContA"); container((-24, 0, 29), (20, 30, -20), CORES[2], 12, "Hero_ContB"); container((2, -22, 26), (-16, 14, 12), CORES[3], 9, "Hero_ContC")
    luz((0, -60, 40), 18000, "#ffffff", 8); cacos((0, -8, 12), (24, 8, 12), 26, ["#eafcff", "#7fe0ff"], (.4, 1.1), 4); camera((0, -84, 13), (0, 0, 21), 36)


def centro():
    """DOWNTOWN: você enche a avenida e quebra um arranha-céu ao meio."""
    ceu("#ff7a1f", "#ffe59a", .5); sol((46, -14, 30), 3.4, "#ffe2b8"); chao("#a9adb8"); rua(-200, 26)
    for lado in (-1, 1):
        cubo("Quadra", (lado * 116, 500, .7), (190, 1200, 1.4), mat("quadra", "#b4bcc9"))
        for k in range(6): por(("Hotel", "RedTower", "OfficeTower", "Hotel")[(k + (lado > 0)) % 4], (lado * (43 + k * 3), 44 + k * 34, 1.4), 62 + (k * 17) % 22, (0, 0, 0 if lado < 0 else 180))
    por("fang", (-6, 16, 0), 41, (0, 0, 20), "Hero"); luz((-5, -8, 26), 16000, "#b45cff", 6)
    d = lib("GlassTower")[1]; w, t = fatiar("GlassTower", d[2] * .42); e = 41 / d[2]; R = lambda *a: Euler([math.radians(v) for v in a]).to_matrix().to_4x4()
    objeto("Hero_Base", w).matrix_world = Matrix.Translation((24, -2, .2)) @ R(0, 0, 14) @ Matrix.Scale(e, 4)
    objeto("Hero_Topo", t).matrix_world = Matrix.Translation((22.5, -5, 4)) @ R(4, -26, 14) @ Matrix.Scale(e, 4)
    cacos((22, -8, 19.5), (6, 4, 3), 30, ["#36c6e8", "#f4f7fa", "#8b93a5"], (.9, 2.6), 8); cacos((-6, 6, 1), (9, 6, 2), 40, ["#6d4630", "#5f616e", "#3a2a55"], (.8, 2.8), 5)
    por("Bungalow", (-27, -8, 25), 10, (22, 30, 200), "Hero"); luz((0, -60, 40), 18000, "#ffffff", 8); camera((0, -84, 11), (0, 0, 21), 36)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; larg, am = int(a[2]) if len(a) > 2 else 768, int(a[3]) if len(a) > 3 else 16
    reset(); globals()[a[0]](); sai = Path(a[1]).resolve(); render(sai, larg, am)
    ids(sai.with_name(sai.stem + "_id.png"), lambda p: render(p, larg, 1, cru=True))
