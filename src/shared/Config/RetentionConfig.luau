--!strict
-- Retenção ("relógios"): presentes por tempo de jogo, quests rotativas, ficar no jogo. TODOS os números aqui; A CALIBRAR.
-- Prêmio em XpBar = fração da barra do nível ATUAL na hora de pegar. Scrap = inteiro.

local RetentionConfig = {
	-- Presentes por tempo de jogo NA SESSÃO (conta só com o tornado na partida; não salva, zera ao entrar de novo).
	-- 28/12 (usuário): XP de 1.5x a 2x, caixas e Scrap (500 a 2000) misturados, sem dois prêmios iguais seguidos.
	-- Reentrar zera o tempo: tudo menos o XP 1.5x vale UMA vez por dia (Retention.oncePerDay, salvo em Goals.Taken).
	-- Buff: 1.5x e 2x correm um depois do outro (Orbs.addBuff); teto de cada um: OrbConfig.Buff.RewardMaxSeconds.
	Gifts = table.freeze({
		table.freeze({ Minutes = 0, XpBar = 0, Scrap = 0, Buff = table.freeze({ Mult = 1.5, Seconds = 180 }) }),
		table.freeze({ Minutes = 3, XpBar = 0, Scrap = 500 }),
		table.freeze({ Minutes = 6, XpBar = 0, Scrap = 0, Buff = table.freeze({ Mult = 2, Seconds = 180 }) }),
		table.freeze({ Minutes = 10, XpBar = 0, Scrap = 1000 }),
		table.freeze({ Minutes = 15, XpBar = 0, Scrap = 0, Buff = table.freeze({ Mult = 2, Seconds = 600 }) }),
		table.freeze({ Minutes = 20, XpBar = 0, Scrap = 0, Gears = 5, Crate = "Neighborhood" }),
		table.freeze({ Minutes = 60, XpBar = 0, Scrap = 2000 }),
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
	-- Kind: "Houses", "Cars" e "Trees" = o que cada modelo derrubado conta (Kills abaixo), "People" = pessoas engolidas,
	-- "Orbs" = orbs de
	-- vento pegas, "Skills" = usos do Q, "Pull" = PULL solto, "Evolve" = níveis subidos no EVOLVE, "XpBar" = barras
	-- de XP enchidas (fração da barra do nível na hora), "Buff" = orbs de buff pegas, "Minutes" = minutos na partida.
	-- Text = o que a UI mostra. Prêmio: Scrap OU Gears, nunca XP (11/12: XpBar fica 0). Progresso salvo.
	-- 20/12: moeda pela posição da quest (ímpar Scrap, par Gears; antes do rebirth que abre Gears tudo é Scrap).
	-- Scales = true: contagem de destruição, a meta sobe com o nível do tornado NA HORA DO SORTEIO (fica salva).
	-- Sem Scales = meta fixa em todo nível (skill, PULL, evolve, barra de XP, buff, minutos).
	-- MinLevel = nível em que o tornado já quebra aquilo (MatchConfig.Resistance.MinLevel): abaixo dele não é sorteada.
	GoalCount = 3,
	-- Meta escalada = Target x min(1 + PerLevel x (nível - 1), Max). Nível 1 = Target; 2x no 8, 3x no 14, teto 4x (21+).
	-- 28/12 (usuário): sobe mais com o nível (era 0,1 e teto 2,5x).
	GoalScale = table.freeze({ PerLevel = 0.15, Max = 4 }),
	-- Prêmio da quest escalada = base x (meta / Target)^GoalRewardExponent: meta 2x => prêmio ~2,3x (Scrap e Gears).
	GoalRewardExponent = 1.2,
	-- Gears de uma quest de Gears (base, antes da escala). Rebirth dá 5, 15, 25...; GearCostByRarity (Common 90 ... Mythic 250 de 1★ a 5★).
	GoalGears = 2,
	-- Quests a mais pelo VIP (atributo PerkGoals, posto pelo PerkService). Teto do que o save aceita a mais.
	ExtraGoalsMax = 1,
	-- O que cada construção derrubada conta: por modelo, senão pela categoria (ModelCatalog). O resto não conta em quest.
	Kills = table.freeze({
		ByTemplate = table.freeze({
			House = "Houses",
			BigHouse = "Houses",
			Cottage = "Houses",
			Bungalow = "Houses",
			Villa = "Houses",
			BeachHouse = "Houses",
			Townhouse = "Houses",
			SnowCabin = "Houses",
		}),
		ByCategory = table.freeze({ Vehicle = "Cars", Tree = "Trees" }),
	}),
	-- META ÚNICA até o 1º rebirth (28/12): uma por vez, na faixa do topo; paga sozinha e passa à próxima. Começa quando o
	-- tutorial acaba. Kind como em Goals, mais "Level" = chegar ao nível Target. Antes de BuffLevel o prêmio é XP em dobro.
	Chain = table.freeze({
		BuffLevel = 5,
		Buff = table.freeze({ Mult = 2, Seconds = 30 }),
		Goals = table.freeze({
			table.freeze({ Kind = "Houses", Target = 5, Text = "SMASH 5 HOUSES", Scrap = 60 }),
			table.freeze({ Kind = "People", Target = 10, Text = "EAT 10 PEOPLE", Scrap = 60 }),
			table.freeze({ Kind = "Pull", Target = 3, Text = "USE PULL 3 TIMES", Scrap = 60 }),
			table.freeze({ Kind = "Cars", Target = 10, Text = "SMASH 10 CARS", Scrap = 80 }),
			table.freeze({ Kind = "Skills", Target = 3, Text = "USE YOUR SKILL 3 TIMES", Scrap = 80 }),
			table.freeze({ Kind = "Level", Target = 8, Text = "REACH LVL 8", Scrap = 160 }),
			table.freeze({ Kind = "Houses", Target = 20, Text = "SMASH 20 HOUSES", Scrap = 120 }),
			table.freeze({ Kind = "People", Target = 25, Text = "EAT 25 PEOPLE", Scrap = 120 }),
		}),
	}),
	Goals = table.freeze({
		table.freeze({
			Id = "Houses15",
			Kind = "Houses",
			Target = 15,
			Text = "Smash 15 houses",
			Scales = true,
			MinLevel = 4,
			XpBar = 0,
			Scrap = 35,
		}),
		table.freeze({
			Id = "Houses30",
			Kind = "Houses",
			Target = 30,
			Text = "Smash 30 houses",
			Scales = true,
			MinLevel = 4,
			XpBar = 0,
			Scrap = 60,
		}),
		table.freeze({
			Id = "Trees30",
			Kind = "Trees",
			Target = 30,
			Text = "Smash 30 trees",
			Scales = true,
			MinLevel = 3,
			XpBar = 0,
			Scrap = 30,
		}),
		table.freeze({
			Id = "Trees60",
			Kind = "Trees",
			Target = 60,
			Text = "Smash 60 trees",
			Scales = true,
			MinLevel = 3,
			XpBar = 0,
			Scrap = 50,
		}),
		table.freeze({
			Id = "Cars15",
			Kind = "Cars",
			Target = 15,
			Text = "Smash 15 cars",
			Scales = true,
			MinLevel = 2,
			XpBar = 0,
			Scrap = 50,
		}),
		table.freeze({
			Id = "Cars30",
			Kind = "Cars",
			Target = 30,
			Text = "Smash 30 cars",
			Scales = true,
			MinLevel = 2,
			XpBar = 0,
			Scrap = 90,
		}),
		table.freeze({
			Id = "People25",
			Kind = "People",
			Target = 25,
			Text = "Eat 25 people",
			Scales = true,
			MinLevel = 1,
			XpBar = 0,
			Scrap = 50,
		}),
		table.freeze({
			Id = "People60",
			Kind = "People",
			Target = 60,
			Text = "Eat 60 people",
			Scales = true,
			MinLevel = 1,
			XpBar = 0,
			Scrap = 100,
		}),
		table.freeze({
			Id = "Orbs10",
			Kind = "Orbs",
			Target = 10,
			Text = "Collect 10 wind orbs",
			Scales = true,
			XpBar = 0,
			Scrap = 50,
		}),
		table.freeze({
			Id = "Orbs30",
			Kind = "Orbs",
			Target = 30,
			Text = "Collect 30 wind orbs",
			Scales = true,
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
