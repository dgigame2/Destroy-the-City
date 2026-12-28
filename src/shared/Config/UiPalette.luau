--!strict
-- Papéis das cores da interface; não muda paleta de mundos, tornados ou raridade.
local ShopPalette = require(script.Parent.ShopPalette)

return table.freeze({
	Buy = ShopPalette.Buy,
	Blocked = ShopPalette.Blocked,
	Text = "F5F8FF",
	BuyInk = ShopPalette.Ink,
	FreeReward = table.freeze({ "82DFCC", "3F9F89", "D8FFF4", "2F8371", "12423A" }),
	Ink = "101D32",
	Muted = "BBD2F1",
	Focus = "BCA7FF",
	Action = "72D5FF",
	Progress = "FFD36E",
	Highlight = "A8E84B", -- acento decorativo, não é um preço
	Danger = "FF9A92",
	Success = "82DFCC",
})
