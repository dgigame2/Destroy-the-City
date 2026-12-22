--!strict
-- Aba única de recompensas grátis (REWARDS): login diário, presentes por tempo de jogo e metas do dia.
-- Os números dos prêmios são da retenção (Config/RetentionConfig, servidor); aqui só o que é da tela.

return table.freeze({
	-- atributo do jogador que a sessão tutorial liga enquanto o tutorial roda: a UI some e não abre sozinha
	TutorialFlag = "TutorialActive",
	BigScrap = 1000, -- card do DAILY: a partir daqui o ícone é a montanha de Scrap (antes do VIP)
	EscSeconds = 6, -- quanto tempo o aviso "nível salvo" fica depois de fechar o menu do Roblox (ESC)
	AutoOpenDelay = 2.5, -- segundos depois da 1ª destruição da sessão até abrir sozinha (1x por dia, fora do tutorial)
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
	}),
	-- texto de cada tipo de meta (Kind em RetentionConfig.Goals); %d = alvo
	GoalText = table.freeze({
		Destroy = "Destroy %d buildings",
		Props = "Smash %d small objects",
		Orbs = "Collect %d wind orbs",
		Skills = "Use your skill %d times",
	}),
})
