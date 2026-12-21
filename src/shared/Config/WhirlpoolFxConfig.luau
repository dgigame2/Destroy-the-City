--!strict
-- Redemoinho 3D do Maelstrom (client/City/SkillLooks, builders.Maelstrom). Só aparência: dano, alcance, duração e recarga ficam em SkillConfig.
-- V3 = assets/blender/Whirlpool_v3b.glb (Model 70906180908634; MeshId 110829995555122; textura embutida = Image 73790697838327);
-- mesma geometria do v3 (Whirlpool_v3.glb, Model 93206112385803), só a espuma interna mais fina.
-- V2 = Whirlpool_v2.glb (Model 130179636967512; MeshId 116934621242503; textura Image 97011524312756), funil fundo, só de reserva.

return table.freeze({
	-- malhas em ordem de preferência: vale a primeira que existir em ReplicatedStorage.Assets (assets/malhas.luau); nenhuma = visual antigo
	Models = table.freeze({
		table.freeze({
			Mesh = "Whirlpool_V4",
			Texture = "rbxassetid://90482551696456",
			MeshWidth = 42.64714,
			BoxOffset = table.freeze({ 0.136584, 1.502398, 0.805235 }),
			DepthScale = 1,
			HeightAtCenter = 0.15,
			Relief = 2.55,
			Gap = 0.05,
		}),
		-- disco raso: base plana em Y=0 (origem), topo de 0,15 a ~1,04, lábio fino até 0 na borda
		table.freeze({
			Mesh = "M_WhirlpoolV3",
			Texture = "rbxassetid://73790697838327", -- v3b (era 86011403032058 do v3)
			MeshWidth = 42.07, -- diâmetro da malha original (X), studs: escala horizontal = raio x 2 / MeshWidth
			BoxOffset = table.freeze({ -0.009, 0.521, 0.8 }), -- centro da caixa em relação à origem (Y para cima, medido no import)
			DepthScale = 2.7, -- v3b tem ~1 stud de relevo original: excava visualmente sem cortar o piso
			HeightAtCenter = 0.15,
			Relief = 2.1,
			Gap = 0.05, -- studs da BASE (origem) até o chão
		}),
		-- funil fundo (borda em Y=0, fundo -4,4): sem buraco no chão fica enterrado, então achatado
		table.freeze({
			Mesh = "M_WhirlpoolV2",
			Texture = "rbxassetid://97011524312756",
			MeshWidth = 42,
			BoxOffset = table.freeze({ 1.064, -1.608, 0.118 }),
			DepthScale = 0.12,
			HeightAtCenter = 0,
			Relief = 0.45,
			Gap = 0.07, -- studs da borda até o chão
		}),
	}),
	BaseRotationDeg = table.freeze({ 0, 0, 0 }), -- giro base se o import vier deitado/virado errado (graus X, Y, Z)
	-- buraco no chão (client/City/GroundHoleFx): reprovado em 13/12, desligado; o código fica para o caso de querer de novo
	Ground = table.freeze({
		Enabled = false,
		Radius = 0.95, -- x raio do redemoinho
		Strips = 24, -- faixas para aproximar o círculo (por placa que cruza o diâmetro inteiro)
		MaxSlabs = 16, -- teto de placas cortadas por redemoinho
		TopBelow = 3, -- só placas cujo topo está até 3 studs abaixo do chão...
		TopAbove = 1.5, -- ...ou 1,5 acima (tira montanha, nuvem, mar)
		ExcludeNames = table.freeze({ "Sea", "Foam", "Cloud", "Mountain", "Islet", "Meadow", "Water" }),
	}),
	-- Espuma fina, dividida em dois braços. A emenda recebe só faixas baixas e descontínuas.
	Ring = table.freeze({
		Count = 9, -- por braço
		LowCount = 5,
		DrainSpeed = 0.56,
		InnerRadius = 0.12,
		Radius = 0.99,
		Turn = 5.1,
		Length = 2.5,
		Taper = 0.86,
		Width = 0.85,
		Height = 0.21,
		Transparency = 0.16,
		Color = table.freeze({ 226, 248, 255 }),
	}),
	Edge = table.freeze({
		Count = 11,
		LowCount = 6,
		Length = 0.17, -- x raio da zona
		Width = 0.042,
		Height = 0.10, -- studs
		Transparency = 0.41,
		Near = table.freeze({ 74, 176, 202 }),
		Foam = table.freeze({ 158, 220, 231 }),
	}),
	Fallback = table.freeze({
		Outside = table.freeze({ 42, 145, 185 }),
		Inside = table.freeze({ 10, 54, 93 }),
		Center = table.freeze({ 5, 21, 41 }),
	}),
	-- sem brilho do sol: material sem especular, Reflectance 0, sem sombra (valores para o disco e para as bolas do anel)
	Material = "Fabric", -- nome de Enum.Material; se ainda brilhar ao sol, tente "Sand" ou "Concrete"
	Reflectance = 0,
	-- o que o Maelstrom derruba é SUGADO para o centro dele com a animação de engolir do tornado (WreckConfig.Swallow: tempos, voltas,
	-- encolher), no sentido do giro do disco (SpinSpeed); só muda a subida, menor porque o disco é baixo
	Suck = table.freeze({
		Rise = 0.038,
		Sink = 0.27,
		SinkAt = 0.57,
		MaxDip = 24,
		Bank = 17,
	}),
	SpinSpeed = -1.6, -- rad/s em volta do eixo vertical (sinal invertido em 13/12; positivo = sentido anterior)
	ReducedMotionSpin = 0.4, -- fração da velocidade com "reduzir movimento" ligado
	FadeIn = 0.09, -- fração da duração para abrir
	FadeOut = 0.24, -- fração final para escoar
	StartScale = 0.2,
	Transparency = 0.03,
})
