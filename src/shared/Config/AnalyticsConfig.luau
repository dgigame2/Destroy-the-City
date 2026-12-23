--!strict
-- Métricas (AnalyticsService): funil do início ao rebirth 10 e economia de Scrap/Gears.
-- Só o servidor envia, e só em jogo publicado (no Studio some sem erro). Limite do Roblox: 120 + 20 x CCU eventos/min.
return table.freeze({
	-- Funis (uma vez por jogador). Ordem = número do passo; passar um passo marca os anteriores.
	-- Mudou a ordem ou incluiu passo no meio: troque o Name (o painel guarda o número, não o nome antigo).
	-- FirstCrate é um funil à parte: quem não compra caixa também chega ao rebirth 2 e contaria como comprador.
	Funnels = table.freeze({
		table.freeze({
			Name = "Progress",
			Steps = table.freeze({
				"Joined",
				"FirstDestroy",
				"Level2",
				"Level3",
				"Level4",
				"Level5",
				"Level8",
				"Level12",
				"Rebirth1",
				"Rebirth2",
				"Rebirth3",
				"Rebirth5",
				"Rebirth10",
			}),
		}),
		-- Só quem nunca jogou (veterano não conta): onde o novato para nos primeiros minutos. Cada passo sai também como
		-- evento TutorialStep, com os segundos desde a entrada, o aparelho e TutorialConfig.Version.
		table.freeze({
			Name = "Newcomer",
			Newcomer = true,
			Steps = table.freeze({
				"SaveLoaded",
				"Spawned",
				"GameplayReady",
				"FirstMove",
				"FirstDamage",
				"FirstDestroy",
				"BarFull",
				"Level2",
				"Level4",
			}),
		}),
		table.freeze({ Name = "FirstCrate", Steps = table.freeze({ "Rebirth1", "FirstCrate" }) }),
	}),
	MoveStuds = 4, -- andar isto desde que ganhou o controle = FirstMove
	FunnelSession = "first", -- id fixo: o funil conta só a 1ª vez de cada jogador
	-- Passos que vêm de um atributo do jogador: { atributo, valor mínimo, passo }
	Levels = table.freeze({
		table.freeze({ Attribute = "TornadoLevel", Min = 2, Step = "Level2" }),
		table.freeze({ Attribute = "TornadoLevel", Min = 3, Step = "Level3" }),
		table.freeze({ Attribute = "TornadoLevel", Min = 4, Step = "Level4" }),
		table.freeze({ Attribute = "TornadoLevel", Min = 5, Step = "Level5" }),
		table.freeze({ Attribute = "TornadoLevel", Min = 8, Step = "Level8" }),
		table.freeze({ Attribute = "TornadoLevel", Min = 12, Step = "Level12" }),
		table.freeze({ Attribute = "Rebirths", Min = 1, Step = "Rebirth1" }),
		table.freeze({ Attribute = "Rebirths", Min = 2, Step = "Rebirth2" }),
		table.freeze({ Attribute = "Rebirths", Min = 3, Step = "Rebirth3" }),
		table.freeze({ Attribute = "Rebirths", Min = 5, Step = "Rebirth5" }),
		table.freeze({ Attribute = "Rebirths", Min = 10, Step = "Rebirth10" }),
	}),
	-- Economia: atributo do jogador = moeda. Ganhos/gastos somam e saem juntos a cada FlushSeconds (e ao sair).
	Currencies = table.freeze({ Scrap = "Scrap", Gears = "Gears" }),
	FlushSeconds = 30,
})
