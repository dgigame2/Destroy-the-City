--!strict
-- Chão de cada forma de tornado (client/City/GroundFx; caminhos em Logic/GroundFx). Chave = nome do modelo (SpinModelConfig.Models).
--   Scale: raio da área de contato = largura do corpo em ProfileAt * Scale (corpo alto e fino -> área menor).
--   Patch: pedaços da área (Count com qualidade máxima, Holes = buracos onde o piso aparece, Bias = lado onde acumula).
--   Streak: rajadas curtas em curva (Count, Seconds de cada uma, Broken = riscos picados como espuma, Glow = brilha).
--   Rise: material subindo do chão para a primeira volta (Side: Opposite = sobe do lado contrário ao Bias).
--   Cores em RGB; sem Color usa a do modelo (DustColor, Light).
-- Qualidade baixa tira primeiro Streak/Rise; Patch cai só até Common.MinPatchShare (a mancha continua visível).

export type Patch = {
	Count: number,
	Holes: number,
	Bias: { number },
	Color: { number },
	Material: string,
	Transparency: number,
}
export type Streak =
	{ Count: number, Seconds: number, Color: { number }, Broken: boolean, Glow: boolean, Width: number }
export type Rise = {
	Count: number,
	Seconds: number,
	Color: { number },
	Material: string,
	Size: number,
	Shape: string, -- "Cube" | "Drop" | "Ember"
	Side: string, -- "Any" | "Opposite"
	Height: number, -- subida em R
}
-- Lobes: formas de dois funis têm uma área de contato por funil, {x, z} em unidades do modelo (LobeRadius = raio de cada uma).
export type Form = {
	Scale: number,
	Seed: number,
	Patch: Patch,
	Streak: Streak,
	Rise: Rise,
	Lobes: { { number } }?,
	LobeRadius: number?,
}

local function form(f: Form): Form
	table.freeze(f.Patch.Bias)
	table.freeze(f.Patch.Color)
	table.freeze(f.Patch)
	table.freeze(f.Streak.Color)
	table.freeze(f.Streak)
	table.freeze(f.Rise.Color)
	table.freeze(f.Rise)
	if f.Lobes then
		for _, l in f.Lobes do
			table.freeze(l)
		end
		table.freeze(f.Lobes)
	end
	return table.freeze(f)
end

local forms: { [string]: Form } = {
	-- poeira clara e pequena, rajadas suaves, poucos tufos
	Breeze = form({
		Scale = 1.5,
		Seed = 11,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 12
			Holes = 3,
			Bias = { 0, 0 },
			Color = { 196, 190, 176 },
			Material = "Sand",
			Transparency = 0.45,
		},
		Streak = { Count = 2, Seconds = 1.8, Color = { 232, 240, 237 }, Broken = false, Glow = false, Width = 0.1 },
		Rise = {
			Count = 3,
			Seconds = 1.6,
			Color = { 214, 208, 194 },
			Material = "SmoothPlastic",
			Size = 0.1,
			Shape = "Cube",
			Side = "Any",
			Height = 0.55,
		},
	}),
	-- areia âmbar: acumula do lado -X e sobe em tufos do lado oposto
	Dust_Devil = form({
		Scale = 1.4,
		Seed = 23,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 18
			Holes = 3,
			Bias = { -1, 0.3 },
			Color = { 190, 132, 70 },
			Material = "Sand",
			Transparency = 0.3,
		},
		Streak = { Count = 3, Seconds = 1.5, Color = { 255, 229, 163 }, Broken = false, Glow = false, Width = 0.11 },
		Rise = {
			Count = 6,
			Seconds = 1.5,
			Color = { 214, 156, 84 },
			Material = "Sand",
			Size = 0.12,
			Shape = "Cube",
			Side = "Opposite",
			Height = 0.7,
		},
	}),
	Tornado = form({
		Scale = 1.4,
		Seed = 37,
		Patch = {
			Count = 0, -- sem os quadradinhos chatos no pé (pedido de 08/12; antes 20)
			Holes = 3,
			Bias = { 0, 0 },
			Color = { 150, 138, 120 },
			Material = "Slate",
			Transparency = 0.35,
		},
		Streak = { Count = 3, Seconds = 1.4, Color = { 220, 227, 230 }, Broken = false, Glow = false, Width = 0.1 },
		Rise = {
			Count = 5,
			Seconds = 1.5,
			Color = { 160, 148, 130 },
			Material = "Slate",
			Size = 0.12,
			Shape = "Cube",
			Side = "Any",
			Height = 0.7,
		},
	}),
	Supertornado = form({
		Scale = 1.4,
		Seed = 41,
		Patch = {
			Count = 0, -- sem os quadradinhos chatos no pé (pedido de 09/12; antes 22)
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 120, 114, 132 },
			Material = "Slate",
			Transparency = 0.3,
		},
		Streak = { Count = 3, Seconds = 1.3, Color = { 188, 155, 234 }, Broken = false, Glow = false, Width = 0.1 },
		Rise = {
			Count = 6,
			Seconds = 1.4,
			Color = { 138, 128, 150 },
			Material = "Slate",
			Size = 0.13,
			Shape = "Cube",
			Side = "Any",
			Height = 0.75,
		},
	}),
	-- bruma azulada pesada
	Hurricane = form({
		Scale = 1.3,
		Seed = 53,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 22
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 96, 122, 168 },
			Material = "Slate",
			Transparency = 0.35,
		},
		Streak = { Count = 3, Seconds = 1.3, Color = { 169, 214, 247 }, Broken = true, Glow = false, Width = 0.1 },
		Rise = {
			Count = 6,
			Seconds = 1.4,
			Color = { 150, 176, 210 },
			Material = "SmoothPlastic",
			Size = 0.12,
			Shape = "Cube",
			Side = "Any",
			Height = 0.75,
		},
	}),
	-- faixas quebradas de espuma em espiral e gotículas perto do funil
	Typhoon = form({
		Scale = 1.5,
		Seed = 67,
		Patch = {
			Count = 0, -- sem os quadradinhos chatos no pé (pedido de 09/12; antes 20)
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 90, 190, 200 },
			Material = "SmoothPlastic",
			Transparency = 0.4,
		},
		Streak = { Count = 4, Seconds = 1.5, Color = { 239, 252, 249 }, Broken = true, Glow = false, Width = 0.09 },
		Rise = {
			Count = 7,
			Seconds = 1.3,
			Color = { 220, 250, 248 },
			Material = "Glass",
			Size = 0.07,
			Shape = "Drop",
			Side = "Any",
			Height = 0.9,
		},
	}),
	-- cinza escura rente ao piso; brasas sobem perto da ponta
	Firenado = form({
		Scale = 1.4,
		Seed = 71,
		Patch = {
			Count = 0, -- sem as placas no pé, pedido 10/12; antes 22
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 58, 52, 54 },
			Material = "Slate",
			Transparency = 0.2,
		},
		Streak = { Count = 3, Seconds = 1.2, Color = { 92, 77, 79 }, Broken = false, Glow = false, Width = 0.1 },
		Rise = {
			Count = 9,
			Seconds = 1.3,
			Color = { 255, 150, 50 },
			Material = "Neon",
			Size = 0.06,
			Shape = "Ember",
			Side = "Any",
			Height = 1,
		},
	}),
	Void_Storm = form({
		Scale = 1.3,
		Seed = 83,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 22
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 52, 34, 70 },
			Material = "SmoothPlastic",
			Transparency = 0.25,
		},
		Streak = { Count = 3, Seconds = 1.3, Color = { 220, 120, 255 }, Broken = false, Glow = true, Width = 0.09 },
		Rise = {
			Count = 7,
			Seconds = 1.5,
			Color = { 190, 100, 255 },
			Material = "Neon",
			Size = 0.07,
			Shape = "Ember",
			Side = "Any",
			Height = 0.9,
		},
	}),
	-- cinza clara espalhada; flocos sobem devagar
	Ash_Twister = form({
		Scale = 1.4,
		Seed = 97,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 24
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 150, 148, 146 },
			Material = "Slate",
			Transparency = 0.3,
		},
		Streak = { Count = 3, Seconds = 1.5, Color = { 200, 198, 196 }, Broken = false, Glow = false, Width = 0.1 },
		Rise = {
			Count = 8,
			Seconds = 1.7,
			Color = { 190, 186, 180 },
			Material = "SmoothPlastic",
			Size = 0.09,
			Shape = "Cube",
			Side = "Any",
			Height = 0.95,
		},
	}),
	-- água de tempestade: espuma quebrada e gotas
	Maelstrom = form({
		Scale = 1.4,
		Seed = 101,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 24
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 40, 96, 140 },
			Material = "SmoothPlastic",
			Transparency = 0.35,
		},
		Streak = { Count = 4, Seconds = 1.4, Color = { 234, 246, 251 }, Broken = true, Glow = false, Width = 0.09 },
		Rise = {
			Count = 8,
			Seconds = 1.3,
			Color = { 190, 230, 250 },
			Material = "Glass",
			Size = 0.08,
			Shape = "Drop",
			Side = "Any",
			Height = 1,
		},
	}),
	-- água turquesa e areia clara
	Reefbreaker = form({
		Scale = 1.4,
		Seed = 113,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 24
			Holes = 4,
			Bias = { 0.5, 0 },
			Color = { 60, 170, 150 },
			Material = "SmoothPlastic",
			Transparency = 0.35,
		},
		Streak = { Count = 4, Seconds = 1.4, Color = { 242, 251, 250 }, Broken = true, Glow = false, Width = 0.09 },
		Rise = {
			Count = 8,
			Seconds = 1.3,
			Color = { 124, 255, 196 },
			Material = "Glass",
			Size = 0.08,
			Shape = "Drop",
			Side = "Opposite",
			Height = 1,
		},
	}),
	-- dois funis: uma área de contato em cada, poeira cinza-azulada e pedras que sobem
	Twin_Vortex = form({
		Scale = 1,
		Seed = 127,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 28
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 122, 132, 146 },
			Material = "Slate",
			Transparency = 0.3,
		},
		Streak = { Count = 4, Seconds = 1.4, Color = { 206, 228, 246 }, Broken = false, Glow = false, Width = 0.1 },
		Rise = {
			Count = 8,
			Seconds = 1.5,
			Color = { 166, 120, 74 },
			Material = "Slate",
			Size = 0.1,
			Shape = "Cube",
			Side = "Any",
			Height = 0.9,
		},
		Lobes = { { -2.2, 0.5 }, { 2.2, -0.5 } },
		LobeRadius = 2.4,
	}),
	-- cinza vulcânica escura rente ao piso, rajadas violeta que brilham, brasas magenta subindo
	Obsidian_Fang = form({
		Scale = 1.2,
		Seed = 131,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 24
			Holes = 4,
			Bias = { 0, 0 },
			Color = { 52, 42, 60 },
			Material = "Slate",
			Transparency = 0.2,
		},
		Streak = { Count = 3, Seconds = 1.3, Color = { 200, 110, 255 }, Broken = false, Glow = true, Width = 0.09 },
		Rise = {
			Count = 8,
			Seconds = 1.4,
			Color = { 255, 90, 220 },
			Material = "Neon",
			Size = 0.07,
			Shape = "Ember",
			Side = "Any",
			Height = 1,
		},
	}),
	-- crosta escura rachada rente ao piso, rajadas de lava laranja que brilham, faíscas amarelas subindo
	Magma_Titan = form({
		Scale = 1.1,
		Seed = 137,
		Patch = {
			Count = 0, -- sem placas no chão, pedido 11/12; antes 10
			Holes = 3,
			Bias = { 0, 0 },
			Color = { 70, 28, 20 },
			Material = "Slate",
			Transparency = 0.6,
		},
		Streak = { Count = 4, Seconds = 1.2, Color = { 255, 120, 30 }, Broken = false, Glow = true, Width = 0.1 },
		Rise = {
			Count = 10,
			Seconds = 1.5,
			Color = { 255, 200, 60 },
			Material = "Neon",
			Size = 0.08,
			Shape = "Ember",
			Side = "Any",
			Height = 1.1,
		},
	}),
}

return table.freeze({
	Forms = table.freeze(forms),
	Common = table.freeze({
		ProfileAt = 0.55, -- altura do modelo (0..1) onde se mede a largura para a área de contato
		MinPatchShare = 0.6, -- qualidade mínima: fração das peças da área que sempre ficam
		Thickness = 0.07, -- studs, altura das peças do chão
		RiseTo = 0.16, -- altura (0..1) do funil onde o material entra na volta; o raio vem do perfil do modelo
		StreakSegments = 5,
		OthersScale = 0.5, -- tornado dos outros: fração das rajadas e dos tufos
		OthersEvery = 3, -- quadros entre cada raio ao chão dos outros jogadores
		RayUp = 4,
		RayDown = 14,
		MaxDistance = 260, -- studs: além disso só a mancha fica
	}),
})
