--!strict
-- Animação de compra com Robux (client/Ui/PurchaseFx). Um cartão por produto/passe; chave sem cartão usa o aviso antigo
-- ("YOU BOUGHT"). Medidas no desenho de 636 px de altura (tela) e de 1016 x 422 (dentro da janela). Tempos em s.
local MonetizationConfig = require("./MonetizationConfig")
local ProductConfig = require("./ProductConfig")
local UiConfig = require("./UiConfig")
local WindConfig = require("./WindConfig")

export type Card = { Name: string, Sub: string, Icon: string, Color: string, Kind: string?, Band: boolean? }

local icons = MonetizationConfig.Icons
local buffs = UiConfig.BuffHud.Icons
local cards: { [string]: Card } = {}

local function thousands(n: number): string
	return (string.reverse(string.gsub(string.reverse(tostring(n)), "(%d%d%d)", "%1,")):gsub("^,", ""))
end

local PASS_COLORS = {
	DoubleScrap = "Orange",
	DoubleGears = "Blue",
	LuckyDrops = "Pink",
	QuickSkill = "Purple",
	TurboWind = "Cyan",
	VIP = "Gold",
	AutoCrate = "Orange",
	FastEvolve = "Cyan",
}
for _, pass in MonetizationConfig.Passes do
	cards[pass.Key] = {
		Name = pass.Name,
		Sub = "UNLOCKED!",
		Icon = pass.Icon,
		Color = PASS_COLORS[pass.Key] or "Gold",
	}
end
for _, bundle in MonetizationConfig.Bundles do
	cards[bundle.Key] = {
		Name = bundle.Name,
		Sub = "UNLOCKED!",
		Icon = if bundle.Skin == "Candy" then UiConfig.ShopArt.CandySwirl else UiConfig.ShopArt.GalaxyDragon,
		Color = if bundle.Key == "BundleCandy" then "Pink" else "Purple",
	}
end
for _, step in MonetizationConfig.Forever do
	cards[step.Key] = { Name = `{step.Mult}x XP`, Sub = "FOREVER!", Icon = buffs.Xp, Color = "Gold" }
end
for _, event in MonetizationConfig.Admin do
	cards[event.Key] = {
		Name = event.Name,
		Sub = "FOR EVERYONE!",
		Icon = event.Icon,
		Color = "Purple",
	}
end
for _, product in ProductConfig do
	local kind, amount = product.Grant.Kind, product.Grant.Amount or 1
	if kind == "Scrap" then
		local art = (icons.ScrapPacks :: any)[product.Key] or icons.Scrap
		cards[product.Key] =
			{ Name = `+{thousands(amount)} SCRAP`, Sub = "ADDED!", Icon = art, Color = "Orange", Kind = "Scrap" }
	elseif kind == "Gears" then
		local art = (icons.GearPacks :: any)[product.Key] or icons.Gear
		cards[product.Key] = { Name = `+{thousands(amount)} GEARS`, Sub = "ADDED!", Icon = art, Color = "Blue" }
	elseif kind == "OpCrate" then
		cards[product.Key] = {
			Name = if amount == 1 then "OP CRATE" else `OP CRATE x{amount}`,
			Sub = "OPENING...",
			Icon = WindConfig.OpCrate.Icon,
			Color = "Pink",
			Kind = "Crate", -- mais curta: a abertura da caixa vem logo depois
		}
	elseif kind == "SkipEvolve" then
		cards[product.Key] =
			{ Name = "SKIP LVL", Sub = "LEVEL UP!", Icon = "Form", Color = "Purple", Kind = "Text", Band = true }
	end
end
cards.SkipRebirth =
	{ Name = "SKIP REBIRTH", Sub = "+1 REBIRTH!", Icon = UiConfig.Icons.Rebirth, Color = "Purple", Band = true }
cards.Starter = { Name = "STARTER PACK", Sub = "UNLOCKED!", Icon = icons.StarterPack, Color = "Red" }
cards.WindSlot = { Name = "OBJECT SLOT", Sub = "UNLOCKED!", Icon = icons.SlotPlus, Color = "Cyan" }
cards.WindSlotPack = { Name = "OBJECT SLOT 2", Sub = "UNLOCKED!", Icon = icons.SlotPlus, Color = "Cyan" }
cards.Revive = { Name = "REVIVE", Sub = "LEVEL SAVED!", Icon = UiConfig.HudArt.Heart, Color = "Red" }
cards.ReviveEvolve = { Name = "REVIVE & EVOLVE", Sub = "NEW FORM!", Icon = "Form", Color = "Green", Kind = "Text" }
cards.BuffXp3x60 = { Name = "3x XP", Sub = "FOR 60 SECONDS!", Icon = buffs.Xp, Color = "Gold", Kind = "Orb" }
cards.BuffBuild30 = { Name = "2x DAMAGE", Sub = "FOR 60 SECONDS!", Icon = buffs.Build, Color = "Red", Kind = "Orb" }

return table.freeze({
	Cards = table.freeze(cards),
	ScrapIcon = icons.Scrap,
	GearIcon = icons.Gear,
	XpIcon = buffs.Xp,
	-- { claro, escuro }
	Colors = table.freeze({
		Gold = { "FFC04A", "5A3D06" },
		Orange = { "FFB04A", "5A2A06" },
		Blue = { "6FB0FF", "0F2A66" },
		Pink = { "FF7AD9", "5C0F4A" },
		Purple = { "C08BFF", "33106E" },
		Cyan = { "5FE0FF", "0B4560" },
		Red = { "FF8A7A", "5A0F14" },
		Green = { "7DFF8A", "0D4A22" },
	}),
	Confetti = table.freeze({ "FF4FD8", "7A5CFF", "35C8FF", "5CFF7A", "FFE13A", "FF8A2B", "FFFFFF" }),
	Glow = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	PromptWait = 10, -- espera o jogador fechar a confirmação do Roblox no máximo isto
	Window = table.freeze({ W = 1016, H = 422, Boom = 1.28, End = 4.1, CrateEnd = 2.6 }),
	Swallow = table.freeze({ Eat = 1.12, End = 3.3 }),
	Band = table.freeze({ Hit = 0.36, End = 2.75, Tilt = -2.6, H = 168 }),
	Pieces = table.freeze({ Low = 20, Medium = 44, High = 70 }), -- confete por estouro
	Gravity = 620,
})
