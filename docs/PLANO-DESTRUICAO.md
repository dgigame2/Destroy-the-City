# Plano: destruição com peso (21/12)

Só plano. Nada foi implementado. Servidor, protocolo e balanceamento não mudam: tudo é aparência no cliente.

Escopo combinado com o usuário:
- FORA: antecipação (tremer antes de cair), material por prédio (madeira/vidro/metal), influxo (poeira puxada para o funil).
- DENTRO: ordem de falha (só se for barato no celular), peso/escala, destroços no funil (poeira e pedaços leves), cauda, variação, sons em camadas, e um jeito próprio de cair para cada uma das 14 skills.

## 0. Como está hoje (de onde partimos)

- Todo prédio cai em `src/client/City/WreckPresenter.luau`, função `WreckPresenter.destroy` (~L802). Três caminhos:
  1. **Engolido** (`startSwallow`): sobe em espiral até o tornado e encolhe. É o caso mais comum perto do tornado.
  2. **Desabamento** (`collapses` + `Wreck.collapse`): afunda e inclina para um lado sorteado; solta pedaços que voam em arco (`launchPieces`, pool) e poeira (`emitDust`, 1 emissor só).
  3. **Troca direta** (longe, teto cheio ou snapshot): vira o destroço na hora.
  Black Hole (`startHole`) e Maelstrom (`suck`) já têm caminho próprio.
- Som e tremida: `src/client/City/TornadoJuice.luau`, `onDestroyed` (~L47). Só dois sons: `Smash` (POP) ou `Crash` (BOOM) pela altura (`FeedbackConfig.Tornado.BigHeight = 24`). O tom sobe na sequência.
- Quem chama: `CityClient.destroyBuilding` (~L423). A causa só chega do servidor para o Black Hole (`CityCause`). Para o Maelstrom o cliente usa `NoDebrisZones.at(x, z)`.
- Tetos por aparelho: `src/shared/Config/QualityConfig.luau`:

| Tier | FlyingPieces | Collapses | Dust | SwallowParts |
|---|---|---|---|---|
| Low (celular) | 20 | 4 | não | 60 |
| Medium | 60 | 8 | sim | 110 |
| High | 120 | 14 | sim | 160 |

- Sons: `src/client/Feedback.luau` (teto de 8 sons juntos com prioridade, `Logic/SfxMix`), tipos em `FeedbackConfig.Kinds` e `SfxConfig.Kinds`. Volume `Options.volume("Sfx")`, tremida respeita `Options.Shake`.
- Já existe `src/client/City/SkillDebrisFx.luau` (destroço cosmético das skills, de outra frente). **Reusar o que der, não duplicar.**

## 1. Peça base: saber qual skill derrubou (sem mudar o protocolo)

Tudo por skill depende disso. Hoje só o Maelstrom e o Black Hole são reconhecidos.

**Como:** generalizar `src/client/City/NoDebrisZones.luau` em um registro de zonas de skill (novo arquivo `src/client/City/SkillZones.luau`, ou ampliar o atual mantendo `NoDebrisZones.at`).
- `SkillFx.onStart` (~L519) já calcula a zona inicial de toda skill. Registrar, ANTES do teto de efeitos (como o NoDebris faz hoje): `{ Name = def.Name, UserId, Start, OX, OZ, DX, DZ, Radius, Def(aimed ou não), Until = duração + 1,5 s }`.
- `SkillZones.at(x, z)` recalcula a zona na hora com `Skills.zones(Skills.drawn(def), agora - Start, posição do dono, ...)`, igual ao `step` faz. Alcance = `max(zona.R, Burst.Size * radius)` para pegar a explosão final (Thunder cai só no fim, coberto pela janela de +1,5 s).
- Sem zona = tornado normal (assinatura "Tornado").
- Em `CityClient.destroyBuilding`: `local skill = if animate then SkillZones.at(placement.X, placement.Z) else nil`. Passar para `WreckPresenter.destroy` (parâmetro novo opcional) e para os ouvintes de `onDestroyed` (3º argumento opcional; `TargetBars` ignora).
- Prioridade quando duas cobrem o ponto: a do jogador local primeiro, depois a mais recente.

Custo: uma conta de zona por prédio caído, só enquanto houver skill ativa (poucas). Desprezível.

Risco: a zona do cliente pode divergir um pouco da do servidor (ping). Pior caso: um prédio na borda cai com o "jeito" do tornado normal. Aceitável (só aparência).

Teste: lógica pura `Logic/SkillZones.pick(zones, x, z, now, localId)` com teste em `tests/SkillZones.spec.luau` (dentro/fora, janela vencida, prioridade).

## 2. Peso e escala

**O que o jogador vê/ouve:** coisa pequena cai rápido e o som é agudo e curto; prédio grande demora, afunda devagar, solta mais poeira e mais pedaços, o som é grave e a tela treme mais.

**Como:**
- Nova função pura `Destruction.weight(height, footprintArea, cfg) -> { Class = "S"|"M"|"L"|"XL", Seconds, Dust, Pieces, Pitch, Volume, Shake }`. Usa `Wreck.pick(...).Size` (P/M/G/GG já existe) e a altura.
- `WreckPresenter.destroy`: `Seconds` do desabamento = `C.Seconds * Weight.Seconds`; tamanho da poeira por `Weight.Dust`; `launchPieces` recebe `more = Weight.Pieces` (o parâmetro já existe).
- `TornadoJuice.onDestroyed`: troca o `if height >= BigHeight` por `Weight.Class`, que escolhe as camadas de som (seção 6) e a força da tremida.
- Números em `src/shared/Config/DestructionConfig.luau` (novo, só números e strings, sem Vector3/Color3):
  - `Weight = { S = { Seconds = 0.7, Dust = 0.6, Pieces = 1, Pitch = 1.25, Shake = 0.05 }, M = { 1, 1, 1, 1, 0.12 }, L = { 1.4, 1.5, 1.5, 0.85, 0.3 }, XL = { 1.9, 2.2, 2, 0.7, 0.5 } }` (estimativa, calibrar de olho).

**Orçamento mobile:** zero peça nova; só muda tempo e quantidade dentro do teto `FlyingPieces` que já existe. Low continua sem poeira.

**Teste:** `tests/Destruction.spec.luau`: classe certa por altura/área, maior nunca mais rápido que menor.

## 3. Ordem de falha (telhado, paredes, base)

**O que vê:** o telhado sai primeiro (sobe/voa), depois as paredes tombam para o lado de fora do vento, por fim a base afunda em entulho.

**Custo da versão "de verdade":** separar o modelo em telhado e paredes. O Black Hole já faz isso (`breakUp`), mas custa: percorre todas as partes, cria 2 modelos e faz `ScaleTo`/`PivotTo` em dois corpos por frame. Em celular com 4 desabamentos juntos isso dobra o custo do desabamento. **Não recomendo no Low.**

**Proposta por tier (barata):**
- **Low:** sem separar. O desabamento existente ganha só a "ordem" na curva: `Destruction.stages(t)` devolve `sink, tilt` em 3 fases (0-25% quase parado com leve inclinação, 25-70% inclina forte, 70-100% afunda). Mesma chamada `PivotTo` de hoje, custo zero.
- **Medium:** + os 2-3 primeiros pedaços de `launchPieces` saem com a cor do telhado, 0,1 s antes, para cima (efeito de "telhado arrancado"). Sem peça a mais, só ordem e cor.
- **High:** + só para prédios L/XL perto da câmera (band "Near"): uma placa (1 peça do pool, cor do telhado, tamanho do topo do footprint) sobe girando do topo e cai depois. 1 peça por prédio, dentro do teto.
- Eixo da queda: para longe do tornado mais perto (já existe para landmarks: `Wreck.fallAxis`); usar para todos os desabamentos.

Números: `DestructionConfig.Stages = { Hold = 0.25, Tilt = 0.7 }`, `RoofPieces = { Low = 0, Medium = 3, High = 3 }`, `RoofPlate = { Low = false, Medium = false, High = true }`.

**Teste:** `Destruction.stages` monotônico (afunda sempre mais), inclina antes de afundar.

## 4. Destroços no funil (poeira e pedaços leves)

**O que vê:** perto do tornado, por alguns segundos depois de uma quebra, um anel de pedaços e poeira gira em volta da base do funil (escurece a base), depois os pedaços caem e somem.

**Como:**
- Em `WreckPresenter`, o tipo `Flying` ganha campo opcional `Orbit = { Root: BasePart, R, A, H, Until }`. Uma fração dos pedaços de `launchPieces` (quando o tornado está perto: `nearestTornado` já existe) entra em órbita em vez de arco.
- Pura: `Destruction.orbit(age, o) -> (dx, dy, dz)` (raio = 0,6-0,9 x raio do tornado, sobe até `H`, gira a `Spin` voltas/s). Passou `Seconds`, vira queda balística a partir da última posição (reusa `Wreck.piece` com nova origem).
- Poeira da base: em vez de mais emissores, o `emitDust` existente emite na base do tornado com `Speed` tangencial baixa quando a quebra é perto. 1 emissor só, como hoje.
- Números: `Orbit = { Share = 0.4, Seconds = 2.5, Spin = 0.8, RadiusMin = 0.6, RadiusMax = 0.9, Height = 0.5 }`, `OrbitMax = { Low = 6, Medium = 20, High = 40 }` (teto próprio dentro de `FlyingPieces`).

**Orçamento:** sem peça nova, reusa o pool. Só `CFrame` por frame (como hoje). Low: máx. 6 em órbita e sem poeira.

**Teste:** `Destruction.orbit` (raio dentro dos limites, termina no tempo); manual: andar com o tornado num bairro e ver o anel.

## 5. Cauda (entulho, poeira que fica, marca que some)

**O que vê:** depois do desabamento, 1-2 s de entulho pequeno caindo e uma poeira baixa que fica parada; no chão uma marca escura que some aos poucos.

**Como:**
- **Entulho:** no fim do desabamento (`finishCollapse`), 2-4 pedaços pequenos do pool caem do topo da pilha. Custo baixo.
- **Poeira que fica:** segundo `Emit` pequeno no mesmo emissor com `Speed` baixa e vida longa (ou 1 emissor "lingering" a mais, global). Só Medium/High.
- **Marca no chão:** 1 Part fina (decal não: mais caro em textura) do pool, cor escura, transparência subindo até sumir em `ScarSeconds`. A pilha de destroço já fica para sempre, então a marca é só para prédios com `leavesWreck = false` ou como "queimado" nas skills de fogo. Teto `Scars = { Low = 0, Medium = 8, High = 16 }`.
- Números: `Tail = { Rubble = { Low = 1, Medium = 3, High = 4 }, LingerSeconds = 3, ScarSeconds = 6 }`.

**Teste:** manual; contar peças em `WreckPresenter.stats()` (adicionar `Scars`, `Orbit`).

## 6. Sons em camadas

**O que ouve:** cada queda = ataque (estalo/estilhaço) + corpo (pancada grave, pelo peso) + cauda (entulho). Quando muitas caem juntas, em vez de 30 sons iguais, um ronco grande que cresce. Nunca igual duas vezes.

**Como:**
- Pura: `Destruction.layers(weightClass, signature, streak, cfg) -> { { Kind, Delay, Pitch, Volume } }`. Ex.: S = só ataque; M = ataque + cauda; L/XL = ataque + corpo (Delay 0,08) + cauda (Delay 0,35).
- Pura: `Destruction.crowd(count na janela, cfg)`: a partir de `CrowdAt` quedas em `CrowdWindow` s, toca só o ataque de cada uma (MinGap já corta repetições) e 1 camada `Rumble` com volume crescendo (MinGap 0,4 s).
- `TornadoJuice.onDestroyed` toca as camadas com `task.delay(Delay, Feedback.play, ...)`. Prioridade em `SfxConfig.Priority`: ataque 0, cauda 0, corpo 1, Rumble 1 (o teto de 8 continua valendo).
- Rugido do vento: em `AmbientClient`, a camada `Wind` ganha um "boost" curto (`Target * (1 + Boost)`) quando `crowd` está alto. Barato: só muda um número.
- Variação: `Jitter` de tom e volume já existe por tipo; somar uma variação por id (`Wreck.noise(id, k)`) em Pitch e Delay.

**Sons candidatos** (todos grátis da Creator Store, conta **ProSoundEffects**, parceiro licenciado do Roblox; `PreloadAsync` deu `Success` em todos, 21/12; duração e "ficou bom de ouvido" NÃO verificados, o usuário precisa ouvir):

| Uso | ID | Nome (duração da loja) |
|---|---|---|
| Ataque madeira / casa | 9120801590 | Wood Break 1 (1,6 s) |
| Ataque vidro / prédio alto | 9118763694 | Safety Glass 2 (7,1 s, cortar: Feedback apaga com 4 s) |
| Ataque/corpo metal (carro, posto, galpão) | 9116546594 | Metal Crash 5 (3,3 s) |
| Ataque concreto | 9119042347 | Shale Break 4 (1,3 s) |
| Corpo prédio grande | 9120479801 | Wall Crash 1 (5,0 s) |
| Corpo XL / Rumble de multidão / implosão | 9125484367 | Deep Hits Big Reverberant Booms (5,1 s) |
| Cauda entulho | 9125879362 | Rock Scrape Deep Clunky Slides (1,3 s) |
| Esfarelar (Dust Dash, Ashfall) | 9118770617 | Sand Silt 2 (2,4 s) |
| Água + madeira (Tidal, Eye, Maelstrom) | 9116326724 | Logs And Boards Splash 8 (3,4 s) |
| Estalo elétrico (Thunder) | 9116275998 | Lightning Flashes Quick Electrical Bursts 13 (1,3 s) |
| Estalido de queimado (Inferno, Magma) | 9120963881 | Wood Splinter 1 (4,1 s) |
| Pedra/coral (Reef) | 9118588165 | Rock Drop On Concrete 10 (1,2 s) |

Como o usuário disse "material não precisa", a tabela de cima é usada por **peso + skill**, não por material do prédio: S = madeira, M = concreto, L/XL = concreto + vidro + Wall Crash. Os sons atuais (POP e BOOM) ficam de reserva se algum ID for reprovado.

Novos tipos vão em `SfxConfig.Kinds` (mesmo formato; `Number = NONE`). O teste `Feedback.spec` já confere que todo tipo tem som+tremida+número.

**Orçamento:** máximo 3 camadas por queda e o teto global de 8. Em rajada, o `crowd` reduz para 1 camada + Rumble.

**Teste:** `Destruction.layers` e `crowd` no spec; manual: derrubar 1 casa, 1 prédio, e uma rua inteira.

## 7. Variação

- Ângulo de queda: `Wreck.noise(id, 7)` já sorteia; somar ±20° ao eixo "longe do tornado".
- Tempo: `Seconds * (1 ± 0,15)` por id.
- Som: Pitch ± `Jitter` (existe) + ±5% por id; Delay do corpo ± 0,03 s.
- Pedaços: `Wreck.pieces` já usa a semente.
- Números: `Variation = { Angle = 20, Time = 0.15, Pitch = 0.05, Delay = 0.03 }`.
- Pura e determinística pelo id (todo cliente igual), testável.

## 8. As 14 skills

Assinatura por skill em `DestructionConfig.Skills[Name]` (strings e números): `Fall` (como cai), `Pieces` (multiplicador e direção), `Dust` (estilo), `Tint` (cor do pedaço, lista RGB), `Sounds` (camadas extras), `Neon` (fração de pedaço brilhando, brasa). Estilos de poeira: no máximo 4 emissores (Dust, Ash, Steam, Ember), criados sob demanda, mesmo esquema do `emitDust`.

Tipos de queda (`Fall`), todos usam o `PivotTo` atual, sem custo novo:
- `Lift`: sobe um pouco antes de cair, pedaços para cima.
- `Crush`: sem inclinação, afunda rápido (Sink x1,6, Seconds x0,6).
- `Push`: inclina na direção da skill (DX, DZ), pedaços jogados para esse lado.
- `Sink`: afunda devagar sem inclinar (derreter/esfarelar).
- `Blast`: pedaços em todas as direções, altos.

| # | Skill | O que vê | O que ouve |
|---|---|---|---|
| 1 | Wind Burst | `Lift`: telhado arrancado primeiro (placa no High), pedaços sobem e entram em órbita | Wood Break + whoosh atual |
| 2 | Dust Dash | `Sink` rápido, poucos pedaços pequenos, muita poeira bege (lixa e vira pó) | Sand Silt + Rock Scrape |
| 3 | Vortex Slam | `Crush`: achata para baixo, pedaços rasteiros em anel, poeira baixa larga | Deep Hits (corpo) + Shale Break |
| 4 | Thunder Strike | `Blast` + pedaços escuros (Tint carvão), 1-2 brasas Neon, marca queimada no chão | Lightning Burst (ataque) + Wall Crash |
| 5 | Eye of the Storm | `Lift` + pedaços cor de vidro (azulado claro), poeira "Steam" | Safety Glass + Logs Splash baixo |
| 6 | Tidal Surge | `Push` na direção da onda, pedaços madeira molhada (escurecidos), poeira Steam | Logs And Boards Splash + Wood Break |
| 7 | Inferno Spiral | `Sink` lento, pedaços carvão + brasas Neon, poeira Ember, marca queimada | Wood Splinter (estalido) + Wall Crash grave |
| 8 | Black Hole | já tem caminho próprio (suga ao núcleo). Só som: Deep Hits com tom baixo, sem cauda (silêncio depois) | Deep Hits (Pitch 0,6) |
| 9 | Ashfall | `Sink` lento, sem pedaços voando, poeira Ash cinza grande e que fica (cauda longa) | Sand Silt grave |
| 10 | Spiral Devastation (Maelstrom) | já suga (`suck`). Só som | Logs Splash + Rock Scrape |
| 11 | Coral Crush | `Crush` + pedaços cor pedra/coral (rosado) | Rock Drop + Shale Break |
| 12 | Crosswind Collapse | `Push` de lado (perpendicular a DX, DZ) + giro maior nos pedaços (torce) | Metal Crash + Wood Break |
| 13 | Fang Storm | `Blast` com muitos pedaços pequenos e rápidos (perfura/estilhaça), Pieces x1,5 tamanho x0,5 | Safety Glass + Shale Break agudo |
| 14 | Volcanic Cataclysm | `Sink` + pedaços saem de baixo para cima, brasas Neon, poeira Ember, marca queimada | Deep Hits + Wood Splinter |

Tornado normal (sem skill): caminho atual (engolido em espiral) + órbita, cauda, peso e sons em camadas.

**Orçamento:** nada além dos tetos de `QualityConfig`. Brasa Neon só Medium/High. Tint: muda só a cor do pedaço do pool (já se faz hoje). **Não** pintar o modelo inteiro (percorrer todas as partes custa caro em prédio grande).

**Teste:** `/lvl` alto + cada skill numa rua com prédios (DevCommands); ver se cai do jeito da tabela.

## 9. Ordem de implementação (etapas pequenas, cada uma com `lune run check fix` quando pedido)

1. `DestructionConfig` + `Logic/Destruction` (weight, stages, variation) + testes. Nenhum efeito visível ainda.
2. Peso + variação + ordem de falha barata (Low) no `WreckPresenter`. Testar no celular simulado (Low).
3. Sons em camadas e crowd no `TornadoJuice` + tipos no `SfxConfig`. **Antes: usuário aprova os IDs de ouvido.**
4. Cauda (entulho, poeira que fica, marca) com tetos por tier.
5. Órbita no funil.
6. `SkillZones` + assinaturas das 14 skills (uma por vez, começando pelas sem caminho próprio).
7. Boost do vento no `AmbientClient` (se o resto ficou bom).
8. Atualizar a nota de Contexto (AGENTS.md pede).

## 10. Riscos

- Mais som pode cansar: começar com volumes baixos e o `crowd` ligado; usuário calibra.
- Safety Glass tem 7 s: o Feedback corta aos 4 s (pode soar cortado). Alternativa: pedir um vidro curto gerado (ElevenLabs) depois.
- Zona da skill no cliente pode errar a borda (ping): só aparência.
- `WreckPresenter` já é grande (~900 linhas): pôr a lógica nova em `Logic/Destruction` e não no presenter.
- Conflito com o trabalho em andamento de `SkillDebrisFx`/`AshfallFx`/`MaelstromFx` (não commitado, de outra frente): conferir antes de mexer nos mesmos arquivos.
- Brasas Neon e poeira que fica são as partes mais caras: só Medium/High.
