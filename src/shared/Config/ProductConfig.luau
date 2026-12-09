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
		Key = "Cow",
		ProductId = 0,
		PriceLabel = "150",
		Name = "Cow",
		Icon = "🐮",
		Grant = { Kind = "WindObject", Amount = 1, Id = "Cow" },
	},
	{
		Key = "UFO",
		ProductId = 0,
		PriceLabel = "250",
		Name = "UFO",
		Icon = "🛸",
		Grant = { Kind = "WindObject", Amount = 1, Id = "UFO" },
	},
	{
		Key = "BundleCandy",
		ProductId = 0,
		PriceLabel = "199",
		Name = "Candy Swirl",
		Icon = "🍬",
		Grant = { Kind = "Bundle", Amount = 1, Id = "BundleCandy" },
	},
	{
		Key = "BundleDragon",
		ProductId = 0,
		PriceLabel = "799",
		Name = "Galaxy Dragon",
		Icon = "🐉",
		Grant = { Kind = "Bundle", Amount = 1, Id = "BundleDragon" },
	},
	{
		Key = "Revive",
		ProductId = 0,
		PriceLabel = "49",
		Name = "Revive Here",
		Icon = "💀",
		Grant = { Kind = "Revive", Amount = 1 },
	},
	{
		Key = "AdminXp",
		ProductId = 0,
		PriceLabel = "199",
		Name = "x5 XP For Everyone",
		Icon = "⚡",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminXp" },
	},
	{
		Key = "AdminScrap",
		ProductId = 0,
		PriceLabel = "149",
		Name = "x5 Scrap For Everyone",
		Icon = "🔩",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminScrap" },
	},
	{
		Key = "AdminCow",
		ProductId = 0,
		PriceLabel = "99",
		Name = "Cow Party For Everyone",
		Icon = "🐄",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminCow" },
	},
	{
		Key = "AdminShark",
		ProductId = 0,
		PriceLabel = "399",
		Name = "Shark Attack For Everyone",
		Icon = "🦈",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminShark" },
	},
	{
		Key = "AdminMeteor",
		ProductId = 0,
		PriceLabel = "299",
		Name = "Meteor Storm For Everyone",
		Icon = "☄️",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminMeteor" },
	},
	{
		Key = "AdminGravity",
		ProductId = 0,
		PriceLabel = "49",
		Name = "Low Gravity For Everyone",
		Icon = "🎈",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminGravity" },
	},
	{
		Key = "Starter",
		ProductId = 0,
		PriceLabel = "79",
		Name = "Starter Pack",
		Icon = "🎁",
		Grant = { Kind = "Starter", Amount = 1 },
	},
	{
		Key = "Forever2",
		ProductId = 0,
		PriceLabel = "49",
		Name = "Forever 2x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 1 },
	},
	{
		Key = "Forever3",
		ProductId = 0,
		PriceLabel = "99",
		Name = "Forever 3x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 2 },
	},
	{
		Key = "Forever5",
		ProductId = 0,
		PriceLabel = "199",
		Name = "Forever 5x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 3 },
	},
	{
		Key = "Forever8",
		ProductId = 0,
		PriceLabel = "399",
		Name = "Forever 8x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 4 },
	},
	{
		Key = "Forever12",
		ProductId = 0,
		PriceLabel = "699",
		Name = "Forever 12x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 5 },
	},
	{
		Key = "Forever20",
		ProductId = 0,
		PriceLabel = "1,199",
		Name = "Forever 20x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 6 },
	},
}

for _, product in products do
	table.freeze(product.Grant)
	table.freeze(product)
end

return table.freeze(products)
