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
			-- etapa 02 (17/12): recomendação = nível (forma) e rebirth; só informa, nada trava
			region(
				"Financial",
				"FINANCIAL DISTRICT",
				"LV 17-19 • R3-5",
				"Glass towers, banks and a convention center.",
				{ rect(226, 8, 298, 100) }
			),
			region(
				"IndustrialComplex",
				"INDUSTRIAL COMPLEX",
				"LV 19-21 • R5-7",
				"Silos, refineries and a modular power plant.",
				{ rect(8, 202, 118, 258) }
			),
			region(
				"MegaPort",
				"MEGA PORT",
				"LV 20-22 • R6-8",
				"Docks, containers, cranes and cargo ships.",
				{ rect(118, 202, 226, 258) }
			),
			region(
				"UpperCity",
				"UPPER CITY",
				"LV 22-24 • R8-10",
				"A tall avenue of landmarks. Spot the spire!",
				{ rect(226, 100, 298, 258) }
			),
		},
	},
}

return table.freeze({
	Maps = table.freeze(maps),
	Hysteresis = 18,
	Check = 0.25,
})
