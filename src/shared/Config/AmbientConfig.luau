--!strict
-- Sons de ambientação (client/City/AmbientClient): vento do seu tornado, rugido dos grandes, fundo da cidade,
-- vento dos tornados dos outros (3D, por distância) e um tom leve por região. Todos em loop, faixa média, baixos
-- para não cobrir os sons de ação. Volumes finais x Options.volume("Wind"). Áudios: docs/SFX-GUIA.md §8.

export type Layer = { Asset: string, Volume: number }

return table.freeze({
	-- vento do seu tornado: mais alto e mais grave com o nível
	Wind = table.freeze({
		Asset = "rbxassetid://114317617907770",
		Volume = table.freeze({ Base = 0.1, Step = 0.012, Max = 0.4 }),
		Pitch = table.freeze({ Base = 1.1, Step = -0.012, Min = 0.7 }),
	}),
	-- rugido grave: entra a partir de RoarFromLevel e chega ao Max em RoarFullLevel
	Roar = table.freeze({
		Asset = "rbxassetid://91854553817438",
		Max = 0.35,
		RoarFromLevel = 6,
		RoarFullLevel = 30,
	}),
	-- fundo da cidade: baixo, e abaixa quando o seu vento fica forte (nível BedFadeLevel = metade)
	CityBed = table.freeze({
		Asset = "rbxassetid://116908645284836",
		Volume = 0.22,
		BedFadeLevel = 20,
	}),
	-- vento dos tornados dos outros: Sound 3D preso no tornado; só os mais próximos tocam (teto por tier)
	Others = table.freeze({
		Volume = 0.25, -- no tornado de nível 1; sobe com o nível dele
		VolumeStep = 0.01,
		VolumeMax = 0.45,
		MinDistance = 25, -- studs (x raio do tornado dele)
		MaxDistance = 220, -- studs (x raio do tornado dele); some em volta disso
		MaxPlaying = table.freeze({ Low = 2, Medium = 3, High = 5 }),
		Interval = 0.3, -- segundos entre escolher quem toca
	}),
	-- loops de região (um por tipo de lugar)
	RegionLoops = table.freeze({
		Airport = table.freeze({ Asset = "rbxassetid://78670048517565", Volume = 0.3 }),
		Harbor = table.freeze({ Asset = "rbxassetid://78294095695599", Volume = 0.12 }),
		Metro = table.freeze({ Asset = "rbxassetid://95392876805676", Volume = 0.16 }),
	}),
	-- atributo "Region" do jogador (= Id da Config/RegionConfig) -> loop acima.
	-- Região sem linha aqui = silêncio.
	Regions = table.freeze({
		Airport = "Airport", -- GardenVillage
		Freight = "Harbor", -- GardenVillage (pátio de cargas)
		Downtown = "Metro",
		EastTowers = "Metro", -- GardenVillage
		Financial = "Metro", -- GardenVillage
		MegaPort = "Harbor", -- GardenVillage
		UpperCity = "Metro", -- GardenVillage
	}),
	-- música de fundo (APM "Little Toys", licenciada pelo Roblox); baixa, para não cobrir os efeitos
	Music = table.freeze({ Asset = "rbxassetid://1835450413", Volume = 0.13 }),

	RegionFade = 1.5, -- segundos para trocar de região
	MaxLayers = table.freeze({ Low = 3, Medium = 4, High = 5 }), -- sons 2D ligados (vento, rugido, fundo, região)
})
