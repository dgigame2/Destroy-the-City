# Gera mockups/menus-disaster-evolution.html: Shop, Index e Settings no estilo aprovado.
# Reaproveita os blocos de gerar_uis.py (slab, i, t, ...) sem regerar o outro arquivo.
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = open(os.path.join(HERE, "gerar_uis.py"), encoding="utf-8").read()
exec(BASE.split("# 1 HUD")[0])
exec('CSS = """' + BASE.split('CSS = """', 1)[1].split("html = (")[0])
DATA = json.load(open(r"C:\Users\WIN11-~1\AppData\Local\Temp\claude\f47c532e2d6bd03f\6df6265f-4a1d-448d-a529-8931d8a49c21\scratchpad\index_data.json", encoding="utf-8"))
NEW = r"C:\Users\Win11-User\Documents\DisasterEvolution\assets\ui\icons_novos"
for key, file in (("skill", "skill_raio"), ("attack_mouse", "mouse_novo")):
    IMG[key] = b64(Image.open(os.path.join(NEW, file + ".png")).convert("RGBA").resize((192, 192), Image.LANCZOS))
FORMS = DATA["forms"]
fid = lambda name: "f_" + name.lower().replace(" ", "_")
R = "⬢ "
screens.clear()


def window(title, icon, tabs, w=760, h=500):
    """janela com abas na esquerda; cada aba = (nome, ícone, html do conteúdo, altura do conteúdo)"""
    b = slab(14, 14, w - 28, h - 28, "navy", "", 26)
    b += slab(32, 30, w - 126, 56, "orange", i(icon, 36, 25, 54) + t(76, 25, title, 28, "l"), 16)
    b += sbtn(w - 84, 30, 52, 56, "red", "X", 25)
    for k, (name, ic, content, ch) in enumerate(tabs):
        on = " on" if k == 0 else ""
        b += f'<div class="tab{on}" data-tab="{k}">' + sbtn(32, 100 + k * 62, 140, 52, "cyan", "", 14, i(ic, 26, 22, 38) + t(50, 23, name, 13, "l"), 13) + "</div>"
        b += f'<div class="pane{on}" data-pane="{k}" style="left:184px;top:96px;width:{w - 208}px;height:{h - 124}px"><div style="position:relative;height:{ch}px">{content}</div></div>'
    return f'<div class="win">{b}</div>'


# ---------- SHOP ----------
PW = 760 - 208 - 16  # largura útil do painel


def skin_card(y, name, tag, color, filt, price, perks, extra=None):
    h = 232 if extra is None else 292
    c = slab(6, y, PW, h, color, "", 18)
    c += t(22, y + 24, name, 24, "l") + slab(PW - 142, y + 10, 132, 28, "orange", t(66, 11, tag, 12), 9)
    c += rays(88, y + 108, 130, 0.35)
    c += i("f_supertornado", 88, y + 106, 118, f"filter:{filt};")
    for k, f in enumerate(FORMS):
        c += i(fid(f["name"]), 26 + k * 21, y + 181, 28, f"filter:{filt};")
    c += t(100, y + 204, "ALL 8 FORMS", 11)
    for k, (ic, text) in enumerate(perks):
        c += slab(190, y + 46 + k * 32, PW - 200, 28, "navy", i(ic, 18, 12, 28) + t(38, 12, text, 13, "l"), 9)
    yy = y + 212
    if extra:
        c += slab(18, y + 222, 330, 54, "purple", i(extra[0], 30, 24, 48) + t(62, 16, extra[1], 15, "l") + t(62, 34, extra[2], 11, "l"), 12)
        yy = y + 232
        c += sbtn(PW - 168, yy, 158, 46, "green", R + price, 22)
    else:
        c += sbtn(PW - 168, yy - 8, 158, 34, "green", R + price, 19)
    return c


bundles = skin_card(6, "CANDY SWIRL", "SKIN BUNDLE", "cyan", "hue-rotate(95deg) saturate(1.9) brightness(1.15)", "199",
                    [("f_typhoon", "SKIN: ALL TORNADOES"), ("xp_boost", "+25% XP FOREVER"), ("skill", "+10% DAMAGE"), ("scrap", "+25% SCRAP FOREVER"), ("crown", 'NAME TAG "SWEET"')])
bundles += skin_card(252, "GALAXY DRAGON", "ULTIMATE", "purple", "hue-rotate(35deg) saturate(2.4) drop-shadow(0 0 6px #ff4dff)", "799",
                     [("f_void_storm", "SKIN: ALL TORNADOES"), ("xp_boost", "+100% XP FOREVER"), ("skill", "+25% DAMAGE"), ("scrap", "+100% SCRAP FOREVER"), ("crown", 'ANIMATED TAG "DRAGON"')],
                     ("star", "BABY DRAGON OBJECT", "Breathes fire on buildings · +25% XP"))
bundles += t(PW / 2, 562, "Skin art is a placeholder until your models are ready", 11, "c", "#BFE6FF")

starter = slab(6, 6, PW, 372, "orange", "", 20, "", "chest")
starter += t(PW / 2, 34, "STARTER PACK", 32) + slab(PW / 2 - 75, 56, 150, 30, "red", t(75, 12, "ONE TIME ONLY", 12), 9)
for k, (ic, n, d) in enumerate((("scrap", "15,000", "SCRAP"), ("gear", "150", "GEARS"), ("barrel", "BARREL 3★", "OBJECT"), ("lock_closed", "+1 SLOT", "OBJECTS"), ("xp_boost", "2x XP", "60 MIN"), ("crown", '"ROOKIE"', "NAME TAG"))):
    x, y = 24 + (k % 3) * 168, 100 + (k // 3) * 108
    starter += slab(x, y, 156, 98, "navy", rays(78, 36, 66, 0.3) + i(ic, 78, 36, 60) + t(78, 69, n, 15) + t(78, 85, d, 10, "c", "#BFE6FF"), 14)
starter += sbtn(PW / 2 - 120, 318, 240, 50, "green", R + "79", 24)

forever = t(PW / 2, 18, "FOREVER XP", 26) + t(PW / 2, 42, "Buy in order · each step replaces the last one · never expires", 12, "c", "#BFE6FF")
for k, (mult, price, state) in enumerate((("2x", "49", "buy"), ("3x", "99", "lock"), ("5x", "199", "lock"), ("8x", "399", "lock"), ("12x", "699", "lock"), ("20x", "1,199", "lock"))):
    x, y = 6 + (k % 3) * 178, 62 + (k // 3) * 158
    color = "orange" if state == "buy" else "gray"
    inner = (rays(84, 52, 100, 0.45) if state == "buy" else "") + i("xp_boost", 40, 50, 52) + t(108, 50, mult, 36) + t(84, 82, "XP FOREVER", 11)
    inner += (sbtn(14, 98, 140, 36, "green", R + price, 17) if state == "buy" else slab(14, 98, 140, 36, "navy", i("lock_closed", 26, 15, 28) + t(86, 15, R + price, 15), 10))
    forever += slab(x, y, 170, 148, color, inner, 16)

passes = ""
for k, (ic, name, desc, price) in enumerate((
        ("scrap", "2x SCRAP", "Double Scrap from every building", "249"), ("gear", "2x GEARS", "Double Gears on rebirth and drops", "249"),
        ("gift", "LUCKY DROPS", "+50% object drop chance", "299"), ("lock_closed", "ALL SLOTS", "3 object slots instantly", "299"),
        ("skill", "QUICK SKILL", "-25% skill cooldown", "349"), ("blast", "TURBO WIND", "+15% move speed", "199"),
        ("rebirth_setas", "AUTO REBIRTH", "Rebirths for you when ready", "149"), ("crown", "VIP", "Gold tag, gold chat and +10% XP", "399"))):
    x, y = 6 + (k % 2) * 268, 6 + (k // 2) * 124
    passes += slab(x, y, 260, 114, "navy", i(ic, 40, 36, 62) + t(76, 22, name, 17, "l") + f'<span class="desc" style="left:76px;top:38px;width:172px">{desc}</span>' + sbtn(76, 70, 170, 34, "green", R + price, 16), 16)
if "rebirth_setas" not in IMG:
    IMG["rebirth_setas"] = b64(Image.open(os.path.join(NEW, "rebirth_setas.png")).convert("RGBA").resize((192, 192), Image.LANCZOS))

admin = slab(6, 6, PW, 372, "gray", "", 20) + i("skull", PW / 2, 120, 110) + t(PW / 2, 214, "ADMIN ABUSE", 30) + t(PW / 2, 252, "WAITING FOR YOUR REFERENCE", 15, "c", "#FFE45A") + t(PW / 2, 280, "Envie o jogo de exemplo para eu desenhar esta aba", 12)

screen("Shop (clique nas abas e role)", 500, window("SHOP", "chest", [
    ("BUNDLES", "f_void_storm", bundles, 584), ("STARTER", "gift", starter, 384), ("FOREVER XP", "xp_boost", forever, 384),
    ("PASSES", "crown", passes, 502), ("ADMIN", "skull", admin, 384)]), "sky", 760)

# ---------- INDEX ----------


def short(n):
    return f"{n / 1000:.1f}K" if n >= 1000 else f"{n:.0f}"


MAXV = {k: max(f[k] for f in FORMS) for k in ("hp", "dps", "speed", "radius")}
forms = ""
for k, f in enumerate(FORMS):
    on = " on" if k == 0 else ""
    x, y = 6 + (k % 4) * 134, 4 + (k // 4) * 100
    forms += f'<div class="pick{on}" data-pick="{k}">' + sbtn(x, y, 126, 92, "navy", "", 11, i(fid(f["name"]), 63, 36, 70) + t(63, 76, f["name"].upper(), 10), 14) + "</div>"
    d = slab(6, 210, PW, 218, "cyan", "", 18)
    d += slab(18, 222, 148, 148, "navy", rays(74, 70, 130, 0.3) + i(fid(f["name"]), 74, 70, 130), 20)
    need = "FREE" if f["rebirths"] == 0 else f"REBIRTH {f['rebirths']}"
    d += t(92, 388, f"LVL {f['from']}", 17) + t(92, 410, need, 12, "c", "#FFE45A")
    d += t(180, 232, f["name"].upper(), 22, "l")
    for j, (label, key, color, text) in enumerate((("HP", "hp", "red", short(f["hp"])), ("DAMAGE/S", "dps", "orange", short(f["dps"])), ("SPEED", "speed", "green", f"{f['speed']:.1f}"), ("SIZE", "radius", "purple", f"{f['radius']:.0f}"))):
        yy = 252 + j * 32
        pct = max(0.06, (f[key] / MAXV[key]) ** (0.35 if key in ("hp", "dps") else 1))
        d += t(180, yy + 12, label, 12, "l") + box(262, yy, 200, 24, "dark", f'<div class="fill {color}" style="width:{pct * 100:.0f}%"></div>', "", "border-radius:9px") + t(474, yy + 12, text, 14, "l")
    d += slab(180, 384, PW - 192, 34, "navy", i("skill", 20, 15, 30) + t(42, 15, f"{f['skill'].upper()} · {f['cooldown']}s", 13, "l"), 10)
    forms += f'<div class="detail{on}" data-detail="{k}">{d}</div>'
forms += t(PW / 2, 444, "Stats at the level where the form unlocks", 11, "c", "#BFE6FF")

rebirths = ""
colors = ("gray", "cyan", "green", "orange", "purple")
for k, r in enumerate(DATA["rebirths"]):
    unlocks = []
    if r["r"] == DATA["unlockObjects"]:
        unlocks.append("OBJECTS")
    if r["r"] == DATA["gearsUnlock"]:
        unlocks.append("GEARS")
    extra = ("  +  " + " & ".join(unlocks)) if unlocks else ""
    c = slab(60, 8, 120, 26, "navy", t(60, 10, f"MAX LVL {r['max']}", 11), 8) + slab(186, 8, 78, 26, "navy", t(39, 10, f"XP {r['xp']}x", 11), 8) + slab(270, 8, 108, 26, "navy", t(54, 10, f"DMG {r['dmg']:.1f}x", 11), 8)
    if r["gears"]:
        c += slab(384, 8, 66, 26, "navy", i("gear", 15, 10, 22) + t(44, 10, f"+{r['gears']}", 11), 8)
    c += t(30, 28, str(r["r"]), 30) + t(62, 52, "NEW: " + ", ".join(f.upper() for f in r["forms"]) + extra, 11, "l", "#FFE45A")
    for j, name in enumerate(r["forms"][-2:] if len(r["forms"]) > 2 else r["forms"]):
        c += i(fid(name), PW - 30 - j * 44, 34, 50)
    rebirths += slab(6, 6 + k * 82, PW, 72, colors[k], c, 16)

DESC = ["Gust that pushes rivals away", "Dashes forward and bursts at the end", "Pulls everything in, then explodes", "Two mini tornadoes orbit you and return",
        "Huge storm zone that pulls to the center", "Wave that drags forward and throws up", "Zig-zag fire that leaves flames and explodes", "Black hole that grows, pulls and implodes"]
skills = ""
for k, f in enumerate(FORMS):
    skills += slab(6, 6 + k * 80, PW, 70, "navy", i(fid(f["name"]), 36, 31, 58) + t(74, 18, f["skill"].upper(), 17, "l") + t(74, 38, DESC[k], 11, "l", "#BFE6FF") + t(74, 54, f["name"].upper(), 10, "l", "#FFE45A")
                   + slab(PW - 92, 17, 78, 32, "orange", t(39, 13, f"{f['cooldown']}s", 15), 10), 16)
skills += slab(6, 6 + 8 * 80, PW, 70, "cyan", i("blast", 36, 31, 58) + t(74, 24, "BLAST (ALL FORMS)", 17, "l") + t(74, 46, f"Hits rivals for {DATA['burst']['HpShare'] * 100:.0f}% of your max HP and damages buildings", 11, "l"), 16)

OBJ = (("car", "CAR", "+Speed", "Drops from cars"), ("cone", "CONE", "+XP", "Drops from cones"), ("mailbox", "MAILBOX", "Extra Scrap every 10 kills", "Drops from mailboxes"), ("barrel", "BARREL", "Explodes buildings", "Drops from barrels"),
       ("hydrant", "HYDRANT", "Water jet hits a building", "Drops from hydrants"), ("truck", "TRUCK", "+Max HP", "Drops from trucks"), ("ice_cream", "ICE CREAM", "+BLAST damage", "Drops from stands"), ("food_cart", "FOOD CART", "Heals on kill", "Drops from carts"),
       ("plane", "PLANE", "Bombs ahead on skill", "Drops from airplanes"), ("cow", "COW", "+XP, jumps on buildings", "Robux"), ("ufo", "UFO", "Laser zaps buildings", "Robux"), ("shark", "SHARK", "+XP, bites buildings", "Robux"))
objects = ""
for k, (ic, name, buff, how) in enumerate(OBJ):
    x, y = 6 + (k % 2) * 268, 6 + (k // 2) * 80
    objects += slab(x, y, 260, 70, "purple" if how == "Robux" else "navy", i(ic, 36, 31, 60) + t(74, 18, name, 15, "l") + t(74, 38, buff, 10, "l") + t(74, 54, how.upper(), 9, "l", "#FFE45A"), 14)

screen("Index (clique numa forma para ver os dados)", 584, window("INDEX", "star", [
    ("FORMS", "f_tornado", forms, 458), ("REBIRTHS", "rebirth_setas", rebirths, 420), ("SKILLS", "skill", skills, 726), ("OBJECTS", "chest", objects, 486)], 760, 584), "sky", 760)

# ---------- SETTINGS ----------


def row(y, label, control, sub=""):
    return slab(6, y, PW, 58, "navy", t(18, 18 if sub else 25, label, 16, "l") + (t(18, 39, sub, 10, "l", "#BFE6FF") if sub else "") + control, 14)


def toggle(on):
    return f'<div class="toggle k{" on" if on else ""}" style="left:{PW - 96}px;top:10px"><b></b><span>{"ON" if on else "OFF"}</span></div>'


def slider(v):
    return f'<input type="range" min="0" max="100" value="{v}" style="left:{PW - 276}px;top:15px;width:200px"><output style="left:{PW - 68}px;top:16px">{v}%</output>'


def seg(options, sel):
    w = 66
    x = PW - 14 - w * len(options)
    return "".join(f'<div class="seg k{" on" if k == sel else ""}" style="left:{x + k * w}px;top:10px;width:{w - 5}px">{o}</div>' for k, o in enumerate(options))


keys = ""
for k, (ic, label, key) in enumerate((("skill", "SKILL", "Q"), ("blast", "BLAST", "MOUSE 1"), ("rebirth_setas", "EVOLVE / REBIRTH", "R"), ("chest", "OBJECTS", "F"), ("gift", "SHOP", "B"), ("star", "INDEX", "I"))):
    keys += slab(6, 6 + k * 62, PW, 54, "navy", i(ic, 30, 23, 42) + t(62, 23, label, 16, "l") + f'<div class="key k" data-default="{key}" style="left:{PW - 140}px;top:7px">{key}</div>', 14)
keys += f'<div class="reset">' + sbtn(PW / 2 - 105, 384, 210, 44, "red", "RESET KEYS", 16) + "</div>" + t(PW / 2, 448, "Clique numa tecla e aperte a nova", 11, "c", "#BFE6FF")

graphics = row(6, "QUALITY", seg(["AUTO", "LOW", "MED", "HIGH"], 0), "Auto adjusts to your device") + row(72, "EFFECTS", slider(80), "Amount of particles and debris") + row(138, "OTHER PLAYERS' EFFECTS", toggle(True)) + row(204, "SHADOWS", toggle(True)) + row(270, "CAMERA SHAKE", toggle(True)) + row(336, "DAMAGE NUMBERS", toggle(True))
audio = row(6, "MASTER VOLUME", slider(80)) + row(72, "MUSIC", slider(50)) + row(138, "SOUND EFFECTS", slider(90)) + row(204, "WIND SOUND", slider(60), "Your own tornado loop") + row(270, "MUTE ALL", toggle(False))
game = row(6, "UI SIZE", slider(50)) + row(72, "CAMERA DISTANCE", slider(50)) + row(138, "NAME TAGS", toggle(True), "Tags over other tornadoes") + row(204, "NOTIFICATIONS", toggle(True), "Drops, stars and gears") + row(270, "LANGUAGE", seg(["EN", "PT", "ES"], 0))

screen("Settings", 524, window("SETTINGS", "gear", [
    ("KEYBINDS", "attack_mouse", keys, 464), ("GRAPHICS", "star", graphics, 400), ("AUDIO", "blast", audio, 400), ("GAMEPLAY", "f_tornado", game, 400)], 760, 524), "sky", 760)

# ---------- botões que abrem os menus ----------
b = ""
for k, (ic, name, c) in enumerate((("chest", "SHOP", "orange"), ("star", "INDEX", "purple"), ("gear", "SETTINGS", "cyan"))):
    x = 190 + k * 140
    b += sbtn(x, 20, 100, 100, c, "", 14, rays(50, 40, 84, 0.3) + i(ic, 50, 40, 66) + t(50, 80, name, 13), 20)
screen("Botões na tela para abrir os menus", 140, b, "sky", 760)

CSS += """
.pane,.tab,.pick,.detail{position:static}.pane{position:absolute;overflow-y:auto;overflow-x:hidden;display:none;z-index:2}.pane.on{display:block}
.pane::-webkit-scrollbar{width:9px}.pane::-webkit-scrollbar-thumb{background:#8fc4ff;border:2px solid #000;border-radius:6px}
.tab:not(.on) .sl{filter:saturate(.35) brightness(.72)}.pick:not(.on) .sl{filter:brightness(.8)}.pick.on .sl{filter:drop-shadow(0 0 5px #ffe45a)}.detail{display:none}.detail.on{display:block}
.desc{position:absolute;z-index:3;font-size:10px;line-height:1.35;color:#BFE6FF;-webkit-text-stroke:3px #000;paint-order:stroke fill}
.strike{position:absolute;height:4px;background:#ff2a2a;border:1px solid #000;z-index:4;transform:rotate(-8deg)}
.toggle{position:absolute;width:80px;height:36px;border:4px solid #000;border-radius:18px;background:#5a637c;z-index:3}.toggle b{position:absolute;left:2px;top:2px;width:24px;height:24px;border-radius:50%;background:#fff;border:3px solid #000;transition:left .15s}.toggle span{position:absolute;right:8px;top:7px;font-size:12px;-webkit-text-stroke:3px #000;paint-order:stroke fill}
.toggle.on{background:#16b53a}.toggle.on b{left:46px}.toggle.on span{right:auto;left:10px}
.seg,.key{position:absolute;z-index:3;height:36px;border:4px solid #000;border-radius:11px;text-align:center;line-height:28px;font-size:12px;background:linear-gradient(#aab3c8,#5a637c);-webkit-text-stroke:3px #000;paint-order:stroke fill}
.seg.on{background:linear-gradient(#ffd826,#ff7e00)}.key{width:122px;height:40px;line-height:32px;font-size:15px;background:linear-gradient(#ffd826,#ff7e00)}.key.wait{background:linear-gradient(#7bf8ff,#0a8fd8);font-size:11px}
input[type=range]{position:absolute;z-index:3;margin:0;-webkit-appearance:none;height:22px;border:4px solid #000;border-radius:12px;background:#06102e}
input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:28px;height:28px;border-radius:50%;background:linear-gradient(#ffd826,#ff7e00);border:4px solid #000;cursor:pointer}
output{position:absolute;z-index:3;font-size:14px;-webkit-text-stroke:3px #000;paint-order:stroke fill}
"""
JS = r"""
function fit(){document.querySelectorAll('.stage').forEach(s=>s.style.zoom=Math.min(1,s.parentElement.clientWidth/s.dataset.w))}addEventListener('resize',fit);fit();
let waiting=null;
document.addEventListener('click',e=>{
 const q=s=>e.target.closest(s);let x;
 if(x=q('.tab')){const w=x.closest('.win');w.querySelectorAll('.tab,.pane').forEach(n=>n.classList.toggle('on',(n.dataset.tab??n.dataset.pane)===x.dataset.tab))}
 else if(x=q('.pick')){const p=x.closest('.pane');p.querySelectorAll('.pick,.detail').forEach(n=>n.classList.toggle('on',(n.dataset.pick??n.dataset.detail)===x.dataset.pick))}
 else if(x=q('.toggle')){x.classList.toggle('on');x.querySelector('span').textContent=x.classList.contains('on')?'ON':'OFF'}
 else if(x=q('.seg')){x.parentElement.querySelectorAll('.seg').forEach(n=>n.classList.toggle('on',n===x))}
 else if(x=q('.key')){if(waiting){waiting.textContent=waiting.dataset.old;waiting.classList.remove('wait')}x.dataset.old=x.textContent;x.textContent='PRESS A KEY';x.classList.add('wait');waiting=x}
 else if(q('.reset')){document.querySelectorAll('.key').forEach(k=>{k.textContent=k.dataset.default;k.classList.remove('wait')});waiting=null}
});
addEventListener('keydown',e=>{if(!waiting)return;e.preventDefault();waiting.textContent=e.key==='Escape'?waiting.dataset.old:(e.key===' '?'SPACE':e.key.toUpperCase());waiting.classList.remove('wait');waiting=null});
document.addEventListener('input',e=>{if(e.target.type==='range')e.target.nextElementSibling.textContent=e.target.value+'%'});
"""
html = ('<!doctype html><meta charset="utf-8"><title>Menus do Disaster Evolution</title>'
        '<link href="https://fonts.googleapis.com/css2?family=Montserrat:wght@900&display=swap" rel="stylesheet">'
        f"<style>{CSS}</style>{''.join(screens)}<script>{JS}</script>")
out = os.path.join(HERE, "menus-disaster-evolution.html")
open(out, "w", encoding="utf-8").write(html)
print(len(screens), "telas,", os.path.getsize(out) // 1024, "KB")
