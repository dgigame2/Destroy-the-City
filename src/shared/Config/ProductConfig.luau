--!strict
-- Produtos comprados com Robux (Developer Products).
-- COMO PREENCHER: publique o jogo, abra create.roblox.com > seu jogo > Monetização > Developer Products,
-- crie cada produto com o preço abaixo e cole o ID em ProductId. Com ProductId = 0 o botão aparece
-- como "SOON" e não abre compra.
-- PriceLabel é só o texto mostrado no botão; o preço real é o que estiver no site.

export type Product = {
	Key: string,
	ProductId: number,
	PriceLabel: string,
	Name: string,
	Icon: string,
	Grant: { Kind: string, Amount: number, Id: string? },
}

local products: { Product } = {
	{
		Key = "WindSlot",
		ProductId = 0,
		PriceLabel = "149",
		Name = "Object Slot",
		Icon = "🌀",
		Grant = { Kind = "WindSlot", Amount = 1 },
	},
	{
		Key = "Shark",
		ProductId = 0,
		PriceLabel = "200",
		Name = "Shark",
		Icon = "🦈",
		Grant = { Kind = "WindObject", Amount = 1, Id = "Shark" },
	},
	{
		Key = "Gems100",
		ProductId = 0,
		PriceLabel = "49",
		Name = "100 Gems",
		Icon = "💎",
		Grant = { Kind = "Gems", Amount = 100 },
	},
	{
		Key = "Gems550",
		ProductId = 0,
		PriceLabel = "199",
		Name = "550 Gems",
		Icon = "💎",
		Grant = { Kind = "Gems", Amount = 550 },
	},
	{
		Key = "Gems1500",
		ProductId = 0,
		PriceLabel = "449",
		Name = "1500 Gems",
		Icon = "💎",
		Grant = { Kind = "Gems", Amount = 1500 },
	},
}

for _, product in products do
	table.freeze(product.Grant)
	table.freeze(product)
end

return table.freeze(products)
