--!strict
-- Visual de malha da presa do Fang Storm (client/City/FangMeshFx). Só aparência: dano, alcance e duração em Config/SkillConfig.
-- Malha = assets/blender/build_fang.py -> Fang.glb (corpo 10,9 x 7,7 x 2,74 studs em escala 1, origem no centro da
-- caixa do corpo), 4 peças, cada uma MeshPart em ReplicatedStorage.Assets (assets/malhas.luau, "M_Fang_<Peça>").
-- Offset = centro da caixa da peça em relação ao centro do CORPO (studs, escala 1, eixos do Roblox), medido nas malhas
-- importadas: o Roblox recentra cada malha na própria caixa e o import girou 180° em Y, então a ponta ficou em -X
-- local (no glTF era +X) e a curva sobe em +Y. Yaw = giro em Y que leva a ponta (-X) para a frente da órbita (-Z).
-- Sem Corpo e Arestas em Assets, FangMeshFx.new devolve nil e o SkillLooks usa a presa antiga.

return table.freeze({
	Prefix = "M_Fang_",
	Texture = "rbxassetid://113977232207641", -- Fang_Palette.png (Image)
	ModelLength = 12.5, -- comprimento do corpo em escala 1: escala = comprimento da presa (raio x 3,2) / isto (maior = presa menor)
	Squash = table.freeze({ 1, 1, 1 }), -- escala extra por eixo local {comprimento, altura, largura}; 1 = sem mudança
	Roll = -90, -- graus em volta do eixo de voo (comprimento): deita a lâmina (plano largo paralelo ao chão); +90 = ponta curva para FORA da órbita, -90 = para o centro
	Yaw = -90, -- graus em volta do Y: -X (ponta) vira -Z (frente). Se a presa voar de costas, use 90
	FlipYaw = 180, -- giro extra em volta do eixo vertical pelo centro do corpo (a ponta passa a apontar para o lado oposto, para fora do tornado); 0 = como antes
	ProfileTilt = 10,
	Reveal = table.freeze({ In = 0.05, InStep = 0.011, Out = 0.095, OutStep = 0.013, EdgeLag = 0.017 }),
	LocalRoll = 7,
	LocalRollRate = 2.4,
	NearFloor = table.freeze({ Interval = 0.19, Height = 0.3, Size = 0.026, Lifetime = 0.2 }),
	LowFx = 0.6, -- Options.fxScale() abaixo disto (qualidade Low = 0,5): sem peças Optional e sem fumaça
	Pieces = table.freeze({
		Corpo = table.freeze({
			Material = "SmoothPlastic",
			Color = table.freeze({ 255, 255, 255 }), -- branco = cor da paleta pura
			Textured = true,
			Transparency = 0,
			Offset = table.freeze({ 0, 0, 0 }),
			Optional = false,
			Bob = 0,
			BobSpeed = 0,
			Spin = 0,
		}),
		Arestas = table.freeze({
			Material = "Neon", -- brilho roxo; sem textura (Neon ignora a paleta)
			Color = table.freeze({ 222, 119, 255 }),
			Textured = false,
			Transparency = 0,
			Offset = table.freeze({ 0.015, 0.05, -0.001 }),
			Optional = false,
			Bob = 0,
			BobSpeed = 0,
			Spin = 0,
		}),
		Rachaduras = table.freeze({
			Material = "SmoothPlastic",
			Color = table.freeze({ 255, 255, 255 }),
			Textured = true,
			Transparency = 0,
			Offset = table.freeze({ 0.796, -1.411, 0.065 }),
			Optional = true,
			Bob = 0,
			BobSpeed = 0,
			Spin = 0,
		}),
		Estilhacos = table.freeze({
			Material = "SmoothPlastic",
			Color = table.freeze({ 255, 255, 255 }),
			Textured = true,
			Transparency = 0,
			Offset = table.freeze({ 7.03, -1.302, -0.044 }), -- atrás da presa (+X local = traseira)
			Optional = true,
			Bob = 0.35, -- sobe-e-desce (studs em escala 1)
			BobSpeed = 3, -- rad/s
			Spin = 1.5, -- giro em volta do eixo da presa (rad/s)
		}),
	}),
})
