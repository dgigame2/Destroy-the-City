# Previa do menu da esquerda (OBJECTS, SHOP, INDEX, SETTINGS, REWARDS) no estilo stud dos tutoriais.
import os, re
import gerar_uis as g

C = 96  # UiConfig.LowPoly.Cell
S = 104  # GridStep


OX, OY = 26, 24  # folga a esquerda e em cima: a cesta do SHOP passa da moldura


_BID = [0]


def badge(kind, left, top, text="", cols=("#FF6A6A", "#E0101C", "#7A0612")):
    """Notificacao no canto do botao (ideia do print): 'count' = circulo com numero, 'dot' = bolinha, 'new' = pilula NEW.
    Vermelho com aro branco e contorno preto, para funcionar ate sobre o botao vermelho do SHOP."""
    _BID[0] += 1
    u = "nb%d" % _BID[0]
    w, h, shape, size = {"count": (40, 40, 'circle cx="20" cy="20" r="14"', 22), "dot": (30, 30, 'circle cx="15" cy="15" r="9"', 0),
                         "new": (58, 58, 'circle cx="29" cy="29" r="24"', 14)}[kind]
    cx, cy = w / 2, h / 2 + (0 if kind != "new" else 0)
    tilt = '<g transform="rotate(-9 %s %s)">' % (cx, cy) if False else ""
    label = ""
    if size:
        label = ('<text x="%s" y="%s" font-size="%d" text-anchor="middle" dominant-baseline="central" fill="#fff" stroke="#000" stroke-width="4.5" '
                 'stroke-linejoin="round" paint-order="stroke" font-family="Montserrat,Arial Black" font-weight="900">%s</text>') % (cx, cy + 1, size, text)
    return ('<svg width="%d" height="%d" viewBox="0 0 %d %d" class="badge" style="position:absolute;left:%dpx;top:%dpx;z-index:6;overflow:visible">'
            '<defs><linearGradient id="%s" x1="0" y1="0" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>'
            '%s<%s class="ping" fill="none" stroke="#FF4040" stroke-width="3"/>'
            '<%s fill="#000" stroke="#000" stroke-width="7" stroke-linejoin="round"/>'
            '<%s fill="url(#%s)" stroke="%s" stroke-width="2.5"/>%s%s</svg>') % (w, h, w, h, left, top, u, cols[0], cols[1], tilt, shape, shape, shape, u, cols[2], label, "</g>" if tilt else "")


def cell(col, row, color, icon, label, note=None):
    x, y = OX + col * S, OY + 92 + row * S  # grade 2x2 abaixo do SHOP
    gear = icon == "gear"  # a engrenagem enche o quadro: menor e inclinada
    inner = g.i(icon, C / 2, 36, 72 if gear else 74, "transform:rotate(-12deg);" if gear else "") + g.t(C / 2, 79, label, 16, "c")
    if note:
        kind, text = note
        inner += badge(kind, C - (14 if kind == "dot" else 30), -12 if kind == "dot" else -14, text)
    return g.sbtn(x, y, C, C, color, "", 16, inner, 16, icon, True)


def shop():
    # icone da cesta grande a esquerda (da pra entender sem ler) + SHOP; o conjunto fica centrado no botao; selo NEW no canto
    w, h = 2 * C + 8, 84  # largura da grade 2x2
    mid = (h - 8) / 2
    inner = (g.i("basket_new", 24, mid - 6, 92, "transform:rotate(-18deg);")
             + g.t(119, mid, "SHOP", 36, "c").replace("font-size:36px;", "font-size:36px;-webkit-text-stroke:6px #000;")
             + badge("new", w - 40, -30, "NEW"))
    return g.sbtn(OX, OY, w, h, "red", "", 16, inner, 18, None, False)


def screen_body(w, h):
    return (shop()
            + cell(0, 0, "cyan", "chest", "OBJECTS", ("dot", ""))
            + cell(1, 0, "purple", "Index", "INDEX", ("dot", ""))
            + cell(0, 1, "gray", "gear", "SETTINGS")
            + cell(1, 1, "orange", "Rewards", "REWARDS", ("count", "1")))


import base64
g.IMG["basket_new"] = "data:image/png;base64," + base64.b64encode(open("basket_orig.png", "rb").read()).decode()
g.screens.clear()
g.screen("Menu da esquerda, celular deitado (667 x 375)", 375, screen_body(667, 375), "sky", 667)
g.screen("Menu da esquerda, PC (janela larga, 1000 x 560)", 560, screen_body(1000, 560), "night", 1000)
html = ('<!doctype html><meta charset="utf-8"><title>Menu da esquerda</title>'
        '<link href="https://fonts.googleapis.com/css2?family=Montserrat:wght@900&display=swap" rel="stylesheet">'
        f"<style>{g.CSS}</style>{''.join(g.screens)}<script>{g.JS}</script>")
ANIM_CSS = """
.stage{isolation:isolate}
/* gleam do texto: 1.8 s de varredura + 2 s de pausa (ciclo 3.8 s), cada botao com atraso */
.sl.k .t{background:linear-gradient(105deg,#fff 0 42%,#fff2a8 50%,#fff 58% 100%) 130% 0/300% 100% no-repeat;-webkit-background-clip:text;background-clip:text;color:transparent;animation:gleam 3.8s linear infinite}
@keyframes gleam{0%{background-position:130% 0}47%,100%{background-position:-30% 0}}
.sl.k:nth-child(2) .t{animation-delay:.4s}.sl.k:nth-child(3) .t{animation-delay:.8s}.sl.k:nth-child(4) .t{animation-delay:1.2s}.sl.k:nth-child(5) .t{animation-delay:1.6s}
/* icone pula ao passar o mouse */
.sl.k:hover img{animation:hop .45s cubic-bezier(.2,.8,.3,1)}
/* SETTINGS (chave e chave de fenda): pulinho + balanço curto, sem girar */
.sl.k.tool:hover img{animation:wobble .5s ease-out}
@keyframes wobble{0%{transform:translateY(0) rotate(0)}30%{transform:translateY(-6px) scale(1.05) rotate(-9deg)}60%{transform:translateY(-3px) scale(1.03) rotate(6deg)}80%{transform:rotate(-2deg)}100%{transform:translateY(0) rotate(0)}}
/* uma animacao propria por icone (hover) */
.sl.k.a0:hover img{animation:chest .55s ease-out}
@keyframes chest{0%{transform:scale(1,1)}20%{transform:scale(1.12,.88)}50%{transform:translateY(-8px) scale(.94,1.1) rotate(-4deg)}75%{transform:translateY(0) scale(1.05,.96) rotate(2deg)}100%{transform:scale(1,1)}}
.sl.k.a1:hover img{animation:swing .75s ease-out;transform-origin:50% 12%}
@keyframes swing{0%{transform:rotate(0)}20%{transform:rotate(13deg)}45%{transform:rotate(-10deg)}70%{transform:rotate(5deg)}88%{transform:rotate(-2deg)}100%{transform:rotate(0)}}
.sl.k.a4:hover img{animation:shake .55s ease-out}
@keyframes shake{0%{transform:translateY(0) rotate(0)}15%{transform:translateY(-6px) rotate(-10deg)}30%{transform:translateY(-6px) rotate(10deg)}45%{transform:translateY(-3px) rotate(-7deg)}60%{transform:rotate(6deg)}80%{transform:rotate(-2deg)}100%{transform:translateY(0) rotate(0)}}
@keyframes hop{0%{transform:translateY(0)}40%{transform:translateY(-10px) scale(1.08)}100%{transform:translateY(0)}}
/* selo "!" pulsa devagar */
.badge{animation:breathe 2.4s ease-in-out infinite;transform-origin:50% 50%}
.ping{display:none}
/* REWARDS com premio pronto: o icone da um pulinho bem leve a cada 2 s */
.sl.k.ready img{animation:nudge 2s ease-in-out infinite}
@keyframes nudge{0%,70%,100%{transform:translateY(0)}78%{transform:translateY(-4px)}86%{transform:translateY(0)}92%{transform:translateY(-2px)}}
.sl.k.ready:hover img{animation:shake .55s ease-out}
/* selo: so respira, quase imperceptivel */
@keyframes breathe{0%,100%{transform:scale(1)}50%{transform:scale(1.07)}}
.sl.k{transition:transform .12s cubic-bezier(.2,.8,.3,1)}
"""
ANIM_JS = """
/* classe de animacao por botao (ordem: SHOP, OBJECTS, INDEX, SETTINGS, REWARDS -> a1,a0,a2,a3,a4) */
document.querySelectorAll('.sl.k').forEach((b,n)=>{
  n=[1,0,2,3,4][n%5];b.classList.add('a'+n);
  if(n==3)b.classList.add('tool');
  if(n==4&&b.querySelector('.badge'))b.classList.add('ready');
});
/* clique: 12 icones saem PELAS BORDAS do botao (retangulo, nao circulo), por tras dele, 0.6 s, encolhendo e sumindo */
/* [quantidade, tamanho base, distancia, duracao ms]: SHOP medio, OBJECTS cheio, INDEX/SETTINGS/REWARDS bem discretos */
const BURST=[[8,30,44,500],[6,20,26,400],[6,20,26,400],[6,20,26,400],[6,20,26,400]];
document.querySelectorAll('.sl.k').forEach((b,n)=>{
  const [N,SZ,D,MS]=BURST[n%5];
  b.addEventListener('click',()=>{
    const src=b.querySelector('img').src,st=b.parentElement,w=b.offsetWidth,h=b.offsetHeight,cx=b.offsetLeft+w/2,cy=b.offsetTop+h/2;
    for(let i=0;i<N;i++){
      const a=i*2*Math.PI/N,dx=Math.cos(a),dy=Math.sin(a),im=document.createElement('img'),sz=SZ+(i%3)*(SZ>25?8:4);
      const t=Math.min(Math.abs(dx)>1e-6?(w/2)/Math.abs(dx):1e9,Math.abs(dy)>1e-6?(h/2)/Math.abs(dy):1e9); // distancia do centro ate a borda nessa direcao
      const sx=cx+dx*t,sy=cy+dy*t;
      im.src=src;im.style.cssText='left:'+(sx-sz/2)+'px;top:'+(sy-sz/2)+'px;width:'+sz+'px;height:'+sz+'px;z-index:-1';
      st.appendChild(im);
      im.animate([{transform:'translate(0,0) scale(1)',opacity:1},{transform:'translate('+dx*D+'px,'+dy*D+'px) scale(.2)',opacity:0}],{duration:MS,easing:'cubic-bezier(.2,.7,.3,1)'}).onfinish=()=>im.remove();
    }
  });
});
"""
html = html.replace("</style>", ANIM_CSS + "</style>").replace("</script>", ANIM_JS + "</script>")
html = re.sub(r"@media\(prefers-reduced-motion:reduce\)\{.*?\}\}?", "", html)  # previa sempre animada
html = html.replace('opacity="0.45"', 'opacity="0.15"')  # marca d'agua mais transparente
out = os.path.join(g.HERE, "menu-esquerdo.html")
open(out, "w", encoding="utf-8").write(html)
print(out, os.path.getsize(out) // 1024, "KB")
