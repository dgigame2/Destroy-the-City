-- Retenção: presentes por tempo, quests rotativas (sorteio, progresso, CLAIM troca, save), login, "fique no jogo".
local Retention = require("../src/shared/Logic/Retention")
local Config = require("../src/shared/Config/RetentionConfig")

local cfg = Config :: any

return function(t)
	t.test("8 presentes em ordem crescente de minutos (1/3/6/10/15/20/60/90)", function()
		t.equal(#cfg.Gifts, 8)
		for i = 2, #cfg.Gifts do
			t.truthy(cfg.Gifts[i].Minutes > cfg.Gifts[i - 1].Minutes)
		end
		t.equal(cfg.Gifts[1].Minutes, 0) -- pronto assim que o tutorial termina
		t.equal(cfg.Gifts[7].Minutes, 60)
		t.equal(cfg.Gifts[8].Minutes, 90)
	end)

	t.test("presentes: XP, Scrap e caixa misturados; Scrap de 500 a 2000; nunca dois iguais seguidos", function()
		local WindConfig = require("../src/shared/Config/WindConfig")
		local crates = {}
		for _, crate in WindConfig.Crates do
			crates[crate.Id] = true
		end
		local before = nil
		for _, gift in cfg.Gifts do
			local kind = if gift.Crate then "crate" elseif gift.Scrap > 0 then "scrap" else "xp"
			t.truthy(kind ~= before)
			before = kind
			t.truthy(gift.Crate == nil or crates[gift.Crate] == true)
			t.truthy(gift.Scrap == 0 or (gift.Scrap >= 500 and gift.Scrap <= 2000))
			t.truthy(gift.Buff == nil or (gift.Buff.Mult >= 1.5 and gift.Buff.Mult <= 2))
		end
	end)

	t.test("presente bom vale uma vez por dia, mesmo reentrando; save lixo não quebra", function()
		t.equal(Retention.oncePerDay(cfg.Gifts[1]), false) -- 1.5x pode de novo
		for i = 2, #cfg.Gifts do
			t.equal(Retention.oncePerDay(cfg.Gifts[i]), true)
		end
		local goals = Retention.newGoals()
		t.equal(Retention.takenToday(goals, 2, 500), false)
		Retention.markTaken(goals, 2, 500)
		Retention.markTaken(goals, 4, 500)
		local loaded = Retention.sanitize(cfg, goals)
		t.equal(Retention.takenToday(loaded, 2, 500), true)
		t.equal(Retention.takenToday(loaded, 3, 500), false)
		t.equal(Retention.takenToday(loaded, 2, 501), false) -- outro dia
		Retention.markTaken(loaded, 3, 501)
		t.equal(Retention.takenToday(loaded, 2, 501), false)
		t.equal(Retention.takenToday(loaded, 3, 501), true)
		t.equal(Retention.sanitize(cfg, { Ids = {}, Taken = { Day = "x", Gifts = 3 } }).Taken, nil)
		t.equal(#(Retention.sanitize(cfg, { Taken = { Day = 5, Gifts = { 99, "a", 2, 2 } } }).Taken :: any).Gifts, 1)
		t.equal(Retention.takenToday(nil, 2, 500), false)
	end)

	t.test("presente só abre depois do tempo e só uma vez", function()
		local claimed = {}
		t.equal(#Retention.giftsReady(cfg, 0, claimed), 1) -- o 1º já nasce pronto
		t.equal(#Retention.giftsReady(cfg, 180, claimed), 2)
		t.equal(Retention.claimGift(cfg, 179, claimed, 2), nil)
		t.truthy(Retention.claimGift(cfg, 60, claimed, 1))
		t.equal(Retention.claimGift(cfg, 600, claimed, 1), nil) -- já pego
		t.equal(#Retention.giftsReady(cfg, 20 * 60, claimed), 5)
	end)

	t.test("presente: índice lixo é recusado", function()
		local claimed = {}
		t.equal(Retention.claimGift(cfg, 9999, claimed, 0), nil)
		t.equal(Retention.claimGift(cfg, 9999, claimed, 9), nil)
		t.equal(Retention.claimGift(cfg, 9999, claimed, 1.5), nil)
		t.equal(Retention.claimGift(cfg, 9999, claimed, "1"), nil)
		t.equal(Retention.claimGift(cfg, 9999, claimed, 0 / 0), nil)
	end)

	t.test("Scrap offline: mínimo fora, teto de 8 h, nada antes do rebirth 1 e lixo no save = 0", function()
		local now = 1_800_000_000
		local function away(seconds, rebirths)
			return Retention.offlineScrap(cfg, now - seconds, now, rebirths)
		end
		t.equal(away(599, 1), 0)
		t.equal(away(600, 1), 10)
		t.equal(away(8 * 3600, 1), 480)
		t.equal(away(30 * 86400, 1), 480)
		t.equal(away(8 * 3600, 4), 1200)
		t.equal(away(8 * 3600, 0), 0)
		t.equal(away(-3600, 1), 0) -- relógio do outro servidor adiantado
		for _, bad in { "x", 0, -5, 0 / 0, math.huge, {} } do
			t.equal(Retention.offlineScrap(cfg, bad, now, 1), 0)
		end
		t.equal(Retention.offlineScrap(cfg, nil, now, 1), 0) -- save antigo ou jogador novo
	end)

	-- quest ativa `i` completa (Progress = Target)
	local function finish(g, i)
		g.Active = i
		g.Progress[i] = Retention.find(cfg, g.Ids[i]).Target
	end

	-- nunca duas quests do mesmo tipo ativas
	local function kindsUnique(g): boolean
		local seen = {}
		for _, id in g.Ids do
			local kind = Retention.find(cfg, id).Kind
			if seen[kind] then
				return false
			end
			seen[kind] = true
		end
		return true
	end

	t.test("quests: 3 ids diferentes, de tipos diferentes; fill não mexe nas que já existem", function()
		local g = Retention.newGoals()
		t.truthy(Retention.fill(cfg, g, cfg.GoalCount, 123))
		t.equal(#g.Ids, 3)
		local kinds = {}
		for i, id in g.Ids do
			local q = Retention.find(cfg, id)
			t.truthy(q ~= nil)
			t.equal(kinds[q.Kind], nil)
			kinds[q.Kind] = true
			t.equal(g.Progress[i], 0)
			t.equal(g.Claimed[i], false)
		end
		local before = table.clone(g.Ids)
		t.equal(Retention.fill(cfg, g, cfg.GoalCount, 123), false)
		t.equal(g.Ids[1], before[1])
	end)

	t.test("progresso só sobe, aceita fração e para no alvo; lixo é ignorado", function()
		local g = {
			Ids = { "Play5", "Houses30", "Orbs10" },
			Progress = { 0, 0, 0 },
			Claimed = { false, false, false },
			Rolls = 0,
			Rerolls = 0,
		}
		t.truthy(Retention.progress(cfg, g, "Minutes", 0.5))
		t.equal(g.Progress[1], 0.5)
		t.equal(Retention.progress(cfg, g, "Houses", 5), false) -- não é a vez dela
		t.equal(g.Progress[2], 0)
		g.Active = 2
		t.truthy(Retention.progress(cfg, g, "Houses", 999))
		t.equal(g.Progress[2], 30)
		t.equal(Retention.progress(cfg, g, "Houses", 1), false) -- já no alvo
		t.equal(Retention.progress(cfg, g, "Orbs", -3), false)
		t.equal(Retention.progress(cfg, g, "Orbs", 0 / 0), false)
		t.equal(Retention.progress(cfg, g, "Nope", 1), false)
		t.equal(g.Progress[3], 0)
	end)

	t.test("CLAIM: só completa; paga e troca na hora por outra que não repete as ativas", function()
		local g = Retention.newGoals()
		Retention.fill(cfg, g, cfg.GoalCount, 7)
		t.equal(Retention.claimGoal(cfg, g, 1, cfg.GoalCount, 7), nil) -- incompleta
		for _, bad in { 0, 4, 1.5, "1", 0 / 0 } do
			t.equal(Retention.claimGoal(cfg, g, bad, cfg.GoalCount, 7), nil)
		end
		for n = 1, 30 do -- várias trocas seguidas: sem limite por dia; tipo nunca repete
			t.truthy(kindsUnique(g))
			local old = table.clone(g.Ids)
			finish(g, 2)
			local prize = Retention.claimGoal(cfg, g, 2, cfg.GoalCount, 7)
			t.truthy(prize ~= nil)
			t.equal((prize :: any).Id, old[2])
			t.equal(#g.Ids, 3)
			t.truthy(g.Ids[2] ~= old[2])
			t.equal(g.Ids[1], old[1])
			t.equal(g.Ids[3], old[3])
			t.truthy(g.Ids[2] ~= g.Ids[1] and g.Ids[2] ~= g.Ids[3])
			t.equal(g.Progress[2], 0)
			t.equal(g.Claimed[2], false)
			t.equal(Retention.claimGoal(cfg, g, 2, cfg.GoalCount, 7), nil) -- a nova começa do 0: não paga de novo
			t.truthy(kindsUnique(g))
			finish(g, 1 + n % 3) -- troca as outras posições também
			Retention.claimGoal(cfg, g, 1 + n % 3, cfg.GoalCount, 7)
			t.truthy(kindsUnique(g))
		end
		for seed = 1, 200 do -- sorteio inicial nunca repete tipo
			local v = Retention.newGoals()
			Retention.fill(cfg, v, cfg.GoalCount, seed)
			t.equal(#v.Ids, cfg.GoalCount)
			t.truthy(kindsUnique(v))
		end
	end)

	t.test("quests: uma por vez; o CLAIM passa a vez, a seguinte começa do zero e a vez é salva", function()
		local g = Retention.newGoals()
		Retention.fill(cfg, g, cfg.GoalCount, 7)
		t.equal(Retention.active(g), 1)
		for i = 1, 3 do -- save antigo: todas cheias de uma vez
			finish(g, i)
		end
		g.Active = nil
		t.equal(Retention.claimGoal(cfg, g, 2, cfg.GoalCount, 7), nil)
		for _, turn in { 1, 2, 3, 1 } do
			t.equal(Retention.active(g), turn)
			finish(g, turn)
			t.truthy((Retention.claimGoal(cfg, g, turn, cfg.GoalCount, 7)))
			t.equal(g.Progress[Retention.active(g)], 0)
		end
		t.equal(Retention.active(Retention.sanitize(cfg, g)), 2)
		t.equal(Retention.sanitize(cfg, { Ids = {}, Active = 0 / 0 }).Active, nil)
		g.Active = 4 -- o VIP acabou
		t.equal(Retention.active(g), 1)
	end)

	t.test("CLAIM com VIP acabado (4 quests, quer 3): paga e só tira a quest", function()
		local g = Retention.newGoals()
		Retention.fill(cfg, g, cfg.GoalCount + 1, 7)
		t.equal(#g.Ids, 4)
		local last = g.Ids[4]
		finish(g, 1)
		t.truthy((Retention.claimGoal(cfg, g, 1, cfg.GoalCount, 7)))
		t.equal(#(g.Targets :: any), 3)
		t.equal(#g.Ids, 3)
		t.equal(#g.Progress, 3)
		t.equal(#g.Claimed, 3)
		t.equal(g.Ids[3], last)
	end)

	t.test("troca paga: outra id, progresso 0, não repete as outras; índice ruim recusa", function()
		local g = Retention.newGoals()
		Retention.fill(cfg, g, cfg.GoalCount, 7)
		g.Progress[2] = 3
		local old = table.clone(g.Ids)
		t.truthy(Retention.reroll(cfg, g, 2, 7))
		t.truthy(kindsUnique(g))
		t.truthy(g.Ids[2] ~= old[2] and g.Ids[2] ~= old[1] and g.Ids[2] ~= old[3])
		t.equal(g.Progress[2], 0)
		t.equal(g.Rerolls, 1)
		t.equal(Retention.reroll(cfg, g, 9, 7), false)
		t.equal(Retention.reroll(cfg, g, "1", 7), false)
	end)

	t.test('prêmio para a UI: "+N"; moeda pela posição (par = Gears só com Gears abertos)', function()
		local d30 = Retention.find(cfg, "Houses30") :: any
		t.equal(Retention.prize(60), "+60")
		local amount, currency = Retention.goalPrize(cfg, d30, d30.Target, 1, true)
		t.equal(amount, 60)
		t.equal(currency, "Scrap")
		amount, currency = Retention.goalPrize(cfg, d30, d30.Target, 2, true)
		t.equal(amount, cfg.GoalGears)
		t.equal(currency, "Gears")
		amount, currency = Retention.goalPrize(cfg, d30, d30.Target, 2, false) -- antes do rebirth dos Gears
		t.equal(amount, 60)
		t.equal(currency, "Scrap")
		-- com 2+ quests o jogador vê as duas moedas
		t.equal(Retention.currency(1, true), "Scrap")
		t.equal(Retention.currency(2, true), "Gears")
		t.equal(Retention.currency(3, true), "Scrap")
		t.equal(Retention.currency(4, true), "Gears")
	end)

	t.test("meta escala com o nível só nas quests de destruição; fixas iguais; teto", function()
		local props = Retention.find(cfg, "Trees60") :: any
		local last = 0
		for level = 1, 5 do
			local target = Retention.goalTarget(cfg, props, level)
			t.truthy(target > last) -- nível 1 < 2 < 3 ...
			last = target
		end
		t.equal(Retention.goalTarget(cfg, props, 1), 60)
		t.equal(Retention.goalTarget(cfg, props, 0), 60) -- lixo / abaixo de 1 = nível 1
		t.equal(Retention.goalTarget(cfg, props, "x"), 60)
		local cap = math.floor(60 * cfg.GoalScale.Max + 0.5)
		t.equal(Retention.goalTarget(cfg, props, 999), cap)
		t.equal(Retention.goalTarget(cfg, props, math.huge), cap)
		for _, id in { "Skills5", "Evolve1", "Pull5", "XpBar1", "Buff1", "Play5" } do
			local g = Retention.find(cfg, id) :: any
			t.truthy(not g.Scales)
			t.equal(Retention.goalTarget(cfg, g, 1), g.Target)
			t.equal(Retention.goalTarget(cfg, g, 20), g.Target)
		end
		for _, id in { "Houses30", "Houses15", "Trees60", "Trees30", "Orbs10", "Orbs30" } do
			t.truthy((Retention.find(cfg, id) :: any).Scales)
		end
		t.equal(Retention.goalText(props, 72), "Smash 72 trees")
		t.equal(Retention.goalText(props, 60), "Smash 60 trees")
	end)

	t.test("prêmio cresce com a meta, um pouco mais que proporcional; nunca abaixo da base", function()
		local props = Retention.find(cfg, "Trees60") :: any
		local last = 0
		for level = 1, 5 do
			local target = Retention.goalTarget(cfg, props, level)
			local scrap = Retention.goalPrize(cfg, props, target, 1, true)
			t.truthy(scrap > last)
			last = scrap
		end
		t.truthy(Retention.goalReward(cfg, 50, 60, 120) > 100) -- meta 2x => mais que 2x prêmio
		t.truthy(Retention.goalReward(cfg, 2, 60, 120) > 4) -- Gears também (inteiro)
		t.equal(Retention.goalReward(cfg, 50, 60, 60), 50)
		t.equal(Retention.goalReward(cfg, 50, 60, 30), 50) -- nunca abaixo da base
		local skill = Retention.find(cfg, "Skills5") :: any -- fixa: prêmio base em todo nível
		t.equal(Retention.goalPrize(cfg, skill, Retention.goalTarget(cfg, skill, 20), 1, true), skill.Scrap)
	end)

	t.test("meta fica gravada: fill/claim/reroll usam o nível da hora; sanitize mantém e limita", function()
		local g = Retention.newGoals()
		Retention.fill(cfg, g, cfg.GoalCount, 7, 10)
		local targets = g.Targets :: any
		t.equal(#targets, #g.Ids)
		for i, id in g.Ids do
			t.equal(targets[i], Retention.goalTarget(cfg, Retention.find(cfg, id) :: any, 10))
		end
		-- progresso para na meta gravada (não na base)
		local saved = Retention.sanitize(cfg, {
			Ids = { "Trees60", "Skills5" },
			Progress = { 70, 3 },
			Targets = { 72, 999 }, -- fixa com meta lixo volta para a base
		})
		t.equal((saved.Targets :: any)[1], 72)
		t.equal(saved.Progress[1], 70)
		t.equal((saved.Targets :: any)[2], 5)
		t.truthy(Retention.progress(cfg, saved, "Trees", 5))
		t.equal(saved.Progress[1], 72)
		local _, target = Retention.claimGoal(cfg, saved, 1, cfg.GoalCount, 7, 1)
		t.equal(target, 72)
		-- save antigo sem Targets: meta base, e o claim não desalinha as listas
		local old = Retention.sanitize(cfg, { Ids = { "Trees60", "Orbs10" }, Progress = { 60, 0 } })
		t.equal((old.Targets :: any)[1], 60)
		local manual =
			{ Ids = { "Trees60", "Orbs10" }, Progress = { 60, 0 }, Claimed = { false, false }, Rolls = 0, Rerolls = 0 }
		t.truthy((Retention.claimGoal(cfg, manual :: any, 1, 1, 7, 1)))
		t.equal(#manual.Ids, 1)
		t.equal((manual :: any).Targets[1], 10)
	end)

	t.test("sanitize: lixo vira vazio; progresso limitado; save antigo de metas do dia migra", function()
		t.equal(#Retention.sanitize(cfg, nil).Ids, 0)
		t.equal(#Retention.sanitize(cfg, "x").Ids, 0)
		t.equal(#Retention.sanitize(cfg, { Ids = { "Nope", 5 } }).Ids, 0)
		-- formato antigo: Day/Bonus, meta já pega (sai), id que saiu da Config (sai), progresso fora do alvo
		local old = {
			Day = 20000,
			Ids = { "Houses30", "Skills15", "Orbs10" },
			Progress = { 999999, 3, -5 },
			Claimed = { true, false, false },
			Bonus = true,
			Rerolls = 2,
		}
		local back = Retention.sanitize(cfg, old)
		t.equal(#back.Ids, 1)
		t.equal(back.Ids[1], "Orbs10")
		t.equal(back.Progress[1], 0)
		t.equal(back.Claimed[1], false)
		t.equal(back.Rerolls, 2)
		t.equal(back.Rolls, 0)
		t.equal((back :: any).Day, nil)
		t.truthy(Retention.fill(cfg, back, cfg.GoalCount, 7)) -- completa as que faltam
		t.equal(#back.Ids, 3)
		t.equal(back.Ids[1], "Orbs10")
		-- formato novo volta igual (com fração)
		back.Progress[1] = 2.5
		local again = Retention.sanitize(cfg, back)
		t.equal(again.Ids[2], back.Ids[2])
		t.equal(again.Progress[1], 2.5)
		t.equal(again.Rolls, back.Rolls)
		-- save com 2 do mesmo tipo (Houses30 + Houses15): a 2ª sai e o fill sorteia outro tipo
		local twin = Retention.sanitize(cfg, { Ids = { "Houses30", "Houses15", "Orbs10" }, Progress = { 5, 9, 2 } })
		t.equal(#twin.Ids, 2)
		t.equal(twin.Ids[1], "Houses30")
		t.equal(twin.Progress[1], 5)
		t.equal(twin.Ids[2], "Orbs10")
		Retention.fill(cfg, twin, cfg.GoalCount, 7)
		t.equal(#twin.Ids, 3)
		t.truthy(kindsUnique(twin))
		-- repetido e acima do teto saem
		local dup = { Ids = { "Orbs10", "Orbs10", "Buff1", "Pull5", "Play5", "Evolve1" } }
		t.equal(#Retention.sanitize(cfg, dup).Ids, cfg.GoalCount - 1)
	end)

	t.test("login: dia 3/7, prévia de amanhã, sequência quebrada volta ao dia 1", function()
		local v = Retention.loginView(3, 500, 500, 7)
		t.equal(v.Day, 3)
		t.equal(v.TomorrowDay, 4)
		t.truthy(v.Claimed)
		v = Retention.loginView(3, 499, 500, 7) -- ainda não pegou hoje: seria o dia 4
		t.equal(v.Day, 4)
		t.equal(v.Claimed, false)
		v = Retention.loginView(3, 400, 500, 7)
		t.equal(v.Day, 1)
		v = Retention.loginView(7, 500, 500, 7)
		t.equal(v.TomorrowDay, 1)
		v = Retention.loginView(7, 499, 500, 7)
		t.equal(v.Day, 1)
		t.falsy(v.Claimed)
		v = Retention.loginView(0, -1, 500, 7) -- jogador novo
		t.equal(v.Day, 1)
		v = Retention.loginView(3, 501, 500, 7) -- relógio recuou: o Wind.login não paga, então conta como pego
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

	t.test("Config: toda quest tem alvo, texto e só Scrap positivo; ids únicos; ~10 quests", function()
		local seen = {}
		for _, g in cfg.Goals do
			t.truthy(g.Target > 0 and type(g.Text) == "string" and #g.Text > 0)
			t.truthy(g.XpBar == 0 and g.Scrap > 0) -- quest dá só Scrap
			t.equal(seen[g.Id], nil)
			seen[g.Id] = true
		end
		t.truthy(#cfg.Goals >= 10)
		local kinds = 0
		local seenKind = {}
		for _, g in cfg.Goals do
			if not seenKind[g.Kind] then
				seenKind[g.Kind] = true
				kinds += 1
			end
		end
		-- troca depois do CLAIM precisa de um tipo livre além dos ativos
		t.truthy(cfg.GoalCount < kinds)
	end)

	t.test("quests não pedem o que o nível ainda não quebra", function()
		for seed = 1, 40 do
			local g = Retention.newGoals()
			Retention.fill(cfg, g, cfg.GoalCount, seed, 1)
			for _, id in g.Ids do
				t.truthy(((Retention.find(cfg, id) :: any).MinLevel or 0) <= 1)
			end
		end
	end)

	t.test("o que cada construção conta: modelo, categoria ou nada", function()
		t.equal(Retention.killKind(cfg, "House", "Building"), "Houses")
		t.equal(Retention.killKind(cfg, "Bus", "Vehicle"), "Cars")
		t.equal(Retention.killKind(cfg, "Oak", "Tree"), "Trees")
		t.equal(Retention.killKind(cfg, "Bank", "Building"), nil)
		t.equal(Retention.killKind(cfg, nil, nil), nil)
	end)

	t.test("meta única: soma só o tipo dela, paga uma vez, troca e acaba no rebirth", function()
		local g = Retention.newGoals()
		local first = cfg.Chain.Goals[1]
		t.equal(Retention.chain(cfg, g, 0), first)
		t.equal(Retention.chain(cfg, g, 1), nil)
		t.equal((Retention.chainAdd(cfg, g, 0, "Nada", 1)), false)
		t.equal((Retention.chainAdd(cfg, g, 0, first.Kind, 0 / 0)), false)
		local changed, paid = Retention.chainAdd(cfg, g, 0, first.Kind, 1)
		t.truthy(changed and paid == nil)
		t.equal(select(2, Retention.chain(cfg, g, 0)), 1)
		changed, paid = Retention.chainAdd(cfg, g, 0, first.Kind, 999)
		t.equal(paid, first)
		local _, progress, step = Retention.chain(cfg, g, 0)
		t.equal(progress, 0)
		t.equal(step, 2)
		-- "Level" recebe o nível de agora, não soma
		for i, goal in cfg.Chain.Goals do
			if goal.Kind == "Level" then
				g.Chain = { Step = i, Progress = 0 }
				t.equal(select(2, Retention.chainAdd(cfg, g, 0, "Level", goal.Target - 1)), nil)
				t.equal(select(2, Retention.chainAdd(cfg, g, 0, "Level", goal.Target - 1)), nil)
				t.equal(select(2, Retention.chainAdd(cfg, g, 0, "Level", goal.Target)), goal)
			end
		end
		g.Chain = { Step = #cfg.Chain.Goals + 1, Progress = 0 }
		t.equal(Retention.chain(cfg, g, 0), nil)
		t.equal((Retention.chainAdd(cfg, g, 0, first.Kind, 5)), false)
	end)

	t.test("meta única no save: guarda, limita e aceita save antigo", function()
		t.equal(Retention.sanitize(cfg, { Ids = {} }).Chain, nil)
		local g = Retention.sanitize(cfg, { Ids = {}, Chain = { Step = 2, Progress = 4 } })
		t.equal((g.Chain :: any).Step, 2)
		t.equal((g.Chain :: any).Progress, 4)
		g = Retention.sanitize(cfg, { Ids = {}, Chain = { Step = 999, Progress = 999 } })
		t.equal((g.Chain :: any).Step, #cfg.Chain.Goals + 1)
		g = Retention.sanitize(cfg, { Ids = {}, Chain = { Step = 1, Progress = 999 } })
		t.equal((g.Chain :: any).Progress, cfg.Chain.Goals[1].Target - 1) -- nunca carrega já completa
	end)

	t.test("pegar todos (produto pago): ignora o tempo, só os que faltam, uma vez", function()
		local claimed = { [1] = true }
		t.equal(#Retention.claimAllGifts(cfg, claimed), 7)
		t.equal(#Retention.claimAllGifts(cfg, claimed), 0)
		t.equal(Retention.claimGift(cfg, 9999, claimed, 6), nil)
	end)

	t.test("VIP: quest paga em dobro; save antigo com 4 quests volta com 3", function()
		local d30 = Retention.find(cfg, "Houses30") :: any
		for index = 1, 2 do -- Scrap e Gears
			local plain, currency = Retention.goalPrize(cfg, d30, d30.Target, index, true)
			local vip, same = Retention.goalPrize(cfg, d30, d30.Target, index, true, 2)
			t.equal(vip, plain * 2)
			t.equal(same, currency)
		end
		local g = Retention.newGoals()
		Retention.fill(cfg, g, cfg.GoalCount + 1, 7)
		g.Active = cfg.GoalCount + 1
		local back = Retention.sanitize(cfg, g)
		t.equal(#back.Ids, cfg.GoalCount)
		t.truthy(Retention.active(back) <= cfg.GoalCount)
	end)

	t.test("login VIP: multiplicador vai para a UI", function()
		t.equal(Retention.loginView(3, 500, 500, 7, 2).Mult, 2)
		t.equal(Retention.loginView(3, 500, 500, 7, nil).Mult, 1)
	end)
end
