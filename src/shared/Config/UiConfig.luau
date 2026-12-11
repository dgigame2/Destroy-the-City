--!strict
-- Medidas das interfaces, em pixels de um layout de referência 1280x720 (área abaixo da barra do Roblox).
-- Na tela real tudo é multiplicado por um UIScale (ver Logic/UiLayout).
-- Todo botão tem pelo menos 88 de altura: na menor escala (0.5) continua com 44px (tamanho do polegar).

return table.freeze({
	-- HUD igual ao mockup de 23/11 (peças em assets/ui/hud, geradas por gerar.py). Medidas em px do mockup
	-- (altura Ref); Style.hudScale converte para a tela.
	Hud = table.freeze({
		Ref = 1136,
		MinScale = 0.38, -- celular leve (12/12: HUD <= ~25% da tela); botões do menu têm piso próprio de toque
		WalletMin = 0.6, -- carteira (moedas) em celular: fração da escala do HUD, sobe até 1 em tela grande (dá vão ao SKIP)
		SkipMinTouch = 56, -- SKIP EVOLVE: diâmetro mínimo desenhado do disco (px)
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
		TopMinScale = 0.36, -- painel de XP na faixa de cima não encolhe além disto (texto de 34 px vira ~12 px)
		-- botões de toque (BLAST, SKILL): medidas em px para uma tela com o lado menor = Ref (iPhone 13, aprovado pelo
		-- usuário); em outro aparelho tudo multiplica por lado menor / Ref (mesma proporção da tela), entre Min e Max
		Touch = table.freeze({ Ref = 390, Min = 0.7, Max = 1.6 }), -- Max: no tablet (iPad 810) cresce menos (seria enorme)
		TouchHp = 0.5, -- a vida encolhe no toque (área do analógico)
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
	-- botão SKIP EVOLVE (Robux) só aparece depois de tantos segundos na mesma forma (09/12, a calibrar)
	SkipEvolveAfter = 120,
	-- "NEW LEVEL!" ao subir de nível: só texto e imagem, sem fundo, no centro da tela (px do mockup do HUD;
	-- escala = Style.hudScale * Scale, encolhe até não encostar no HUD, nos botões, no anel do analógico e no pulo).
	-- Layout de cima para baixo: título, nome da forma, imagem da forma, DAMAGE e HP (alturas em px do bloco).
	LevelUp = table.freeze({
		W = 440,
		Title = 56,
		Name = 40,
		Image = 290, -- caixa do brilho atrás do tornado
		Form = 270, -- imagem do tornado dentro do brilho
		Row = 34,
		Skip = 26, -- "CLICK TO SKIP"
		Gap = 8,
		Scale = 1,
		MinScale = 0.25,
		-- brilho atrás do tornado (cor da forma): discos com transparência (mais forte no meio) e raios girando
		Glow = table.freeze({ 0.86, 0.78, 0.66 }), -- transparência de cada disco, do maior para o menor
		Rays = 4, -- barras cruzadas (cada uma vira 2 raios)
		RayWidth = 26,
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
			"StarterHud",
		}), -- ScreenGuis que ela não cobre
		Hold = 3, -- segundos parada na tela depois da entrada (clique pula a qualquer momento)
		Fade = 0.18, -- saída: encolhe rápido (Quad In, sem overshoot)
		-- Entrada em etapas (segundos desde o início): brilho abre, título bate, tornado salta girando, onda e
		-- faíscas, nome sobe, linhas estouram uma a uma, "skip" aparece. Regras: docs/UI-GUIA.md, "Animação".
		Intro = table.freeze({
			Glow = table.freeze({ At = 0, Time = 0.35 }),
			Title = table.freeze({ At = 0.05, Time = 0.2, From = 2.4 }), -- From = escala inicial (bate de grande)
			Form = table.freeze({ At = 0.2, Time = 0.45, Spin = -35 }), -- Spin = graus de giro na entrada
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
	BuffHud = table.freeze({
		W = 220, -- px de design (x escala)
		-- 1ª ficha: o SEU PODER (espada + dano/s). false = some. Para mudar de lugar no futuro: aqui + BuffHud.place
		Power = true,
		Chip = 40, -- altura de cada ficha (poder e buffs). 3 fichas cabem acima do SKILL em 667x375
		Offer = 72, -- botão da oferta (texto + BUY dentro; >= 44 px na tela). Enquanto aparece, as fichas de buff somem
		Gap = 10,
		MinScale = 0.45, -- piso (celular leve: fichas ~20 px, texto ~9 px)
		OfferSeconds = 8, -- a oferta some sozinha
		Goal = table.freeze({ W = 140, H = 20, Gap = 3, Bar = 3, Text = 10, Hit = 36, Ref = 0.5 }), -- DAILY GOALS compactas, px REAIS (celular leve)
		In = 0.25, -- entra deslizando da direita
		Out = 0.15,
	}),
	-- janela REWARDS (Ui/RewardsMenu): raridade do presente pela posição na fila (cor do cartão + tamanho do ícone)
	RewardsMenu = table.freeze({
		Rarity = table.freeze({
			table.freeze({ Theme = "cyan", Icon = 32 }),
			table.freeze({ Theme = "purple", Icon = 36 }),
			table.freeze({ Theme = "orange", Icon = 40 }),
			table.freeze({ Theme = "red", Icon = 44 }),
		}),
	}),
	-- botão do STARTER PACK (City/StarterHud): embaixo das DAILY GOALS (ou ao lado, se não couber acima do SKILL),
	-- no estilo do SKIP EVOLVE: W x H do botão (px de design), pílula do preço, escala mínima p/ o rótulo ficar >= 12 px
	StarterHud = table.freeze({
		W = 112,
		H = 92,
		Gap = 8,
		MinScale = 0.6, -- rótulo ~9-10 px (secundário)
		MaxScale = 1.1,
		Grow = 1.3,
		Step = 8, -- passo da varredura (px)
		Center = table.freeze({ 0.42, 0.28, 0.58, 0.85 }), -- X0,Y0,X1,Y1 em fração da tela: tornado
	}),
	-- PODER em cima de cada tornado (City/PowerTags): espada + dano/s (Tornado.dps, o mesmo DAMAGE da NEW LEVEL).
	-- Fica logo ABAIXO da etiqueta "LV n" + vida do PvpClient (110x34, centrada no topo do tornado).
	PowerTag = table.freeze({
		W = 130,
		H = 28, -- px fixos na tela (BillboardGui não escala com a distância)
		Below = 1.45, -- quantas alturas da ficha abaixo do topo do tornado (vão de ~8 px até a etiqueta de nível)
		MaxDistance = 450, -- studs: longe disso some (custo e poluição)
		Icon = "", -- PEDIDO DE ASSET: ícone de espada (PNG 128x128, fundo transparente). Vazio = espada desenhada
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
