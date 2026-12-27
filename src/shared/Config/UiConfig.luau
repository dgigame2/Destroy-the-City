--!strict
-- Medidas das interfaces, em pixels de um layout de referência 1280x720 (área abaixo da barra do Roblox).
-- Na tela real tudo é multiplicado por um UIScale (ver Logic/UiLayout).
-- Todo botão tem pelo menos 88 de altura: na menor escala (0.5) continua com 44px (tamanho do polegar).

-- Tela menos poluída (22/12): fatores sobre o tamanho antigo, aplicados UMA vez em cada peça com UiLayout.shrink
-- (o piso segura toque/texto: a peça que já está no mínimo não encolhe). General = todo o HUD, avisos e janelas;
-- Shop = SKIP EVOLVE, SHOP e os botões embaixo dela.
local SHRINK = table.freeze({ General = 0.8, Shop = 0.7 })

return table.freeze({
	Shrink = SHRINK,
	MinHudTouch = 48, -- alvo de toque dos botões do HUD (docs/UI-GUIA.md)
	MinText = 12,
	WindowFloor = 0.7, -- janelas/telas cheias não encolhem abaixo desta escala (celular já está nela ou abaixo)
	-- Medidas relativas ao HUD de referencia (1684 x 934).
	LowPoly = table.freeze({
		MenuShrink = SHRINK.Shop,
		MenuTouchFloor = 0.5, -- 48 px de toque (Cell 96)
		MenuMouseFloor = 0.667, -- PC: nome do botão (18) >= 12 px
		WalletShrink = SHRINK.General,
		WalletFloor = 0.45,
		GridStep = 104,
		Cell = 96,
		GridScale = 1.24, -- PC: menu da esquerda ~12% menor (era 1.41; 13/12)
		WalletScale = 1.0, -- PC: carteira ~18% menor (era 1.22)
		WalletWidth = 254,
		WalletRow = 62,
		WalletHeight = 192,
		MobileRow = 181,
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
		TouchBottom = 36,
		Outline = 4.2,
		Lift = 4,
		Radius = 20,
		Dot = 32,
		Ink = "080816",
		Gold = "FFE131",
		Light = "79C2FF",
		-- Luz superior, cor, sombra, borda inferior.
		Colors = table.freeze({
			cyan = { "A5FDFF", "42DAFF", "008BFF", "0045AB" },
			gray = { "F2F4FA", "B4BCCF", "6A738C", "3A4055" }, -- SETTINGS
			orange = { "FFEC93", "FFB523", "FF6200", "C23400" },
			purple = { "F3AEFF", "CE66FF", "872BFF", "5113B6" },
			pink = { "FFB8FF", "FB53ED", "BF16D7", "7103AF" },
			skill = { "F9ACFF", "E457FF", "9323F8", "5704BA" },
			red = { "FFAC85", "FF584D", "F3001D", "91001C" },
			blue = { "65B7FF", "1361E8", "0031A3", "001350" },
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
		SkipMinTouch = 56, -- SKIP EVOLVE: diâmetro mínimo desenhado do disco (px)
		MaxScale = 2.2, -- 26/12: era 1.3, o HUD parava de crescer acima de ~1420 px de altura
		XpScale = 0.87, -- celular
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
		TouchKey = table.freeze({ W = 54, H = 47 }),
		TouchKeyK = 1.12, -- PULL/SKILL no celular: um pouco maiores (~58 px num aparelho de 390)
		TouchKeyGrow = 1.2, -- aplicado depois do mínimo de toque, senão o aumento some no celular (26/12)
		TouchKeyEdge = table.freeze({ Right = 5, Gap = 8, Bottom = 22 }), -- rente ao canto (o nome cabe embaixo da tecla)
		TouchXpK = 0.8, -- painel de XP no celular deitado: fração da escala normal; fica colado à direita dos botões do Roblox
		-- EVOLVE/REBIRTH no celular: retangular (largo), colado embaixo do painel; medidas de desenho (px do mockup)
		-- H: base da largura (a largura é H(ou 46 px de toque)*Aspect); Flat: altura DESENHADA em px (achatado, 13/12)
		EvolveTouch = table.freeze({ H = 64, Aspect = 2.5, Flat = 33 }),
		TopMinScale = 0.36, -- painel de XP na faixa de cima não encolhe além disto (texto de 34 px vira ~12 px)
		-- botões de toque (BLAST, SKILL): medidas em px para uma tela com o lado menor = Ref (iPhone 13, aprovado pelo
		-- usuário); em outro aparelho tudo multiplica por lado menor / Ref (mesma proporção da tela), entre Min e Max
		Touch = table.freeze({ Ref = 390, Min = 1, Max = 1.1 }), -- Max: no tablet (iPad 810) cresce menos (seria enorme)
		TouchHp = 0.68, -- a vida encolhe no toque (área do analógico)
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
		RebirthArrows = "rbxassetid://79061394684804",
		Rebirth = "rbxassetid://139495235442928",
		XpBoost = "rbxassetid://83365346865503", -- igual ao BuffHud.Icons.Xp (XpBuff2)
		AttackMouse = "rbxassetid://112522303112608",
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
	RebirthMenu = table.freeze({ W = 440, H = 373 }),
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
	-- botão SKIP EVOLVE (Robux) só aparece depois de tantos segundos na mesma forma (09/12, a calibrar)
	SkipEvolveAfter = 30,
	-- "NEW LEVEL!" ao subir de nível: só texto e imagem, sem fundo, no centro da tela (px do mockup do HUD;
	-- escala = Style.hudScale * Scale, encolhe até não encostar no HUD, nos botões, no anel do analógico e no pulo).
	-- Layout de cima para baixo: título, nome da forma, imagem da forma, DAMAGE e HP (alturas em px do bloco).
	LevelUp = table.freeze({
		W = 560, -- largura do bloco (título NEW TORNADO UNLOCKED! cabe numa linha)
		Title = 64,
		Name = 64, -- nome da forma, grande e dourado
		Image = 450, -- caixa do brilho atrás do tornado (+40%)
		Form = 430, -- imagem do tornado dentro do brilho (+40%)
		Row = 34,
		Skip = 26, -- "CLICK TO SKIP"
		Gap = 8,
		Scale = 1,
		MinScale = 0.25,
		-- brilho atrás do tornado (cor da forma): discos com transparência (mais forte no meio) e raios girando
		Glow = table.freeze({ 0.86, 0.78, 0.66 }), -- transparência de cada disco, do maior para o menor
		Rays = 6, -- barras cruzadas (cada uma vira 2 raios)
		RayWidth = 34,
		RaysReach = 1.9, -- raios maiores que a caixa do brilho (saem do tornado como no conceito)
		Evo = 92, -- linha da evolução: ícone da forma anterior > ícone da nova
		EvoIcon = 84,
		HideExtra = table.freeze({ "SprintHud", "CrateStrip" }), -- além de Avoid: ScreenGuis escondidas durante a tela
		Flash = 0.3, -- transparência mínima do clarão da revelação (1 = sem clarão)
		Count = 0.7, -- s da contagem de DAMAGE/HP até o valor novo
		Dim = 0.55, -- transparência do escurecimento da cidade (0 = preto)
		DimIn = 0.35,
		DimOut = 0.7, -- some aos poucos
		Blur = 10, -- desfoque da cidade (BlurEffect.Size)
		SpinSeconds = 14, -- segundos por volta dos raios (um Tween só, sem código por frame)
		-- anel do analógico em repouso: quadrado no canto de baixo à esquerda, lado = fração do lado menor da tela.
		-- Só o bloco recebe clique (para pular); evitar a área de toque inteira (UiLayout.touchZones) o deixaria minúsculo.
		Stick = 0.55,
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
		}), -- ScreenGuis que ela não cobre
		Hold = 3, -- segundos parada na tela depois da entrada (clique pula a qualquer momento)
		Fade = 0.18, -- saída: encolhe rápido (Quad In, sem overshoot)
		-- Entrada em etapas (segundos desde o início): brilho abre, título bate, tornado salta girando, onda e
		-- faíscas, nome sobe, linhas estouram uma a uma, "skip" aparece. Regras: docs/UI-GUIA.md, "Animação".
		Intro = table.freeze({
			Gather = 0.25, -- vento se concentra, depois clarão e o tornado aparece (tudo abaixo soma este tempo)
			Glow = table.freeze({ At = 0, Time = 0.35 }),
			Title = table.freeze({ At = 0.05, Time = 0.2, From = 2.4 }), -- From = escala inicial (bate de grande)
			Form = table.freeze({ At = 0, Time = 0.3, Spin = -35 }), -- Spin = graus de giro na entrada
			Burst = table.freeze({ At = 0.3, Time = 0.55, Grow = 1.6, Sparks = 10, SparkSize = 18, Reach = 200 }),
			Name = table.freeze({ At = 0.45, Time = 0.25, Rise = 24 }), -- Rise = px que o nome sobe
			Rows = table.freeze({ At = 0.62, Step = 0.14, Time = 0.32 }), -- Step = intervalo entre linhas
			Skip = table.freeze({ At = 1, Time = 0.3 }),
		}),
	}),
	-- Banner de região (City/RegionBanner): nome grande + "LV 9+ · texto" embaixo do EVOLVE, some sozinho.
	RegionBanner = table.freeze({
		W = 560, -- px de design (x escala)
		Name = 44, -- altura do nome
		Info = 20, -- altura da linha de baixo
		MinScale = 0.7, -- piso: linha de baixo >= ~13 px no celular curto
		Gap = 10, -- vão abaixo do EVOLVE
		Hold = 3, -- segundos parado na tela
		In = 0.3, -- entrada (desce + aparece; nome com overshoot)
		Stagger = 0.1, -- a linha de baixo entra depois do nome
		Out = 0.2, -- saída (sobe + some, Quad In)
		Drop = 18, -- px que o banner desce ao entrar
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
	-- QUESTS. A linha inteira recebe o toque. A barra e o valor ficam em colunas fixas.
	QuestHud = table.freeze({
		W = 238,
		Title = 21,
		Head = 39,
		HeaderH = 37,
		Row = 53,
		Gap = 8,
		Pad = 11,
		Name = 16,
		Bar = 24,
		BarText = 15,
		Arrow = 24, -- botão de recolher, dentro da faixa do título
		ArrowPad = 9, -- distância da borda direita
		Tab = 72, -- recolhido: aba com a seta e o ícone das quests
		Hit = 44,
		Ref = 0.49,
		MinScale = 0.84,
		PcK = 0.83, -- PC: painel de metas 17% menor
		PcTop = 14, -- PC: distância do topo (px de design, x escala do HUD)
		TouchTop = 1, -- celular: distância do topo da área segura (px)
		TouchK = 0.6, -- celular: painel de metas menor (fração da escala normal)
		TouchMin = 0.6,
		Slide = 0.2,
		Icon = 38,
		Inset = 41,
		RewardW = 60,
		PrizeText = 15,
		PrizeIcon = 26, -- ícone da moeda (Scrap/Gears) ao lado do "+N", dentro da coluna RewardW + 2 LabelInset
		PrizeGap = 2, -- vão entre nome | "+N" | ícone
		ScrapSize = 17,
		Check = 14,
		Scroll = 36,
		HeaderGap = 17,
		Divider = table.freeze({ 114, 213, 255 }),
		FillTime = 0.24,
		ShineTime = 0.74,
		ShineDelay = 2.1,
		PulseTime = 0.68,
		Pulse = 1.075,
		EnterTime = 0.26,
		EnterX = 14,
		Burst = 8,
		Rise = 46,
		Flight = 0.53,
		FlightStep = 0.07,
		Chips = 3,
		ChipSize = 21,
		HeaderPaper = table.freeze({ 255, 223, 154 }),
		HeaderIcon = "rbxassetid://79273321713601",
		HeaderSeal = table.freeze({ 255, 50, 69 }),
		Icons = table.freeze({
			Destroy = "rbxassetid://106422234259024",
			Props = "rbxassetid://105829126141987",
			Orbs = "rbxassetid://140702803525657",
			Skills = "rbxassetid://105275767293859",
			Pull = "rbxassetid://122692977114736",
			Evolve = "rbxassetid://124022387700621",
			XpBar = "rbxassetid://89370440449733",
			Buff = "rbxassetid://121307218047431",
			Minutes = "rbxassetid://134978331169327",
		}),
		Done = table.freeze({ 124, 232, 60 }),
		Prize = table.freeze({ 255, 211, 110 }),
	}),
	-- aviso "YOU GOT +N SCRAP/GEARS" ao pegar presente/meta/bônus (Ui/RewardsData): sem caixa, ícone da moeda num
	-- disco dourado à esquerda e texto com contorno. Camada própria ACIMA das janelas (Menus = 20). Fica logo ABAIXO
	-- do banner de região (RegionBanner, embaixo do EVOLVE), para os dois nunca se cobrirem.
	RewardToast = table.freeze({
		DisplayOrder = 45, -- acima das janelas (20) e da tela de morte (40), abaixo dos números de feedback (50)
		Seconds = 2.5,
		Gap = 10, -- px de tela entre o fundo do banner de região e o topo do aviso
		Disc = 84, -- diâmetro do disco dourado (px de design)
		IconK = 0.7, -- ícone da moeda = fração do disco
		Space = 12, -- vão entre o disco e o texto
		Title = 26, -- "YOU GOT"
		Line = 40, -- "+50 SCRAP"
		TitleStroke = 3,
		LineStroke = 4,
		Ref = 540, -- lado menor da tela em que a escala é 1
		MinScale = 0.7,
		MaxScale = 1.3,
		Gold = table.freeze({ 255, 211, 110 }), -- cor do "YOU GOT"
		DiscFill = table.freeze({ 255, 190, 40 }),
		DiscLight = table.freeze({ 255, 238, 150 }), -- topo do degradê do disco
		DiscEdge = table.freeze({ 150, 86, 16 }),
		-- brilhinhas (losangos brancos) nos cantos do quadrado do disco, fora do círculo: { x, y, lado } em fração do disco
		Sparkles = table.freeze({
			table.freeze({ 0.88, 0.12, 0.16 }),
			table.freeze({ 0.1, 0.2, 0.11 }),
			table.freeze({ 0.92, 0.84, 0.1 }),
		}),
	}),
	-- janela REWARDS (Ui/RewardsMenu): raridade do presente pela posição na fila (cor do cartão + tamanho do ícone)
	RewardsMenu = table.freeze({
		-- cor do cartão por faixa de prêmio: roxo (tema da janela) para tempo/XP/Scrap, laranja com caixa, dourado o maior
		Band = table.freeze({ Base = "purple", Crate = "orange", Big = "gold" }),
		-- FREE GIFTS (13/12): o cartão mostra só a imagem do presente (a recompensa vem no aviso ao pegar)
		Gift = table.freeze({
			Icon = 52, -- imagem igual em todos, num quadrado th x th (margem igual); o texto fica no resto do cartão
			Waiting = 0.35, -- transparência da imagem enquanto conta o tempo (apagado)
			Opened = 0.6, -- transparência do presente já aberto
			Phase = 0.9, -- defasagem (rad) entre presentes prontos, por posição
			Speed = 6, -- rad/s do pulso
			Pulse = 0.12, -- aumento máximo de escala
			Sway = 6, -- balanço máx. (graus); 0 no tier Low
			HaloSize = 1.45, -- halo atrás do presente pronto (x imagem)
			HaloMin = 0.72, -- transparência do halo no ponto mais fraco/forte
			HaloMax = 0.9,
			HaloColor = table.freeze({ 255, 226, 110 }),
		}),
	}),
	-- botão do STARTER PACK (City/StarterHud): embaixo das DAILY GOALS (ou ao lado, se não couber acima do SKILL),
	-- no estilo do SKIP EVOLVE: W x H do botão (px de design), pílula do preço, escala mínima p/ o rótulo ficar >= 12 px
	StarterHud = table.freeze({
		Seconds = 900, -- fica na tela 15 min por entrada no jogo e some
		TimerSeconds = 30, -- contagem embaixo do botão no final
		W = 140, -- botão redondo: W = H (mesmas medidas do SKIP EVOLVE)
		H = 140,
		Top = 14, -- sobra em cima para o nome, que passa da borda do disco
		Gap = 8,
		MinScale = 0.45, -- disco >= ~63 px e nome >= 12 px no celular curto
		MaxScale = 1.75,
		Grow = 1.62,
		TouchRaise = 12, -- celular: o ponto-alvo inicial sobe tantos px (a varredura ainda evita tudo)
		Step = 8, -- passo da varredura (px)
		Center = table.freeze({ 0.42, 0.28, 0.58, 0.85 }), -- X0,Y0,X1,Y1 em fração da tela: tornado
	}),
	-- PODER em cima de cada tornado (City/PowerTags): só ícone e número, dano/s (Tornado.dps, o mesmo DAMAGE da NEW LEVEL).
	-- Fica logo ABAIXO da etiqueta "LV n" + vida do PvpClient (110x34, centrada no topo do tornado).
	PowerTag = table.freeze({
		W = 130,
		H = 52, -- px fixos na tela (BillboardGui não escala com a distância): ícone em cima, número embaixo
		IconSize = 28,
		Below = 1, -- quantas alturas da ficha abaixo do topo do tornado (vão de ~8 px até a etiqueta de nível)
		MaxDistance = 450, -- studs: longe disso some (custo e poluição)
		Icon = "rbxassetid://117106869734513", -- ícone da espada. Vazio = espada desenhada
		Every = 0.25, -- segundos entre atualizações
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
		IconSize = 38,
		IconGap = 6,
		Color = { 255, 216, 0 }, -- amarelo principal dos avisos (toast, COMING SOON, dicas)
		OutlineThickness = 4, -- contorno preto (cor em Screens.luau)
	},
	Combo = { W = 320, H = 60 },
	TouchPad = 8, -- folga em volta do botão de pulo do celular (px)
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
	-- região na carteira (WindClient): nome grande + "You're here!" em cima do Scrap; px de design (escala da carteira)
	RegionHud = table.freeze({ H = 56, Name = 36, Icon = "rbxassetid://95284492683774" }),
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
		Keep = table.freeze({ "RebirthGuide", "TouchGui", "CrateStrip" }), -- ScreenGuis que nunca somem: seta do guia, controles do celular
	}),
})
