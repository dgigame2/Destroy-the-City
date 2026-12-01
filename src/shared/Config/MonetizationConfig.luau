--!strict
-- Ofertas do Shop (aprovadas no mockup de 01/12). Preços são proposta: o preço real é o do site.
-- Robux por produto: ProductConfig (ProductId = 0 -> "SOON"). Game passes: PassId abaixo (0 -> "SOON").
-- Os números das vantagens são lidos por Logic/Perks; os textos aparecem no Shop.

export type Perk = { Icon: string, Text: string }
export type Bundle = {
	Key: string, -- também a chave do produto no ProductConfig
	Name: string,
	Tag: string,
	Label: string,
	Skin: string,
	Color: string, -- tema do cartão
	Xp: number, -- +fração para sempre
	Damage: number,
	Scrap: number,
	Object: string?, -- objeto do vento que vem junto
	Priority: number, -- name tag mostrada: a de maior prioridade
	Perks: { Perk },
}
export type Pass = { Key: string, PassId: number, Price: string, Name: string, Icon: string, Text: string }

local icons = {
	Skin = "rbxassetid://109739443222651",
	Xp = "rbxassetid://119333880129694",
	Damage = "rbxassetid://121826756323885",
	Scrap = "rbxassetid://74441349260596",
	Gear = "rbxassetid://136325606268517",
	Crown = "rbxassetid://122647533744052",
	Chest = "rbxassetid://126798031951064",
	Gift = "rbxassetid://105164537150125",
	Star = "rbxassetid://91745480744623",
	Lock = "rbxassetid://84918587332901",
	Barrel = "rbxassetid://92510293613577",
	Blast = "rbxassetid://136733091025851",
	Arrows = "rbxassetid://79061394684804",
	Skull = "rbxassetid://95028054454745",
	Mouse = "rbxassetid://72288662794938",
}

local bundles: { Bundle } = {
	{
		Key = "BundleCandy",
		Name = "CANDY SWIRL",
		Tag = "SKIN BUNDLE",
		Label = "SWEET",
		Skin = "Candy",
		Color = "cyan",
		Xp = 0.25,
		Damage = 0.1,
		Scrap = 0.25,
		Priority = 2,
		Perks = {
			{ Icon = icons.Skin, Text = "SKIN: ALL TORNADOES" },
			{ Icon = icons.Xp, Text = "+25% XP FOREVER" },
			{ Icon = icons.Damage, Text = "+10% DAMAGE" },
			{ Icon = icons.Scrap, Text = "+25% SCRAP FOREVER" },
			{ Icon = icons.Crown, Text = 'NAME TAG "SWEET"' },
		},
	},
	{
		Key = "BundleDragon",
		Name = "GALAXY DRAGON",
		Tag = "ULTIMATE",
		Label = "DRAGON",
		Skin = "Dragon",
		Color = "purple",
		Xp = 1,
		Damage = 0.25,
		Scrap = 1,
		Object = "BabyDragon",
		Priority = 3,
		Perks = {
			{ Icon = icons.Skin, Text = "SKIN: ALL TORNADOES" },
			{ Icon = icons.Xp, Text = "+100% XP FOREVER" },
			{ Icon = icons.Damage, Text = "+25% DAMAGE" },
			{ Icon = icons.Scrap, Text = "+100% SCRAP FOREVER" },
			{ Icon = icons.Crown, Text = 'ANIMATED TAG "DRAGON"' },
		},
	},
}

-- id 0 = ainda não criado no site
local passes: { Pass } = {
	{
		Key = "DoubleScrap",
		PassId = 0,
		Price = "249",
		Name = "2x SCRAP",
		Icon = icons.Scrap,
		Text = "Double Scrap from every building",
	},
	{
		Key = "DoubleGears",
		PassId = 0,
		Price = "249",
		Name = "2x GEARS",
		Icon = icons.Gear,
		Text = "Double Gears on rebirth and drops",
	},
	{
		Key = "LuckyDrops",
		PassId = 0,
		Price = "299",
		Name = "LUCKY DROPS",
		Icon = icons.Gift,
		Text = "+50% object drop chance",
	},
	{
		Key = "AllSlots",
		PassId = 0,
		Price = "299",
		Name = "ALL SLOTS",
		Icon = icons.Lock,
		Text = "3 object slots instantly",
	},
	{
		Key = "QuickSkill",
		PassId = 0,
		Price = "349",
		Name = "QUICK SKILL",
		Icon = icons.Damage,
		Text = "-25% skill cooldown",
	},
	{ Key = "TurboWind", PassId = 0, Price = "199", Name = "TURBO WIND", Icon = icons.Blast, Text = "+15% move speed" },
	{
		Key = "AutoRebirth",
		PassId = 0,
		Price = "149",
		Name = "AUTO REBIRTH",
		Icon = icons.Arrows,
		Text = "Rebirths for you when ready",
	},
	{
		Key = "VIP",
		PassId = 0,
		Price = "399",
		Name = "VIP",
		Icon = icons.Crown,
		Text = "Gold tag, gold chat and +10% XP",
	},
}

for _, bundle in bundles do
	table.freeze(bundle)
end
for _, pass in passes do
	table.freeze(pass) -- para ligar um pass: troque o PassId acima
end

return table.freeze({
	Icons = table.freeze(icons),
	Bundles = table.freeze(bundles),
	Passes = table.freeze(passes),
	-- cada degrau substitui o anterior (compra em ordem)
	Forever = table.freeze({
		table.freeze({ Key = "Forever2", Mult = 2, Price = "49" }),
		table.freeze({ Key = "Forever3", Mult = 3, Price = "99" }),
		table.freeze({ Key = "Forever5", Mult = 5, Price = "199" }),
		table.freeze({ Key = "Forever8", Mult = 8, Price = "399" }),
		table.freeze({ Key = "Forever12", Mult = 12, Price = "699" }),
		table.freeze({ Key = "Forever20", Mult = 20, Price = "1,199" }),
	}),
	Starter = table.freeze({
		Key = "Starter",
		Price = "79",
		Scrap = 15000,
		Gears = 150,
		Object = "Barrel",
		Stars = 3,
		Slots = 1,
		BoostMult = 2,
		BoostSeconds = 3600, -- relógio real: corre mesmo fora do jogo
		Label = "ROOKIE",
		-- repetido (o botão some depois da compra; isto é só garantia): vira Scrap
	}),
	RepeatScrap = 25000, -- bundle/starter comprado 2x vira Scrap
	LuckyDrops = 1.5,
	QuickSkill = 0.75,
	TurboWind = 0.15,
	VipXp = 0.1,
})
