--!strict
-- Medidas das interfaces, em pixels de um layout de referência 1280x720 (área abaixo da barra do Roblox).
-- Na tela real tudo é multiplicado por um UIScale (ver Logic/UiLayout).
-- Todo botão tem pelo menos 88 de altura: na menor escala (0.5) continua com 44px (tamanho do polegar).

return table.freeze({
	-- HUD igual ao mockup de 23/11 (peças em assets/ui/hud, geradas por gerar.py). Medidas em px do mockup
	-- (altura Ref); Style.hudScale converte para a tela.
	Hud = table.freeze({
		Ref = 1136,
		MinScale = 0.38, -- celular: HUD menor (pedido do usuário: poluía a tela); EVOLVE fica com ~31 x 157 px
		MaxScale = 1.3,
		XpScale = 0.8, -- painel de XP menor que o mockup (pedido do usuário: poluir menos a tela)
		-- círculos (emblema escuro): fundo, aro na cor da forma e miolo (frações do círculo). O aro pisca branco ao trocar de forma.
		Ring = table.freeze({
			Back = table.freeze({ 16, 26, 51 }),
			Inner = table.freeze({ 27, 42, 77 }),
			Locked = table.freeze({ 104, 118, 148 }), -- miolo claro: a silhueta preta precisa aparecer
			RimVivid = 1.4,
			RimSize = 0.93,
			InnerSize = 0.82,
			BurstSeconds = 0.8,
			Fit = 0.95, -- menor = tornado maior (o miolo corta o que passar)
			Spin = 0.35, -- voltas/s
			SpinHz = 24, -- vezes por s que o giro é desenhado (cada vez redesenha o ViewportFrame; 60 = todo frame)
			Ambient = 190, -- luz do tornado (255 estoura)
		}),
		W = 958,
		H = 191,
		Top = 16, -- px do mockup até o topo da TELA (faixa da barra do Roblox)
		TouchKey = table.freeze({ W = 70, H = 60 }),
		TopMinScale = 0.33, -- painel de XP na faixa de cima não encolhe além disto (texto de 34 px vira ~11 px)
		-- botões de toque (BLAST, SKILL): medidas em px para uma tela com o lado menor = Ref (iPhone 13, aprovado pelo
		-- usuário); em outro aparelho tudo multiplica por lado menor / Ref (mesma proporção da tela), entre Min e Max
		Touch = table.freeze({ Ref = 390, Min = 0.85, Max = 1.6 }), -- Max: no tablet (iPad 810) cresce menos (seria enorme)
		TouchHp = 0.75, -- a vida encolhe no toque (área do analógico)
	}),
	-- ícones novos (folhas do GPT + renders dos tornados, assets/ui/icons_novos e icons_tornado)
	Icons = table.freeze({
		StudTile = "rbxassetid://119754732289586",
		RebirthArrows = "rbxassetid://79061394684804",
		Rebirth = "rbxassetid://71170200905559",
		XpBoost = "rbxassetid://119333880129694",
		AttackMouse = "rbxassetid://72288662794938",
		Crown = "rbxassetid://122647533744052",
		Skull = "rbxassetid://95028054454745",
		Star = "rbxassetid://91745480744623",
		LockClosed = "rbxassetid://84918587332901",
	}),
	FormIcons = table.freeze({
		["Breeze"] = "rbxassetid://97251223284162",
		["Dust Devil"] = "rbxassetid://120583397381940",
		["Tornado"] = "rbxassetid://75887777372960",
		["Supertornado"] = "rbxassetid://120211454011730",
		["Hurricane"] = "rbxassetid://92652357150664",
		["Typhoon"] = "rbxassetid://109739443222651",
		["Firenado"] = "rbxassetid://101318367742758",
		["Void Storm"] = "rbxassetid://84958589380433",
		["Ash Twister"] = "rbxassetid://96167213735836",
		["Maelstrom"] = "rbxassetid://111046985083837",
		["Reefbreaker"] = "rbxassetid://71233407895015",
		["Twin Vortex"] = "rbxassetid://135095456193619",
		["Obsidian Fang"] = "rbxassetid://128027135569765",
		["Magma Titan"] = "rbxassetid://71143776256419",
	}),
	HudArt = table.freeze({
		Panel = "rbxassetid://115578309678110",
		RingLeft = "rbxassetid://108263855239503",
		RingRight = "rbxassetid://97923442195355",
		XpTrack = "rbxassetid://87259960699244",
		XpFill = "rbxassetid://136106324487930",
		HpTrack = "rbxassetid://91383017122424",
		HpFill = "rbxassetid://130873424649941",
		Evolve = "rbxassetid://130753846998458",
		KeyR = "rbxassetid://95854211948976",
		Plate = "rbxassetid://133994633437495",
		Key = "rbxassetid://111658632518800",
		Heart = "rbxassetid://139146450900812",
		Crosshair = "rbxassetid://138251780391330",
		Blast = "rbxassetid://105973224297751", -- tecla turquesa do BLAST de toque (gerar.py)
		BlastIcon = "rbxassetid://136733091025851",
		SkillIcon = "rbxassetid://121826756323885",
		Window = "rbxassetid://127237472141539",
		WindowTitle = "rbxassetid://126553752480222",
		WindowClose = "rbxassetid://78354882625589",
		RowPurple = "rbxassetid://114234416789974",
		RowCyan = "rbxassetid://135465091963320",
		RowRed = "rbxassetid://108791477376582",
		RowBlue = "rbxassetid://113494820052116",
	}),
	RebirthMenu = table.freeze({ W = 440, H = 373 }),
	DesignWidth = 1280,
	DesignHeight = 720,
	MinScale = 0.5,
	MaxScale = 3,
	MinTouch = 44,
	Margin = 16,
	TopbarInset = 58,
	Gap = 12,

	Currency = { W = 210, H = 56 }, -- dinheiro e gemas, empilhados no topo esquerdo
	IconButton = { W = 88, H = 88 }, -- coluna de atalhos (loja, roleta, recompensas, classes)
	IconCount = 2,
	-- Telas baixas (celulares deitados): atalhos em 2 colunas (SHOP e SPIN na primeira, GIFT e CLASS na segunda).
	-- Decide pela altura da área da interface, que não muda durante o jogo.
	CompactHeight = 500,
	Timer = { W = 270, H = 84 }, -- na run: "% EATEN", nome do mapa e barra de progresso
	TimerTop = 6, -- o relógio sobe para a faixa da barra do Roblox (centro, que fica livre): px do topo da tela
	Toast = { W = 900, H = 64, Y = 220 },
	Combo = { W = 320, H = 60 },

	-- Botões da run (embaixo, centralizados)
	UpgradesButton = { W = 260, H = 92 },
	LobbyButton = { W = 200, H = 88 },
	MatchScale = 0.85, -- UPGRADES e LOBBY um pouco menores que o resto do HUD (nunca abaixo de MinTouch)
	LeaveConfirmSeconds = 3, -- o botão LOBBY pede um segundo toque dentro desse tempo

	-- Janela padrão (loja, roleta, recompensas)
	Window = { W = 860, H = 520 }, -- cabe em celulares curtos (640x360) na escala mínima
	HeaderH = 92,
	CloseButton = { W = 88, H = 88 },
	Tab = { W = 180, H = 88 },
	TabCount = 3, -- ITEMS, CLASSES, ROBUX (upgrades têm janela própria na partida)
	UpgradeWindow = { W = 860, H = 430 },
	Card = { W = 190, H = 280 },
	CardButton = { H = 88 },

	DayTile = { W = 104, H = 150 },
	ClaimButton = { W = 360, H = 88 },
	WeeklyPanel = { W = 360, H = 200 },

	-- Janela CREATE PARTY (lobby): coluna da esquerda com mapa, dificuldade, tamanho e botões;
	-- coluna da direita com as runs salvas. Posições internas em Logic/UiLayout.partyWindow.
	PartyWindow = { W = 860, H = 520 },
	PartyColumn = 480,
	MapArrow = { W = 88, H = 100 },
	DifficultyButton = { W = 152, H = 88 },
	StepButton = { W = 88, H = 88 }, -- botões - e + do tamanho da party
	BackButton = { W = 180, H = 88 },
	CreateButton = { W = 288, H = 88 },
	SavedCard = { W = 300, H = 248 },
	TextRow = 28, -- linha de texto: 28 x escala mínima (0.5) = 14px, a fonte mínima
	TouchPad = 8, -- folga em volta do botão de pulo do celular (px)
	MinTextSize = 14, -- igual ao UITextSizeConstraint do Style ("No Tiny Text")
	WinnerBanner = { W = 1000, H = 160 }, -- vitória da run
	-- Áreas da cidade: aviso de FRENZY embaixo do progresso e a comemoração ao limpar uma área
	Frenzy = { W = 300, H = 56 },
	Celebration = { W = 820, H = 290 },
	RewardChip = { W = 240, H = 66 },
	ContinueButton = { W = 300, H = 88, Gap = 16 },
	-- hotbar dos elementos (client/City/ElementBar): coluna no canto direito, centralizada na altura
	-- (pedido do usuário, 18/11/2026). Ícone em cima, nome embaixo, número da tecla no canto.
	ElementButton = { W = 110, H = 110 },
	ElementCount = 3, -- = #ElementConfig.List (conferido no teste)
	ConfettiPieces = 60,
	-- PC (sem toque ou com teclado): HUD mais minimalista. O celular continua com o layout acima.
	Desktop = table.freeze({
		HudScale = 0.75, -- multiplica a escala do HUD (janelas não mudam)
		ElementButton = { W = 100, H = 100 },
	}),
	-- mini barra do nível embaixo de cada elemento, com "LV 3" escrito em cima (texto >= fonte mínima no celular)
	LevelBar = { H = 32, Gap = 4 },
	-- contratos da run (client/Controllers/ContractsController): painel no canto superior esquerdo, embaixo do
	-- dinheiro (os atalhos da esquerda somem na run). Texto, não é botão. Cada linha: ícone, texto em cima,
	-- barra de progresso e prêmio embaixo. Nunca menor que MinW/MinRowH (texto na fonte mínima).
	Contracts = table.freeze({ W = 330, RowH = 58, Rows = 4, MinW = 250, MinRowH = 40 }),
	-- escolha da melhoria roguelike (client/Controllers/PerkController): 3 cartas grandes no meio da tela
	PerkCard = table.freeze({ W = 270, H = 330, Gap = 26, TitleH = 74 }),
	TimerScale = 0.85, -- progresso da run um pouco menor que o resto do HUD
	Popup = { W = 520, H = 140 },
	-- placa flutuante de cada área da cidade (client/Controllers/AreaSignsController), em studs
	AreaSign = table.freeze({
		PixelWidth = 150, -- largura na tela (px numa tela de 720 de altura): tamanho fixo, sem zoom gigante
		Aspect = 0.2, -- altura = largura x isso
		PillTransparency = 0.3, -- fundo da pílula (0 = sólido)
		MinScreenScale = 0.6, -- celulares: placa encolhe com a tela até este limite
		Height = 30, -- quanto fica acima do chão (studs, x escala do jogador ^ GrowExponent)
		GrowExponent = 0.8,
		MaxDistance = 6000,
		TouchPadding = 1.2, -- folga (studs) em volta do corpo: só conta encostar de verdade na barreira
		WarningCooldown = 2.5, -- segundos entre dois avisos de área bloqueada
	}),
	-- borda da área atual (client/Controllers/AreaSignsController): só a barreira da PRÓXIMA área brilha,
	-- numa altura que acompanha o seu tamanho (não vira um paredão)
	BarrierGlow = table.freeze({
		HeightPerScale = 3, -- altura da linha = isso x escala do jogador (sempre acima da barreira)
		TopLine = 0.4, -- grossura da linha (x escala)
		Transparency = 0.7, -- parede de luz (a linha do topo é sólida)
		Color = { 255, 60, 90 },
	}),
	-- barra de vida do que está apanhando (client/City/TargetBars). Px na tela; Reach em raios e o resto em studs.
	TargetBar = table.freeze({
		Max = 8, -- barras ao mesmo tempo
		Seconds = 2, -- some depois disto sem dano
		Width = 170,
		Height = 14,
		Text = 16,
		Reach = 1.5,
		ReachExtra = 30,
		MaxHeight = 2, -- altura máxima, em raios do tornado
		Above = 2,
		Back = { 6, 16, 46 },
		Fill = { 78, 220, 90 },
		Strong = { 255, 140, 40 },
	}),
})
