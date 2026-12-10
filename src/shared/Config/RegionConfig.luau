--!strict
-- Regiões de cada mapa (Logic/Regions + client/City/RegionClient). Só INFORMAM: nenhuma região trava por nível.
-- Rects em unidades de planta ({x0, z0, x1, z1}, as mesmas do CityPlans do mapa; o código converte para studs e
-- acompanha a escala da dificuldade). Vale a PRIMEIRA região da lista que contém o ponto; o resto é `Default`.
-- Recommended = texto livre ("LV 9+"): ESTIMATIVA, só aviso para o jogador (calibrar jogando).
-- Hysteresis = studs: depois de entrar numa região, só "sai" ao passar da borda por tanto (sem piscar na linha).
-- Check = segundos entre as checagens da posição do jogador.

export type Region = {
	Id: string,
	Name: string, -- título do banner (maiúsculas)
	Info: string, -- texto curto de informação
	Recommended: string,
	Rects: { { number } }?, -- nil no Default
}

export type MapRegions = { Default: Region, Regions: { Region } }

local function rect(x0: number, z0: number, x1: number, z1: number): { number }
	return { x0, z0, x1, z1 }
end

local function region(id: string, name: string, recommended: string, info: string, rects: { { number } }?): Region
	return table.freeze({ Id = id, Name = name, Recommended = recommended, Info = info, Rects = rects })
end

local maps: { [string]: MapRegions } = {
	GardenVillage = {
		Default = region("Suburbs", "SUBURBS", "LV 1+", "Small houses and shops: easy food to start growing.", nil),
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
				{ rect(46, 40, 79, 70) }
			),
			region("Park", "CITY PARK", "LV 3+", "Trees, benches and flowers.", { rect(119, 137, 145, 160) }),
			region("Airport", "AIRPORT", "LV 9+", "Planes, hangars and a long runway.", { rect(62, 134, 118, 202) }),
			region(
				"Industrial",
				"POWER PLANT",
				"LV 8+",
				"Factories and the power plant: lots of XP.",
				{ rect(8, 72, 74, 118) }
			),
			region("Freight", "FREIGHT YARD", "LV 9+", "Cargo sheds and trucks.", { rect(167, 130, 226, 172) }),
			region(
				"Downtown",
				"DOWNTOWN",
				"LV 11+",
				"Tall towers: the biggest targets up north.",
				{ rect(81, 8, 170, 70) }
			),
			region(
				"EastTowers",
				"EAST TOWERS",
				"LV 12+",
				"Skyscrapers and apartments on the east side.",
				{ rect(170, 31, 226, 128) }
			),
		},
	},
	Harbor = {
		Default = region("Outskirts", "BEACH OUTSKIRTS", "LV 1+", "Sand, palms and small buildings.", nil),
		Regions = {
			region(
				"Beachfront",
				"BEACHFRONT",
				"LV 1+",
				"Beach huts and resorts: start here.",
				{ rect(93, 168, 112, 196) }
			),
			region("PalmSuburbs", "PALM SUBURBS", "LV 4+", "Houses, shops and a park.", { rect(64, 144, 142, 196) }),
			region(
				"Riverside",
				"RIVERSIDE",
				"LV 7+",
				"Apartments along the river.",
				{ rect(0, 144, 64, 196), rect(142, 144, 208, 196) }
			),
			region("Marina", "MARINA", "LV 9+", "Boats, docks and cranes.", { rect(0, 90, 208, 144) }),
			region(
				"Downtown",
				"DOWNTOWN",
				"LV 12+",
				"Towers, the ferris wheel and the stadium.",
				{ rect(0, 0, 208, 90) }
			),
		},
	},
	Metropolis = {
		Default = region("Outskirts", "FROZEN OUTSKIRTS", "LV 1+", "Snow, pines and frozen ground.", nil),
		Regions = {
			region("Hamlet", "SNOWY HAMLET", "LV 1+", "Cozy cabins: start here.", { rect(176, 84, 204, 106) }),
			region("Lake", "FROZEN LAKE", "LV 4+", "Lodges around the ice.", { rect(150, 62, 204, 132) }),
			region(
				"Riverside",
				"RIVERSIDE",
				"LV 7+",
				"Apartments by the frozen river.",
				{ rect(150, 0, 204, 62), rect(150, 132, 204, 196) }
			),
			region("IcePort", "ICE PORT", "LV 9+", "Cranes, containers and the big ship.", { rect(96, 0, 150, 196) }),
			region("Downtown", "DOWNTOWN", "LV 12+", "Glass towers: the biggest targets.", { rect(0, 0, 96, 196) }),
		},
	},
}

return table.freeze({
	Maps = table.freeze(maps),
	Hysteresis = 18,
	Check = 0.25,
})
