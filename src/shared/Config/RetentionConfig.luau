--!strict
-- Retenção ("relógios"): presentes por tempo de jogo, quests rotativas, ficar no jogo. TODOS os números aqui; A CALIBRAR.
-- Prêmio em XpBar = fração da barra do nível ATUAL na hora de pegar. Scrap = inteiro.

local RetentionConfig = {
	-- Presentes por tempo de jogo NA SESSÃO (conta só com o tornado na partida; não salva, zera ao entrar de novo).
	-- 21/12 (usuário): 10 min iniciais = XP 1.5x leve (pode ainda não ter rebirth); meio = Scrap, Gears e caixa;
	-- fim = XP 2x com caixa. Os presentes zeram ao reentrar: Scrap e Gears ficam pequenos e só nos do meio. Farm máximo
	-- reentrando: 800 Scrap/h (ciclos de 15 min) ou 600 Scrap + 3 Neighborhood + 15 Gears/h (ciclos de 20 min).
	-- Buff: 1.5x e 2x correm um depois do outro (Orbs.addBuff); teto de cada um: OrbConfig.Buff.RewardMaxSeconds.
	Gifts = table.freeze({
		table.freeze({ Minutes = 1, XpBar = 0, Scrap = 0, Buff = table.freeze({ Mult = 1.5, Seconds = 180 }) }),
		table.freeze({ Minutes = 3, XpBar = 0, Scrap = 0, Buff = table.freeze({ Mult = 1.5, Seconds = 300 }) }),
		table.freeze({ Minutes = 6, XpBar = 0, Scrap = 0, Buff = table.freeze({ Mult = 1.5, Seconds = 300 }) }),
		table.freeze({ Minutes = 10, XpBar = 0, Scrap = 0, Buff = table.freeze({ Mult = 1.5, Seconds = 600 }) }),
		table.freeze({ Minutes = 15, XpBar = 0, Scrap = 200 }),
		table.freeze({ Minutes = 20, XpBar = 0, Scrap = 0, Gears = 5, Crate = "Neighborhood" }),
		table.freeze({
			Minutes = 60,
			XpBar = 0,
			Scrap = 0,
			Crate = "Airport",
			Buff = table.freeze({ Mult = 2, Seconds = 900 }),
		}),
		table.freeze({
			Minutes = 90,
			XpBar = 0,
			Scrap = 0,
			Crate = "Airport",
			Buff = table.freeze({ Mult = 2, Seconds = 1200 }),
		}),
	}),

	-- SCRAP OFFLINE (21/12): por hora fora = PerHour + PerRebirth x (rebirths - 1); nada antes do rebirth 1 (Scrap ainda
	-- fechado). Fora menos de MinSeconds não paga; conta no máximo MaxSeconds. Conta: só destruindo, o bot do xprate
	-- (x0,6, sem objetos nem quests) ganha ~1770 Scrap/h no R1, 3720 no R4 e 8950 no R7; offline dá 60, 150 e 240/h
	-- (3 a 4%). 8 h fora no R1 = 480 Scrap, ~16 min jogando. A CALIBRAR com o ganho medido em Play.
	Offline = table.freeze({ PerHour = 60, PerRebirth = 30, MinSeconds = 600, MaxSeconds = 8 * 3600 }),

	-- QUESTS rotativas (antes "metas do dia"): GoalCount ativas ao mesmo tempo, sorteadas de Goals sem repetir as ativas.
	-- CLAIM (quest completa) paga na hora e TROCA aquela quest por outra sorteada. Sem limite por dia: prêmio pequeno.
	-- Kind: "Destroy" = construções que caem (classe 1+), "Props" = objetos pequenos (classe 0), "Orbs" = orbs de
	-- vento pegas, "Skills" = usos do Q, "Pull" = PULL solto, "Evolve" = níveis subidos no EVOLVE, "XpBar" = barras
	-- de XP enchidas (fração da barra do nível na hora), "Buff" = orbs de buff pegas, "Minutes" = minutos na partida.
	-- Text = o que a UI mostra. Prêmio: Scrap OU Gears, nunca XP (11/12: XpBar fica 0). Progresso salvo.
	-- 20/12: moeda pela posição da quest (ímpar Scrap, par Gears; antes do rebirth que abre Gears tudo é Scrap).
	-- Scales = true: contagem de destruição, a meta sobe com o nível do tornado NA HORA DO SORTEIO (fica salva).
	-- Sem Scales = meta fixa em todo nível (orbs, skill, PULL, evolve, barra de XP, buff, minutos).
	GoalCount = 3,
	-- Meta escalada = Target x min(1 + PerLevel x (nível - 1), Max). Nível 1 = Target; teto 2,5x (nível 16+).
	GoalScale = table.freeze({ PerLevel = 0.1, Max = 2.5 }),
	-- Prêmio da quest escalada = base x (meta / Target)^GoalRewardExponent: meta 2x => prêmio ~2,3x (Scrap e Gears).
	GoalRewardExponent = 1.2,
	-- Gears de uma quest de Gears (base, antes da escala). Rebirth dá 5, 15, 25...; GearCostByRarity (Common 90 ... Mythic 250 de 1★ a 5★).
	GoalGears = 2,
	-- Quests a mais pelo VIP (atributo PerkGoals, posto pelo PerkService). Teto do que o save aceita a mais.
	ExtraGoalsMax = 1,
	Goals = table.freeze({
		table.freeze({
			Id = "Destroy30",
			Kind = "Destroy",
			Target = 30,
			Text = "Destroy 30 buildings",
			Scales = true,
			XpBar = 0,
			Scrap = 60,
		}),
		table.freeze({
			Id = "Destroy80",
			Kind = "Destroy",
			Target = 80,
			Text = "Destroy 80 buildings",
			Scales = true,
			XpBar = 0,
			Scrap = 150,
		}),
		table.freeze({
			Id = "Props60",
			Kind = "Props",
			Target = 60,
			Text = "Smash 60 small objects",
			Scales = true,
			XpBar = 0,
			Scrap = 50,
		}),
		table.freeze({
			Id = "Props150",
			Kind = "Props",
			Target = 150,
			Text = "Smash 150 small objects",
			Scales = true,
			XpBar = 0,
			Scrap = 120,
		}),
		table.freeze({
			Id = "Orbs10",
			Kind = "Orbs",
			Target = 10,
			Text = "Collect 10 wind orbs",
			XpBar = 0,
			Scrap = 50,
		}),
		table.freeze({
			Id = "Orbs30",
			Kind = "Orbs",
			Target = 30,
			Text = "Collect 30 wind orbs",
			XpBar = 0,
			Scrap = 120,
		}),
		table.freeze({
			Id = "Skills5",
			Kind = "Skills",
			Target = 5,
			Text = "Use your Q skill 5 times",
			XpBar = 0,
			Scrap = 50,
		}),
		table.freeze({ Id = "Pull5", Kind = "Pull", Target = 5, Text = "Use PULL 5 times", XpBar = 0, Scrap = 40 }),
		table.freeze({ Id = "Pull15", Kind = "Pull", Target = 15, Text = "Use PULL 15 times", XpBar = 0, Scrap = 100 }),
		table.freeze({ Id = "Evolve1", Kind = "Evolve", Target = 1, Text = "Evolve 1 time", XpBar = 0, Scrap = 80 }),
		table.freeze({ Id = "XpBar1", Kind = "XpBar", Target = 1, Text = "Fill 1 XP bar", XpBar = 0, Scrap = 70 }),
		table.freeze({ Id = "Buff1", Kind = "Buff", Target = 1, Text = "Grab 1 buff orb", XpBar = 0, Scrap = 50 }),
		table.freeze({
			Id = "Play5",
			Kind = "Minutes",
			Target = 5,
			Text = "Play for 5 minutes",
			XpBar = 0,
			Scrap = 60,
		}),
	}),

	-- "Fique no jogo" (ESC/sair): bônus pequeno, no máximo 1 vez a cada StayCooldown segundos (por jogador, por sessão).
	-- O 1º só vale depois de StayMinPlayed segundos jogados (não dá para abrir o ESC ao entrar e pegar).
	Stay = table.freeze({ XpBar = 0.03, Cooldown = 600, MinPlayed = 60 }),

	-- "Salvar agora": no mínimo SaveEvery segundos entre dois saves pedidos por um jogador.
	SaveEvery = 20,

	-- Pedidos ao remote: no máximo RemoteRate por segundo (rajada RemoteBurst) por jogador.
	RemoteRate = 2,
	RemoteBurst = 6,
}

return table.freeze(RetentionConfig)
