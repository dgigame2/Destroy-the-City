--!strict
-- Tutorial do core loop (destrua -> encha a barra -> EVOLVE) e dica de "parado". Textos e números do TutorialClient.
-- A lógica dos passos está em Logic/Tutorial.luau (pura, testada).

local REBIRTH = math.huge -- "nível" das telas que só voltam depois do 1º rebirth

return table.freeze({
	-- vai junto das métricas (server/Analytics): suba ao mudar passos ou textos, para comparar as versões
	Version = 3,
	-- o tutorial (sem UIs avançadas) vai até este nível; aí as UIs voltam uma a uma e o save marca "feito"
	RevealLevel = 4,
	-- um passo por vez: desenho grande e uma ou duas palavras (26/12); o desenho sai do TutorialClient
	Text = table.freeze({
		Fill = "SMASH TO EVOLVE!",
		Evolve = "PRESS %s!",
		EvolvePad = "PRESS %s!",
		Pull = "HOLD",
		PullKey = "HOLD %s", -- controle, ou outra tecla escolhida no Settings
		Release = "RELEASE",
		PullTouch = "HOLD",
		PullRemind = "YOU CAN HOLD TO PULL", -- lembrete (28/12): só o texto, sem seta nem foco
		SkillKey = "PRESS %s!",
		SkillTouch = "TAP!",
		ObjectSkill = "SOME OBJECTS HAVE SKILLS!\n", -- 30/12: aviso simples (sem escurecer nem mostrar o alcance)
		EvolveTouch = "TAP!",
		RebirthTouch = "TAP REBIRTH!",
		RebirthPad = "PRESS %s!",
		CoreComplete = "BASICS COMPLETE",
		RebirthGoal = "LVL %d: REBIRTH!", -- nível máximo sem rebirth (TornadoConfig.MaxLevels)
		Rebirth = "CLICK REBIRTH!",
	}),
	-- depois do 1º rebirth (client/City/RebirthGuide): %s = CLICK, TAP ou PRESS
	After = table.freeze({
		Objects = "%s OBJECTS",
		Equip = "%s TO EQUIP",
		Crates = "%s CRATES",
		Buy = "%s: FIRST CRATE!",
		See = "", -- só a seta: o botão já diz o que faz e o prêmio fica à vista
		Inventory = "%s INVENTORY",
		EquipNow = "%s EQUIP!",
		EquipForUpgrade = "%s EQUIP!",
		Close = "DONE! %s X",
		-- 2º rebirth: GEARS UNLOCKED! (cartão), depois a seta até usar as primeiras
		GearsDelay = 2, -- segundos depois do rebirth
		Gears = "%s TO USE GEARS",
		PickObject = "%s YOUR OBJECT",
		Upgrade = "%s TO UPGRADE!",
		Stronger = "YOUR OBJECT IS\nNOW STRONGER!", -- primeiro isto, no cartão dele; só depois o X
		StrongerSeconds = 3,
		CloseGears = "%s X",
		RebirthConfirm = "", -- só anel e seta ao lado: o texto taparia os bônus da janela
		ScrapObjects = "%s OBJECTS", -- já dá para comprar a 1ª caixa com Scrap
		NewCrate = "NEW CRATE!",
		NewCrateTab = "%s CRATES",
		NewCrateBuy = "%s BUY 1!",
		-- comprou a 1ª caixa com Scrap: onde os objetos ficam (não manda equipar), depois o X
		EquipHere = "YOU CAN EQUIP\nOBJECTS HERE!",
		EquipHereSeconds = 4,
		CloseNew = "DONE! %s X",
		-- lembrete, uma vez por sessão, enquanto tiver poucos objetos: já dá para comprar outra caixa
		CrateAgain = "GET ANOTHER OBJECT!",
		CrateAgainAfter = 90, -- segundos de jogo depois da 1ª compra (ou de entrar)
		CrateAgainOwned = 5, -- com tantos objetos ele já aprendeu (o dragão grátis conta)
		NewCrateSeconds = 8, -- per navigation step, at most three steps
		NewCrateCooldown = 30, -- avoid another crate hint immediately after dismissing one
		TouchArrowOnly = table.freeze({ EquipNow = true, EquipForUpgrade = true, Buy = true }), -- celular: só seta e contorno
		LeftMenu = table.freeze({
			Objects = true,
			Equip = true,
			Gears = true,
			NewCrate = true,
			CrateAgain = true,
			ScrapObjects = true,
		}), -- alvos no menu da esquerda
		RewardsQuiet = 6, -- segundos sem passo na tela para a janela REWARDS abrir sozinha depois do tutorial
		RewardsWait = 240, -- e no máximo isto
		Timeout = 20, -- segundos em cada passo antes de sair da frente
		Again = table.freeze({ Equip = 40, EquipNow = 8, ObjectSkill = 20 }), -- estes voltam depois de tantos segundos, até equipar
	}),
	-- aviso curto no banner (1ª destruição, efeito da orb que acabou de pegar), em segundos
	NoteSeconds = 2.5,
	-- ataque de clique (PULL) tem nível mínimo; a dica de skill exige contato contínuo
	PullLevel = 2, -- 30/12: uma lição por vez; no nível 1 só destruir e evoluir
	-- sem usar o PULL por Every segundos: um texto aparece por Seconds, até Uses usos nesta sessão (só antes do 1º rebirth)
	PullRemind = table.freeze({ Every = 45, Seconds = 7, Uses = 3 }),
	PullReach = 1.6, -- a dica do PULL só começa com um alvo quebrável a até tantos raios (ele alcança isso)
	HitSeconds = 1.5, -- construção perto levando dano há até tantos segundos = o jogador está quebrando algo
	SkillContactSeconds = 1,
	-- dica quando parado: segundos sem mover nem destruir, e até que nível ela aparece
	StillSeconds = 10,
	HintMaxLevel = 3,
	SkillLevel = 5, -- a skill do tornado é ensinada daqui até SkillMaxLevel: antes dos objetos (WindConfig.Gift)
	SkillMaxLevel = 7,
	ObjectSkillLevel = 9, -- a skill do objeto (G), um nível depois de ganhar o objeto
	ScrapLevel = 10, -- juntar Scrap e comprar a 1ª caixa com ele (Onboarding.scrapLesson)
	-- durante essa lição cada construção dá esta parte do preço da caixa, até o preço (Onboarding.lessonScrap): 4 construções, ~5 s.
	-- As outras quests ficam pausadas até ele comprar (server/RetentionService)
	ScrapLessonShare = 0.25,
	FirstEvolveSeconds = 6, -- 1º EVOLVE do jogador novo: o AUTO espera tanto tempo, com seta leve no botão; não clicou, evolui sozinho
	EvolveHints = 2, -- quantas vezes o tutorial manda clicar no EVOLVE; depois só o botão pulsa
	SkillHintSeconds = 9, -- menor que Focus.Timeout: a dica termina no foco, sem virar um segundo aviso
	SkillReach = 6, -- a dica de skill só começa com um alvo quebrável a até tantos raios (a rajada da Breeze passa disso)
	MilestoneHintSeconds = 6,
	RebirthRemind = 90, -- barra cheia para o rebirth: YOU CAN REBIRTH! na tela, de novo a cada tantos segundos
	RebirthHintDelay = 3.5, -- a seta espera esse aviso sair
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
		GuideRadius = 128, -- a seta procura aqui primeiro; casa só conta até aqui
		NotHouse = table.freeze({ Doghouse = true, Warehouse = true, Lighthouse = true }), -- têm "house" no nome
		FarRadius = 512, -- nada em GuideRadius (ex.: dentro da SAFE ZONE): a seta procura até aqui
		Every = 0.4,
		PropRadius = 130, -- cerca, placa, arbusto, carro...: são muitos, só os de perto ganham contorno
		DoneRadius = 130, -- depois do tutorial: todas as que estão perto (27/12: sem pular nenhuma)
	}),
	-- local recomendado para o nível (Logic/FarmSpot): onde o jogador nasce e, depois do tutorial, brilho e seta até lá
	Farm = table.freeze({
		Cell = 128, -- studs: a seta vai para o quadrado com mais construções da região
		Exclude = table.freeze({ Plaza = true }), -- em volta da SAFE ZONE
		-- destino longe: a seta nunca aponta para lá direto; vai de construção em construção, no máximo a tantos studs
		Step = 90,
		StepRadii = 4, -- tornado grande: ou tantos raios dele
		Arrive = 15, -- trecho vazio: ponto no chão que troca quando o jogador chega a tantos studs
	}),
	-- depois do tutorial não há guia fixo: parado tantos segundos (sem andar nem ganhar XP), só a seta grande em cima de
	-- um alvo à vista (Storm Orb ou construção); some ao andar
	IdleSeconds = 15,
	-- tracejado no chão em volta da área que o nível quebra: a região do mapa ou, em SUBURBS (a cidade quase toda), o
	-- quarteirão com as construções até Radius studs do alvo
	Area = table.freeze({
		Radius = 90,
		Gap = 6, -- studs entre as construções e a linha
		Dash = 9,
		Space = 7,
		Width = 1.8,
		Max = 120, -- área grande: traços maiores, nunca mais que isto
	}),
	-- fim do resumo = BASICS COMPLETE! (REWARDS aparece); só daí em diante as outras UIs entram, uma a uma
	RevealDone = 0,
	-- no tutorial só ficam: barra do tornado (XP/nível/EVOLVE), HP, skill, ataque, buffs ativos, SKIP LVL e o local do jogador.
	-- Quem tem regra própria de aparecer (oferta, kill feed, avisos...) olha o atributo RewardsConfig.TutorialFlag.
	-- o que some no tutorial e volta nesta ordem: Gui = ScreenGui na PlayerGui; Child = só aquele filho (achado por nome).
	-- Level = nível em que volta: no RevealLevel (Dust Devil) só o menu curto e o SPRINT; o resto espera o 1º rebirth, também para
	-- quem sai e volta. At = segundos depois do resumo do RevealLevel.
	Reveal = table.freeze({
		table.freeze({ Key = "Menu", Level = 4, At = 0, Gui = "MenuButtons" }), -- SETTINGS, REWARDS, SHOP e FREE SKIN
		table.freeze({ Key = "Sprint", Level = 4, At = 0, Gui = "SprintHud" }), -- pedido 23/12: já no nível 4
		table.freeze({ Key = "Objects", Level = 8, At = 0, Gui = "WindObjects", Child = "OpenObjects" }), -- 27/12: nível do objeto de graça (WindConfig.Gift); o local fica à vista
		table.freeze({ Key = "Index", Level = 8, At = 0, Gui = "MenuButtons", Child = "INDEX" }), -- junto com OBJECTS
		table.freeze({ Key = "Top", Level = REBIRTH, At = 0, Gui = "QuestHud" }),
		table.freeze({ Key = "Starter", Level = REBIRTH, At = 0, Gui = "StarterHud" }),
		-- Own = quem mostra é o dono (só com oferta na hora); aqui só fica trancada antes do rebirth
	}),
	-- FOCO: anel no botão + seta grande quicando + texto (o resto escurece bem de leve)
	Focus = table.freeze({
		DisplayOrder = 15, -- acima do HUD (<= 6), abaixo das janelas (Menus 20)
		Dim = 0.8, -- transparência das faixas pretas (1 = sem escurecer)
		Timeout = 10, -- segundos no mesmo alvo: depois o foco some (aviso e pulso continuam)
		Pad = 4, -- folga em volta do alvo (px): maior cobria a linha da forma acima do EVOLVE
		Arrow = 84, -- px de design (escala pelo viewport)
		CaptionW = 420,
		CaptionH = 54,
		CaptionLine = 0.75, -- cada linha a mais aumenta a legenda nesta fração de CaptionH
		CaptionIcon = 1.1, -- lado do ícone ao lado da legenda, em alturas dela
		Gap = 6,
		Bob = 12, -- px que a seta vai e volta
		BobSpeed = 7,
		MinScale = 0.55,
		MaxScale = 1.2,
		Color = { 255, 226, 90 }, -- RGB
	}),
	-- andar menos que isto (studs) a cada amostra = parado
	MoveMin = 1.5,
	-- banner (px de design; escala pelo viewport, nunca abaixo de MinScale: texto 38 * 0.45 = 17 px)
	Banner = table.freeze({
		W = 460,
		H = 116, -- desenho em cima (Icon) e texto embaixo
		Icon = 74,
		TextSize = 38,
		MinScale = 0.45,
		MaxScale = 1.25,
		Gap = 8,
		Pad = 8, -- folga em volta do analógico e do pulo
		-- botões que o banner não cobre: ele encolhe até caber entre eles
		Avoid = table.freeze({
			table.freeze({ Gui = "MenuButtons", Child = "SHOP" }),
			table.freeze({ Gui = "MenuButtons", Child = "FreeSkin" }),
			table.freeze({ Gui = "TornadoHud", Child = "SkipEvolveBox" }),
			table.freeze({ Gui = "TornadoHud", Child = "EvolveSwitch" }),
			table.freeze({ Gui = "StarterHud", Child = "StarterButton" }),
			table.freeze({ Gui = "QuestHud", Child = "Panel" }),
			table.freeze({ Gui = "WindObjects", Child = "Region" }),
		}),
		Color = { 255, 226, 90 }, -- RGB; o cliente converte (Config roda no Lune, sem Color3)
		Fade = 0.2,
	}),
	-- seta no mundo e contorno nas orbs
	Marker = table.freeze({
		Color = { 255, 226, 90 }, -- RGB; o cliente converte (Config roda no Lune, sem Color3)
		ArrowColor = { 255, 205, 40 }, -- setas (chão, alvo, borda) e tracejado da área
		ArrowSize = 108, -- px (BillboardGui, tamanho fixo na tela; a arte tem brilho em volta)
		BuildingArrow = 64, -- px da seta em cima da construção (27/12: pequena, o contorno já marca o alvo)
		RoofGap = 1.5, -- studs da ponta da seta acima do topo real da construção (altura do modelo)
		OrbHeight = 7, -- studs da ponta da seta acima da orb
		Bob = 1.5, -- studs que a seta sobe e desce
		BobSpeed = 6,
		Search = 0.5, -- segundos entre buscas do alvo mais perto
		Edge = 84, -- seta presa na borda da tela quando o alvo está fora dela (px)
		EdgeMargin = 44,
		-- só abaixo desta fração da altura a seta de borda NÃO anda (não cobre o analógico/pulo): ela fica acima
		EdgeBottom = 0.45,
	}),
	-- setas no chão até o alvo (client/City/ArrowTrail)
	Guide = table.freeze({
		Lead = 0.5, -- a 1ª seta nasce a esta fração do raio (o pé do tornado é estreito: dá para ver)
		Size = 11, -- studs de cada seta (26/12: o dobro)
		Spacing = 9,
		MaxArrows = 14,
		ScaleRadius = 8, -- tornado com raio maior que este: setas crescem junto
		Drop = 2.5, -- studs abaixo do centro do personagem (chão)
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
