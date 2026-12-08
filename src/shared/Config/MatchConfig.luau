--!strict
-- Partida nova (docs/AUDITORIA.md, seção 8): a cidade é DADO no servidor e modelo no cliente.
-- Milestones = marcos compartilhados do progresso (fração do VALOR total destruído, não da contagem).
-- CompleteAt = com essa fração o servidor derruba o que sobrou e a cidade chega a 100% (ninguém caça a
--   última casinha escondida).
-- DeltaInterval = de quanto em quanto tempo o servidor junta as mudanças num lote (CityDelta).
-- HpLevels = degraus da vida enviada ao cliente (1 byte: 1..255 vivo, 0 = destruída).
-- Cast = limite de pedidos por jogador (token bucket): Rate por segundo, até Burst seguidos.
-- GridCell = tamanho da célula da grade espacial do servidor (studs).
-- Value = valor de destruição: área (studs²) × altura^HeightExp × Weight[categoria] × Scale.
--   Categorias com peso 0 (flores, postes...) quebram, mas não contam no progresso.
-- Resistance = vida, XP e dano reduzido (Logic/Resistance):
--   Classes[c] abre na forma c (TornadoConfig.Forms). Min = valor a partir do qual é desta classe;
--   Hp = ~5 s do dano do nível em que a forma abre. Xp = escada de 26/11: ir atrás da classe que acabou de abrir
--   rende ~100% (c2–c5) e ~85% (c6–c8, limitado pela caminhada) do que farmar as classes velhas (análise no Obsidian,
--   "Progressao - analise 26-11"). O XP de quem cai é dividido pelo dano de quem ajudou (Logic/Assist).
--   Override = classe fixa de um modelo. PerClass = dano que sobra por classe acima da forma.
--   Prop = objetos pequenos (classe 0): XP por modelo ou categoria; vida = XP x HpPerXp.
--   Heal = sem dano por Delay s, a construção recupera Share da vida máxima a cada Every s.
-- VictorySeconds = tempo da comemoração antes de voltar ao lobby.

return table.freeze({
	Milestones = table.freeze({ 0.25, 0.5, 0.75, 1 }),
	CompleteAt = 0.985,
	DeltaInterval = 0.1,
	RegenSeconds = 60, -- construção destruída volta inteira depois disto (a cidade nunca acaba)
	HpLevels = 255,
	Cast = table.freeze({ Rate = 8, Burst = 12 }),
	GridCell = 32,
	-- queima do Fogo (Etapa 4): o servidor aplica o dano a cada Tick s; no máximo MaxBurning construções
	-- queimando na partida inteira (teto de CPU do servidor e de efeitos no cliente)
	Burn = table.freeze({ Tick = 0.5, MaxBurning = 120 }),
	-- alvos que a cadeia do raio / o fogo que espalha consideram em volta de cada ponto
	ChainCandidates = 24,
	Value = table.freeze({
		Scale = 0.01,
		HeightExp = 0.5,
		Weight = table.freeze({
			Building = 1,
			Aircraft = 1,
			Stall = 0.6,
			Yard = 0.5,
			Vehicle = 0,
			Boat = 0,
			Tree = 0,
			Plant = 0,
			Leisure = 0,
			Street = 0,
			Beach = 0,
		}),
	}),
	Resistance = table.freeze({
		Classes = table.freeze({
			table.freeze({ Min = 4, Hp = 150, Xp = 12 }),
			table.freeze({ Min = 6.5, Hp = 290, Xp = 36 }),
			table.freeze({ Min = 10, Hp = 720, Xp = 80 }),
			table.freeze({ Min = 19.8, Hp = 1750, Xp = 300 }),
			table.freeze({ Min = 25, Hp = 3400, Xp = 800 }),
			table.freeze({ Min = 40, Hp = 8300, Xp = 1600 }),
			table.freeze({ Min = 100, Hp = 20000, Xp = 3200 }),
			table.freeze({ Min = 400, Hp = 50000, Xp = 6000 }),
			-- classe 9 (Ash Twister): reservada, nenhum prédio chega a Min 1000 ainda (provisória)
			table.freeze({ Min = 1000, Hp = 120000, Xp = 12000 }),
			-- classe 10 (Maelstrom): reservada, provisória
			table.freeze({ Min = 2500, Hp = 360000, Xp = 36000 }),
			-- classe 11 (Reefbreaker): reservada, provisória
			table.freeze({ Min = 6000, Hp = 1080000, Xp = 100000 }),
			-- classe 12 (Twin Vortex): reservada, provisória
			table.freeze({ Min = 15000, Hp = 3240000, Xp = 300000 }),
			-- classe 13 (Obsidian Fang): reservada, provisória
			table.freeze({ Min = 40000, Hp = 9720000, Xp = 900000 }),
			-- classe 14 (Magma Titan): reservada, provisória
			table.freeze({ Min = 100000, Hp = 29160000, Xp = 2700000 }),
		}),
		-- Stadium: 108x84 passaria para a classe 8 pelo valor; fica na 7 (mesma vida/XP de antes)
		Override = table.freeze({ TVTower = 5, ControlTower = 3, SmokeStack = 3, PowerPylon = 3, Stadium = 7 }),
		MaxScale = 1.6,
		PerClass = 0.2,
		-- nível mínimo do jogador para ferir o objeto (abaixo disso o dano é 0). Modelo vence categoria.
		MinLevel = table.freeze({
			ByCategory = table.freeze({ Vehicle = 2, Tree = 3 }),
			ByTemplate = table.freeze({
				House = 4,
				Cottage = 4,
				BigHouse = 4,
				CornerStore = 4,
				BeachHouse = 4,
				Bungalow = 4,
				SnowCabin = 4,
				Villa = 4,
			}),
		}),
		Prop = table.freeze({
			HpPerXp = 8,
			Default = 2,
			ByTemplate = table.freeze({
				Truck = 8,
				Bus = 8,
				Gazebo = 8,
				Playground = 8,
				Yacht = 8,
				Iceberg = 8,
				Fountain = 5,
				BusStop = 5,
				Slide = 3,
				Seesaw = 3,
				PicnicTable = 3,
				PatioSet = 3,
			}),
			ByCategory = table.freeze({ Vehicle = 5, Boat = 5, Stall = 5, Tree = 3 }),
		}),
		Heal = table.freeze({ Delay = 5, Every = 0.5, Share = 0.1 }),
	}),
	VictorySeconds = 8,
	-- dinheiro da partida por destruição: Value × PerValue; quem destrói fica com DestroyerShare e o resto é
	-- dividido entre a party inteira (D5: com 4 jogadores o dinheiro não fica 4× menor). PROVISÓRIO.
	Money = table.freeze({ PerValue = 1, DestroyerShare = 0.6 }),
	-- gemas extras de cada marco (25, 50 e 75%) em fração das gemas da vitória: somam +30% (AUDITORIA §11)
	MilestoneGems = table.freeze({ 0.1, 0.1, 0.1, 0 }),
})
