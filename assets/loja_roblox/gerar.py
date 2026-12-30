"""Fotos dos passes, produtos e badges do site, montadas com os ícones do jogo. Uso: python assets/loja_roblox/gerar.py
Tudo cabe no círculo de dentro: o Roblox corta a imagem em círculo em várias telas."""
import math
import os
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
UI = os.path.join(ROOT, "assets", "ui")
OUT = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(ROOT, "tools", "video", "out", "Montserrat-Black.ttf")
S = 1024  # desenha em 1024 e salva em 512
INK = (18, 12, 32)

# arquivo: (ícone, cor clara, cor escura, texto, tamanho do ícone, texto ao lado?)
PASSES = {
    "DoubleScrap": ("icons_novos/scrap", (255, 178, 64), (206, 84, 10), "2x", 0.60),
    "DoubleGears": ("icons_novos/gear", (92, 214, 255), (18, 98, 200), "2x", 0.58),
    "LuckyDrops": ("icons_novos/LuckyDrops", (150, 240, 96), (24, 140, 52), "2x", 0.70, 0.12),
    "QuickSkill": ("icons_novos/QuickSkill", (255, 226, 84), (238, 138, 0), "", 0.68),
    "Sprint": ("icons_novos/TurboWind", (120, 236, 236), (0, 128, 168), "", 0.74),
    "VIP": ("icons_novos/crown", (198, 122, 255), (92, 26, 190), "VIP", 0.60),
    "AutoOpen": ("icons_novos/chest", (255, 132, 170), (200, 30, 92), "AUTO", 0.60),
    "FastEvolve": ("icons_tornado/tornado", (255, 214, 92), (222, 112, 0), "FAST", 0.62),
    "CandySwirl": ("hud/SkinCandySwirl", (255, 160, 214), (206, 40, 128), "", 0.76),
    "GalaxyDragon": ("hud/SkinGalaxyDragon", (168, 112, 255), (40, 16, 108), "", 0.76),
}
GOLD, SILVER, BRONZE, VIOLET = (
    ((255, 228, 110), (214, 138, 12)),
    ((236, 242, 252), (128, 144, 176)),
    ((244, 178, 122), (158, 84, 38)),
    ((226, 160, 255), (124, 44, 214)),
)
# arquivo: (ícone, cor clara, cor escura, texto, tamanho, aro)
BADGES = {
    "01_Welcome": ("icons_tornado/breeze_centro", (150, 226, 255), (40, 122, 206), "", 0.62, BRONZE),
    "02_FirstDestruction": ("hud/QuestDestroy", (255, 196, 92), (226, 92, 20), "", 0.52, BRONZE),
    "03_Tornado": ("icons_tornado/tornado", (190, 214, 240), (72, 98, 150), "", 0.62, SILVER),
    "04_FirstRebirth": ("icons_novos/rebirth", (206, 255, 150), (40, 150, 70), "", 0.56, SILVER),
    "05_FirstTakedown": ("icons_novos/skull", (255, 128, 112), (168, 22, 40), "", 0.54, SILVER),
    "06_Hurricane": ("icons_tornado/hurricane", (112, 186, 255), (22, 58, 156), "", 0.64, SILVER),
    "07_VoidStorm": ("icons_tornado/void_storm", (206, 150, 255), (58, 18, 120), "", 0.64, GOLD),
    "08_Rebirth5": ("icons_novos/rebirth", (255, 214, 110), (222, 120, 0), "5", 0.58, GOLD),
    "09_MagmaTitan": ("icons_tornado/magma_titan", (255, 206, 96), (196, 40, 10), "", 0.62, GOLD),
    "10_Rebirth10": ("icons_novos/rebirth", (150, 255, 226), (0, 128, 128), "10", 0.58, VIOLET),
}

ORANGE, BLUE, GREEN, YELLOW, CYAN, PURPLE, PINK, RED = (
    ((255, 178, 64), (206, 84, 10)),
    ((92, 214, 255), (18, 98, 200)),
    ((150, 240, 96), (24, 140, 52)),
    ((255, 226, 84), (238, 138, 0)),
    ((120, 236, 236), (0, 128, 168)),
    ((198, 122, 255), (92, 26, 190)),
    ((255, 132, 170), (200, 30, 92)),
    ((255, 128, 112), (168, 22, 40)),
)
XP = "icons_novos/XpBuff2"
# chave do ProductConfig: (ícone, cores, texto, tamanho do ícone)
PRODUCTS = {
    "WindSlot": ("icons_novos/SlotPlus", BLUE, "+1", 0.58),
    "WindSlotPack": ("icons_novos/SlotPlus", PURPLE, "#2", 0.58),
    "OpCrate1": ("icons_novos/chest", RED, "OP", 0.60),
    "OpCrate3": ("icons_novos/chest", PURPLE, "3x OP", 0.60),
    "OpCrate10": ("crates_3d/OP", ORANGE, "10x OP", 0.60),
    "Revive": ("icons_approved/Heart", RED, "REVIVE", 0.54),
    "ReviveEvolve": ("icons_approved/Heart", PURPLE, "+EVOLVE", 0.54),
    "AdminXp": (XP, PURPLE, "5x ALL", 0.56),
    "AdminScrap": ("icons_novos/ScrapBig", ORANGE, "5x ALL", 0.58),
    "AdminCow": ("icons_novos/cow", GREEN, "PARTY", 0.58),
    "AdminShark": ("icons_novos/shark", BLUE, "ATTACK", 0.62),
    "AdminMeteor": ("icons_novos/MeteorStorm", RED, "STORM", 0.58),
    "AdminParty": ("icons_approved/approved_round2/SharkCowParty", PINK, "PARTY", 0.60),
    "Starter": ("icons_novos/StarterPack", CYAN, "", 0.70),
    "XpBoost": (XP, YELLOW, "2x", 0.58),
    "AllGifts": ("icons_novos/FreeGifts", GREEN, "ALL", 0.58),
    "SkipRebirth": ("icons_approved/Rebirth", BLUE, "SKIP", 0.56),
    "GoalReroll": ("icons_novos/rebirth_setas", CYAN, "NEW", 0.56),
    "BuffXp15": ("hud/BuffXp2", GREEN, "15s", 0.56),
    "BuffXp30x15": ("hud/BuffXp15", YELLOW, "30s", 0.56),
    "BuffXp30": ("hud/BuffXp2", PURPLE, "30s", 0.56),
    "BuffBuild30": ("hud/BuffBuild", RED, "30s", 0.56),
    "Storm": ("hud/BuffStorm", PURPLE, "", 0.68),
    "BuffXp3x60": ("icons_novos/xp_boost", BLUE, "3x", 0.56),
}
for n, colors in ((2, GREEN), (3, BLUE), (5, CYAN), (8, ORANGE), (12, PINK), (15, PURPLE)):
    PRODUCTS[f"SkipEvolve{n}"] = ("icons_approved/approved_round3/QuestEvolve", colors, "SKIP", 0.56)
for n, colors in ((2, GREEN), (3, BLUE), (5, PURPLE), (8, PINK), (12, ORANGE), (20, RED)):
    PRODUCTS[f"Forever{n}"] = (XP, colors, f"{n}x", 0.58)
for n, art in ((3000, "ScrapSmall"), (10000, "ScrapSmall"), (25000, "ScrapBig"), (70000, "ScrapBig")):
    PRODUCTS[f"Scrap{n}"] = ("icons_novos/" + art, ORANGE, f"{n // 1000}K", 0.60)
for n in (40, 150, 400, 1200):
    PRODUCTS[f"Gears{n}"] = (f"packs/Gears_{n}", BLUE, f"{n:,}", 0.60)


def background(light, dark):
    """Degradê do centro para a borda com raios suaves."""
    mask = Image.radial_gradient("L").resize((int(S * 1.42),) * 2, Image.BICUBIC)
    off = (mask.width - S) // 2
    mask = mask.crop((off, off, off + S, off + S))
    img = Image.composite(Image.new("RGB", (S, S), dark), Image.new("RGB", (S, S), light), mask)
    rays = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(rays)
    for i in range(12):
        a = math.radians(i * 30 + 8)
        b = a + math.radians(14)
        d.polygon([(S / 2, S / 2)] + [(S / 2 + S * math.cos(k), S / 2 + S * math.sin(k)) for k in (a, b)], fill=46)
    return Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), img, rays.filter(ImageFilter.GaussianBlur(3)))


def icon(path, size):
    im = Image.open(os.path.join(UI, path + ".png")).convert("RGBA")
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox())
    k = size * S / max(im.size)
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


def place(img, im, cx, cy):
    """Ícone com contorno branco, brilho e sombra."""
    a = Image.new("L", (S, S), 0)
    a.paste(im.getchannel("A"), (round(cx - im.width / 2), round(cy - im.height / 2)))
    shadow = ImageChops.offset(a, 0, 26).filter(ImageFilter.GaussianBlur(16)).point(lambda v: int(v * 0.5))
    img.paste(INK, (0, 0), shadow)
    white = a.filter(ImageFilter.GaussianBlur(7)).point(lambda v: min(255, v * 6))
    img.paste((255, 255, 255), (0, 0), white)
    img.paste(im, (round(cx - im.width / 2), round(cy - im.height / 2)), im)


def write(img, text, cx, cy, size):
    while ImageFont.truetype(FONT, size).getlength(text) > S * 0.62:
        size -= 6
    font = ImageFont.truetype(FONT, size)
    d = ImageDraw.Draw(img)
    d.text((cx, cy + 12), text, font=font, anchor="mm", fill=INK, stroke_width=size // 8, stroke_fill=INK)
    d.text((cx, cy), text, font=font, anchor="mm", fill=(255, 236, 72), stroke_width=size // 8, stroke_fill=INK)


def ring(img, colors):
    d = ImageDraw.Draw(img)
    d.ellipse((14, 14, S - 14, S - 14), outline=INK, width=84)
    grad = Image.linear_gradient("L").resize((S, S))
    metal = Image.composite(Image.new("RGB", (S, S), colors[1]), Image.new("RGB", (S, S), colors[0]), grad)
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse((28, 28, S - 28, S - 28), outline=255, width=54)
    img.paste(metal, (0, 0), m)
    d.arc((40, 40, S - 40, S - 40), 200, 262, fill=(255, 255, 255), width=12)


def make(spec, medal=None):
    path, light, dark, text, size = spec[:5]
    img = background(light, dark)
    if medal:
        ring(img, medal)
    side = spec[5] if len(spec) > 5 and not medal else 0  # ícone para a esquerda e texto para a direita
    lift = 0.07 if text and not side else 0
    place(img, icon(path, size), S * (0.5 - side), S * (0.5 - lift))
    if text:
        write(img, text, S * (0.5 + side * 1.6), S * (0.5 if side else 0.76), 250 if len(text) <= 2 else 200 if len(text) == 3 else 170)
    return img.resize((512, 512), Image.LANCZOS)


def gift(img):
    """Mesma foto, com a caixa de presente no canto: é o produto que vai para outra pessoa."""
    big = img.resize((S, S), Image.LANCZOS)
    place(big, icon("gifts/Gift1", 0.32), S * 0.74, S * 0.27)
    return big.resize((512, 512), Image.LANCZOS)


def sheet(images, cols, path):
    rows = -(-len(images) // cols)
    out = Image.new("RGB", (cols * 270 + 10, rows * 300 + 10), (32, 34, 40))
    d, font = ImageDraw.Draw(out), ImageFont.truetype(FONT, 17)
    for i, (name, img, circle) in enumerate(images):
        x, y = 10 + (i % cols) * 270, 10 + (i // cols) * 300
        mask = Image.new("L", (512, 512), 0)
        md = ImageDraw.Draw(mask)
        md.ellipse((0, 0, 511, 511), fill=255) if circle else md.rounded_rectangle((0, 0, 511, 511), 60, fill=255)
        out.paste(img.resize((256, 256), Image.LANCZOS), (x, y), mask.resize((256, 256), Image.LANCZOS))
        d.text((x + 128, y + 274), name, font=font, anchor="mm", fill="white")
    out.save(path)


if __name__ == "__main__":
    done, products = [], []

    def product(key, img):
        img.save(os.path.join(OUT, "produtos", key + ".png"))
        products.append((key, img, False))

    for key, (path, colors, text, size) in PRODUCTS.items():
        img = make((path, *colors, text, size))
        product(key, img)
        if key == "Starter" or key.startswith(("Forever", "Scrap", "Gears")):
            product("Gift_" + key, gift(img))
    for name, spec in PASSES.items():
        img = make(spec)
        product("Gift_" + {"Sprint": "TurboWind", "AutoOpen": "AutoCrate"}.get(name, name), gift(img))
        img.save(os.path.join(OUT, "passes", name + ".png"))
        done.append((name, img, False))
    sheet(products, 10, os.path.join(OUT, "folha_produtos.png"))
    sheet(done, 4, os.path.join(OUT, "folha_passes.png"))
    done = []
    for name, spec in BADGES.items():
        img = make(spec, spec[5])
        img.save(os.path.join(OUT, "badges", name + ".png"))
        done.append((name[3:], img, True))
    sheet(done, 5, os.path.join(OUT, "folha_badges.png"))
