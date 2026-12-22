# Plano de performance (21/12/2026)

Só estudo. Nenhum código nem o place foi mudado. Público principal: celular.

Legenda: **[MEDIDO]** no Play de hoje ou em 17/12 · **[CONTADO]** calculado do código/planta real (script Lune fora do projeto) ou lido no Studio em modo Edit · **[PROVÁVEL]** dedução, falta provar · **[DOC]** documentação da Roblox.

## Resumo

1. O `City.Far` gasta mais da metade dos draw calls porque cada prédio de longe é uma caixa com até 3 `Texture`, e `Texture` quase não é agrupada pelo motor [DOC].
2. Mais da metade dessas caixas nem é prédio: são postes, caminhões, carros, varais. Tirar as de rua, veículo e lazer corta 45% (High) a 48% (Low) das texturas de longe com uma mudança pequena.
3. A medição de hoje provavelmente foi no nível High (é o padrão do PC; não foi anotado). **O celular usa Low**, que já tem sombra desligada e cerca de 1/3 das texturas de longe. Falta medir o Low antes de decidir o resto.
4. SLIM e StreamingEnabled **não resolvem hoje**: a cidade é montada por código em cada cliente, e o SLIM só vale para modelos que já existem na edição.

## Alvo

Referência da Roblox: a skill de análise de cena cita cerca de 600 draw calls e 800 mil triângulos (sem contar sombras) para a maioria dos aparelhos ficar em 60 FPS; o guia oficial usa 1.000 e 1 milhão como exemplo de limite para um aparelho básico. Hoje: 4.000 a 5.000 e mais de 2 milhões, com sombras.

Meta proposta, no nível **Low**, no pior dos 5 pontos: até 1.000 draw calls e 1 milhão de triângulos. É proposta; confirmar num celular de verdade.

## Como a cidade é montada

- O servidor manda só dados. Cada cliente gera a cidade pela semente (`CityClient.build`, `CityWorld`): 11.647 colocações [CONTADO].
- `LodManager` divide em quadrados de 128 studs, com três faixas:

| Nível | Perto (modelo inteiro) | Médio (sem detalhes e sem props) | Longe (`City.Far`) |
|---|---|---|---|
| Low (celular) | até 140 | até 280 | além |
| Medium | até 220 | até 420 | além |
| High (PC) | até 320 | até 640 | além |

- `City.Far` = 1 `Part` por construção de 4 studs ou mais, pintada com `Texture`: fachada (3 faces visíveis), depois janelas simples (1), depois parede lisa (0). A caixa com fachada fica com `Transparency = 1`, e só as texturas aparecem.
- Chão, ruas e terreno vêm prontos no `Workspace.BakedMap` (6.840 instâncias) [CONTADO].

## Causas

### 1. Texturas do `City.Far` — [MEDIDO] o peso, [CONTADO] a origem

Sem `City.Far`: draw calls de ~4.950 para ~2.160 (-56%), quadro de 21,9 para 18,5 ms (-3,4 ms).

Contagem a partir do ponto de nascimento:

| | Low | Medium | High |
|---|---|---|---|
| Caixas no mapa | 5.733 | 5.180 | 4.033 |
| Texturas ligadas | 1.954 | 4.933 | 6.702 |
| Texturas na câmera (média de 8 direções) | ~550 | ~1.370 | ~1.850 |
| Texturas na câmera (pior direção) | ~710 | ~1.720 | ~2.470 |

A pior direção do High (~2.470) combina com a queda medida (~2.790), o que apoia "cada textura é quase um draw call". A contagem não desconta o que fica escondido atrás de prédios.

Origem das texturas (total no mapa):

| Categoria | Low | High |
|---|---|---|
| Building (prédios) | 771 | 3.021 |
| Vehicle | 215 | 1.085 |
| Street (postes, placas, cercas) | 587 | 1.064 |
| Leisure (varal, mesa, casinha) | 141 | 869 |
| Yard (contêineres) | 64 | 547 |
| Árvores, plantas, aviões | 176 | 116 |

Dois defeitos encontrados na leitura:

- **Prop some e volta.** Poste e caminhão aparecem perto, somem na faixa média e **reaparecem como caixa** na faixa longe. O comentário do código diz que postes e placas não ganham caixa, mas a regra só olha a altura (`IMPOSTOR_MIN_HEIGHT = 4`) e o poste tem 7.
- **Modelo sem fachada nunca simplifica.** `GlassTowerSlim`, `OfficeTowerSlim`, `TowerSlim` (97 torres), `StadiumFence` (98) e outros não estão no `FacadeConfig`. Ficam com 5 texturas fixas em qualquer distância. Só os prédios desse grupo somam 372 das 771 texturas de prédio no Low.

### 2. Props pequenos pesados demais — [CONTADO] o tamanho, [PROVÁVEL] o impacto

Triângulos no detalhe máximo, por unidade: caixa de correio 2.288, bicicleta 2.808, suporte de bicicletas 3.580, carvalho 2.940, arbusto 1.380. Cada um tem de 2 a 21 peças visíveis. Alvo razoável para objeto desse tamanho: 200 a 500.

Na amostra da cidade salva no Studio (663 modelos), num raio de 320 studs há pelo menos 372 mil triângulos e **331 malhas diferentes**. O motor junta num draw call só malhas iguais [DOC]; 331 diferentes são centenas de draw calls antes das sombras. O número é um piso: 151 das 389 malhas não abriram na leitura e contaram zero.

Carro (41 blocos) e caminhão (61) viram 1 peça por `MergedModels`, mas a união roda no aparelho do jogador e só vale depois de pronta.

### 3. Sombras — [MEDIDO] pequeno no PC

Sem sombras: ~20,5 ms (-1,4 ms). No Low já estão desligadas (`Options.applyShadows`), e o motor também desliga em qualidade abaixo de 4 [DOC]. **Não é prioridade para celular.** Ajuda Medium e High.

### 4. Memória — [MEDIDO] em 17/12, sem correção

LuaHeap do cliente em ~896 MB. Em celular de 3 a 4 GB isso pode **fechar o jogo**, o que é pior que FPS baixo. Desde então entrou a limpeza da grade em `CityClient.build` (o comentário fala em ~85 MB). Medir de novo.

### O que não é causa

- `RenderFidelity`: todas as malhas já estão em `Automatic` (perde detalhe a 250 e 500 studs). No Low, os modelos montados ficam quase todos antes dos 250, então `Automatic` não ajuda ali.
- `Workspace.CityPreview` (13.402 instâncias) está com `Archivable = false`: não deve ir para o Play nem para o jogo publicado. [PROVÁVEL]: conferir no Play.
- Chão: ganho de 0,7 a 1,2 ms por categoria em 17/12, com risco alto.

## Ações, em ordem de ganho por esforço

Os ganhos são estimativas pela contagem. Fazer **uma por vez** e medir.

| # | Ação | Ganho esperado | Esforço | Visual |
|---|---|---|---|---|
| 0 | Medir o Low (ver o fim) | Decide o resto | 30 min | Nada |
| 1 | Não criar caixa de longe para Street, Vehicle e Leisure | -48% das texturas de longe no Low, -45% no High | Poucas linhas em `CityClient.impostor`/`lodAdd` | **Dono decide** |
| 2 | Torres finas usam a fachada do modelo base (`SlimTowerConfig.Variants[..].Base`) | Low: -283 texturas; High: -161 [CONTADO]. Somada à ação 1, o Low cai de 1.954 para ~730 | Poucas linhas | Melhora: hoje são xadrez |
| 3 | Fachadas para os outros prédios sem atlas (MegaTower, SuperSkyscraper, ShoppingMall...) | Pequeno | `.lune/facades.luau` + subir imagens | Melhora |
| 4 | Medium e High: `CastShadow = false` nos props pequenos | Parte dos 1,4 ms | 1 regra no `Builder` | **Dono decide** |
| 5 | Refazer no Blender os ~15 props mais pesados: 1 malha, 200 a 500 triângulos | Alto nos triângulos e draw calls de perto; é o que mais ajuda o celular depois da ação 1 | 1 a 2 dias | **Dono decide** |
| 6 | Trocar a caixa com 3 texturas por **1 `MeshPart` por modelo** com a fachada na própria malha | Alto: de até 3 draw calls por prédio para perto de 1 por tipo de prédio (~55 a 65 tipos) | 2 a 4 dias | Quase igual; **dono confere** |
| 7 | Baixar as distâncias do Low (`FacadeFull` 350, `FacadeSimple` 650) | Médio | 1 número | **Dono decide** |

### Detalhes

**Ação 1.** Trocar a regra de altura por categoria. Manter caixa para Building, Yard (pilhas de contêiner marcam o porto), Tree e Aircraft. Também acaba com o "some e volta".

**Ação 5.** Começar pelos que mais somam na amostra: Mailbox, Hedge, Oak, BentTree, Bush, Tree, Bicycle, Pine, WideBush, Bin, Flowers, Hydrant. As caixas de colisão são separadas do visual (`CityVisualConfig`), então a jogabilidade não muda. Subir cada malha uma vez só e reutilizar o mesmo ID.

**Ação 6.** É a solução definitiva do `City.Far`, mas só vale se a medição depois de 1 e 2 ainda mostrar `Far` pesado.
- Uma malha de caixa por modelo, com UV no atlas que já existe, e `SurfaceAppearance` em modo `Overlay`, que deixa a cor da parede (`MeshPart.Color`) aparecer nas áreas transparentes [DOC].
- O `ColorMap` não pode ser trocado por script no jogo: as malhas precisam ser preparadas no Studio e guardadas em `ReplicatedStorage`.
- Riscos a provar com 1 prédio antes: (a) cores diferentes continuam agrupando; (b) o recorte do prédio no atlas é transparente e no `Overlay` viraria parede, então a silhueta precisa vir da malha; (c) o degradê atual por `Transparency` quebra o agrupamento, e a troca teria de ser seca.

### O que não fazer agora

- **SLIM:** exige `StreamingEnabled`, Team Create e modelos presentes na edição; exclui modelos criados ou modificados durante o jogo [DOC]. Nossa cidade é criada no cliente e destruída o tempo todo. A palestra da Roblox também lista mudança estrutural frequente entre os casos em que o SLIM rende pouco. Adotar significaria refazer a cidade no servidor.
- **StreamingEnabled:** o que o cliente cria não é descarregado [DOC], então a cidade não mudaria. Só atingiria o `BakedMap`, e o cliente espera o mapa inteiro chegar antes de montar. Risco alto, ganho pequeno.
- **`RenderFidelity = Performance` em tudo:** pode deformar os modelos e não reduz draw calls. Testar só nos props da ação 5, se ela atrasar.

## Decisões do dono

1. Postes, carros e móveis de jardim podem sumir de longe? Na faixa média já somem hoje. **Recomendo sim.**
2. Props pequenos sem sombra no PC? **Recomendo sim**; no celular não há sombra.
3. Refazer os ~15 props com menos detalhe, mantendo a forma? **Recomendo sim**, com imagem antes e depois de cada um.
4. Prédios de longe com fachada mais simples no celular? **Recomendo esperar** a medição das ações 1 e 2.

## Como medir antes e depois

O PC varia de 6 a 14 ms entre rodadas (17/12). Só vale comparar **dentro do mesmo Play**.

1. Studio com uma sessão só, Play com 1 cliente, 60 s de espera depois da cidade pronta.
2. Forçar o nível no cliente: `game.Players.LocalPlayer:SetAttribute("QualityChoice", "Low")`; repetir com `"High"`. Esperar 10 s para o LOD assentar. Anotar também o nível de qualidade gráfica do Studio, fixo durante o teste.
3. Câmera em `Scriptable`, em 5 pontos (praça, Downtown, Upper City, Port, canto do mapa) e 4 direções. Guardar a pior.
4. Em cada vista, no cliente, anotar triângulos e draw calls por passe:

   ```lua
   local r = game:GetService("SceneAnalysisService"):GetTriangleCompositionAsync()
   for _, p in r.Children do print(p.Name, p.Sizes.Triangles, p.Sizes.Drawcalls) end
   ```

   Separar `Shadows` do resto: a referência de 600/800 mil não conta sombra.
5. Tempo: média e pior 1% de 300 quadros. Fazer A-B-A (antes, depois, antes) e descartar se os dois "antes" diferirem mais de 1 ms.
6. Memória: `Stats:GetTotalMemoryUsageMb()` e LuaHeap no Developer Console.
7. **Celular de verdade**, versão publicada em teste privado: 5 minutos correndo pela cidade, anotando FPS, memória e se fechou. O emulador do Studio não simula a CPU nem a memória do aparelho.

Uma ação fica se reduzir draw calls ou triângulos no Low sem piorar o tempo de quadro. Se não, desfazer.

## Fontes

- Roblox, páginas de 18/12/2026: `performance-optimization/improve`, `performance-optimization/design`, `performance-optimization/scene-analysis`, `workspace/streaming`, `workspace/streaming/slim`, `art/modeling/surface-appearance`, `enums/RenderFidelity`; `get_best_practices` (15/12/2026).
- Vídeos (legenda lida): Roblox Creators, "Manage level of detail settings on Roblox" (`Wwj8EkMWFhI`); Crusherfire, "Your Roblox Game LAGS" (`YWyJHwynM1M`, trechos de draw call, malhas repetidas e sombras: orçamento dele de 500 draw calls e 500 mil triângulos); SmartyRBX, "How to OPTIMIZE Your Roblox Game" (`mk6iVm95D0U`).
- Palestra SIGGRAPH 2026, "SLIM: Scaling User-Generated 3D Worlds on Roblox" (`6CJJA3LCZbU`): só os slides, sem legenda disponível. Na demonstração deles, o celular ficou em 917 draw calls e 1,1 milhão de triângulos.
- Medições antigas: `docs/prelancamento/DIARIO.md`, seção "09 • Performance".
