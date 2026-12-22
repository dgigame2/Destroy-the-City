--!strict
-- Papéis das cores da interface; não muda paleta de mundos, tornados ou raridade.
local ShopPalette = require(script.Parent.ShopPalette)

return table.freeze({
	Buy = ShopPalette.Buy,
	Blocked = ShopPalette.Blocked,
	Text = "F5F8FF",
	BuyInk = ShopPalette.Ink,
	FreeReward = table.freeze({ "2CF5A8", "00C472", "9CFFD6", "008A55", "00402A" }),
	Ink = "101D32",
	Muted = "B6C7DF",
	Focus = "BCA7FF",
	Action = "72D5FF",
	Progress = "FFD36E",
	Highlight = "A8E84B", -- acento decorativo, não é um preço
	Danger = "FF9A92",
	Success = "82DFCC",
	NeutralScrollbar = "BEC3D0",
})
