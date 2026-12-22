--!strict
-- Tutorial do core loop (destrua -> encha a barra -> EVOLVE) e dica de "parado". Textos e números do TutorialClient.
-- A lógica dos passos está em Logic/Tutorial.luau (pura, testada).

return table.freeze({
	-- o tutorial (sem UIs avançadas) vai até este nível; aí as UIs voltam uma a uma e o save marca "feito"
	RevealLevel = 4,
	-- um passo por vez, texto curto e grande
	Text = table.freeze({
		Leave = "LEAVE THE SAFE ZONE: FOLLOW THE ARROW",
		Destroy = "MOVE INTO THE BUILDING WITH THE ARROW",
		DestroyKeys = "WASD: MOVE INTO THE GLOWING BUILDING",
		DestroyTouch = "DRAG THE STICK TO THE GLOWING BUILDING",
		Destroyed = "DESTROYED! BUILDINGS GIVE YOU XP",
		FindBuilding = "LOOK FOR A SMALL BUILDING",
		Fill = "BREAK GLOWING BUILDINGS TO FILL YOUR BAR",
		Evolve = "PRESS %s OR CLICK EVOLVE",
		Recap = "GLOWING BUILDINGS = YOU CAN BREAK THEM",
		Pull = "HOLD LEFT CLICK, THEN RELEASE TO PULL",
		PullTouch = "HOLD PULL, THEN RELEASE",
		Skill = "USE YOUR SKILL!",
		SkillKey = "PRESS %s FOR SKILL",
		SkillTouch = "TAP SKILL",
		EvolveTouch = "TAP EVOLVE",
		EvolveOther = "SELECT EVOLVE",
		RebirthTouch = "TAP REBIRTH",
		RebirthOther = "SELECT REBIRTH",
		CoreComplete = "BASICS COMPLETE!",
		RebirthGoal = "REACH LEVEL %d TO UNLOCK REBIRTH", -- nível máximo sem rebirth (TornadoConfig.MaxLevels)
		RebirthNews = "REBIRTH AT LEVEL %d UNLOCKS %s", -- na última forma antes do 1º rebirth: nível e nome da próxima forma
		Rebirth = "PRESS %s OR CLICK REBIRTH",
		HintBuilding = "BREAK THE BUILDING WITH THE ARROW",
	}),
	-- aviso curto no banner (1ª destruição, efeito da orb que acabou de pegar), em segundos
	NoteSeconds = 2.5,
	-- ataque de clique (PULL) tem nível mínimo; a dica de skill exige contato contínuo
	PullLevel = 2,
	SkillContactSeconds = 1,
	-- dica quando parado: segundos sem mover nem destruir, e até que nível ela aparece
	StillSeconds = 8,
	HintMaxLevel = 3,
	SkillMaxLevel = 4,
	SkillHintSeconds = 12,
	MilestoneHintSeconds = 6,
	RebirthNewsDelay = 6, -- o aviso RebirthNews espera a tela NEW LEVEL! sair
	-- REBIRTH! com foco: segundos que o aviso fica (o foco em si some antes, em Focus.Timeout)
	RebirthHintSeconds = 10,
	-- nesta distância (studs) uma orb ganha da construção mais perto (orb é XP mais rápido)
	OrbPreferRatio = 0.6,
	-- micro tutorial de orb: nos primeiros níveis, orb até Radius studs = seta + o que ela faz (Tutorial.orbText), 1 vez
	-- por tipo de OrbConfig.Tiers
	OrbTip = table.freeze({
		MaxLevel = 3,
		Radius = 70,
		Seconds = 10, -- desiste depois disso (não prende o jogador)
	}),
	-- depois de chegar ao RevealLevel: o resumo fica tanto tempo e as UIs voltam uma a uma (segundos desde o fim do resumo)
	RecapSeconds = 4,
	CompleteSeconds = 3,
	-- construções que o jogador já consegue quebrar no nível atual: brilho em TODAS até Radius studs (LowRadius no tier
	-- Low) + seta na 1ª. Um Highlight só, num Model que agrupa todas (o Roblox aceita 31 Highlights no total)
	TargetCue = table.freeze({
		Radius = 320, -- = Near do tier High: além disso o modelo nem está montado
		LowRadius = 140,
		GuideRadius = 128, -- a seta procura aqui primeiro
		FarRadius = 512, -- nada em GuideRadius (ex.: dentro da SAFE ZONE): a seta procura até aqui
		Every = 0.4,
		OutlineAlpha = 0,
		FillAlpha = 0.65,
		FarmFillAlpha = 0.88, -- depois do tutorial, só no local recomendado: brilho mais leve
	}),
	-- local recomendado para o nível (Logic/FarmSpot): onde o jogador nasce e, depois do tutorial, brilho e seta até lá
	Farm = table.freeze({
		Cell = 128, -- studs: a seta vai para o quadrado com mais construções da região
		Exclude = table.freeze({ Plaza = true }), -- em volta da SAFE ZONE
	}),
	-- fim do resumo = BASICS COMPLETE! (REWARDS aparece); só daí em diante as outras UIs entram, uma a uma
	RevealDone = 0,
	-- no tutorial só ficam: barra do tornado (XP/nível/EVOLVE), HP, skill, ataque, buffs ativos e o local do jogador.
	-- Quem tem regra própria de aparecer (oferta, kill feed, avisos...) olha o atributo RewardsConfig.TutorialFlag.
	-- o que some no tutorial e volta nesta ordem: Gui = ScreenGui na PlayerGui; Child = só aquele filho (achado por nome)
	Reveal = table.freeze({
		table.freeze({ Key = "Menu", At = 0, Gui = "MenuButtons" }), -- a tela toda (inclui a FREE SKIN)
		table.freeze({ Key = "Objects", At = 0.6, Gui = "WindObjects", Child = "OpenObjects" }), -- o local fica à vista
		table.freeze({ Key = "Index", At = 1.5, Gui = "MenuButtons", Child = "INDEX" }),
		table.freeze({ Key = "Settings", At = 2.5, Gui = "MenuButtons", Child = "SETTINGS" }),
		table.freeze({ Key = "Shop", At = 5.8, Gui = "MenuButtons", Child = "SHOP" }),
		table.freeze({ Key = "Skip", At = 12.8, Gui = "TornadoHud", Child = "SkipEvolveBox" }),
		table.freeze({ Key = "Quests", At = 13.3, Gui = "QuestHud" }), -- no rebirth 0 o painel fica vazio
		table.freeze({ Key = "Starter", At = 20.8, Gui = "StarterHud" }),
	}),
	-- FOCO: mundo cinza e desfocado + resto da UI escurecido em volta do botão + seta grande quicando
	Focus = table.freeze({
		DisplayOrder = 15, -- acima do HUD (<= 6), abaixo das janelas (Menus 20)
		Dim = 0.45, -- transparência das faixas pretas
		Blur = 10,
		Saturation = -0.75,
		Brightness = -0.08,
		Fade = 0.25,
		Timeout = 10, -- segundos no mesmo alvo: depois o foco some (aviso e pulso continuam)
		Pad = 10, -- folga em volta do alvo (px)
		Arrow = 84, -- px de design (escala pelo viewport)
		CaptionW = 420,
		CaptionH = 54,
		Gap = 6,
		Bob = 12, -- px que a seta vai e volta
		BobSpeed = 7,
		MinScale = 0.55,
		MaxScale = 1.2,
		Color = { 255, 226, 90 }, -- RGB
	}),
	-- andar menos que isto (studs) a cada amostra = parado
	MoveMin = 1.5,
	-- banner (px de design; escala pelo viewport, nunca abaixo de MinScale: texto 34 * 0.45 = 15 px)
	Banner = table.freeze({
		W = 600,
		H = 66,
		TextSize = 34,
		MinScale = 0.45,
		MaxScale = 1.25,
		Gap = 8,
		Pad = 8, -- folga em volta do analógico e do pulo
		-- botões que o banner não cobre: ele encolhe até caber entre eles
		Avoid = table.freeze({
			table.freeze({ Gui = "MenuButtons", Child = "SHOP" }),
			table.freeze({ Gui = "MenuButtons", Child = "FreeSkin" }),
			table.freeze({ Gui = "TornadoHud", Child = "SkipEvolveBox" }),
			table.freeze({ Gui = "StarterHud", Child = "StarterButton" }),
			table.freeze({ Gui = "BuffHud", Child = "Offer" }),
			table.freeze({ Gui = "WindObjects", Child = "Region" }),
		}),
		Color = { 255, 226, 90 }, -- RGB; o cliente converte (Config roda no Lune, sem Color3)
		Fade = 0.2,
	}),
	-- seta no mundo e contorno nas orbs
	Marker = table.freeze({
		Color = { 255, 226, 90 }, -- RGB; o cliente converte (Config roda no Lune, sem Color3)
		ArrowSize = 86, -- px (BillboardGui, tamanho fixo na tela)
		RoofGap = 8, -- studs da ponta da seta acima do topo real da construção (altura do modelo)
		OrbHeight = 12, -- studs acima da orb
		Bob = 1.5, -- studs que a seta sobe e desce
		BobSpeed = 6,
		Search = 0.5, -- segundos entre buscas do alvo mais perto
		Edge = 84, -- seta presa na borda da tela quando o alvo está fora dela (px)
		EdgeMargin = 44,
		-- só abaixo desta fração da altura a seta de borda NÃO anda (não cobre o analógico/pulo): ela fica acima
		EdgeBottom = 0.45,
	}),
	-- setas no chão até a 1ª construção (FirstGuide)
	Guide = table.freeze({
		Size = 7, -- studs de cada seta
		Spacing = 12,
		MaxArrows = 8,
		Speed = 14, -- studs/s que as setas andam
	}),

	-- Breeze inicial: prioriza grupos de estruturas pequenas que recebem dano integral.
	Spawn = table.freeze({
		Clear = 8, -- raio livre (studs) em volta do ponto: nenhuma construção viva encosta
		Gap = 10, -- distância extra entre a caixa da construção e o ponto

		Structures = table.freeze({ Doghouse = true, Gazebo = true, Playground = true, GuardBooth = true }),
		FallbackAnchors = 128, -- teto somente se nao sobrar nenhuma estrutura
		ClusterRadius = 48, -- roughly two seconds of Breeze walking
		RouteStep = 2, -- shorter than one terrain cell
	}),
	-- pulso leve do botão EVOLVE quando a barra enche
	Pulse = table.freeze({ Scale = 1.06, Seconds = 0.5 }),
})
