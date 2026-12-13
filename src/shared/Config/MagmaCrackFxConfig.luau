--!strict
-- Rachaduras de lava do Volcanic Cataclysm (skill 14, Magma Titan; client/City/MagmaCrackFx). Só aparência:
-- dano, alcance, recarga e duração ficam em Config/SkillConfig (servidor intocado).
-- Malha = assets/blender/build_magma_cracks_v2.py -> MagmaCracks_v2.glb (+ _Low), disco de raio 100 studs em escala 1,
-- tudo por cima do chão (min y = 0). Peças por anel k = 1..6 (raios 0/14/30/48/66/84): Rocha_k (paleta),
-- Lava_k (Neon amarelo) e Brasa_k (Neon laranja). Low sem Brasa_1/2. Cada peça = MeshPart "M_<nome>" em
-- ReplicatedStorage.Assets (assets/malhas.luau). Faltando qualquer peça da qualidade usada, MagmaCrackFx.new devolve
-- nil e o SkillFx usa o visual antigo (SkillLooks.builders.Magma + burst "Magma").
-- Offset = centro da caixa da peça em relação ao centro do disco no chão (studs, escala 1, eixos do Roblox),
-- MEDIDO nas malhas importadas em 12/12 (bateu com magma_cracks_v2_pieces.json; sem giro no import).
-- Reimport 12/12 "lava limpa" (Models 97676708284714 / 80925912116972): offsets medidos de novo, iguais ao json.

local function v(x: number, y: number, z: number): { number }
	return table.freeze({ x, y, z })
end

return table.freeze({
	Prefix = "M_",
	High = "Magma2_", -- peças da qualidade normal
	Low = "Magma2Low_", -- peças da qualidade Low (menos triângulos)
	Texture = "rbxassetid://120775189014523", -- MagmaCracks_v2_Palette.png (Image), só nas Rocha_*
	ModelRadius = 100, -- raio do disco da malha em escala 1
	Span = 1, -- o disco cobre Span x raio da zona (nível 24: zona 171 => escala 1,71)
	Lift = 0.1, -- studs acima do chão (evita piscar com o chão)
	LowFx = 0.6, -- Options.fxScale() abaixo disto (ou gráfico Low) => peças Low e menos partículas
	Rings = table.freeze({ 0, 14, 30, 48, 66, 84 }), -- raio interno de cada anel (escala 1): ordem de abertura
	-- abertura do centro para fora: o anel k começa em Delay + (raio do anel / ModelRadius) x Seconds
	-- e leva RingTime para assentar (nasce com StartScale do tamanho e sobe do chão)
	Open = table.freeze({ Delay = 0.05, Seconds = 0.7, RingTime = 0.3, StartScale = 0.6 }),
	Kinds = table.freeze({
		-- Color da rocha só aparece enquanto a paleta não carrega (imagem em moderação): basalto escuro, não branco
		Rocha = table.freeze({ Material = "SmoothPlastic", Textured = true, Color = v(64, 54, 50) }),
		Lava = table.freeze({ Material = "Neon", Textured = false, Color = v(255, 205, 50) }),
		Brasa = table.freeze({ Material = "Neon", Textured = false, Color = v(255, 105, 20) }),
	}),
	-- lava pulsa (Speed em rad/s; cor escurece até Amount do caminho para vermelho escuro); parada no movimento reduzido
	Pulse = table.freeze({ Speed = 3, Amount = 0.22 }),
	Hold = 0.35, -- segundos que as rachaduras ficam inteiras depois do fim (enquanto a erupção sobe)
	Fade = 1.1, -- segundos do sumiço
	-- brilho durante a skill: brasas e fumaça fina saindo das rachaduras + luz laranja no centro
	Glow = table.freeze({
		Embers = 22, -- partículas/s (x Options.fxScale())
		Smoke = 5,
		Area = 0.8, -- fração do raio da zona onde nascem
		LightRange = 60,
		LightBrightness = 2,
	}),
	-- erupção no fim (junto com a explosão grande "Magma" de SkillLooks.burst; a tremida é só a daqui)
	Erupt = table.freeze({
		Lava = 60, -- gotas de lava no jato central (x fxScale)
		LavaSize = 1.4, -- studs em escala 1 (x escala da zona)
		LavaSpeed = v(55, 95, 0), -- min, max studs/s (x raiz da escala)
		Gravity = 70,
		Smoke = 10, -- puffs de fumaça no centro
		SmokeSize = 7, -- tamanho inicial (escala 1); cresce até SmokeGrow x isso
		SmokeGrow = 2.2,
		SmokeMax = 30, -- teto em studs para a fumaça nunca tampar a tela
		Embers = 50, -- faíscas
		Rocks = 8, -- pedras voando (x fxScale, mínimo 2)
		RockSize = v(1.2, 2.6, 0), -- min, max (escala 1)
		RockRise = v(18, 32, 0), -- altura min, max (escala 1)
		RockSpread = 0.45, -- até essa fração do raio da zona
		RockColor = v(52, 40, 34),
		Light = 4, -- brilho do clarão (PointLight, some em LightSeconds)
		LightRange = 60,
		LightSeconds = 0.8,
		JetStagger = 0.35, -- jato no ponto mais longe sai isso de segundos depois do centro
		JetLava = 14, -- gotas por jato
		JetSmoke = 3,
		JetScale = 0.6, -- jatos são menores que o central
		LowJetEvery = 2, -- na qualidade Low só 1 a cada N jatos
		ShakeRange = 420, -- studs: tremida some com a distância da câmera até aqui
	}),
	-- 16 pontos de jato nos veios (x, z em escala 1, eixos do Roblox; magma_cracks_v2_pieces.json)
	Jets = table.freeze({
		v(31.78, 0, -15.75),
		v(65.07, 0, -28.7),
		v(15.13, 0, -31.12),
		v(27.47, 0, -64.56),
		v(-14.91, 0, -30.93),
		v(-30.63, 0, -63.27),
		v(-29.98, 0, -17.11),
		v(-60.57, 0, -35.55),
		v(-31.52, 0, 14.77),
		v(-64.7, 0, 28.63),
		v(-4.91, 0, 34.08),
		v(-0.39, 0, 69.49),
		v(11.46, 0, 32.42),
		v(21.19, 0, 67.01),
		v(34.28, 0, 5.81),
		v(69.56, 0, 7.16),
	}),
	Offsets = table.freeze({
		Magma2_Rocha_1 = v(-0.598, 1.008, 0.547),
		Magma2_Rocha_2 = v(-1.933, 0.925, 1.036),
		Magma2_Rocha_3 = v(-0.693, 0.644, -2.622),
		Magma2_Rocha_4 = v(0.413, 0.45, 0.41),
		Magma2_Rocha_5 = v(1.226, 0.393, 1.834),
		Magma2_Rocha_6 = v(3.535, 0.249, 3.37),
		Magma2_Lava_1 = v(0.375, 0.052, -1.912),
		Magma2_Lava_2 = v(-0.67, 0.052, 0.733),
		Magma2_Lava_3 = v(-0.213, 0.051, 0.378),
		Magma2_Lava_4 = v(1.885, 0.05, 1.093),
		Magma2_Lava_5 = v(2.93, 0.048, 3.343),
		Magma2_Lava_6 = v(3.525, 0.048, 2.803),
		Magma2_Brasa_1 = v(0.36, 0.175, -1.394),
		Magma2_Brasa_2 = v(-0.703, 0.175, 0.557),
		Magma2_Brasa_3 = v(-0.357, 0.174, 0.343),
		Magma2_Brasa_4 = v(0.334, 0.172, 0.242),
		Magma2_Brasa_5 = v(1.079, 0.146, 1.826),
		Magma2_Brasa_6 = v(3.499, 0.146, 3.255),
		Magma2Low_Rocha_1 = v(-0.707, 1.024, 0.63),
		Magma2Low_Rocha_2 = v(-1.965, 0.946, 1.036),
		Magma2Low_Rocha_3 = v(-0.702, 0.653, -2.639),
		Magma2Low_Rocha_4 = v(-0.269, 0.455, -1.194),
		Magma2Low_Rocha_5 = v(1.623, 0.4, 0.525),
		Magma2Low_Rocha_6 = v(3.539, 0.249, 3.376),
		Magma2Low_Lava_1 = v(0.391, 0.05, -1.865),
		Magma2Low_Lava_2 = v(-2.03, 0.05, 0.67),
		Magma2Low_Lava_3 = v(-0.327, 0.049, 0.141),
		Magma2Low_Lava_4 = v(1.764, 0.048, -0.204),
		Magma2Low_Lava_5 = v(2.797, 0.048, 3.118),
		Magma2Low_Lava_6 = v(2.243, 0.048, 1.496),
		Magma2Low_Brasa_3 = v(-8.153, 0.05, 4.012),
		Magma2Low_Brasa_4 = v(-0.285, 0.047, -1.244),
		Magma2Low_Brasa_5 = v(1.683, 0.045, -0.076),
		Magma2Low_Brasa_6 = v(3.421, 0.046, 2.437),
	}),
})
