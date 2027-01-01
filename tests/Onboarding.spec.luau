local Onboarding = require("../src/shared/Logic/Onboarding")
local Rewards = require("../src/shared/Config/OnboardingConfig")
local Wind = require("../src/shared/Logic/Wind")
local ObjectDisplay = require("../src/shared/Logic/ObjectDisplay")
local Config = require("../src/shared/Config/WindConfig") :: any
local Retention = require("../src/shared/Config/RetentionConfig")
local Tornado = require("../src/shared/Config/TornadoConfig")
local Tutorial = require("../src/shared/Config/TutorialConfig")

return function(t)
	t.test(
		"clean profile: the gift level opens one free Neighborhood crate, equip survives reload, R1 pays for first star",
		function()
			local wind = Wind.new(Config)
			local p = Onboarding.progress(nil, false)
			local scrap, gears = Onboarding.rebirthReward(0, 1, Rewards.FirstRebirthScrap, Rewards.FirstRebirthGears)
			t.equal(scrap, 0) -- virou a caixa de graça
			t.equal(gears, 10)
			Wind.open(Config, wind, Config.Gift.Level, 0)
			local crate = Config.Crates[1]
			t.equal(Onboarding.first(p, false, true, wind.FreeCrates.Neighborhood == true, nil), "buy")
			local ok, results = Wind.openCrates(Config, wind, crate.Id, 1, { 0.6 }, 1)
			t.truthy(ok)
			t.equal(wind.Scrap, 0)
			local object = results[1].Id
			t.equal(object, Config.Gift.Id) -- sempre o objeto com skill, seja qual for o sorteio
			t.truthy(Wind.activeBuff(Config, object))
			t.equal(Onboarding.first(p, true, true, false, nil), "equip")
			t.equal(Onboarding.step(1, p, true, true, 500, nil, 0), "equip")
			t.truthy(Wind.equip(Config, wind, object))
			p = Onboarding.progress(p, #wind.Equipped > 0)
			t.truthy(p.EquippedObject)
			wind.Gears += gears :: number
			local cost = Wind.gearCost(Config, object, wind.Owned[object].Stars)
			t.equal(cost, 10)
			t.equal(Onboarding.step(1, p, true, true, 500, cost, wind.Gears), "gear")
			t.equal(wind.Owned[object].Pieces, 0)
			t.truthy(Wind.forceStar(Config, wind, object))
			t.equal(wind.Owned[object].Stars, 2)
			t.equal(wind.Owned[object].Pieces, 0)
			t.equal(wind.Gears, 0)
			p.GearUpgrade = true
			t.equal(Onboarding.step(2, Onboarding.progress(p, false), true, true, 500, 20, 0), "complete")
		end
	)

	t.test("every Neighborhood drop affords its first star from 10 Gears with zero pieces", function()
		local ids = { "Car", "Cone", "Mailbox" }
		for i, roll in { 0.05, 0.6, 0.9 } do
			local wind = Wind.new(Config)
			wind.Scrap = Config.Crates[1].Price
			local ok, results = Wind.openCrates(Config, wind, "Neighborhood", 1, { roll }, 1)
			t.truthy(ok)
			local id = results[1].Id
			t.equal(id, ids[i])
			t.equal(wind.Owned[id].Stars, 1)
			t.equal(wind.Owned[id].Pieces, 0)
			wind.Gears = Rewards.FirstRebirthGears
			t.equal(Wind.starUpgradeCost(Config, id, 1, 9), nil)
			t.equal(Wind.starUpgradeCost(Config, id, 1, 10), 10)
			t.truthy(Wind.forceStar(Config, wind, id))
			t.equal(wind.Owned[id].Stars, 2)
			t.equal(wind.Owned[id].Pieces, 0)
			t.equal(wind.Gears, 0)
		end
	end)

	t.test("gear hint says what Gears do and the price", function()
		local text = ObjectDisplay.gearText(Wind.find(Config, "Car") :: any, 10)
		t.equal(text, "Gears make objects stronger. 10 Gears = +1 star on Car.")
	end)

	t.test("rebirth rewards do not apply on reload or skipped transitions", function()
		for _, pair in { { 0, 2 }, { 1, 1 }, { 2, 2 }, { 2, 3 }, { 3, 2 } } do
			local scrap, gears = Onboarding.rebirthReward(pair[1], pair[2], 500, 10)
			t.equal(scrap, 0)
			t.equal(gears, nil)
		end
	end)

	t.test("shortfalls or restricted crates never block a profile", function()
		local p = Onboarding.progress({ FirstDestroy = true }, false)
		t.truthy(p.FirstDestroy)
		t.equal(Onboarding.step(1, p, false, nil, 0, nil, 0), "waiting")
		t.equal(Onboarding.step(1, p, false, false, 0, nil, 0), "find")
		t.equal(Onboarding.step(1, p, false, true, 290, nil, 0), "scrap")
		t.equal(Onboarding.step(1, p, true, false, 290, nil, 0), "equip")
		p.EquippedObject = true
		t.equal(Onboarding.step(2, p, true, true, 0, 10, 9), "moreGears")
		t.equal(Onboarding.step(2, p, true, true, 0, nil, 10), "max")
	end)

	t.test("first crate is taught even with an object from a pack, only when it can be bought", function()
		local p = Onboarding.progress({ EquippedObject = true }, true)
		t.equal(Onboarding.step(1, p, true, true, 0, nil, 0, true), "buy")
		t.equal(Onboarding.step(1, p, true, true, 0, nil, 0, false), "max") -- Gears já valem no rebirth 1
		t.equal(Onboarding.step(1, p, true, true, 10, 10, 9, true), "moreGears")
		t.equal(Onboarding.step(1, p, true, false, 0, 10, 10, true), "gear")
		t.equal(Onboarding.step(0, p, true, true, 0, nil, 0, true), nil)
	end)

	t.test("scrap lesson: from its level until the first crate paid with Scrap", function()
		local L = Tutorial.ScrapLevel
		local price = Config.Crates[1].Price
		t.equal(Onboarding.scrapLesson(L - 1, L, 0, false, true, false, price, price), nil)
		t.equal(Onboarding.scrapLesson(L, L, 0, false, true, false, price - 1, price), "save")
		t.equal(Onboarding.scrapLesson(L, L, 0, false, true, false, price, price), "buy") -- já chegou com o Scrap
		t.equal(Onboarding.scrapLesson(L, L, 0, true, true, false, price, price), nil) -- já comprou
		t.equal(Onboarding.scrapLesson(L, L, 0, false, false, false, price, price), nil) -- caixas bloqueadas
		t.equal(Onboarding.scrapLesson(L, L, 0, false, true, true, price, price), nil) -- a de graça vem antes
		t.equal(Onboarding.scrapLesson(L, L, 1, false, true, false, price, price), nil)
		local p = Onboarding.progress({ EquippedObject = true }, true)
		t.falsy(p.ScrapCrate)
		t.equal(Onboarding.first(p, true, true, false, nil, true), "buy")
		t.equal(Onboarding.first(p, true, true, false, "buy", false), "skill") -- a seta saiu da frente
		t.equal(Onboarding.first(Onboarding.progress(nil, false), true, true, false, nil, true), "equip")
		t.truthy(Onboarding.progress({ ScrapCrate = true }, true).ScrapCrate)
	end)

	t.test("one lesson at a time: PULL, skill, free crate, object skill, Scrap, rebirth", function()
		local order = {
			Tutorial.PullLevel,
			Tutorial.SkillLevel,
			Config.Gift.Level,
			Tutorial.ObjectSkillLevel,
			Tutorial.ScrapLevel,
			Tornado.MaxLevels[1],
		}
		for i = 2, #order do
			t.truthy(order[i - 1] < order[i])
		end
		-- as metas do nível 8 em diante pagam a 1ª caixa: a lição nunca trava por falta de Scrap
		local paid, counting = 0, false
		for _, goal in Retention.Chain.Goals do
			counting = counting or goal.Kind == "Level"
			paid += if counting then goal.Scrap else 0
		end
		t.truthy(paid >= Config.Crates[1].Price)
	end)

	t.test("gift level, one step at a time: free crate, equip, skill", function()
		local p = Onboarding.progress(nil, false)
		t.falsy(p.ObjectSkill)
		t.equal(Onboarding.step(0, p, true, true, 0, nil, 0, true), nil)
		t.equal(Onboarding.first(p, false, true, false, nil), nil)
		t.equal(Onboarding.first(p, false, true, true, nil), "buy")
		t.equal(Onboarding.first(p, false, nil, true, nil), "waiting") -- a permissão ainda não chegou
		t.equal(Onboarding.first(p, false, true, true, "buy"), "buy") -- não abriu a tempo: a dica da janela fica
		t.equal(Onboarding.first(p, true, true, false, "buy"), "equip") -- abriu depois do prazo
		t.equal(Onboarding.first(p, true, false, true, nil), "equip") -- caixa bloqueada: ganhou o objeto direto
		t.equal(Onboarding.first(p, true, true, false, "equip"), nil) -- não equipou a tempo
		p.EquippedObject = true
		t.equal(Onboarding.first(p, true, true, false, nil), "skill")
		t.equal(Onboarding.first(p, true, true, false, "equip"), "skill") -- equipou depois do prazo
		t.equal(Onboarding.first(p, true, true, false, "skill"), nil)
		p.ObjectSkill = true
		t.equal(Onboarding.first(p, true, false, true, nil), nil) -- caixa bloqueada na região
		t.equal(Onboarding.first(p, true, true, false, nil), nil)
		t.truthy(Onboarding.progress({ ObjectSkill = true }, true).ObjectSkill)
	end)

	t.test(
		"lição do Scrap: uma parte do preço por construção, até o preço da caixa, e nunca dá menos que o normal",
		function()
			t.equal(Onboarding.lessonScrap(2, 0.25, 0, 500), 125)
			t.equal(Onboarding.lessonScrap(2, 0.25, 490, 500), 10) -- o extra para no preço
			t.equal(Onboarding.lessonScrap(2, 0.25, 499, 500), 2)
			t.equal(Onboarding.lessonScrap(2, 0.25, 900, 500), 2)
		end
	)

	t.test(
		"1ª caixa comprada com Scrap: Cone; já tem, outro que falta; tem tudo ou não é a 1ª, sorteio",
		function()
			local id = Config.Crates[1].Id
			local function buy(owned: { string }, first: boolean, amount: number): any
				local data = Wind.new(Config)
				data.Scrap = 5000
				for _, name in owned do
					Wind.addCopy(Config, data, name)
				end
				local ok, results = Wind.openCrates(Config, data, id, amount, { 0, 0, 0 }, 1, first)
				t.truthy(ok)
				t.equal(#results, amount)
				return results[1]
			end
			t.equal(buy({ "Car" }, true, 1).Id, "Cone")
			t.equal(buy({ "Car" }, true, 1).Result, "new")
			t.equal(buy({ "Car" }, true, 3).Id, "Cone")
			t.equal(buy({ "Car", "Cone" }, true, 1).Id, "Mailbox")
			t.equal(buy({ "Car", "Cone", "Mailbox" }, true, 1).Id, "Car") -- sorteio com 0 = o 1º
			t.equal(buy({}, false, 1).Id, "Car")
		end
	)
end
