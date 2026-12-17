--!strict
-- Plantas das cidades (Logic/CityGen). Coordenadas em unidades de planta (CityConfig.PlanUnit studs);
-- x cresce para a direita (+X), z para baixo no desenho (+Z). Retângulos: {x0, z0, x1, z1} (x1/z1 exclusivos).
-- Ruas e rios: linhas com largura em unidades; ruas passam por cima dos rios (pontes).
-- Streets: grades de ruas automáticas (Every = distância entre ruas; Skip = trechos pulados; Holes = sem ruas).
-- Coast: a terra é uma ilha arredondada com a costa ondulada; fora dela é mar (atrás de paredes invisíveis).
-- Coast.Wild: margem natural entre a cidade e o mar (a cidade acaba antes, com contorno irregular).
--
-- Zonas (áreas de progressão), na ordem: a 1 é onde o jogador começa; cada uma só abre quando a anterior
-- foi toda comida (aos 98% o resto é coletado sozinho). Cada zona tem etapas em ordem (Steps): a região de
-- cada etapa e o maior tamanho de construção dela (Cap). Terminar uma etapa deixa você grande o bastante
-- para comer tudo da próxima (Logic/ZoneBalance), então dá para varrer região por região.
-- Tamanho das zonas: o tempo de cada uma fica parecido (a 1ª é a menor e mais rápida). Como você cresce e
-- anda mais rápido, cada zona é bem maior que a anterior (ESTIMATIVA em CityConfig.Progression; o teste
-- Cities.spec confere).
-- As bordas entre zonas ficam no meio de avenidas (a barreira atravessa a rua, como um portão).

type Point = { number }

local function road(width: number, ...: Point)
	return { Width = width, Points = { ... } }
end

local function rect(x0: number, z0: number, x1: number, z1: number): { number }
	return { x0, z0, x1, z1 }
end

local plans = {}

-- Garden Village: nasce na praça segura do centro (SAFE ZONE). De dentro para fora: casinhas, feirinha e lojinhas
-- (etapa 3) -> escolas, mercados, oficinas e prédios médios (etapa 5) -> extremos com os alvos de mais XP (etapa 7):
-- polo de torres e estação ao norte (avenida z 46), usina e galpões a oeste, aeroporto a sudoeste, galpões de
-- carga a sudeste (via de carga z 137) e museu/hospital a leste. Sem rio nem lago no meio da cidade.
-- Não há modelo de trem: a "estação" usa o Terminal e a "ferrovia" é a via de carga.
plans.GardenVillage = {
	Width = 232,
	Depth = 208,
	DefaultDistrict = "Suburb",
	FinalScale = 18,
	SafeZone = rect(102, 90, 130, 118), -- praça de 168 studs (o maior tornado, ~130 de largura, cabe inteiro), centro (116, 104)
	Coast = {
		Inset = 6,
		Radius = 26,
		Amplitude = 4,
		Wavelength = 30,
		Shore = 2,
		Seed = 11,
		Wild = { Min = 1, Max = 3, Wavelength = 18 }, -- gramado com árvores antes do mar
	},
	Zones = {
		{
			Name = "GARDEN VILLAGE",
			Rects = { rect(0, 0, 232, 208) },
			Steps = {
				{ Cap = 3, Rects = { rect(92, 80, 141, 127) } },
				{ Cap = 5, Rects = { rect(74, 71, 164, 136), rect(119, 136, 166, 170) } },
				{ Cap = 7 },
			},
		},
	},
	Districts = {
		{ Kind = "Market", Rect = rect(100, 84, 124, 97) },
		{ Kind = "Commercial", Rect = rect(129, 93, 169, 107) },
		{ Kind = "Apartments", Rect = rect(133, 71, 171, 93) },
		{ Kind = "Apartments", Rect = rect(138, 122, 166, 152) },
		{ Kind = "Commercial", Rect = rect(75, 72, 96, 123) },
		{ Kind = "Airport", Rect = rect(62, 134, 118, 178) },
		{ Kind = "Industrial", Rect = rect(30, 72, 74, 115) },
		{ Kind = "Industrial", Rect = rect(167, 130, 198, 160) },
		{ Kind = "Downtown", Rect = rect(81, 31, 169, 70) },
		{ Kind = "Downtown", Rect = rect(170, 69, 195, 93) },
		{ Kind = "Apartments", Rect = rect(172, 101, 199, 125) },
		{ Kind = "Park", Rect = rect(119, 137, 145, 160) },
		-- expansão (27/11): bandas novas em volta da cidade antiga
		{ Kind = "Downtown", Rect = rect(96, 8, 170, 31) }, -- norte: torres continuam o polo
		{ Kind = "Apartments", Rect = rect(170, 8, 226, 31) },
		{ Kind = "Apartments", Rect = rect(8, 8, 52, 31) },
		{ Kind = "Industrial", Rect = rect(8, 72, 30, 118) }, -- oeste: pátio de carga da usina
		{ Kind = "Commercial", Rect = rect(8, 31, 32, 70) },
		{ Kind = "Apartments", Rect = rect(198, 31, 226, 69) }, -- leste
		{ Kind = "Downtown", Rect = rect(200, 84, 226, 128) }, -- leste: polo de torres na ponta da avenida
		{ Kind = "Industrial", Rect = rect(198, 130, 226, 172) }, -- sudeste: galpões continuam
		{ Kind = "Airport", Rect = rect(62, 178, 118, 202) }, -- sul: estacionamento e hangares do aeroporto
		{ Kind = "Commercial", Rect = rect(118, 178, 170, 202) },
		-- quadra só do estádio: bairro sem regras em DistrictConfig = nada gerado (só postes da calçada)
		{ Kind = "Stadium", Rect = rect(46, 40, 79, 70) },
	},
	Areas = {
		{ Kind = "Runway", Rect = rect(64, 138, 70, 196) }, -- pista comprida, separada do pátio
		{ Kind = "Asphalt", Rect = rect(73, 138, 116, 176) }, -- pátio dos aviões
		{ Kind = "Asphalt", Rect = rect(73, 182, 98, 198), District = "Parking" }, -- estacionamento do terminal
		{ Kind = "Asphalt", Rect = rect(100, 182, 116, 198) }, -- hangares
		{ Kind = "Asphalt", Rect = rect(11, 75, 72, 113) }, -- usina + pátio de carga
		{ Kind = "Asphalt", Rect = rect(168, 132, 220, 170) }, -- pátio dos galpões de carga
		{ Kind = "Hill", Rect = rect(170, 33, 192, 53), Levels = 3 },
		{ Kind = "Plaza", Rect = rect(90, 38, 106, 54) },
		-- quadra do estádio: estacionamento atrás (norte; vagas, carros, guarita e cancela na Logic/StadiumGrounds)
		-- e praça embaixo e na frente do estádio (cobre o estádio inteiro em toda dificuldade)
		{ Kind = "Asphalt", Rect = rect(48, 42, 77, 50), District = "StadiumParking" },
		{ Kind = "Plaza", Rect = rect(52, 50, 72, 68) },
	},
	Rivers = {},
	Roads = {
		-- avenidas antigas, agora até a borda nova
		road(3, { 8, 70 }, { 170, 70 }, { 197, 79 }, { 224, 79 }),
		road(3, { 8, 119 }, { 77, 119 }, { 95, 114 }, { 103, 114 }),
		road(3, { 129, 114 }, { 139, 114 }, { 163, 120 }, { 224, 120 }),
		road(3, { 79, 8 }, { 79, 119 }, { 62, 134 }, { 62, 200 }),
		road(3, { 117, 8 }, { 117, 91 }),
		road(3, { 117, 117 }, { 117, 200 }),
		road(3, { 129, 102 }, { 151, 102 }, { 173, 94 }, { 224, 94 }),
		road(2, { 79, 104 }, { 103, 104 }),
		-- anel em volta da praça segura (cantos cortados)
		road(
			3,
			{ 103, 94 },
			{ 106, 91 },
			{ 126, 91 },
			{ 129, 94 },
			{ 129, 114 },
			{ 126, 117 },
			{ 106, 117 },
			{ 103, 114 },
			{ 103, 94 }
		),
		road(3, { 62, 134 }, { 120, 134 }, { 150, 131 }, { 162, 120 }, { 162, 70 }),
		road(2, { 117, 161 }, { 190, 161 }, { 198, 145 }, { 198, 120 }), -- via de carga
		road(2, { 190, 161 }, { 224, 161 }),
		road(2, { 8, 96 }, { 30, 96 }), -- via de carga da usina
		road(3, { 8, 31 }, { 224, 31 }), -- avenida norte nova
		road(3, { 118, 178 }, { 224, 178 }), -- avenida sul nova
		road(2, { 32, 31 }, { 32, 70 }),
		road(2, { 198, 31 }, { 198, 79 }),
		road(2, { 98, 178 }, { 98, 200 }), -- entrada do aeroporto
		-- ruas da quadra do estádio (com as avenidas x 79 e z 70): esticam junto com a cidade em toda dificuldade
		road(2, { 46, 31 }, { 46, 70 }),
		road(2, { 46, 40 }, { 79, 40 }),
	},
	Streets = {
		{
			Rect = rect(33, 33, 196, 70),
			Every = { 13, 11 },
			Width = 2,
			Skip = 0.06,
			Holes = {
				-- só o lugar de cada marco: as ruas em volta continuam (sem terreno vazio no polo de torres)
				rect(41, 35, 80, 71), -- quadra do estádio + 5 unidades em volta (sem rua fininha perto das ruas novas)
				rect(82, 57, 93, 68),
				rect(103, 57, 114, 68),
				rect(88, 36, 108, 56), -- praça da torre
				rect(122, 41, 132, 49),
				rect(141, 36, 152, 48),
				rect(153, 48, 165, 58),
				rect(168, 30, 194, 55), -- morro da torre de TV
			},
		},
		{
			Rect = rect(74, 70, 197, 120),
			Every = { 12, 10 },
			Width = 2,
			Skip = 0.12,
			Holes = {
				rect(99, 87, 133, 121), -- praça segura e anel
				rect(126, 71, 138, 79), -- estação
				rect(171, 80, 180, 89),
				rect(183, 78, 193, 92),
				rect(174, 100, 182, 119),
				rect(182, 105, 192, 115),
			},
		},
		{ Rect = rect(35, 119, 62, 177), Every = { 10, 12 }, Width = 2 },
		{
			Rect = rect(118, 120, 198, 177),
			Every = { 12, 13 },
			Width = 2,
			Skip = 0.13,
			Holes = { rect(120, 136, 143, 157), rect(166, 128, 198, 160) },
		},
		-- expansão: cada banda com um traçado próprio
		{
			Rect = rect(8, 8, 226, 31),
			Every = { 11, 12 },
			Width = 2,
			Skip = 0.1,
			Holes = { rect(120, 10, 160, 30) },
		},
		{ Rect = rect(8, 31, 32, 70), Every = { 12, 13 }, Width = 2, Skip = 0.08 },
		{ Rect = rect(8, 119, 35, 202), Every = { 9, 11 }, Width = 2, Skip = 0.1 },
		{ Rect = rect(198, 31, 226, 69), Every = { 10, 12 }, Width = 2, Skip = 0.1 },
		{
			Rect = rect(198, 79, 226, 130),
			Every = { 13, 14 },
			Width = 2,
			Skip = 0.08,
			Holes = { rect(203, 96, 222, 112) },
		},
		{ Rect = rect(118, 178, 226, 202), Every = { 12, 11 }, Width = 2, Skip = 0.12 },
	},
	Sites = {
		-- sul: parque com campo de futebol
		{ Template = "SoccerField", X = 132, Z = 147, Rotation = 90 },
		-- anel do meio: mercados e prédios médios (classe 4) espalhados entre as casas
		{ Template = "Apartment", X = 78, Z = 130 },
		{ Template = "Apartment", X = 96, Z = 130 },
		{ Template = "Apartment", X = 105, Z = 144 },
		{ Template = "Supermarket", X = 141, Z = 144 },
		-- sudoeste: aeroporto na borda (terminal, torres, aviões e hangares em volta do pátio)
		{ Template = "Terminal", X = 92, Z = 142 },
		{ Template = "ControlTower", X = 112, Z = 156, Rotation = 90 }, -- as duas torres olham para o meio do pátio
		{ Template = "ControlTower", X = 74, Z = 156, Rotation = 270 },
		{ Template = "Plane", X = 80, Z = 156, Rotation = 90 },
		{ Template = "Plane", X = 80, Z = 168, Rotation = 90 },
		{ Template = "Plane", X = 98, Z = 164 },
		{ Template = "Plane", X = 92, Z = 154 },
		{ Template = "Hangar", X = 106, Z = 170, Rotation = 90 },
		{ Template = "Hangar", X = 104, Z = 148 },
		{ Template = "Hangar", X = 88, Z = 172, Rotation = 90 },
		-- oeste: usina e galpões
		{ Template = "CoolingTower", X = 38, Z = 84 },
		{ Template = "CoolingTower", X = 48, Z = 84 },
		{ Template = "CoolingTower", X = 58, Z = 84 },
		{ Template = "OilTank", X = 67, Z = 82 },
		{ Template = "FactoryHall", X = 48, Z = 100 },
		{ Template = "Warehouse", X = 62, Z = 101 },
		{ Template = "FactoryHall", X = 39, Z = 108, Rotation = 90 },
		-- sudeste: galpões de carga na via de carga
		{ Template = "Warehouse", X = 174, Z = 138 },
		{ Template = "Warehouse", X = 186, Z = 139, Rotation = 90 },
		{ Template = "Warehouse", X = 177, Z = 152 },
		{ Template = "OilTank", X = 190, Z = 152 },
		-- leste: museu e hospital
		{ Template = "Museum", X = 187, Z = 110 },
		{ Template = "Hospital", X = 178, Z = 104, Rotation = 90 },
		{ Template = "GlassTower", X = 176, Z = 115 },
		{ Template = "OfficeTower", X = 171, Z = 125 },
		-- norte: polo de torres ligado à avenida z 46 e à estação
		{ Template = "Terminal", X = 132, Z = 75 }, -- estação
		{ Template = "TVTower", X = 181, Z = 43 },
		-- morro da antena: prédios nos cantos do miolo plano (174..188 x 37..49), a antena fica no centro
		{ Template = "ApartmentTall", X = 177, Z = 40 },
		{ Template = "GlassTower", X = 185, Z = 40 },
		{ Template = "Office", X = 177, Z = 46 },
		{ Template = "Hotel", X = 184, Z = 46 },
		{ Template = "CornerStore", X = 176, Z = 43 },
		{ Template = "CornerStore", X = 186, Z = 43 },
		{ Template = "Villa", X = 181, Z = 39 },
		{ Template = "CornerStore", X = 180, Z = 47 },
		{ Template = "SpireTower", X = 98, Z = 46 },
		{ Template = "TwinTowers", X = 127, Z = 45 },
		{ Template = "Skyscraper", X = 146, Z = 42 },
		{ Template = "Skyscraper", X = 158, Z = 53 },
		{ Template = "Skyscraper", X = 88, Z = 62 },
		{ Template = "Museum", X = 108, Z = 62 },
		{ Template = "Stadium", X = 62, Z = 57, Rotation = 180 }, -- no meio da quadra, frente para a avenida z 70
		-- nordeste: torres na ponta da avenida
		{ Template = "SpireTower", X = 175, Z = 84 },
		{ Template = "Skyscraper", X = 188, Z = 85 },
		-- expansão: polos novos nas bordas
		{ Template = "Skyscraper", X = 127, Z = 23 }, -- norte
		{ Template = "SpireTower", X = 139, Z = 22 },
		{ Template = "Skyscraper", X = 151, Z = 23 },
		{ Template = "Skyscraper", X = 210, Z = 104 }, -- leste
		{ Template = "GlassTower", X = 217, Z = 99 },
		{ Template = "Warehouse", X = 19, Z = 82 }, -- oeste: pátio de carga
		{ Template = "FactoryHall", X = 20, Z = 104 },
		{ Template = "Crane", X = 20, Z = 89, Rotation = 90 },
		{ Template = "Warehouse", X = 208, Z = 140 }, -- sudeste
		{ Template = "Warehouse", X = 210, Z = 153, Rotation = 90 },
		{ Template = "OilTank", X = 218, Z = 146 },
		{ Template = "Hangar", X = 104, Z = 187 }, -- sul: hangares do aeroporto
	},
}

-- Cópia do traçado de antes da reestruturação (cidade de metrópole, 15/12): sem uso, só para voltar atrás.
plans.GardenVillageOld = {
	Width = 232,
	Depth = 208,
	DefaultDistrict = "Suburb",
	FinalScale = 18,
	SafeZone = rect(102, 90, 130, 118), -- praça de 168 studs (o maior tornado, ~130 de largura, cabe inteiro), centro (116, 104)
	Coast = {
		Inset = 6,
		Radius = 26,
		Amplitude = 4,
		Wavelength = 30,
		Shore = 2,
		Seed = 11,
		Wild = { Min = 3, Max = 9, Wavelength = 18 }, -- gramado com árvores antes do mar
	},
	Zones = {
		{
			Name = "GARDEN VILLAGE",
			Rects = { rect(0, 0, 232, 208) },
			Steps = {
				{ Cap = 3, Rects = { rect(92, 80, 141, 127) } },
				{ Cap = 5, Rects = { rect(74, 71, 164, 136), rect(119, 136, 166, 170) } },
				{ Cap = 7 },
			},
		},
	},
	Districts = {
		{ Kind = "Market", Rect = rect(100, 84, 124, 97) },
		{ Kind = "Commercial", Rect = rect(129, 93, 169, 107) },
		{ Kind = "Apartments", Rect = rect(133, 71, 171, 93) },
		{ Kind = "Apartments", Rect = rect(138, 122, 166, 152) },
		{ Kind = "Commercial", Rect = rect(75, 72, 96, 123) },
		{ Kind = "Airport", Rect = rect(62, 134, 118, 178) },
		{ Kind = "Industrial", Rect = rect(30, 72, 74, 115) },
		{ Kind = "Industrial", Rect = rect(167, 130, 198, 160) },
		{ Kind = "Downtown", Rect = rect(81, 31, 169, 70) },
		{ Kind = "Downtown", Rect = rect(170, 69, 195, 93) },
		{ Kind = "Apartments", Rect = rect(172, 101, 199, 125) },
		{ Kind = "Park", Rect = rect(119, 137, 145, 160) },
		-- expansão (27/11): bandas novas em volta da cidade antiga
		{ Kind = "Downtown", Rect = rect(96, 8, 170, 31) }, -- norte: torres continuam o polo
		{ Kind = "Apartments", Rect = rect(170, 8, 226, 31) },
		{ Kind = "Apartments", Rect = rect(8, 8, 52, 31) },
		{ Kind = "Industrial", Rect = rect(8, 72, 30, 118) }, -- oeste: pátio de carga da usina
		{ Kind = "Commercial", Rect = rect(8, 31, 32, 70) },
		{ Kind = "Apartments", Rect = rect(198, 31, 226, 69) }, -- leste
		{ Kind = "Downtown", Rect = rect(200, 84, 226, 128) }, -- leste: polo de torres na ponta da avenida
		{ Kind = "Industrial", Rect = rect(198, 130, 226, 172) }, -- sudeste: galpões continuam
		{ Kind = "Airport", Rect = rect(62, 178, 118, 202) }, -- sul: estacionamento e hangares do aeroporto
		{ Kind = "Commercial", Rect = rect(118, 178, 170, 202) },
		-- quadra só do estádio: bairro sem regras em DistrictConfig = nada gerado (só postes da calçada)
		{ Kind = "Stadium", Rect = rect(46, 40, 79, 70) },
	},
	Areas = {
		{ Kind = "Runway", Rect = rect(64, 138, 70, 196) }, -- pista comprida, separada do pátio
		{ Kind = "Asphalt", Rect = rect(73, 138, 116, 176) }, -- pátio dos aviões
		{ Kind = "Asphalt", Rect = rect(73, 182, 98, 198), District = "Parking" }, -- estacionamento do terminal
		{ Kind = "Asphalt", Rect = rect(100, 182, 116, 198) }, -- hangares
		{ Kind = "Asphalt", Rect = rect(11, 75, 72, 113) }, -- usina + pátio de carga
		{ Kind = "Asphalt", Rect = rect(168, 132, 220, 170) }, -- pátio dos galpões de carga
		{ Kind = "Hill", Rect = rect(170, 33, 192, 53), Levels = 3 },
		{ Kind = "Plaza", Rect = rect(90, 38, 106, 54) },
		-- quadra do estádio: estacionamento atrás (norte; vagas, carros, guarita e cancela na Logic/StadiumGrounds)
		-- e praça embaixo e na frente do estádio (cobre o estádio inteiro em toda dificuldade)
		{ Kind = "Asphalt", Rect = rect(48, 42, 77, 50), District = "StadiumParking" },
		{ Kind = "Plaza", Rect = rect(52, 50, 72, 68) },
	},
	Rivers = {},
	Roads = {
		-- avenidas antigas, agora até a borda nova
		road(3, { 8, 70 }, { 170, 70 }, { 197, 79 }, { 224, 79 }),
		road(3, { 8, 119 }, { 77, 119 }, { 95, 114 }, { 103, 114 }),
		road(3, { 129, 114 }, { 139, 114 }, { 163, 120 }, { 224, 120 }),
		road(3, { 79, 8 }, { 79, 119 }, { 62, 134 }, { 62, 200 }),
		road(3, { 117, 8 }, { 117, 91 }),
		road(3, { 117, 117 }, { 117, 200 }),
		road(3, { 129, 102 }, { 151, 102 }, { 173, 94 }, { 224, 94 }),
		road(2, { 79, 104 }, { 103, 104 }),
		-- anel em volta da praça segura (cantos cortados)
		road(
			3,
			{ 103, 94 },
			{ 106, 91 },
			{ 126, 91 },
			{ 129, 94 },
			{ 129, 114 },
			{ 126, 117 },
			{ 106, 117 },
			{ 103, 114 },
			{ 103, 94 }
		),
		road(3, { 62, 134 }, { 120, 134 }, { 150, 131 }, { 162, 120 }, { 162, 70 }),
		road(2, { 117, 161 }, { 190, 161 }, { 198, 145 }, { 198, 120 }), -- via de carga
		road(2, { 190, 161 }, { 224, 161 }),
		road(2, { 8, 96 }, { 30, 96 }), -- via de carga da usina
		road(3, { 8, 31 }, { 224, 31 }), -- avenida norte nova
		road(3, { 118, 178 }, { 224, 178 }), -- avenida sul nova
		road(2, { 32, 31 }, { 32, 70 }),
		road(2, { 198, 31 }, { 198, 79 }),
		road(2, { 98, 178 }, { 98, 200 }), -- entrada do aeroporto
		-- ruas da quadra do estádio (com as avenidas x 79 e z 70): esticam junto com a cidade em toda dificuldade
		road(2, { 46, 31 }, { 46, 70 }),
		road(2, { 46, 40 }, { 79, 40 }),
	},
	Streets = {
		{
			Rect = rect(33, 33, 196, 70),
			Every = { 13, 11 },
			Width = 2,
			Skip = 0.06,
			Holes = {
				-- só o lugar de cada marco: as ruas em volta continuam (sem terreno vazio no polo de torres)
				rect(41, 35, 80, 71), -- quadra do estádio + 5 unidades em volta (sem rua fininha perto das ruas novas)
				rect(82, 57, 93, 68),
				rect(103, 57, 114, 68),
				rect(88, 36, 108, 56), -- praça da torre
				rect(122, 41, 132, 49),
				rect(141, 36, 152, 48),
				rect(153, 48, 165, 58),
				rect(168, 30, 194, 55), -- morro da torre de TV
			},
		},
		{
			Rect = rect(74, 70, 197, 120),
			Every = { 12, 10 },
			Width = 2,
			Skip = 0.12,
			Holes = {
				rect(99, 87, 133, 121), -- praça segura e anel
				rect(126, 71, 138, 79), -- estação
				rect(171, 80, 180, 89),
				rect(183, 78, 193, 92),
				rect(174, 100, 182, 119),
				rect(182, 105, 192, 115),
			},
		},
		{ Rect = rect(35, 119, 62, 177), Every = { 10, 12 }, Width = 2 },
		{
			Rect = rect(118, 120, 198, 177),
			Every = { 12, 13 },
			Width = 2,
			Skip = 0.13,
			Holes = { rect(120, 136, 143, 157), rect(166, 128, 198, 160) },
		},
		-- expansão: cada banda com um traçado próprio
		{ Rect = rect(8, 8, 226, 31), Every = { 11, 12 }, Width = 2, Skip = 0.1, Holes = { rect(120, 10, 160, 30) } },
		{ Rect = rect(8, 31, 32, 70), Every = { 12, 13 }, Width = 2, Skip = 0.08 },
		{ Rect = rect(8, 119, 35, 202), Every = { 9, 11 }, Width = 2, Skip = 0.1 },
		{ Rect = rect(198, 31, 226, 69), Every = { 10, 12 }, Width = 2, Skip = 0.1 },
		{
			Rect = rect(198, 79, 226, 130),
			Every = { 13, 14 },
			Width = 2,
			Skip = 0.08,
			Holes = { rect(203, 96, 222, 112) },
		},
		{ Rect = rect(118, 178, 226, 202), Every = { 12, 11 }, Width = 2, Skip = 0.12 },
	},
	Sites = {
		-- sul: parque com campo de futebol
		{ Template = "SoccerField", X = 132, Z = 147, Rotation = 90 },
		-- anel do meio: mercados e prédios médios (classe 4) espalhados entre as casas
		{ Template = "Apartment", X = 78, Z = 130 },
		{ Template = "Apartment", X = 96, Z = 130 },
		{ Template = "Apartment", X = 105, Z = 144 },
		{ Template = "Supermarket", X = 141, Z = 144 },
		-- sudoeste: aeroporto na borda (terminal, torres, aviões e hangares em volta do pátio)
		{ Template = "Terminal", X = 92, Z = 142 },
		{ Template = "ControlTower", X = 112, Z = 156, Rotation = 90 }, -- as duas torres olham para o meio do pátio
		{ Template = "ControlTower", X = 74, Z = 156, Rotation = 270 },
		{ Template = "Plane", X = 80, Z = 156, Rotation = 90 },
		{ Template = "Plane", X = 80, Z = 168, Rotation = 90 },
		{ Template = "Plane", X = 98, Z = 164 },
		{ Template = "Plane", X = 92, Z = 154 },
		{ Template = "Hangar", X = 106, Z = 170, Rotation = 90 },
		{ Template = "Hangar", X = 104, Z = 148 },
		{ Template = "Hangar", X = 88, Z = 172, Rotation = 90 },
		-- oeste: usina e galpões
		{ Template = "CoolingTower", X = 38, Z = 84 },
		{ Template = "CoolingTower", X = 48, Z = 84 },
		{ Template = "CoolingTower", X = 58, Z = 84 },
		{ Template = "OilTank", X = 67, Z = 82 },
		{ Template = "FactoryHall", X = 48, Z = 100 },
		{ Template = "Warehouse", X = 62, Z = 101 },
		{ Template = "FactoryHall", X = 39, Z = 108, Rotation = 90 },
		-- sudeste: galpões de carga na via de carga
		{ Template = "Warehouse", X = 174, Z = 138 },
		{ Template = "Warehouse", X = 186, Z = 139, Rotation = 90 },
		{ Template = "Warehouse", X = 177, Z = 152 },
		{ Template = "OilTank", X = 190, Z = 152 },
		-- leste: museu e hospital
		{ Template = "Museum", X = 187, Z = 110 },
		{ Template = "Hospital", X = 178, Z = 104, Rotation = 90 },
		{ Template = "GlassTower", X = 176, Z = 115 },
		{ Template = "OfficeTower", X = 171, Z = 125 },
		-- norte: polo de torres ligado à avenida z 46 e à estação
		{ Template = "Terminal", X = 132, Z = 75 }, -- estação
		{ Template = "TVTower", X = 181, Z = 43 },
		-- morro da antena: prédios nos cantos do miolo plano (174..188 x 37..49), a antena fica no centro
		{ Template = "ApartmentTall", X = 177, Z = 40 },
		{ Template = "GlassTower", X = 185, Z = 40 },
		{ Template = "Office", X = 177, Z = 46 },
		{ Template = "Hotel", X = 184, Z = 46 },
		{ Template = "CornerStore", X = 176, Z = 43 },
		{ Template = "CornerStore", X = 186, Z = 43 },
		{ Template = "Villa", X = 181, Z = 39 },
		{ Template = "CornerStore", X = 180, Z = 47 },
		{ Template = "SpireTower", X = 98, Z = 46 },
		{ Template = "TwinTowers", X = 127, Z = 45 },
		{ Template = "Skyscraper", X = 146, Z = 42 },
		{ Template = "Skyscraper", X = 158, Z = 53 },
		{ Template = "Skyscraper", X = 88, Z = 62 },
		{ Template = "Museum", X = 108, Z = 62 },
		{ Template = "Stadium", X = 62, Z = 57, Rotation = 180 }, -- no meio da quadra, frente para a avenida z 70
		-- nordeste: torres na ponta da avenida
		{ Template = "SpireTower", X = 175, Z = 84 },
		{ Template = "Skyscraper", X = 188, Z = 85 },
		-- expansão: polos novos nas bordas
		{ Template = "Skyscraper", X = 127, Z = 23 }, -- norte
		{ Template = "SpireTower", X = 139, Z = 22 },
		{ Template = "Skyscraper", X = 151, Z = 23 },
		{ Template = "Skyscraper", X = 210, Z = 104 }, -- leste
		{ Template = "GlassTower", X = 217, Z = 99 },
		{ Template = "Warehouse", X = 19, Z = 82 }, -- oeste: pátio de carga
		{ Template = "FactoryHall", X = 20, Z = 104 },
		{ Template = "Crane", X = 20, Z = 89, Rotation = 90 },
		{ Template = "Warehouse", X = 208, Z = 140 }, -- sudeste
		{ Template = "Warehouse", X = 210, Z = 153, Rotation = 90 },
		{ Template = "OilTank", X = 218, Z = 146 },
		{ Template = "Hangar", X = 104, Z = 187 }, -- sul: hangares do aeroporto
	},
}

-- Mapa 2: Palm Beach (referência 2). Praia larga em volta. Começa na orla (calçadão, sorvete, casas de praia),
-- passa pelos bairros da lagoa, pelos dois lados do rio, pela marina e termina no centro com o porto
-- (guindastes, navio, farol), roda-gigante e estádio.
plans.Harbor = {
	Width = 208,
	Depth = 196,
	DefaultDistrict = "Suburb",
	FinalScale = 18,
	Coast = {
		Inset = 9,
		Radius = 30,
		Amplitude = 4,
		Wavelength = 32,
		Shore = 4,
		Seed = 23,
		Wild = { Min = 3, Max = 9, Wavelength = 20 }, -- ilha de areia com coqueiros, mar aberto em volta
	},
	Zones = {
		{
			Name = "BEACHFRONT",
			Rects = { rect(93, 168, 112, 196) },
			Steps = {
				{ Cap = 1, Rects = { rect(93, 168, 97, 196) } },
				{ Cap = 2, Rects = { rect(97, 168, 101, 196) } },
				{ Cap = 3 },
			},
		},
		{
			Name = "PALM SUBURBS",
			Rects = { rect(64, 144, 142, 196) },
			Steps = { { Cap = 3, Rects = { rect(64, 156, 142, 196) } }, { Cap = 4 } },
		},
		{
			Name = "RIVERSIDE",
			Rects = { rect(0, 144, 64, 196), rect(142, 144, 208, 196) },
			Steps = { { Cap = 4, Rects = { rect(0, 170, 64, 196), rect(142, 170, 208, 196) } }, { Cap = 5 } },
		},
		{
			Name = "MARINA",
			Rects = { rect(0, 90, 208, 144) },
			Steps = { { Cap = 5, Rects = { rect(0, 117, 208, 144) } }, { Cap = 6 } },
		},
		-- o porto, a roda-gigante, o estádio e as torres ficam para o fim
		{
			Name = "DOWNTOWN",
			Rects = { rect(0, 0, 208, 90) },
			Steps = { { Cap = 6, Rects = { rect(0, 45, 208, 90) } }, { Cap = 7 } },
		},
	},
	Districts = {
		-- zona 1
		{ Kind = "Garden", Rect = rect(93, 168, 97, 196) },
		{ Kind = "Market", Rect = rect(97, 168, 101, 196) },
		{ Kind = "Resort", Rect = rect(101, 168, 112, 196) },
		-- zona 2
		{ Kind = "Commercial", Rect = rect(64, 144, 142, 152) },
		{ Kind = "Park", Rect = rect(118, 154, 142, 190) },
		-- zona 3
		{ Kind = "Commercial", Rect = rect(0, 144, 64, 168) },
		{ Kind = "Apartments", Rect = rect(0, 168, 64, 196) },
		{ Kind = "Commercial", Rect = rect(142, 144, 208, 170) },
		{ Kind = "Apartments", Rect = rect(142, 170, 208, 196) },
		-- zona 4
		{ Kind = "Apartments", Rect = rect(0, 90, 208, 144) },
		{ Kind = "Commercial", Rect = rect(76, 90, 132, 112) },
		{ Kind = "Resort", Rect = rect(150, 120, 208, 144) },
		-- zona 5
		{ Kind = "Downtown", Rect = rect(36, 0, 130, 90) },
		{ Kind = "Park", Rect = rect(0, 0, 36, 44) },
		{ Kind = "Commercial", Rect = rect(0, 44, 36, 90) },
		{ Kind = "Harbor", Rect = rect(130, 0, 208, 50) },
		{ Kind = "Apartments", Rect = rect(130, 50, 208, 90) },
	},
	Areas = {
		{ Kind = "Plaza", Rect = rect(94, 172, 96, 180) }, -- calçadão
		{ Kind = "Sand", Rect = rect(120, 156, 140, 188) }, -- lagoa com areia em volta
		{ Kind = "Water", Rect = rect(123, 159, 137, 180) },
		{ Kind = "Water", Rect = rect(140, 6, 200, 28) }, -- baía do porto
		{ Kind = "Asphalt", Rect = rect(132, 28, 208, 46) }, -- cais
		{ Kind = "Plaza", Rect = rect(14, 16, 36, 42) }, -- parque de diversões
		{ Kind = "Plaza", Rect = rect(70, 30, 86, 46) }, -- praça das torres
		{ Kind = "Asphalt", Rect = rect(100, 98, 112, 106), District = "Parking" },
	},
	Rivers = {
		road(7, { -1, 118 }, { 30, 122 }, { 60, 114 }, { 100, 120 }, { 140, 112 }, { 180, 118 }, { 209, 114 }),
	},
	Roads = {
		-- avenidas nas bordas das zonas
		road(3, { 0, 90 }, { 208, 90 }),
		road(3, { 0, 144 }, { 208, 144 }),
		road(3, { 64, 144 }, { 64, 196 }),
		road(3, { 142, 144 }, { 142, 196 }),
		-- zona 1
		road(2, { 93, 168 }, { 112, 168 }),
		road(2, { 93, 168 }, { 93, 196 }),
		road(2, { 112, 168 }, { 112, 196 }),
		road(2, { 97, 181 }, { 112, 181 }),
		-- zona 5: avenida da orla do porto
		road(3, { 130, 0 }, { 130, 90 }),
		road(3, { 130, 48 }, { 208, 48 }),
	},
	Streets = {
		{
			Rect = rect(64, 152, 142, 196),
			Every = { 12, 11 },
			Width = 2,
			Offset = { 2, 0 },
			Skip = 0.1,
			Holes = { rect(91, 166, 114, 196), rect(117, 153, 143, 191) },
		},
		{ Rect = rect(64, 144, 142, 152), Every = { 14, 99 }, Width = 2 },
		{ Rect = rect(0, 144, 64, 196), Every = { 14, 12 }, Width = 2, Skip = 0.12 },
		{ Rect = rect(142, 144, 208, 196), Every = { 14, 12 }, Width = 2, Skip = 0.12 },
		{
			Rect = rect(0, 90, 208, 144),
			Every = { 18, 14 },
			Width = 3,
			Offset = { 4, 0 },
			Skip = 0.15,
			Holes = { rect(166, 96, 188, 112) },
		},
		{
			Rect = rect(0, 0, 130, 90),
			Every = { 22, 18 },
			Width = 3,
			Offset = { 4, 0 },
			Skip = 0.15,
			Holes = { rect(12, 14, 38, 44), rect(68, 28, 88, 48), rect(48, 14, 68, 32), rect(96, 14, 112, 30) },
		},
		{ Rect = rect(130, 48, 208, 90), Every = { 20, 14 }, Width = 3, Skip = 0.1 },
	},
	Sites = {
		{ Template = "Fountain", X = 107, Z = 176 },
		{ Template = "Crane", X = 146, Z = 33, AnyGround = true },
		{ Template = "Crane", X = 160, Z = 33, AnyGround = true },
		{ Template = "Crane", X = 174, Z = 33, AnyGround = true },
		{ Template = "CargoShip", X = 166, Z = 16, Rotation = 90 },
		{ Template = "Lighthouse", X = 196, Z = 40 },
		{ Template = "FerrisWheel", X = 25, Z = 24 },
		{ Template = "Fountain", X = 25, Z = 35 },
		{ Template = "Stadium", X = 58, Z = 23 },
		{ Template = "SpireTower", X = 78, Z = 38 },
		{ Template = "TwinTowers", X = 104, Z = 22 },
		{ Template = "Hotel", X = 176, Z = 104 },
	},
}

-- Mapa 3: Frost City (referência 3). Mar de gelo em volta. Começa num vilarejo de neve na costa leste, passa
-- pelo lago congelado, pela beira-rio, pelo porto gelado e termina no centro (usina, morro da TV, aeroporto
-- e estádio).
plans.Metropolis = {
	Width = 204,
	Depth = 196,
	DefaultDistrict = "Suburb",
	FinalScale = 18,
	Coast = {
		Inset = 6,
		Radius = 28,
		Amplitude = 4,
		Wavelength = 30,
		Shore = 3,
		Seed = 37,
		Wild = { Min = 3, Max = 9, Wavelength = 20 }, -- neve com pinheiros, num mar congelado
	},
	Zones = {
		{
			Name = "SNOWY HAMLET",
			Rects = { rect(176, 84, 204, 106) },
			Steps = {
				{ Cap = 1, Rects = { rect(176, 84, 204, 91) } },
				{ Cap = 2, Rects = { rect(176, 91, 204, 98) } },
				{ Cap = 3 },
			},
		},
		{
			Name = "FROZEN LAKE",
			Rects = { rect(150, 62, 204, 132) },
			Steps = { { Cap = 3, Rects = { rect(170, 62, 204, 132) } }, { Cap = 4 } },
		},
		{
			Name = "RIVERSIDE",
			Rects = { rect(150, 0, 204, 62), rect(150, 132, 204, 196) },
			Steps = { { Cap = 4, Rects = { rect(150, 40, 204, 62), rect(150, 132, 204, 154) } }, { Cap = 5 } },
		},
		-- os guindastes e o navio do porto ficam para o fim
		{
			Name = "ICE PORT",
			Rects = { rect(96, 0, 150, 196) },
			Steps = { { Cap = 5, Rects = { rect(96, 100, 150, 196) } }, { Cap = 6 } },
		},
		{
			Name = "DOWNTOWN",
			Rects = { rect(0, 0, 96, 196) },
			Steps = { { Cap = 6, Rects = { rect(0, 104, 96, 196) } }, { Cap = 7 } },
		},
	},
	Districts = {
		-- zona 1
		{ Kind = "Garden", Rect = rect(176, 84, 204, 91) },
		{ Kind = "Market", Rect = rect(176, 91, 204, 98) },
		-- zona 2
		{ Kind = "Park", Rect = rect(152, 64, 176, 92) },
		{ Kind = "Lodge", Rect = rect(176, 112, 204, 132) },
		{ Kind = "Commercial", Rect = rect(150, 62, 204, 68) },
		-- zona 3
		{ Kind = "Commercial", Rect = rect(150, 0, 204, 62) },
		{ Kind = "Apartments", Rect = rect(150, 132, 204, 196) },
		-- zona 4
		{ Kind = "Harbor", Rect = rect(96, 0, 150, 42) },
		{ Kind = "Apartments", Rect = rect(96, 42, 150, 120) },
		{ Kind = "Commercial", Rect = rect(96, 120, 150, 196) },
		-- zona 5
		{ Kind = "Downtown", Rect = rect(30, 0, 96, 104) },
		{ Kind = "Apartments", Rect = rect(0, 0, 30, 104) },
		{ Kind = "Airport", Rect = rect(0, 104, 54, 150) },
		{ Kind = "Industrial", Rect = rect(0, 150, 54, 196) },
		{ Kind = "Downtown", Rect = rect(54, 104, 96, 196) },
	},
	Areas = {
		{ Kind = "Plaza", Rect = rect(184, 85, 190, 90) }, -- pracinha do vilarejo
		{ Kind = "Water", Rect = rect(158, 70, 172, 86) }, -- lago congelado
		{ Kind = "Water", Rect = rect(104, 8, 146, 24) }, -- baía do porto
		{ Kind = "Asphalt", Rect = rect(96, 24, 150, 40) }, -- cais
		{ Kind = "Hill", Rect = rect(10, 12, 32, 32), Levels = 3 }, -- morro da torre de TV
		{ Kind = "Runway", Rect = rect(10, 108, 16, 146) },
		{ Kind = "Asphalt", Rect = rect(16, 108, 52, 146) }, -- pátio do aeroporto
		{ Kind = "Asphalt", Rect = rect(8, 154, 52, 188) }, -- usina
		{ Kind = "Plaza", Rect = rect(56, 40, 72, 56) }, -- praça do centro
		{ Kind = "Asphalt", Rect = rect(112, 60, 124, 68), District = "Parking" },
	},
	Rivers = {
		road(
			7,
			{ 205, 40 },
			{ 180, 46 },
			{ 160, 40 },
			{ 130, 52 },
			{ 110, 48 },
			{ 90, 60 },
			{ 70, 64 },
			{ 40, 58 },
			{ -1, 66 }
		),
	},
	Roads = {
		-- avenidas nas bordas das zonas
		road(3, { 150, 0 }, { 150, 196 }),
		road(3, { 96, 0 }, { 96, 196 }),
		road(3, { 150, 62 }, { 204, 62 }),
		road(3, { 150, 132 }, { 204, 132 }),
		-- zona 1
		road(2, { 176, 84 }, { 204, 84 }),
		road(2, { 176, 106 }, { 204, 106 }),
		road(2, { 176, 84 }, { 176, 106 }),
		road(2, { 184, 91 }, { 204, 91 }),
		-- zona 5
		road(3, { 0, 104 }, { 96, 104 }),
		road(3, { 54, 104 }, { 54, 196 }),
		road(3, { 0, 150 }, { 54, 150 }),
	},
	Streets = {
		{
			Rect = rect(150, 62, 204, 132),
			Every = { 12, 11 },
			Width = 2,
			Skip = 0.1,
			Holes = { rect(151, 63, 177, 93), rect(174, 82, 204, 108) },
		},
		{ Rect = rect(150, 0, 204, 62), Every = { 14, 12 }, Width = 2, Skip = 0.12 },
		{ Rect = rect(150, 132, 204, 196), Every = { 14, 12 }, Width = 2, Skip = 0.12 },
		{ Rect = rect(96, 40, 150, 196), Every = { 18, 14 }, Width = 3, Skip = 0.15 },
		{
			Rect = rect(0, 0, 96, 104),
			Every = { 20, 16 },
			Width = 3,
			Offset = { 2, 0 },
			Skip = 0.15,
			Holes = { rect(8, 10, 34, 34), rect(54, 38, 74, 58), rect(36, 72, 62, 92), rect(70, 14, 86, 30) },
		},
		{ Rect = rect(54, 104, 96, 196), Every = { 21, 16 }, Width = 3, Skip = 0.1 },
	},
	Sites = {
		{ Template = "Fountain", X = 184, Z = 101.5 },
		{ Template = "Crane", X = 108, Z = 29, Rotation = 180, AnyGround = true },
		{ Template = "Crane", X = 122, Z = 29, Rotation = 180, AnyGround = true },
		{ Template = "Crane", X = 136, Z = 29, Rotation = 180, AnyGround = true },
		{ Template = "CargoShip", X = 125, Z = 15, Rotation = 90 },
		{ Template = "TVTower", X = 21, Z = 22 },
		{ Template = "SpireTower", X = 64, Z = 48 },
		{ Template = "TwinTowers", X = 78, Z = 22 },
		{ Template = "Stadium", X = 49, Z = 82 },
		{ Template = "Terminal", X = 36, Z = 112 },
		{ Template = "ControlTower", X = 46, Z = 140 },
		{ Template = "Plane", X = 26, Z = 126, Rotation = 90 },
		{ Template = "Plane", X = 40, Z = 130 },
		{ Template = "CoolingTower", X = 16, Z = 162 },
		{ Template = "CoolingTower", X = 26, Z = 162 },
		{ Template = "CoolingTower", X = 36, Z = 162 },
		{ Template = "FactoryHall", X = 26, Z = 178 },
	},
}

return table.freeze(plans)
