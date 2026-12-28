--!strict
-- Mapa "vasto": névoa por tier + horizonte falso (Logic/Horizon, client/City/HorizonClient).
-- Todos os números são ESTIMATIVA: calibrar olhando no Studio (distâncias em studs a partir da borda da grade).
--   Fog: multiplica a densidade do Atmosphere do bioma (MapConfig Lighting.AtmosphereDensity) e soma Haze.
--        Low = mesma névoa do Medium (21/12: com mais que isso o celular parecia dentro de um nevoeiro).
--   Ring: faixa (a partir da borda da grade) onde ficam os silhuetas, por tipo de borda do bioma.
--   Counts: silhuetas por tier (Skyline = prédios em caixa; Hills = morros em degraus de 2 peças).
--   Tone: 0..1 entre AtmosphereColor (0, claro) e AtmosphereDecay (1, escuro); Near/Far = tom da peça mais perto/longe da faixa.

export type Count = { Skyline: number, Hills: number, Blocks: number, Pillars: number, Giants: number }
export type Fog = { DensityMul: number, HazeAdd: number }
export type Band = { Inner: number, Outer: number }

return table.freeze({
	Fog = table.freeze({
		Low = table.freeze({ DensityMul = 1.35, HazeAdd = 0.45 }),
		Medium = table.freeze({ DensityMul = 1.35, HazeAdd = 0.45 }),
		High = table.freeze({ DensityMul = 1.3, HazeAdd = 0.25 }), -- 26/12: era 1.15; fundo um pouco mais suave (pedido do usuário)
	}),
	Counts = table.freeze({
		Low = table.freeze({ Skyline = 22, Hills = 14, Blocks = 100, Pillars = 0, Giants = 4 }),
		Medium = table.freeze({ Skyline = 44, Hills = 26, Blocks = 200, Pillars = 420, Giants = 8 }),
		High = table.freeze({ Skyline = 80, Hills = 42, Blocks = 320, Pillars = 300, Giants = 14 }),
	}),
	-- Valley já tem colinas e serras até ~2800 da borda: o horizonte falso fica atrás delas
	Ring = table.freeze({
		Valley = table.freeze({ Inner = 2900, Outer = 3700 }),
		Beach = table.freeze({ Inner = 900, Outer = 2200 }),
		IceSea = table.freeze({ Inner = 900, Outer = 2200 }),
	}),
	-- Cidade de fora (Logic/Horizon.outerCity): continua a cidade além da borda da grade, só visual. Distâncias = da
	-- borda da grade (Gap = folga, Reach = teto). Counts.Blocks = prédios por tier (os terrenos mais perto da borda
	-- enchem primeiro, então o tier decide até onde a cidade vai); Counts.Pillars = espaço entre pilares da rodovia
	-- em studs (0 = sem pilares). Ruas e calçada: mesma largura da ilha (CityConfig.CellSize 3: rua 2 = 6, avenida 3 = 9,
	-- calçada 1 = 3). Models = os mesmos modelos de Buildings/Templates (~10 peças cada; a união em 1 peça falha
	-- nesses modelos: CSG non-manifold).
	OuterCity = table.freeze({
		Borders = table.freeze({ Valley = true }),
		Gap = 0,
		Reach = 1200,
		Pitch = 60, -- distância entre ruas (quarteirão de 60 x 60)
		StreetWidth = 6,
		AvenueWidth = 9,
		AvenueEvery = 4, -- uma avenida a cada tantas ruas
		WalkWidth = 3, -- calçada de cada lado
		GroundTop = 0.05, -- topo da grama dos terrenos (CityConfig.Heights.Lot)
		WalkTop = 0.3, -- CityConfig.Heights.Walk
		-- Chão de reserva (Ground/GiantGround): ABAIXO do Meadow da ilha (topo = CityConfig.Heights.Lot, cobre tudo fora da
		-- grade). Peças coplanares com o Meadow brigam no z-buffer (laje piscando por cima do terreno de longe).
		FloorTop = -0.55,
		-- rua 0.3 acima da calçada: com menos (0.03) a rua e a calçada de ruas que se cruzam brigam de longe
		RoadTop = 0.6,
		DetailNear = table.freeze({ Low = 34, Medium = 80, High = 135 }), -- detalhe apenas nos primeiros quarteiroes
		EmptyLot = 0.1, -- fração de terrenos sem prédio
		Downtowns = 3, -- centros de torres
		DowntownAt = { 60, 260 }, -- distância da borda da grade até cada centro
		DowntownRadius = 120, -- torres até aqui do centro, prédios médios até o dobro, depois casas
		Models = table.freeze({
			Tower = table.freeze({ "OfficeTower", "GlassTower", "RedTower", "ApartmentTall", "Tower" }),
			Mid = table.freeze({ "Apartment", "Office", "Shop", "Bank" }),
			House = table.freeze({ "House", "Cottage", "BigHouse", "Villa", "Townhouse", "Bungalow" }),
		}),
		-- ruas da ilha que continuam para fora (Horizon.streetEnds), em CÉLULAS da grade: MinStreak = trecho reto mínimo
		-- para valer como rua, MaxInside = quão fundo da borda a rua pode começar, MaxWidth = mais largo que isso é
		-- rua paralela à borda (não continua). EndClear = folga (studs) entre a rua e um terreno de fora.
		EndClear = 14,
		EndBend = 10,
		EndCurveSteps = 4,
		-- Bairro dos Gigantes (Horizon.outerCity): faixa além do fim da cidade de fora com chão, avenida em anel, pátios e as
		-- torres maiores da cidade em escala enorme; só visual e só aqui (a costa invisível, CityGen.Walls/ColliderHeight,
		-- impede o jogador de chegar). Gap = folga depois do último terreno; MaxFromEdge = borda de fora (colinas ~1500);
		-- MinBand = largura mínima da faixa para existir; Footprint = lado (studs) do modelo na escala 1 (pátio e
		-- afastamento); Spacing = fator da distância mínima entre gigantes (centro a centro = soma dos raios x Spacing; 2.4 = bem afastados); Edge = folga da borda; Tries = tentativas
		-- por gigante. Counts.Giants = gigantes por tier (~10 peças cada + 1 pátio), sem colisão.
		Giants = table.freeze({
			Models = table.freeze({ "OfficeTower", "GlassTower", "RedTower", "ApartmentTall", "Tower" }),
			Scale = { 5, 8 },
			Gap = 40,
			MaxFromEdge = 1450,
			MinBand = 250,
			Footprint = 30,
			Spacing = 2.4,
			Edge = 20,
			Tries = 400,
			AvenueWidth = 24,
		}),
		Ends = table.freeze({ MinStreak = 6, MaxInside = 45, MaxWidth = 8 }),
		Highway = table.freeze({ At = 0.15, Width = 22, Height = 22, Thick = 4 }),
	}),
	DefaultBorder = "Beach",
	Skyline = table.freeze({
		Width = { 60, 170 },
		Depth = { 50, 140 },
		Height = { 70, 320 },
		Chance = 0.5, -- chance de um 2º bloco encostado (silhueta de prédio com degrau)
	}),
	Hills = table.freeze({
		Width = { 260, 620 },
		Height = { 50, 190 },
		Taper = 0.6, -- a peça de cima tem esse tanto da largura da de baixo
	}),
	Tone = table.freeze({ Near = 0.75, Far = 0.2 }),
	Rebuild = 0.3, -- segundos de espera ao trocar de tier antes de refazer o anel
})
