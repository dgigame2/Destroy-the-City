# Guia de UI e animação — Disaster Evolution

Guia permanente para quem mexe na interface (sessão "especialista em UI" e as próximas).
Leia antes de qualquer pedido de UI. Português simples. Atualize quando uma regra mudar.

Fontes: código do projeto (dez/2026), skills `fwjelaa-ui-builder` e `ui-ux-pro-max`, best practices do Roblox
(PreferredInput, UI Styling), notas do vault fwjelaa (Safe Areas, Motion Language).

---

## 1. Mapa da tela

O público joga muito no **celular deitado**. Pense primeiro no polegar esquerdo (analógico) e no direito (botões).

```
+--------------------------------------------------------------+
| [barra Roblox]  [SKIP]  (o)[ TORNADO  LVL 8 ](o)              |  topo: progresso
| [carteira]              [  XP ======== 1.3K/2K ]              |
|                         [   EVOLVE!  ]                         |
|                                                              |
| [OBJ][SHOP]                                                   |  esquerda: menus
| [IDX][SET ]               (tornado)                           |
|                                                              |
|  ( analógico )                              [SKILL] [BLAST]  |  direita: combate
|                    [♥ HP ==========]          (pulo)          |  baixo: vida
+--------------------------------------------------------------+
```

| Zona | O que fica | Por quê |
|---|---|---|
| Topo, centro | Painel de XP (forma atual, nível, barra, próxima forma), EVOLVE embaixo | Progresso é o que o jogador olha entre ações. O topo-centro é lido sem tirar o olho do tornado e não fica sob nenhum polegar. EVOLVE colado no XP: o botão aparece onde o olho já está quando a barra enche. |
| Topo, esquerda do XP | SKIP LVL (no céu) | Oferta paga perto do progresso que ela acelera, mas fora do centro para não parecer obrigatória. Precisa ficar à direita da barra do Roblox. |
| Esquerda, meio | OBJECTS, SHOP, INDEX, SETTINGS, REWARDS (grade de 2 colunas; REWARDS embaixo do INDEX; altura em `UiLayout.menuGrid`) | Menus são usados parado. Meio-esquerda fica acima do analógico e longe dos botões de combate: tocar num menu nunca acontece sem querer no meio da luta. |
| Direita, baixo | SKILL e ATTACK/BLAST | Polegar direito descansa ali. Ações de combate precisam de alcance sem esticar. |
| Baixo, centro | Barra de HP | Em combate o jogador olha para baixo-centro (tornado e chão). HP fica na visão periférica, entre os dois polegares, sem cobrir nenhum. |
| Esquerda, baixo | **Livre**: analógico do Roblox | Nada interativo e nada importante ali. O analógico aparece onde o polegar encosta. |
| Direita, baixo-canto | **Livre**: botão de pulo do Roblox | Mesmo na run (pulo desligado), não pôr botão nosso por cima. |
| Centro | O tornado | Nada fixo no centro. Telas de recompensa (NEW LEVEL) aparecem ali só por poucos segundos e somem sozinhas. |

ScreenGuis e camadas (DisplayOrder):

| ScreenGui | DisplayOrder | Insets |
|---|---|---|
| PvpHud (HP, SKILL, BLAST) | 0 | CoreUISafeInsets |
| TornadoHud (XP, EVOLVE, SKIP, NEW LEVEL, janela REBIRTH) | 1 | CoreUISafeInsets |
| MenuButtons, WindObjects | 2 (já definido no código) | `ScreenInsets` ainda por conferir |
| Menus (SHOP, INDEX, SETTINGS) | 20 (já definido no código) | `ScreenInsets` ainda por conferir |
| DeathScreen | 40 | CoreUISafeInsets |
| FeedbackNumbers | 50 | IgnoreGuiInset |
| LoadingScreen (`src/first`, some ao entrar) | 1000 | None (tela inteira) |

Regra: HUD < menus < telas de morte/recompensa < números de feedback. Gui nova entra numa dessas faixas.

---

## 2. Regras do projeto (não negociáveis)

1. **Nada encostando nem sobreposto.** Calcule os retângulos antes de entregar, em px de tela, nas telas de teste
   (seção 8). Vão mínimo de 8 px entre coisas clicáveis. `Logic/UiLayout.luau` e `Logic/LevelUp.place` já fazem
   essa conta: reuse.
2. **Cabe em celular curto deitado:** 667x375 (iPhone SE) é a tela mínima. Se não cabe, encolhe (UIScale) ou
   reorganiza; nunca corta.
3. **Analógico e pulo livres.** As zonas estão em `UiLayout.touchZones`. Nada interativo nelas.
4. **Sem número "+1" em clique.** Clique e prêmio têm `Hidden = true` no `FeedbackConfig`. Número só para coisa que
   o jogador quer contar (XP, dano, dinheiro).
5. **Barra do Roblox e entalhe:** toda ScreenGui define `ScreenInsets` (interativa: `CoreUISafeInsets`). Altura da
   barra: `Style.hudScale` ainda usa `UiConfig.TopbarInset = 58` fixo (igual ao valor real de hoje); só o painel de XP
   (`TornadoClient.fitBar`) lê `GuiService.TopbarInset` ao vivo. Migrar o resto é pendência.
6. **Servidor decide, cliente desenha.** Texto de preço, nível, XP vem do servidor/Config, nunca de chute local.
7. **Números em Config.** Tamanhos, tempos e cores novos vão para `UiConfig` (ou o Config do sistema), não soltos no
   código.
8. **Tipo de controle:** use `UserInputService.PreferredInput` (Touch / KeyboardAndMouse / Gamepad) e reaja a
   `GetPropertyChangedSignal("PreferredInput")`. Não decida layout por `TouchEnabled` (erra em tablet com teclado).
   O código antigo ainda usa `TouchEnabled`; troque quando mexer no arquivo.
9. **Analógico sempre livre (regra do usuário, 10/12):** o joystick do celular não pode ser coberto nem interrompido por menu, HUD ou
   tela de recompensa. A pessoa tem que andar normalmente com qualquer UI aberta. Mantenha `UiLayout.touchZones` livre.
10. **Indicador de nível colorido (verde/vermelho/cinza, ideia nova, ainda sem spec):** fica CENTRALIZADO na tela, no topo, no centro,
    a não ser que se proponha solução melhor para a centralização (explicar o motivo no relatório). Não implementar antes do spec.

---

## 3. Componentes da casa (`src/client/Ui`)

| Função | Use para |
|---|---|
| `Style.block(name, theme, size, z, radius?, glint?)` | Bloco pintado (gradiente, studs, borda, brilho). Base de todo painel/botão novo. |
| `Style.paint(target, theme, radius?, glint?)` | Pintar um Frame que já existe com o mesmo visual. Glint ligado por padrão. |
| `Style.flat(root)` | Janela ou pop-up fora do `Menu.screen()`: tira studs, faixas paradas e listras de tudo dentro de `root` (também do que entrar depois). O botão verde `shopBuy` fica com studs. `Menu.window` e `PassModal` já vêm flat. **Nunca no HUD** (decisão do usuário, 25/12). |
| `Style.shopCaption(label, comprável)` / `Style.ownedCaption(label)` | Texto dos botões de compra. Verde vivo (`shopBuy`) é só de compra com Robux; regras em `ESTUDO-CORES-COMPRA.md`. |
| `Style.heavy(name, text, size)` | Texto do jogo: Montserrat Heavy branca, contorno preto 3 px. Padrão para tudo sobre o mundo. |
| `Style.label(name, text, size?)` | Texto com contorno da paleta; sem `size` vira TextScaled (14..96). |
| `Style.artButton(name, id, text, size, textSize)` | Botão com a arte do usuário (hover 1.04, aperto 0.93). |
| `Style.hudScale(gui)` / `Style.onResize(gui, fn)` | Escala do HUD pela altura da tela e pelo UI SIZE do Settings. |
| `Menu.window(title, icon, tabs, w, h, theme)` | Janela padrão: cabeçalho, abas, painel com rolagem, X. Cabeçalho e aba ativa na cor do botão do menu (SHOP vermelho vivo, com cartões em cores vibrantes e detalhes dourados, ver `Config/ShopPalette`; texto branco sempre com contorno escuro; INDEX e REWARDS roxo, SETTINGS grafite (cinza), OBJECTS ciano). Fundo cinza com leve tom por janela em `Config/WindowPalette`. A SHOP mostra uma oferta inteira por página (600x246); a rolagem parada só se alinha se já estiver quase na página (`ShopFxConfig.Scroll`). Toda janela nova usa esta. |
| `Menu.button(parent, theme, x, y, w, h, radius?, onClick?)` | Botão dentro de janela (centro como âncora, hover 1.04, aperto 0.93). |
| `Menu.block / label / paragraph / icon` | Peças de janela em coordenadas de design. |
| `Menu.exclusive(window)` | Só uma janela aberta por vez. |
| `Feedback.play(kind, target)` | Som + tremida + número de uma ação (tipos em `FeedbackConfig`). |

Temas: dois sistemas convivem (dívida conhecida). `Style.Themes` (tabelas Blue, Green, Yellow, Red, Purple...,
para `Style.button/panel`) e os nomes em minúsculo ("orange", "gold", "navy", "cyan", "red", "green", "purple",
"gray", "dark") para `Style.paint/block` e `Menu.*`. Em código novo use os nomes em minúsculo.

Cores de texto de recompensa: amarelo `255,228,90` (título), verde `150,255,120` (melhora), branco (nome).
Cor da forma: `TornadoConfig.Forms[i].Color`, avivada (`sat * 1.4`, valor 1) como no aro do HUD.

Ícones: das formas em `UiConfig.FormIcons`, da arte do HUD em `UiConfig.HudArt`, gerais em `UiConfig.Icons`.
Não use emoji em texto (a fonte pode não ter o glifo).

---

## 4. Layout

- **Hierarquia:** uma coisa principal por tela. Tamanho e cor dizem a ordem de leitura: título amarelo grande >
  imagem > nome branco > números verdes > dica pequena e meio transparente.
- **Sem caixa dentro de caixa (regra do usuário, 21/12):** caixa (`Style.paint`, `Style.block`, `Menu.block`) só no que
  é clicável e no card principal. Texto, ícone, barra, preço e bônus vão direto no card: sem fundo, contorno de caixa,
  textura ou faixa. Para agrupar, use `Menu.frame` (transparente); a leitura vem do contorno do texto
  (`Menu.label`/`Style.heavy`) e a barra é lisa (trilho + preenchimento). Lista do que falta: `docs/ESTUDO-CAIXAS-UI.md`.
- **Toque mínimo:** 44 px desenhado (48 para botões do HUD), medido **depois** da escala. Ícone pequeno pode ter
  área de toque maior e invisível em volta.
- **Texto mínimo:** 12 px desenhado. Atenção: `UITextSizeConstraint` e `TextSize` contam **antes** do UIScale.
  Texto 34 numa escala 0.38 vira 13 px. Confira `TextSize * escala`.
- **Escala por tela:** desenhe em coordenadas de design (HUD no mockup 958x191; janelas em px de design) e aplique
  **um** UIScale calculado (`Style.hudScale` ou o `fit` do `Menu.window`), com piso. Offset puro só dentro dessa
  caixa escalada. Nunca dois UIScale no mesmo objeto: pop e aperto vão num UIScale de um **filho**.
- **Centralizar na face, não no retângulo:** botões e cards têm uma faixa escura de profundidade embaixo
  (`Style.Depth`, 5 px). O centro vertical de ícone e texto é o da face elevada: use `Menu.mid(altura)`
  (= (altura - Depth) / 2) no `y`, nunca `altura / 2`. `Menu.window`, REWARDS e FREE GIFTS já usam; os outros
  botões ainda têm `y` fixo (migrar ao mexer neles).
- **Trocar ícone = trocar em todo o jogo (regra do usuário):** ao trocar um ícone, procure o id e o nome em todo o
  `src` (`MonetizationConfig.Icons`, `UiConfig.Icons/BuffHud/HudArt`, `WindConfig.Art`, janelas, HUD, avisos, compra)
  e troque todos os usos; no relatório liste onde ele aparece. Ícone repetido em dois Configs com ids iguais
  (Xp, Scrap, Gift, Chest, Gear) tem que mudar nos dois.
- **Quadrado é quadrado:** ícones com `UIAspectRatioConstraint` ou tamanho em offset; nunca escala nos dois eixos.
- **Texto sobre o jogo** sempre com contorno (`Style.heavy`). O contorno (UIStroke) **não** encolhe com UIScale:
  em telas pequenas um contorno 3-4 px fica pesado; prefira 2-3.
- **Clique:** use `Activated` (funciona em toque, mouse e controle), não `MouseButton1Click`.
- **Fundo que engole clique** só dentro da janela. Telas de recompensa: só o bloco recebe clique, o resto do
  mundo continua jogável.

---

## 5. Animação de UI

Use `Ui/Motion` e `UiConfig.Motion` para os tempos e as escalas. `Menu.button` e `Style.artButton` ja incluem a resposta ao toque. `Motion.accent` anima o icone separadamente. Para janelas, `Motion.panel` controla a escala de ajuste e a transicao juntas. Para avisos, anime o selo sem deslocar o botao.

### 5.1 Para que serve

Movimento tem 4 trabalhos. Se não faz nenhum, corte.

| Trabalho | Exemplo no jogo |
|---|---|
| **De onde veio / para onde foi** | Janela abre a partir do centro; sai encolhendo |
| **O que meu toque fez** | Botão afunda ao apertar |
| **O que olhar primeiro** | Na NEW LEVEL o título bate antes do tornado, que vem antes dos números |
| **Estado** | SKIP pulsando = oferta disponível; brilho girando = recompensa |

### 5.2 Verbos, tempos e easing

| Verbo | Uso | Easing | Duração |
|---|---|---|---|
| Entrar | algo aparece | `Quad Out`; `Back Out` para recompensa | 0.18–0.30 s |
| Sair | algo some | `Quad In` (ou `Quint In`). **Nunca `Back In`** (cresce antes de sumir, parece travado) | 0.10–0.18 s |
| Mover | algo visível muda de lugar | `Quad/Sine InOut` | 0.20–0.40 s, maior para distância maior |
| Resposta ao toque | apertar | afunda 0.06–0.10 s, volta 0.15–0.25 s | — |
| Ênfase / recompensa | pop, bate, estoura | `Back Out` (overshoot); `Elastic Out` só para algo pequeno e raro | 0.25–0.45 s |

- Saída = 0.6 a 0.75 do tempo de entrada. O jogador já decidiu sair; não o faça esperar.
- Menos de 0.08 s não se vê no celular a 30 fps. Mais de 0.6 s só em recompensa que o jogador está curtindo.
- `Back Out` tem overshoot fixo no Roblox. Num elemento grande, anime de 0.9→1 em vez de 0→1, ou use Quad.

### 5.3 Reveal em etapas (recompensa)

Recompensa boa é uma **sequência**, não tudo de uma vez. Molde (usado na NEW LEVEL):

| Etapa | O que acontece | Como |
|---|---|---|
| 1. Antecipação | brilho/raios abrem atrás | UIScale 0→1, `Back Out` 0.3 s |
| 2. Impacto | título **bate**: começa grande e transparente, encolhe até o tamanho certo | UIScale 2.4→1 `Quad Out` 0.2 s + transparência; **som** e tremida leve no fim |
| 3. Pop | objeto principal salta com overshoot e gira até parar | UIScale 0→1 + Rotation −35→0, `Back Out` 0.45 s |
| 4. Estouro | onda (anel que abre e some) e faíscas voando para fora | Size cresce + transparência →1, `Quad Out` 0.55 s |
| 5. Detalhes | nome sobe aparecendo; linhas de números estouram **uma a uma** com som | stagger 0.12–0.15 s |
| 6. Settle | tudo parado; só o brilho gira devagar (vida de fundo) | Tween linear em loop |
| 7. Dica | "TAP TO SKIP" aparece por último, discreta | fade 0.3 s |
| 8. Saída | some rápido | UIScale →0, `Quad In` 0.18 s |

- **Stagger:** 0.08–0.15 s entre itens, total da cascata até ~0.4 s. Mais que isso cansa.
- **Escala e rotação** dão mais energia que mover posição. Pop sempre em UIScale de um filho, nunca em `Size`
  (Size mexe no layout e nos filhos).
- **Brilho e raios:** discos transparentes na cor da recompensa + barras com `UIGradient` que somem nas pontas,
  girando com **um** Tween linear em loop (`RepeatCount = -1`). Pause o Tween quando a tela some.
- **Partículas de UI:** poucos Frames (8–12 losangos), criados uma vez e reaproveitados. Cada um: Tween de
  posição para fora + encolher + transparência. Nada de criar/destruir Instances a cada uso.
- **Tremida leve:** `Feedback.play(kind, { Gui = elemento, NoNumber = true })` com `Shake.Ui` de 3–7 graus.
  Balança só o elemento (rotação), não a tela. Tremida de câmera fica para impactos do mundo.
- **Som sincronizado:** o som toca no **momento do impacto** (fim do "bate", meio do pop), não no começo do
  Tween. Use `task.delay(at + tempo)` com a checagem de "ainda é esta tela". Cada tipo de som é um `Kind` no
  `FeedbackConfig` (ex.: `LevelUpSlam`, `LevelUpRow`) e entra na lista do `tests/Feedback.spec.luau`. Em linhas
  seguidas, suba o tom um pouco a cada uma (`Pitch = 1 + i * 0.12`): dá sensação de crescendo.

### 5.4 Pular e interromper sem quebrar

- Toda etapa usa `TweenInfo(..., DelayTime = at)` em vez de `task.delay`. Guarde os Tweens numa lista: pular =
  `:Cancel()` em todos e tocar a saída a partir de onde está.
- Sons e callbacks atrasados checam um `serial` (`if mine == serial`). Cada `show` e cada `close` soma 1.
- Uma tela nova cancela a saída em andamento da anterior antes de começar.
- Aceite o clique desde o primeiro quadro visível. Nunca trave input esperando a animação acabar.
- 10 toques por segundo têm de terminar no último estado pedido.
- Ao reabrir, **reponha o estado inicial** de tudo (escala, transparência, posição) antes de tocar de novo.

### 5.5 Movimento reduzido e o que evitar

- `GuiService.ReducedMotionEnabled`: mostre o estado final direto (sem pulos, faíscas, tremida). Fade é aceito.
- Evite: animar tudo junto (some a hierarquia); loop pulsando em vários elementos ao mesmo tempo (só o que pede
  ação pulsa, ex.: SKIP, EVOLVE); loops por `RenderStepped`/`task.wait` quando um Tween em loop resolve; animar
  `Size` de painéis; overshoot em saída; mais de 3 flashes por segundo.
- Idle (raios, pulso) pausa quando escondido.

---

## 6. Telas existentes (referência rápida)

| Tela | Arquivo | Notas |
|---|---|---|
| HUD de XP, EVOLVE, SKIP, janela REBIRTH | `City/TornadoClient.luau` (`buildHud`) | Mockup 958x191 com UIScale `hudScale` |
| HP, SKILL, BLAST, coroa do líder | `City/PvpClient.luau` | No toque: HP com escala x0.75; SKILL/BLAST por tamanho de viewport |
| NEW LEVEL | `City/LevelUpScreen.luau` + `UiConfig.LevelUp` | Sem fundo; entrada em etapas; desvia do HUD com `LevelUp.place` |
| Tela de morte + REVIVE & EVOLVE | `City/DeathScreen.luau` | 500x380 com UIScale que encolhe para caber (10/12) |
| SHOP / INDEX / SETTINGS | `Ui/ShopMenu`, `Ui/IndexMenu`, `Ui/SettingsMenu` | `Menu.window`; abre/fecha sem animação |
| OBJECTS e carteira | `City/WindClient.luau` | Janela própria 990x540, não usa `Menu.window`. INVENTORY sem rolagem: `Ui/ObjectGrid` (grade ou páginas, também no INDEX > OBJECTS) + cartão do objeto escolhido |
| Botões do menu | `Controllers/MenuController.luau` | Grade 2x2 em (10 px, 42% da altura) |
| Avisos, toast, popup | `Ui/Screens.luau` + `Controllers/InterfaceController.luau` | NoticesUI |

---

## 7. Checklist antes de entregar UI

- [ ] Arquivos anotados no `TAREFAS.md` antes de editar.
- [ ] Retângulos calculados em 667x375 e 1920x1080: nada encosta (8 px), nada sai da tela, analógico e pulo livres.
- [ ] Toques ≥ 44 px e texto ≥ 12 px **depois** da escala.
- [ ] `ScreenInsets` definido; nada sob a barra do Roblox.
- [ ] Nenhuma caixa dentro de caixa: só botões e o card principal são pintados.
- [ ] Componentes da casa (`Style`, `Menu`); números e cores no Config.
- [ ] `Activated` nos botões; layout por `PreferredInput`.
- [ ] Animação: entrada ≤ 0.35 s (recompensa ≤ ~1.2 s no total), saída mais rápida com `In`, pular funciona no
      meio, estado inicial reposto ao reabrir, idle pausa quando some, movimento reduzido respeitado.
- [ ] Sem "+1" em clique; sem emoji em texto.
- [ ] Testado no Device Emulator (667x375, 844x390, 1920x1080) com o Play reiniciado.
- [ ] Seção marcada PRONTO no `TAREFAS.md` e o usuário sabe como ver no Studio. Sem commit.

---

## 8. Telas de teste

1920x1080, 1366x768, 844x390, 667x375 (mínima), mais um celular com entalhe deitado nos dois lados.
No Studio: aba Test > Device (Device Emulator), com o Play rodando. Skill `rbx-device-simulator-lua` automatiza.

## Barra de progresso (21/12)
Toda barra usa `client/Ui/ProgressBar.luau` (cápsula grossa): `ProgressBar.new(pai, x, y, w, h, cor, z)` e `Set(fração, texto, cor, segundos)`. Números e cores em `ProgressBarConfig`. Não desenhar barra à mão.

## Tamanho geral (22/12)
Peça nova de HUD usa `Style.compact(escala, piso)` (ou `UiLayout.shrink`): fatores em `UiConfig.Shrink`, piso = menor escala com texto >= 12 px / toque >= 48 px. Não encolher de novo o que já veio encolhido.
