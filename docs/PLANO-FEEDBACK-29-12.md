# Plano do feedback de 29/12

Situação: tudo o que ele decidiu está no código, sem commit nem publicação. A vida dos bots continua igual até ele testar.

## A. Corrigido no código

| Item | Causa | O que mudou |
|---|---|---|
| Tubarão torto | O corpo crescia e os ossos ficavam no tamanho original | Os ossos crescem junto. Foto: `docs/exemplos/correcoes-29-12/tubarao-depois-e-antes.jpg` (esquerda corrigido, direita com o bug) |
| FAST EVOLVE não desligava | O clique de quem já tem o passe não fazia nada | Liga e desliga, e a escolha fica salva |
| Quest completando do nada | O servidor contava 3 quests ao mesmo tempo (4 com VIP), e só uma aparecia | Só conta a quest que está na tela. A próxima começa do zero |
| Barril | Explodia dentro do tornado, com cubos pequenos | Sai pegando fogo, voa em até 3 prédios e explode neles |
| Destroços do carro | O PULL soltava blocos cinza de concreto | O carro se desmonta em lataria, portas, vidro e 4 rodas, na cor dele |
| PULL | O círculo desenhado era 1,6x maior que a área que machucava tornados | Um círculo só para tudo, com 65% do tamanho antigo |

## B. Para decidir

### 1. Bots que não morrem
Medido no jogo, no nível 14 e colado no bot o tempo todo:

| Bot | Golpes seguidos | Tempo |
|---|---|---|
| Fraco (nível 13) | 6 | 3,8 s |
| Igual (nível 15) | 8 | 5,3 s |
| Forte (nível 17) | cerca de 14 | cerca de 7 s |

Eles levam dano. Só que ninguém fica colado: o fraco foge, segurar o PULL deixa o jogador mais lento, o bot recupera 5% da vida por segundo depois de 4 s sem apanhar, e o alcance de 65% piora isso. Quem está mais de 3 níveis acima também não causa dano, e isso atinge justamente quem é claramente maior.

Proposta: bot com menos vida (fraco cai em 2 PULLs, igual em 4, forte em 6), sem recuperar vida durante 10 s depois de apanhar, e jogador maior sempre pode bater em bot. Luta entre jogadores não muda.

### 2. Animações dos botões
Hoje quase todo botão tem brilho a cada 6 s, balanço a cada 5 s e mola ao aparecer.

- Parados: INDEX, OBJECTS, SETTINGS, TOP, EVOLVE, SKILL, PULL, SPRINT, AUTO EVOLVE, vida e barra de XP. Continua só a resposta ao mouse e ao toque.
- Com animação: Starter Pack, SKIP LVL, XP FOREVER (animação nova), FAST EVOLVE sem o passe, SHOP (um pouco mais) e REWARDS só com prêmio para pegar.

### 3. Tamanho da interface
Diminuir HUD e janelas. No celular, os botões de toque têm um tamanho mínimo e não descem dele.

### 4. INDEX mais limpo
- COSMETICS: a skin grande no meio, a fila de skins embaixo e um botão só. Os textos de explicação saem.
- REBIRTHS: um rebirth por vez, com setas: a forma nova grande e até 3 prêmios com ícone. Sai a lista de cartões coloridos.
- FORMS, SKILLS e OBJECTS seguem a mesma regra: uma coisa grande por vez e pouco texto.

### 5. SHOP com prévia
- Bundle: o Baby Dragon aparece em 3D, grande, junto da skin.
- ADMIN: cada evento mostra a cena dele (vaca caindo, tubarão pulando, meteoro) no lugar do ícone pequeno.
- Passes: um desenho de antes e depois do efeito (por exemplo, 1 engrenagem e 2 engrenagens).

### 6. Prêmio do grupo
Hoje é 1,5x XP enquanto for membro. A ideia é AUTO SKILL: a skill sai sozinha quando recarrega, com botão de ligar e desligar. Em 23/12 o AUTO SKILL foi recusado como passe pago; aqui seria grátis.

### 7. Gears: ideias para apresentar
Hoje o jogador vê um aviso no 1º rebirth e um texto dentro da janela.

- **A. Primeira melhoria guiada.** No 1º rebirth ele ganha 10 Gears, uma seta leva ao objeto dele e ele aperta UPGRADE. A estrela sobe na tela e o objeto ataca na hora, mais forte.
- **B. Botão no próprio objeto.** Quando as Gears dão para melhorar, aparece uma seta verde em OBJECTS e no cartão do objeto, com "1 estrela para 2 estrelas" e o que melhora.
- **C. Toque na engrenagem.** Tocar no número de Gears abre um cartão com 3 desenhos: para que serve, onde usar e como ganhar (rebirth, quests e prédios).
- **D. Gears visíveis no mapa.** Quando um prédio solta Gear, a engrenagem voa até o contador.

Recomendação: A e B primeiro, C junto, e D só se ainda ficar confuso.

### 8. VIP
O passe VIP promete "4th daily goal" (uma quest a mais). Com uma quest por vez, isso perdeu o sentido. Como é item pago, precisa de outro benefício no lugar.

## Ordem sugerida
1. Bots e VIP.
2. Animações e tamanho.
3. Gears e grupo.
4. INDEX, com um exemplo antes de aplicar.
5. SHOP, com um exemplo antes de aplicar.

## Respostas do usuário (29/12)
- **Bots:** o problema é o alcance. O círculo desenhado era 1,6x maior que a área que machucava outro tornado. Corrigido no código: um círculo só, com 65% do tamanho antigo, para cidade e tornados. A vida dos bots fica como está até ele testar.
- **Grupo:** só AUTO SKILL. Sai o 1,5x XP, também de quem já é membro.
- **Tamanho:** HUD 30% menor. Janelas ficam como estão por enquanto (ele falou em 10% ou nem mexer).
- **Gears:** primeira melhoria guiada e aviso no objeto (ideias A e B). C e D ficam fora.
- **VIP:** quests pagam 2x no lugar da quest a mais.
- **Animações:** EVOLVE/REBIRTH só muda de cor quando fica pronto. O resto como na proposta 2.
- **INDEX:** quer ver exemplos de desenhos diferentes antes de decidir.
- **SHOP:** prévia da skill do dragão, da vaca funcionando e do tubarão funcionando. Sem antes e depois nos passes e sem botão TRY.

## Feito no código (29/12)
1. INDEX no desenho C: caminho das formas e rebirths, com 3 abas (TORNADOES, SKINS, OBJECTS). Saíram vida, dano, velocidade, tamanho e a descrição das skills.
2. HUD menor e botões parados. No celular diminuiu menos, por causa do tamanho mínimo de toque e de texto.
3. Grupo: só AUTO SKILL, com botão de ligar e desligar. O 1,5x XP saiu, também de quem já era membro. VIP: quests pagam 2x.
4. Gears: primeira melhoria guiada, objeto ataca sozinho logo depois, seta verde em OBJECTS e nos objetos, e textos que dizem para que servem e que vêm de Rebirth e Quests.
5. SHOP: dragão soltando fogo na última página do bundle; tubarão, meteoro e vaca destruindo uma casa nos cartões de ADMIN.

## Falta
- Ele testar os bots com o novo alcance do PULL.
- Celular de verdade e 2 jogadores.
- Ver com os olhos: barril, destroços do carro, janela do grupo e a troca de quest depois de pegar o prêmio.
