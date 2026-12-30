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
	-- o destruiu, encolhe e some dentro dele. Sem tornado perto ou fora dos tetos: usa o Collapse abaixo.
	Swallow = table.freeze({
		Seconds = 0.9,
		BigSeconds = 0.6, -- objeto com altura >= BigHeight: mais curto
		BigHeight = 40,
		Turns = 1.25, -- voltas em volta do eixo até sumir
		SpinTurns = 1.5, -- voltas do objeto em torno de si
		Inside = 0.45, -- some nesta fração da altura do tornado: dentro do funil, nunca por cima (30/12)
		EndScale = 0.06,
		Direction = -1, -- -1 = o sentido em que os tornados giram (anti-horário visto de cima), 1 = o contrário
		MaxDistance = 3, -- longe mais que MaxDistance x raio do tornado (ex.: golpe de skill): desaba normal
		-- celular: teto por partes animando juntas (ScaleTo+PivotTo por frame custa ~0,3 ms num modelo de 61
		-- partes no PC); somado ao teto Collapses do Tier
		MaxParts = 160, -- (o teto real agora é QualityConfig SwallowParts, por nível de gráfico)
		ScaleStep = 0.05, -- encolhe em degraus: ScaleTo por frame em todas as partes era o custo maior
	}),

	-- destroçado (25/12): a construção engolida pelo tornado racha e cada peça DELA entra no funil sozinha, do telhado
	-- para a base. 28/12: telhado, parede (Wreck.chunks) e base viram blocos com as cores da construção;
	-- blocos vêm da reserva e tudo se move num BulkMoveTo só. Usa os mesmos tetos do Swallow.
	Torn = table.freeze({
		-- antes de rachar, a construção inteira treme no lugar, cada vez mais forte (pedido de 28/12)
		Shake = table.freeze({
			Seconds = 0.3,
			PerHeight = 0.02, -- studs de balanço por stud de altura...
			Max = 0.7, -- ...até isto
			Tilt = 1.5, -- graus
			Rate = 14, -- idas e voltas por segundo
		}),
		-- depois do tremor a construção INTEIRA levanta e tomba para o tornado, e só racha no ar: sem isso a troca do
		-- modelo pelos blocos ficava à mostra, parada no chão (28/12)
		Lift = table.freeze({
			Seconds = 0.35,
			PerHeight = 0.45, -- sobe isto da altura...
			Max = 9, -- ...até isto (studs)
			Reach = 0.3, -- fração da distância até o eixo do tornado que ela anda
			Lean = 24, -- graus de tombo para o lado do tornado
		}),
		Ease = 1.4, -- aceleração das peças (2 = começam paradas)
		Seconds = 1,
		Pieces = table.freeze({ Low = 4, Medium = 8, High = 12 }), -- por construção, com telhado e base
		SmallPieces = table.freeze({ Low = 3, Medium = 4, High = 6 }), -- árvore, poste, banco, cerca...
		-- modelos com telhado de duas águas e o eixo da cumeeira (medido nas malhas); o resto tem telhado reto
		Gables = table.freeze({
			Cottage = "Z",
			House = "Z",
			Bungalow = "Z",
			Doghouse = "Z",
			Townhouse = "X",
			Villa = "X",
			BigHouse = "X",
		}),
		WallTop = 0.55, -- casas: a parede vai até isto da altura; daí para cima, telhado de duas águas
		Wall = 0.88, -- parede um pouco para dentro do telhado e da base
		BaseHeight = 0.08, -- espessura da base (fração da altura)...
		BaseMax = 2, -- ...até isto (studs)
		Order = 0.15, -- atraso da base em relação ao telhado (fração do tempo)
		Spread = 0.1, -- atraso sorteado por peça
		Open = 0.16, -- as peças se afastam isto do centro ao rachar
		OpenAt = 0.1, -- fração do tempo até terminar de rachar
		Spin = 5, -- radianos que cada peça gira até sumir
		EndScale = 0.06,
		ShrinkFrom = 0.25, -- fração do caminho em que começa a encolher
		Fit = 0.45, -- em um quarto do caminho nenhuma peça passa disto x raio do tornado
		SizeSteps = 8, -- encolhe em degraus (Size por quadro é caro)
	}),

	-- em pedaços no lugar (30/12): longe do tornado ou com a skill rodando, o objeto racha nas cores dele e os pedaços
	-- caem ali mesmo. Quanto menos vaga no teto (Max), menos pedaços por objeto; sem vaga, usa o Collapse.
	Crumble = table.freeze({
		Seconds = 1.2,
		Speed = 9, -- empurrão para os lados e para cima (studs/s)
		SpeedPerSize = 0.6, -- objeto largo espalha mais: + isto x metade da largura
		Gravity = 120,
		GravityPerHeight = 2.5, -- prédio alto cai no mesmo tempo
		Tilt = 70, -- graus que cada pedaço gira por segundo, no máximo
		MinPieces = 2,
		Max = table.freeze({ Low = 20, Medium = 120, High = 240 }), -- ao mesmo tempo; uma skill derruba uns 48 objetos por vez
	}),

	-- desabamento (client/City/WreckPresenter): afunda Sink x altura e inclina até MaxTilt, sem física
	Collapse = table.freeze({
		Seconds = 0.45,
		Sink = 0.7,
		MaxTilt = 14,
	}),
	-- megaconstruções mais fortes (etapa 03, 17/12): em vez de engolidas viram um desabamento próprio, lento, que
	-- tomba para o lado OPOSTO ao tornado que as derrubou (sem tornado perto: lado sorteado pelo id), soltando
	-- mais pedaços (Torn.Pieces x PieceMult). Mesma regra para todo cliente (seed = id).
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
	}),
	-- veículos: racham nas próprias peças (rodas, portas, capô), nunca em blocos de concreto. Medidas do modelo, frente
	-- em -Z, Y a partir do chão. As primeiras são as que o celular fraco mostra (Torn.Pieces corta a lista).
	Vehicles = table.freeze({
		Car = table.freeze({
			{ Size = { 4.6, 1.9, 4.7 }, Pos = { 0, 1.7, -2.6 }, Role = "Body" },
			{ Size = { 4.6, 1.9, 4.9 }, Pos = { 0, 1.7, 2.4 }, Role = "Body" },
			{ Size = { 4.6, 0.8, 4.8 }, Pos = { 0, 5, 1.1 }, Role = "Body" }, -- teto
			{ Size = { 1, 2.2, 2.2 }, Pos = { -2.8, 1.1, -3.1 }, Role = "Tire" },
			{ Size = { 1, 2.2, 2.2 }, Pos = { 2.8, 1.1, 3.1 }, Role = "Tire" },
			{ Size = { 3.6, 1.8, 4.6 }, Pos = { 0, 3.7, 1 }, Role = "Glass" },
			{ Size = { 1, 2.2, 2.2 }, Pos = { 2.8, 1.1, -3.1 }, Role = "Tire" },
			{ Size = { 1, 2.2, 2.2 }, Pos = { -2.8, 1.1, 3.1 }, Role = "Tire" },
			{ Size = { 3.6, 0.4, 2.7 }, Pos = { 0, 3, -2.9 }, Role = "Body" }, -- capô
			{ Size = { 0.35, 2.4, 3.4 }, Pos = { -2.5, 2.6, 0.6 }, Role = "Body" }, -- portas
			{ Size = { 0.35, 2.4, 3.4 }, Pos = { 2.5, 2.6, 0.6 }, Role = "Body" },
			{ Size = { 4.6, 0.7, 0.5 }, Pos = { 0, 0.8, -5.2 }, Role = "Metal" }, -- para-choque
		}),
	}) :: { [string]: { { Size: { number }, Pos: { number }, Role: string } } },
	VehicleColors = table.freeze({
		Body = table.freeze({ 236, 64, 64 }), -- só quando o modelo não diz a cor
		Tire = table.freeze({ 38, 40, 48 }),
		Glass = table.freeze({ 128, 200, 236 }),
		Metal = table.freeze({ 196, 200, 210 }),
	}) :: { [string]: { number } },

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
