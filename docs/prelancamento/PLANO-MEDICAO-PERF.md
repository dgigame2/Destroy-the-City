# Plano de medição de performance (17/12) — só leitura estática feita, Studio NÃO usado

## Achados estáticos (sem mudar nada)
- `default.project.json`: Workspace `StreamingEnabled=false`. Mapa 2580x2238 studs, 11.866 construções, 8.717 lajes de chão, 585k células. Tudo que não é construção (chão, muros, decoração, `CityWorld.terrain`) existe inteiro em servidor E cliente, sem LOD nem streaming.
- Construções JÁ têm LOD por chunk (`client/City/LodManager`, chunk 128 studs, `LodInterval` 0.5 s, orçamento 4 ms/quadro, Near/Mid por tier Low/Medium/High). Far = só impostor; modelo é destruído. Esta parte é madura; risco menor.
- Tiers já controlam partículas, sombras, bloom, `FlyingPieces`, `Collapses`, `SwallowParts`. `Shadows` documentado como 95% dos triângulos e ~40% das draw calls.
- Cliente: 22 arquivos com Heartbeat/RenderStepped (~39 conexões). Mais pesados por leitura: `PvpClient` (6), `WindClient` (4), `CrowdClient` (multidão, 11/22/34 pessoas), `WreckPresenter` (só roda com destroço ativo, ok), `TornadoClient`, `BlackHoleFx`.
- Servidor: delta de cidade a cada 0,1 s (`MatchConfig.DeltaInterval`) via `FireAllClients` (codificado em `Protocol.encodeDelta`); `WindFx` unreliable por kill. `PvpService`/`WindService`/`OrbService` têm mais loops/spawns.
- 87 usos de partículas/luz/beam/trail em 15 arquivos (`SkillLooks` 22, `BlackHoleFx` 14, `MagmaCrackFx` 12).

## Suspeitos, em ordem (hipótese, NÃO provada)
1. Lajes de chão +28% (8.717 Parts fixas, sem LOD) e muros/decoração: contagem de instâncias e memória no cliente fraco, tempo de join.
2. Impostores Far: 1 caixa por construção alta com fachada; com 12k construções, quantos impostores existem ao mesmo tempo?
3. Tempo de montagem inicial (`lodAdd` 40/quadro x 11.866 ≈ 300 quadros) e hitch do LOD ao correr pelo mapa nas regiões novas (estádio/navios/ponte têm ~1.800 blocos nos 34 lotes).
4. Multidão + Black Hole + skills juntos num celular Low.
5. Rede: delta a 10 Hz com vários tornados comendo ao mesmo tempo.

## Medição no Studio (quando o coordenador liberar)
Rodar tudo em Play, 1 vez em cada ponto; anotar número, não impressão.
1. Contagem: `execute_luau` no servidor e no cliente: `#workspace:GetDescendants()`, partes por pasta (`City/Ground`, `Buildings`, impostores, `Wrecks`), `Stats:GetTotalMemoryUsageMb()` por categoria. Comparar com o commit anterior à etapa 02 (git stash NÃO: ler de `ea7aed0`).
2. FPS/tempo de quadro em 5 pontos: praça (SAFE), Downtown, Upper City (GrandSpire/MegaTower), Port (navios), canto do mapa. Para cada tier (Low/Medium/High via atributo `QualityChoice`) e com sombras ligadas/desligadas.
3. MicroProfiler (Ctrl+F6) enquanto corre de ponta a ponta: ver barras `LodManager`/`Heartbeat`, `Render`, `Physics`, `Network`. Script Profiler no cliente e no servidor por 30 s varrendo cidade.
4. Hitch: logar frames > 33 ms durante varredura e durante `BuildBudget`.
5. Rede: `Stats.DataSendKbps`/`DataReceiveKbps` no servidor com 1, 3 e 6 jogadores (Local Server, Players=6) durante kills.
6. Dispositivo fraco: Device Emulator (celular Low), `NetworkSimulator`.
7. Só depois da evidência: decidir (a) StreamingEnabled/LOD de chão, (b) tirar peças do Port/estádio, (c) cortar partículas por tier. Cada um relatado ANTES de mudar.

Não calibrei skills nem progressão.
