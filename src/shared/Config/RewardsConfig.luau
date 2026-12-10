--!strict
-- Aba única de recompensas grátis (REWARDS): login diário, presentes por tempo de jogo e metas do dia.
-- Os números dos prêmios são da retenção (Config/RetentionConfig, servidor); aqui só o que é da tela.

return table.freeze({
	-- atributo do jogador que a sessão tutorial liga enquanto o tutorial roda: a UI some e não abre sozinha
	TutorialFlag = "TutorialActive",
	EscSeconds = 6, -- quanto tempo o aviso "nível salvo" fica depois de fechar o menu do Roblox (ESC)
	AutoOpenDelay = 2.5, -- segundos depois de entrar até abrir sozinha (1x por sessão, fora do tutorial)
	Hud = table.freeze({
		Size = 110, -- botão em px do mockup do HUD (x Style.hudScale), com piso e teto em px da tela
		MinPx = 56, -- piso: pílula com texto de ~13 px no celular curto
		MaxPx = 90,
		Gap = 12, -- vão entre o painel de XP e o botão
		Pill = 34, -- altura da contagem do próximo presente embaixo do botão (px do mockup)
	}),
	-- texto de cada tipo de meta (Kind em RetentionConfig.Goals); %d = alvo
	GoalText = table.freeze({
		Destroy = "Destroy %d buildings",
		Props = "Smash %d small objects",
		Orbs = "Collect %d wind orbs",
		Skills = "Use your skill %d times",
	}),
})
