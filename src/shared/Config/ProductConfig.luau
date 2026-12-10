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
		-- pacote: todos os slots que ainda faltam hoje (MaxSlots - FreeSlots = 2). O que passar do limite vira Scrap.
		Key = "WindSlotPack",
		ProductId = 0,
		PriceLabel = "249",
		Name = "All Object Slots",
		Icon = "🌀",
		Grant = { Kind = "WindSlot", Amount = 2 },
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
		PriceLabel = "7",
		Name = "Revive Here",
		Icon = "💀",
		Grant = { Kind = "Revive", Amount = 1 },
	},
	-- SKIP EVOLVE: preço do Developer Product é fixo no site, então são 6 produtos (um por faixa). A faixa de cada
	-- nível está em MonetizationConfig.SkipTiers; a UI oferece Prices.skipKey(nível) e o servidor confere a faixa paga.
	{
		Key = "SkipEvolve2",
		ProductId = 0,
		PriceLabel = "2",
		Name = "Skip Evolve",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve2" },
	},
	{
		Key = "SkipEvolve3",
		ProductId = 0,
		PriceLabel = "3",
		Name = "Skip Evolve",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve3" },
	},
	{
		Key = "SkipEvolve5",
		ProductId = 0,
		PriceLabel = "5",
		Name = "Skip Evolve",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve5" },
	},
	{
		Key = "SkipEvolve8",
		ProductId = 0,
		PriceLabel = "8",
		Name = "Skip Evolve",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve8" },
	},
	{
		Key = "SkipEvolve12",
		ProductId = 0,
		PriceLabel = "12",
		Name = "Skip Evolve",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve12" },
	},
	{
		Key = "SkipEvolve15",
		ProductId = 0,
		PriceLabel = "15",
		Name = "Skip Evolve",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve15" },
	},
	{
		Key = "ReviveEvolve",
		ProductId = 0, -- botão da tela de morte, acima do REVIVE HERE
		PriceLabel = "15",
		Name = "Revive & Evolve",
		Icon = "🌈",
		Grant = { Kind = "ReviveEvolve", Amount = 1 },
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
	-- ---- 11/12: consumíveis novos (Id 0 = ainda não criado no site; vendas OFF) ----
	{
		-- 15 min de TEMPO DE JOGO; soma a cada compra; multiplica por cima de tudo (MonetizationConfig.XpBoost)
		Key = "XpBoost",
		ProductId = 0,
		PriceLabel = "29",
		Name = "2x XP Boost (15 min)",
		Icon = "⚡",
		Grant = { Kind = "XpBoost", Amount = 1 },
	},
	{
		-- pega na hora TODOS os presentes por tempo da sessão (RetentionService.claimAllGifts, sessão retencao)
		Key = "AllGifts",
		ProductId = 0,
		PriceLabel = "39",
		Name = "Claim All Gifts",
		Icon = "🎁",
		Grant = { Kind = "AllGifts", Amount = 1 },
	},
	{
		-- troca uma meta do dia (a escolhida no atributo "RerollPick"; sem escolha, a 1ª não pega)
		Key = "GoalReroll",
		ProductId = 0,
		PriceLabel = "19",
		Name = "New Daily Goal",
		Icon = "🔄",
		Grant = { Kind = "GoalReroll", Amount = 1 },
	},
	-- buffs-orbs depois da amostra grátis (OrbService.grantBuff, sessão orbs). Key e Id = nome do tipo em OrbConfig.Tiers.
	{
		Key = "BuffXp15",
		ProductId = 0,
		PriceLabel = "3",
		Name = "2x XP (15 s)",
		Icon = "🟢",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffXp15" },
	},
	{
		Key = "BuffXp30x15",
		ProductId = 0,
		PriceLabel = "3",
		Name = "1.5x XP (30 s)",
		Icon = "🟠",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffXp30x15" },
	},
	{
		Key = "BuffXp30",
		ProductId = 0,
		PriceLabel = "3",
		Name = "2x XP (30 s)",
		Icon = "🟣",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffXp30" },
	},
	{
		Key = "BuffBuild30",
		ProductId = 0,
		PriceLabel = "3",
		Name = "2x Building Damage (30 s)",
		Icon = "🔴",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffBuild30" },
	},
	{
		Key = "Storm", -- = nome do tipo em OrbConfig.Tiers (a sessão orbs acha o produto pela chave)
		ProductId = 0,
		PriceLabel = "5",
		Name = "Storm Orb",
		Icon = "🌩️",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "Storm" },
	},
}

for _, product in products do
	table.freeze(product.Grant)
	table.freeze(product)
end

return table.freeze(products)
