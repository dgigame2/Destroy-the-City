# Estudo: frustum culling, occlusion culling e LOD (26/12)

Só estudo: nada do jogo foi alterado. Medido no Studio (PC do usuário), Hurricane nível 15 no subúrbio, câmera fixa.
Os números de fps variam de uma medição para outra; draw calls e triângulos são estáveis.

Fotos em `docs/exemplos/lod-26-12/` (câmera com zoom, FOV 35): `comparacao.jpg` = celular hoje, PC hoje, meta.
A meta é o mesmo lugar com os modelos inteiros, sem o LOD de longe na maior parte da cena.

## As três técnicas

| Técnica | O que faz | Quem usa | No nosso jogo |
|---|---|---|---|
| Frustum culling | não desenha o que está fora da tela | todos os motores | o Roblox já faz: olhando para o céu, 2.864 -> 10 draw calls |
| Occlusion culling | não desenha o que está atrás de outra coisa | motores grandes; Roblox desde dez/2024 | funciona, mas a caixa de longe do PC não tapa nada (é transparente) |
| LOD | troca o modelo por versões mais simples com a distância | GTA V, Spider-Man, Fortnite | feito por nós, e é a parte ruim |

## Como os jogos grandes fazem

- **GTA V**: um bairro inteiro longe é uma malha só. Vinewood Hills de longe = 1 draw call e 2.500 triângulos; de perto
  são milhares de draw calls. A troca usa pontilhado (alpha stippling) para não "pular".
- **Assassin's Creed Unity**: a GPU decide o que desenhar. 1 a 2 ordens de grandeza menos draw calls com ~10x mais
  objetos; 20-40% dos triângulos descartados e 30-80% dos triângulos de sombra.
- **Unreal (HLOD)**: junta muitos objetos distantes em uma malha e um material.
- **Fortnite**: árvores distantes são impostores (imagens tiradas do modelo real de vários ângulos).
- **Spider-Man 2**: fazer o LOD de longe à mão ficou inviável; a Insomniac passou a gerar automaticamente.
- **Roblox**: num evento cheio de objetos escondidos (The Haunt), a oclusão melhorou o tempo de quadro em ~28% na
  mediana e ~33% nos Android fracos. É o melhor caso, e o nosso jogo já recebe isso.

Lição comum: o modelo de longe é gerado **a partir do modelo atual**, tem a mesma silhueta e cor, e usa pouquíssimos draw calls.

## O que medimos

| Cena | Draw calls | Triângulos |
|---|---|---|
| PC (High) | ~3.000 | 2,9 M |
| PC sem as caixas de longe | ~1.480 | 2,8 M |
| PC com 2.435 malhas de 72 tipos, mesma textura, no lugar das caixas | ~1.550 | 3,2 M (malhas de teste, não otimizadas) |
| Modo celular (Low) | ~1.085 | 2,1 M |
| Celular sem as caixas | ~1.010 | 2,1 M |
| Celular sem os prédios de perto | ~430 | 0,5 M |

Oclusão: parede sólida na frente da câmera, 2.981 -> 594 draw calls. Parede transparente com textura: 2.997 (nada).
Teto do ganho neste PC: olhando para o céu, 82 fps contra 54. O resto do quadro é UI, scripts e outros.

## Por que o LOD atual é ruim

1. **Bug**: em prédio alto, as laterais esquerda/direita mostram o desenho do **teto** (a placa marrom). Reproduzido
   isolado: caixa 40x40x40 sai certa, 40x160x40 sai errada (`FacadeLayout.tileU` + `Texture`).
2. **Desenho velho**: 93 das 97 fachadas foram desenhadas dos blocos antigos; esses prédios já têm modelo novo.
3. **Pouca resolução**: 64x64 pixels por lado, até para arranha-céu.
4. **Xadrez**: mais longe, as janelas viram um quadriculado transparente.
5. **Caro no PC**: ~1.500 draw calls só em texturas de caixa.
6. **Troca cedo no celular**: modelo inteiro até ~280 studs, igual para casinha e arranha-céu.

## O que fazer, em ordem

1. **LOD de longe novo**: uma malha simples por modelo, gerada no Blender do modelo atual (silhueta e cores reais), todas
   com um único atlas de textura, opacas. Cópias iguais saem juntas num draw call, e cada prédio continua separado para cair.
   Substitui caixa, fachada e xadrez.
2. **Troca pelo tamanho na tela**, não por distância fixa: arranha-céu segura o modelo bom por mais tempo.
3. **Versão média das casas**: hoje ~2.000 a 3.500 triângulos cada; de média distância uns 600 bastam.

Não fazer: frustum/occlusion culling por script (o motor já faz); SLIM do Roblox (não aceita modelo criado durante o
jogo, e nossa cidade é gerada no cliente; exige também streaming, desligado aqui); pontilhado do GTA (sem shader próprio no Roblox).

## Quanto muda

| | Visual | FPS |
|---|---|---|
| 1. LOD novo, PC | grande ao longe | 0 a 10% neste PC (duas rodadas deram resultados diferentes) |
| 1. LOD novo, celular | muito grande | perto de zero (as caixas já são baratas lá) |
| 2. Troca por tamanho | grande no celular | pode custar um pouco; limitar por orçamento |
| 3. Casas médias | quase invisível | é onde está o peso do celular; ganho só se sabe medindo num aparelho |

## Fontes

- https://www.adriancourreges.com/blog/2015/11/02/gta-v-graphics-study/ e parte 2
- https://advances.realtimerendering.com/s2015/aaltonenhaar_siggraph2015_combined_final_footer_220dpi.pdf
- https://dev.epicgames.com/documentation/en-us/unreal-engine/world-partition-hierarchical-level-of-detail-in-unreal-engine
- https://dev.epicgames.com/documentation/en-us/unreal-engine/impostor-baker-plugin-in-unreal-engine
- https://schedule.gdconf.com/session/applied-mesh-analysis-automating-distant-city-lods-in-marvels-spider-man-2/899260 (só o resumo)
- https://devforum.roblox.com/t/occlusion-culling-now-live-in-roblox-client/3300953
- https://create.roblox.com/docs/performance-optimization/improve
- https://create.roblox.com/docs/workspace/streaming/slim

## Amostra de 3 prédios (26/12)
GlassTower (e a versão fina), Office e House. A foto do modelo real vira a textura; a malha é só o volume.
- Triângulos (perto → médio → longe): GlassTower 1.864 → 56 → 20; Office 1.207 → 38 → 20; House 3.501 → 46 → 24 (perto = medido no jogo; o GLB original tem mais).
- Fontes: `assets/lod` (`fotos.py` → `atlas.py` → `malhas_lod.py`; saída `PrediosLod.glb` e `atlas.png`). Só testado dentro do Studio; nada enviado nem ligado no jogo.
- Bloqueio: o Assistente não tem permissão de criar assets no grupo (403).
- Medido no mesmo ponto (Upper City, câmera alta), alternando as versões; "cidade toda" usa as 3 malhas novas no lugar de todos os prédios, então é estimativa:

| Modo | Versão | Desenhos | Triângulos | FPS neste PC |
|---|---|---|---|---|
| PC | hoje | 1.938 | 1.378k | 64,8 |
| PC | 3 prédios | 1.763 | 1.204k | 60,9 (dentro do ruído) |
| PC | cidade toda, troca a 320 | 726 | 834k | 66,6 |
| PC | cidade toda, troca a 200 | 705 | 779k | 78,4 |
| Celular (Low) | hoje | 671 | 656k | 93,9 |
| Celular (Low) | 3 prédios | 648 | 587k | 93,1 |
| Celular (Low) | cidade toda, troca a 140 | 452 | 498k | 96,3 |
| Celular (Low) | cidade toda, troca a 80 | 454 | 482k | 95,6 |

- Placa reta virada para a câmera x malha simples (só o longe): 80,9 x 81,1 FPS. A placa testada foi a malha achatada, não um PNG de 2 triângulos.

### Escada completa (pedido do usuário, 26/12)
Várias reduções até virar PNG reto. Triângulos: atual → Det → Mid → Far → Flat.
- GlassTower 1.864 → 246 → 46 → 20 → 2; Office 1.207 → 126 → 38 → 20 → 2; House 3.501 → 108 → 44 → 24 → 2.
- Ver: `docs/exemplos/lod-26-12/modelos/ver-em-3d.html`. O FPS da escada nova ainda não foi medido (a tabela acima é da versão anterior, sem Det e sem PNG de 2 triângulos).

## Todos os modelos (26/12)
- 83 modelos (+3 versões finas) com 3 reduções (~250, ~90 e ~50 triângulos) e PNG reto. Pranchas: `docs/exemplos/lod-26-12/todos-os-modelos`.
- Gerar: `assets/lod/gerar.py` → `juntar.py` → `montar.py` → `config.py` (cria `CityLodConfig.luau`). Trocar só o PNG: `assets/lod/placa_0..2.png` (rodar `montar.py glb` de novo; `juntar.py` recria os PNGs).
- Jogo: `LodMeshes.luau` + `LodManager.luau`; distâncias em `QualityConfig` (`Steps`). Sem as malhas no place vale a caixa antiga.
- Importado pelo Import 3D do Studio (criador = grupo), instalado em ReplicatedStorage.CityLod (415 malhas) e place salvo (versão 903). Não publicado, sem commit.
- FPS no PC, mesma câmera, com e sem CityLod: High 70 -> 79 e 71 -> 74 (duas rodadas); Low 83 -> 88 (uma rodada). Chamadas de desenho no High: 2550 -> 650. GPU no High: 11,0 -> 9,0 ms e 10,9 -> 7,9 ms. No Low a GPU subiu de 5,0 para 5,9 ms.
- Corrigido: MeshPart:ApplyMesh custava ~30 ms por PNG e congelava a carga ~10 s; agora a segunda foto é uma peça filha que aparece e some.
- Pátio de contêineres ganhou versão de longe (ContainerStack esticado).
- Esconder as construções de perto rendeu só ~0,5 ms por quadro e ~2,7 ms de GPU (medida com ruído de +-1,5 ms). Modelos com mais peças perto do ponto medido: ContainerStack 52, Warehouse 49, TwinTowers 42, OilTank 39.
- Falta: teste em celular de verdade.
- Testado com peças provisórias: troca de degrau, giro do PNG, Low/volta, queda na faixa do meio. FPS não comparado.

## O que mais pesa (26/12, noite)

PC, dentro do Studio, High, câmera fixa nos Suburbs olhando a cidade. Quadro ~13 ms (CPU de render ~11, GPU 6 a 10). Um item desligado por vez, 2 rodadas, ruído de ~1 ms.

| Desligado | Quadro | GPU | Triângulos |
|---|---|---|---|
| Cidade toda | -4,2 ms | -3,9 ms | -1,2 mi |
| Construções de perto | -1,9 ms | -2,4 ms | -1,0 mi (de 1,4 mi) |
| Pessoas (55) | -1,2 ms | 0 | -167 mil |
| Sombras | -0,9 ms | -1,2 ms | (não contadas) |
| Orbs | -0,6 ms | 0 | -12 mil (-111 draws) |
| Chão, longe, horizonte, tornado, contornos, HUD, nuvens, pós | até 0,2 ms | dentro do ruído | |

- Vale esta tabela, não a medida anterior das construções de perto (0,5 ms): lá as peças só ficaram transparentes e o motor continuava processando.
- Sem a cidade toda ainda sobram ~10 ms: motor, janelas do Studio (~1,5 ms) e scripts (~1,4 ms).
- De perto, por triângulos: Bungalow 136 mil, House 107 mil, Cottage 89 mil, Mailbox 77 mil, ContainerStack 58 mil, Bicycle 48 mil. Por peças: ContainerStack 4160, Warehouse 2599, OilTank 2401, Dumpster 1140.
- Suspeitas de travada lidas no código, não medidas: EditableMesh do vento falha por memória e tenta de novo (WindMotionPlayer.luau:101); prédios voltam sem orçamento por quadro (CityClient.luau:820).
- Janela do Studio minimizada não desenha o 3D: FPS falso de ~150.
- Falta medir em celular.

## Modelos de perto, pessoas, orbs e interface (26/12)
- **Modelos:** `assets/perto/otimizar.py` simplifica os 116 modelos da cidade (314 mil -> 149 mil triângulos, soma de um de cada) e `montar.py` junta as cores fixas de cada um numa malha só com `paleta.png` (`CidadePerto.glb` + `CityNearConfig`). Conferido lado a lado com `comparar.py`.
- **Instalado em 26/12** (193 peças em `CityNear`, 135 em `WindMotionMeshes`). Se mudar algum modelo: gerar o GLB, importar com o grupo como criador e rodar `assets/perto/instalar.luau`. Sem `ReplicatedStorage.CityNear` o jogo usa os originais (é assim que se desfaz). Prédio que cai volta às peças separadas (`Builder.build` com `split`).
- **Medido no Studio, mesma câmera, dois Plays:** High 1,44 M -> 0,73 M triângulos e 872 -> 470 desenhos; Low 0,88 M -> 0,47 M e 566 -> 435. Alternando 272 prédios no mesmo Play, o tempo por quadro NÃO mudou no PC (14,4 x 14,3 ms): a placa de vídeo estava folgada, quem segura é o processador. O ganho esperado é em celular fraco, ainda não medido.
- **Animação dos objetos:** o jogo montava cada malha vértice por vértice (EditableMesh) e o Studio recusava por memória. As malhas prontas vão no mesmo GLB (`WindMotionMeshes`); sem elas vale o jeito antigo, agora em fatias de 2 ms.
- **Pessoas:** além de `CrowdConfig.DetailDist`, somem mãos e enfeites pequenos. Parar a animação não dá ganho medido.
- **Orbs:** longe se mexem 30 ou 15 vezes por segundo (`OrbConfig` `MoveEvery`).
- **Sombras:** tirar a das peças pequenas não deu ganho medido; ficou como estava.
- **Interface:** custava 1,6 ms por quadro no PC. Texto que pulsa redesenha as letras em todo quadro: usar `Ui/Pulse` (20 vezes por segundo), nunca Tween sem fim em UIScale com texto. Ficou em 1,1 ms.

## Onde vai o processador (26/12, Studio, High)
- **Piso do Studio:** sem cidade, pessoas, tornado, orbs e interface o quadro ainda leva 6,3 ms (~158 FPS). 240 FPS não dá para ver dentro do Studio.
- **Scripts do jogo:** todos juntos 1,3 ms por quadro (pessoas 0,38; tornado 0,31; chão do tornado 0,12; orbs 0,12). O resto é o motor desenhando: 7,9 ms de desenho e 4,9 ms de preparo no fio principal.
- **Custo por parte (desligando uma por vez, PC em uso, números oscilam):** cidade 3 a 5 ms, pessoas ~1,6, sombras ~1,2, interface ~1,1, orbs ~0,5, tornado ~0.
- **Pessoas:** `stripRig` tira encaixes sem uso, moldes de roupa e controle de rosto (6.627 -> 4.370 instâncias). Recolocar todas no mapa: ~8 -> ~1,2 ms.
- **Contornos que pulsam** (FREE SKIN e avisos do menu) usam `Pulse` com a propriedade `Transparency`.
- **Chão:** são 10 mil peças, mas desligar tudo não mostrou ganho claro; não vale juntar sem medir com o PC livre.

## Andando e usando skill (26/12)
- **Scripts sobem com a skill:** 1,3 ms parado, 7 a 12 ms andando com a chuva do Hurricane (PC em uso). A chuva sozinha é ~2 a 3 ms: move umas 283 peças por quadro, e cada peça movida custa ~10 µs no motor, seja qual for a propriedade.
- **Chuva, não vale repetir:** esconder o que está fora da tela só tirou 5% das peças (têm 36 studs, quase todas cruzam a tela). Só fica mais leve com menos peças, o que muda o visual.
- **Chuva com metade das peças (27/12, escolha do usuário, opção C):** 172 -> ~86 gotas e 111 -> ~56 destroços no nível 15; mover as peças cai de 2,2 para ~1,4 ms. Os respingos no chão ficam quase iguais. Comparação em `docs/exemplos/chuva-menos-pecas.jpg`.
- **Pessoas:** com skill ativa, quem está longe ou fora da tela volta a andar 1 a cada `FarEvery` quadros; a zona da skill continua conferida todo quadro.
- **PNGs de longe:** só giram quando o giro passa de 1 grau (`CARD_TURN`), e não reescrevem o tamanho.
- **Prédios de longe:** desligar as 3.975 peças poupa só ~0,7 ms. Juntar por quarteirão não compensa.
- **Medir com skill:** o `execute_luau` prende a câmera no nascimento; use um BindToRenderStep que volte `CameraType` para Custom, senão a medição sai errada. Foto com o 3D preto = janela do Studio minimizada.
