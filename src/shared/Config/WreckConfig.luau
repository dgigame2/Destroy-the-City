--!strict
-- Destroços (AUDITORIA §8.3). Escolha pela semente = BuildingId (Logic/Wreck): todo cliente vê o MESMO.
-- A base do destroço ainda é a pilha PROVISÓRIA de blocos (Logic/Ruins); na Etapa 3 vira mesh do Blender
-- (36 = 4 tamanhos x 3 famílias x 3 variantes), escolhida pelo mesmo Wreck.pick. Objetos que não contam no
-- progresso (Value 0: carros, árvores, postes...) só somem.

return table.freeze({
	-- tamanho pela área do footprint (studs²)
	Sizes = table.freeze({
		table.freeze({ Name = "P", MaxArea = 150 }),
		table.freeze({ Name = "M", MaxArea = 500 }),
		table.freeze({ Name = "G", MaxArea = 1500 }),
		table.freeze({ Name = "GG", MaxArea = math.huge }),
	}),
	-- família pelo nome do template (trecho do nome); sem trecho = DefaultFamily
	Families = table.freeze({
		Commercial = table.freeze({
			"Office",
			"Skyscraper",
			"GlassTower",
			"SpireTower",
			"RedTower",
			"TwinTowers",
			"TVTower",
			"ClockTower",
			"Bank",
			"Hotel",
			"Shop",
			"Store",
			"Supermarket",
			"Cafe",
			"Museum",
			"Hospital",
			"School",
			"Stadium",
			"Church",
			"Kiosk",
			"Terminal",
		}),
		Industrial = table.freeze({
			"Factory",
			"Warehouse",
			"Container",
			"Crane",
			"CoolingTower",
			"OilTank",
			"SmokeStack",
			"Hangar",
			"PowerPylon",
			"WaterTower",
			"ControlTower",
			"GasStation",
			"FireStation",
		}),
		Residential = table.freeze({}),
	}),
	DefaultFamily = "Residential",
	Variants = 3,

	-- engolido (client/City/WreckPresenter + Logic/Swallow): o objeto vai em espiral para o eixo do tornado que
	-- o destruiu, sobe, encolhe e some dentro dele. Sem tornado perto ou fora dos tetos: usa o Collapse abaixo.
	Swallow = table.freeze({
		Seconds = 0.9,
		BigSeconds = 0.6, -- objeto com altura >= BigHeight: mais curto
		BigHeight = 40,
		Turns = 1.25, -- voltas em volta do eixo até sumir
		SpinTurns = 1.5, -- voltas do objeto em torno de si
		Rise = 1.6, -- sobe Rise x raio do tornado
		EndScale = 0.06,
		Direction = 1, -- 1 = anti-horário visto de cima, -1 = horário
		MaxDistance = 3, -- longe mais que MaxDistance x raio do tornado (ex.: golpe de skill): desaba normal
		-- celular: teto por partes animando juntas (ScaleTo+PivotTo por frame custa ~0,3 ms num modelo de 61
		-- partes no PC); somado ao teto Collapses do Tier
		MaxParts = 160, -- (o teto real agora é QualityConfig SwallowParts, por nível de gráfico)
		ScaleStep = 0.05, -- encolhe em degraus: ScaleTo por frame em todas as partes era o custo maior
	}),

	-- destroçado (25/12): a construção engolida pelo tornado racha e cada peça DELA entra no funil sozinha, do telhado
	-- para a base. Nenhuma peça nova é criada e tudo se move num BulkMoveTo só (medido 25/12: 156 peças = 0,6 ms por quadro, igual ao engolir inteiro).
	-- Usa os mesmos tetos do Swallow. Objetos pequenos (menos de MinParts peças) continuam entrando inteiros.
	Torn = table.freeze({
		Seconds = 1.3,
		MinParts = 4,
		Order = 0.4, -- atraso da base em relação ao telhado (fração do tempo)
		Spread = 0.15, -- atraso sorteado por peça
		Open = 0.12, -- as peças se afastam isto do centro ao rachar
		OpenAt = 0.12, -- fração do tempo até terminar de rachar
		Spin = 9, -- radianos que cada peça gira até sumir
		EndScale = 0.25,
		SizeSteps = 4, -- encolhe em degraus (Size por quadro é caro)
	}),

	-- desabamento (client/City/WreckPresenter): afunda Sink x altura e inclina até MaxTilt, sem física
	Collapse = table.freeze({
		Seconds = 0.45,
		Sink = 0.7,
		MaxTilt = 14,
	}),
	-- megaconstruções mais fortes (etapa 03, 17/12): em vez de engolidas viram um desabamento próprio, lento, que
	-- tomba para o lado OPOSTO ao tornado que as derrubou (sem tornado perto: lado sorteado pelo id), soltando
	-- placas grandes (Pieces x PieceMult, tamanho x PlateSize). Mesma regra para todo cliente (seed = id).
	Landmarks = table.freeze({
		Templates = table.freeze({
			SuperSkyscraper = true,
			MegaStadium = true,
			SpaceCenter = true,
			MegaTower = true,
			GrandSpire = true,
		}),
		Seconds = 1.8,
		MaxTilt = 26,
		Sink = 0.85,
		PieceMult = 2,
		PlateSize = 2.2,
	}),
	-- pedaços voando (pool, CFrame por frame, sem física); quantidade pelo tamanho, cortada pelo teto do Tier
	Pieces = table.freeze({
		PerSize = table.freeze({ P = 2, M = 4, G = 6, GG = 8 }),
		Speed = 26,
		MaxSize = 2.6,
		Gravity = 120,
		Seconds = 1.1, -- some (encolhe) no fim
	}),

	-- pilha provisória (Logic/Ruins)
	Ruins = table.freeze({
		FromTier = 1,
		Cell = 4,
		MaxCells = 3,
		Margin = 0.9,
		HeightByTier = table.freeze({ 1, 1.4, 2, 2.6, 3.2, 4, 5 }),
		MinHeight = 0.35,
		Chunks = 0.25,
		MaxParts = 8,
		Concrete = table.freeze({ 150, 150, 155 }),
		DarkConcrete = table.freeze({ 105, 105, 112 }),
	}),
})
