--!strict
-- Loja animada (client/Ui/ShopFx): abrir/fechar, cabeçalho, cartões e compra. Tempos em s; medidas em px do desenho.
return table.freeze({
	Panel = table.freeze({
		Open = 0.3,
		Close = 0.2,
		From = 0.72, -- escala inicial ao abrir
		To = 0.08, -- ao fechar: encolhe até sumir
		Dim = 0.35, -- transparência do fundo escuro
		PieceFrom = 0.55, -- título, abas e X
		PieceTime = 0.2,
		Stagger = 0.02,
		PaneFrom = 0.82, -- área dos cartões
		PaneDelay = 0.09,
		PaneTo = 0.7,
		CloseTurn = 22, -- graus que o X inclina
		Rim = 0.45, -- brilho que varre a moldura
		RimWidth = 4,
		RimRadius = 24,
	}),
	-- rolagem: só ajusta depois de Quiet s parada e se faltar no máximo Near (fração da página)
	Scroll = table.freeze({ Quiet = 0.3, Near = 0.1, Time = 0.22 }),
	-- barra de rolagem: trilho com contorno à direita dos cartões (X = borda esquerda na janela); Hit = largura que aceita
	-- clique e arrasto; Min = altura mínima da barra (fração do trilho)
	Zoom = table.freeze({ Min = 0.8, Max = 2.5, Wheel = 1.12 }), -- prévia de skin: roda e pinça (client/Ui/SkinZoom)
	Rail = table.freeze({ X = 632, W = 17, Pad = 3, Stroke = 3, Hit = 36, Min = 0.2, Color = "23262F" }),
	Header = table.freeze({
		Tile = 28, -- igual ao TileSize de Style.studs
		Drift = 7,
		Sheen = 1.1,
		SheenRest = 2.6,
		Tilt = 16,
		TiltIn = 0.12,
		TiltOut = 1,
		TiltEvery = 3.2,
	}),
	-- três camadas com velocidades diferentes
	Back = table.freeze({
		Cell = 44,
		Checker = 0.9, -- transparência dos quadrados claros
		CheckerTime = 5.5,
		GlowClear = 0.76,
		GlowTime = 3.8,
		Gloss = 1.7,
		GlossRest = 2.4,
		GlossClear = 0.8,
		Angle = 20,
	}),
	Art = table.freeze({
		Shade = "D6CCCC", -- a arte fica um pouco mais escura para o reflexo branco aparecer
		Sheen = 1.2,
		SheenRest = 1.9,
		Pop = 1.4,
		PopTime = 0.5,
	}),
	-- jeito de cada arte: vai até X/Y (px) e volta em Time; gira de -Turn a Turn em TurnTime; Grow = quanto cresce
	Motions = table.freeze({
		Sway = table.freeze({ X = 0, Y = -5, Time = 1.15, Turn = 4, TurnTime = 1.7, Grow = 1 }),
		Drift = table.freeze({ X = 4, Y = -6, Time = 1.9, Turn = 6, TurnTime = 2.6, Grow = 1.04 }),
		Hop = table.freeze({ X = 0, Y = -5, Time = 0.42, Turn = 5, TurnTime = 0.84, Grow = 1 }),
		Rock = table.freeze({ X = 0, Y = 0, Time = 1, Turn = 24, TurnTime = 1.6, Grow = 1.03 }),
		Beat = table.freeze({ X = 0, Y = -1, Time = 0.62, Turn = 3, TurnTime = 1.9, Grow = 1.13 }),
		Dash = table.freeze({ X = 5, Y = 0, Time = 0.38, Turn = 6, TurnTime = 0.76, Grow = 1 }),
		Tick = table.freeze({ X = 0, Y = 0, Time = 0.5, Turn = 11, TurnTime = 0.3, Grow = 1.05 }),
	}),
	-- por oferta (Key): movimento da arte e cores das partículas; Round = confete redondo, sem Round = losango
	Cards = table.freeze({
		Starter = table.freeze({ Motion = "Sway", Tint = table.freeze({ "FFE27A", "FFFFFF" }), Glow = "FFB03A" }),
		DoubleScrap = table.freeze({ Motion = "Hop", Tint = table.freeze({ "FFD9A0", "FFFFFF" }), Glow = "FFD070" }),
		DoubleGears = table.freeze({ Motion = "Rock", Tint = table.freeze({ "A9C8FF", "FFFFFF" }), Glow = "7FD0FF" }),
		LuckyDrops = table.freeze({ Motion = "Drift", Tint = table.freeze({ "7CFF8A", "FFE27A" }), Glow = "FF9ADD" }),
		QuickSkill = table.freeze({ Motion = "Tick", Tint = table.freeze({ "FFE27A", "D0B0FF" }), Glow = "D88CFF" }),
		TurboWind = table.freeze({ Motion = "Dash", Tint = table.freeze({ "BDF3FF", "FFFFFF" }), Glow = "7FFFF0" }),
		FastEvolve = table.freeze({ Motion = "Dash", Tint = table.freeze({ "BDF3FF", "FFFFFF" }), Glow = "7FFFF0" }),
		AutoCrate = table.freeze({ Motion = "Hop", Tint = table.freeze({ "FFD9A0", "FFFFFF" }), Glow = "FFD070" }),
		VIP = table.freeze({ Motion = "Beat", Tint = table.freeze({ "FFE27A", "FFFFFF" }), Glow = "FFE27A" }),
		BundleCandy = table.freeze({
			Motion = "Drift",
			Tint = table.freeze({ "FFA6DE", "FFFFFF", "8FE9FF", "FFE27A" }),
			Glow = "FFB3E6",
			Round = true,
		}),
		BundleDragon = table.freeze({
			Motion = "Sway",
			Tint = table.freeze({ "D6C4FF", "FFFFFF", "7FE4FF" }),
			Glow = "5FA8FF",
		}),
		Forever = table.freeze({ Motion = "Beat", Tint = table.freeze({ "FFE27A", "D0B0FF" }), Glow = "FFE27A" }),
		PackScrap = table.freeze({ Motion = "Hop", Tint = table.freeze({ "FFD9A0", "FFFFFF" }), Glow = "FFB36A" }),
		PackGears = table.freeze({ Motion = "Beat", Tint = table.freeze({ "BDF3FF", "FFFFFF" }), Glow = "5FC8FF" }),
		AdminXp = table.freeze({ Motion = "Beat", Tint = table.freeze({ "FFE27A", "D0B0FF" }), Glow = "FF9ADD" }),
		AdminScrap = table.freeze({ Motion = "Hop", Tint = table.freeze({ "FFD9A0", "FFFFFF" }), Glow = "FFB36A" }),
		AdminCow = table.freeze({
			Motion = "Hop",
			Tint = table.freeze({ "FFFFFF", "FFB3D9" }),
			Glow = "FF9ADD",
			Round = true,
		}),
		AdminShark = table.freeze({
			Motion = "Dash",
			Tint = table.freeze({ "9FE8FF", "FFFFFF" }),
			Glow = "5FC8FF",
			Round = true,
		}),
		AdminMeteor = table.freeze({ Motion = "Tick", Tint = table.freeze({ "FF9A3D", "FFE27A" }), Glow = "FF7A3D" }),
		AdminParty = table.freeze({
			Motion = "Drift",
			Tint = table.freeze({ "FF7AC8", "FFE27A", "7FE4FF" }),
			Glow = "FF7AC8",
			Round = true,
		}),
	}),
	-- cartões de 3 por linha: tudo menor, porque aparecem vários juntos
	Small = table.freeze({ Below = 300, Cell = 28, Every = 2.6, Bit = 0.75, Reach = 0.5, Count = 0.4, Ring = 1.25 }),
	-- cartões vizinhos nunca andam juntos: cada um começa depois e tem a própria velocidade
	Phase = table.freeze({ Delay = 0.17, Speed = 0.12, Steps = 5 }),
	Button = table.freeze({
		Hover = 1.06,
		Press = 0.88,
		Lift = 3,
		Release = 0.28,
		Gloss = 1.3,
		GlossRest = 1.8,
		GlossClear = 0.55,
		Squash = 0.94, -- enquanto espera o Roblox
		Flash = "5CFF7A",
		FlashTime = 0.9,
		Veil = 0.45,
	}),
	Particles = table.freeze({
		Edge = 14, -- distância mínima da borda do cartão (moldura 7 + meia faísca)
		Cap = 60, -- peças criadas no máximo (reaproveitadas)
		Every = 0.34,
		LowEvery = 0.9,
		Life = 2.6,
		Rise = 95,
		Size = 17, -- ícones; os brilhos são menores
		Glint = 7,
		GlintLife = 0.45,
		Gold = "FFE27A", -- brilho dourado da compra
		Open = 14,
		Bought = 34,
		LowShare = 0.5, -- rajadas no tier Low
		Near = 55,
		Far = 190,
		BurstLife = 0.85,
	}),
	Buy = table.freeze({
		PromptSeconds = 120, -- sem resposta do Roblox: o botão volta ao normal
		PaidSeconds = 20, -- pago, esperando o servidor entregar
		Show = 1.6, -- "PURCHASED!" na tela antes de a página ser refeita
	}),
})
