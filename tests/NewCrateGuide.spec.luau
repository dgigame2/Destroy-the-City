local Wind = require("../src/shared/Logic/Wind")
local cfg = require("../src/shared/Config/WindConfig") :: any

return function(t)
	t.test("new crate guide observes Scrap and rebirth gates, ignores OP", function()
		local data = Wind.new(cfg)
		data.Scrap = 499
		t.equal(Wind.newCrateGuide(cfg, data, 1, {}), nil)
		data.Scrap = 1500
		t.equal(Wind.newCrateGuide(cfg, data, 1, {}).Id, "Neighborhood")
		t.equal(Wind.newCrateGuide(cfg, data, 2, {}).Id, "PublicWorks")
		t.falsy(Wind.newCrateAffordable(cfg, data, "OP", 20))
		t.equal(Wind.newCrateGuide(cfg, data, 2, { PublicWorks = true }).Id, "Neighborhood")
	end)
	t.test("only a successful Scrap purchase marks the crate, not free reward or failed buy", function()
		local data = Wind.new(cfg)
		t.truthy(Wind.freeCrate(cfg, data, "PublicWorks", 0))
		t.equal(data.PurchasedCrates.PublicWorks, nil)
		t.falsy(Wind.openCrates(cfg, data, "PublicWorks", 1, { 0 }, 2))
		t.equal(data.PurchasedCrates.PublicWorks, nil)
		data.Scrap = 5000
		t.truthy(Wind.openCrates(cfg, data, "PublicWorks", 1, { 0 }, 2))
		t.equal(data.PurchasedCrates.PublicWorks, true)
		t.falsy(Wind.newCrateAffordable(cfg, data, "PublicWorks", 2))
		local saved = Wind.sanitize(cfg, data)
		t.equal(saved.PurchasedCrates.PublicWorks, true)
		t.falsy(Wind.newCrateAffordable(cfg, saved, "PublicWorks", 2))
	end)
	t.test("legacy missing purchase history stays uncertain, not falsely purchased", function()
		local data = Wind.new(cfg)
		data.Owned.Hydrant = { Stars = 1, Pieces = 0 }
		data.PurchasedCrates = nil
		data.Scrap = 5000
		local migrated = Wind.sanitize(cfg, data)
		t.equal(migrated.PurchasedCrates.PublicWorks, false)
		t.equal(migrated.PurchasedCrates.Neighborhood, nil)
		t.falsy(Wind.newCrateAffordable(cfg, migrated, "PublicWorks", 2))
		t.truthy(Wind.newCrateAffordable(cfg, migrated, "Neighborhood", 2))
		t.equal(Wind.sanitize(cfg, migrated).PurchasedCrates.PublicWorks, false)
		t.truthy(Wind.openCrates(cfg, migrated, "PublicWorks", 1, { 0 }, 2))
		t.equal(migrated.PurchasedCrates.PublicWorks, true)
	end)
	t.test("known history distinguishes free ownership from real buying after save", function()
		local data = Wind.new(cfg)
		Wind.freeCrate(cfg, data, "PublicWorks", 0)
		data.Scrap = 5000
		local loaded = Wind.sanitize(cfg, data)
		t.truthy(Wind.newCrateAffordable(cfg, loaded, "PublicWorks", 2))
	end)
end
