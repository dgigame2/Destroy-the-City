--!strict
-- Mapa "vasto": névoa por tier + horizonte falso (Logic/Horizon, client/City/HorizonClient).
-- Todos os números são ESTIMATIVA: calibrar olhando no Studio (distâncias em studs a partir da borda da grade).
--   Fog: multiplica a densidade do Atmosphere do bioma (MapConfig Lighting.AtmosphereDensity) e soma Haze.
--        Mais névoa no Low = o que está longe some antes (esconde a borda do mapa e o LOD).
--   Ring: faixa (a partir da borda da grade) onde ficam os silhuetas, por tipo de borda do bioma.
--   Counts: silhuetas por tier (Skyline = prédios em caixa; Hills = morros em degraus de 2 peças).
--   Tone: 0..1 entre AtmosphereColor (0, claro) e AtmosphereDecay (1, escuro); Near/Far = tom da peça mais perto/longe da faixa.

export type Count = { Skyline: number, Hills: number }
export type Fog = { DensityMul: number, HazeAdd: number }
export type Band = { Inner: number, Outer: number }

return table.freeze({
	Fog = table.freeze({
		Low = table.freeze({ DensityMul = 1.7, HazeAdd = 0.7 }),
		Medium = table.freeze({ DensityMul = 1.35, HazeAdd = 0.45 }),
		High = table.freeze({ DensityMul = 1.15, HazeAdd = 0.25 }),
	}),
	Counts = table.freeze({
		Low = table.freeze({ Skyline = 22, Hills = 14 }),
		Medium = table.freeze({ Skyline = 44, Hills = 26 }),
		High = table.freeze({ Skyline = 80, Hills = 42 }),
	}),
	-- Valley já tem colinas e serras até ~2800 da borda: o horizonte falso fica atrás delas
	Ring = table.freeze({
		Valley = table.freeze({ Inner = 2900, Outer = 3700 }),
		Beach = table.freeze({ Inner = 900, Outer = 2200 }),
		IceSea = table.freeze({ Inner = 900, Outer = 2200 }),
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
