--!strict
local Shop = require("../src/shared/Config/ShopPalette")
local Windows = require("../src/shared/Config/WindowPalette")

local function luminance(hex: string): number
	local function linear(offset: number): number
		local c = assert(tonumber(string.sub(hex, offset, offset + 1), 16)) / 255
		return if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
	end
	return linear(1) * 0.2126 + linear(3) * 0.7152 + linear(5) * 0.0722
end

local function contrast(foreground: string, background: string): number
	local a, b = luminance(foreground), luminance(background)
	return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end

return function(t: any)
	t.test("Shop: captions clear both ends of their gradients", function()
		local pairs = {
			-- Header e Active (ciano claro) ficam fora: cor escolhida pelo usuário; a leitura vem do contorno preto da letra
			{ "F5F8FF", Shop.Panel },
			{ "F5F8FF", Shop.Surface },
			{ Shop.Action, Shop.Surface },
			{ Shop.CandyInk, Shop.Candy },
			{ Shop.GalaxyInk, Shop.Galaxy },
			{ Shop.Action, Shop.Candy },
			{ Shop.Action, Shop.Galaxy },
			{ "FFFFFF", { Shop.StockInk, Shop.StockInk } }, -- contorno branco do LIMITED STOCK
			{ Shop.StarterAccent, Shop.Panel },
			{ Shop.Ink, Shop.Buy },
			{ Shop.Text, Shop.Blocked },
			{ Shop.OwnedInk, Shop.Owned },
			{ Shop.Text, Shop.StarterTile },
			{ Shop.StarterAccent, Shop.StarterTile },
			{ Shop.StarterAccent, Shop.Offer.Gold },
			{ Shop.CandyInk, Shop.CandyTile },
			{ Shop.GalaxyInk, Shop.GalaxyTile },
			{ "F5F8FF", Shop.Strip },
			{ "F5F8FF", Shop.StripTile },
			{ Shop.StarterAccent, Shop.StripTile },
			{ Shop.Action, Shop.Strip },
			{ Shop.Action, Shop.Starter },
			{ "F5F8FF", Shop.RewardPanel },
			{ "F5F8FF", Shop.RewardData },
		}
		for key, window in Windows do
			if key == "RewardsDay" or key == "RewardsBig" or key == "FreeSkin" or key == "FreeSkinTile" then
				continue -- 26/12: cores aprovadas pelo usuário; a leitura vem do contorno escuro da letra
			end
			table.insert(pairs, { "F5F8FF", window })
			table.insert(pairs, { "FFD36E", window })
			table.insert(pairs, { "82DFCC", window })
		end
		-- fundos vivos: todo texto e negrito com contorno escuro (Style.TextStroke), piso de texto grande
		for _, pair in pairs do
			local ink, gradient = pair[1] :: string, pair[2] :: { string }
			local floor = if ink == Shop.Ink or ink == Shop.Text then 4.5 else 3
			t.truthy(contrast(ink, gradient[1]) >= floor)
			t.truthy(contrast(ink, gradient[2]) >= floor)
		end
	end)

	t.test("Shop: the green price button stands out from every offer card", function()
		local cards = { Shop.Panel, Shop.Strip, Shop.Starter, Shop.Candy, Shop.Galaxy }
		for _, card in Shop.Offer do
			table.insert(cards, card)
		end
		for _, card in cards do
			for stop = 1, 2 do
				t.truthy(contrast(Shop.Buy[1], card[stop]) >= 2.2)
				t.truthy(contrast(Shop.Buy[2], card[stop]) >= 1.5)
				t.truthy(contrast("F5F8FF", card[stop]) >= 3.5)
			end
		end
	end)

	t.test("Shop: navigation blue stands off the window without reusing green purchase colors", function()
		for stop = 1, 2 do
			t.truthy(contrast(Shop.Header[stop], Windows.Neutral[1]) >= 3)
			t.truthy(contrast(Shop.Header[stop], Shop.Panel[stop]) >= 2.5)
		end
		t.truthy(contrast(Shop.Action, Shop.Surface[1]) >= 4.5)
		t.truthy(Shop.Active[1] ~= Shop.Buy[1] and Shop.Active[1] ~= Shop.Blocked[1])
	end)
end
