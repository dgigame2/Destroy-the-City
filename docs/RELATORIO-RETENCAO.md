# Relatório de retenção: rebirth 0 ao 10

Data: 21/12/2026. As seções 1 a 9 são só estudo. A seção 10 traz a avaliação final e o que foi mudado no jogo.

## 1. Resumo

1. **O conteúdo acaba cedo.** Pela conta, um jogador médio vê as 14 formas e faz os 10 rebirths em cerca de 44 minutos seguidos. O lento leva cerca de 1h20 e o rápido 33 minutos. Depois do rebirth 10 não há mais nada para desbloquear.
2. **Os presentes de 2x XP aceleram muito esse fim.** Sem eles, o jogador médio levaria cerca de 1h29. Com eles, passa praticamente o tempo todo com XP dobrado.
3. **O começo é rápido, o que é bom.** O risco dos primeiros 3 minutos é outro: muita informação de uma vez no nível 4 e um primeiro rebirth que chega antes de o jogador curtir o tornado grande.
4. **Do rebirth 3 ao 9 os ciclos são parecidos.** Em cada um, o jogador refaz todos os níveis antigos para ganhar uma forma nova no final.
5. **Os jogos do nicho explodem com uma ação clara, prêmio por sorte e base que rende dinheiro.** Mas também caem rápido. O Throw Food saiu de mais de 2 milhões de jogadores simultâneos para cerca de 13 mil em um mês.
6. **Primeira decisão a tomar:** a duração dos presentes de 2x XP. É só número no Config e é o que mais muda o tempo de jogo.

## 2. Como a conta foi feita

O simulador usa as funções puras de `Logic` e os números de `Config`: vida e XP dos objetos, curva de níveis, orbs, Scrap, Gears, caixas, quests, presentes, skills e PULL. Rodei 5 partidas por perfil. As tabelas mostram a do meio (mediana).

| Premissa | Lento | Médio | Rápido |
|---|---|---|---|
| Começa a andar | 10 s | 5 s | 2 s |
| Tempo indo de fato ao alvo | 40% | 60% | 88% |
| Escolha do alvo | o mais perto | melhor XP por segundo | melhor XP por segundo |
| Uso da skill | a cada 4 recargas, a partir do nível 3 | a cada 1,6 recarga | quase sempre |
| PULL (clique) | nunca | a cada 3 s | a cada 1 s |
| Aperta EVOLVE / REBIRTH | 8 s / 20 s depois | 3 s / 8 s | 0,8 s / 2 s |
| Pega o presente | 3 min depois | 45 s depois | 5 s depois |

**O que a conta não inclui:** ler textos, abrir menus por curiosidade, carregar o jogo, distração, morte em PvP, pausas entre sessões, cura dos prédios e os efeitos especiais dos objetos. O jogador real deve ser mais lento. Use os tempos para comparar trechos, não como previsão exata.

**Diferença para a ferramenta do projeto:** o `xprate` dá 335 minutos para o mesmo caminho. Ele não conta skill, PULL, orbs, buffs nem presentes. Por isso, calibrar só por ele faz o jogo parecer bem mais longo do que é.

**O que li do tutorial e pode mudar** (outro agente está mexendo; li às 18h19 de 21/12): `TutorialConfig`, `Logic/Tutorial`, `TutorialClient`, o começo de `FirstGuide`, `StarterCluster`, `Onboarding` e `ObjectCoach`. Não li o `OrbClient` por dentro. Os textos já dizem que prédio dá XP, mostram com brilho o que dá para quebrar e explicam quanto XP a orb deu. Ou seja, parte das reclamações do dono já está sendo tratada.

## 3. Linha do tempo

### 3.1 Do início ao primeiro rebirth

| O que acontece | Lento | Médio | Rápido |
|---|---|---|---|
| Nasce de frente para o alvo, a 10 studs | 0:00 | 0:00 | 0:00 |
| Destrói a primeira coisa (objeto pequeno, +2 XP) | 0:11 | 0:05 | 0:02 |
| Enche a barra pela primeira vez | 0:21 | 0:16 | 0:05 |
| Pega a primeira orb | 0:27 | 0:33 | 0:18 |
| Nível 2 | 0:29 | 0:19 | 0:06 |
| Nível 4, forma Dust Devil; o resto da interface começa a aparecer | 0:57 | 0:36 | 0:16 |
| Destrói o primeiro prédio de verdade | 1:05 | 0:38 | 0:19 |
| Nível 8, forma Tornado | 2:26 | 1:29 | 0:58 |
| Primeira quest paga | 3:34 | 1:16 | 0:27 |
| Primeiro presente pego (2x XP) | 4:00 | 1:45 | 1:05 |
| Nível 12, forma Supertornado | 4:01 | 2:10 | 1:31 |
| **Primeiro rebirth** | **6:09** | **3:03** | **2:03** |
| Abre a primeira caixa | 6:39 | 3:18 | 2:08 |

### 3.2 Do rebirth 0 ao 10

"R3" é o ciclo jogado com 3 rebirths feitos. "Forma nova" é quanto tempo do ciclo passa até ela aparecer.

| Ciclo | Forma nova do ciclo | Fim: lento | Fim: médio | Fim: rápido | Duração (médio) | Forma nova (médio) | O que o jogador faz | Risco |
|---|---|---|---|---|---|---|---|---|
| R0 | Dust Devil, Tornado, Supertornado | 6:09 | 3:03 | 2:03 | 3:03 | várias | Aprende, evolui 14 níveis | **Alto**: primeiros 3 min |
| R1 | Hurricane | 11:00 | 5:35 | 3:37 | 2:36 | 1:41 | Primeira caixa e primeiro objeto | Médio: perdeu o tamanho |
| R2 | Typhoon | 15:53 | 8:22 | 5:42 | 2:39 | 1:35 | Primeiro upgrade com Gears | Baixo: ainda há sistema novo |
| R3 | Firenado | 21:25 | 11:30 | 7:54 | 2:54 | 1:31 | Repete o ciclo | Médio: último sistema novo já passou |
| R4 | Void Storm | 25:37 | 15:12 | 10:46 | 4:02 | 2:22 | Repete; Scrap começa a sobrar | Médio |
| R5 | Ash Twister | 31:29 | 19:12 | 13:39 | 4:05 | 2:54 | Repete; orbs já dão metade do XP | **Alto** |
| R6 | Maelstrom | 37:46 | 24:17 | 17:29 | 5:05 | 3:28 | Repete; Gears se acumulam | **Alto** |
| R7 | Reefbreaker | 43:57 | 28:57 | 21:04 | 5:08 | 4:16 | Repete | **Alto** |
| R8 | Twin Vortex | 56:20 | 34:37 | 24:48 | 4:54 | 3:43 | Repete; no lento o ciclo dobra para 12 min | **Alto** |
| R9 | Obsidian Fang | 1:07:36 | 39:48 | 28:50 | 5:18 | 4:10 | Repete, com o fim à vista | Médio |
| R10 | Magma Titan | 1:19:59 | 43:45 | 33:12 | 4:05 | 3:11 | Última forma; barra final cheia | **Muito alto**: acabou |

Variação entre partidas: o fim ficou entre 1:09 e 1:21 no lento, 42:33 e 46:04 no médio, 31:41 e 35:20 no rápido.

### 3.3 Efeito dos presentes de 2x XP

| Uma partida por perfil | Fim com presentes | Fim sem presentes |
|---|---|---|
| Lento | 1:09 | 1:49 |
| Médio | 0:43 | 1:29 |
| Rápido | 0:34 | 1:16 |

### 3.4 Outros achados da conta

- **Orb passa a valer mais que destruir.** No jogador médio, as orbs dão cerca de 5% do XP no R0, metade no R5 e 70% no R9. O motivo é que a orb dá uma porcentagem da barra e a barra cresce muito.
- **As caixas não acompanham o jogo.** O jogador compra só 3 ou 4 na corrida inteira. O preço sobe mais rápido do que o Scrap entra.
- **Os Gears sobram.** Chegam a centenas sem uso, porque faltam objetos para melhorar.
- **O login diário dá só XP nos dias 1 a 3.** Isso acelera um conteúdo que já é curto. O primeiro prêmio de Scrap vem no dia 4 e a primeira caixa no dia 5.

## 4. O que os jogos do nicho fazem

### 4.1 Nomes e números

Os dois nomes citados estão certos. Números lidos em 21/12/2026 na API pública do Roblox, salvo indicação.

| Jogo | Criado | Visitas | Jogando agora |
|---|---|---|---|
| [Snipe For Animals](https://www.roblox.com/games/134649509355224) | 14/11/2026 | 264 milhões | cerca de 189 mil |
| [Throw Food For Animals](https://www.roblox.com/games/120219252362013) | 18/09/2026 | 663 milhões | cerca de 13 mil |
| Steal An Egg | 25/07/2026 | 13,7 bilhões | cerca de 350 mil |
| 99 Nights in the Forest | 04/03/2025 | 31 bilhões | 164 mil |
| Steal a Brainrot | 16/05/2025 | 75 bilhões | cerca de 100 mil |
| Be a Tornado | 01/06/2024 | 74,5 milhões | 21 |
| Just Tornadoes | não anotado | 80 milhões | 556 |

- O pico do Throw Food foi de 2,4 a 2,5 milhões, conforme o [RoTrends](https://www.rotrends.com/game/10766972131/Throw-Food-For-Animals) e [esta análise em vídeo](https://www.youtube.com/watch?v=ZsElKQMGbkA).
- A sessão média é de 12,8 min no Throw Food e 15,4 min no [Steal An Egg](https://www.rotrends.com/game/10563114921/Steal-An-Egg).
- O [RoWatcher](https://rowatcher.com/games/10776692342/snipe-for-animals) registra máximo de 1,2 milhão no Snipe. Os sites de rastreio discordam entre si, então trate picos como aproximados.
- **Inferência:** tornado atrai visitas, mas os jogos do tema seguram pouca gente. O tema ajuda no clique; o que falta é motivo para ficar.
- **Inferência:** com sessões de 13 a 15 minutos, nosso conteúdo dura de 3 a 6 sessões.

### 4.2 Primeiros 60 segundos (visto nos vídeos)

Vídeos: Snipe ([1](https://www.youtube.com/watch?v=rCXwcQDtZM4), [2](https://www.youtube.com/watch?v=zrqHMkrJGwE)), Throw Food ([1](https://www.youtube.com/watch?v=-CbwebP8Ojk), [2](https://www.youtube.com/watch?v=55cCOFQ6pzk), este só pela legenda) e [Steal An Egg](https://www.youtube.com/watch?v=eTTJvEhVrTw). São editados, então os tempos são aproximados.

- A primeira ação é o verbo do nome do jogo, em 10 a 20 segundos.
- O primeiro prêmio sai em 20 a 40 segundos, com animação, raridade e quanto rende por segundo.
- Há uma instrução curta por vez no topo e setas no chão.
- A tela tem poucos botões: loja, índice e pouco mais.

### 4.3 O que prende e o que derruba

| Peça | Como aparece neles | Temos hoje? |
|---|---|---|
| Loop | Agir, ganhar bicho por sorte, a base rende, treinar, próxima área | Sim, mas sem sorte e sem renda |
| Recompensa | Raridade, tamanho e variante; dá para sair algo raro cedo | Parcial: caixas e queda rara de objetos |
| Progressão | Barra da próxima área sempre visível | Sim: próxima forma no HUD |
| Motivo para voltar | Dinheiro ganho offline (visto no Steal An Egg) | Não |
| FOMO | Relógio do próximo evento e eventos com o dono do jogo ao vivo | Não |
| Social | Base e bichos dos outros à vista; ranking | Parcial: ranking, PvP e bônus de amigo |

**Por que ficaram famosos (inferência):** o nome já explica o jogo, a sorte rende bons vídeos de reação e o loop se entende sem ler.

**Por que caem:** a análise em vídeo do Throw Food aponta loop único sem profundidade, evento que ensina a só jogar durante o evento, venda de atalho para o único conteúdo e muitos clones. É opinião do autor, mas combina com a queda dos números. O alerta vale para nós: loop único e conteúdo que se pula.

### 4.4 O que o Roblox diz

- A [descoberta](https://create.roblox.com/docs/en-us/discovery) pesa quem sai em menos de 60 s e entre 61 e 180 s, os dias em que a pessoa volta (dia 1, 2 a 7, 8 a 28) e o tempo de jogo. Jogar com amigos também conta.
- Em junho de 2026 a janela de avaliação passou [de 7 para 28 dias](https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox). Conteúdo de uma tarde pesa contra.
- O [guia de início](https://create.roblox.com/docs/en-us/production/game-design/onboarding) pede ensinar o quê e o porquê, chegar logo à diversão e deixar o jogador querendo mais.
- O [guia de retenção](https://create.roblox.com/docs/en-us/production/analytics/retention) liga o dia 1 ao começo e ao loop, e o dia 7 à progressão. Também avisa que progressão rápida demais esgota o conteúdo.

## 5. Onde o jogador pode sair, do mais grave ao menos

1. **Depois do rebirth 10 (33 a 80 min).** Não há próxima meta. Quem mais gostou do jogo é quem chega aqui, muitas vezes já no primeiro ou segundo dia.
2. **Primeiros 60 segundos.** O lento só derruba um prédio de verdade em 1:05. Antes disso quebra objetos de +2 XP, que não vendem a fantasia de tornado gigante.
3. **Nível 4 (0:16 a 0:57).** Sete partes da interface surgem em cerca de 6 segundos, logo após o resumo. A loja de objetos só serve depois do primeiro rebirth, e as quests pagam um Scrap que ainda não se pode gastar.
4. **Primeiro rebirth (2 a 6 min).** O jogador fica com a forma Supertornado por só 1 a 2 minutos e volta a ser pequeno. A janela mostra os ganhos, mas só na hora; antes disso há só o aviso do nível necessário.
5. **Do R5 ao R8.** De 65% a 80% de cada ciclo é refazer níveis já vistos. Nenhum sistema novo abre depois do R2.
6. **Fim da primeira sessão (13 a 15 min).** O jogador médio já está no R4. O jogo não deixa nada rendendo nem algo quase pronto para amanhã.
7. **R8 e R9 no jogador lento.** O ciclo salta de 6 para cerca de 12 minutos de uma vez.
8. **Orbs melhores que prédios (R5 em diante).** O melhor jeito de subir deixa de ser destruir a cidade.
9. **Caixas caras e Gears sobrando.** O jogador junta moeda e não tem no que usar.
10. **PvP após os 15 s de escudo.** Morrer tira 25% da barra. A conta não simula isso; precisa de teste com pessoas.

## 6. Ideias: aplicar ou não

Esforço: P (horas), M (dias), G (semanas). O impacto é estimativa minha, não medição.

### 6.1 Ajustes antes de lançar

| Ideia | Aplicável hoje? | Esforço | Impacto | Motivo |
|---|---|---|---|---|
| Encurtar os presentes de 2x XP ou trocar parte por Scrap | Sim, **o dono decide** | P | Alto | Quase dobra a duração sem criar conteúdo |
| Incluir skill, PULL, orbs e buffs no `xprate` | Sim | M | Alto | Hoje a calibração parte de um tempo irreal |
| Pôr um prédio pequeno de verdade como segundo alvo do início | Sim, **o dono decide** (muda nível mínimo ou mapa) | P | Alto | Dá a sensação de destruição antes dos 60 s |
| Espalhar a interface: loja de objetos só no R1, quests no nível 5 ou 6, oferta inicial depois do primeiro rebirth | Sim | P | Alto | Resolve o excesso do nível 4 |
| Antecipar o ganho do rebirth: mostrar a próxima forma no nível 12, não só na hora do rebirth | Sim; a janela de rebirth já mostra os ganhos | P | Médio | O jogador passa a querer o rebirth em vez de sentir perda |
| Mostrar no R0 que o Scrap será usado após o rebirth | Sim | P | Médio | Dá sentido às quests desde o começo |
| Limitar o XP das orbs nos níveis altos | Sim, **o dono decide** | P | Médio | Destruir volta a ser o melhor caminho |
| Baixar o preço das caixas do R5 em diante | Sim, **o dono decide** | P | Médio | Dá uso ao Scrap e aos Gears |
| Trocar o login dos dias 1 e 2 por Scrap ou caixa | Sim, **o dono decide** | P | Médio | Prêmio que fica é melhor motivo para voltar |
| Mais passos no funil: níveis 3, 4, 8 e 12, primeira caixa e rebirths 2, 3, 5 e 10 | Sim | P | Alto | O funil atual para no primeiro rebirth; sem isso não se vê onde saem |
| Botão de convidar amigos com o bônus de XP escrito nele | Sim; o bônus já existe e avisa quando muda, mas não achei convite no código | P | Médio | Jogar com amigos conta na descoberta |
| Thumbnail própria com tornado gigante e cidade | Sim | P | Alto | Sem clique não há jogador para reter |

### 6.2 Depois de lançar

| Ideia | Aplicável? | Esforço | Impacto | Motivo |
|---|---|---|---|---|
| Metas após o R10: títulos, maestria por forma, ranking por temporada | Sim, **primeira da fila** | M | Alto | Cobre a saída mais grave |
| Um sistema novo por volta do R4 e outro no R7 | Sim | G | Alto | Quebra a repetição do meio |
| Pular parte dos níveis antigos após vários rebirths | Só junto com conteúdo novo | M | Médio | Tira a repetição, mas encurta ainda mais o jogo |
| Scrap offline com limite de horas | Sim | M | Alto | Motivo simples para voltar amanhã |
| Evento de clima com relógio visível | Sim | M | Médio | Combina com o tema; manter bônus pequeno para não esvaziar o jogo normal |
| Objetos com variantes raras (dourado, gigante) | Sim | M | Médio | Traz sorte e coleção, bom para vídeos |
| [Notificações](https://create.roblox.com/docs/en-us/production/promotion/experience-notifications) personalizadas | Sim: jogo com 100 visitas ou mais, só 13+ que aceitaram | P | Médio | Exige algo pronto para avisar, como o Scrap offline |
| [Testes A/B](https://create.roblox.com/docs/en-us/production/experiments) de início e presentes | Quando houver público | M | Médio | Com pouca gente o resultado não prova nada |
| Landmarks | Já decidido para o primeiro update | G | Médio | Dá motivo de retorno na primeira semana |

### 6.3 Não recomendo

| Ideia | Motivo |
|---|---|
| Trocar o loop por bichos e base com renda | Vira outro jogo e entra em um nicho cheio de clones |
| Evento com bônus enorme toda semana | Ensina a jogar só no evento e queima nosso conteúdo curto |
| Vender mais atalhos de XP agora | Vende o fim do jogo mais cedo |
| Contagem regressiva falsa, prêmio garantido que finge ser sorte | Engana o jogador |
| Sorteio pago sem mostrar chances | O Roblox exige [mostrar todas as chances](https://create.roblox.com/docs/production/monetization/paid-random-items) e respeitar bloqueios por região, inclusive em moeda comprada com Robux |

## 7. Ordem sugerida

1. **Pequenas, sem decisão de design:** mais passos no funil, espalhar a interface, antecipar o ganho do rebirth e explicar o Scrap. Esperar o agente do tutorial terminar, porque os arquivos são os mesmos.
2. **Dono decide os números** da seção 8. Depois, rodar a conta de novo.
3. **Teste com 5 a 10 pessoas novas**, sem ajuda, anotando o minuto em que cada uma para.
4. **Lançar** e olhar funil, saída em 60 e 180 s e retorno no dia 1.
5. **Primeiro update:** metas após o R10 e Scrap offline.

## 8. Perguntas ao dono

1. Quanto tempo você quer que um jogador médio leve até o rebirth 10? Sugestão: pelo menos 3 a 5 horas.
2. Posso propor números novos para os presentes de 2x XP? Hoje eles somam até 30 minutos acumulados.
3. O primeiro rebirth deve continuar em 3 minutos ou ir para 6 a 8?
4. As orbs devem continuar sendo o melhor XP no fim do jogo?

## 9. O que não foi conferido

- Não houve Play no Studio, teste com jogadores reais nem simulação de PvP.
- Não testei os ajustes sugeridos; os impactos são estimativas.
- Os vídeos são editados e mostram criadores de conteúdo, não jogadores comuns.
- Se o tutorial ou os números do Config mudarem, as tabelas precisam ser refeitas.

## 10. Avaliação dos pontos fracos

Feita em 21/12/2026, do rebirth 0 ao 10, conferindo no código os mapas dos agentes e as seções acima. Os tempos vêm da conta da seção 3, não de jogadores reais.

### 10.1 Pontos fracos, do pior ao menor

| # | Onde | Por que é fraco | Situação |
|---|---|---|---|
| 1 | Fim, depois do rebirth 10 (33 a 80 min) | O HUD mostra "MAX FORM" e a barra só acumula XP. Não há outra meta | Dono decide: exige conteúdo novo |
| 2 | Ritmo geral | Os presentes dão 53 minutos de XP em dobro nos primeiros 15 minutos de sessão (com teto de 30 acumulados) e cortam a duração quase pela metade | Dono decide |
| 3 | Rebirths 5 a 8 | De 65% a 80% do ciclo repete níveis já vistos. Só mudam uma forma e uma caixa. A velocidade para de subir no rebirth 4 | Dono decide |
| 4 | Primeiro rebirth (2 a 6 min) | O jogador perdia o tornado grande sem saber o que ganharia: a próxima forma era uma silhueta preta | **Melhorado** |
| 5 | Nível 4 | Loja, SKIP e Starter Pack apareciam em menos de 6 segundos, junto com o fim do tutorial | **Melhorado** |
| 6 | Volta no dia seguinte | Nada rende offline e o login dos dias 1 a 3 só dá XP | Dono decide |
| 7 | Orbs do rebirth 5 em diante | A orb paga uma parte da barra do nível atual, e a barra cresce muito. Destruir deixa de ser o melhor caminho | Dono decide |
| 8 | Scrap e Gears | A caixa sobe de 500 a 16.000 Scrap, o jogador compra 3 ou 4 na corrida inteira e os Gears sobram | Dono decide |
| 9 | Medição | O funil parava no primeiro rebirth, então os itens 1, 3 e 8 não apareceriam nos dados | **Resolvido** |

### 10.2 Correções aos estudos anteriores

- **Quests não aparecem no rebirth 0.** O painel só abre no rebirth 1. As linhas das seções 3.1 e 5 que falam de quest paga antes disso não valem para o jogo atual.
- **Também não há Scrap no rebirth 0.** Prédio não paga Scrap e a carteira fica escondida. O problema real era a falta de explicação no botão OBJECTS travado e na janela do rebirth.
- **A orb cresce com o nível.** O mapa de progressão dizia que ela fica irrelevante do rebirth 3 em diante. É o contrário: `OrbService` usa a barra do nível atual.
- **As formas novas não são mais surpresa preta.** Só fica em silhueta a forma que depende de mais de um rebirth, o que hoje não acontece em nenhum ciclo.

### 10.3 O que mudou no jogo

| Mudança | Onde |
|---|---|
| Funil `Progress` com 13 passos: entrada, primeira destruição, níveis 2, 3, 4, 5, 8 e 12, rebirths 1, 2, 3, 5 e 10. Funil separado `FirstCrate`: rebirth 1 e primeira caixa comprada | `AnalyticsConfig`, `server/Analytics` |
| Entrada das UIs depois do resumo do nível 4: OBJECTS 0 s, INDEX 2,2 s, SETTINGS 4,4 s, REWARDS e fim do tutorial 7,2 s, SHOP 13 s, SKIP 20 s, Starter Pack 28 s | `TutorialConfig.Reveal`, `RevealDone`, `TutorialClient` |
| Com uma janela aberta, o HUD não volta por cima dela durante essa entrada | `TutorialClient` |
| Próxima forma colorida no HUD a partir do nível 12 | `TornadoClient` |
| Aviso de 6 s ao chegar à última forma do rebirth 0: "REBIRTH AT LEVEL 14 UNLOCKS HURRICANE" | `TutorialConfig`, `TutorialClient` |
| OBJECTS travado diz "REBIRTH 1 OPENS OBJECTS: BUY THEM WITH SCRAP". Quem não pode comprar caixa vê só o requisito | `WindClient` |
| Janela do primeiro rebirth mostra "NEW: OBJECTS! +500 SCRAP" (o prêmio já existia, só não aparecia) | `TornadoClient` |
| Dica de equipar não manda abrir o INVENTORY quando ele já está aberto | `ObjectCoach` |

O funil mudou de nome de `FirstMinutes` para `Progress` porque os números dos passos mudaram. No painel do Roblox, os dados antigos ficam no nome antigo.

### 10.4 Perguntas ao dono

1. O que o jogador faz depois do rebirth 10: títulos, maestria por forma ou ranking por temporada?
2. Quanto tempo até o rebirth 10? A sugestão continua em 3 a 5 horas. Disso dependem os presentes de 2x XP e a curva.
3. Os presentes de 2x XP podem ficar menores, ou parte virar caixa?
4. O primeiro rebirth fica em cerca de 3 minutos ou vai para 6 a 8?
5. A orb pode ter um teto de XP nos níveis altos?
6. O preço das caixas pode cair do rebirth 5 em diante?
7. O login dos dias 1 a 3 pode dar algo que fica, como uma caixa?
8. O Starter Pack e o SKIP devem esperar o primeiro rebirth? Hoje só foram adiados em segundos.
9. Qual sistema novo entra por volta do rebirth 4 e do 7?

### 10.5 Verificação

- **Conferido no Play**, com níveis simulados só na tela do cliente: ordem e tempos da entrada das UIs, janela aberta durante a entrada, próxima forma colorida, aviso do nível 12 e textos da janela de rebirth. O save não foi usado.
- **Check:** 1658 testes passaram, 0 erros e os mesmos 9 avisos antigos do Selene.
- **Não conferido:** celular, conta nova real do nível 1 ao rebirth 1, o aviso do OBJECTS travado e a dica de equipar na tela, os dados no painel do Analytics, os tempos das tabelas e o PvP. A captura do Studio não desenhou o mundo 3D, nem no Edit; só a interface foi vista.
