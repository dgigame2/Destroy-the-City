# Contexto — redesign de UI, Shop e caixas (16/12/2026)
Fonte: C:\Users\Win11-User\Downloads\Prompt_Claude_Disaster_Evolution_UI_RNG.md. Nada commitado.

## Feito (protótipo: 1 painel, 1 passe, 1 caixa)
- Abertura de caixa (WindClient.playOpening/openCrate/placeCard): linha do tempo com os.clock (pouso 0,14, balanço 0,37, abre 0,70, revela 0,85, 90 ms entre prêmios, ~1,2 s até legível). Config em `WindConfig.Opening`.
  Pedido pendente mostra só a caixa apertada; falha devolve o controle com toast. SKIP (botão e toque na cena) só durante a animação, cancela o resto e mostra o resumo; OK só no resumo. BUY 3 = uma cena, 3 cartões juntos, uma tremida. Fechar a janela invalida a cena (geração).
  Sorteio, preço, saldo e remote WindCrate intactos. Faltam variações por caixa (bandeirinha, hidrante, vento do avião), NEW/STAR em silhueta, 3 linhas compactas no celular.
- Shop > PASSES (ShopMenu.passes): cartão no estilo V4 (título, disco claro com ícone, benefício, botão), cor por passe (`Pass.Theme`), VIP com resumo + DETAILS (`Pass.Short`). Textos curtos novos em MonetizationConfig.
## Não feito
Loja em rolagem vertical única, Starter como faixa, bundles, Forever XP em degraus, Admin em grade; atalhos HUD; Index 72/28; aba CRATES em vitrine; capturas antes/depois, gravação.
## Referências conferidas
V1-V4 existem; frames em docs/ui-redesign/ref (V3 8s, V4 32,14/37,5 etc.). Antes: docs/ui-redesign/antes/hud.jpg.
## Testes
`lune run check fix`: 1516 passaram, Selene 0/0, "Pipeline completo: tudo OK". fwjelaa-check.ps1 não existe no caminho.

## Leva 2 — validado no Studio (16/12)
- Play reiniciado, Rojo sincronizado. Caixa 1x e BUY 3 + SKIP testados: Scrap debitado uma vez (500 e 1500), resumo igual com e sem pular, OK fecha.
- Corrigido na validação: ícones dos passes estavam no canto (Menu.icon usa o centro); texto do SKIP sumia sob a pele (label filho); halo da revelação cinza demais; SKIP movido para o canto inferior direito (não cobre o saldo).
- Capturas: docs/ui-redesign/antes (hud, shop_bundles, crates) e docs/ui-redesign (depois_passes, depois_caixa_abrindo, depois_buy3_resumo).
- Teste no Studio: cliques do MCP usam coordenadas da tela do Studio; para botões duplicados use `execute_luau` para achar AbsolutePosition. Opening/Skip/Ok em `Menus.Objects.Opening`.
- Não validado: celular 844x390/667x375, Low, movimento reduzido, sem som, 20 aberturas seguidas, rede lenta, fechar a janela durante a espera.

## Leva 3 — Shop em rolagem vertical (16/12)
- `Menu.window(..., shared)`: janela com painel único; aba só rola (`window.OnTab`) e `window.Mark` pinta a aba ativa pela rolagem.
- ShopMenu: Starter (faixa `StarterCard.strip`, ~38% arte), Gamepasses 2 col, Bundles, Forever XP, Admin em um só ScrollingFrame, cápsulas de seção; refresh preserva CanvasPosition. Starter comprado some da lista.
- Visto no Studio: faixa Starter + Gamepasses OK (docs/ui-redesign/depois_shop_starter.jpg). Textos dos chips foram refeitos em 2 linhas depois (não reconferido).
- Pendente na leva: conferir rolagem por aba, Bundles/Forever/Admin no painel único, 844x390/667x375.

## Leva 3b — validação da rolagem (16/12)
- Bug achado e corrigido: CanvasPosition é em pixels da tela, CanvasSize/tops em pixels do painel (UIScale da janela); as abas paravam ~260 px antes. Agora converte por AbsoluteCanvasSize/CanvasSize (ShopMenu `factor()`), e a última aba acende no fim da lista.
- Validado no Studio: abas STARTER, BUNDLES e FOREVER XP rolam até o topo da seção e acendem. Capturas: docs/ui-redesign/depois_shop_*.jpg.
- Não validado: celular 844x390/667x375 (a janela escala por Menu.fit; em 667x375 o fator é ~0,72, texto de 12 px cai para ~9 px — pendente re-layout), Low/movimento reduzido, 20 aberturas seguidas, rede lenta.

## Leva 4 — celular 667x375 (16/12)
- Menu.window encurta o desenho em tela baixa; pedido pendente da caixa com timeout de 15 s (`Opening.RequestTimeout`).
- Medido num Play (simulador 667x375): janela SHOP em escala 0,675 (a largura é o limite: safe insets do aparelho), altura já no mínimo. Texto efetivo 9-10 px em chips, abas e rótulos (meta 12). Capturas: docs/ui-redesign/depois_shop_667x375.jpg.
- Causa: conteúdo de 536 px + coluna de abas de 184 px fixos. Caminho: em largura curta virar abas em faixa no topo (libera ~184 px) e subir PW; cartão de Admin (10,5) ainda estoura.
- Cliques do MCP não abrem botões em modo touch: abrir a Shop com a tecla B.
- Caixa/abertura não testadas em 667x375 (BUY exige toque).

## Leva 4b - abas em faixa no topo e cartao de Admin (UI/RNG)
- Menu.window: em tela estreita (largura/altura util pequena) a coluna de abas vira faixa horizontal no topo (icone + nome), painel ocupa a largura toda. Janelas de 1 aba nao mostram faixa. Vale para todas as janelas que usam Menu.window (Shop, Index, Settings, Rewards...).
- Shop: cartao de Admin refeito (264x218, 2 colunas, texto 11 de design, botao 40 de altura).
- Medido em 667x375 (Play unico, dispositivo de teste removido, Play parado): faixa de abas funcionou; rotulos no Shop ficaram em 11 de design (~12 px reais); pane visivel pequeno (~133 px de altura), rola.
- RAM Studio: 2,89 GB no inicio, ~3,15 GB no fim.
- Ainda nao validado: outras janelas em modo compacto, caixa/abertura em 667x375, 844x390, Low/movimento reduzido. Chips do Starter ainda encostam na borda.
- Arquivos: src/client/Ui/Menu.luau, src/client/Ui/ShopMenu.luau. lune run check fix: tudo OK.

## Leva 5 - caixas no celular (UI/RNG)
- WindClient (janela OBJECTS): abaixo de ~80% da escala cheia entra o modo compacto (WindConfig.Compact): janela encolhe para a tela com escala fixa 0,85, cabeçalho 56, abas 44 px reais, coluna de slots some (eram só indicadores), lista e caixas usam a altura toda.
- Aba CRATES vira vitrine horizontal (ScrollingFrame): cartão 330 com caixa à esquerda, ODDS e 3 chances reais à direita, BUY 1 / BUY 3 com 46 px reais; a próxima caixa aparece pela borda. Largo continua igual.
- Abertura no estreito: 1x = cartão central; BUY 3 = três linhas compactas (ícone, nome, tag) acima do OK de 54. SKIP/OK com alvo de 54.
- Starter (StarterCard.strip): chips em 2 colunas (texto 12/11 sem encolher), faixa 216 de altura.
- Medido em 667x375 (Play único, 1x e BUY 3 ativados por GuiService.SelectedObject + Return; Play parado, dispositivo removido): nenhum rótulo abaixo de 12 px reais na janela; abas e fechar 44 px; sem sobreposição. RAM 3,09 GB no início, 3,32 GB no fim.
- Não rodado: 844x390 (mesma lógica; tela mais alta), SKIP no estreito, Low/movimento reduzido, 20 aberturas.
- Arquivos: src/client/City/WindClient.luau, src/shared/Config/WindConfig.luau, src/client/Ui/StarterCard.luau. check fix: tudo OK (1523 testes). Imagens: docs/ui-redesign/depois_crates_667x375_vitrine.jpg, depois_buy3_667x375_linhas.jpg, depois_caixa1x_667x375.jpg.

## Leva 6 - variações por caixa, marcas de resultado, validação geral (UI/RNG)
- Abertura: gesto por caixa (WindConfig.Opening.Gestures): Neighborhood levanta bandeirinha vermelha e treme uma vez na abertura; Public Works sopra duas rajadas laterais; Airport traça faixa de vento que curva para cima. Igual em todos os resultados da caixa (não promete Plane).
- Resultado: NEW! silhueta escura ganha cor + selo verde; STAR UP! objeto sobe girando, volta e a estrela dourada encaixa; +1 PIECE peça colorida encaixa no canto do ícone. Sem número (o servidor só confirma o tipo). Resumo do SKIP mostra os selos já no lugar. Teste: toda caixa tem gesto conhecido (Wind.spec).
- Menu.window: janela de painel único (REWARDS, STARTER) nunca troca de layout nem encolhe a altura (corrigido: REWARDS tinha abas sobrepostas e grade cortada no estreito).
- Validado (667x375 e 844x390, ativando por GuiService.SelectedObject + Return): SKIP no estreito, 1x e BUY 3, REWARDS corrigido, Starter 216 com chips em 2 colunas, Shop, INDEX (sem rótulo < 11,5 px; abas 41 px; não achei BACK, mostra detalhe + grade).
- Não deu: clique do CLAIM do DAILY (já reivindicado hoje no save: mostra TOMORROW, streak 2/7; não há como resetar sem comando que já faz o claim), INDEX 72/28 em tela larga, STAR UP!/NEW! ao vivo (dependem do sorteio).
- RAM Studio: 3,58 GB no início, 4,07 GB no fim (2 Plays por causa do conserto do REWARDS). Dispositivos de teste removidos.

- Leva 6b: ícones do DAILY no celular: eram 40 px reais (design 56); agora 68 (dia 7 = 76, arte com 2 caixas), cartão 132 de altura. RewardsMenu.luau. RAM 3,79 GB início.

## Leva 7 - DAILY sem corte, INDEX, CLAIM real (UI/RNG)
- DAILY (RewardsMenu): cartão 126, ícone 66 (dia 7 = 72), barra STREAK 16, botão 40 em y 150: tudo cabe em 667x375 sem corte (capturado, claimable e TOMORROW).
- CLAIM real: script temporário no servidor zerou LoginDay/Streak do jogador de teste; clique por SelectedObject+Return mostrou "YOU GOT 2x XP 5 MIN", botão virou TOMORROW (streak 2/7), BuffXp=2 por 5 min creditado uma vez. O prêmio do dia 2 é XP, não Scrap.
- INDEX: o que vi antes era a aba FORMS (layout antigo); 72/28 e BACK são da aba OBJECTS e funcionam (estreito: lista, toque abre detalhe com BACK; largo 1366x768: catálogo 72% + detalhe 28%). Ajuste: no detalhe estreito o BACK ficou em coluna à esquerda e a faixa de progresso some, o detalhe usa a altura toda (IndexMenu.luau; BackH 88 mantido pelo teste de alvo 44 px).
- +1 PIECE: peça agora usa a cor da caixa do objeto (azul na Neighborhood).
- Sem ver: NEW!/STAR UP! ao vivo (o sorteio só deu +1 PIECE).
