# Roteiro do jogo: do primeiro minuto ao Rebirth 10

Feito em 25/12/2026 a partir do código atual. Não é a gravação de uma partida.

**Sobre os tempos:** são de uma simulação (um robô que joga bem, sozinho, sem comprar nada). Jogador de verdade deve demorar mais, principalmente no começo.

## Resumo em uma tela

| Momento | Tempo simulado | O que muda |
|---|---|---|
| Entrar | 0:00 | Nasce Breeze, nível 1, na frente de uma construção pequena |
| Nível 4 | 0:43 | Dust Devil, tutorial acaba, menus aparecem |
| Nível 8 | 2:18 | Tornado |
| Nível 12 | 4:16 | Supertornado |
| Rebirth 1 | 6 min | Abre Objects, caixas e quests |
| Rebirth 2 | 14 min | Abre Gears |
| Rebirth 3 | 23 min | Ash Twister liberado |
| Rebirth 4 | 35 min | Firenado liberado |
| Rebirth 5 | 48 min | Reefbreaker liberado |
| Rebirth 6 | 1h02 | Maelstrom liberado |
| Rebirth 7 | 1h19 | Twin Vortex liberado |
| Rebirth 8 | 1h37 | Void Storm liberado |
| Rebirth 9 | 1h57 | Obsidian Fang liberado |
| Rebirth 10 | 2h19 | Magma Titan liberado, sem limite de nível |

O ciclo é sempre o mesmo: destruir → encher a barra de XP → EVOLVE → chegar ao nível máximo → encher a última barra → REBIRTH → voltar ao nível 1 mais forte.

---

# PARTE 1: O PRIMEIRO CICLO

## 1. Carregamento

- Aparece a logo, o mapa desfocado em movimento, nuvens e a barra "LOADING... N%".
- Quando já dá para entrar, aparece "CLICK ANYWHERE TO SKIP" (celular: "TAP ANYWHERE TO SKIP"; controle: "PRESS A TO SKIP").
- Quem carrega fica protegido de ataque.

## 2. Nasce (nível 1, Breeze)

- Nasce nos SUBURBS, virado para uma construção pequena que já consegue quebrar.
- Tem 15 s de escudo contra jogadores.
- Ganha a badge **Welcome**.
- O dano é automático: basta encostar. A skill (Q) e o PULL (clique) já funcionam.
- Quase todos os menus ficam escondidos para não confundir. O SKIP LVL (Robux) já aparece, em todo nível.
- Já começam a contar o tempo da skin grátis (10 min) e dos Free Gifts.

## 3. Tutorial (níveis 1 a 4)

1. "HIT THE GLOWING HOUSE": alvo brilhando e seta até ele. Sem alvo perto: "LOOK FOR A SMALL BUILDING". Dentro da SAFE ZONE: "FOLLOW THE ARROW".
2. Primeira destruição: "DESTROYED! YOU GOT XP". Badge **First Destruction**.
3. "BREAK BUILDINGS TO EVOLVE" até a barra encher.
4. Se passar perto de uma orb de um tipo novo, o jogo explica o que ela faz (uma vez por tipo, até o nível 3).
5. Barra cheia: "PRESS R OR CLICK EVOLVE" (celular: "TAP EVOLVE"). O texto aparece até 2 vezes; depois só o botão pulsa.
6. Depois do EVOLVE: "LEVEL UP!" em cima do tornado. O banner mostra "REACH LVL 4: DUST DEVIL!" ou "GLOWING = YOU CAN BREAK IT".
7. Nível 2: ensina o PULL com "HOLD CLICK, THEN RELEASE" (celular: "HOLD PULL, THEN RELEASE").
8. Depois de 1 s encostado numa construção: ensina a skill com "PRESS Q FOR SKILL" (celular: "TAP SKILL").
9. Parado 8 s (até o nível 3): "GO TO THE ARROW", com seta.

## 4. Nível 4: Dust Devil e fim do tutorial

- Tela "NEW TORNADO UNLOCKED!" com a forma, DAMAGE e HP antes e depois. Ela só aparece na primeira vez de cada forma.
- "BASICS COMPLETE!" e depois "REACH LEVEL 14 TO UNLOCK REBIRTH".
- Aparecem SETTINGS, REWARDS, SHOP, FREE SKIN e SPRINT.
- A janela REWARDS abre sozinha uma vez, em FREE GIFTS.
- Aviso "FREE SKIN!" com o tempo que falta.
- As casas passam a levar dano cheio (elas exigem nível 4).
- INDEX, OBJECTS, QUESTS e Starter Pack continuam escondidos até o Rebirth 1.

## 5. Níveis 4 a 14

| Nível | Forma | XP da barra | Raio (studs) | Dano por segundo | Velocidade | Tempo no nível |
|---|---|---|---|---|---|---|
| 1 | **Breeze** | 49 | 6,0 | 30 | 22,4 | 0:15 |
| 2 | Breeze | 54 | 6,6 | 38 | 23,4 | 0:14 |
| 3 | Breeze | 78 | 7,3 | 47 | 24,4 | 0:14 |
| 4 | **Dust Devil** | 158 | 8,0 | 59 | 25,5 | 0:20 |
| 5 | Dust Devil | 207 | 8,8 | 73 | 26,6 | 0:22 |
| 6 | Dust Devil | 304 | 9,8 | 92 | 27,8 | 0:25 |
| 7 | Dust Devil | 414 | 10,7 | 114 | 29,0 | 0:28 |
| 8 | **Tornado** | 450 | 11,8 | 143 | 30,3 | 0:27 |
| 9 | Tornado | 548 | 13,0 | 179 | 31,6 | 0:27 |
| 10 | Tornado | 779 | 14,4 | 224 | 33,0 | 0:35 |
| 11 | Tornado | 852 | 15,8 | 279 | 34,5 | 0:29 |
| 12 | **Supertornado** | 2.560 | 17,5 | 349 | 36,0 | 0:36 |
| 13 | Supertornado | 2.800 | 19,2 | 437 | 37,6 | 0:32 |
| 14 | Supertornado | 4.140 | 21,2 | 546 | 39,2 | 0:35 |

- O EVOLVE é manual. O XP continua somando com a barra cheia, e um EVOLVE sobe todos os níveis já pagos.
- Nível 2: veículos levam dano cheio. Nível 3: árvores. Nível 4: casas.
- Nível 8: badge **Real Tornado**.
- Cada forma nova muda o visual, a skill e o tamanho de prédio que quebra com dano cheio.

## 6. Nível 14: hora do rebirth

- Com a barra do nível 14 cheia, o botão vira "REBIRTH!" e aparece "PRESS R OR CLICK REBIRTH".
- A janela mostra: rebirths, XP, dano, novo nível máximo, "NEW: HURRICANE!" e "NEW: OBJECTS! +500 SCRAP".
- Aviso na janela: "BACK TO LEVEL 1 - BONUSES STAY".

**Zera:** nível e XP. **Fica:** Scrap, Gears, objetos, skins e compras.
O jogador volta a um ponto de nascimento e o jogo salva na hora.

---

# PARTE 2: DO REBIRTH 1 AO 10

Tabela geral. "Ciclo" é o tempo simulado para chegar àquele rebirth a partir do anterior.

| Rebirth | Ciclo | Nível máx. | Forma nova | XP | Dano em prédios | Velocidade | Gears ganhas | Caixa nova |
|---|---|---|---|---|---|---|---|---|
| 1 | 6:00 | 15 | Hurricane | 1,6x | +10% | +0,5 | nenhuma (500 Scrap) | Neighborhood |
| 2 | 7:45 | 16 | Typhoon | 2,6x | +20% | +1 | 10 (fixo) | Public Works |
| 3 | 9:30 | 17 | Ash Twister | 4,1x | +30% | +1,5 | 15 a 30 | Airport |
| 4 | 11:15 | 18 | Firenado | 6,6x | +40% | +2 (máximo) | 25 a 50 | Industrial |
| 5 | 13:00 | 19 | Reefbreaker | 10x | +50% | +2 | 35 a 70 | Financial |
| 6 | 14:45 | 20 | Maelstrom | 17x | +60% | +2 | 45 a 90 | Harbor |
| 7 | 16:30 | 21 | Twin Vortex | 27x | +70% | +2 | 55 a 110 | Ocean |
| 8 | 18:15 | 22 | Void Storm | 43x | +80% | +2 | 65 a 130 | Metropolitan |
| 9 | 20:01 | 23 | Obsidian Fang | 69x | +90% | +2 | 75 a 150 | Aerospace |
| 10 | 21:45 | 24+ | Magma Titan | 110x | +100% | +2 | 85 a 170 | Ultimate |

As Gears sobem do mínimo ao máximo se o jogador junta XP além do necessário no último nível (até 2 barras).

**Como cada ciclo se sente:** os níveis antigos voam e quase todo o tempo fica nos últimos. No caminho para o Rebirth 10, os níveis 1 a 14 passam em segundos, e os níveis 21, 22 e 23 levam 3:39, 5:23 e 6:50.

Níveis altos:

| Nível | Forma | XP da barra | Raio | Dano por segundo | Velocidade |
|---|---|---|---|---|---|
| 15 | Hurricane | 84,2 mil | 23,4 | 682 | 40,9 |
| 16 | Typhoon | 336 mil | 25,8 | 853 | 42,7 |
| 17 | Ash Twister | 962 mil | 28,4 | 1.066 | 44,6 |
| 18 | Firenado | 2,56 mi | 31,3 | 1.332 | 46,6 |
| 19 | Reefbreaker | 7,49 mi | 34,5 | 1.665 | 48,6 |
| 20 | Maelstrom | 17,3 mi | 38,0 | 2.082 | 50,8 |
| 21 | Twin Vortex | 40,7 mi | 41,9 | 2.602 | 53,0 |
| 22 | Void Storm | 116 mi | 46,1 | 3.253 | 55,3 |
| 23 | Obsidian Fang | 258 mi | 50,8 | 4.066 | 57,8 |
| 24 | Magma Titan | 477 mi | 56,0 | 5.082 | 60,3 |

Dano e velocidade sem os bônus de rebirth.

## Rebirth 1: Objects, caixas e quests

- Badge **First Rebirth**. Recebe 500 Scrap, o preço exato da primeira caixa.
- Aparecem INDEX, OBJECTS, QUESTS e Starter Pack.
- Prédios passam a dar Scrap. Objetos começam a cair da cidade.
- Guia com seta: OBJECTS → CRATES → "HERE: YOUR FIRST CRATE" → abrir → INVENTORY → "EQUIP TO GET THE BONUS" → "EQUIPPED! NOW CLICK X TO CLOSE".
- 40 s depois, guia das quests: "CLICK TO SEE YOUR QUESTS" e "DO THESE TO EARN PRIZES".
- Começa o Scrap offline: 60 por hora fora do jogo.
- Libera a compra da OP CRATE (Robux).
- **Neighborhood (500 Scrap):** Car 50%, Cone 30%, Mailbox 20%.
- Neste ciclo chega ao nível 15: **Hurricane**, badge Hurricane.

## Rebirth 2: Gears

- Cartão "GEARS UNLOCKED!" com 10 grátis.
- Guia: OBJECTS → "YOUR OBJECT" → "TO UPGRADE! GEARS MAKE OBJECTS STRONGER" → "YOUR OBJECT IS STRONGER!".
- Prédios podem soltar Gears (0,2% de chance). Quests passam a pagar Gears também.
- **Public Works (1.500):** Barrel 50% (explode), Hydrant 30% (jato de água), Truck 20% (vida).
- Forma do ciclo: **Typhoon** (nível 16).

A partir daqui, cada rebirth mostra "NEW CRATE" com seta até a caixa nova.

## Rebirth 3
- Forma: **Ash Twister** (17).
- **Airport (4.000):** Ice Cream 50% (PULL), Food Cart 30% (cura), Plane 20% (bombardeio ao usar Q).
- Região sugerida a partir do nível 17: FINANCIAL DISTRICT.

## Rebirth 4
- Forma: **Firenado** (18). O bônus de velocidade por rebirth chega ao máximo.
- **Industrial (5.000):** Oil Tank 55% (onda de pressão), Excavator 30% (Scrap a cada 8 quedas), Cooling Tower 15% (vida).

## Rebirth 5
- Badge **Rebirth 5**. Forma: **Reefbreaker** (19).
- **Financial (6.000):** ATM 55% (Scrap por minuto jogado), Armored Truck 30% (velocidade), Bank Vault 15% (mais Scrap por minuto).
- Região anunciada: INDUSTRIAL COMPLEX.

## Rebirth 6
- Forma: **Maelstrom** (20). No nível 20 cai o limite de diferença de nível no PvP entre dois jogadores 20+.
- **Harbor (7.500):** Container 55% (vida), Crane 30% (solta carga), Cargo Ship 15% (barragem ao usar Q).
- Região anunciada: MEGA PORT.

## Rebirth 7
- Forma: **Twin Vortex** (21).
- **Ocean (9.000):** Buoy 55% (cura com pouca vida), Submarine 30% (PULL), Cruise Ship 15% (XP e cura).

## Rebirth 8
- Forma: **Void Storm** (22), badge Void Storm. Skill Black Hole.
- **Metropolitan (11.000):** Bus 55% (XP), Train 30% (velocidade, explode), Skyscraper 15% (Mythic: XP, vida e barragem).
- Região anunciada: UPPER CITY.

## Rebirth 9
- Forma: **Obsidian Fang** (23).
- **Aerospace (13.000):** Helicopter 55% (ataques), Jet 30% (rajada ao usar Q), Rocket 15% (Mythic: PULL e barragem).

## Rebirth 10: o fim do conteúdo
- Badge **Rebirth 10**. Na janela, o nível máximo vira "NO LIMIT".
- **Ultimate (16.000):** Satellite 55% (XP e ataques do céu), Meteor 30% (Mythic: velocidade e explosões), Mini Black Hole 15% (Mythic: XP e singularidade ao usar Q).
- Chega à última forma no nível 24: **Magma Titan**, com badge. Tempo simulado total: 2h36.
- **Depois disso:** não há mais rebirth nem forma nova. Os níveis seguem até 100, cada barra com o dobro da anterior. Sobra completar objetos, caixas, quests, placar e PvP.

---

# PARTE 3: O QUE ACONTECE O TEMPO TODO

## Skills (Q)

| Nível | Forma | Skill | Recarga | O que faz |
|---|---|---|---|---|
| 1 | Breeze | Wind Burst | 4 s | Rajada para a frente |
| 4 | Dust Devil | Dust Dash | 8 s | Corrida de 1,4 s a 2,6x e explosão |
| 8 | Tornado | Vortex Slam | 10 s | Suga em volta e explode |
| 12 | Supertornado | Thunder Strike | 4,5 s | Raio onde você mira |
| 15 | Hurricane | Eye of the Storm | 15 s | Tempestade que te segue por 7 s |
| 16 | Typhoon | Tidal Surge | 10 s | Onda gigante para a frente |
| 17 | Ash Twister | Ashfall | 16 s | Nuvem de cinza por 5,9 s |
| 18 | Firenado | Inferno Spiral | 10 s | Tornado de fogo com rastro |
| 19 | Reefbreaker | Coral Crush | 10 s | Recife no ponto mirado |
| 20 | Maelstrom | Spiral Devastation | 11 s | Redemoinho de 5 s, onde você mira, que também recolhe orbs |
| 21 | Twin Vortex | Crosswind Collapse | 18 s | Dois ciclones por 6,5 s |
| 22 | Void Storm | Black Hole | 11 s | Buraco negro de 5 s, onde você mira, que suga prédios |
| 23 | Obsidian Fang | Fang Storm | 16 s | 5 presas girando por 6 s |
| 24 | Magma Titan | Volcanic Cataclysm | 12 s | Rachaduras de lava onde você mira |

Skill dá dano na cidade. Em jogador ela só empurra ou puxa, não tira vida.

## PULL (clique)

- Puxa o que está na frente e solta uma pequena explosão. Recarga de 0,6 s.
- Segurar até 1 s aumenta o alcance e a explosão em 1,5x, mas deixa o tornado mais lento.
- É o único ataque que tira vida de outro jogador.

## Cidade

- Um mapa só, com 11.647 objetos, de cercas a arranha-céus.
- Construção destruída volta em 30 s. Sem levar dano por 5 s, ela se conserta.
- Prédio grande demais para a sua forma leva só 20% do dano por degrau de diferença.
- XP dividido pelo dano que cada um causou. Cada jogador usa os próprios bônus.
- Pessoas andam, correm do tornado e são engolidas. É só visual.
- Sempre de dia. Não há ciclo de noite.

XP base por tamanho de construção:

| Tamanho | Exemplos | XP | Vida |
|---|---|---|---|
| Objetos pequenos | cercas, postes, carros, árvores | 2 a 8 | 16 a 64 |
| 1 | lojinhas, bangalôs | 13 a 14 | ~170 |
| 2 | casas, cafés | 37 | ~300 |
| 3 | escritórios, posto, igreja | 80 a 102 | 720 a 917 |
| 4 | apartamentos, hangar, guindaste | 302 a 334 | ~1,8 mil |
| 5 | fábrica, hotel, hospital, avião | 800 a 925 | 3,4 a 3,9 mil |
| 6 | torre de vidro | 1.600 | 8,3 mil |
| 7 | torre de escritórios | 1.750 | 9,3 mil |
| 8 | torres, shopping | 2.200 | 12,6 mil |
| 9 | museu, centro de convenções | 3.400 | 17 mil |
| 10 | torres gêmeas, navio de carga, usina nuclear | 4.900 | 22,5 mil |
| 11 | torre com antena, cruzeiro | 5.900 | 30 mil |
| 12 | arranha-céus | 8.600 | 40,5 mil |
| 13 | mega torres, estádio, centro espacial | 14 mil a 30 mil | 65 a 140 mil |

## Regiões

Ao entrar numa região aparece o nome e o nível indicado. Nada é bloqueado.

SUBURBS 1+ · CITY PARK 3+ · STADIUM 5+ · POWER PLANT 8+ · AIRPORT 9+ · FREIGHT YARD 9+ · DOWNTOWN 11+ · EAST TOWERS 12+ · FINANCIAL DISTRICT 17 a 19 · INDUSTRIAL COMPLEX 19 a 21 · MEGA PORT 20 a 22 · UPPER CITY 22 a 24 · CENTRAL PLAZA (SAFE ZONE).

**Onde o jogador nasce:** níveis 1 a 15 SUBURBS, 16 DOWNTOWN, 17 FINANCIAL DISTRICT, 18 a 24 UPPER CITY. Quem fica 15 s parado ganha uma seta grande até um alvo.

**SAFE ZONE:** ninguém luta nem destrói. Tem os placares MOST XP e MOST KILLS (top 10 global).

## Orbs

- 48 orbs em volta de cada jogador, só dele.
- XP: comum 0,2% da barra, rara 0,6%, épica 1,75%.
- Buff grátis no chão (raro): 2x XP por 15 s, 1,5x por 30 s ou 2x por 30 s.
- **Storm Orb** (grátis): primeira com 1 min de jogo, depois a cada 3 min. Dá 2x XP por 60 s. Aviso: "STORM ORB NEARBY! Grab it: 2x XP".
- **Orbs pagas:** 3 no mapa para todos, "3x XP ORB SPAWNED!" ou "2x DAMAGE ORB SPAWNED!". Encostar abre a compra.

## PvP

- Só luta quem tem até 3 níveis e até 2 rebirths de diferença. Se os dois forem nível 20+, o nível não importa.
- Vida: 100 no nível 1, cerca de 1.070 no 14 e 6.600 no 24. Volta 5% por segundo depois de 4 s sem dano.
- Cada PULL tira 12% da vida máxima de quem ataca. Entre iguais, são uns 9 golpes.
- Escudo de 15 s ao nascer e 2 s no EVOLVE. Com escudo não dá para atacar jogador.
- Matar dá +15% de XP de destruição por 30 s. A mesma dupla só rende de novo depois de 2 min. Primeira morte causada: badge **First Takedown**.
- Avisos de morte aparecem para todos ("X destroyed Y").
- **Coroa:** mostra o maior tornado do servidor. Precisa de 2 ou mais jogadores e não pode ter empate.

## Morrer

- Perde 25% do XP da barra atual. Nunca perde nível, forma, rebirth nem itens.
- A tela mostra quem matou, o XP perdido, quanto faltava e uma dica.
- Opções pagas: "REVIVE HERE" (7 R$) e "REVIVE & EVOLVE" (15 R$).
- Sem pagar, renasce em cerca de 3 s na região do seu nível.
- Uma caveira REVENGE marca quem te matou por 60 s.

## Objects

- Giram em volta do tornado e dão bônus. 1 espaço grátis, até 3 no total (os outros dois são pagos).
- Cada um vai de 1 a 5 estrelas, com cópias repetidas ou Gears.
- Vêm de caixas e da cidade. O primeiro de cada tipo que cai da cidade é garantido na 25ª vez que você destrói aquele objeto.
- Depois de 500 construções médias ou maiores, vem de graça um objeto que só existe em caixa.
- Limites somados: XP +100%, velocidade +40%, vida +50%, PULL +80%.
- Exclusivos: Cow e Shark (eventos ADMIN ou OP Crate), Baby Dragon (bundle Galaxy Dragon).

## Quests (Rebirth 1+)

3 ativas (4 com VIP). Ao coletar, entra outra na hora, sem limite por dia. Pagam Scrap ou 2 Gears.

Destruir 30 ou 80 construções · quebrar 60 ou 150 objetos pequenos · pegar 10 ou 30 orbs · usar Q 5 vezes · usar PULL 5 ou 15 vezes · evoluir 1 vez · encher 1 barra · pegar 1 orb de buff · jogar 5 min.

Pagam de 40 a 150 Scrap. As de destruir pagam mais conforme o nível (até 2,5x).

## Prêmios por tempo e por voltar

**Free Gifts (minutos na sessão; zera ao sair):**

| Minuto | Prêmio |
|---|---|
| 0 | 1,5x XP por 3 min |
| 3 | 1,5x XP por 5 min |
| 6 | 1,5x XP por 5 min |
| 10 | 1,5x XP por 10 min |
| 15 | 200 Scrap |
| 20 | 5 Gears e caixa Neighborhood |
| 60 | Caixa Airport e 2x XP por 15 min |
| 90 | Caixa Airport e 2x XP por 20 min |

**Daily (depois do tutorial; faltar um dia recomeça):**

| Dia | Prêmio |
|---|---|
| 1 | 1,5x XP por 5 min |
| 2 | 2x XP por 5 min |
| 3 | 2x XP por 10 min |
| 4 | 500 Scrap |
| 5 | Caixa Airport |
| 6 | 1.500 Scrap |
| 7 | 2 caixas Airport e 2.000 Scrap |

- Para quem volta, a janela do Daily abre sozinha.
- **Skin grátis Paintball:** 10 min jogados (soma entre sessões). Aviso "FREE SKIN READY!".
- **Scrap offline (Rebirth 1+):** 60 por hora, +30 por rebirth extra. Mínimo 10 min, máximo 8 h fora.
- **Menu ESC:** faixas "DAILY REWARDS WAITING!" e "YOUR LEVEL IS SAVED, COME BACK!". Ficar no jogo dá 3% da barra, a cada 10 min.
- **Amigos no servidor:** +10% XP por amigo, até +50%.

## Loja (Robux)

- **Starter Pack 79** (uma vez): 15.000 Scrap, 150 Gears, Barrel 3 estrelas, +1 espaço, 2x XP por 30 min de jogo, tag ROOKIE.
- **Passes:** 2x Scrap 249, 2x Gears 249, Lucky Drops 299, Quick Skill 349, Sprint 199, VIP 399, Auto Open 199.
- **Bundles:** Candy Swirl 199 (skin, +25% XP, +10% dano, +25% Scrap) e Galaxy Dragon 799 (skin, Baby Dragon, +100% XP, +25% dano, +100% Scrap).
- **Forever XP:** 2x 49, 3x 99, 5x 199, 8x 399, 12x 699, 20x 1.199.
- **Skip Level:** 2 a 15, conforme o nível. Sobe 1 nível; no nível máximo do rebirth, enche a barra e libera o REBIRTH.
- **OP Crate:** 19, 3 por 50, 10 por 139. Mini Black Hole 90%, Shark 5%, Cow 5%.
- **Espaços de objeto:** 149 e 249.
- **Pacotes:** Scrap de 3.000 (29) a 70.000 (499); Gears de 40 (29) a 1.200 (499).
- **Outros:** 2x XP 15 min 29, pegar todos os gifts 39, trocar quest 19, orbs de 3 a 5.
- **Presentes:** dá para comprar para outro jogador quase tudo, menos ADMIN.
- Quando alguém compra, os outros veem um aviso com botão para comprar igual.

**Eventos ADMIN (para todo o servidor, 2:30 cada):** x5 XP 199, x5 Scrap 149, Cow Party 99, Meteor Storm 299, Shark Attack 399, Shark & Cow Party 449. Nos quatro últimos, ficar na zona vermelha ou na poça dá prêmio, com 1% de chance do objeto do evento.

## Menus

- **INDEX:** FORMS, COSMETICS (skins e títulos), REBIRTHS, SKILLS, OBJECTS.
- **REWARDS:** FREE GIFTS e DAILY.
- **SHOP:** STARTER, PASSES, BUNDLES, FOREVER XP, PACKS, ADMIN, GIFTS.
- **SETTINGS:** gráficos, áudio, tamanho da UI, números de dano, tags, avisos e teclas.
- **Skins:** Default, Paintball, Candy Swirl, Galaxy Dragon.
- **Títulos:** ROOKIE, VIP, SWEET, DRAGON, SWEET DRAGON.

## As 10 badges

Welcome · First Destruction · Real Tornado (nível 8) · First Rebirth · First Takedown · Hurricane (15) · Void Storm (22) · Rebirth 5 · Magma Titan (24) · Rebirth 10.
