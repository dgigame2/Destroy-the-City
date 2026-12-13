--!strict
-- Redemoinho 3D do Maelstrom (client/City/SkillLooks, builders.Maelstrom). Só aparência: dano, alcance, duração e recarga ficam em SkillConfig.
-- V3 = assets/blender/Whirlpool_v3b.glb (Model 70906180908634; MeshId 110829995555122; textura embutida = Image 73790697838327);
-- mesma geometria do v3 (Whirlpool_v3.glb, Model 93206112385803), só a espuma interna mais fina.
-- V2 = Whirlpool_v2.glb (Model 130179636967512; MeshId 116934621242503; textura Image 97011524312756), funil fundo, só de reserva.

return table.freeze({
	-- malhas em ordem de preferência: vale a primeira que existir em ReplicatedStorage.Assets (assets/malhas.luau); nenhuma = visual antigo
	Models = table.freeze({
		-- disco raso: base plana em Y=0 (origem), topo de 0,15 a ~1,04, lábio fino até 0 na borda
		table.freeze({
			Mesh = "M_WhirlpoolV3",
			Texture = "rbxassetid://73790697838327", -- v3b (era 86011403032058 do v3)
			MeshWidth = 42.07, -- diâmetro da malha original (X), studs: escala horizontal = raio x 2 / MeshWidth
			BoxOffset = table.freeze({ -0.009, 0.521, 0.8 }), -- centro da caixa em relação à origem (Y para cima, medido no import)
			DepthScale = 1, -- escala vertical extra (1 = altura original, ~1 stud)
			Gap = 0.05, -- studs da BASE (origem) até o chão
		}),
		-- funil fundo (borda em Y=0, fundo -4,4): sem buraco no chão fica enterrado, então achatado
		table.freeze({
			Mesh = "M_WhirlpoolV2",
			Texture = "rbxassetid://97011524312756",
			MeshWidth = 42,
			BoxOffset = table.freeze({ 1.064, -1.608, 0.118 }),
			DepthScale = 0.12,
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
	-- anel baixo de espuma na borda, esconde a junção disco/chão (peças brancas rente ao chão)
	Ring = table.freeze({
		Count = 22, -- peças (Low: LowCount)
		LowCount = 10,
		Radius = 0.97, -- x raio da zona
		Size = 1.3, -- studs, diâmetro médio (varia 0,7x a 1,3x)
		Height = 0.25, -- studs acima do chão (o lábio do disco v3 é fino, ~0 na borda)
		Spin = -0.5, -- rad/s (parado com movimento reduzido); sinal invertido junto com SpinSpeed
		Transparency = 0, -- opaco
		Color = table.freeze({ 240, 252, 255 }),
	}),
	-- sem brilho do sol: material sem especular, Reflectance 0, sem sombra (valores para o disco e para as bolas do anel)
	Material = "Fabric", -- nome de Enum.Material; se ainda brilhar ao sol, tente "Sand" ou "Concrete"
	Reflectance = 0,
	-- o que o Maelstrom derruba é SUGADO para o centro dele com a animação de engolir do tornado (WreckConfig.Swallow: tempos, voltas,
	-- encolher), no sentido do giro do disco (SpinSpeed); só muda a subida, menor porque o disco é baixo
	Suck = table.freeze({
		Rise = 0.1, -- sobe Rise x raio do redemoinho (o tornado usa 1,6 x o raio dele)
	}),
	SpinSpeed = -1.6, -- rad/s em volta do eixo vertical (sinal invertido em 13/12; positivo = sentido anterior)
	ReducedMotionSpin = 0.4, -- fração da velocidade com "reduzir movimento" ligado
	FadeIn = 0.12, -- fração da duração do ataque para aparecer (só tamanho, sem mexer na transparência)
	FadeOut = 0.2, -- fração final para sumir (só tamanho)
	StartScale = 0.3, -- tamanho inicial/final (fração) do fade
	Transparency = 0, -- 0 = 100% opaco o tempo todo
})
