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
	Pitch: string?, -- texto da janela que explica antes da compra (TornadoClient)
	Name: string,
	Icon: string,
	Grant: { Kind: string, Amount: number, Id: string? },
}

local products: { Product } = {
	{
		Key = "WindSlot",
		ProductId = 3751057767,
		PriceLabel = "149",
		Name = "Object Slot",
		Icon = "🌀",
		Grant = { Kind = "WindSlot", Amount = 1 },
	},
	{
		-- o slot 3, mais caro; vendido mesmo sem o 2 (26/12; antes de 24/12 era o pacote dos 2). A chave fica WindSlotPack.
		Key = "WindSlotPack",
		ProductId = 3751058409,
		PriceLabel = "249",
		Name = "Object Slot 2",
		Icon = "🌀",
		Grant = { Kind = "WindSlot", Amount = 1, Id = "Third" },
	},
	{
		Key = "OpCrate1",
		ProductId = 3751111346,
		PriceLabel = "19",
		Name = "OP Crate",
		Icon = "📦",
		Grant = { Kind = "OpCrate", Amount = 1 },
	},
	{
		Key = "OpCrate3",
		ProductId = 3751111587,
		PriceLabel = "50",
		Name = "OP Crate x3",
		Icon = "📦",
		Grant = { Kind = "OpCrate", Amount = 3 },
	},
	{
		Key = "OpCrate10",
		ProductId = 3751439015,
		PriceLabel = "139",
		Name = "OP Crate x10",
		Icon = "📦",
		Grant = { Kind = "OpCrate", Amount = 10 },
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
		ProductId = 3751058431,
		PriceLabel = "7",
		Name = "Revive Here",
		Icon = "💀",
		Grant = { Kind = "Revive", Amount = 1 },
	},
	-- SKIP LVL: preço do Developer Product é fixo no site, então são 6 produtos (um por faixa). A faixa de cada
	-- nível está em MonetizationConfig.SkipTiers; a UI oferece Prices.skipKey(nível) e o servidor confere a faixa paga.
	{
		Key = "SkipEvolve2",
		ProductId = 3751058455,
		PriceLabel = "2",
		Name = "Skip Level",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve2" },
	},
	{
		Key = "SkipEvolve3",
		ProductId = 3751058481,
		PriceLabel = "3",
		Name = "Skip Level",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve3" },
	},
	{
		Key = "SkipEvolve5",
		ProductId = 3751058508,
		PriceLabel = "5",
		Name = "Skip Level",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve5" },
	},
	{
		Key = "SkipEvolve8",
		ProductId = 3751058532,
		PriceLabel = "8",
		Name = "Skip Level",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve8" },
	},
	{
		Key = "SkipEvolve12",
		ProductId = 3751058559,
		PriceLabel = "12",
		Name = "Skip Level",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve12" },
	},
	{
		Key = "SkipEvolve15",
		ProductId = 3751058581,
		PriceLabel = "15",
		Name = "Skip Level",
		Icon = "⏩",
		Grant = { Kind = "SkipEvolve", Amount = 1, Id = "SkipEvolve15" },
	},
	{
		-- no último nível do rebirth, no lugar do SKIP LVL: +1 rebirth com os prêmios dele, sem perder nível nem XP
		Key = "SkipRebirth",
		ProductId = 3755514711,
		Pitch = "Get +1 REBIRTH right now!\nYou KEEP your level.",
		PriceLabel = "49",
		Name = "Skip Rebirth",
		Icon = "⏩",
		Grant = { Kind = "SkipRebirth", Amount = 1 },
	},
	{
		Key = "ReviveEvolve",
		ProductId = 3751058611, -- botão da tela de morte, acima do REVIVE HERE
		PriceLabel = "15",
		Name = "Revive & Evolve",
		Icon = "🌈",
		Grant = { Kind = "ReviveEvolve", Amount = 1 },
	},
	{
		Key = "AdminXp",
		ProductId = 3751058636,
		PriceLabel = "199",
		Name = "x5 XP For Everyone",
		Icon = "⚡",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminXp" },
	},
	{
		Key = "AdminScrap",
		ProductId = 3751058673,
		PriceLabel = "149",
		Name = "x5 Scrap For Everyone",
		Icon = "🔩",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminScrap" },
	},
	{
		Key = "AdminCow",
		ProductId = 3751058694,
		PriceLabel = "99",
		Name = "Cow Party For Everyone",
		Icon = "🐄",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminCow" },
	},
	{
		Key = "AdminShark",
		ProductId = 3751058720,
		PriceLabel = "399",
		Name = "Shark Attack For Everyone",
		Icon = "🦈",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminShark" },
	},
	{
		Key = "AdminMeteor",
		ProductId = 3751058744,
		PriceLabel = "299",
		Name = "Meteor Storm For Everyone",
		Icon = "☄️",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminMeteor" },
	},
	{
		Key = "AdminParty",
		ProductId = 3751058768,
		PriceLabel = "449",
		Name = "Shark & Cow Party For Everyone",
		Icon = "🦈",
		Grant = { Kind = "Admin", Amount = 1, Id = "AdminParty" },
	},
	{
		Key = "Starter",
		ProductId = 3751058787,
		PriceLabel = "79",
		Name = "Starter Pack",
		Icon = "🎁",
		Grant = { Kind = "Starter", Amount = 1 },
	},
	{
		Key = "Forever2",
		ProductId = 3751058803,
		PriceLabel = "49",
		Name = "Forever 2x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 1 },
	},
	{
		Key = "Forever3",
		ProductId = 3751058834,
		PriceLabel = "99",
		Name = "Forever 3x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 2 },
	},
	{
		Key = "Forever5",
		ProductId = 3751058855,
		PriceLabel = "199",
		Name = "Forever 5x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 3 },
	},
	{
		Key = "Forever8",
		ProductId = 3751058895,
		PriceLabel = "399",
		Name = "Forever 8x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 4 },
	},
	{
		Key = "Forever12",
		ProductId = 3751058937,
		PriceLabel = "699",
		Name = "Forever 12x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 5 },
	},
	{
		Key = "Forever20",
		ProductId = 3751058970,
		PriceLabel = "1,199",
		Name = "Forever 20x XP",
		Icon = "✨",
		Grant = { Kind = "Forever", Amount = 6 },
	},
	-- ---- 11/12: consumíveis novos (Id 0 = ainda não criado no site; vendas OFF) ----
	{
		-- 15 min de TEMPO DE JOGO; soma a cada compra; multiplica por cima de tudo (MonetizationConfig.XpBoost)
		Key = "XpBoost",
		ProductId = 3751059287,
		PriceLabel = "29",
		Name = "2x XP Boost (15 min)",
		Icon = "⚡",
		Grant = { Kind = "XpBoost", Amount = 1 },
	},
	{
		-- pega na hora TODOS os presentes por tempo da sessão (RetentionService.claimAllGifts, sessão retencao)
		Key = "AllGifts",
		ProductId = 3751059309,
		PriceLabel = "39",
		Name = "Claim All Gifts",
		Icon = "🎁",
		Grant = { Kind = "AllGifts", Amount = 1 },
	},
	{
		-- troca uma meta do dia (a escolhida no atributo "RerollPick"; sem escolha, a 1ª não pega)
		Key = "GoalReroll",
		ProductId = 3751059329,
		PriceLabel = "19",
		Name = "New Daily Goal",
		Icon = "🔄",
		Grant = { Kind = "GoalReroll", Amount = 1 },
	},
	-- buffs-orbs depois da amostra grátis (OrbService.grantBuff, sessão orbs). Key e Id = nome do tipo em OrbConfig.Tiers.
	{
		Key = "BuffXp15",
		ProductId = 3751059356,
		PriceLabel = "3",
		Name = "2x XP (15 s)",
		Icon = "🟢",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffXp15" },
	},
	{
		Key = "BuffXp30x15",
		ProductId = 3751059382,
		PriceLabel = "3",
		Name = "1.5x XP (30 s)",
		Icon = "🟠",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffXp30x15" },
	},
	{
		Key = "BuffXp30",
		ProductId = 3751059428,
		PriceLabel = "3",
		Name = "2x XP (30 s)",
		Icon = "🟣",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffXp30" },
	},
	{
		Key = "BuffBuild30",
		ProductId = 3751059463,
		PriceLabel = "3",
		Name = "2x Building Damage (60 s)",
		Icon = "🔴",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffBuild30" },
	},
	{
		Key = "Storm", -- = nome do tipo em OrbConfig.Tiers (a sessão orbs acha o produto pela chave)
		ProductId = 3751060126,
		PriceLabel = "5",
		Name = "Storm Orb",
		Icon = "🌩️",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "Storm" },
	},
	{
		-- orb premium: nunca dá amostra. Enquanto o ProductId for 0 ela não nasce.
		Key = "BuffXp3x60",
		ProductId = 3751059494,
		PriceLabel = "5",
		Name = "3x XP (60 s)",
		Icon = "🌟",
		Grant = { Kind = "OrbBuff", Amount = 1, Id = "BuffXp3x60" },
	},
}

-- Pacotes de moeda (SHOP). Quanto maior, mais moeda por Robux; o menor já rende mais que MonetizationConfig.ScrapPerRobux.
-- Scrap compra caixa (item aleatório pago por via indireta): a loja só vende a quem PaidRandom libera.
-- { moeda (campo do save e Grant.Kind), quantia, ProductId, preço }
for _, pack in
	{
		{ "Scrap", 3000, 3751059515, "29" },
		{ "Scrap", 10000, 3751059544, "89" },
		{ "Scrap", 25000, 3751059570, "199" },
		{ "Scrap", 70000, 3751059595, "499" },
		{ "Gears", 40, 3751059622, "29" },
		{ "Gears", 150, 3751059646, "89" },
		{ "Gears", 400, 3751059671, "199" },
		{ "Gears", 1200, 3751059705, "499" },
	} :: { any }
do
	table.insert(products, {
		Key = pack[1] .. pack[2],
		ProductId = pack[3],
		PriceLabel = pack[4],
		Name = `{pack[2]} {pack[1]}`,
		Icon = if pack[1] == "Scrap" then "🔩" else "⚙️",
		Grant = { Kind = pack[1], Amount = pack[2] },
	})
end

-- GIFT: tudo da loja, menos ADMIN, tem um produto "Gift_<chave>" com o mesmo preço (GiftService entrega para o outro).
-- Preço regional DESLIGADO nestes produtos. Passe: { chave, ProductId, preço, nome } (o passe mora em MonetizationConfig).
-- Resto: { chave, ProductId }, preço e nome vêm do produto normal acima.
for _, gift in
	{
		{ "DoubleScrap", 3751060155, "249", "2x SCRAP" },
		{ "DoubleGears", 3751060181, "249", "2x GEARS" },
		{ "LuckyDrops", 3751060227, "299", "LUCKY DROPS" },
		{ "QuickSkill", 3751060257, "349", "QUICK SKILL" },
		{ "TurboWind", 3751060294, "199", "SPRINT" },
		{ "VIP", 3751060323, "399", "VIP" },
		{ "FastEvolve", 3754807173, "99", "FAST EVOLVE" },
		{ "AutoCrate", 3751060343, "199", "AUTO OPEN" },
		{ "Starter", 3751060366 },
		{ "BundleCandy", 3753258521 },
		{ "BundleDragon", 3753258537 },
		{ "Forever2", 3751060387 },
		{ "Forever3", 3751060412 },
		{ "Forever5", 3751060438 },
		{ "Forever8", 3751060457 },
		{ "Forever12", 3751060480 },
		{ "Forever20", 3751060508 },
		{ "Scrap3000", 3751060534 },
		{ "Scrap10000", 3751060560 },
		{ "Scrap25000", 3751060586 },
		{ "Scrap70000", 3751060621 },
		{ "Gears40", 3751060639 },
		{ "Gears150", 3751060675 },
		{ "Gears400", 3751060712 },
		{ "Gears1200", 3751060742 },
	} :: { any }
do
	local base: Product? = nil
	for _, product in products do
		if product.Key == gift[1] then
			base = product
		end
	end
	table.insert(products, {
		Key = "Gift_" .. gift[1],
		ProductId = gift[2],
		PriceLabel = if base then base.PriceLabel else gift[3],
		Name = "Gift: " .. (if base then base.Name else gift[4]),
		Icon = "🎁",
		Grant = { Kind = if base then "Gift" else "GiftPass", Amount = 1, Id = gift[1] },
	})
end

for _, product in products do
	table.freeze(product.Grant)
	table.freeze(product)
end

return table.freeze(products)
