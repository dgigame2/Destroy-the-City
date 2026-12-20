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
			table.freeze({ Min = 40, Hp = 8300, Xp = 1600, Ref = 40 }),
			-- 17/12: classes 7-14 = prédios do Garden Village (Override abaixo). Min = limite automático (crescente);
			-- Ref = valor de referência só da escala de HP/XP (não é crescente). Classe 14 reservada para a megaconstrução (etapa 03).
			table.freeze({ Min = 100, Hp = 9300, Xp = 1750, Ref = 45 }),
			table.freeze({ Min = 400, Hp = 12600, Xp = 2200, Ref = 66 }),
			table.freeze({ Min = 1000, Hp = 17000, Xp = 3400, Ref = 111 }),
			table.freeze({ Min = 2500, Hp = 22500, Xp = 4900, Ref = 60 }),
			table.freeze({ Min = 6000, Hp = 30000, Xp = 5900, Ref = 115 }),
			table.freeze({ Min = 15000, Hp = 40500, Xp = 8600, Ref = 238 }),
			table.freeze({ Min = 40000, Hp = 65000, Xp = 14000, Ref = 560 }),
			table.freeze({ Min = 100000, Hp = 100000, Xp = 22000, Ref = 1000 }),
		}),
		-- Mapeamento explícito por modelo (17/12, etapa 01): cada prédio grande tem a sua classe, 6 a 13
		Override = table.freeze({
			TVTower = 5,
			ControlTower = 3,
			SmokeStack = 3,
			PowerPylon = 3,
			GlassTower = 6,
			OfficeTower = 7,
			Tower = 8,
			-- 18/12: torres finas no lugar das fontes (Config/SlimTowerConfig): mesma classe do modelo base
			GlassTowerSlim = 6,
			OfficeTowerSlim = 7,
			TowerSlim = 8,
			ConventionCenterSlim = 9,
			Museum = 9,
			TwinTowers = 10,
			SpireTower = 11,
			Skyscraper = 12,
			Stadium = 13,
			-- etapa 03 (17/12): megaconstruções (Buildings/MegaBuildings), um lote = um alvo com um único crédito
			ShoppingMall = 8,
			ConventionCenter = 9,
			NuclearPlant = 10,
			CargoShip = 10,
			CruiseShip = 11,
			SuspensionBridge = 11,
			SuperSkyscraper = 12,
			MegaStadium = 13,
			SpaceCenter = 13,
			-- 17/12: MegaTower e GrandSpire saíam no nível 24 (último, onde já está tudo): agora abrem no 23 (classe 13);
			-- a vida continua 100 mil / 140 mil pelo Scale abaixo. A classe 14 fica reservada, sem modelo.
			MegaTower = 13,
			GrandSpire = 13,
		}),
		-- multiplicador FIXO de vida e XP de um modelo (ignora a escala por volume, que o valor grande das
		-- megaconstruções estouraria): megas = 1x a tabela da classe; GrandSpire = 1,4x (100 mil -> 140 mil HP)
		Scale = table.freeze({
			ShoppingMall = 1,
			ConventionCenter = 1,
			NuclearPlant = 1,
			CargoShip = 1,
			CruiseShip = 1,
			SuspensionBridge = 1,
			SuperSkyscraper = 1,
			MegaStadium = 1,
			SpaceCenter = 1,
			MegaTower = 100000 / 65000, -- vida 100 mil (era classe 14)
			GrandSpire = 140000 / 65000, -- vida 140 mil (1,4x a MegaTower)
		}),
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
