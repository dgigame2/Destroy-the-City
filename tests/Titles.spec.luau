-- Títulos: lista, posse e qual aparece.
local Perks = require("../src/shared/Logic/Perks")
local Titles = require("../src/shared/Logic/Titles")
local cfg = require("../src/shared/Config/MonetizationConfig")

return function(t)
	t.test("sem compra: nenhum título e nenhum aparece", function()
		local list = Titles.list(cfg, Perks.new(), {})
		for _, title in list do
			t.equal(title.Owned, false)
		end
		t.equal(Titles.resolve(list, nil), "")
	end)

	t.test("o automático bate com Perks.compute", function()
		local perks = Perks.new()
		perks.Starter = true
		perks.Bundles.BundleCandy = true
		t.equal(
			Titles.resolve(Titles.list(cfg, perks, { VIP = true }), nil),
			Perks.compute(cfg, perks, { VIP = true }, 0).Tag
		)
		perks.Bundles.BundleDragon = true
		t.equal(Titles.resolve(Titles.list(cfg, perks, {}), nil), cfg.CombinedBundleTag)
	end)

	t.test("escolhido vale só se o jogador tem; senão volta ao automático", function()
		local perks = Perks.new()
		perks.Starter = true
		local list = Titles.list(cfg, perks, { VIP = true })
		t.equal(Titles.resolve(list, "VIP"), "VIP")
		t.equal(Titles.resolve(list, "BundleDragon"), cfg.Starter.Label)
		t.equal(Titles.resolve(list, "lixo"), cfg.Starter.Label)
	end)
end
