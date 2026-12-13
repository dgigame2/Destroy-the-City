--!strict
-- Mesma vitrine no atalho do HUD e na aba STARTER. Cada entrada fornece seu botao de compra.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Perks = require(Shared.Logic.Perks)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Menu = require(script.Parent.Menu)
local ShopMotion = require(script.Parent.ShopMotion)
local icons = MonetizationConfig.Icons
local PW = 536
local LIGHT = Color3.fromRGB(228, 244, 255)
local StarterCard = {}

function StarterCard.draw(pane: ScrollingFrame, owned: boolean, onSale: boolean, makeButton: (Frame) -> GuiButton)
	local pack = MonetizationConfig.Starter
	local card = Menu.block(pane, "orange", 6, 6, PW, 372, 20, true)
	local title = Menu.label(card, PW / 2, 32, "STARTER PACK", 30)
	local bonuses: { ImageLabel } = {}
	local tag = Menu.block(card, "red", PW / 2 - 75, 54, 150, 30, 9)
	Menu.fitText(Menu.label(tag, 75, 14, "ONE TIME ONLY", 12), tag.Size.X.Offset)
	-- 0 rebirths: o pack também entrega REBIRTH 1 (abre OBJECTS); a linha some para quem já tem rebirth
	local rebirths = (Players.LocalPlayer:GetAttribute("Rebirths") :: number?) or 0
	local slot = if Perks.starterRebirth(rebirths) > rebirths
		then { icons.SlotPlus, "REBIRTH 1", `+{pack.Slots} SLOT · OBJECTS` }
		else { icons.SlotPlus, `+{pack.Slots} SLOT`, "OBJECTS" }
	local items = {
		{ icons.Scrap, "15,000", "SCRAP" },
		{ icons.Gear, tostring(pack.Gears), "GEARS" },
		{ icons.Barrel, `BARREL {pack.Stars}★`, "OBJECT" },
		slot,
		{ icons.Xp, `{pack.BoostMult}x XP`, `{pack.BoostSeconds // 60} MIN` },
		{ icons.NameTag, `"{pack.Label}"`, "NAME TAG" },
	}
	for k, item in items do
		local box = Menu.block(card, "navy", 24 + ((k - 1) % 3) * 168, 98 + ((k - 1) // 3) * 106, 156, 98, 14)
		bonuses[k] = Menu.icon(box, item[1], 78, 34, 56)
		Menu.fitText(Menu.label(box, 78, 68, item[2], 14), box.Size.X.Offset)
		Menu.fitText(Menu.label(box, 78, 84, item[3], 10, "c", LIGHT), box.Size.X.Offset)
	end
	local button = makeButton(card)
	if not owned then
		ShopMotion.bind(
			pane,
			card,
			{ Title = title, Icons = bonuses, Starter = true, Price = if onSale then button else nil }
		)
	end
end

return StarterCard
