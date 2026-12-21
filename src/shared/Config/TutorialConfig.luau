--!strict
-- Tutorial do core loop (destrua -> encha a barra -> EVOLVE) e dica de "parado". Textos e números do TutorialClient.
-- A lógica dos passos está em Logic/Tutorial.luau (pura, testada).

local WindConfig = if script then require(script.Parent.WindConfig) else require("./WindConfig")

return table.freeze({
	-- o tutorial (sem UIs avançadas) vai até este nível; aí as UIs voltam uma a uma e o save marca "feito"
	RevealLevel = 4,
	-- um passo por vez, texto curto e grande
	Text = table.freeze({
		Leave = "FOLLOW THE ARROWS OUT!",
		Destroy = "DESTROY THE BUILDINGS!",
		Fill = "DESTROY OR GRAB ORBS!",
		Evolve = "CLICK TO EVOLVE!",
		Recap = "KEEP DESTROYING & GRABBING ORBS!",
		Pull = "CLICK TO PULL!",
		PullTouch = "TAP PULL TO ATTACK!",
		Skill = "USE YOUR SKILL!",
		SkillKey = "PRESS %s FOR SKILL",
		SkillTouch = "CLICK FOR SKILL",
		Rebirth = "REBIRTH!",
		Crate = "IN CRATES, USE BUY 1 WITH SCRAP!",
		Scrap = "DESTROY TO EARN SCRAP!",
		Equip = "SELECT AN OBJECT TO EQUIP!",
		HintOrb = "GRAB A WIND ORB!",
		HintBuilding = "DESTROY A BUILDING!",
		GrabOrb = "GRAB THE ORB!",
		GrabBuffOrb = "GRAB THE ORB FOR BUFFS",
		OrbBonus = "+XP BONUS!",
		BuffBonus = "BOOST ACTIVE!",
	}),
	-- ataque de clique (PULL) tem nível mínimo; a dica de skill exige contato contínuo
	PullLevel = 2,
	SkillContactSeconds = 1,
	-- dica quando parado: segundos sem mover nem destruir, e até que nível ela aparece
	StillSeconds = 8,
	HintMaxLevel = 3,
	SkillMaxLevel = 4,
	SkillHintSeconds = 12,
	MilestoneHintSeconds = 6,
	-- REBIRTH! com foco: segundos que o aviso fica (o foco em si some antes, em Focus.Timeout)
	RebirthHintSeconds = 10,
	-- nesta distância (studs) uma orb ganha da construção mais perto (orb é XP mais rápido)
	OrbPreferRatio = 0.6,
	-- micro tutorial de orb: nos primeiros níveis, orb (XP ou buff) até Radius studs = dica de coleta, 1 vez por tipo
	OrbTip = table.freeze({
		MaxLevel = 3,
		Radius = 70,
		Seconds = 10, -- desiste depois disso (não prende o jogador)
		Reach = 25, -- orb sumiu até raio do tornado + Reach = foi ele que pegou
	}),
	-- depois de chegar ao RevealLevel: o resumo fica tanto tempo e as UIs voltam uma a uma (segundos desde o fim do resumo)
	RecapSeconds = 4,
	-- o que some no tutorial e volta nesta ordem: Gui = ScreenGui na PlayerGui; Child = só aquele filho (achado por nome)
	Reveal = table.freeze({
		table.freeze({ Key = "Objects", At = 0, Gui = "WindObjects" }),
		table.freeze({ Key = "Shop", At = 1.2, Gui = "MenuButtons", Child = "SHOP" }),
		table.freeze({ Key = "Index", At = 2.2, Gui = "MenuButtons", Child = "INDEX" }),
		table.freeze({ Key = "Settings", At = 3.2, Gui = "MenuButtons", Child = "SETTINGS" }),
		table.freeze({ Key = "Skip", At = 4.2, Gui = "TornadoHud", Child = "SkipEvolveBox" }),
		table.freeze({ Key = "Quests", At = 4.7, Gui = "QuestHud" }),
		table.freeze({ Key = "Starter", At = 5.7, Gui = "StarterHud" }),
	}),
	-- apresentação curta depois de um rebirth (só na hora que ele acontece, um sistema por vez, com FOCO no botão).
	-- Objects/Crates/Scrap e o painel de Quests abrem no rebirth WindConfig.UnlockRebirths (QuestHud só mostra depois
	-- do 1º rebirth); Gears no WindConfig.GearsUnlock. Some ao abrir um menu ou depois de Seconds.
	Intros = table.freeze({
		table.freeze({
			Key = "Objects",
			Rebirth = WindConfig.UnlockRebirths,
			Text = "OPEN OBJECTS!",
			Gui = "WindObjects",
			Child = "OpenObjects",
		}),
		table.freeze({
			Key = "Quests",
			Rebirth = WindConfig.UnlockRebirths,
			Text = "QUESTS GIVE SCRAP!",
			Gui = "QuestHud",
			Child = "Toggle",
		}),
		table.freeze({
			Key = "Gears",
			Rebirth = WindConfig.GearsUnlock,
			Text = "GEARS UPGRADE OBJECTS!",
			Gui = "WindObjects",
			Child = "OpenObjects",
		}),
	}),
	IntroSeconds = 8,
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
		Color = { 255, 226, 90 }, -- RGB; o cliente converte (Config roda no Lune, sem Color3)
		Fade = 0.2,
	}),
	-- seta no mundo + disco no chão (construção) ou contorno (orb)
	Marker = table.freeze({
		Color = { 255, 226, 90 }, -- RGB; o cliente converte (Config roda no Lune, sem Color3)
		ArrowSize = 120, -- px (BillboardGui, tamanho fixo na tela)
		Height = 30, -- studs acima do chão da construção
		Bob = 4, -- studs que a seta sobe e desce
		BobSpeed = 6,
		Disc = 40, -- diâmetro do disco no chão
		-- topo do disco acima do chão da construção: cobre o que há de mais alto no piso (divisor de avenida 0.6, avenida 0.5)
		DiscTop = 0.9,
		DiscThick = 0.3,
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

		Tries = 40, -- limite para o tutorial antigo fora do Breeze inicial
		Structures = table.freeze({ Doghouse = true, Gazebo = true, Playground = true, GuardBooth = true }),
		FallbackAnchors = 128, -- teto somente se nao sobrar nenhuma estrutura
		ClusterRadius = 48, -- roughly two seconds of Breeze walking
		RouteStep = 2, -- shorter than one terrain cell
	}),
	-- pulso leve do botão EVOLVE quando a barra enche
	Pulse = table.freeze({ Scale = 1.06, Seconds = 0.5 }),
})
