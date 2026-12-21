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

local function avenue(width: number, ...: Point)
	return { Width = width, Points = { ... }, Smooth = true }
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
	Width = 304,
	Depth = 264,
	DefaultDistrict = "Suburb",
	FinalScale = 18,
	-- praça segura de raio 150 studs no Run (MapScale 1.414): células 278..378 x 244..345, mundo centro (-306, -235.5),
	-- raios 150 (X) x 151.5 (Z) (o centro cai no meio de uma célula em Z). Frações de propósito: casam com as células.
	-- Só o círculo vira praça (CityGen.generate); os cantos do retângulo continuam cidade.
	SafeZone = rect(98.3, 86.28, 133.66, 122),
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
			Name = "CITY",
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
		-- etapa 02 (17/12): quatro regiões novas na ponta leste e sul (a ilha cresce só para +X e +Z: todas as
		-- coordenadas antigas ficam iguais). Níveis/rebirths recomendados em Config/RegionConfig.
		{ Kind = "Financial", Rect = rect(226, 8, 298, 100) }, -- nordeste: Financial District
		{ Kind = "Refinery", Rect = rect(8, 202, 118, 258) }, -- sudoeste: Industrial Complex
		{ Kind = "Port", Rect = rect(118, 202, 226, 258) }, -- sul: Mega Port
		{ Kind = "UpperCity", Rect = rect(226, 100, 298, 258) }, -- leste/sudeste: Upper City
	},
	Areas = {
		{ Kind = "Runway", Rect = rect(64, 138, 70, 196) }, -- pista comprida, separada do pátio
		{ Kind = "Asphalt", Rect = rect(73, 138, 116, 176) }, -- pátio dos aviões
		{ Kind = "Asphalt", Rect = rect(73, 182, 98, 198), District = "Parking" }, -- estacionamento do terminal
		{ Kind = "Asphalt", Rect = rect(100, 182, 116, 198) }, -- hangares
		{ Kind = "Asphalt", Rect = rect(11, 75, 72, 113), Yard = rect(6, 73, 74, 116) }, -- usina + pátio de carga
		{ Kind = "Asphalt", Rect = rect(168, 132, 220, 170), Yard = rect(167, 130, 226, 172) }, -- pátio dos galpões de carga
		{ Kind = "Hill", Rect = rect(170, 33, 192, 53), Levels = 3 },
		{ Kind = "Plaza", Rect = rect(90, 38, 106, 54) },
		-- quadra do estádio: estacionamento atrás (norte; vagas, carros, guarita e cancela na Logic/StadiumGrounds)
		-- e praça embaixo e na frente do estádio (cobre o estádio inteiro em toda dificuldade)
		{ Kind = "Asphalt", Rect = rect(48, 42, 77, 50), District = "StadiumParking" },
		{ Kind = "Plaza", Rect = rect(52, 50, 72, 68) },
		-- etapa 02: Financial District (estacionamentos e praça da avenida) e Industrial Complex (pátio da usina)
		{ Kind = "Asphalt", Rect = rect(230, 12, 258, 28), District = "Parking" },
		{ Kind = "Asphalt", Rect = rect(268, 82, 294, 98), District = "Parking" },
		{ Kind = "Plaza", Rect = rect(234, 56, 258, 76) },
		{ Kind = "Asphalt", Rect = rect(10, 206, 116, 256) },
		-- Mega Port: cais com contêineres e baía com os navios (o contato com os alvos é em terra)
		{ Kind = "Asphalt", Rect = rect(120, 206, 226, 236) },
		{ Kind = "Water", Rect = rect(128, 236, 222, 252), Harbor = true },
		-- boca do porto (20/12): a faixa de grama/areia ao sul da bacia vira água até o mar (só pinta terra;
		-- o mar continua Sea). Mesma largura da bacia = mesma largura da boca da GardenBay.
		{ Kind = "Water", Rect = rect(128, 252, 222, 264) },
		-- Upper City: morro da Grand Spire (marco da etapa 03; por ora uma SpireTower), longe do centro do mapa
		{ Kind = "Hill", Rect = rect(246, 166, 278, 198), Levels = 3 },
	},
	Rivers = {},
	-- LayoutVersion 18: rede sem beco (CityGen.tidyStreets) e anel de avenida em volta da praça segura
	Tidy = { Reach = 16, Trim = 6, Gap = 5, Ring = 3 },
	Roads = {
		-- avenidas antigas, agora até a borda nova
		road(3, { 8, 70 }, { 156, 70 }),
		avenue(3, { 156, 70 }, { 170, 70 }, { 197, 79 }, { 224, 79 }),
		road(3, { 8, 119 }, { 66, 119 }),
		-- Praça de raio 150: o acabamento contínuo (avenue) para na borda do círculo; o trecho de dentro
		-- continua como road() só para a grade sair igual (a praça cobre esse trecho; o sorteio não muda).
		avenue(3, { 66, 119 }, { 77, 119 }, { 95, 114 }, { 100.2, 114 }),
		road(3, { 100, 114 }, { 103, 114 }),
		avenue(3, { 131.8, 114 }, { 139, 114 }, { 163, 120 }, { 224, 120 }),
		road(3, { 129, 114 }, { 132, 114 }),
		road(3, { 79, 8 }, { 79, 111 }),
		avenue(3, { 79, 111 }, { 79, 119 }, { 62, 134 }, { 62, 200 }),
		road(3, { 117, 8 }, { 117, 91 }),
		road(3, { 117, 117 }, { 117, 200 }),
		avenue(3, { 133.7, 102 }, { 151, 102 }, { 173, 94 }, { 224, 94 }),
		road(3, { 129, 102 }, { 134, 102 }),
		avenue(2, { 79, 104 }, { 98.25, 104 }),
		road(2, { 98, 104 }, { 103, 104 }),
		-- (o anel em volta da praça saiu na LayoutVersion 17: ficava dentro do círculo de raio 150;
		-- as avenidas acima terminam na borda da praça; v18: o anel volta, gerado fora do círculo por Tidy.Ring)
		avenue(3, { 62, 134 }, { 120, 134 }, { 150, 131 }, { 162, 120 }, { 162, 70 }),
		road(2, { 117, 161 }, { 190, 161 }, { 198, 145 }, { 198, 120 }), -- acesso até a borda do Freight, interior restaurado depois do sorteio
		road(2, { 190, 161 }, { 224, 161 }),
		road(2, { 8, 96 }, { 30, 96 }), -- reserva espaço no sorteio, vira pátio após colocar os modelos
		road(3, { 8, 31 }, { 224, 31 }), -- avenida norte nova
		road(3, { 118, 178 }, { 224, 178 }), -- avenida sul nova
		road(2, { 32, 31 }, { 32, 70 }),
		road(2, { 198, 31 }, { 198, 79 }),
		road(2, { 98, 178 }, { 98, 200 }), -- entrada do aeroporto
		-- ruas da quadra do estádio (com as avenidas x 79 e z 70): esticam junto com a cidade em toda dificuldade
		road(2, { 46, 31 }, { 46, 70 }),
		road(2, { 46, 40 }, { 79, 40 }),
		-- etapa 02: avenidas que atravessam as quatro regiões (todas ligam em vias antigas, sem beco sem saída)
		road(3, { 224, 31 }, { 298, 31 }), -- avenida do Financial District
		road(3, { 224, 79 }, { 298, 79 }),
		road(3, { 262, 31 }, { 262, 100 }),
		road(3, { 224, 120 }, { 298, 120 }), -- avenida da Upper City
		road(3, { 238, 100 }, { 238, 254 }), -- avenida de acesso à Upper City
		road(3, { 8, 204 }, { 298, 204 }), -- avenida sul: Industrial Complex, Mega Port e Upper City
		road(3, { 62, 200 }, { 62, 258 }),
		road(3, { 118, 178 }, { 118, 258 }), -- divisa do Industrial Complex com o Mega Port
		road(2, { 98, 200 }, { 98, 204 }),
		road(2, { 8, 230 }, { 118, 230 }), -- via de tubulações da usina
		road(2, { 150, 204 }, { 150, 236 }), -- vias do cais
		road(2, { 178, 204 }, { 178, 236 }),
		road(2, { 118, 220 }, { 238, 220 }), -- v18: liga nas duas avenidas (2º acesso ao porto pela x 238)
		-- LayoutVersion 18 (rede sem beco): bordas de grade que não tinham rua e acessos novos
		road(3, { 227, 100 }, { 262, 100 }), -- divisa Financial / Upper City (fecha as pontas das x 238 e x 262; o Mega Stadium norte não deixa seguir)
		road(2, { 98, 178 }, { 118, 178 }), -- 2º acesso do aeroporto (a entrada x 98 morria em z 178)
		road(2, { 238, 164.6 }, { 298, 164.6 }), -- Upper City: entre as megaconstruções do meio e o morro da Grand Spire
		road(2, { 227, 79 }, { 227, 204 }), -- borda oeste do Financial/Upper City (as grades supunham uma avenida aqui)
		road(2, { 238, 222 }, { 298, 222 }), -- Upper City: entre as duas fileiras de megaconstruções do sul
		road(2, { 269, 204 }, { 269, 222 }),
	},
	-- Coordenadas da malha depois da distribuição de alvos.
	-- Platôs em gramados medidos, na ordem Aeroporto oeste, leste de Garden e Upper City.
	-- LayoutVersion 17 (praça maior mudou o sorteio): remedidos no gramado livre mais perto do lugar antigo.
	-- LayoutVersion 18 (rede sem beco): remedidos de novo com `lune run medirplano` (Medium 1 e 3 caíram para raio 10; Normal 2 e Hard 2 mudaram de quadra).
	PocketTerrain = {
		[860] = {
			{ X = 150, Z = 531, Radius = 9, Step = 0.65, Top = 3 },
			{ X = 621, Z = 300, Radius = 9, Step = 0.55, Top = 4, Round = true },
			{ X = 761, Z = 694, Radius = 10, Step = 0.65, Top = 4 },
		},
		[942] = {
			{ X = 166, Z = 587, Radius = 10, Step = 0.65, Top = 4 },
			{ X = 573, Z = 397, Radius = 10, Step = 0.55, Top = 4, Round = true },
			{ X = 777, Z = 773, Radius = 10, Step = 0.65, Top = 4 },
		},
		[1034] = {
			{ X = 137, Z = 668, Radius = 11, Step = 0.65, Top = 3 },
			{ X = 600, Z = 431, Radius = 11, Step = 0.55, Top = 4, Round = true },
			{ X = 885, Z = 807, Radius = 10, Step = 0.65, Top = 4 },
		},
	},
	ServiceAprons = {
		[860] = {
			{ X = 759, Z = 122, Kind = "Walk", Cells = 104 }, -- Financial: passagem a pé ao lado das duas fachadas
			{ X = 793, Z = 473, Kind = "Asphalt", Cells = 638 }, -- Upper City: circulação interna da quadra
		}, -- v18: os dois ramais sumiram/entraram na rede (CityGen.tidyStreets); ficam inertes (convertem 0 células)
	},
	Links = {
		-- v18: saíram as ligações cujo vão não existe mais (a rede sem beco já liga essas ruas; `lune run medirplano`
		-- confere que cada malha tem um pedaço de rua só)
		[860] = { -- Normal, malha 860 x 746
			{ Axis = "Z", First = 404, Last = 407, Edge = 97, Width = 4 }, -- coletora oeste do aeroporto
		},
		[942] = {}, -- Medium, malha 942 x 818
		[1034] = { -- Hard, malha 1034 x 898
			{ Axis = "Z", First = 107, Last = 110, Edge = 526, Width = 4 },
		},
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
				rect(97, 85, 135, 123), -- praça segura (raio 150): sem rua de grade raspando a borda do círculo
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
		-- etapa 02
		{
			Rect = rect(226, 8, 298, 100),
			Every = { 12, 11 },
			Width = 2,
			Skip = 0.08,
			Holes = {
				rect(230, 12, 258, 28),
				rect(268, 82, 294, 98),
				rect(232, 54, 260, 78),
				rect(233, 30, 261, 58), -- centro de convenções
				rect(267, 47, 295, 73),
				rect(236, 82, 262, 98), -- shopping
				rect(266, 10, 287, 29),
				rect(276, 33, 294, 51),
			},
		},
		{
			Rect = rect(226, 100, 298, 258),
			Every = { 13, 12 },
			Width = 2,
			Skip = 0.1,
			Holes = {
				rect(244, 164, 280, 200), -- morro da Grand Spire
				-- etapa 03: megaconstruções (cada uma com a sua folga de rua)
				rect(263, 101, 289, 117), -- Mega Stadium norte
				rect(255, 139, 281, 161), -- Mega Stadium do meio
				rect(247, 208, 258, 220),
				rect(277, 209, 292, 220),
				rect(278, 185, 291, 195),
				rect(240, 122, 265, 147),
				rect(270, 120, 296, 140),
				rect(252, 140, 272, 162),
				rect(274, 138, 298, 162),
				rect(240, 224, 266, 248),
				rect(272, 224, 296, 248),
			},
		},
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
		-- etapa 02 • Financial District: centro de convenções (Museum), shopping (Supermarket) e torres
		{ Template = "ConventionCenter", X = 247, Z = 44 },
		{ Template = "ConventionCenter", X = 281, Z = 60 },
		{ Template = "ShoppingMall", X = 248, Z = 90 },
		{ Template = "ShoppingMall", X = 244, Z = 20 },
		{ Template = "ShoppingMall", X = 280, Z = 90 },
		{ Template = "SuperSkyscraper", X = 283, Z = 19 },
		{ Template = "OfficeTower", X = 240, Z = 66 },
		{ Template = "Tower", X = 268, Z = 18 },
		{ Template = "ConventionCenter", X = 285, Z = 42 },
		{ Template = "GlassTower", X = 271, Z = 66 },
		-- etapa 02 • Industrial Complex: usina em módulos, silos/refinaria e a torre administrativa
		{ Template = "NuclearPlant", X = 28, Z = 216 },
		{ Template = "NuclearPlant", X = 51, Z = 216 },
		{ Template = "NuclearPlant", X = 88, Z = 216 },
		{ Template = "OilTank", X = 22, Z = 240 },
		{ Template = "OilTank", X = 34, Z = 240 },
		{ Template = "OilTank", X = 46, Z = 240 },
		{ Template = "SpaceCenter", X = 96, Z = 242 },
		{ Template = "SuperSkyscraper", X = 70, Z = 244 },
		{ Template = "SpireTower", X = 106, Z = 214 },
		-- etapa 02 • Mega Port: guindastes no cais (lança para a baía, ao sul) e navios na água
		{ Template = "Crane", X = 140, Z = 233, Rotation = 180, AnyGround = true },
		{ Template = "Crane", X = 165, Z = 233, Rotation = 180, AnyGround = true },
		{ Template = "Crane", X = 190, Z = 233, Rotation = 180, AnyGround = true },
		{ Template = "CruiseShip", X = 137, Z = 240, Rotation = 90 },
		{ Template = "CruiseShip", X = 154, Z = 240, Rotation = 90 },
		{ Template = "CruiseShip", X = 171, Z = 240, Rotation = 90 },
		{ Template = "CargoShip", X = 198, Z = 240, Rotation = 90 },
		{ Template = "CargoShip", X = 136, Z = 247, Rotation = 90 },
		{ Template = "CargoShip", X = 151, Z = 247, Rotation = 90 },
		{ Template = "CargoShip", X = 166, Z = 247, Rotation = 90 },
		{ Template = "CargoShip", X = 198, Z = 247, Rotation = 90 },
		{ Template = "SuspensionBridge", X = 183, Z = 237, AnyGround = true, Removed = true }, -- 18/12: some do jogo (reserva o lugar)
		{ Template = "SuspensionBridge", X = 215, Z = 237, AnyGround = true, Removed = true },
		{ Template = "Warehouse", X = 135, Z = 212 },
		{ Template = "Warehouse", X = 170, Z = 212 },
		{ Template = "SuperSkyscraper", X = 210, Z = 214 },
		{ Template = "TwinTowers", X = 205, Z = 228 },
		-- etapa 02 • Upper City: silhuetas diferentes ao longo da avenida; a Grand Spire (etapa 03) fica no morro
		{ Template = "GrandSpire", X = 262, Z = 182 },
		{ Template = "MegaTower", X = 252, Z = 134 },
		{ Template = "SpireTower", X = 284, Z = 130 },
		{ Template = "MegaTower", X = 290, Z = 150 },
		{ Template = "MegaStadium", X = 277, Z = 108 },
		{ Template = "MegaStadium", X = 268, Z = 150 },
		{ Template = "MegaTower", X = 252, Z = 236 },
		{ Template = "SpaceCenter", X = 284, Z = 236 },
		{ Template = "SuperSkyscraper", X = 252, Z = 214 },
		{ Template = "ConventionCenter", X = 284, Z = 214 },
		{ Template = "ShoppingMall", X = 284, Z = 190 },
		{ Template = "ShoppingMall", X = 262, Z = 136 },
	},
}

return table.freeze(plans)
