# Auditoria inicial — 22/12/2026

Fonte: `Disaster_Evolution_Claude_Art_Direction_Final_Atualizado.md` (1673 linhas, lido inteiro) e 115 pranchas
(vistas todas). Cópias renomeadas por ID em `../refs/` (mapa do nome original em `refs/_origem.tsv`).

## Cobertura dos IDs: completa, sem duplicata

| Grupo | Esperado | Encontrado |
|---|---|---|
| T01–T14 CONCEPT (tornados) | 14 | 14 |
| C/G/P 01–14 CONCEPT (skins) | 42 | 42 |
| O01–O33 CONCEPT (Objects) | 33 | 33 |
| MOTION (O05,09,17,18,24,25,26,27,28,30,32,33) | 12 | 12 |
| Q01–Q14 STORYBOARD | 14 | 14 |

115/115. Nenhum arquivo idêntico (MD5). Os 14 níveis/nomes e os 33 ids batem com `TornadoConfig` e `WindConfig`.

## Nomes de arquivo que enganam
- `Meteor_concept_art_panels` é O30 Mini Black Hole.
- `Storyboard_for_firenado...` é Q08 Black Hole; `Storyboard_showing_void_storm...` é Q09 Ashfall.
- `Hurricane_storyboard_game...` é Q06 Typhoon.

## Faltas (citadas no documento, sem prancha)
- V01–V15 (biblioteca de VFX): citados uma vez, nunca definidos. Ignorados.
- `-MOTION` dos 14 tornados: não existe prancha; vale o texto do capítulo 6.
- `-COMPONENTS` das Q e `-HERO` separado: não existem; a CONCEPT faz o papel.
- Movimento dos 21 Objects restantes e efeitos de escudo/evolução: só texto.
- §0.2 item 8 diz que não há pranchas: trecho desatualizado.

## Pranchas que contrariam o documento (vale o documento)
| Prancha | Problema | Decisão |
|---|---|---|
| Q01 | quadro 5 tem estouro final; a skill não tem | sem explosão final |
| Q02 | quadros 5–6 desfazem o tornado | só a poeira some |
| Q04 | raio sai da nuvem do tornado | nuvem e raio verticais sobre o alvo |
| Q06 | cinza e 0–7 s; contrato 1,375 s, turquesa | usar só as formas |
| Q08 | sem anel de colapso 3,5R | adicionar |
| Q11 | inset de trajetória; área é fixa | ignorar inset |
| Q12 | dupla "viaja para a frente" | órbita a 4R em volta do jogador |
| Q13 | quadro 4 tem rajada frontal/segundo vórtice (proibido) | só presas orbitais |
| Q14 | cria um segundo tornado de magma | fissuras/erupções no chão, sem funil |
| O09 MOTION | avião diferente da CONCEPT | usar a CONCEPT |
| O33 MOTION | dragão verde; CONCEPT é roxo | usar a CONCEPT |
| O24 MOTION | torre inteira bate e some | torre fica; só segmentos caem |
| O18 MOTION | respingo de água e mira | arcos de contêiner até o alvo |

## Riscos de arte
- Nas pranchas T/C/P, várias formas têm quase a mesma silhueta (T01, T03, T09; C03, C04, C09, C10) e só a cor muda.
  A silhueta tem de vir do texto e da razão H/R de `TornadoConfig`, não da prancha.
- Breeze Paintball aparece tão densa quanto as formas grandes (o documento pede leve).
- Paintball usa estrelas regulares em P04; o documento pede respingo assimétrico.
- As pranchas são pintadas, com contorno e rebites; o modelo é low-poly chapado, sem contorno.
