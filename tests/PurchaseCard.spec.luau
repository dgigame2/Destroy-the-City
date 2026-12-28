local PurchaseCard = require("../src/shared/Logic/PurchaseCard")
local cfg = require("../src/shared/Config/PurchaseFxConfig")
local MonetizationConfig = require("../src/shared/Config/MonetizationConfig")
local ProductConfig = require("../src/shared/Config/ProductConfig")

return function(t)
	t.test(
		"animação de compra: todo passe, bundle e produto pago tem cartão (menos os que o usuário tirou)",
		function()
			local without = {
				XpBoost = true,
				AllGifts = true,
				GoalReroll = true,
				Storm = true,
				BuffXp15 = true,
				BuffXp30 = true,
				BuffXp30x15 = true,
			}
			for _, pass in MonetizationConfig.Passes do
				t.truthy(cfg.Cards[pass.Key])
			end
			for _, product in ProductConfig do
				if product.Grant.Kind ~= "Gift" and product.Grant.Kind ~= "GiftPass" then
					t.equal(cfg.Cards[product.Key] == nil, without[product.Key] == true)
				end
			end
			for _, card in cfg.Cards do
				t.truthy(card.Icon ~= nil and cfg.Colors[card.Color] ~= nil)
			end
		end
	)

	t.test("animação de compra: mostra o que foi entregue de verdade", function()
		local function of(key: string, text: string, how: string?): any
			return PurchaseCard.of(cfg, key, text, how)
		end
		t.equal(of("SkipEvolve5", "+ Level 16").Sub, "LEVEL 16!")
		t.equal(of("ReviveEvolve", "+ Hurricane").Sub, "HURRICANE!")
		t.equal(of("Forever3", "+ 3x XP forever").Name, "3x XP")
		t.equal(of("VIP", "VIP").Sub, "UNLOCKED!")
		t.equal(of("SkipEvolve5", "+ 500 Scrap").Name, "+500 SCRAP") -- compensação
		t.equal(of("Scrap3000", "+ 2x XP for 6 min").Name, "2x XP FOR 6 MIN") -- conta restrita
		t.equal(of("Scrap3000", "+ 3000 Scrap").Name, "+3,000 SCRAP")
		t.equal(of("VIP", "VIP", "sent").Sub, "GIFT SENT!")
		t.equal(of("VIP", "VIP", "gift").Sub, "A GIFT FOR YOU!")
		t.equal(of("Storm", "+ 2x XP"), nil)
		t.equal(PurchaseCard.of(cfg, nil, "x"), nil)
		t.equal(cfg.Cards.VIP.Sub, "UNLOCKED!") -- a Config não muda
	end)
end
