-- Retenção: presentes por tempo, metas do dia (sorteio, progresso, save), login, "fique no jogo".
local Retention = require("../src/shared/Logic/Retention")
local Config = require("../src/shared/Config/RetentionConfig")

local cfg = Config :: any

return function(t)
	t.test("6 presentes em ordem crescente de minutos (1/3/6/10/15/20)", function()
		t.equal(#cfg.Gifts, 6)
		for i = 2, #cfg.Gifts do
			t.truthy(cfg.Gifts[i].Minutes > cfg.Gifts[i - 1].Minutes)
		end
		t.equal(cfg.Gifts[1].Minutes, 1)
		t.equal(cfg.Gifts[6].Minutes, 20)
	end)

	t.test("presente só abre depois do tempo e só uma vez", function()
		local claimed = {}
		t.equal(#Retention.giftsReady(cfg, 59, claimed), 0)
		t.equal(#Retention.giftsReady(cfg, 60, claimed), 1)
		t.equal(Retention.claimGift(cfg, 59, claimed, 1), nil)
		t.truthy(Retention.claimGift(cfg, 60, claimed, 1))
		t.equal(Retention.claimGift(cfg, 600, claimed, 1), nil) -- já pego
		t.equal(#Retention.giftsReady(cfg, 20 * 60, claimed), 5)
	end)

	t.test("presente: índice lixo é recusado", function()
		local claimed = {}
		t.equal(Retention.claimGift(cfg, 9999, claimed, 0), nil)
		t.equal(Retention.claimGift(cfg, 9999, claimed, 7), nil)
		t.equal(Retention.claimGift(cfg, 9999, claimed, 1.5), nil)
		t.equal(Retention.claimGift(cfg, 9999, claimed, "1"), nil)
		t.equal(Retention.claimGift(cfg, 9999, claimed, 0 / 0), nil)
	end)

	t.test("metas: 3 ids diferentes, de tipos diferentes, iguais para o mesmo jogador no mesmo dia", function()
		local a, b = Retention.newGoals(), Retention.newGoals()
		t.truthy(Retention.ensureDay(cfg, a, 20000, 123))
		Retention.ensureDay(cfg, b, 20000, 123)
		t.equal(#a.Ids, 3)
		t.equal(table.concat(a.Ids, ","), table.concat(b.Ids, ","))
		local kinds = {}
		for _, id in a.Ids do
			kinds[Retention.find(cfg, id).Kind] = true
		end
		local n = 0
		for _ in kinds do
			n += 1
		end
		t.equal(n, 3)
		t.equal(Retention.ensureDay(cfg, a, 20000, 123), false) -- mesmo dia: não mexe
	end)

	t.test("metas renovam ao mudar de dia (progresso volta a 0)", function()
		local g = Retention.newGoals()
		Retention.ensureDay(cfg, g, 100, 7)
		for _, k in { "Destroy", "Props", "Orbs", "Skills" } do
			Retention.progress(cfg, g, k, 5)
		end
		t.truthy(Retention.ensureDay(cfg, g, 101, 7))
		t.equal(g.Day, 101)
		for i = 1, 3 do
			t.equal(g.Progress[i], 0)
			t.equal(g.Claimed[i], false)
		end
	end)

	t.test("progresso só sobe e para no alvo; lixo é ignorado", function()
		local g = Retention.newGoals()
		Retention.ensureDay(cfg, g, 100, 7)
		local kind = Retention.find(cfg, g.Ids[1]).Kind
		local target = Retention.find(cfg, g.Ids[1]).Target
		t.equal(Retention.progress(cfg, g, kind, -5), false)
		t.equal(Retention.progress(cfg, g, kind, 0 / 0), false)
		t.equal(g.Progress[1], 0)
		Retention.progress(cfg, g, kind, 1)
		t.equal(g.Progress[1], 1)
		Retention.progress(cfg, g, kind, 1e9)
		t.equal(g.Progress[1], target)
		t.equal(Retention.progress(cfg, g, kind, 1), false)
	end)

	t.test("meta só paga completa e uma vez; prêmio das 3 só depois das 3", function()
		local g = Retention.newGoals()
		Retention.ensureDay(cfg, g, 100, 7)
		t.equal(Retention.claimGoal(cfg, g, 1), nil)
		for _, k in { "Destroy", "Props", "Orbs", "Skills" } do
			Retention.progress(cfg, g, k, 1e9)
		end
		t.truthy(Retention.claimGoal(cfg, g, 1))
		t.equal(Retention.claimGoal(cfg, g, 1), nil)
		t.equal(Retention.claimBonus(cfg, g), nil)
		t.truthy(Retention.claimGoal(cfg, g, 2))
		t.truthy(Retention.claimGoal(cfg, g, 3))
		t.truthy(Retention.claimBonus(cfg, g))
		t.equal(Retention.claimBonus(cfg, g), nil)
		t.equal(Retention.claimGoal(cfg, g, 4), nil)
		t.equal(Retention.claimGoal(cfg, g, "x"), nil)
	end)

	t.test("trocar meta: outra id, progresso 0, não repete as outras; meta pega não troca", function()
		local g = Retention.newGoals()
		Retention.ensureDay(cfg, g, 100, 7)
		local old = g.Ids[2]
		Retention.progress(cfg, g, Retention.find(cfg, old).Kind, 1)
		t.truthy(Retention.reroll(cfg, g, 2, 7))
		t.truthy(g.Ids[2] ~= old)
		t.equal(g.Progress[2], 0)
		t.equal(g.Rerolls, 1)
		t.truthy(g.Ids[1] ~= g.Ids[2] and g.Ids[3] ~= g.Ids[2])
		Retention.progress(cfg, g, Retention.find(cfg, g.Ids[1]).Kind, 1e9)
		Retention.claimGoal(cfg, g, 1)
		t.equal(Retention.reroll(cfg, g, 1, 7), false)
		t.equal(Retention.reroll(cfg, g, 9, 7), false)
	end)

	t.test(
		"sanitize: save velho/lixo vira padrão; progresso limitado ao alvo; id que saiu da Config zera tudo",
		function()
			t.equal(Retention.sanitize(cfg, nil).Day, -1)
			t.equal(Retention.sanitize(cfg, "x").Day, -1)
			t.equal(Retention.sanitize(cfg, { Day = 5, Ids = { "Nope", "Nope2", "Nope3" } }).Day, -1)
			local g = Retention.newGoals()
			Retention.ensureDay(cfg, g, 100, 7)
			g.Progress[1] = 999999
			g.Claimed[1] = true
			local back = Retention.sanitize(cfg, g)
			t.equal(back.Day, 100)
			t.equal(back.Progress[1], Retention.find(cfg, g.Ids[1]).Target)
			t.equal(back.Claimed[1], true)
			g.Progress[2] = -5
			g.Claimed[2] = true -- pega sem ter completado: lixo, não vale
			back = Retention.sanitize(cfg, g)
			t.equal(back.Progress[2], 0)
			t.equal(back.Claimed[2], false)
		end
	)

	t.test("login: dia 3/7 +24%, prévia de amanhã, sequência quebrada volta ao dia 1", function()
		local v = Retention.loginView(3, 500, 500, 7, 0.08)
		t.equal(v.Day, 3)
		t.equal(v.Pct, 24)
		t.equal(v.TomorrowDay, 4)
		t.equal(v.TomorrowPct, 32)
		t.truthy(v.Claimed)
		v = Retention.loginView(3, 499, 500, 7, 0.08) -- ainda não pegou hoje: seria o dia 4
		t.equal(v.Day, 4)
		t.equal(v.Claimed, false)
		v = Retention.loginView(3, 400, 500, 7, 0.08)
		t.equal(v.Day, 1)
		v = Retention.loginView(7, 500, 500, 7, 0.08)
		t.equal(v.TomorrowDay, 7)
		v = Retention.loginView(0, -1, 500, 7, 0.08) -- jogador novo
		t.equal(v.Day, 1)
		t.equal(v.Pct, 8)
		v = Retention.loginView(3, 501, 500, 7, 0.08) -- relógio recuou: o Wind.login não paga, então conta como pego
		t.truthy(v.Claimed)
	end)

	t.test("fique no jogo: espera o mínimo jogado e a recarga", function()
		local s = cfg.Stay
		t.equal(Retention.stayWait(cfg, 0, nil, 0), s.MinPlayed)
		t.equal(Retention.stayWait(cfg, s.MinPlayed, nil, 100), 0)
		t.equal(Retention.stayWait(cfg, 999, 100, 100 + s.Cooldown - 5), 5)
		t.equal(Retention.stayWait(cfg, 999, 100, 100 + s.Cooldown), 0)
	end)

	t.test("XP do prêmio: fração da barra, nunca 0", function()
		t.equal(Retention.xpOf(1000, 0.1), 100)
		t.equal(Retention.xpOf(3, 0.01), 1)
		t.equal(Retention.xpOf(1000, 0), 0)
	end)

	t.test("Config: toda meta tem alvo e prêmio positivos; ids únicos", function()
		local seen = {}
		for _, g in cfg.Goals do
			t.truthy(g.Target > 0 and g.XpBar > 0 and g.Scrap >= 0)
			t.equal(seen[g.Id], nil)
			seen[g.Id] = true
		end
		t.truthy(cfg.GoalCount <= #cfg.Goals)
	end)

	t.test("pegar todos (produto pago): ignora o tempo, só os que faltam, uma vez", function()
		local claimed = { [1] = true }
		t.equal(#Retention.claimAllGifts(cfg, claimed), 5)
		t.equal(#Retention.claimAllGifts(cfg, claimed), 0)
		t.equal(Retention.claimGift(cfg, 9999, claimed, 6), nil)
	end)

	t.test("VIP: 4ª meta sorteada depois não refaz as 3; save com 4 volta igual; teto do extra", function()
		t.equal(Retention.goalCount(cfg, nil), cfg.GoalCount)
		t.equal(Retention.goalCount(cfg, 1), cfg.GoalCount + 1)
		t.equal(Retention.goalCount(cfg, 99), cfg.GoalCount + cfg.ExtraGoalsMax)
		t.equal(Retention.goalCount(cfg, 0 / 0), cfg.GoalCount)
		local g = Retention.newGoals()
		Retention.ensureDay(cfg, g, 100, 7)
		Retention.progress(cfg, g, "Destroy", 5)
		local first = table.clone(g.Ids)
		local progress = table.clone(g.Progress)
		t.truthy(Retention.ensureDay(cfg, g, 100, 7, cfg.GoalCount + 1))
		t.equal(#g.Ids, cfg.GoalCount + 1)
		for i = 1, cfg.GoalCount do
			t.equal(g.Ids[i], first[i])
			t.equal(g.Progress[i], progress[i])
		end
		t.equal(table.find(first, g.Ids[cfg.GoalCount + 1]), nil)
		t.equal(Retention.ensureDay(cfg, g, 100, 7), false) -- VIP acabou: não tira a meta de hoje
		t.equal(#g.Ids, cfg.GoalCount + 1)
		local back = Retention.sanitize(cfg, g)
		t.equal(#back.Ids, cfg.GoalCount + 1)
		local bad = table.clone(g)
		bad.Ids = table.clone(g.Ids)
		bad.Ids[cfg.GoalCount + 2] = cfg.Goals[1].Id
		t.equal(#Retention.sanitize(cfg, bad).Ids, cfg.GoalCount + cfg.ExtraGoalsMax)
		t.truthy(Retention.ensureDay(cfg, g, 101, 7, cfg.GoalCount)) -- dia novo sem VIP: 3
		t.equal(#g.Ids, cfg.GoalCount)
	end)

	t.test("login VIP: Pct mostra o dobro", function()
		local v = Retention.loginView(3, 500, 500, 7, 0.08, 2)
		t.equal(v.Pct, 48)
		t.equal(v.TomorrowPct, 64)
		t.equal(Retention.loginView(3, 500, 500, 7, 0.08, nil).Pct, 24)
	end)
end
