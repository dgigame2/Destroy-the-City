local Wind = require("../src/shared/Logic/Wind")
local cfg = require("../src/shared/Config/WindConfig") :: any
local products = require("../src/shared/Config/ProductConfig")

return function(t)
	t.test("OP crate is separate with fixed per-crate 5/5/90 odds and three planned prices", function()
		local odds = Wind.crateOdds(cfg.OpCrate)
		t.equal(odds[1].Id, "Shark")
		t.equal(odds[2].Id, "Cow")
		t.equal(odds[3].Id, "MiniBlackHole")
		t.equal(odds[1].Percent, 5)
		t.equal(odds[2].Percent, 5)
		t.equal(odds[3].Percent, 90)
		t.equal(cfg.OpCratePrices[1], 19)
		t.equal(cfg.OpCratePrices[3], 50)
		t.equal(cfg.OpCratePrices[10], 139)
		for _, amount in cfg.OpCrateAmounts do -- cada botão BUY tem produto, com a mesma quantidade e preço
			local found: any = nil
			for _, product in products do
				if product.Key == "OpCrate" .. amount then
					found = product
				end
			end
			t.equal(found.Grant.Amount, amount)
			t.equal(found.PriceLabel, tostring(cfg.OpCratePrices[amount]))
		end
	end)
	t.test("OP crate cannot enter Scrap, free or AUTO OPEN paths", function()
		local d = Wind.new(cfg)
		d.Scrap = 1000000
		t.falsy(Wind.openCrates(cfg, d, "OP", 1, { 0 }, 20))
		t.equal(Wind.freeCrate(cfg, d, "OP", 0), nil)
		t.equal(Wind.autoCrateState(cfg, d, "OP", 20), "stop")
		t.equal(d.Scrap, 1000000)
	end)
	t.test("paid triple uses independent draws, does not cost Scrap and refuses malformed input", function()
		local d = Wind.new(cfg)
		local res = Wind.openOpCrates(cfg, d, cfg.OpCrate, 3, { 0.049999, 0.05, 0.1 }, 1666)
		t.equal(#res, 3)
		t.equal(res[1].Id, "Shark")
		t.equal(res[2].Id, "Cow")
		t.equal(res[3].Id, "MiniBlackHole")
		t.equal(d.Scrap, 0)
		t.equal(Wind.openOpCrates(cfg, d, cfg.OpCrate, 3, { 0, 1, 0 }, 1666), nil)
		t.equal(Wind.openOpCrates(cfg, d, cfg.OpCrate, 2, { 0, 0 }, 1666), nil)
		t.equal(d.Owned.Shark.Pieces, 0)
	end)
	t.test("paid copy of maxed item gives positive Scrap compensation", function()
		local d = Wind.new(cfg)
		d.Owned.MiniBlackHole = { Stars = cfg.MaxStars, Pieces = 0 }
		local res = Wind.openOpCrates(cfg, d, cfg.OpCrate, 1, { 0.99 }, 1900)
		t.equal(res[1].Result, "scrap")
		t.equal(res[1].Scrap, 1900)
		t.equal(d.Scrap, 1900)
	end)
end
