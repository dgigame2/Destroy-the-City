local Onboarding = require("../src/shared/Logic/Onboarding")
local Rewards = require("../src/shared/Config/OnboardingConfig")
local Wind = require("../src/shared/Logic/Wind")
local ObjectDisplay = require("../src/shared/Logic/ObjectDisplay")
local Config = require("../src/shared/Config/WindConfig") :: any

return function(t)
	t.test(
		"clean profile: level 5 opens one free Neighborhood crate, equip survives reload, R1 pays for first star",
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

	t.test("gear hint says what a star does: real bonus now and after", function()
		local text = ObjectDisplay.gearText(Wind.find(Config, "Car") :: any, 1, 10, 1)
		t.equal(
			text,
			"Gears make objects stronger. 10 Gears = +1 star on Car: "
				.. "+6% Speed · CAR THROW: 1 target / 12s becomes +8% Speed · CAR THROW: 1 target / 11s."
		)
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

	t.test("level 5, one step at a time: free crate, equip, skill, then INDEX", function()
		local p = Onboarding.progress(nil, false)
		t.falsy(p.ObjectSkill)
		t.equal(Onboarding.step(0, p, true, true, 0, nil, 0, true), nil)
		t.equal(Onboarding.first(p, false, true, false, nil), nil)
		t.equal(Onboarding.first(p, false, true, true, nil), "buy")
		t.equal(Onboarding.first(p, false, nil, true, nil), "waiting") -- a permissão ainda não chegou
		t.equal(Onboarding.first(p, false, true, true, "buy"), "buy") -- não abriu a tempo: a dica da janela fica
		t.equal(Onboarding.first(p, true, true, false, "buy"), "equip") -- abriu depois do prazo
		t.equal(Onboarding.first(p, true, false, true, nil), "equip") -- caixa bloqueada: ganhou o objeto direto
		t.equal(Onboarding.first(p, true, true, false, "equip"), nil) -- não equipou a tempo: INDEX
		p.EquippedObject = true
		t.equal(Onboarding.first(p, true, true, false, nil), "skill")
		t.equal(Onboarding.first(p, true, true, false, "equip"), "skill") -- equipou depois do prazo
		t.equal(Onboarding.first(p, true, true, false, "skill"), nil)
		p.ObjectSkill = true
		t.equal(Onboarding.first(p, true, false, true, nil), nil) -- caixa bloqueada na região: vai para o INDEX
		t.equal(Onboarding.first(p, true, true, false, nil), nil)
		t.truthy(Onboarding.progress({ ObjectSkill = true }, true).ObjectSkill)
	end)
end
