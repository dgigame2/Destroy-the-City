-- Preço mostrado: o do site quando chegou, senão o texto da Config.
local Prices = require("../src/shared/Logic/Prices")
local cfg = require("../src/shared/Config/MonetizationConfig")
local ProductConfig = require("../src/shared/Config/ProductConfig")
local TornadoConfig = require("../src/shared/Config/TornadoConfig")

return function(t)
	t.test("formata milhares e escolhe o preço real ou o texto reserva", function()
		t.equal(Prices.format(49), "49")
		t.equal(Prices.format(1199), "1,199")
		t.equal(Prices.format(1234567), "1,234,567")
		t.equal(Prices.label(349, "399"), "349")
		t.equal(Prices.label(nil, "399"), "399")
		t.equal(Prices.label(0, "399"), "399")
		t.equal(Prices.label(0 / 0, "399"), "399")
		t.equal(Prices.label("x", "SOON"), "SOON")
		t.equal(Prices.attr("VIP"), "Price_VIP")
	end)

	t.test(
		"pacotes de Scrap e Gears: 4 de cada, e o maior sempre rende mais por Robux (menos o de 10.000 Scrap: preço do usuário)",
		function()
			for _, kind in { "Scrap", "Gears" } do
				local count, lastAmount, lastRate = 0, 0, if kind == "Scrap" then cfg.ScrapPerRobux else 0
				for _, product in ProductConfig do
					if product.Grant.Kind == kind then
						local rate = product.Grant.Amount / (tonumber(product.PriceLabel) :: number)
						t.truthy(product.Grant.Amount > lastAmount, product.Key)
						t.truthy(rate > lastRate or product.Key == "Scrap10000", product.Key)
						count, lastAmount, lastRate = count + 1, product.Grant.Amount, math.max(rate, lastRate)
					end
				end
				t.equal(count, 4)
			end
		end
	)

	t.test("SKIP EVOLVE: preço sobe aos poucos com o nível, de 2 a 15, e cada faixa tem produto", function()
		local tiers = cfg.SkipTiers
		t.equal(Prices.skipKey(tiers, 1), "SkipEvolve2")
		t.equal(Prices.skipKey(tiers, 0), "SkipEvolve2")
		t.equal(Prices.skipKey(tiers, 4), "SkipEvolve3")
		t.equal(Prices.skipKey(tiers, 11), "SkipEvolve5")
		t.equal(Prices.skipKey(tiers, 12), "SkipEvolve8")
		t.equal(Prices.skipKey(tiers, 24), "SkipEvolve15")
		t.equal(Prices.skipKey(tiers, 999), "SkipEvolve15")
		local maxLevel = TornadoConfig.MaxLevels[#TornadoConfig.MaxLevels]
		local last = 0
		for level = 1, maxLevel do
			local key = Prices.skipKey(tiers, level)
			local product
			for _, p in ProductConfig do
				if p.Key == key then
					product = p
				end
			end
			t.truthy(product ~= nil and product.Grant.Kind == "SkipEvolve" and product.Grant.Id == key, key)
			local price = tonumber(product.PriceLabel) :: number
			t.truthy(price >= 2 and price <= 15 and price >= last, `nível {level}: {price}`)
			last = price
		end
		t.equal(last, 15)
	end)

	t.test("SKIP EVOLVE: servidor aceita a faixa certa ou 1 abaixo; produto mais barato forçado não pula", function()
		local tiers = cfg.SkipTiers
		t.truthy(Prices.skipAllowed(tiers, 12, "SkipEvolve8"))
		t.truthy(Prices.skipAllowed(tiers, 12, "SkipEvolve5")) -- subiu de nível com a compra aberta
		t.truthy(Prices.skipAllowed(tiers, 12, "SkipEvolve15")) -- pagou a mais: vale
		t.falsy(Prices.skipAllowed(tiers, 12, "SkipEvolve2"))
		t.falsy(Prices.skipAllowed(tiers, 20, "SkipEvolve3"))
		t.falsy(Prices.skipAllowed(tiers, 5, nil))
		t.falsy(Prices.skipAllowed(tiers, 5, "Fake"))
	end)

	t.test("compensação em Scrap proporcional ao Robux gasto; sem valor usa a reserva", function()
		t.equal(Prices.compensation(7, 100, 10000), 700)
		t.equal(Prices.compensation(0, 100, 10000), 10000)
		t.equal(Prices.compensation(nil, 100, 10000), 10000)
		t.equal(Prices.compensation(0 / 0, 100, 10000), 10000)
		t.equal(Prices.compensation(0.5, 100, 10000), 100)
	end)
end
