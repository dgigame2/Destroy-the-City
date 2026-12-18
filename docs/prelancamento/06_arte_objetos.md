# 06 • Arte dos objetos e caixas — prompts e registro

Status: **ícones NÃO existem ainda** (nenhum `rbxassetid` inventado). `Icon = ""` em `WindConfig` para os 21 objetos e 7 caixas novos.
Miniatura orbital (3D de blocos) já funciona via `src/shared/Config/OrbitModels.luau` / modelos de cidade, sem asset publicado.

## Regra de pastas (usados × não usados)
- Rascunhos/gerações novas: **`assets/ui/objects/Icons_etapa06/`** (itens) e **`assets/ui/crates_etapa06/`** (caixas). Arquivo = `<Id>.png`.
- Só depois de aprovado e publicado (rbxassetid real), o PNG é **copiado** para `assets/ui/objects/Icons/` ou `assets/ui/crates/` e a linha entra em `docs/UI-EM-USO.md`.
- Nada de arquivo antigo foi movido ou apagado.

## Registro: ícone → config ligada
| Arquivo (rascunho) | Ligado a | Campo | Papel na UI | Tamanho | Status |
|---|---|---|---|---|---|
| `assets/ui/objects/Icons_etapa06/OilTank.png` | `WindConfig.Objects[OilTank]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Excavator.png` | `WindConfig.Objects[Excavator]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/CoolingTower.png` | `WindConfig.Objects[CoolingTower]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/ATM.png` | `WindConfig.Objects[ATM]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/ArmoredTruck.png` | `WindConfig.Objects[ArmoredTruck]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/BankVault.png` | `WindConfig.Objects[BankVault]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Container.png` | `WindConfig.Objects[Container]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Crane.png` | `WindConfig.Objects[Crane]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/CargoShip.png` | `WindConfig.Objects[CargoShip]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Buoy.png` | `WindConfig.Objects[Buoy]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Submarine.png` | `WindConfig.Objects[Submarine]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/CruiseShip.png` | `WindConfig.Objects[CruiseShip]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Bus.png` | `WindConfig.Objects[Bus]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Train.png` | `WindConfig.Objects[Train]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Skyscraper.png` | `WindConfig.Objects[Skyscraper]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Helicopter.png` | `WindConfig.Objects[Helicopter]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Jet.png` | `WindConfig.Objects[Jet]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Rocket.png` | `WindConfig.Objects[Rocket]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Satellite.png` | `WindConfig.Objects[Satellite]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/Meteor.png` | `WindConfig.Objects[Meteor]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/objects/Icons_etapa06/MiniBlackHole.png` | `WindConfig.Objects[MiniBlackHole]` | `Icon` | cartão/linha/chip do OBJECTS e do INDEX, 32–142 px | 1024² | pendente (pedido de asset) |
| `assets/ui/crates_etapa06/Industrial.png` | `WindConfig.Crates[Industrial]` | `Icon` | cartão da caixa em CRATES e abertura, ~190 px | 1024² | pendente (pedido de asset) |
| `assets/ui/crates_etapa06/Financial.png` | `WindConfig.Crates[Financial]` | `Icon` | cartão da caixa em CRATES e abertura, ~190 px | 1024² | pendente (pedido de asset) |
| `assets/ui/crates_etapa06/Harbor.png` | `WindConfig.Crates[Harbor]` | `Icon` | cartão da caixa em CRATES e abertura, ~190 px | 1024² | pendente (pedido de asset) |
| `assets/ui/crates_etapa06/Ocean.png` | `WindConfig.Crates[Ocean]` | `Icon` | cartão da caixa em CRATES e abertura, ~190 px | 1024² | pendente (pedido de asset) |
| `assets/ui/crates_etapa06/Metropolitan.png` | `WindConfig.Crates[Metropolitan]` | `Icon` | cartão da caixa em CRATES e abertura, ~190 px | 1024² | pendente (pedido de asset) |
| `assets/ui/crates_etapa06/Aerospace.png` | `WindConfig.Crates[Aerospace]` | `Icon` | cartão da caixa em CRATES e abertura, ~190 px | 1024² | pendente (pedido de asset) |
| `assets/ui/crates_etapa06/Ultimate.png` | `WindConfig.Crates[Ultimate]` | `Icon` | cartão da caixa em CRATES e abertura, ~190 px | 1024² | pendente (pedido de asset) |

## Prompts dos 21 ícones de objeto
Todos: papel = ícone do objeto nas janelas OBJECTS/INDEX; 1024 × 1024 PNG transparente.

### OilTank.png  (Industrial · Uncommon · Hp)
> Ícone quadrado de tanque de óleo cilíndrico laranja com uma faixa horizontal preta, tampa de escotilha cinza no topo e uma válvula pequena na lateral. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Excavator.png  (Industrial · Rare · Scrap)
> Ícone quadrado de escavadeira amarela compacta com a pá levantada à direita, esteiras azul-marinho e cabine ciano. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### CoolingTower.png  (Industrial · Epic · Hp)
> Ícone quadrado de torre de resfriamento de concreto cinza-claro, estreita no meio e larga na base e no topo, com vapor branco macio saindo do topo. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### ATM.png  (Financial · Uncommon · Scrap)
> Ícone quadrado de caixa eletrônico verde com tela escura, teclado, fenda e uma nota de dinheiro verde-clara saindo da fenda. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### ArmoredTruck.png  (Financial · Rare · Speed)
> Ícone quadrado de carro-forte azul com para-choque largo e cinza, para-brisa pequeno, faixa branca lateral e quatro rodas pretas. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### BankVault.png  (Financial · Epic · Scrap)
> Ícone quadrado de cofre de banco quadrado cor de bronze com uma grande roda dourada de abrir na porta e dois pés curtos. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Container.png  (Harbor · Rare · Hp)
> Ícone quadrado de contêiner de carga vermelho com nervuras verticais e duas travas de metal cinza na porta. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Crane.png  (Harbor · Epic · Auto)
> Ícone quadrado de guindaste de porto amarelo com lança longa, cabo e um gancho cinza pendurado, base com esteiras pretas. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### CargoShip.png  (Harbor · Legendary · Skill)
> Ícone quadrado de navio de carga baixo com casco azul-marinho e três blocos de carga (vermelho, amarelo e verde) sobre o convés. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Buoy.png  (Ocean · Rare · Heal)
> Ícone quadrado de boia marítima listrada de vermelho e branco com uma lâmpada amarela acesa no topo. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Submarine.png  (Ocean · Epic · Blast)
> Ícone quadrado de submarino amarelo com torre, periscópio levantado, duas vigias ciano e hélice na traseira. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### CruiseShip.png  (Ocean · Legendary · Xp)
> Ícone quadrado de transatlântico branco de dois conveses com faixa azul no casco, janelas ciano e uma chaminé vermelha. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Bus.png  (Metropolitan · Epic · Xp)
> Ícone quadrado de ônibus urbano amarelo com para-brisa amplo ciano, janelas laterais, faixa preta e rodas escuras. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Train.png  (Metropolitan · Legendary · Speed + Burst)
> Ícone quadrado de trem expresso vermelho com nariz inclinado, para-brisa ciano, faixa branca e janelas azuis. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Skyscraper.png  (Metropolitan · Mythic · Xp + Hp + Skill)
> Ícone quadrado de arranha-céu de vidro azul-claro com janelas em grade, topo escalonado e uma antena fina vermelha. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Helicopter.png  (Aerospace · Epic · Auto)
> Ícone quadrado de helicóptero verde com rotor largo no topo, bolha de cabine ciano, cauda longa com hélice pequena e esquis cinza. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Jet.png  (Aerospace · Legendary · Skill)
> Ícone quadrado de jato prateado de asas triangulares largas, cabine ciano e deriva traseira vertical. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Rocket.png  (Aerospace · Mythic · Blast + Skill)
> Ícone quadrado de foguete branco com ponta e aletas vermelhas, uma janela redonda ciano e bocal cinza-escuro. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Satellite.png  (Ultimate · Legendary · Xp + Auto)
> Ícone quadrado de satélite dourado com corpo cúbico, dois grandes painéis solares azuis em grade e uma antena parabólica branca. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Meteor.png  (Ultimate · Mythic · Speed + Burst)
> Ícone quadrado de meteoro de rocha marrom-acinzentada rachada com um núcleo laranja brilhante visível nas rachaduras. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### MiniBlackHole.png  (Ultimate · Mythic · Xp + Skill)
> Ícone quadrado de mini buraco negro: esfera de núcleo quase preto com um anel roxo brilhante inclinado em volta, sem partículas soltas. Vista 3/4 ligeiramente de cima. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

## Prompts das 7 caixas
Todos: papel = cartão da caixa na aba CRATES e peça central da abertura; 1024 × 1024 PNG transparente. Partir do mesmo formato de baú das caixas atuais (`assets/ui/crates/Neighborhood.png`, `PublicWorks.png`, `Airport.png`: anexar como referência).

### Industrial.png
> Ícone quadrado de uma caixa de recompensa fechada no mesmo formato de baú das caixas Neighborhood, Public Works e Airport do jogo, em tom cinza-aço, com faixas amarelas e pretas de obra na tampa, rebites e um pequeno pistão de metal na lateral. Vista 3/4 ligeiramente de cima, tampa levemente brilhante. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Financial.png
> Ícone quadrado de uma caixa de recompensa fechada no mesmo formato de baú das caixas Neighborhood, Public Works e Airport do jogo, em tom verde-dinheiro, com uma roda dourada de cofre no centro da frente e cantos dourados. Vista 3/4 ligeiramente de cima, tampa levemente brilhante. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Harbor.png
> Ícone quadrado de uma caixa de recompensa fechada no mesmo formato de baú das caixas Neighborhood, Public Works e Airport do jogo, em tom azul-porto, com duas travas de contêiner nas laterais e nervuras verticais na frente. Vista 3/4 ligeiramente de cima, tampa levemente brilhante. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Ocean.png
> Ícone quadrado de uma caixa de recompensa fechada no mesmo formato de baú das caixas Neighborhood, Public Works e Airport do jogo, em tom azul-ciano, com uma escotilha redonda de navio com parafusos na frente e detalhes de corda. Vista 3/4 ligeiramente de cima, tampa levemente brilhante. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Metropolitan.png
> Ícone quadrado de uma caixa de recompensa fechada no mesmo formato de baú das caixas Neighborhood, Public Works e Airport do jogo, em tom magenta, com uma silhueta de skyline de prédios com janelas acesas na tampa. Vista 3/4 ligeiramente de cima, tampa levemente brilhante. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Aerospace.png
> Ícone quadrado de uma caixa de recompensa fechada no mesmo formato de baú das caixas Neighborhood, Public Works e Airport do jogo, em tom roxo-azulado, com aletas de foguete nas laterais e uma faixa de asa na tampa. Vista 3/4 ligeiramente de cima, tampa levemente brilhante. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.

### Ultimate.png
> Ícone quadrado de uma caixa de recompensa fechada no mesmo formato de baú das caixas Neighborhood, Public Works e Airport do jogo, em tom vermelho-rosa, com um anel orbital brilhante inclinado em volta da caixa e cantos reforçados. Vista 3/4 ligeiramente de cima, tampa levemente brilhante. Estilo cartoon 3D low-poly de simulador Roblox, contorno azul-marinho grosso e uniforme, luz superior esquerda, lateral mais escura, um reflexo branco curto. Silhueta clara em 32 px. Objeto inteiro centralizado ocupando 88% da tela. PNG 1024 × 1024 com fundo transparente, sem chão, sombra externa, texto, moldura ou partículas.
