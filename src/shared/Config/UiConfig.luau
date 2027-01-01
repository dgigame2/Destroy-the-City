--!strict
-- Medidas das interfaces, em pixels de um layout de referência 1280x720 (área abaixo da barra do Roblox).
-- Na tela real tudo é multiplicado por um UIScale (ver Logic/UiLayout).
-- Todo botão tem pelo menos 88 de altura: na menor escala (0.5) continua com 44px (tamanho do polegar).

-- Tela menos poluída (22/12): fatores sobre o tamanho antigo, aplicados UMA vez em cada peça com UiLayout.shrink
-- (o piso segura toque/texto: a peça que já está no mínimo não encolhe). General = avisos e janelas; Hud = peças fixas
-- da partida; Shop = SKIP LVL, SHOP e os botões embaixo dela. 29/12: Hud e Shop 30% menores, janelas iguais.
local SHRINK = table.freeze({ General = 0.8, Hud = 0.56, Shop = 0.49 })

return table.freeze({
	Shrink = SHRINK,
	MinHudTouch = 48, -- alvo de toque dos botões do HUD (docs/UI-GUIA.md)
	MinText = 12,
	-- largura de cada janela em fração da tela (27/12, docs/PLANO-UI-PC-CELULAR.md, etapa 4)
	WindowSpan = table.freeze({
		SHOP = 0.68,
		["TOP 10"] = 0.65,
		["FREE SKIN"] = 0.66,
		REWARDS = 0.73,
		INDEX = 0.65,
		SETTINGS = 0.65,
		["STARTER PACK"] = 0.61,
		Offer = 0.42, -- pop-ups do PassModal
		Death = 0.32,
	}),
	WindowFloor = 0.7, -- janelas/telas cheias não encolhem abaixo desta escala (celular já está nela ou abaixo)
	-- Medidas relativas ao HUD de referencia (1684 x 934).
	LowPoly = table.freeze({
		MenuShrink = SHRINK.Shop,
		MenuTouchFloor = 0.5, -- 48 px de toque (Cell 96)
		MenuMouseFloor = 0.667, -- PC: nome do botão (18) >= 12 px
		WalletShrink = SHRINK.Hud, -- celular
		WalletFloor = 0.45,
		GridStep = 104,
		Cell = 96,
		GridScale = 1.24, -- PC: menu da esquerda ~12% menor (era 1.41; 13/12)
		WalletScale = 1.1, -- PC: região, Scrap e Gears grandes no canto (30/12: era 0.56)
		WalletWidth = 254,
		WalletRow = 62,
		WalletHeight = 192,
		MobileRow = 181,
		MobileCoinRow = 48, -- celular: altura da linha de Scraps e Gears, no canto de cima à esquerda
		FreeReserve = 47, -- celular: px livres em cima do SHOP enquanto a FREE SKIN está na tela
		FreeMin = 38, -- celular: altura mínima da FREE SKIN com as moedas em cima dela
		MobileScale = 0.5, -- escala alvo da grade: 48 px de toque quando a altura segura deixa
		MobileScaleTiny = 0.43, -- escala alvo em telas abaixo de TinyBelow; a altura segura ainda pode reduzir
		TinyBelow = 340,
		MobileSlotGap = 16, -- vão entre botões no celular (x0,5 = 8 px reais)
		MobileCompactBelow = 440, -- landscape curto: comprime folgas antes dos alvos
		MobileCompactGap = 10,
		MobileCompactShopHeight = 88,
		LargeTouchBelow = 500, -- acima disso, o anel do analógico padrão é 2x
		StickVisual = 93, -- base do DynamicThumbstick: centro a 56px do rodapé e raio de 37px
		MobileWallet = 0.82, -- carteira no celular: fração da escala do menu (mesmo canto, só encolhe)
		PortraitXp = 0.79,
		PortraitTop = 10,
		PortraitGap = 18,
		MobileGap = 5,
		-- menu da esquerda (prévia aprovada mockups/menu-esquerdo.html, 13/12): SHOP largo em cima, grade 2x2 embaixo
		ShopHeight = 84, -- SHOP: largura = 2 células + vão (Cell + GridStep - Cell)
		MenuPad = 22, -- folga à esquerda do bloco: a cesta do SHOP passa ~20 px da borda do botão
		MenuTop = 26, -- folga em cima do bloco: o selo NEW do SHOP passa ~25 px da borda de cima
		ShopGap = 16, -- fileira única: vão extra depois do SHOP para o selo NEW não encostar no OBJECTS
		-- menu da esquerda (celular deitado): bloco 2x3 perto do centro vertical, sem cobrir o analógico.
		-- Em retrato, mantém a folga maior acima da área do analógico; Inset = TopbarInset.
		-- Em tela curta, a grade encolhe sem mudar a disposição.
		StickTop = 0.456,
		Inset = 58,
		-- monitor (26/12): HUD e menu +15% em tela de 1080p para cima (rampa desde 720; celular não muda)
		BigScreen = table.freeze({ From = 720, Full = 1000, Boost = 0.15 }),
		KeyScale = 1.344, -- PC: plaquinhas SKILL/ATTACK (26/12: +20% sobre 1.12)
		KeyGap = 78,
		-- PC: selos de comando e discos ficam no centro sem reduzir a area de toque.
		SkillDisk = 54,
		AttackMouse = 46,
		AttackDisk = 56,
		AttackDiskText = 18,
		Outline = 4.2,
		Lift = 4,
		Radius = 20,
		Dot = 32,
		Ink = "080816",
		Gold = "FFE131",
		Light = "79C2FF",
		-- Luz superior, cor, sombra, borda inferior.
		Colors = table.freeze({
			-- botões do menu: mesma base azul-marinho (top), cada um puxando de leve para a cor antiga dele
			top = { "6FA3E0", "2F62A8", "17335C", "0A1730" },
			skip = { "FFD0F4", "FF5FD2", "E0189E", "8A0A66" }, -- SKIP LVL: rosa forte, longe do azul e do laranja vizinhos
			objects = { "7CC8FF", "2A74CC", "164585", "0A1E3E" },
			index = { "B49CFF", "5548B4", "30296E", "151236" },
			settings = { "B4C2DA", "566A8C", "2F3E5A", "151D2E" },
			rewards = { "FFC58C", "9A5F3C", "553430", "251A28" },
			quests = { "FFF0B8", "FFD36E", "F0A62A", "B46E0C" },
			orange = { "FFEC93", "FFB523", "FF6200", "C23400" }, -- 2x XP FOREVER (o usuário manteve a cor)
			green = { "D8FFF4", "82DFCC", "3F9F89", "12423A" }, -- faixa FREE SKIN
			ready = { "79D770", "45C738", "3DB131", "349529" }, -- EVOLVE/REBIRTH: mesmo verde da barra (ProgressBarConfig.XpReady)
			pink = { "FFB8FF", "FB53ED", "BF16D7", "7103AF" },
			skill = { "F9ACFF", "E457FF", "9323F8", "5704BA" },
			blue = { "65B7FF", "1361E8", "0031A3", "001350" }, -- STARTER PACK (o usuário manteve a cor)
			navy = { "2058B2", "093688", "041B5D", "030F39" },
			robux = { "D4FFA0", "92F33C", "16B53A", "0A5A1E" }, -- pílula de compra disponível
			key = { "799CDB", "314C8F", "112658", "020E35" },
			track = { "071332", "041648", "08276B", "183F97" },
			health = { "FF9A83", "FF393C", "FF0018", "B5001A" },
			xp = { "A8FFFF", "1CFFFF", "04CDFF", "0095F9" },
			offer = { "FF8509", "FFCE1A", "FFF743", "FF59DB" },
			current = { "9ADFFF", "66B2FF", "196CE4", "0043BC" },
			storm = { "438FEF", "2563BE", "123B84", "092669" },
			future = { "A5FFFF", "41E4FC", "00A3D9", "0077BA" },
			water = { "23D7E8", "09A6C5", "046587", "003449" },
		}),
	}),
	-- HUD igual ao mockup de 23/11 (peças em assets/ui/hud, geradas por gerar.py). Medidas em px do mockup
	-- (altura Ref); Style.hudScale converte para a tela.
	Hud = table.freeze({
		Ref = 1136,
		MinScale = 0.38, -- celular leve (12/12: HUD <= ~25% da tela); botões do menu têm piso próprio de toque
		SkipMinLevel = 4, -- SKIP LVL só aparece a partir deste nível (26/12: antes disso o jogador ainda está aprendendo)
		SkipTouch = 2.5, -- celular: largura da faixa do SKIP, em quadrados do canto direito
		SkipPc = 1.09, -- PC: idem, x a escala do painel de XP
		MaxScale = 2.2, -- 26/12: era 1.3, o HUD parava de crescer acima de ~1420 px de altura
		TouchW = 760, -- celular: painel de XP mais estreito no desenho; na mesma largura de tela tudo fica maior (26/12)
		XpScale = 1.2, -- celular: teto da escala; o que manda é o espaço até os botões do Roblox
		PcXpScale = 0.72, -- PC: painel de XP ~17% menor (mais fino e mais estreito)
		PcXpExtra = 200, -- PC: painel de XP +200 px de desenho na horizontal (~+21% de largura), mesma altura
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
		TouchEdge = 3, -- celular deitado: px entre a borda de cima da tela e a barra de XP
		-- celular (28/12): bloco do polegar no canto de baixo. PULL grande no canto, SKILL ao lado, OBJECT em cima da SKILL e
		-- SPRINT em cima do PULL (mesma largura dele). px de uma tela com o lado menor = Touch.Ref
		TouchPad = table.freeze({
			PullW = 92, -- o SPRINT tem a mesma largura e precisa de texto >= 11 px
			PullH = 72,
			KeyW = 62,
			KeyH = 52,
			Gap = 8,
			Right = 5,
			Bottom = 22,
			PortraitBottom = 130,
		}),
		-- EVOLVE/REBIRTH no celular: colado embaixo do painel; medidas de desenho: cresce junto com a barra de XP
		EvolveTouch = table.freeze({ W = 340, H = 96 }),
		TouchMinScale = 0.4, -- celular: idem (texto de 30 px vira 12 px)
		TopMinScale = 0.36, -- painel de XP na faixa de cima não encolhe além disto (texto de 34 px vira ~12 px)
		-- botões de toque (BLAST, SKILL): medidas em px para uma tela com o lado menor = Ref (iPhone 13, aprovado pelo
		-- usuário); em outro aparelho tudo multiplica por lado menor / Ref (mesma proporção da tela), entre Min e Max
		Touch = table.freeze({ Ref = 390, Min = 1, Max = 1.1 }), -- Max: no tablet (iPad 810) cresce menos (seria enorme)
		TouchHp = 1.25, -- celular (26/12: era 0.68, a vida ficava pequena demais)
		PcHp = 0.87,
		-- PC: teclinha R do EVOLVE/REBIRTH (arte 54x50 de desenho) com Scale e Margin (px de desenho). Altura do botão =
		-- 50*Scale + 2*Margin: o respiro da R é o mesmo à esquerda, em cima e embaixo. Wide: multiplicador de largura do botão.
		PcEvolveKey = table.freeze({ Scale = 0.92, Margin = 11, Wide = 1.28 }),
		EvolveK = 0.6, -- botão EVOLVE/REBIRTH no PC: fração da arte 412x82
		EvolveGrow = 1.2, -- EVOLVE/REBIRTH (PC e celular): botão, tecla R e texto maiores (aprovado em 26/12)
	}),
	-- ícones novos (folhas do GPT + renders dos tornados, assets/ui/icons_novos e icons_tornado)
	Icons = table.freeze({
		StudTile = "rbxassetid://119754732289586",
		Rebirth = "rbxassetid://139495235442928", -- único ícone de rebirth do jogo (setas vermelha e branca)
		XpBoost = "rbxassetid://83365346865503", -- igual ao BuffHud.Icons.Xp (XpBuff2)
		AttackMouse = "rbxassetid://112522303112608",
		TapHand = "rbxasset://textures/ui/Controls/TouchTapIcon.png", -- dedo do próprio Roblox (o do ProximityPrompt)
		Crown = "rbxassetid://122647533744052",
		Skull = "rbxassetid://116377281481102",
		Star = "rbxassetid://133076583269232",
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
		["Magma Titan"] = "rbxassetid://95947596240867",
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
		Heart = "rbxassetid://75364158416248",
		Shield = "rbxassetid://102291981636103", -- assets/ui/hud/Shield.svg: troca o coração enquanto o escudo dura
		Crosshair = "rbxassetid://138251780391330",
		Blast = "rbxassetid://105973224297751", -- tecla turquesa do BLAST de toque (gerar.py)
		BlastIcon = "rbxassetid://79671915985931",
		SkillIcon = "rbxassetid://103887223858225",
		Window = "rbxassetid://127237472141539",
		WindowTitle = "rbxassetid://126553752480222",
		WindowClose = "rbxassetid://78354882625589",
		RowPurple = "rbxassetid://114234416789974",
		RowCyan = "rbxassetid://135465091963320",
		RowRed = "rbxassetid://108791477376582",
		RowBlue = "rbxassetid://113494820052116",
	}),
	RebirthMenu = table.freeze({ W = 760, H = 560, Span = 0.52 }), -- Span: fração da largura da tela
	-- arte dos pacotes de skin no SHOP (City ainda sem os modelos 3D das skins)
	ShopMotion = table.freeze({
		Enter = 0.36,
		Stagger = 0.075,
		Cascade = 0.39,
		StartScale = 0.4,
		Turn = 18,
		Float = 1.15,
		Lift = 5,
		Lean = 7,
		IconLift = 3,
		Rays = 6,
		LowRays = 4,
		RayWidth = 0.085,
		RaySpan = 1.52,
		RayFade = 0.24,
		Spin = 9,
		Sheen = 0.85,
		Rest = 2.3,
		Angle = 19,
		Shine = 0.52,
		Inset = 7,
		Radius = 10,
		TitleTint = table.freeze({ 255, 213, 78 }),
		SparkTime = 0.54,
		SparkSize = 0.16,
		SparkWidth = 0.24,
		SparkX = 0.64,
		SparkY = 0.22,
		TitleFlank = 0.37,
		TitleSpark = 0.55,
		TileSpan = 1.18,
		TileFade = 0.58,
		InView = 0.24,
		OutOfView = 0.06,
	}),
	ShopArt = table.freeze({
		CandySwirl = "rbxassetid://111966072782984",
		GalaxyDragon = "rbxassetid://139503533424069",
	}),
	DesignWidth = 1280,
	DesignHeight = 720,
	MinScale = 0.5,
	MaxScale = 3,
	MinTouch = 44,
	Margin = 16,
	TopbarInset = 58,
	UpgradePop = table.freeze({ Seconds = 2.4, StarAt = 0.35 }), -- objeto melhorado com Gears (Ui/UpgradePop)
	-- NEW TORNADO UNLOCKED! (City/LevelUpScreen), px de design; cabe inteira na tela (Fit = fração do lado menor livre).
	-- Palco 3D à esquerda (nasce no centro e desliza quando os cartões entram); nome e cartões à direita.
	LevelUp = table.freeze({
		W = 960,
		H = 590,
		FitW = 0.94,
		FitH = 0.9,
		MaxScale = 1.5,
		Title = 74,
		Skip = 26,
		StageSide = 480,
		ColumnX = 500,
		ColumnW = 460,
		Name = 58,
		StatH = 92, -- DAMAGE e HP, lado a lado
		SkillH = 176,
		PullH = 92,
		Gap = 12,
		-- tempos do palco (Logic/LevelUp.evolve): Charge = a antiga gira e some; Grow = a nova nasce; giro em rad/s
		Stage = table.freeze({
			Charge = 1.35,
			Collapse = 0.22,
			Grow = 0.55,
			Settle = 1.3,
			Idle = 2.2,
			Fast = 24,
			Span = 1.3, -- altura visível, em tamanhos do tornado
			Debris = 18,
		}),
		Rays = 10,
		Discs = 14, -- brilho atrás do tornado
		SpinSeconds = 16, -- segundos por volta dos raios
		Rings = 3, -- anéis de vento que fecham durante a carga
		Sparks = 18,
		-- segundos depois do clarão
		Intro = table.freeze({ Title = 0.1, Slide = 0.75, Cards = 1, Step = 0.16, Skip = 1.7 }),
		Count = 0.7, -- s da contagem de DAMAGE/HP até o valor novo
		Hold = 5, -- segundos para ler, depois dos cartões (tocar fecha)
		Flash = 0.15, -- transparência mínima do clarão (1 = sem clarão)
		Dim = 0.28, -- transparência do escurecimento da cidade (0 = preto)
		DimIn = 0.35,
		DimOut = 0.7,
		Blur = 14,
		Fade = 0.18,
		HideExtra = table.freeze({ "SprintHud", "CrateStrip", "OrbStrip", "BigNotice", "SocialBanner", "GainNumbers" }), -- além de Avoid: ScreenGuis escondidas durante a tela
		Avoid = table.freeze({
			"TornadoHud",
			"PvpHud",
			"MenuButtons",
			"WindObjects",
			"RewardsHud",
			"BuffHud",
			"QuestHud",
			"KillFeed",
			"StarterHud",
		}), -- ScreenGuis escondidas durante a tela (o StarterHud também desvia delas)
	}),
	-- HUD dos buffs-orbs (City/BuffHud): fichas "2x XP 0:42" na direita, embaixo do botão REWARDS, e a oferta de
	-- compra discreta quando a amostra grátis já foi usada (evento OrbOffer).
	-- linha de preço dos botões de compra da tela de morte; Short = tela baixa (CompactHeight)
	DeathOffer = table.freeze({ Price = 14, Short = 15 }),
	BuffHud = table.freeze({
		W = 220, -- px de design (x escala)
		Offer = 72, -- botão da oferta (texto + BUY dentro; >= 44 px na tela). Enquanto aparece, as fichas de buff somem
		Gap = 10,
		Icon = 58, -- buff: ícone quadrado (px de design) com o tempo embaixo, no canto de baixo à esquerda
		Time = 22, -- texto do tempo ("0:43")
		IconMinScale = 0.75,
		TouchFade = 0.25, -- celular: fichas de buff 25% translúcidas (CanvasGroup)
		-- dica ao passar o mouse na ficha (PC); {m} = multiplicador atual (ex.: 2x)
		Tips = table.freeze({
			Xp = "{m} XP: more XP from everything",
			Build = "{m} building damage (not in PvP)",
			AdminXp = "{m} XP for everyone",
			AdminScrap = "{m} Scrap for everyone",
		}),
		-- ícones dos buffs (arte do usuário, 12/12)
		Icons = table.freeze({
			Xp = "rbxassetid://83365346865503", -- 2x ou mais (XpBuff2)
			XpLow = "rbxassetid://124897714933429", -- abaixo de 2x (1,5x, XpBuff15)
			Build = "rbxassetid://84544256517895",
			AdminXp = "rbxassetid://83365346865503",
			AdminScrap = "rbxassetid://80162327673981",
			Storm = "rbxassetid://107018803741457", -- ainda sem uso: o cliente não distingue a Storm de um buff 2x
		}),
		MinScale = 0.45, -- piso (celular leve: fichas ~20 px, texto ~9 px)
		OfferSeconds = 8, -- a oferta some sozinha
		In = 0.25, -- entra deslizando da direita
		Out = 0.15,
	}),
	-- Botão TOP (City/QuestHud) e os ícones das quests (GoalStrip). Medidas na régua do menu da esquerda (LowPoly.Cell).
	QuestHud = table.freeze({
		Top = 12, -- PC: distância do topo (px de design, x escala do HUD)
		TouchTop = 1, -- celular: distância do topo da área segura (px)
		Right = 10, -- px da borda direita (celular: 4)
		TouchRight = 4,
		InviteIcon = "rbxassetid://124239712543604", -- assets/ui/hud/InviteFriends.png
		Icons = table.freeze({
			Houses = "rbxassetid://106422234259024",
			Cars = "rbxassetid://71226636306956", -- o Car dos OBJECTS
			Trees = "rbxassetid://105829126141987",
			People = "rbxthumb://type=AvatarHeadShot&id=1&w=150&h=150", -- provisório: falta um ícone de pessoa no estilo dos outros
			Orbs = "rbxassetid://140702803525657",
			Skills = "rbxassetid://105275767293859",
			Pull = "rbxassetid://122692977114736",
			Evolve = "rbxassetid://124022387700621",
			XpBar = "rbxassetid://89370440449733",
			Buff = "rbxassetid://121307218047431",
			Minutes = "rbxassetid://134978331169327",
		}),
		Prize = table.freeze({ 255, 211, 110 }),
	}),
	-- Efeito da quest coletada (City/QuestFx), px reais da tela
	QuestFx = table.freeze({
		Text = 30, -- o "+60" que sobe
		Hold = 0.6, -- segundos parado antes de subir
		Rise = 46,
		Sparks = 12,
		SparkSize = 9,
		Chips = 7, -- moedas que voam até a carteira
		ChipSize = 30,
		Flight = 0.7,
		FlightStep = 0.07,
		Done = table.freeze({ 124, 232, 60 }),
		Prize = table.freeze({ 255, 211, 110 }),
	}),
	-- AUTO EVOLVE / FAST EVOLVE do lado da barra de XP (City/EvolveSwitch), px de design
	EvolveSwitch = table.freeze({
		W = 196,
		H = 44,
		Gap = 6,
		PriceW = 62,
		-- FAST EVOLVE: ícone da forma saindo pela esquerda e o nome um pouco para a direita
		FastIcon = "rbxassetid://75887777372960",
		IconX = -4,
		IconSize = 52,
		TitleShift = 10,
		Icon = "rbxassetid://124022387700621",
		PcScale = 1.33, -- x a escala do painel de XP
		-- janela do celular: os mesmos interruptores, maiores
		Window = table.freeze({ W = 470, H = 372, Pad = 48, Top = 104, Step = 66 }),
	}),
	-- AUTO SKILL (City/AutoSkillSwitch): botão do SPRINT, em cima dele; px desenhados. Gap = vão entre os dois
	AutoSkill = table.freeze({
		Gap = 8,
		TextSize = 14,
		TextH = 34,
		FreeW = 44,
		FreeH = 24,
		TouchGap = 6,
		TouchText = 12,
	}),
	-- Meta única do topo (City/GoalStrip), na mesma peça da faixa da orb. px de design, x escala dela.
	GoalStrip = table.freeze({
		DoneColor = table.freeze({ 120, 255, 130 }), -- QUEST COMPLETE!
		RemindColor = table.freeze({ 255, 214, 70 }), -- YOU CAN REBIRTH!
		MouseScale = 1.25, -- PC: maior (30/12)
		W = 460,
		H = 58,
		Icon = 68,
		Text = 25,
		Sub = 19,
		Coin = 34,
		Pad = 16,
		PrizeW = 66,
		FillTime = 0.24,
		DoneSeconds = 2, -- verde, antes de a próxima meta entrar
		ClaimEvery = 3, -- segundos entre os pedidos de coleta (as quests depois do rebirth)
		Pop = 1.12,
		Icons = table.freeze({
			Houses = "rbxassetid://106422234259024",
			Cars = "rbxassetid://71226636306956",
			People = "rbxthumb://type=AvatarHeadShot&id=1&w=150&h=150", -- provisório: falta um ícone de pessoa no estilo dos outros
			Pull = "rbxassetid://122692977114736",
			Skills = "rbxassetid://105275767293859",
			Level = "rbxassetid://124022387700621",
		}),
	}),
	-- janela TOP 10 (Ui/TopMenu): PC = abas em cima; celular = abas do lado, cabe mais gente na lista
	TopMenu = table.freeze({
		W = 760,
		H = 440,
		PcH = 560,
		Row = 44,
		Gap = 4,
		Avatar = 32,
		Tab = 48,
		SideTab = 140,
	}),
	-- aviso "YOU GOT +N SCRAP/GEARS" ao pegar presente/meta/bônus (Ui/RewardsData): sem caixa, ícone da moeda num
	-- disco dourado à esquerda e texto com contorno. Camada própria ACIMA das janelas (Menus = 20). Fica logo ABAIXO
	-- do EVOLVE e da faixa da orb (HudFx.belowTop).
	RewardToast = table.freeze({
		DisplayOrder = 45, -- acima das janelas (20) e da tela de morte (40), abaixo dos números de feedback (50)
		Seconds = 2.5,
		Gap = 10, -- px de tela entre o EVOLVE (ou a faixa da orb) e o topo do aviso
		Disc = 92, -- lado do desenho da moeda (px de design)
		Space = -6, -- o texto encosta no desenho
		Line = 40, -- "+50 SCRAP"
		LineStroke = 4,
		Ref = 540, -- lado menor da tela em que a escala é 1
		MinScale = 0.7,
		MaxScale = 1.3,
		Color = table.freeze({ 116, 240, 79 }), -- verde de prêmio
	}),
	-- janela REWARDS (Ui/RewardsMenu)
	RewardsMenu = table.freeze({
		Claimed = 0.65, -- transparência do prêmio já pego, atrás do ✓
		Beat = 1.12, -- pulso do prêmio que dá para pegar
		-- ao pegar (s): o prêmio salta (Pop), fica (Hold), desce (Leave) e o ✓ carimba (Stamp)
		Claim = table.freeze({ Flash = 0.35, Pop = 0.28, Hold = 0.4, Leave = 0.3, Stamp = 0.3, Scale = 1.5, Rise = 34 }),
	}),
	-- botão do STARTER PACK (City/StarterHud): embaixo das DAILY GOALS (ou ao lado, se não couber acima do SKILL),
	-- no estilo do SKIP LVL: W x H do botão (px de design), pílula do preço, escala mínima p/ o rótulo ficar >= 12 px
	StarterHud = table.freeze({
		Seconds = 900, -- fica na tela 15 min por entrada no jogo e some
		TimerSeconds = 30, -- contagem embaixo do botão no final
		W = 140, -- botão redondo: W = H (mesmas medidas do SKIP LVL)
		H = 140,
		Top = 14, -- sobra em cima para o nome, que passa da borda do disco
		Gap = 8,
		MinScale = 0.45, -- disco >= ~63 px e nome >= 12 px no celular curto
		MaxScale = 1.75,
		Grow = 1.62,
		TouchGap = 4, -- celular: px entre QUESTS/TOP e os quadrados das ofertas
		Step = 8, -- passo da varredura (px)
		Center = table.freeze({ 0.42, 0.28, 0.58, 0.85 }), -- X0,Y0,X1,Y1 em fração da tela: tornado
	}),
	-- oferta redonda do 2x XP por 15 min (City/BoostPopup), px de design
	BoostPopup = table.freeze({
		Every = 180, -- s de jogo entre uma e outra
		Show = 8, -- s na tela
		Size = 112, -- diâmetro até o anel
		TouchScale = 1, -- x a escala do botão TOP
		PcScale = 1.25,
		Width = 12, -- anel do tempo
		Border = 4, -- contorno preto
		PillH = 38,
		Text = 26,
		Gap = 10,
		Wiggle = 1.6, -- s entre um balanço e outro do ícone
		Ring = "FF7A2F",
		Track = "1F4FB8",
		Pill = "1B1E3C",
		Face = table.freeze({ "9BE4FF", "3FA2F5" }),
	}),
	-- dicas da tela de morte, em rodízio (só mecânicas que existem no jogo)
	DeathTips = table.freeze({
		"Tip: only players within 3 levels of you can fight you.",
		"Tip: hit EVOLVE as soon as your XP bar is full.",
		"Tip: there is no PvP inside the Safe Zone. Rest there when you're low.",
		"Tip: hit the player with the skull to get your REVENGE.",
		"Tip: every rebirth gives you more XP and more damage.",
	}),
	Gap = 12,

	-- Telas baixas (celulares deitados): a DeathScreen esconde a dica. Altura da área da interface.
	CompactHeight = 500,
	Toast = {
		W = 900,
		H = 64,
		Y = 220,
		CenterY = 0.32,
		Enter = 0.24,
		Hold = 1.3,
		ReadPerChar = 0.055, -- s por letra nas dicas do guia (60 letras = 3,3 s)
		Exit = 0.24,
		Lift = 50,
		IconSize = 120, -- desenho em cima do texto
		IconGap = 6, -- quanto o desenho entra no texto
		Color = { 255, 216, 0 }, -- amarelo das dicas; recusa (cadeado) usa Warn.Color
		OutlineThickness = 4, -- contorno preto (cor em Screens.luau)
		Warn = { Color = { 255, 45, 45 }, Seconds = 3.5 }, -- "You can't attack players...": vermelho vivo, dá tempo de ler
	},
	Combo = { W = 320, H = 60 },
	-- PC (sem toque ou com teclado): HUD mais minimalista. O celular continua com o layout acima.
	Desktop = table.freeze({
		HudScale = 0.75, -- multiplica a escala do HUD (janelas não mudam)
	}),
	Popup = { W = 520, H = 140 },
	EmojiArt = table.freeze({ NameTag = 18, InventoryStar = 18, InventoryGap = 2, StarterStar = 18 }),
	-- barra de vida do que está apanhando (client/City/TargetBars). Px na tela; Reach em raios e o resto em studs.
	TargetBar = table.freeze({
		Max = 8, -- barras ao mesmo tempo
		Seconds = 2, -- some depois disto sem dano
		Width = 170 * SHRINK.General,
		Height = 13,
		Text = 13,
		Reach = 1.5,
		ReachExtra = 30,
		MaxHeight = 2, -- altura máxima, em raios do tornado
		Above = 2,
		Fill = { 78, 220, 90 },
		Strong = { 255, 140, 40 },
	}),
	-- janela aberta (Menu.exclusive): desfoca o jogo e esconde as outras UIs; fechar restaura
	-- aviso de morte no topo centro (City/KillFeed): px reais
	KillFeed = table.freeze({ Text = 12, Max = 3, Hold = 4, Fade = 0.4, Gap = 3, MaxW = 288, MinW = 120, Margin = 8 }),
	-- região, Scrap e Gears (WindClient): as três linhas com o mesmo ícone e a mesma letra; px de design (escala da
	-- carteira). Slots = largura de cada uma no celular, lado a lado (soma <= 3 x LowPoly.MobileRow).
	RegionHud = table.freeze({
		Icon = "rbxassetid://95284492683774",
		IconSize = 48,
		Text = 36,
		TextX = 54,
		Line = 52, -- PC: altura de cada linha
		Slots = table.freeze({ 250, 170, 123 }),
	}),
	LabelInset = 6, -- folga para o contorno durante o zoom
	-- ícones dos botões da esquerda (botão de 96): as artes têm margens opacas diferentes; estes tamanhos deixam as
	-- cinco com o mesmo tamanho na tela (~66 px de altura) e o mesmo centro, acima do nome
	MenuIcon = table.freeze({
		Size = 74,
		Chest = 74,
		Gear = 72, -- a engrenagem enche o quadro todo (98%); menor para parecer do tamanho dos outros
		GearTilt = -12, -- graus
		Y = 36,
		Text = 18,
		LabelY = 79,
	}),
	-- Menu da esquerda (SHOP, OBJECTS, INDEX, SETTINGS, REWARDS): enfeites e animações (Ui/MenuFx).
	-- Números da prévia aprovada mockups/menu-esquerdo.html (gerador mockups/gerar_menu_esquerdo.py).
	LeftMenu = table.freeze({
		OpenDelay = 0.05, -- s: a janela abre depois do clique, para o burst (por trás do botão) aparecer antes do HUD esconder
		ShopEvery = 3, -- s entre os balanços da cesta (os outros botões ficam parados)
		Hover = 1.07, -- escala no mouse (Motion.button lê o atributo "Hover")
		Press = 0.95, -- escala no clique (atributo "Press")
		Mark = 123, -- marca d'água: o mesmo ícone atrás, grande, centrado na face
		MarkTransparency = 0.85,
		Shop = table.freeze({
			Icon = 92, -- cesta nova (MonetizationConfig.Icons.Basket, sem contorno); centro 24 px da borda esquerda, subida 6 px, inclinada -18°
			Pad = 12, -- folga transparente do PNG da placa (contorno preto passa da borda)
			IconX = 24,
			IconY = 34,
			Tilt = -18,
			TextX = 119, -- "SHOP" um pouco à direita do centro, por causa da cesta
			TextY = 38,
			Text = 36,
			TextW = 110,
			Stroke = 6,
		}),
		-- selos: vermelho, aro vermelho escuro fino e contorno preto fino; respiram bem de leve
		Badge = table.freeze({
			New = 48, -- SHOP: bolinha "NEW"
			NewText = 14,
			NewAt = table.freeze({ -14, 0 }), -- centro, a partir do canto de cima à direita do botão
			Count = 34, -- REWARDS e OBJECTS: número de avisos (selo vermelho)
			CountText = 20,
			FreeW = 58, -- OBJECTS: caixa grátis esperando
			FreeH = 30,
			FreeTouch = 1.45, -- celular: a letra tem tamanho mínimo, o selo cresce junto
			CountAt = table.freeze({ -15, 18 }), -- raio ~20: sai só ~4 px do botão (vão mínimo ~5)
			Dot = 18, -- OBJECTS/INDEX: bolinha sem texto
			DotAt = table.freeze({ -8, 4 }),
			Ring = 5, -- contorno preto (diâmetro a mais; ~2 px visíveis em volta do aro)
			Rim = 2.5,
			RimColor = "7A0612",
			Top = "FF6A6A",
			Bottom = "E0101C",
			Breathe = 1.07,
			BreatheTime = 2.4, -- ciclo inteiro (vai e volta)
		}),
		-- Chamada dos botões REWARDS e OBJECTS quando há algo a fazer (MenuFx.beckon): contorno pulsando, balanço do
		-- ícone a cada Every s (um botão por vez: OffsetEach s de atraso por posição) e uma chamada forte (Alarm) quando
		-- surge aviso novo. Quadros: { fração do tempo, sobe (px), giro (graus), escala X, escala Y }.
		Beckon = table.freeze({
			Every = 3.2,
			OffsetEach = 1.6,
			Hop = table.freeze({
				Time = 0.8,
				Frames = table.freeze({
					table.freeze({ 0.15, -9, -8, 1.08, 1.08 }),
					table.freeze({ 0.3, 0, 8, 1.08, 1.08 }),
					table.freeze({ 0.45, -5, -6, 1, 1 }),
					table.freeze({ 0.6, 0, 5, 1, 1 }),
					table.freeze({ 1, 0, 0, 1, 1 }),
				}),
			}),
			Alarm = table.freeze({
				Time = 1.1,
				Frames = table.freeze({
					table.freeze({ 0.1, -12, -12, 1.18, 1.18 }),
					table.freeze({ 0.22, 0, 12, 1.18, 1.18 }),
					table.freeze({ 0.34, -10, -10, 1.12, 1.12 }),
					table.freeze({ 0.46, 0, 10, 1.12, 1.12 }),
					table.freeze({ 0.6, -5, -5, 1.05, 1.05 }),
					table.freeze({ 1, 0, 0, 1, 1 }),
				}),
			}),
			Ring = table.freeze({ Color = { 255, 236, 90 }, Thickness = 3, Bright = 0.05, Dim = 0.7, Time = 0.7 }),
		}),
		-- brilho que passa no texto: varredura, pausa, atraso por botão (ordem SHOP, OBJECTS, INDEX, SETTINGS, REWARDS)
		Gleam = table.freeze({
			Sweep = 1.8,
			Pause = 2,
			Delay = 0.4,
			Angle = 15,
			Color = table.freeze({ 255, 242, 168 }),
		}),
		-- clique: cópias do ícone saem pela borda do botão (retângulo), por trás dele, encolhendo até End e sumindo.
		-- Tamanho da cópia i (0..Count-1) = Size + (i % 3) * (8 se Size > 25, senão 4). Ângulo = i * 360 / Count.
		Burst = table.freeze({
			SHOP = table.freeze({ Count = 8, Size = 30, Distance = 44, Time = 0.5 }),
			OBJECTS = table.freeze({ Count = 6, Size = 20, Distance = 26, Time = 0.4 }),
			INDEX = table.freeze({ Count = 6, Size = 20, Distance = 26, Time = 0.4 }),
			SETTINGS = table.freeze({ Count = 6, Size = 20, Distance = 26, Time = 0.4 }),
			REWARDS = table.freeze({ Count = 6, Size = 20, Distance = 26, Time = 0.4 }),
			End = 0.2,
		}),
		-- animação do ícone ao passar o mouse/tocar. Quadros { tempo 0..1, sobe px (negativo = sobe), giro°,
		-- escala X, escala Y }; o último quadro volta ao normal.
		Anim = table.freeze({
			SHOP = table.freeze({ -- cesta balança pendurada pela alça (pivô 38% acima do centro)
				Time = 0.75,
				Pivot = 0.38,
				Frames = table.freeze({
					table.freeze({ 0.2, 0, 13, 1, 1 }),
					table.freeze({ 0.45, 0, -10, 1, 1 }),
					table.freeze({ 0.7, 0, 5, 1, 1 }),
					table.freeze({ 0.88, 0, -2, 1, 1 }),
					table.freeze({ 1, 0, 0, 1, 1 }),
				}),
			}),
			OBJECTS = table.freeze({ -- baú amassa e quica
				Time = 0.55,
				Frames = table.freeze({
					table.freeze({ 0.2, 0, 0, 1.12, 0.88 }),
					table.freeze({ 0.5, -8, -4, 0.94, 1.1 }),
					table.freeze({ 0.75, 0, 2, 1.05, 0.96 }),
					table.freeze({ 1, 0, 0, 1, 1 }),
				}),
			}),
			INDEX = table.freeze({ -- só um pulinho
				Time = 0.45,
				Frames = table.freeze({
					table.freeze({ 0.4, -10, 0, 1.08, 1.08 }),
					table.freeze({ 1, 0, 0, 1, 1 }),
				}),
			}),
			SETTINGS = table.freeze({ -- pulinho + balanço curto, sem girar
				Time = 0.5,
				Frames = table.freeze({
					table.freeze({ 0.3, -6, -9, 1.05, 1.05 }),
					table.freeze({ 0.6, -3, 6, 1.03, 1.03 }),
					table.freeze({ 0.8, 0, -2, 1, 1 }),
					table.freeze({ 1, 0, 0, 1, 1 }),
				}),
			}),
			REWARDS = table.freeze({ -- presente sacode e pula
				Time = 0.55,
				Frames = table.freeze({
					table.freeze({ 0.15, -6, -10, 1, 1 }),
					table.freeze({ 0.3, -6, 10, 1, 1 }),
					table.freeze({ 0.45, -3, -7, 1, 1 }),
					table.freeze({ 0.6, 0, 6, 1, 1 }),
					table.freeze({ 0.8, 0, -2, 1, 1 }),
					table.freeze({ 1, 0, 0, 1, 1 }),
				}),
			}),
			-- REWARDS com prêmio pronto: pulinho leve repetido (sobe 4, volta, micro-pulo 2, descansa)
			Nudge = table.freeze({
				Time = 2,
				Frames = table.freeze({
					table.freeze({ 0.7, 0, 0, 1, 1 }),
					table.freeze({ 0.78, -4, 0, 1, 1 }),
					table.freeze({ 0.86, 0, 0, 1, 1 }),
					table.freeze({ 0.92, -2, 0, 1, 1 }),
					table.freeze({ 1, 0, 0, 1, 1 }),
				}),
			}),
		}),
	}),
	Motion = table.freeze({
		GlideTime = 0.3, -- Motion.glide: elemento do HUD que muda de lugar (STARTER, coluna de buffs)
		GlideLow = 0.15, -- tier Low
		Hover = 1.07,
		Press = 0.95,
		Drop = 4, -- px que o botão desce ao ser apertado
		HoverTime = 0.1,
		DownTime = 0.1,
		ReleaseTime = 0.1,
		Tilt = -8,
		GearTurn = 35,
		ArrowTurn = 45,
		Open = 0.24,
		Close = 0.15,
		StartScale = 0.9,
		Pop = 1.16,
		PopTime = 0.3,
		CoinInterval = 0.28,
		GleamTime = 0.58,
		GleamAngle = 16,
		GleamColor = table.freeze({ 255, 194, 62 }),
		Burst = table.freeze({
			Count = 8,
			Size = 44,
			RadiusX = 310,
			RadiusY = 155,
			Spread = 0.82,
			Inner = 0.76,
			Duration = 0.54,
			Spin = 145,
			Layer = 12,
		}),
	}),
	MenuFocus = table.freeze({
		Blur = 14, -- BlurEffect.Size
		Keep = table.freeze({ "RebirthGuide", "NewCrateGuide", "TouchGui", "CrateStrip", "QuestFx" }), -- ScreenGuis que nunca somem: seta do guia, controles do celular
	}),
})
