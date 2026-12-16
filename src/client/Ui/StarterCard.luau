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
		Menu.fitText(Menu.label(box, 78, 84, item[3], 11, "c", LIGHT), box.Size.X.Offset)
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

-- Faixa da loja: ~38% arte à esquerda, título, 6 benefícios e preço à direita. parent = onde desenhar,
-- scroll = ScrollingFrame que decide se a animação está à vista. Devolve a altura usada.
local STRIP_H = 216
function StarterCard.strip(
	parent: Instance,
	scroll: ScrollingFrame,
	y: number,
	owned: boolean,
	onSale: boolean,
	makeButton: (Frame, number, number, number, number) -> GuiButton
): number
	local pack = MonetizationConfig.Starter
	local card = Menu.block(parent, "orange", 6, y, PW, STRIP_H, 20, true)
	local artW = math.floor(PW * 0.38)
	local art = Menu.icon(card, icons.StarterPack, artW / 2, 98, 130)
	Menu.fitText(Menu.label(card, artW / 2, 190, "ONE TIME ONLY", 12), artW - 16)
	local rx, rw = artW + 4, PW - artW - 16
	local title = Menu.label(card, rx + rw / 2, 20, "STARTER PACK", 24)
	local rebirths = (Players.LocalPlayer:GetAttribute("Rebirths") :: number?) or 0
	local slot = if Perks.starterRebirth(rebirths) > rebirths
		then { icons.SlotPlus, "REBIRTH 1", `+{pack.Slots} SLOT` }
		else { icons.SlotPlus, `+{pack.Slots} SLOT`, "OBJECTS" }
	local items = {
		{ icons.Scrap, "15,000", "SCRAP" },
		{ icons.Gear, tostring(pack.Gears), "GEARS" },
		{ icons.Barrel, "BARREL", `{pack.Stars} STARS` },
		slot,
		{ icons.Xp, `{pack.BoostMult}x XP`, `{pack.BoostSeconds // 60} MIN` },
		{ icons.NameTag, `"{pack.Label}"`, "NAME TAG" },
	}
	local bonuses: { ImageLabel } = { art }
	local cw = (rw - 8) / 2 -- 2 colunas: texto com folga, sem encolher abaixo de 12 px
	for k, item in items do
		local box = Menu.block(card, "navy", rx + ((k - 1) % 2) * (cw + 8), 38 + ((k - 1) // 2) * 44, cw, 40, 10)
		bonuses[#bonuses + 1] = Menu.icon(box, item[1], 21, 20, 28)
		local first = Menu.label(box, 38, 13, item[2], 12, "l")
		first.TextXAlignment = Enum.TextXAlignment.Left
		Menu.fitText(first, cw - 42)
		local second = Menu.label(box, 38, 28, item[3], 11, "l", LIGHT)
		second.TextXAlignment = Enum.TextXAlignment.Left
		Menu.fitText(second, cw - 42)
	end
	local button = makeButton(card, rx, 172, rw, 40)
	if not owned then
		ShopMotion.bind(
			scroll,
			card,
			{ Title = title, Icons = bonuses, Starter = true, Price = if onSale then button else nil }
		)
	end
	return STRIP_H
end

return StarterCard
