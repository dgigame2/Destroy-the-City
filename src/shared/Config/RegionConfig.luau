--!strict
-- Regiões de cada mapa (Logic/Regions + client/City/RegionClient). Só INFORMAM: nenhuma região trava por nível.
-- Rects em unidades de planta ({x0, z0, x1, z1}, as mesmas do CityPlans do mapa; o código converte para studs e
-- acompanha a escala da dificuldade). Vale a PRIMEIRA região da lista que contém o ponto; o resto é `Default`.
-- Recommended = texto livre ("LV 9+"): ESTIMATIVA, só aviso para o jogador (calibrar jogando).
-- Spawns = 3 por região, em chão livre, medidos no mapa real em 22/12 (>= 10 studs de qualquer construção). Quem nasce em
-- qual região: Logic/FarmSpot. Mudou a planta? tests/StarterCluster.spec acusa ponto tapado.
-- Hysteresis = studs: depois de entrar numa região, só "sai" ao passar da borda por tanto (sem piscar na linha).
-- Check = segundos entre as checagens da posição do jogador.

export type Region = {
	Id: string,
	Name: string, -- título do banner (maiúsculas)
	Info: string, -- texto curto de informação
	Recommended: string,
	Rects: { { number } }?, -- nil no Default
	Spawns: { { number } }?, -- pontos de nascimento {x, z} em unidades de planta (nil = ninguém nasce aqui)
}

export type MapRegions = { Default: Region, Regions: { Region } }

local function rect(x0: number, z0: number, x1: number, z1: number): { number }
	return { x0, z0, x1, z1 }
end

local function region(
	id: string,
	name: string,
	recommended: string,
	info: string,
	rects: { { number } }?,
	spawns: { { number } }?
): Region
	return table.freeze({
		Id = id,
		Name = name,
		Recommended = recommended,
		Info = info,
		Rects = rects,
		Spawns = spawns,
	})
end

local maps: { [string]: MapRegions } = {
	GardenVillage = {
		Default = region(
			"Suburbs",
			"SUBURBS",
			"LV 1+",
			"Small houses and shops: easy food to start growing.",
			nil,
			{ { 42, 136 }, { 202, 194 }, { 69, 26 } }
		),
		Regions = {
			region(
				"Plaza",
				"CENTRAL PLAZA",
				"SAFE",
				"SAFE ZONE: nobody can fight or destroy here.",
				{ rect(92, 80, 141, 127) }
			),
			region(
				"Stadium",
				"STADIUM",
				"LV 5+",
				"Big arena with a parking lot and fountain.",
				{ rect(46, 40, 79, 70) },
				{ { 50, 48.5 }, { 74, 48.5 }, { 62, 69.5 } }
			),
			region(
				"Park",
				"CITY PARK",
				"LV 3+",
				"Trees, benches and flowers.",
				{ rect(119, 137, 145, 160) },
				{ { 145, 160 }, { 120, 137 }, { 121, 147 } }
			),
			region(
				"Airport",
				"AIRPORT",
				"LV 9+",
				"Planes, hangars and a long runway.",
				{ rect(62, 134, 118, 202) },
				{ { 98, 149 }, { 71, 173 }, { 107, 183.5 } }
			),
			region(
				"Industrial",
				"POWER PLANT",
				"LV 8+",
				"Factories and the power plant: lots of XP.",
				{ rect(8, 72, 74, 118) },
				{ { 38, 111.5 }, { 20, 86 }, { 68, 111.5 } }
			),
			region(
				"Freight",
				"FREIGHT YARD",
				"LV 9+",
				"Cargo sheds and trucks.",
				{ rect(167, 130, 226, 172) },
				{ { 201.5, 155 }, { 186.5, 165.5 }, { 192.5, 132.5 } }
			),
			region(
				"Downtown",
				"DOWNTOWN",
				"LV 11+",
				"Tall towers: the biggest targets up north.",
				{ rect(81, 8, 170, 70) },
				{ { 125, 48.5 }, { 95, 29 }, { 147.5, 69.5 } }
			),
			region(
				"EastTowers",
				"EAST TOWERS",
				"LV 12+",
				"Skyscrapers and apartments on the east side.",
				{ rect(170, 31, 226, 128) },
				{ { 206, 65 }, { 181, 128 }, { 170, 95 } }
			),
			-- etapa 02 (17/12): recomendação = nível (forma) e rebirth; só informa, nada trava
			region(
				"Financial",
				"FINANCIAL DISTRICT",
				"LV 17-19 • R3-5",
				"Glass towers, banks and a convention center.",
				{ rect(226, 8, 298, 100) },
				{ { 270.5, 41 }, { 240.5, 38 }, { 254, 66.5 } }
			),
			region(
				"IndustrialComplex",
				"INDUSTRIAL COMPLEX",
				"LV 19-21 • R5-7",
				"Silos, refineries and a modular power plant.",
				{ rect(8, 202, 118, 258) },
				{ { 62, 230 }, { 104, 219.5 }, { 26, 224 } }
			),
			region(
				"MegaPort",
				"MEGA PORT",
				"LV 20-22 • R6-8",
				"Docks, containers, cranes and cargo ships.",
				{ rect(118, 202, 226, 258) },
				{ { 177.5, 219.5 }, { 140, 230 }, { 216.5, 212 } }
			),
			region(
				"UpperCity",
				"UPPER CITY",
				"LV 22-24 • R8-10",
				"A tall avenue of landmarks. Spot the spire!",
				{ rect(226, 100, 298, 258) },
				{ { 263, 204.5 }, { 269, 143 }, { 231.5, 240.5 } }
			),
		},
	},
}

return table.freeze({
	Maps = table.freeze(maps),
	Hysteresis = 18,
	Check = 0.25,
})
