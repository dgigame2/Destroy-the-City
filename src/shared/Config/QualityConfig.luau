--!strict
-- Tiers de qualidade do cliente (AUDITORIA §8.4). Cada cliente escolhe o seu; o estado da cidade é o mesmo.
-- Auto: toque sem teclado -> Low; senão mede o FPS nos primeiros SampleSeconds e cai para Low se ficar abaixo
-- de LowFps. Orçamentos [ESTIMATIVA -> calibrar no benchmark do celular].
--   Particles: multiplicador das partículas dos efeitos (x a qualidade gráfica do Roblox)
--   Near/Mid: raio (studs, no plano) das faixas de LOD em volta do jogador. Near = modelo inteiro;
--             Mid = sem os detalhes pequenos; além = impostor (1 caixa por construção).
--   FlyingPieces: pedaços de destroço voando ao mesmo tempo; Collapses: desabamentos animados ao mesmo tempo
--   MaxOthers/OthersScale: efeitos dos golpes dos outros jogadores (teto e tamanho das partículas)
--   Persistent/BurnFoci: emissores LIGADOS (tornado, coluna de fogo, prédios queimando). No Low a soma fica
--   <= 9, dentro do teto de 12 emissores ativos da AUDITORIA §8.4 (os golpes usam só Emit, sem emissor ligado).

export type Tier = {
	Name: string,
	Particles: number,
	Near: number,
	Mid: number,
	FlyingPieces: number,
	Collapses: number,
	MaxOwn: number,
	MaxOthers: number,
	OthersScale: number,
	Dust: boolean, -- nuvem de poeira no desabamento
	Persistent: number, -- efeitos que duram (tornado, coluna de fogo) ao mesmo tempo
	BurnFoci: number, -- construções pegando fogo com chama visível ao mesmo tempo
	SwallowParts: number, -- partes de construções sendo engolidas ao mesmo tempo (ScaleTo+PivotTo por frame)
	Shadows: boolean, -- sombras do Lighting (medido: 95% dos triângulos e ~40% das draw calls da cena)
	Bloom: boolean, -- BloomEffect (passe de pós-processamento: cai no Low)
	SunRays: boolean, -- SunRaysEffect (idem; só High)
	-- fachada da caixa de longe, por distância da câmera (studs): completa até FacadeFull; some em FacadeFade studs
	-- para uma textura simples de janelas, que vale até FacadeSimple e some em mais FacadeFade (parede lisa)
	-- (High: math.huge = sempre completa)
	FacadeFull: number,
	FacadeFade: number,
	FacadeSimple: number,
}

local tiers: { [string]: Tier } = {
	Low = table.freeze({
		Name = "Low",
		Particles = 0.5,
		Near = 140,
		Mid = 280,
		FlyingPieces = 20,
		Collapses = 4,
		MaxOwn = 4,
		MaxOthers = 2,
		OthersScale = 0.4,
		Dust = false,
		Persistent = 3,
		BurnFoci = 6,
		SwallowParts = 60,
		Shadows = false,
		Bloom = false,
		SunRays = false,
		FacadeFull = 350,
		FacadeFade = 100,
		FacadeSimple = 650,
	}),
	Medium = table.freeze({
		Name = "Medium",
		Particles = 0.8,
		Near = 220,
		Mid = 420,
		FlyingPieces = 60,
		Collapses = 8,
		MaxOwn = 6,
		MaxOthers = 4,
		OthersScale = 0.6,
		Dust = true,
		Persistent = 6,
		BurnFoci = 16,
		SwallowParts = 110,
		Shadows = true,
		Bloom = true,
		SunRays = false,
		FacadeFull = 600,
		FacadeFade = 150,
		FacadeSimple = 1100,
	}),
	High = table.freeze({
		Name = "High",
		Particles = 1,
		Near = 320,
		Mid = 640,
		FlyingPieces = 120,
		Collapses = 14,
		MaxOwn = 8,
		MaxOthers = 6,
		OthersScale = 0.8,
		Dust = true,
		Persistent = 10,
		BurnFoci = 32,
		SwallowParts = 160,
		Shadows = true,
		Bloom = true,
		SunRays = true,
		FacadeFull = 900, -- perf 17/12: fachada completa (3 texturas por caixa) só até 900 studs; antes math.huge
		FacadeFade = 200,
		FacadeSimple = 1800,
	}),
}

return table.freeze({
	Tiers = table.freeze(tiers),
	Order = table.freeze({ "Low", "Medium", "High" }),
	Default = "High", -- PC sem medição ainda
	SampleSeconds = 15,
	SampleDelay = 5, -- segundos depois da cidade montada antes de medir (LOD ainda termina de montar)
	TrailMinEffects = 30, -- slider EFFECTS abaixo disso (%) desliga as trilhas (Trail) das skills e do tornado
	LowFps = 25, -- PC muito fraco: direto para Low
	MediumFps = 50, -- PC abaixo disso: Medium
	-- LOD
	ChunkSize = 128, -- studs [ESTIMATIVA, a calibrar]
	LodInterval = 0.5, -- segundos entre atualizações do LOD (não por frame)
	Hysteresis = 0.12, -- sair de uma faixa precisa de +12% de distância (sem troca seca indo e voltando)
	DetailVolume = 6, -- peças com volume até isso (studs³) são "detalhe" e somem na faixa Mid
	ChunksPerStep = 6, -- chunks trocados por atualização (espalha o custo de reparent)
	-- props de muitas peças viram 1 peça unida (client/City/MergedModels): a partir de MinParts peças,
	-- Variants versões de cor por modelo
	Merge = table.freeze({ MinParts = 10, Variants = 4 }),
	FallBudget = 0.003, -- segundos por quadro para desabamentos; o resto cai nos quadros seguintes
	-- caixa de longe: tamanho do quadriculado das janelas (laterais) e do telhado (topo), em studs
	Impostor = table.freeze({ WindowTile = 6, RoofTile = 8, WindowDarken = 0.45 }),
	-- Entrada no jogo: com a tela de carregamento na frente a montagem usa LoadBudget s por quadro (a tela ainda anima).
	-- Primeiro o que está até LoadRadius studs do jogador; aí já dá para andar (CLICK TO SKIP) e o resto vem depois.
	LoadBudget = 0.025,
	LoadRadius = 150, -- 24/12: era 400; andar é a prioridade, o resto monta depois
	BuildBudget = 0.004, -- segundos por quadro montando/desmontando modelos do LOD (o resto vai para o quadro seguinte)
})
