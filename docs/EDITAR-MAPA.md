# Editar o mapa sozinho (plugin City Preview v2)

A cidade é gerada por código quando o jogo abre. O plugin **City Preview** desenha essa mesma cidade no modo Edit,
**sozinho**, o tempo todo. Ela fica em `Workspace.CityPreview`, **não é salva** no place e **não vai** para o Play:
no Play o jogo gera a cidade de verdade por código.

Você pode **apagar, mover ou girar** prédios e objetos do preview. Clicando **Salvar edições**, o plugin grava isso no
código (`ReplicatedStorage.Shared.Config.MapEditsData`), e o jogo aplica essas edições toda vez que gera a cidade
(servidor e jogador veem igual: o prédio apagado some de verdade, o movido cai e dá XP no lugar novo).

## 1. Instalar o plugin (uma vez)

Feche o Studio. No PowerShell, rode:

```powershell
Copy-Item "$env:USERPROFILE\Documents\DisasterEvolution\plugins\CityPreview.server.luau" "$env:LOCALAPPDATA\Roblox\Plugins\CityPreview.lua" -Force
```

Abra o Studio. Na aba **Plugins** aparece **City Preview** com 6 botões: Atualizar, Salvar edições, Descartar edições,
Ligar/Desligar, **Assar chão e praça**, **Remover chão assado**.
Mudou o arquivo do plugin no repo? Rode o comando de novo e reabra o Studio.

## 2. No dia a dia

1. Ligue o Rojo (`ligar-rojo.bat`) e conecte no Studio. O preview aparece sozinho (uns 6 s).
2. Ande com a câmera: os prédios em volta dela (raio 250) vão aparecendo sozinhos.
3. Clique num prédio (seleciona o modelo inteiro) e:
   - **apague** com Delete;
   - **mova** com a ferramenta Move (só X e Z contam; a altura fica a do chão);
   - **gire** com Ctrl+R ou Rotate (só o giro em volta do eixo vertical conta).
4. Clique **Salvar edições**. O Output mostra a lista do que foi gravado.
5. Dê **Play**: o jogo gera a cidade com as suas edições.

Outros botões:
- **Descartar edições**: desfaz o que você mexeu e ainda não salvou (volta ao último Salvar).
- **Atualizar**: refaz o preview inteiro (use se algo parecer estranho). Não deixa se houver edição não salva.
- **Ligar/Desligar**: some com o preview (libera memória) ou traz de volta.
- Mudar o raio: selecione `Workspace.MapEdits` e mude o atributo **PreviewRadius**. Teto de 30 mil peças.

**Desfazer uma edição salva**: um prédio movido, volte ele ao lugar original e Salve. Um prédio apagado não aparece
mais no preview; para trazer de volta, apague a linha dele em `ReplicatedStorage.Shared.Config.MapEditsData` (ou peça).

## 3. Chão, ruas, calçadas, costa e praça segura (chão assado)

Chão e praça não passam pelo preview: viram **peças normais** do place.

1. Clique **Assar chão e praça** (uma vez). Aparece `Workspace.BakedMap` com tudo: chão, ruas, calçadas, mar e
   paredes da costa, árvores do chão, e a praça segura (cúpula, anel, caminhos, bancos, postes, Máquina Climática).
2. **Salve o place (Ctrl+S)**. O BakedMap fica salvo e aparece sempre no Edit.
3. Edite à mão dentro de `Workspace.BakedMap.Ground`: mover, apagar, copiar, mudar cor. Peça nova: ponha dentro de
   `Ground`, **Anchored = true**; se for enfeite, **CanCollide = false** e **CanQuery = false**.
4. Dê **Play**: o jogo usa o BakedMap como está (não gera o chão de novo). Os prédios continuam vindo do código.

**Quando reassar**: só quando o gerador do chão mudar (o Output do Play avisa
`mapa assado desatualizado: reasse no plugin`; aí o jogo gera o chão por código e ignora o BakedMap).
**Reassar APAGA tudo que você mexeu à mão no BakedMap.** Antes, copie a pasta (Ctrl+C no BakedMap, Ctrl+V no
ServerStorage) para guardar. O botão pede um **2º clique em 6 s** para confirmar, e Ctrl+Z desfaz.
**Remover chão assado** (também com 2º clique) apaga o BakedMap: o jogo volta a gerar o chão por código.
**LayoutVersion 17 (18/12)**: praça segura com raio 150 no Run (centro -306, -235.5; nada de rua/prédio dentro do círculo).
Ground, Terrain (`lune run dumpgrid` -> `assets/blender/ChaoUnico/grid_export_v17.txt`) e Streets (`lune run dumpstreets`) precisam ser refeitos.

### 3.1 Ruas únicas (malhas do Blender)

As ~2.500 peças de rua (Road, Walk/meio-fio, Line/faixa, Asphalt, Runway, AvenueFinish, área do porto) viram **poucas
MeshParts**. Faixas e marcações ficam pintadas na textura.
- **Contrato**: `Workspace.BakedMap.Streets` (Folder, salvo no place). MeshParts **Anchored** chamadas
  `StreetAsphalt_<n>` (rua + asfalto + faixas), `StreetWalk_<n>` (calçada/meio-fio), `StreetRunway_<n>` (Runway e asfalto do porto).
  Atributos da pasta: `StreetsLayoutVersion` (= `CityConfig.LayoutVersion`, hoje 17), `BakedMap` (id do mapa) e
  `BakedScale` (escala), iguais aos do `BakedMap`.
- **Valores das peças** (iguais às de hoje; o jogo não pode ganhar degrau novo, `MovementConfig.MaxStepHeight` = 1):
  `CanCollide = true` onde se anda (asfalto, calçada, pista); `CanQuery = true`; `CanTouch = true`; `CastShadow = false`;
  `CollisionGroup` padrão (não usar CityBuildings). Alturas do topo em studs: Asphalt/Runway 0.12, Road 0.15, Walk 0.3
  (meio-fio sobe 0.15 sobre a rua), faixa 0.25. Chão base Lot 0.05 fica por código.
- **Como o jogo usa**: se a pasta bate (versão, mapa, escala), o cliente a põe em `Workspace.City.Streets` e **não gera**
  Road/Walk/Line/Asphalt/Runway/AvenueFinish; o chão base, lotes, praça, água e costa seguem por código/BakedMap.
  Não bate: o Output avisa `ruas únicas desatualizadas: refaça no Blender` e as ruas saem por código.
- **Reassar** (botão Assar chão e praça) mantém a pasta Streets e assa o chão sem ruas (atributo `BakedSingleStreets`).
  **Remover ruas únicas** apaga só a Streets; até reassar, o jogo gera tudo por código.
- **Mudou a rua?** Não dá mais para mover rua por peça: edite a malha no Blender (ou peça ajuste) e reimporte.
  Se a planta/ruas do gerador mudarem (LayoutVersion sobe), a malha fica desatualizada e precisa ser refeita.
- Limite conhecido: o buraco do redemoinho (`GroundHoleFx`) só corta Parts de `City.Ground`; a malha de rua não é cortada.

## 4. IMPORTANTE: levar as edições para o repo

O Rojo deste projeto está com a sincronização de volta (Studio para o disco) **desligada**. Por isso:
- **Salvar edições** grava no módulo dentro do Studio (o Play já usa) e uma cópia em texto em
  `ReplicatedStorage.MapEditsExport`.
- O arquivo do repo (`src/shared/Config/MapEditsData.luau`) **não muda sozinho**. Depois de editar, peça ao Claude:
  "leva o MapEditsExport pro repo". Até isso, **se o Rojo reconectar ou esse arquivo mudar, o Studio volta à versão do repo**
  e suas edições somem do módulo (a cópia em MapEditsExport fica; o plugin avisa no Output).
- Opcional (não testado): nas configurações do plugin Rojo existe **Two-Way Sync** (experimental). Ligado, o arquivo do
  repo deveria atualizar sozinho no Salvar.

## 5. Objetos NOVOS (que não existem no código)

1. Coloque peças e modelos **dentro de `Workspace.MapEdits`** (essa pasta é salva no place). Nunca dentro de `CityPreview`.
2. **Anchored = true** em toda peça (senão cai).
3. Enfeite: **CanCollide = false** e **CanQuery = false** (não trava o tornado nem o jogador). **CastShadow = false** se for grande.
4. O tornado **não destrói** peças de MapEdits. Salve o place com Ctrl+S / publique: MapEdits só existe no place, não no repo.

## 6. Limites

- Preview: só prédios e objetos gerados. Chão, ruas e praça: pelo chão assado (seção 3), à mão.
- O tornado **não destrói** peças do chão assado. Quem decide onde nasce o jogador e onde é a SAFE ZONE continua sendo o
  código: mover a cúpula **não** muda a área protegida.
- Mover para cima/baixo ou inclinar não vale (só X, Z e giro).
- Se o código da cidade mudar (gerador), uma edição pode não achar mais o prédio: ela é ignorada e o Output do Play mostra
  `[MapEdits] N edições sem construção`.
- Mudou o código da cidade? Reabra o Studio para o preview usar o código novo.

## Chão único

- Malha do Blender (`assets/blender/ChaoUnico`, 16 blocos, ~12 mil triângulos, textura de grama) em `Workspace.BakedMap.Terrain` (Folder).
  Atributos: `TerrainLayoutVersion` (= `CityConfig.LayoutVersion`), `BakedMap`, `BakedScale`. Só visual (CanCollide/CanQuery/CanTouch false).
- Contrato em `Logic/TerrainMesh`. Se versão/mapa/escala batem, `CityClient.build` move a pasta para `City.Terrain` e deixa **invisíveis**
  (Transparency 1) as placas Lot, Wild, Sand, Base, Slope, Headland e Meadow inteiras dentro de ±3290 x ±3119 (`CityWorld.hideUnderTerrain`).
  Elas continuam no mundo: são a colisão. Ruas, calçadas, praça, SafeZone, água, espuma e cais não mudam.
- Se não bate: aviso "chão único desatualizado: refaça no Blender" e tudo por código, como antes. Sem `Terrain` nada muda.
- Plugin City Preview: "Assar chão" preserva `Terrain`, assa as placas já invisíveis e marca `BakedSingleTerrain=true`; o preview não duplica.
- Refazer: rodar `build_chao_unico.py`, subir `export/ChaoUnico_tudo.fbx` (Model) e `ChaoGrama.png` (Image), inserir e rodar `inserir_no_studio.luau`.
- Limite: `GroundHoleFx` tira só as placas (colisão); a malha da grama continua inteira sobre o buraco.
