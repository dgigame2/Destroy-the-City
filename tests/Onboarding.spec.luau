local Onboarding = require("../src/shared/Logic/Onboarding")
local Rewards = require("../src/shared/Config/OnboardingConfig")
local Wind = require("../src/shared/Logic/Wind")
local ObjectDisplay = require("../src/shared/Logic/ObjectDisplay")
local Config = require("../src/shared/Config/WindConfig") :: any

return function(t)
	t.test(
		"clean profile: R1 grant buys one Neighborhood crate, equip survives reload, R2 pays for first star",
		function()
			local wind = Wind.new(Config)
			local p = Onboarding.progress(nil, false)
			t.equal(Onboarding.step(0, p, false, true, 500, nil, 0), nil)
			local scrap, gears = Onboarding.rebirthReward(0, 1, Rewards.FirstRebirthScrap, Rewards.SecondRebirthGears)
			t.equal(scrap, 500)
			t.equal(gears, nil)
			wind.Scrap += scrap
			local crate = Config.Crates[1]
			t.equal(Onboarding.step(1, p, false, true, crate.Price - wind.Scrap, nil, 0), "buy")
			local ok, results = Wind.openCrates(Config, wind, crate.Id, 1, { 0.6 }, 1)
			t.truthy(ok)
			t.equal(wind.Scrap, 0)
			local object = results[1].Id
			t.equal(Onboarding.step(1, p, true, true, 500, nil, 0), "equip")
			t.truthy(Wind.equip(Config, wind, object))
			p = Onboarding.progress(p, #wind.Equipped > 0)
			t.truthy(p.EquippedObject)
			local scrap2, gear2 = Onboarding.rebirthReward(1, 2, Rewards.FirstRebirthScrap, Rewards.SecondRebirthGears)
			t.equal(scrap2, 0)
			t.equal(gear2, 10)
			wind.Gears += gear2
			local cost = Wind.gearCost(Config, object, wind.Owned[object].Stars)
			t.equal(cost, 10)
			t.equal(Onboarding.step(2, p, true, true, 500, cost, wind.Gears), "gear")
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
			wind.Scrap = Rewards.FirstRebirthScrap
			local ok, results = Wind.openCrates(Config, wind, "Neighborhood", 1, { roll }, 1)
			t.truthy(ok)
			local id = results[1].Id
			t.equal(id, ids[i])
			t.equal(wind.Owned[id].Stars, 1)
			t.equal(wind.Owned[id].Pieces, 0)
			wind.Gears = Rewards.SecondRebirthGears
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
		t.equal(Onboarding.step(1, p, true, true, 0, nil, 0, false), nil)
		t.equal(Onboarding.step(1, p, true, true, 10, nil, 0, true), nil)
		t.equal(Onboarding.step(1, p, true, false, 0, nil, 0, true), nil)
		t.equal(Onboarding.step(0, p, true, true, 0, nil, 0, true), nil)
	end)

	t.test("before the first rebirth only the gift object is taught: equip it, then nothing", function()
		local p = Onboarding.progress(nil, false)
		t.falsy(p.ObjectSkill)
		t.equal(Onboarding.step(0, p, false, true, 0, nil, 0, true), nil)
		t.equal(Onboarding.step(0, p, true, true, 0, nil, 0, true), "equip")
		t.equal(Onboarding.step(0, Onboarding.progress(p, true), true, true, 0, nil, 0, true), nil)
		t.truthy(Onboarding.progress({ ObjectSkill = true }, true).ObjectSkill)
	end)
end
