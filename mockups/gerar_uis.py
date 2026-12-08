# Gera mockups/uis-disaster-evolution.html (desenho de todas as telas, imagens embutidas).
import base64, glob, io, os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\ui"
SHOP = r"C:\Users\WIN11-~1\AppData\Local\Temp\claude\f47c532e2d6bd03f\6df6265f-4a1d-448d-a529-8931d8a49c21\scratchpad\icons"
IMG = {}
for folder, prefix in ((ASSETS + r"\icons_novos", ""), (ASSETS + r"\icons_tornado", "f_"), (SHOP, "s_")):
    for f in glob.glob(folder + r"\[a-z]*.png"):
        im = Image.open(f).convert("RGBA")
        im.thumbnail((192, 192), Image.LANCZOS)
        b = io.BytesIO()
        im.save(b, "PNG", optimize=True)
        IMG[prefix + os.path.basename(f)[:-4]] = "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


def b64(im):
    b = io.BytesIO()
    im.save(b, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()


for n in ("Heart", "HpTrack", "HpFill"):
    IMG["h_" + n] = b64(Image.open(ASSETS + rf"\hud\{n}.png").convert("RGBA"))
# breeze: a folha puxa o recorte; centraliza pelo centro de massa (o funil)
im = Image.open(ASSETS + r"\icons_tornado\breeze.png").convert("RGBA").resize((192, 192), Image.LANCZOS)
a = im.getchannel("A").load()
pts = [(x, y, a[x, y]) for y in range(192) for x in range(192) if a[x, y] > 20]
tot = sum(v for _, _, v in pts)
cx = sum(x * v for x, _, v in pts) / tot
cy = sum(y * v for _, y, v in pts) / tot
canvas = Image.new("RGBA", (192, 192), (0, 0, 0, 0))
small = im.resize((178, 178), Image.LANCZOS)
canvas.paste(small, (round(96 - cx * 178 / 192), round(96 - cy * 178 / 192)), small)
IMG["f_breeze"] = b64(canvas)

# estilo do print aprovado (botão REBIRTH): lábio 3D, borda em gradiente, studs quadrados, 2 brilhos retos
THEMES = {
    "orange": ("#FFD826", "#FF7E00", "#FFF6B8", "#FF3D00", "#8A3200"),
    "navy": ("#2B50A4", "#101C4A", "#8FC4FF", "#1B2F70", "#070E2A"),
    "cyan": ("#7BF8FF", "#0A8FD8", "#E0FFFF", "#0A6BB0", "#06487A"),
    "red": ("#FF6A6A", "#D8101C", "#FFD0D0", "#A00010", "#580006"),
    "green": ("#9CFF3A", "#16B53A", "#EAFFC9", "#0E8A28", "#0A5A1E"),
    "purple": ("#E45CFF", "#8A18D8", "#F8D0FF", "#6410A8", "#3E0868"),
    "gray": ("#AAB3C8", "#5A637C", "#E4E8F2", "#454C62", "#2A2F40"),
}
UID = [0]


def slab(x, y, w, h, color, inner="", r=16, cls="", mark="", bumpy=False):
    top, bottom, e1, e2, lipc = THEMES[color]
    UID[0] += 1
    u = f"s{UID[0]}"
    lip = 8 if h >= 44 else 5
    fh = h - lip
    g1, g2 = min(22, w * 0.09), min(40, w * 0.12)
    dx = fh * 0.45 if h < 120 else 40
    r = min(r, h / 2)
    wm = ""
    if mark and mark in IMG:
        side = fh * (1.4 if bumpy else 1.25)
        wm = f'<image href="{IMG[mark]}" x="{w / 2 - side / 2 if bumpy else w * 0.56}" y="{fh / 2 - side / 2}" width="{side}" height="{side}" opacity="{.45 if bumpy else .22}"/>'
    stud = ('<rect x="5" y="5" width="12" height="12" rx="2" fill="#fff" fill-opacity=".1" stroke="#fff" stroke-opacity=".18"/>')
    glints = f"M{w * 0.13} 0h{g1}l{-dx} {fh}h{-g1}zM{w * 0.86} 0h{g2}l{-dx} {fh}h{-g2}z"
    gop = 0 if bumpy else (0.33 if h < 120 else 0.08)
    svg = (f'<svg width="{w}" height="{h}"><defs><linearGradient id="{u}f" x1="0" y1="0" x2="0" y2="1"><stop stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>'
           f'<linearGradient id="{u}e" x1="0" y1="0" x2="0" y2="1"><stop stop-color="{e1}"/><stop offset="1" stop-color="{e2}"/></linearGradient>'
           f'<pattern id="{u}p" width="22" height="22" patternUnits="userSpaceOnUse">{stud}</pattern>'
           f'<clipPath id="{u}c"><rect x="3" y="3" width="{w - 6}" height="{fh - 3}" rx="{max(2, r - 3)}"/></clipPath></defs>'
           f'<rect width="{w}" height="{h}" rx="{r}" fill="{lipc}" stroke="#000" stroke-width="8" paint-order="stroke"/>'
           f'<rect x="1.5" y="1.5" width="{w - 3}" height="{fh}" rx="{max(2, r - 1)}" fill="url(#{u}f)" stroke="url(#{u}e)" stroke-width="3"/>'
           f'<g clip-path="url(#{u}c)"><rect width="{w}" height="{fh}" fill="url(#{u}p)"/>'
           f'<path d="{glints}" fill="#fff" opacity="{gop}"/>{wm}</g></svg>')
    return f'<div class="sl {cls}" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px">{svg}{inner}</div>'


def sbtn(x, y, w, h, color, label="", size=20, inner="", r=14, mark="", bumpy=False):
    return slab(x, y, w, h, color, inner + (t(w / 2, (h - 6) / 2 + 1, label, size) if label else ""), r, "k", mark, bumpy)


def keycap(x, y, w, h, inner):
    return slab(x, y, w, h, "navy", inner, 9)


def rkey(x, y, s):
    # tecla reta, nas cores do botão: lábio laranja escuro, face dourada, contorno preto e R branco como o texto
    svg = (f'<svg width="{s}" height="{s}" viewBox="0 0 40 40" style="overflow:visible"><defs><linearGradient id="rk{x}{y:.0f}" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#FFB300"/><stop offset="1" stop-color="#E85D00"/></linearGradient></defs>'
           '<rect x="2" y="2" width="36" height="36" rx="10" fill="#8A3200" stroke="#000" stroke-width="8" paint-order="stroke"/>'
           f'<rect x="3.5" y="3.5" width="33" height="29" rx="9" fill="url(#rk{x}{y:.0f})" stroke="#FFF6B8" stroke-width="3"/>'
           '<path d="M9 14q0-5 6-5" fill="none" stroke="#fff" stroke-opacity=".8" stroke-width="3" stroke-linecap="round"/>'
           '<text x="20" y="19" font-size="22" text-anchor="middle" dominant-baseline="central" fill="#fff" stroke="#000" stroke-width="5" stroke-linejoin="round" paint-order="stroke" font-family="Montserrat,Arial Black" font-weight="900">R</text></svg>')
    return f'<div style="position:absolute;left:{x}px;top:{y}px;width:{s}px;height:{s}px;z-index:3">{svg}</div>'


def rbtn(x, y, w, h, size):
    fh = h - 8
    html = sbtn(x, y, w, h, "orange", "", size, rkey(14, (fh - (h - 14)) / 2 + 1, h - 14) + t(w / 2, fh / 2 + 1, "REBIRTH!", size)
                + i("rebirth_setas", w - 38, fh / 2, h * 0.92), 16, "f_tornado", True)
    return html


def box(x, y, w, h, color, inner="", cls="", style=""):
    return f'<div class="b {color} {cls}" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;{style}">{inner}</div>'


def t(x, y, text, size=18, align="c", color="#fff", w=0):
    tr = {"c": "-50%,-50%", "l": "0,-50%", "r": "-100%,-50%"}[align]
    width = f"width:{w}px;white-space:normal;text-align:center;" if w else ""
    return f'<span class="t" style="left:{x}px;top:{y}px;font-size:{size}px;color:{color};transform:translate({tr});{width}">{text}</span>'


def i(name, x, y, s, extra=""):
    if name not in IMG:
        return ""
    return f'<img src="{IMG[name]}" style="left:{x - s / 2}px;top:{y - s / 2}px;width:{s}px;height:{s}px;{extra}">'


def btn(x, y, w, h, color, label="", size=20, extra="", radius=14):
    return box(x, y, w, h, color, extra + (t(w / 2, h / 2 - 2, label, size) if label else ""), "k", f"border-radius:{radius}px")


def rays(x, y, s, op=0.5):
    return f'<div class="rays" style="left:{x - s / 2}px;top:{y - s / 2}px;width:{s}px;height:{s}px;opacity:{op}"></div>'


def ring(x, y, d, color, form, locked=False):
    bd = 7  # contorno mais grosso
    mid = d / 2 - bd
    inner = rays(mid, mid, d - 18, 0.25) + i(form, mid, mid, d - 18, "filter:brightness(0);" if locked else "")
    return box(x - d / 2, y - d / 2, d, d, color, inner, "ring", "border-radius:50%")


screens = []


def screen(title, h, body, bg="sky", w=640):
    n = len(screens) + 1
    screens.append(f'<h2>{n}. {title}</h2><div class="wrap" style="max-width:{w}px"><div class="stage {bg}" data-w="{w}" style="height:{h}px;width:{w}px">{body}</div></div>')


# 1 HUD
b = slab(108, 14, 424, 100, "navy", "", 40, "", "", True)
b += t(170, 36, "TYPHOON", 18, "l") + t(470, 36, "LVL 22", 18, "r")
b += box(160, 50, 320, 30, "dark", '<div class="fill cyan" style="width:100%"></div>' + t(156, 11, "XP 3.7M/2.4M", 20), "", "border-radius:15px")
b += i("xp_boost", 232, 96, 26) + t(250, 96, "XP 9x", 13, "l") + t(318, 96, "|", 13) + t(342, 96, "REBIRTH NOW!", 12, "l", "#FFE45A")
b += ring(106, 62, 96, "cyan", "f_typhoon") + ring(534, 62, 96, "orange", "f_firenado", True)
b += rbtn(170, 124, 300, 58, 27)
screen("Barra de XP e botão de rebirth", 196, b)

# 2 formas
names = ["breeze", "dust_devil", "tornado", "supertornado", "hurricane", "typhoon", "firenado", "void_storm"]
b = ""
for k, n in enumerate(names):
    x, y = 88 + (k % 4) * 155, 70 + (k // 4) * 150
    b += ring(x, y, 104, "navy", "f_" + n) + t(x, y + 66, n.replace("_", " ").upper(), 13)
screen("Ícones das formas (círculos da barra)", 306, b)

# 3 rebirth
b = slab(120, 14, 400, 432, "navy", "", 26)
b += slab(140, 30, 300, 52, "orange", i("rebirth_setas", 38, 22, 68) + t(80, 23, "REBIRTH", 26, "l"), 16, "", "f_tornado")
b += sbtn(452, 30, 50, 52, "red", "X", 24)
for k, (c, tx, ic) in enumerate((("purple", "REBIRTHS 1 → 2", "rebirth_setas"), ("cyan", "XP BONUS +9x → +11x", "xp_boost"), ("red", "DAMAGE 1.1x → 1.2x", "skill"), ("green", "MAX LEVEL 22 → 26", "star"), ("orange", "NEW FORM UNLOCKED", "f_firenado"), ("gray", "GEARS +25", "gear"))):
    b += slab(140, 98 + k * 44, 362, 36, c, i(ic, 24, 15, 34) + t(181, 16, tx, 17), 12)
b += t(321, 373, "BACK TO LEVEL 1 - BONUSES STAY", 13, "c", "#FFE45A")
b += rbtn(170, 387, 300, 48, 24)
screen("Janela de rebirth", 462, b)

# 4 lateral
b = i("gear", 46, 40, 56) + t(80, 41, "125", 32, "l") + i("scrap", 46, 102, 56) + t(80, 103, "3,480", 32, "l")
b += btn(250, 20, 124, 124, "cyan", "", 20, rays(58, 52, 108, 0.35) + i("chest", 58, 50, 86) + t(58, 100, "OBJECTS", 19), 22)
b += btn(450, 20, 124, 124, "gray", "", 20, i("chest", 58, 50, 86, "filter:grayscale(.7);") + i("lock_closed", 96, 22, 40) + t(58, 100, "OBJECTS", 19), 22)
screen("Moedas e botão OBJECTS (liberado / bloqueado)", 164, b)

# 5 objects
objs = [("car", "CAR ★★★", "+Speed · pieces 0/4", "red", "REMOVE"), ("cone", "CONE ★★", "+XP · pieces 1/3", "green", "EQUIP"), ("mailbox", "MAILBOX ★★", "Scrap every 10 kills", "green", "EQUIP"), ("barrel", "BARREL ★", "Explodes buildings", "green", "EQUIP"), ("hydrant", "HYDRANT", "pieces 0/3", "orange", "BUY 120"), ("truck", "TRUCK", "pieces 1/6", "orange", "BUY 300"), ("ice_cream", "ICE CREAM", "pieces 0/5", "gray", "BUY 500"), ("food_cart", "FOOD CART", "pieces 0/5", "gray", "BUY 500"), ("plane", "PLANE", "Event item", "gray", "EVENT"), ("cow", "COW", "Drop only", "gray", "LOCKED"), ("ufo", "UFO", "Exclusive", "gray", "LOCKED"), ("shark", "SHARK", "Exclusive", "gray", "LOCKED")]
rows = ""
for k, (ic, name, sub, c, act) in enumerate(objs):
    r = i(ic, 36, 29, 58) + t(74, 20, name, 19, "l") + t(74, 44, sub, 12, "l", "#BFE6FF")
    if c in ("green", "red"):
        r += sbtn(294, 8, 78, 46, "orange", "", 14, t(30, 12, "+1", 14) + i("star", 54, 12, 22) + i("gear", 24, 29, 18) + t(46, 29, "20", 13), 11)
    r += sbtn(378, 8, 108, 46, c, act, 16, "", 12)
    rows += slab(6, 6 + k * 74, 494, 62, "navy", r, 16)
b = slab(20, 14, 680, 466, "navy", "", 26)
b += slab(38, 30, 586, 58, "orange", i("chest", 36, 26, 56) + t(72, 26, "OBJECTS", 30, "l") + i("scrap", 406, 26, 36) + t(426, 26, "16127", 18, "l") + t(570, 26, "SLOTS 1/3", 16, "r"), 16)
b += sbtn(634, 32, 48, 54, "red", "X", 24)
b += f'<div class="list" style="left:32px;top:100px;width:524px;height:362px">{rows}</div>'
for k, (c, ic) in enumerate((("orange", "car"), ("gray", ""), ("gray", "lock_closed"))):
    b += sbtn(570, 106 + k * 119, 108, 108, c, "", 12, (i(ic, 54, 44, 70) if ic else "") + t(54, 87, f"SLOT {k + 1}", 14), 16)
screen("Janela OBJECTS (role a lista)", 498, b, "sky", 720)

# 6 combate PC
b = ""
for k, (name, color, ic, cap) in enumerate((("SKILL", "purple", "skill", t(23, 18, "Q", 20)), ("ATTACK", "cyan", "blast", i("attack_mouse", 23, 18, 34)))):
    b += sbtn(180, 22 + k * 78, 280, 60, color, "", 24, keycap(14, 7, 46, 40, cap) + t(142, 27, name, 25) + i(ic, 242, 26, 50), 16)
screen("Controles no PC", 184, b)

# 7 combate celular
b = ""
for name, x, ic, cd in (("SKILL", 250, "skill", True), ("BLAST", 390, "blast", False)):
    b += btn(x - 48, 24, 96, 96, "cyan", "", 20, rays(44, 44, 84, 0.25) + i(ic, 44, 42, 70, "filter:brightness(.45);" if cd else "") + (t(44, 42, "3", 30) if cd else ""), 48) + t(x, 138, name, 18)
screen("Controles no celular", 162, b)

# 8 vida
k = 0.7
ox, oy = 320 - 333 * k, 18


def part(name, x, y, w, h, z=2):
    return f'<img src="{IMG["h_" + name]}" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;object-fit:fill;z-index:{z}">'


b = part("HpTrack", ox + 62 * k, oy + 13 * k, 604 * k, 62 * k)
b += f'<div style="position:absolute;left:{ox + 71.5 * k}px;top:{oy + 22.5 * k}px;width:{585 * k * 0.78}px;height:{43 * k}px;overflow:hidden;z-index:2">{part("HpFill", 0, 0, 585 * k, 43 * k)}</div>'
b += part("Heart", ox, oy, 92 * k, 84 * k, 3) + t(ox + 365 * k, oy + 42 * k, "HP 1730/2219", 22)
b += slab(190, 100, 260, 46, "navy", i("crown", 20, 17, 54) + t(60, 20, "RIVAL", 19, "l") + slab(168, 7, 80, 26, "orange", t(40, 11, "LV 24", 13), 9), 16)
screen("Vida (a atual) e líder do servidor", 166, b)

# 9 morte
b = slab(110, 40, 420, 138, "navy", "", 22) + slab(128, 56, 384, 50, "red", t(196, 22, "DESTROYED BY RIVAL (LV 24)", 19), 14)
b += t(320, 126, "You were 82% of the way to LV 23!", 17) + box(160, 142, 320, 18, "dark", '<div class="fill orange" style="width:82%"></div>', "", "border-radius:9px")
b += i("skull", 118, 40, 74)
screen("Tela de morte", 202, b, "night")

# 10 alvo e avisos
b = t(170, 28, "BUILDING", 18) + box(60, 46, 220, 30, "dark", '<div class="fill green" style="width:64%"></div>' + t(106, 11, "640 / 1,000", 15), "", "border-radius:12px")
b += box(340, 34, 260, 56, "orange", i("gear", 30, 24, 38) + t(146, 24, "NOT ENOUGH GEARS", 15)) + i("xp_boost", 110, 118, 34) + t(132, 118, "+250 XP", 28, "l", "#7BF8FF") + t(470, 118, "COMBO x5", 28, "c", "#FFE45A")
screen("Barra de vida do alvo, avisos e combo", 146, b)

# 11 diária
b = slab(30, 14, 580, 252, "navy", "", 26) + slab(48, 30, 486, 54, "orange", i("gift", 36, 23, 48) + t(243, 24, "DAILY REWARD", 25), 16)
b += sbtn(546, 30, 48, 54, "red", "X", 24)
prizes = ["scrap", "gear", "scrap", "gear", "star", "gift", "chest"]
for d, ic in enumerate(prizes):
    c = "green" if d < 2 else "orange" if d == 2 else "gray"
    b += sbtn(46 + d * 80, 100, 68, 96, c, "", 12, (rays(34, 44, 60, 0.5) if d == 2 else "") + t(34, 13, f"DAY {d + 1}", 11) + i(ic, 34, 44, 46) + t(34, 76, "GOT" if d < 2 else "TODAY" if d == 2 else "LOCK", 12), 12)
b += sbtn(190, 208, 260, 48, "green", "CLAIM", 23, "", 16, "gift")
screen("Recompensa diária", 282, b)

CSS = """
*{box-sizing:border-box}body{margin:0;padding:16px;background:#14161d;color:#fff;font-family:Montserrat,'Arial Black',sans-serif;font-weight:900}
h2{font-size:15px;color:#aeb6c8;margin:22px auto 8px;max-width:640px}.wrap{max-width:640px;margin:0 auto}
.stage{position:relative;width:640px;border-radius:12px;overflow:hidden}.sky{background:linear-gradient(#3fa9f5,#a9ddfb)}.night{background:linear-gradient(#2a3350,#59648a)}
.b,.t,img,.rays,.list,.heart{position:absolute}
.b{border:4px solid #000;border-radius:14px;--a:#2b50a4;--z:#101c4a;--l:#070e2a;--e:#8fc4ff;
background:repeating-linear-gradient(90deg,transparent 0 6px,rgba(255,255,255,.08) 6px 18px,transparent 18px 22px),linear-gradient(var(--a),var(--z));box-shadow:inset 0 0 0 2px var(--e),inset 0 -7px 0 var(--l)}
.b::after{content:'';position:absolute;inset:0;border-radius:inherit;pointer-events:none;background:linear-gradient(115deg,transparent 9%,rgba(255,255,255,.22) 13% 17%,transparent 21% 78%,rgba(255,255,255,.14) 83%,transparent 89%)}
.cyan{--a:#7bf8ff;--z:#0a8fd8;--l:#06487a;--e:#d8ffff}.orange{--a:#ffd826;--z:#ff7e00;--l:#8a3200;--e:#fff3b0}.red{--a:#ff6a6a;--z:#d8101c;--l:#580006;--e:#ffc9c9}
.green{--a:#9cff3a;--z:#16b53a;--l:#0a5a1e;--e:#e2ffc4}.purple{--a:#e06aff;--z:#8a18d8;--l:#3e0868;--e:#f3ccff}.gray{--a:#9aa3b8;--z:#555e76;--l:#2a2f40;--e:#d9deea}
.sky2{--a:#8fe0ff;--z:#3fb4f0;--l:#14649a;--e:#e6faff}.dark{--a:#06102e;--z:#142450;--l:#06102e;--e:#1d2f66}.black{background:#151515;box-shadow:none}
.rainbow{background:repeating-linear-gradient(90deg,transparent 0 6px,rgba(255,255,255,.14) 6px 18px,transparent 18px 22px),linear-gradient(90deg,#ff2a2a,#ffa516,#ffe01c,#2bf06a,#12c8f0,#3a6cff,#e512cf);box-shadow:none}
.t{white-space:nowrap;z-index:3;line-height:1.1;-webkit-text-stroke:4px #000;paint-order:stroke fill;pointer-events:none}
img{object-fit:contain;z-index:2;pointer-events:none}.k{cursor:pointer;transition:transform .12s}.k:hover{transform:scale(1.07);z-index:5}.k:active{transform:scale(.92)}
.fill{position:absolute;left:0;top:0;bottom:0;border-radius:inherit;background:linear-gradient(var(--a),var(--z))}
.rays{border-radius:50%;background:repeating-conic-gradient(#fff 0 15deg,transparent 15deg 45deg);-webkit-mask:radial-gradient(#000 35%,transparent 70%);mask:radial-gradient(#000 35%,transparent 70%);animation:s 6s linear infinite}@keyframes s{to{transform:rotate(360deg)}}
.list{overflow-y:auto;overflow-x:hidden;z-index:2;padding:0}
.list::-webkit-scrollbar{width:8px}.list::-webkit-scrollbar-thumb{background:#8fc4ff;border:2px solid #000;border-radius:6px}.list::-webkit-scrollbar-track{background:transparent}.sl{position:absolute}.sl>svg{position:absolute;left:0;top:0;overflow:visible}.sl.k:hover{z-index:5}
.b.ring{border-width:7px;background:url("data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' width='22' height='22'><rect x='5' y='5' width='12' height='12' rx='2' fill='white' fill-opacity='.12' stroke='white' stroke-opacity='.22'/></svg>") center/22px 22px,linear-gradient(var(--a),var(--z))}
.heart{font-size:66px;line-height:66px;color:#ff2230;-webkit-text-stroke:6px #000;paint-order:stroke fill;z-index:4}
@media(prefers-reduced-motion:reduce){.rays{animation:none}}
"""
JS = "function fit(){document.querySelectorAll('.stage').forEach(s=>s.style.zoom=Math.min(1,s.parentElement.clientWidth/s.dataset.w))}addEventListener('resize',fit);fit()"
html = ('<!doctype html><meta charset="utf-8"><title>UIs do Disaster Evolution</title>'
        '<link href="https://fonts.googleapis.com/css2?family=Montserrat:wght@900&display=swap" rel="stylesheet">'
        f"<style>{CSS}</style>{''.join(screens)}<script>{JS}</script>")
out = os.path.join(HERE, "uis-disaster-evolution.html")
open(out, "w", encoding="utf-8").write(html)
missing = [n for n in ("h_Heart", "gear", "f_breeze") if n not in IMG]
print(len(screens), "telas,", len(IMG), "imagens,", os.path.getsize(out) // 1024, "KB, faltando:", missing)
