--!strict
-- Métricas (AnalyticsService): funil dos primeiros minutos e economia de Scrap/Gears.
-- Só o servidor envia, e só em jogo publicado (no Studio some sem erro). Limite do Roblox: 120 + 20 x CCU eventos/min.
return table.freeze({
	-- Funil do início (uma vez por jogador). Ordem = número do passo; passar um passo marca os anteriores.
	Funnel = "FirstMinutes",
	FunnelSession = "first", -- id fixo: o funil conta só a 1ª vez de cada jogador
	Steps = table.freeze({ "Joined", "FirstDestroy", "Level2", "Level5", "Rebirth1" }),
	-- Passos que vêm de um atributo do jogador: { atributo, valor mínimo, passo }
	Levels = table.freeze({
		table.freeze({ Attribute = "TornadoLevel", Min = 2, Step = "Level2" }),
		table.freeze({ Attribute = "TornadoLevel", Min = 5, Step = "Level5" }),
		table.freeze({ Attribute = "Rebirths", Min = 1, Step = "Rebirth1" }),
	}),
	-- Economia: atributo do jogador = moeda. Ganhos/gastos somam e saem juntos a cada FlushSeconds (e ao sair).
	Currencies = table.freeze({ Scrap = "Scrap", Gears = "Gears" }),
	FlushSeconds = 30,
})
