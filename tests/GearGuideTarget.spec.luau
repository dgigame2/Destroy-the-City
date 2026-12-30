local Wind = require("../src/shared/Logic/Wind")
local cfg = require("../src/shared/Config/WindConfig") :: any

return function(t)
	t.test("gear ready lists only objects the gears can upgrade", function()
		local data = Wind.new(cfg)
		Wind.addCopy(cfg, data, "Car")
		Wind.addCopy(cfg, data, "Cone")
		data.Owned.Cone.Stars = cfg.MaxStars
		t.equal(next(Wind.gearReady(cfg, data.Owned, 0)), nil)
		local ready = Wind.gearReady(cfg, data.Owned, 10000)
		t.truthy(ready.Car)
		t.falsy(ready.Cone)
	end)
	t.test("gear guide prioritizes selected affordable equipped then first equipped", function()
		local data = Wind.new(cfg)
		for _, id in { "Car", "Cone", "Mailbox" } do
			Wind.addCopy(cfg, data, id)
		end
		data.Equipped = { "Mailbox", "Cone" }
		local id, cost, mustEquip = Wind.gearGuideTarget(cfg, data.Owned, data.Equipped, 10, "Cone")
		t.equal(id, "Cone")
		t.equal(cost, 10)
		t.falsy(mustEquip)
		id, cost, mustEquip = Wind.gearGuideTarget(cfg, data.Owned, data.Equipped, 10, "Car")
		t.equal(id, "Mailbox")
		t.falsy(mustEquip)
	end)
	t.test("gear guide never offers maxed/unaffordable equipped object as affordable upgrade", function()
		local data = Wind.new(cfg)
		Wind.addCopy(cfg, data, "Car")
		Wind.addCopy(cfg, data, "Cone")
		data.Owned.Cone.Stars = cfg.MaxStars
		data.Equipped = { "Cone" }
		local id, cost, mustEquip = Wind.gearGuideTarget(cfg, data.Owned, data.Equipped, 10, "Cone")
		t.equal(id, "Car")
		t.equal(cost, 10)
		t.truthy(mustEquip)
		id, cost, mustEquip = Wind.gearGuideTarget(cfg, data.Owned, { "Car", "Cone" }, 0, "Car")
		t.equal(id, "Car")
		t.truthy(cost > 0)
		t.falsy(mustEquip)
		data.Owned.Car.Stars = cfg.MaxStars
		t.equal(Wind.gearGuideTarget(cfg, data.Owned, data.Equipped, 100, nil), nil)
	end)
end
