local SocialOffer = require("../src/shared/Logic/SocialOffer")

return function(t)
	t.test("banner social: passes, starter, skip e Forever 2x sim; admin, Forever 3x+ e situacionais não", function()
		for _, key in { "VIP", "AutoCrate", "Starter", "SkipEvolve5", "Forever2", "XpBoost", "Scrap3000" } do
			t.truthy(SocialOffer.shareable(key))
		end
		for _, key in
			{ "AdminCow", "Forever3", "Forever20", "Gift_VIP", "Revive", "ReviveEvolve", "BuffXp3x60", "AllGifts" }
		do
			t.falsy(SocialOffer.shareable(key))
		end
	end)
end
