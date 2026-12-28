--!strict
-- Aba única de recompensas grátis (REWARDS): login diário, presentes por tempo de jogo e metas do dia.
-- Os números dos prêmios são da retenção (Config/RetentionConfig, servidor); aqui só o que é da tela.

return table.freeze({
	-- atributo do jogador que a sessão tutorial liga enquanto o tutorial roda: a UI some
	TutorialFlag = "TutorialActive",
	BigScrap = 1000, -- card do DAILY: a partir daqui o ícone é a montanha de Scrap (antes do VIP)
	EscSeconds = 6, -- quanto tempo o aviso "nível salvo" fica depois de fechar o menu do Roblox (ESC)
	-- faixas rolando atrás do menu do Roblox (Ui/PauseMarquee). Height = fração da tela; Unit e Speed em alturas da faixa
	Marquee = table.freeze({
		TopText = "DAILY REWARDS WAITING!",
		BottomText = "YOUR LEVEL IS SAVED, COME BACK!",
		Icon = "rbxassetid://135004560801619", -- presente (mesmo do Free Gifts)
		Color = { 255, 170, 24 },
		Height = 0.085,
		MinPx = 34,
		MaxPx = 80,
		Unit = 11,
		Speed = 1.6,
		SlideSeconds = 0.3,
		DisplayOrder = 20,
		-- SPRINT grátis (atributo SprintOffer): estas trocam as de cima; nunca as duas juntas
		Sprint = table.freeze({
			TopText = 'WAIT! <font color="#FFE14A">FREE SPRINT</font>',
			BottomText = 'CLOSE MENU TO <font color="#FFE14A">CLAIM</font>',
			Icon = "rbxassetid://87919929212946", -- tênis (MonetizationConfig.Icons.TurboWind)
			Color = { 28, 172, 240 },
			Unit = 9,
		}),
	}),
	-- texto de cada tipo de meta (Kind em RetentionConfig.Goals); %d = alvo
	GoalText = table.freeze({
		Houses = "Smash %d houses",
		Cars = "Smash %d cars",
		Trees = "Smash %d trees",
		People = "Eat %d people",
		Orbs = "Collect %d wind orbs",
		Skills = "Use your skill %d times",
	}),
})
