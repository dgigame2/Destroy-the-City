--!strict
-- Centros ao longo de cada lado em frações da meia-grade. Recuos e tamanhos em studs.
return table.freeze({
	Tiers = {
		Low = { Homes = 3, Rows = 1, Windows = 0, Steps = 3 },
		Medium = { Homes = 4, Rows = 2, Windows = 1, Steps = 4 },
		High = { Homes = 5, Rows = 3, Windows = 3, Steps = 6 },
	},
	-- Uma ocorrencia por arte, somente no tier mais alto.
	Detail = {
		Tier = "High",
		Homes = { [2] = "AirportRubyCottage", [3] = "AirportClayHouse", [4] = "AirportFloralShop" },
		Bay = { [2] = { [2] = "BayWhiteApartment", [4] = "BayCyanOfficeTower" }, [3] = { [3] = "BaySteppedApartment" } },
		MaxParts = 12,
	},
	Blocks = { -0.79, -0.48, -0.05, 0.29, 0.66 },
	Home = { Front = 40, Pitch = 34, Width = 23, Depth = 18, Height = { 10, 13, 17 }, Roof = 6 },
	NorthRoads = { -0.44, 0.18, 0.71 },
	Street = { Width = 12, Bend = 78, Run = 284, Turn = 116, Verge = 3, Lane = 8, Setback = 17 },
	Tree = { Trunk = 4, Height = 8, Crown = 16, Angle = 25 },
	Bridge = {
		Width = 27,
		Height = 32,
		Thick = 4,
		Pier = 8,
		Bend = 156,
		-- Distância a leste, posição norte/sul ao lado de Upper City.
		Path = { { 255, -0.29 }, { 112, -0.08 }, { 97, 0.31 }, { 193, 0.54 }, { 286, 0.84 } },
	},
	-- Centro, recuo, quantidade, altura da torre principal.
	North = { { -0.72, 155, 5, 96 }, { -0.2, 137, 7, 155 }, { 0.43, 196, 6, 118 }, { 0.86, 240, 4, 94 } },
	East = { { -0.72, 158, 7, 152 }, { -0.12, 416, 5, 126 }, { 0.48, 408, 6, 176 } },
	FarNorth = { { -0.49, 525, 6, 202 }, { 0.05, 470, 7, 276 }, { 0.69, 565, 6, 220 } },
	FarEast = { { -0.52, 594, 7, 238 }, { 0.18, 740, 6, 291 }, { 0.79, 640, 5, 197 } },
	Tower = { Pitch = 57, Width = { 34, 48 }, Depth = { 32, 52 }, Stagger = 76, Crown = 0.16 },
	-- Lado, posição, recuo, largura, altura e espessura de cada crista.
	Ridges = {
		{ "W", -0.74, 620, 1070, 132, 430 },
		{ "W", 0.14, 730, 1140, 206, 520 },
		{ "W", 0.88, 550, 880, 113, 360 },
		{ "N", -0.97, 940, 1530, 317, 480 },
		{ "N", -0.14, 1240, 1890, 438, 630 },
		{ "N", 0.95, 910, 1510, 325, 474 },
		{ "E", -0.93, 1190, 1700, 396, 530 },
		{ "E", 0.14, 1320, 1590, 465, 688 },
		{ "E", 0.94, 1020, 1350, 290, 425 },
		{ "S", -0.87, 670, 635, 108, 310 },
		{ "S", 0.94, 536, 490, 92, 245 },
	},
	Shore = { Fringe = 13, Foam = 2.4, Rise = 0.08, Offset = 148, Height = 96 },
	Colors = {
		Ridge = { 142, 165, 185 },
		Foothill = { 108, 162, 128 },
		Bank = { 112, 177, 93 },
		Leaf = { 69, 144, 87 },
		Sand = { 216, 200, 152 },
		Surf = { 155, 218, 224 },
		Glass = { 101, 157, 189 },
		Stone = { 184, 195, 198 },
		Crown = { 226, 220, 201 },
		FarTower = { 135, 169, 194 },
		FarLight = { 160, 185, 202 },
		Shoreline = { 139, 175, 185 },
		Deck = { 108, 118, 133 },
		Rail = { 218, 215, 198 },
		Pier = { 162, 169, 172 },
	},
})
