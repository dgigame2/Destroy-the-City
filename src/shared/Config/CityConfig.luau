--!strict
-- Medidas das cidades (Logic/CityGen e Logic/CityTerrain). Unidades em studs.
-- A cidade é uma grade de células quadradas; cada célula tem um tipo de chão (grama, rua, calçada, água...).
-- Camadas do chão: todas começam em 0 (topo da base) e terminam na altura do tipo. Nenhuma entra na outra.

local SlimTowerConfig = if script then require(script.Parent.SlimTowerConfig) else require("./SlimTowerConfig")

return table.freeze({
	-- Mudou as plantas/geração das cidades? Aumente ao mudar (marca a versão; hoje nada lê nem salva cidade, o progresso do jogador não é afetado).
	LayoutVersion = 18, -- 18: rede de ruas sem beco (CityGen.tidyStreets) + anel de avenida fora da praça segura; 17: praça raio 150
	-- Praça segura (Logic/SafePlaza + City/CityWorld): cúpula, anel no chão, placas, monumento e caminhos.
	SafeZoneArt = table.freeze({
		Height = 34, -- altura mínima da cúpula
		DomeRise = 1, -- altura da cúpula = raio da praça x isso (1 = meia esfera redonda; mais vira ovo)
		Edge = 0.6, -- espessura do anel neon
		Ring = 56, -- pedaços do anel
		SignWidth = 26,
		SignHeight = 7,
		SignLift = 9, -- placa por cima da entrada (o tornado passa embaixo)
		PathWidth = 20, -- caminhos em cruz do centro até as entradas
		MonumentHeight = 30,
	}),
	SafePlaza = table.freeze({
		Spawns = 8,
		SpawnRing = 0.45,
	}),
	AvenueArt = table.freeze({
		Corner = 22, -- comprimento cortado de cada lado do vertice, em studs
		Segments = 6,
		-- folgas acima da calçada: abaixo de ~0.1 a câmera longe pisca (meio-fio/avenida sobre grama e calçada)
		SurfaceLift = 0.1,
		BaseLift = 0.1,
		Thickness = 0.045,
		MarkLength = 6,
		MarkGap = 9,
		MarkWidth = 0.42,
		CurbWidth = 1.65,
		ProbeStep = 1.5, -- meia célula, também nas bocas oblíquas
		ShoulderProbe = 6,
		CollectorDash = 4,
	}),
	CellSize = 3, -- lado de cada célula da grade
	PlanUnit = 6, -- as plantas (CityPlans) são desenhadas em unidades de 6 studs
	WalkCells = 1, -- largura da calçada (em células) em volta das ruas

	-- Altura do topo de cada tipo de chão. Todas abaixo do degrau que o personagem sobe andando
	-- (MovementConfig.MaxStepHeight): na run não tem pulo.
	Heights = table.freeze({
		Lot = 0.05, -- grama dos terrenos (onde ficam casas, prédios e árvores)
		Wild = 0.05, -- margem natural antes do mar (sem ruas nem casas; árvores e moitas destrutíveis)
		Road = 0.15,
		Walk = 0.3, -- calçada
		Water = -0.6, -- rio, lago, porto: mais baixo que o chão (canal); dá para andar por cima
		Bank = 0.3, -- margem de pedra (cais) em volta da água
		Sand = 0.1,
		Plaza = 0.3,
		Asphalt = 0.12, -- estacionamentos, pátios
		Runway = 0.12, -- pista do aeroporto (fica vazia, com faixas)
		Sea = -1, -- mar (atrás das paredes da costa; a superfície de verdade vem do bioma, SeaLevel)
	}),
	SunkLayer = 0.4, -- espessura da lâmina de água do rio rebaixado (a terra para embaixo dela)
	LineTop = 0.25, -- faixas brancas apoiadas em cima da rua
	HillStep = 0.8, -- cada anel do morro sobe isso (menos que um degrau)
	HillRing = 4, -- largura de cada anel do morro (células)

	-- Xadrez do chão: tamanho dos quadrados em células, por tipo
	Checker = table.freeze({ Lot = 4, Wild = 4, Road = 8, Sand = 4, Plaza = 2, Runway = 12 }), -- Asphalt liso (sem xadrez): pátios e estacionamentos de uma cor só
	BigCheckerZone = 3, -- a partir desta zona os quadrados do xadrez dobram de tamanho
	-- Xadrez como TEXTURA (Etapa 2, otimização): cada área de um tipo vira 1 placa da 1ª cor e o 2º tom vem de
	-- uma imagem 2x2 branca semitransparente (icons/textures/Checker.png) no topo, tingida para dar a 2ª cor
	-- exata (Logic/CityTerrain.checkerTint). Corta ~42% das peças do chão. Os studs aparecem pelos 60% livres.
	-- Eixos da textura no topo da peça (a conferir no Studio: se o xadrez "quebrar" nas emendas entre placas,
	-- trocar FlipU/FlipV/SwapUV até casar).
	CheckerTexture = table.freeze({
		Enabled = true,
		Id = "rbxassetid://114739756585207",
		Alpha = 0.4, -- opacidade das casas tingidas na imagem (= 102/255)
		FlipU = false, -- U corre de X máximo para X mínimo
		FlipV = false, -- V corre de Z máximo para Z mínimo
		SwapUV = false, -- U corre no Z (e V no X)
	}),
	LineDash = 10, -- comprimento de cada faixa branca
	-- Pátio do aeroporto (Logic/CityTerrain.lines): linhas finas a cada Bay células (vaga em branco, taxiway em Color),
	-- só em trechos retos de pelo menos MinRun células, sem passar por construção.
	Apron = table.freeze({ Bay = 12, Width = 0.5, MinRun = 4, Color = { 236, 196, 70 } }),
	LineEvery = 24, -- distância entre faixas

	Gap = 2, -- espaço mínimo entre construções vizinhas (studs)
	FrontageTries = 6, -- quantos modelos tentar em cada frente de terreno
	LampEvery = 10, -- poste a cada tantas células de calçada
	FarLampCap = 5, -- etapas com construções desse tamanho para cima: poste com o dobro da distância
	TierSpan = 4, -- numa etapa de tamanho máximo N só aparecem coisas de tamanho N-4 para cima
	PropChance = 0.05, -- chance de outro objeto (lixeira, banco, hidrante...) numa célula de calçada

	BaseDepth = 18, -- espessura da terra embaixo do chão (aparece como beirada na costa)
	-- topo da terra fica FloorDepth abaixo de 0 e as placas de chão descem até ele: com a terra em 0 e a grama em
	-- 0.05, a câmera alta/longe perdia precisão de profundidade e o marrom piscava por cima do verde
	FloorDepth = 0.5,
	BaseCheckCells = 4, -- xadrez da terra (células)
	-- Mar (Logic/CityTerrain): a superfície vem do bioma (SeaLevel)
	ShallowCells = 6, -- água clara até tantas células da costa
	FoamHeight = 0.15, -- espuma colada na costa, por cima da água
	Harbor = table.freeze({ Lip = 0.16, Foam = 0.72, Lift = 0.035, Face = { 92, 99, 108 } }),
	-- Distância ao sul da grade, avanço das margens oeste/leste a partir da boca do porto e cor do mar.
	-- O último corte marca a margem oposta. A largura da boca vem da planta já escalada.
	GardenBay = {
		{ 0, 0, 0 },
		{ 92, 134, 48, { 46, 136, 222 } },
		{ 248, 206, 185, { 52, 141, 214 } },
		{ 450, 438, 246, { 62, 146, 208 } },
		{ 660, 505, 184, { 76, 152, 205 } },
		{ 865, 412, 302, { 91, 159, 204 } },
		{ 1090, 285, 162, { 109, 167, 204 } },
		{ 1220, 202, 28, { 126, 176, 205 } },
	},
	SeaSize = 12000, -- o mar vai até o horizonte (a névoa esconde a borda)
	SeaTile = 2000, -- maior lado de cada peça de mar (o Roblox limita a 2048)
	OuterSeaDepth = 4,
	-- Cenário fora da cidade (não é comível)
	Islets = 14,
	IsletSize = { 40, 110 }, -- studs
	IsletNear = 40, -- distância mínima da borda da grade
	IsletFar = 700,
	SeaDecorCount = 45, -- barcos / icebergs no mar de fora
	SeaDecorNear = 15,
	InnerDecorSpacing = 7, -- pedras/barcos no mar entre a costa e a borda da grade (células)
	InnerDecorMinCells = 4,
	InnerDecorChance = 0.35,
	WildChance = 0.05, -- árvores/moitas na margem natural (por célula; destrutíveis, contam na área)
	-- Vale (bioma Border = "Valley"): faixa de árvores -> colinas -> serras -> nuvens. Distâncias = da borda da grade.
	Valley = table.freeze({
		TreeGroups = 10, -- cada árvore são ~10 peças fixas (sem LOD): poucas e em grupos
		TreesPerGroup = { 3, 5 },
		GroupRadius = 30,
		TreeBand = { 6, 120 }, -- só parques perto: a cidade de fora (AtmosphereConfig.OuterCity) ocupa o resto
		Hills = table.freeze({
			Count = 34,
			Size = { 160, 360 },
			Band = { 1500, 2100 },
			Height = { 0.18, 0.34 },
			Levels = { 3, 4 },
			Taper = 0.5, -- base larga
			Colors = "Hill",
		}),
		Ranges = table.freeze({
			Count = 40,
			Size = { 380, 900 },
			Band = { 2100, 2900 },
			Height = { 0.35, 0.7 },
			Levels = { 4, 6 },
			Taper = 0.75,
			Colors = "Range",
		}),
		SnowAbove = 380, -- neve só nos picos mais altos
		Clouds = table.freeze({ Count = 18, Size = { 70, 180 }, Height = { 240, 460 }, Spread = 1800 }),
	}),
	Mountains = 18, -- montanhas no horizonte
	MountainSize = { 180, 420 },
	MountainNear = 650,
	MountainFar = 1500,

	-- Barreiras entre áreas da cidade (somem quando a área de antes é toda comida)
	BarrierHeight = 10, -- parte visível (campo de força)
	BarrierThickness = 0.6,
	CoastThickness = 20, -- parede invisível da costa (borda do mapa): 20 studs, só para o lado do mar
	ColliderHeight = 2000, -- parte invisível em cima: ninguém passa por cima
	SpawnsPerZone = 10,

	-- Progressão (Logic/ZoneBalance): cada etapa termina com tamanho para comer tudo da próxima, com folga
	-- Margin; MinGrowth = crescimento mínimo de uma etapa (fração). Cada área começa com coisas que você já
	-- come e termina com os marcos grandes dela (que você vê ao chegar, mas ainda não consegue comer).
	-- Tempo (ESTIMATIVA de varrer a área, ver ZoneBalance.sweepSeconds): total perto do Minutes da
	-- dificuldade (dentro de Tolerance), zonas parecidas entre si e a 1ª a mais curta.
	Progression = table.freeze({
		Margin = 1.06,
		MinGrowth = 0.15,
		SweepEfficiency = 0.4, -- ESTIMATIVA (curvas, voltas e desvios); conferir jogando
		Tolerance = 0.35,
	}),
	BuildYieldEvery = 300, -- peças criadas por frame ao montar o terreno

	-- Quadra do estádio (Logic/StadiumGrounds; bairros "Stadium" e "StadiumParking" do CityPlans). Em células
	-- (3 studs), medido na quadra real: não estica com a dificuldade.
	-- fonte -> torre fina depois do layout (Config/SlimTowerConfig): mesmas células, sem mexer no sorteio
	SlimSwap = SlimTowerConfig.Swap,
	MegaSwap = SlimTowerConfig.Mega,
	Rebuild = SlimTowerConfig.Rebuild,
	StadiumGrounds = table.freeze({
		StallWidth = 3, -- vaga: 9 x 12 studs
		StallDepth = 4,
		LaneWidth = 4, -- corredor entre as duas fileiras de vagas = largura da cancela (GateArm)
		Margin = 1, -- asfalto livre antes da 1ª vaga (oeste e norte)
		EntranceRoom = 4, -- asfalto sem vaga na ponta leste (guarita e entrada)
		Cars = 10, -- carros parados nas vagas (sorteadas)
		LineWidth = 0.4, -- faixa branca entre vagas (studs)
		FenceRun = 3, -- pedaço de grade (StadiumFence) = 3 células; sobra vira pilar (StadiumFencePost)
		FrontGap = 14, -- vão aberto da cerca na frente do estádio (42 studs), com um GatePillar em cada ponta
		Fountain = 5, -- fonte com bola (BallFountain), entre o estádio e a cerca da frente
		FlagOffset = 9, -- bandeiras dos dois lados, a tantas células do meio do estádio
		-- chão da quadra = calçada creme (Walk) + grama + asfalto, como na maquete (gramados emoldurados):
		-- faixa dentro da cerca (fileira da cerca + 2), anel largo em volta do estádio, caminho do vão até o
		-- estádio (largura do vão), ligação até o estacionamento, moldura do estacionamento, caminhos laterais
		-- e travessas de SidePath células (6 studs)
		Walkway = 3,
		StadiumRing = 4,
		LinkWidth = 6,
		SidePath = 2,
		PathStep = 3, -- nas beiras do caminho da frente, a cada 3 células: poste, banco, bandeira (repete)
		-- parque nos gramados, espalhado por igual: cada planta vai no ponto mais longe do que já tem
		LawnStep = 3, -- grade de pontos candidatos no gramado (9 studs)
		Benches = 12, -- bancos na beira da grama, virados para a calçada (cada um com lixeira na ponta, se der)
		Bins = 10, -- lixeiras ao todo (pontas dos bancos e esquinas dos caminhos)
		-- primeiro as grandes; Mix = sorteio do modelo em cada lugar (árvores do jardim da cidade)
		Lawn = table.freeze({
			-- partes: Pine 12, Tree 21, Oak 25, BentTree 30
			table.freeze({ Mix = table.freeze({ Pine = 4, Tree = 3, Oak = 2, BentTree = 2 }), Count = 11 }),
			table.freeze({ Template = "Flowers", Count = 8 }), -- 17 partes (o canteiro dos jardins)
			table.freeze({ Mix = table.freeze({ Bush = 2, WideBush = 1 }), Count = 6 }), -- 13 / 16
		}),
		Filler = table.freeze({ -- depois as baratas, tapando os buracos
			table.freeze({ Template = "Shrub", Count = 21 }), -- 3 partes
		}),
	}),
})
