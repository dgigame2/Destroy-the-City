# Log de QA

## Objects O01–O16, rodada 1 (versions/r1)
Primeira rodada: sem melhora a comparar. Testes: qa/qa_test.py (pivôs, ilhas soltas, 96 px claro/escuro, régua ../blender); renders em qa/renders/. Desempenho é estimativa (sem aparelho).

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | problema/correção principal |
|---|---|---|---|---|---|---|---|---|---|---|
| O01 Car | R1 | 7 | 7.5 | 7.5 | 9 | 9 | 8.5 | 9 | não | perfil arredondado de hatch + para-lamas |
| O02 Cone | R1 | 9 | 9.5 | 9.5 | 9 | 8.5 | 9 | 9.5 | não | separar faixas em peça 'Bands' |
| O03 Mailbox | R1 | 9 | 9 | 9 | 9 | 9 | 8.5 | 9.5 | não | bandeira maior e poste mais claro |
| O04 Barrel | R1 | 9 | 9 | 9.5 | 9 | 9 | 9 | 9 | sim | aprovado |
| O05 Hydrant | R1 | 9 | 9.5 | 9.5 | 9 | 9 | 9 | 9 | sim | aprovado |
| O06 Truck | R1 | 8 | 8.5 | 9 | 9 | 9 | 8.5 | 9 | não | para-lamas + frente com capô/grade/faróis |
| O07 IceCreamStand | R1 | 7 | 7.5 | 9 | 9 | 8.5 | 8 | 9 | não | inverter casquinha (boca para cima, 35°) |
| O08 FoodCart | R1 | 8.5 | 9 | 9 | 9 | 8.5 | 9 | 9 | não | adicionar vitrine 'Window' |
| O09 Plane | R1 | 7 | 7.5 | 8 | 9 | 9 | 7.5 | 9 | não | asas largas enflechadas |
| O10 OilTank | R1 | 8.5 | 9 | 9 | 9 | 8 | 8 | 9 | não | peça Stripe + clarear + berço robusto |
| O11 Excavator | R1 | 7.5 | 8 | 7 | 9 | 8.5 | 7 | 9 | não | engrossar braço e alargar a máquina (X 1.3) |
| O12 CoolingTower | R1 | 9 | 9.5 | 9.5 | 9 | 9 | 9 | 9 | sim | aprovado |
| O13 ATM | R1 | 9 | 9 | 9.5 | 9 | 9 | 9 | 9 | sim | aprovado |
| O14 ArmoredTruck | R1 | 8 | 8.5 | 9 | 8.5 | 9 | 7.5 | 8.5 | não | clarear paleta + faróis e para-lamas |
| O15 BankVault | R1 | 9 | 9 | 9 | 8.5 | 8.5 | 8.5 | 9 | não | ouro mais vivo + pivô da porta |
| O16 Container | R1 | 9 | 9 | 9.5 | 9 | 9 | 9 | 9 | sim | aprovado |

## Objects O17–O33, rodada 1 (versions/r1)
Primeira rodada: sem melhora a comparar. Testes: qa/qa_test2.py (rotação das peças, interseções, ilhas soltas, 96 px claro/escuro). Desempenho é estimativa (sem aparelho). Carga do guindaste (O17_Crane_Load) não testada em movimento.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | problema/correção principal |
|---|---|---|---|---|---|---|---|---|---|---|
| O17 Crane | R1 | 9 | 9 | 9 | 8.5 | 9 | 8.5 | 9 | não | clarear amarelo + engrossar cabo/gancho |
| O18 CargoShip | R1 | 9 | 9 | 9 | 9 | 8.5 | 8.5 | 9 | não | hélice virou cruz dourada; casco some no escuro |
| O19 Buoy | R1 | 8.5 | 9 | 9 | 8.5 | 9 | 9 | 9 | não | falta a cintura do anel flutuador; cores apagadas |
| O20 Submarine | R1 | 9 | 9.5 | 9.5 | 8.5 | 9 | 9 | 9 | não | amarelo lê como bronze/mostarda |
| O21 CruiseShip | R1 | 8.5 | 9 | 9 | 9 | 9 | 8.5 | 9.5 | não | barras turquesa soltas no casco; branco cinzento |
| O22 Bus | R1 | 8 | 9 | 9 | 8.5 | 9 | 9 | 9 | não | teto plano (falta arco) e sem caixa de roda |
| O23 Train | R1 | 9 | 9.5 | 9 | 9 | 9 | 9 | 9 | sim | aprovado |
| O24 Skyscraper | R1 | 9 | 9.5 | 9.5 | 9 | 9 | 9 | 9.5 | sim | aprovado |
| O25 Helicopter | R1 | 7 | 8.5 | 9 | 7 | 9 | 7.5 | 9.5 | não | fuselagem em xadrez azul/verde/cinza |
| O26 Jet | R1 | 8 | 8.5 | 8 | 8.5 | 9 | 8 | 9.5 | não | fino demais; engrossar asas/fuselagem e clarear prata |
| O27 Rocket | R1 | 8.5 | 9.5 | 9 | 9 | 9 | 9 | 9.5 | não | aletas viraram placas; a da frente lê como palito azul |
| O28 Satellite | R1 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | aprovado |
| O29 Meteor | R1 | 7 | 8 | 8.5 | 7.5 | 8.5 | 7.5 | 9 | não | cauda de placas cruzadas; 'parafusos' hexagonais |
| O30 MiniBlackHole | R1 | 7 | 8.5 | 9 | 7 | 8.5 | 8 | 8.5 | não | lê como planeta com anéis sólidos, não gás |
| O31 Cow | R1 | 8 | 8.5 | 8.5 | 9 | 9 | 9 | 9 | não | cabeça pequena/alta em caixa; orelhas-tábua; olhos colados |
| O32 Shark | R1 | 7.5 | 8.5 | 8 | 9 | 7 | 8.5 | 9.5 | não | boca/dentes soltos e fresta na cauda ao nadar |
| O33 BabyDragon | R1 | 8 | 9 | 8.5 | 9 | 8 | 8.5 | 9 | não | espinhos flutuando e asas descoladas do corpo |

## Objects, rodada 2 (versions/r2), só os reprovados na r1
Testes: qa/qa_test2.py; renders em qa/renders/r2/.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | problema/correção principal |
|---|---|---|---|---|---|---|---|---|---|---|
| O01 Car | R2 | 8.5 | 9 | 9 | 9 | 9 | 9 | 9 | não | integrar para-lamas dianteiros; para-choque mais alto. Melhorou: Hatch arredondado, para-lamas, porta, faróis. |
| O02 Cone | R2 | 9 | 9.5 | 9.5 | 9 | 9 | 9 | 9.5 | sim | aprovado. Melhorou: Faixas separadas em Bands, anel na base. |
| O03 Mailbox | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9.5 | sim | aprovado. Melhorou: Bandeira maior, poste mais claro. |
| O06 Truck | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | aprovado. Melhorou: Para-lamas, capô, grade, faróis. |
| O07 IceCreamStand | R2 | 8 | 8 | 9 | 9 | 9 | 8 | 9 | não | casquinha reta, curta, clara (lê como funil). Melhorou: Boca para cima e inclinada; balanço ±3° limpo. |
| O08 FoodCart | R2 | 8.5 | 9 | 9 | 9 | 9 | 8.5 | 9 | não | vitrine vazada ou mais baixa. Melhorou: Vitrine adicionada, colunas mais grossas; toldo ±5° limpo. |
| O09 Plane | R2 | 8.5 | 9 | 8.5 | 9 | 9 | 9 | 9 | não | asa mais grossa e corda maior na raiz. Melhorou: Asas enflechadas, bocal, moldura do canopy. |
| O10 OilTank | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | aprovado. Melhorou: Stripe separada, mais claro, sapatas, tampas abauladas. |
| O11 Excavator | R2 | 8.5 | 8.5 | 9 | 9 | 8.5 | 9 | 9 | não | caçamba aberta, braço mais alto. Melhorou: Mais larga, braço grosso, cabine maior, pistão preso. |
| O14 ArmoredTruck | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | aprovado. Melhorou: Paleta clara, faróis, para-lamas, 12->7 peças. |
| O15 BankVault | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | aprovado. Melhorou: Ouro vivo, rebites, pivô da porta. |

## Objects O17–O33, rodada 2 (versions/r2)
Só os corrigidos (O23, O24, O28 já aprovados). Cor julgada pelo hex/paleta. Testes: qa/qa_objB_r2.py, renders em qa/renders/objB_r2/.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor nota R1 -> R2; o que mudou/falta |
|---|---|---|---|---|---|---|---|---|---|---|
| O17 Crane | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; aprovado: amarelo, cabo e gancho corrigidos |
| O18 CargoShip | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; aprovado: hélice de 3 pás grafite e casco azul mais claro |
| O19 Buoy | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; aprovado: anel separado do cone e coral vivo |
| O20 Submarine | R2 | 9 | 9.5 | 9.5 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; aprovado: amarelo vivo e lente no periscópio |
| O21 CruiseShip | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9.5 | sim | 8.5 -> 9; aprovado: barras soltas saíram, branco creme |
| O22 Bus | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8 -> 9; aprovado: teto arqueado, arcos de roda, para-choque preso |
| O25 Helicopter | R2 | 8.5 | 9 | 9 | 9 | 9 | 9 | 9.5 | não | 7 -> 8.5; xadrez resolvido; janelas pequenas |
| O26 Jet | R2 | 9 | 9 | 9 | 9 | 9 | 9 | 9.5 | sim | 8 -> 9; aprovado: bolha, entradas de ar, prata clara |
| O27 Rocket | R2 | 9 | 9.5 | 9 | 9 | 9 | 9.5 | 9.5 | sim | 8.5 -> 9; aprovado: aletas grossas, frontal vermelha |
| O29 Meteor | R2 | 8 | 8.5 | 9 | 8.5 | 9 | 9 | 9 | não | 7 -> 8; cauda volumétrica, mas lê como espinhos; fenda única |
| O30 MiniBlackHole | R2 | 7.5 | 8.5 | 9 | 8.5 | 9 | 8.5 | 9 | não | 7 -> 7.5; núcleo preto e discos sem cruzar; ainda lê como planeta com anéis |
| O31 Cow | R2 | 8.5 | 9 | 8.5 | 9 | 9 | 9 | 9 | não | 8 -> 8.5; orelhas e olhos melhores; cabeça ainda pequena e alta |
| O32 Shark | R2 | 8.5 | 9 | 9 | 9 | 8.5 | 9 | 9 | não | 7 -> 8.5; dentes presos; mandíbula e junta da cauda ainda marcam |
| O33 BabyDragon | R2 | 8.5 | 9 | 8.5 | 9 | 9 | 9 | 9 | não | 8 -> 8.5; espinhos e asas presos, roxo claro; corpo ainda cone e pernas-cano |

## Tornados e skins, rodada 1 (versions/r1)
Movimento não avaliado (GLB estático). Cor julgada pela paleta. Desempenho é estimativa (sem aparelho). checar.py: 56 OK em tris/altura/raio.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | problema/correção principal |
|---|---|---|---|---|---|---|---|---|---|---|
| T01 | R1 | 8.5 | 8.5 | 9 | 9 | - | 8.5 | 9.5 | não | fios e cauda somem a 96 px; engrossar um pouco as 2 lâminas e clarear com branco-gelo; núcleo cônico liso demais, perfil perto do T03 |
| T02 | R1 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | aprovado |
| T03 | R1 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | aprovado |
| T04 | R1 | 9 | 8.5 | 9 | 9 | - | 8.5 | 9 | não | perfil perto de T03/T09 (mesma receita de blocos); escuro some no fundo escuro: clarear bordas e recortar a coroa |
| T05 | R1 | 8 | 9.5 | 8.5 | 9 | - | 9 | 9 | não | coroa lê como disco chato sobre coluna fina; dar volume/níveis à coroa e engrossar a ligação |
| T06 | R1 | 7.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | crista é uma lâmina única lisa (parece concha/tubo); quebrar em 2-3 cristas afiladas com espuma maior |
| T07 | R1 | 8 | 8.5 | 9 | 8.5 | - | 9 | 9 | não | chamas são placas chatas (leem como folhas/penas); línguas curvas com volume subindo pela coluna |
| T08 | R1 | 5 | 7.5 | 8.5 | 8 | - | 8 | 9 | não | fitas grossas tipo tubo (proibido no doc) formam silhueta de coração/cesta; afinar, variar espessura e curvar para dentro |
| T09 | R1 | 8.5 | 8.5 | 9 | 8.5 | - | 9 | 9 | não | plumas leem como pedras; aglomerados mais pulverizados, silhueta distinta do T04 |
| T10 | R1 | 9 | 8.5 | 9 | 9 | - | 9 | 9 | não | silhueta perto de T03/T11; boca mais larga/borda de redemoinho recortada |
| T11 | R1 | 7.5 | 8 | 9 | 9 | - | 8 | 9 | não | coral e calcário invisíveis a 96 px: só a cor distingue; 4-6 corais 2x maiores na silhueta |
| T12 | R1 | 8.5 | 9 | 8.5 | 9 | - | 8 | 9 | não | dupla fica pequena a 96 px e ponte fina; engrossar funis (mais altura no menor) e ponte |
| T13 | R1 | 8 | 8.5 | 9 | 8.5 | - | 7 | 9.5 | não | quase preto some no fundo escuro; clarear faces (#6E32AA/#9A6BC6) e mais lascas na coluna |
| T14 | R1 | 8 | 8.5 | 9 | 8.5 | - | 9 | 9 | não | lê como balde/caldeirão: aro regular e interior laranja chapado; placas assimétricas e fendas de lava |
| C01 | R1 | 7.5 | 8.5 | 9 | 8 | - | 8.5 | 9.5 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C02 | R1 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C03 | R1 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C04 | R1 | 7.5 | 8.5 | 9 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C05 | R1 | 7.5 | 9.5 | 8.5 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C06 | R1 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C07 | R1 | 7.5 | 8.5 | 9 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C08 | R1 | 5 | 7.5 | 8.5 | 8 | - | 8 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C09 | R1 | 7.5 | 8.5 | 9 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C10 | R1 | 7.5 | 8.5 | 9 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C11 | R1 | 7 | 8 | 9 | 8 | - | 8 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C12 | R1 | 7.5 | 9 | 8.5 | 8 | - | 8 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C13 | R1 | 7 | 8.5 | 9 | 8 | - | 8 | 9.5 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| C14 | R1 | 6.5 | 8.5 | 9 | 8 | - | 8.5 | 9 | não | lê como recolor: faltam volumes de glacê/bala enrolada; confeitos somem; boca rosa chapada |
| G01 | R1 | 5 | 8 | 9 | 7.5 | - | 8 | 9.5 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G02 | R1 | 5 | 8 | 9 | 7.5 | - | 8 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G03 | R1 | 5 | 8 | 9 | 7.5 | - | 7.5 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G04 | R1 | 5 | 8 | 9 | 7.5 | - | 7.5 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G05 | R1 | 5 | 8 | 8.5 | 7.5 | - | 8 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G06 | R1 | 5 | 8 | 9 | 7.5 | - | 8 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G07 | R1 | 5 | 8 | 9 | 7.5 | - | 8 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G08 | R1 | 5 | 7.5 | 8.5 | 7.5 | - | 7.5 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G09 | R1 | 5 | 8 | 9 | 7.5 | - | 8 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G10 | R1 | 5 | 8 | 9 | 7.5 | - | 7.5 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G11 | R1 | 5 | 8 | 9 | 7.5 | - | 8 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G12 | R1 | 5 | 8 | 8.5 | 7.5 | - | 7.5 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| G13 | R1 | 6.5 | 8 | 9 | 7.5 | - | 7.5 | 9.5 | não | serpente só cruza o Wind; cabeça em caixa e tubo uniforme |
| G14 | R1 | 5 | 8 | 9 | 7.5 | - | 8 | 9 | não | serpente atravessa o corpo (checar.py); mesma serpente genérica em todas: cabeça em caixa, tubo uniforme |
| P01 | R1 | 6.5 | 8.5 | 9 | 7.5 | - | 8 | 9.5 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P02 | R1 | 6.5 | 9 | 9 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P03 | R1 | 6.5 | 9 | 9 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P04 | R1 | 6.5 | 8.5 | 9 | 7.5 | - | 7.5 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P05 | R1 | 6.5 | 9.5 | 8.5 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P06 | R1 | 6.5 | 9 | 9 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P07 | R1 | 6.5 | 8.5 | 9 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P08 | R1 | 5 | 7.5 | 8.5 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P09 | R1 | 6.5 | 8.5 | 9 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P10 | R1 | 6.5 | 8.5 | 9 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P11 | R1 | 6.5 | 8 | 9 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P12 | R1 | 6.5 | 9 | 8.5 | 7.5 | - | 7.5 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P13 | R1 | 6.5 | 8.5 | 9 | 7.5 | - | 7.5 | 9.5 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |
| P14 | R1 | 6 | 8.5 | 9 | 7.5 | - | 8 | 9 | não | sem respingos reais (mancha+gotas+trilhas): só faixas/retalhos e confete; sombras de laranja/lima viram marrom/oliva |

## Objects O17–O33, rodada 3 (versions/r3)
Só O25, O29–O33. Testes: qa/qa_objB_r2.py, renders em qa/renders/objB_r3/. O30: O30_MiniBlackHole_neon.png é simulação de Neon/transparência.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor nota R2 -> R3; o que mudou/falta |
|---|---|---|---|---|---|---|---|---|---|---|
| O25 Helicopter | R3 | 9 | 9 | 9 | 9 | 9 | 9 | 9.5 | sim | 8.5 -> 9; aprovado: janela de porta grande e para-brisa envolvente |
| O29 Meteor | R3 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8 -> 9; aprovado: cauda em gota de 3 camadas, fendas ramificadas, crateras com borda |
| O30 MiniBlackHole | R3 | 8 | 9 | 9 | 8.5 | 9 | 9 | 9 | não | 7.5 -> 8; discos grossos e em camadas, visíveis de perfil; bordas ainda duras |
| O31 Cow | R3 | 8.5 | 9 | 8.5 | 9 | 9 | 9 | 9 | não | 8.5 -> 8.5; cabeça maior, baixa e à frente; orelhas agora grandes demais |
| O32 Shark | R3 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; aprovado: dentes legíveis de frente, boca com volume |
| O33 BabyDragon | R3 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; aprovado: barriga gorda e pernas curtas fundidas |

## Objects, rodada 4 (versions/r4): O30, O31
O30 julgado pelo render EEVEE com transparência (objects/b_neon.py), que simula o motor; claro/escuro em 96 px: qa/qa_o30_light.py.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor nota R3 -> R4; o que mudou/falta |
|---|---|---|---|---|---|---|---|---|---|---|
| O30 MiniBlackHole | R4 | 9 | 9 | 9 | 9 | 9 | 8.5 | 8.5 | não | 8 -> 8.5; agora lê como gás em espiral; lava no fundo claro e tem muitas camadas transparentes |
| O31 Cow | R4 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; aprovado: orelhas menores e caídas |

## Objects, rodada 5 (versions/r5): O30
1164 tris, 7 peças, 3 transparentes. Julgado pelo render EEVEE (simulação do motor) e claro/escuro 96 px.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor nota R4 -> R5; o que mudou/falta |
|---|---|---|---|---|---|---|---|---|---|---|
| O30 MiniBlackHole | R5 | 9 | 9 | 9 | 9 | 9 | 9 | 9 | sim | 8.5 -> 9; borda externa roxa lê no fundo claro, 9 -> 3 peças transparentes |

## Tornados e skins, rodada 2 (versions/r2)
T02/T03 não mudaram (aprovados). checar.py: 56 OK, serpente sem cruzamento nas 14. Comparado com a r1. Movimento não avaliado.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor r1>r2 e problema |
|---|---|---|---|---|---|---|---|---|---|---|
| T01 | R2 | 9 | 9 | 9 | 9 | - | 9 | 9.5 | sim | 8.5>9: aprovado; lâminas e branco-gelo resolveram a 96 px |
| T04 | R2 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: coroa virou poucos gomos lisos e grossos; facetar e abrir recortes de nuvem |
| T05 | R2 | 9 | 9.5 | 9 | 9 | - | 9 | 9 | sim | 8>9: aprovado; coroa com níveis e coluna mais grossa |
| T06 | R2 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 7.5>8.5: 2 cristas ainda são lâminas largas e lisas (concha); afilar e somar espuma |
| T07 | R2 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: melhorou; línguas ainda chatas, leem como folhas: dar volume/torção |
| T08 | R2 | 8.5 | 9 | 9 | 9 | - | 8.5 | 9 | não | 5>8.5: coração resolvido; 1 fita ainda grossa e núcleo escuro some no fundo escuro |
| T09 | R2 | 8 | 9 | 9 | 8 | - | 9 | 9 | não | 8.5>8: plumas viraram pedregulhos soltos: lê como entulho, não cinza; aglomerar e suavizar |
| T10 | R2 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; borda aberta diferencia |
| T11 | R2 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 7.5>9: aprovado; corais visíveis a 96 px |
| T12 | R2 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: ponte virou viga branca dobrada; trocar por 2-3 fitas finas de vento |
| T13 | R2 | 9 | 9 | 9 | 9 | - | 8.5 | 9.5 | não | 7>8.5: clareou; faces ainda fracas no fundo escuro |
| T14 | R2 | 9 | 9 | 9 | 9 | - | 8.5 | 9 | não | 8>8.5: placas assimétricas ok; aro de rocha escura some no fundo escuro: borda mais clara/lava no topo |
| C01 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9.5 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C02 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C03 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C04 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C05 | R2 | 8 | 9.5 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C06 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C07 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C08 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C09 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C10 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C11 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C12 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C13 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9.5 | não | 7>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| C14 | R2 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>8: confeitos viraram cachos de hexágonos laranja/verde soltos, iguais em todas (leem como porcas); trocar por balas/granulado presos ao fluxo; falta volume de glacê |
| G01 | R2 | 8.5 | 8.5 | 9 | 8.5 | - | 8.5 | 9.5 | não | 5>8.5: corpo do dragão de espessura uniforme, lê como aros; afilar e variar; sem cruzamento (checar.py) |
| G02 | R2 | 8.5 | 8.5 | 9 | 8.5 | - | 8.5 | 9 | não | 5>8.5: corpo do dragão de espessura uniforme, lê como aros; afilar e variar; sem cruzamento (checar.py) |
| G03 | R2 | 8.5 | 8.5 | 9 | 8.5 | - | 8.5 | 9 | não | 5>8.5: corpo do dragão de espessura uniforme, lê como aros; afilar e variar; sem cruzamento (checar.py) |
| G04 | R2 | 7.5 | 8 | 9 | 8 | - | 8.5 | 9 | não | 5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| G05 | R2 | 7.5 | 8 | 9 | 8 | - | 8.5 | 9 | não | 5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| G06 | R2 | 7.5 | 8 | 9 | 8 | - | 8.5 | 9 | não | 5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| G07 | R2 | 7.5 | 8 | 9 | 8 | - | 8.5 | 9 | não | 5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| G08 | R2 | 8 | 8.5 | 9 | 8.5 | - | 8.5 | 9 | não | 5>8: corpo do dragão de espessura uniforme, lê como aros; afilar e variar; sem cruzamento (checar.py) |
| G09 | R2 | 7.5 | 8 | 9 | 8 | - | 8 | 9 | não | 5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| G10 | R2 | 8 | 8.5 | 9 | 8.5 | - | 8.5 | 9 | não | 5>8: corpo do dragão de espessura uniforme, lê como aros; afilar e variar; sem cruzamento (checar.py) |
| G11 | R2 | 7.5 | 8 | 9 | 8 | - | 8.5 | 9 | não | 5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| G12 | R2 | 7.5 | 8 | 9 | 8 | - | 8 | 9 | não | 5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| G13 | R2 | 7.5 | 8 | 9 | 8 | - | 8 | 9.5 | não | 6.5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| G14 | R2 | 7.5 | 8 | 9 | 8 | - | 8 | 9 | não | 5>7.5: voltas quase horizontais empilhadas (bambolê); fazer hélice subindo com 1,5-2 voltas e adaptada à forma |
| P01 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9.5 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P02 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P03 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P04 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P05 | R2 | 7.5 | 9.5 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P06 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P07 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P08 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P09 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P10 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P11 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P12 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P13 | R2 | 7.5 | 9 | 9 | 8 | - | 8.5 | 9.5 | não | 6.5>7.5: respingos são estrelas/espetos 3D radiais, poucos; fazer manchas chatas assimétricas com gotas e trilha inclinada |
| P14 | R2 | 7 | 9 | 9 | 8 | - | 7.5 | 9 | não | 6>7: placas cinza-escuras sem tinta e somem no fundo escuro; pintar e clarear o aro |

## Animações dos Objects - R1 (fid/mov/leg/desemp)
| O01 anim | R1 | 9 | 8.5 | 8.5 | 9.5 | não | inclinação de 5° e rodas quase imperceptíveis: subir para 8-10° e marcar o cubo da roda |
| O02 anim | R1 | 8.5 | 9 | 9 | 9.5 | não | idle gira 360° em 4 s; spec pede rotação muito discreta: 12-16 s ou balanço +-20° |
| O03 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O04 anim | R1 | 9 | 8.5 | 8.5 | 9.5 | não | chaves de 0,05 s (1,5 frame) viram tremor: espaçar >=0,1 s |
| O05 anim | R1 | 8.5 | 8 | 8.5 | 9 | não | antecipação invisível até 0,5 s (giro da válvula e 6° não leem): inclinar/virar o corpo >=12° e comprimir antes do jato |
| O06 anim | R1 | 7.5 | 9 | 8 | 9.5 | não | flash troca o material da parte inteira e apaga a identidade; usar brilho parcial (tint ~40% ou faixa/Part própria) (caminhão inteiro vira menta, parece congelado) |
| O07 anim | R1 | 8.5 | 9 | 8.5 | 9.5 | não | flash troca o material da parte inteira e apaga a identidade; usar brilho parcial (tint ~40% ou faixa/Part própria) (cone vira cinza-gelo) |
| O08 anim | R1 | 8.5 | 8 | 8 | 9.5 | não | flash da janela não aparece; bob de 0,06 não lê: brilho visível na vitrine e bob >=0,15 |
| O09 anim | R1 | 8 | 8 | 8 | 9 | não | arco curto e baixo (~meio avião), não 'amplo e alto': aim não pode anular a altura; subir root z e x |
| O10 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O11 anim | R1 | 9 | 8.5 | 8.5 | 9.5 | não | conchada lê pouco: Boom ~18°, Bucket -25 a +45 |
| O12 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O13 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O14 anim | R1 | 9 | 8.5 | 8.5 | 9.5 | não | inclinação de 4° imperceptível: 8-10° |
| O15 anim | R1 | 8 | 8.5 | 7.5 | 9.5 | não | pictograma de Scrap e luz quente não aparecem (fx em y=-1,0 fica dentro da porta): mover para y<=-2,3 e abrir a porta 55-60° |
| O16 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O17 anim | R1 | 8.5 | 8.5 | 8.5 | 9 | não | balanço do gancho é torção no próprio eixo, invisível: pendular a partir da ponta da lança |
| O18 anim | R1 | 9 | 9 | 9 | 9 | sim | - |
| O19 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O20 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O21 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O22 anim | R1 | 7.5 | 9 | 7 | 9.5 | não | flash troca o material da parte inteira e apaga a identidade; usar brilho parcial (tint ~40% ou faixa/Part própria) (ônibus inteiro vira bege, janelas somem) |
| O23 anim | R1 | 9 | 9 | 9 | 9.5 | sim | - |
| O24 anim | R1 | 8 | 9 | 8 | 9 | não | flash troca o material da parte inteira e apaga a identidade; usar brilho parcial (tint ~40% ou faixa/Part própria) (torre-base fica branca 2 vezes) |
| O25 anim | R1 | 9 | 8.5 | 8.5 | 9 | não | avanço e atitude tímidos: passagem mais longa, tilt -15/+20 e cauda com atraso |
| O26 anim | R1 | 8.5 | 8 | 8.5 | 9 | não | rasante quase não se desloca e fica parado de perfil 1,3-2,2 s: arco 1,5x maior, retorno contínuo com ease |
| O27 anim | R1 | 9 | 8.5 | 9 | 9 | não | antecipação fraca (só z -0,18): squash do corpo 1,08/0,9 em 0,3-0,45 s |
| O28 anim | R1 | 8.5 | 7.5 | 7.5 | 9 | não | prato (20°) e painéis (14°) imperceptíveis, corpo quase parado: virar o corpo+prato ao alvo 30-40°, painéis 30°, recuo no pulso |
| O29 anim | R1 | 7.5 | 9 | 7 | 9.5 | não | flash troca o material da parte inteira e apaga a identidade; usar brilho parcial (tint ~40% ou faixa/Part própria) (rocha vira bege liso, fissuras somem: deveriam acender) |
| O30 anim | R1 | 8.5 | 8.5 | 8.5 | 9 | não | no pulso (1,15-1,3 s) a Lens a 1,2 aparece como casca cinza ao redor do núcleo: limitar a 1,05 ou garantir transparência |
| O31 anim | R1 | 8 | 8 | 8 | 9.5 | não | salto não aparece: aim puxa para baixo e anula root z (sobe pouco e desce): aim=0 até 0,4 s, pico z~1,8, avançar só na descida |
| O32 anim | R1 | 8 | 7.5 | 8 | 9 | não | salto em arco não existe: aim (-2,5 z) cancela root z=1,7, tubarão só mergulha: z~3 ou aim só depois de 0,85 s |
| O33 anim | R1 | 8.5 | 8 | 8 | 9 | não | criatura quase estática: asas 28-42° escondidas atrás do corpo, cabeça 7°: asas 50° abertas, cabeça recua 15° e projeta no sopro |
Anim R1 geral: chaves todas lineares; no runtime 0..impact vira 0,08 s (antecipação dos 12 ataques some no jogo).

## VFX Q01-Q14, R1 (fid/sil/prop/mat/mov/leg/des)

- Q01 VFX R1: 9/9/9/9/9/8/9.5 reprovado; Limite da zona (traços 'Zona') some em chão claro e é fraco no escuro (transparência 0,45): traço >=0,1R, contorno escuro, transparência <=0,15
- Q02 VFX R1: 8.5/9/9/8/8.5/8/9 reprovado; Saia e Coroa leem como rosca/anéis lisos empilhados (o documento pede volumes irregulares): quebrar com gomos de alturas e raios diferentes
- Q03 VFX R1: 9/9/9/9/9/8.5/9.5 reprovado; Limite da zona (traços 'Zona') some em chão claro e é fraco no escuro
- Q04 VFX R1: 8.5/9/9/8/9/7.5/9.5 reprovado; aviso de 0,35 s quase invisível em chão claro: anel azul saturado >=0,12R com contorno escuro
- Q05 VFX R1: 8.5/8.5/8.5/8.5/8.5/7.5/9 reprovado; coroa de icosferas opacas lê como anel de pedras e tapa a área em vista alta: achatar, variar tamanhos, abrir vãos
- Q06 VFX R1: 8/8.5/9/7.5/8.5/8/9.5 reprovado; face com listras verticais alternadas lê como concha/guarda-sol: degradê horizontal (base escura, topo claro, espuma só na crista)
- Q07 VFX R1: 8/8.5/9/8/9/8/9.5 reprovado; rastro lê como ladrilhos pentagonais soltos: faixa irregular contínua de brasa com chamas
- Q08 VFX R1: 9/9/9/9/9/8.5/9.5 reprovado; Limite da zona (traços 'Zona') some em chão claro e é fraco no escuro (a borda 1R->3R é a única leitura do alcance, a arte fica em ~78%)
- Q09 VFX R1: 7.5/8/8.5/7.5/8.5/7.5/9 reprovado; Parede/ParedeAlta leem como pneus/anéis sólidos, não poeira: substituir por nuvens facetadas irregulares (puffs) semitransparentes com vãos
- Q10 VFX R1: 9/9/9/9/9/9/9 APROVADO; -
- Q11 VFX R1: 9/9/9/9/9/8.5/9 reprovado; Limite da zona (traços 'Zona') some em chão claro e é fraco no escuro
- Q12 VFX R1: 8/8.5/9/8/9/8/9.5 reprovado; funis leem como cones/petecas com tampa lisa: boca aberta escura e faixas espirais torcidas como na prancha
- Q13 VFX R1: 8.5/9/9/9/9/7/9.5 reprovado; as 5 zonas reais (roxo fino, transparência 0,25) são invisíveis e os anéis decorativos 'Vento' brilham mais: lê como anel de dano contínuo. Marcadores fortes; Vento mais transparente, curto e interrompido
- Q14 VFX R1: 8.5/9/9/8.5/8/8/9 reprovado; 1,5-2,6 s fica parado (pressão não lê): pulsar escala/cor da lava e jatos 2x

## Animações dos Objects - R2 (fid/mov/leg/desemp)
| O01 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O02 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O04 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O05 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O06 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O07 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O08 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O09 anim | R2 | 8.5 | 8.5 | 9 | 9 | não | passagem ainda pequena: lateral ±2,8 (~0,7 envergadura) e x parado em 2,8 de 1,85 a 2,4 s (paira de frente): x ±4,5, sem platô |
| O11 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O14 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O15 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O17 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O22 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O24 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O25 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O26 anim | R2 | 8.5 | 8.5 | 9 | 9 | não | rasante pequeno e quase parado 1,2-1,55 s: x ±4,5, curva contínua sem platô |
| O27 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O28 anim | R2 | 8 | 9 | 8.5 | 9 | não | prato se solta do corpo (vão visível 0,45-1,8 s): Dish pos y de -0,15/-0,2 para no máximo -0,04, ou girar no ponto de fixação |
| O29 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O30 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O31 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O32 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |
| O33 anim | R2 | 9 | 9 | 9 | 9 | sim | corrigido |

## Tornados e skins, rodada 3 (versions/r3)
T01-T03, T05, T10, T11 não mudaram (aprovados). checar.py: 56 OK, sem cruzamento da serpente. Movimento não avaliado.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor r2>r3 e problema |
|---|---|---|---|---|---|---|---|---|---|---|
| T04 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; coroa facetada com recortes |
| T06 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; cristas em camadas com espuma |
| T07 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: línguas viraram agulhas finas sobre massa laranja chapada: menos línguas, mais largas e torcidas, com volume |
| T08 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; fitas finas curvando para dentro |
| T09 | R3 | 8 | 9 | 9 | 8 | - | 9 | 9 | não | 8>8: plumas viraram tubos lisos grossos/meia-lua (doc proíbe tubo): largura variável, pontas rasgadas, vãos e volutas facetadas |
| T12 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; ponte em fitas finas |
| T13 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; legível no escuro |
| T14 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; aro com lava visível no escuro |
| C01 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C02 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C03 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C04 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C05 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C06 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C07 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C08 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C09 | R3 | 8 | 9 | 9 | 8 | - | 9 | 9 | não | 8>8: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C10 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C11 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C12 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C13 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| C14 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos da borda invisíveis (aro é um toro liso) e confeitos num cinto único numa só latitude |
| G01 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo, cabeça legível, sem cruzamento |
| G02 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo, cabeça legível, sem cruzamento |
| G03 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo, cabeça legível, sem cruzamento |
| G04 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 7.5>8.5: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| G05 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 7.5>8.5: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| G06 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 7.5>8.5: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| G07 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 7.5>8.5: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| G08 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| G09 | R3 | 8 | 9 | 9 | 8 | - | 8.5 | 9 | não | 7.5>8: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| G10 | R3 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8>9: aprovado; hélice subindo, cabeça legível, sem cruzamento |
| G11 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 7.5>8.5: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| G12 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 7.5>8.5: serpente lê como mais uma ponte entre os funis; dar volta visível em cada coluna |
| G13 | R3 | 8.5 | 9 | 9 | 8.5 | - | 8.5 | 9 | não | 7.5>8.5: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| G14 | R3 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 7.5>8.5: mesma serpente achatada (voltas de passo baixo) sem adaptar à forma; corpo de seção uniforme, cauda em palito |
| P01 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P02 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P03 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P04 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P05 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P06 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P07 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P08 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P09 | R3 | 8 | 9 | 9 | 8 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P10 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P11 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P12 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P13 | R3 | 8.5 | 9 | 9 | 9 | - | 8 | 9 | não | 7.5>8: a 96 px vira mosaico: faixas, fitas e respingos com o mesmo peso de cor |
| P14 | R3 | 8 | 9 | 9 | 9 | - | 8 | 9 | não | 7>8: poluído: placas, lava e tinta competem; 1 cor grande por placa e respingo só nas fendas |

## Animações dos Objects - R3 (fid/mov/leg/desemp)
| O09 anim | R3 | 9 | 9 | 9 | 9 | sim | oval contínuo x ±4,5, sem platô |
| O26 anim | R3 | 9 | 9 | 9 | 9 | sim | oval contínuo x ±4,5, rasante lê |
| O28 anim | R3 | 9 | 9 | 9 | 9 | sim | prato preso ao corpo; fresta fina de repouso é do modelo |

## Animacoes idle dos Tornados - R1 (fid/mov/leg/desemp; desemp = estimativa)
| T01 anim | R1 | 9 | 8.5 | 8.5 | 9 | nao | Inner x1.5 engole as fitas Outer 0->15% dos vertices periodicamente. Fix: Inner x1 (Wind entao XY 1.05). 42 RPM preguicoso vs 66 do jogo. |
| T02 anim | R1 | 9 | 8 | 9 | 9 | nao | Inner x1.25 engole Outer 0->21% e Wind 0->35%. Fix: Inner x1 e Wind XY 1.08 (Wind a medir). |
| T03 anim | R1 | 9 | 8.5 | 9 | 9 | nao | Inner x1.25 engole Wind 0->15%. Fix: Inner XY 0.94 (medido: 5%). |
| T04 anim | R1 | 9 | 9 | 9 | 9 | sim | aprovado; Outer some ate 10% por instantes |
| T05 anim | R1 | 9 | 9 | 9 | 9 | sim | aprovado |
| T06 anim | R1 | 9 | 8 | 9 | 9 | nao | Inner x1.5 engole Outer 1->25% e fura o labio. Fix: Inner x1 e Wind XY 1.08. |
| T07 anim | R1 | - | 8.5 | 9 | 9 | nao | so movimento (geometria em retrabalho): Outer engolido varia 13-29%. Fix: Inner x1 (max 20%), conferir apos nova geometria. |
| T08 anim | R1 | 9 | 9 | 9 | 9 | sim | aprovado |
| T09 anim | R1 | - | 8.5 | 9 | 9 | nao | so movimento: Outer engolido 4->23%, Crown 1->16%. Fix: Inner x1 (max 7%), rodar o gerador apos nova geometria. |
| T10 anim | R1 | 9 | 9 | 9 | 9 | sim | aprovado |
| T11 anim | R1 | 9 | 9 | 9 | 9 | sim | aprovado |
| T12 anim | R1 | 9 | 9 | 9 | 9 | sim | aprovado; movimento mais discreto dos 14 |
| T13 anim | R1 | 9 | 9 | 9 | 9 | sim | aprovado; cristais rigidos (Debris x1.5) entram um pouco na parede |
| T14 anim | R1 | 9 | 9 | 9 | 9 | sim | aprovado |

## VFX Q01-Q14, R2 (fid/sil/prop/mat/mov/leg/des)

- Q01 VFX R2: 9/9/9/9/9/9/9.5 APROVADO; marcador de zona legível, resolvido
- Q02 VFX R2: 9/9/9/9/9/9/9 APROVADO; marcador de zona legível, resolvido
- Q03 VFX R2: 9/9/9/9/9/9/9.5 APROVADO; marcador de zona legível, resolvido
- Q04 VFX R2: 9/8.5/9/9/9/9/9.5 reprovado; na descida e no contato o raio lê como poste/seta apontando para cima: amplitude do zigue-zague 2x, tronco ~30% mais fino com borda azul, ponta afilada no chão
- Q05 VFX R2: 8.5/9/9/9/9/9/9 reprovado; chuva lê como espinhos subindo do chão (cones grossos e verticais): riscos ~metade da largura, 2x mais longos, inclinados 15-20 graus, ponta afilada em cima
- Q06 VFX R2: 8.5/9/9/9/9/9/9 reprovado; Splash lê como velas/dedos em coluna: 40% mais baixo, línguas curvadas para fora em parábola, alturas variadas, pontas afiladas e gotas soltas
- Q07 VFX R2: 8.5/9/9/8.5/9/8.5/9 reprovado; mini funil ficou escuro demais, lê como pote/rocha: escuro só no terço de baixo, parede superior laranja/amarela (Neon), manter o miolo aberto
- Q08 VFX R2: 9/9/9/9/9/9/9.5 APROVADO; marcador de zona legível, resolvido
- Q09 VFX R2: 8.5/8.5/9/8.5/9/8.5/9 reprovado; anéis Vento sólidos dominam e leem como aros: arcos <120 graus, mais finos e transparentes
- Q10 VFX R2: 9/9/9/9/9/9/9 APROVADO; marcador de zona legível, resolvido
- Q11 VFX R2: 8.5/9/9/8.5/9/9/9 reprovado; estouro final virou boia branca lisa: anel de espuma quebrado em 8-10 pedaços com vãos, mais fino, com gotas subindo
- Q12 VFX R2: 8/8.5/9/8.5/9/8.5/9.5 reprovado; funis leem como copos pretos: corpo turquesa (#20B2AA), escuro só dentro da boca; 3 faixas 2x mais largas saindo ~15% do cone (dentro da zona), com vãos
- Q13 VFX R2: 9/9/9/9/9/9/9 APROVADO; marcador de zona legível, resolvido
- Q14 VFX R2: 8.5/9/9/9/8.5/9/9 reprovado; jatos são pirâmides vermelhas chapadas (lê cristal) e a pressão quase não se mexe na câmera de jogo: línguas curvas com miolo amarelo, altura pulsando em ciclo, e pulso de luz do centro à borda entre 2,2 e 3 s

## Tornados e skins, rodada 4 (versions/r4)
Aprovados anteriores idênticos byte a byte à r3 (conferido). checar.py: 56 OK, sem cruzamento da serpente. Movimento não avaliado.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor anterior>r4 e problema |
|---|---|---|---|---|---|---|---|---|---|---|
| T07 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; línguas largas e torcidas |
| T09 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8>9: aprovado; plumas rasgadas com vãos |
| C01 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C02 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C03 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C04 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C05 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C06 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C07 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C08 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C09 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C10 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C11 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C12 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C13 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| C14 | R4 | 8.5 | 9 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8.5: pingos leem como pinos/balaústres (base alargada em sino), não glacê escorrendo |
| G04 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo adaptada à forma |
| G05 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo adaptada à forma |
| G06 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo adaptada à forma |
| G07 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo adaptada à forma |
| G08 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo adaptada à forma |
| G09 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8>9: aprovado; hélice subindo adaptada à forma |
| G11 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo adaptada à forma |
| G12 | R4 | 8 | 8.5 | 9 | 8.5 | - | 9 | 9 | não | 8.5>8: trecho reto grosso cruza os dois funis como cinto e fecha o vão entre eles |
| G13 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo adaptada à forma |
| G14 | R4 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; hélice subindo adaptada à forma |
| P01 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P02 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P03 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P04 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P05 | R4 | 8.5 | 9 | 9 | 9 | - | 8.5 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P06 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P07 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P08 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P09 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P10 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P11 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P12 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P13 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |
| P14 | R4 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8>8.5: manchas grandes sem gotas satélites nem trilha inclinada: leem como remendo de faixa, não respingo |

## Animacoes idle dos Tornados - R2
| T01 anim | R2 | 9 | 9 | 9 | 9 | sim | 55 RPM; Outer engolido 0%, Wind max 3% |
| T02 anim | R2 | 9 | 9 | 9 | 9 | sim | Outer 0%, Wind max 7%; skins C/P: Wind 22% engolido |
| T03 anim | R2 | 9 | 9 | 9 | 9 | sim | Wind 0%; Crown 18-24% (36% estatico) |
| T06 anim | R2 | 9 | 9 | 9 | 9 | sim | Outer 0%, Wind max 10%; skins C/P: Wind 22% engolido |
| T07 anim | R2 | - | 9 | 9 | 9 | sim | so movimento; Outer 12% (16% estatico) |
| T09 anim | R2 | - | 9 | 9 | 9 | sim | so movimento; Outer 5-6% (6% estatico) |
| skins C02/P02/C06/P06 | R2 | - | - | - | - | nao | regra de skin: Wind x1.5 entra no Inner (0->22%); fix: Wind segue Outer em Candy/Paintball |

## VFX Q04-Q14, R3 (fid/sil/prop/mat/mov/leg/des)

- Q04 VFX R3: 9/9/9/9/9/9/9 APROVADO; raio agora lê como raio
- Q05 VFX R3: 9/9/9/9/9/9/9 APROVADO; chuva mais fina e inclinada
- Q06 VFX R3: 8.5/8.5/9/9/9/9/9.5 reprovado; impacto ainda lê como colunas/presas curtas dentro de uma boia branca: línguas 50% mais finas curvando para fora (o topo desce), anel de espuma quebrado em pedaços como no Q11
- Q07 VFX R3: 9/9/9/9/9/9/9 APROVADO; parede do mini funil clara
- Q09 VFX R3: 8.5/9/9/8.5/9/9/9 reprovado; puffs da base lisos leem como pedras: cada puff = 3-5 bolas sobrepostas de tamanhos diferentes (como a nuvem do Q04), alpha ~0.5, em 2 alturas
- Q11 VFX R3: 9/9/9/8.5/9/9/9 reprovado; pedaços de espuma lisos e iguais leem como pétalas/comprimidos: cada pedaço = 2-3 bolhas irregulares de tamanhos diferentes, giro variado
- Q12 VFX R3: 9/9/9/9/9/9/9 APROVADO; turquesa da paleta e faixas visíveis
- Q14 VFX R3: 9/9/9/9/9/9/9 APROVADO; jatos curvos e pulso visível

## VFX Q06/Q09/Q11, R4 (fid/sil/prop/mat/mov/leg/des)

- Q06 VFX R4: 9/9/9/9/9/9/9 APROVADO; crista serrilhada e impacto lêem como água; vãos escuros não aparecem no tamanho de jogo
- Q09 VFX R4: 9/9/9/9/9/9/9 APROVADO; puffs lêem como poeira; fracos no chão claro, mas visíveis e a zona fica no marcador
- Q11 VFX R4: 9/9/9/9/9/9/9 APROVADO; espuma em cachos irregulares

## Skins, rodada 5 (versions/r5): C01-C14, P01-P14, G12
Tornados e demais Galaxy idênticos à r4. checar.py: 56 OK. Movimento não avaliado.

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor anterior>r5 e problema |
|---|---|---|---|---|---|---|---|---|---|---|
| C01 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C02 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C03 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C04 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C05 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C06 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C07 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C08 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C09 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C10 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C11 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C12 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C13 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| C14 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; pingos em gota com bulbo |
| G12 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8>9: aprovado; passagem baixa em S, vão entre as colunas livre |
| P01 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P02 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P03 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P04 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P05 | R5 | 8.5 | 9 | 9 | 9 | - | 9 | 9 | não | 8.5>8.5: coroa quase toda magenta com manchas só verdes: falta cor alternada nos braços |
| P06 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P07 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P08 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P09 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P10 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P11 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P12 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P13 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |
| P14 | R5 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; manchas com satélites sobre faixas largas |

## Skins, rodada 6: P05

| ID | rod. | fid | silh | prop | mat | mov | leg | desemp | aprov. | menor anterior>r6 e problema |
|---|---|---|---|---|---|---|---|---|---|---|
| P05 | R6 | 9 | 9 | 9 | 9 | - | 9 | 9 | sim | 8.5>9: aprovado; braços da coroa alternam magenta/ciano/azul, 3 manchas âmbar com satélites |
