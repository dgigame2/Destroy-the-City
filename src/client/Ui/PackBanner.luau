--!strict
-- Faixa de oferta do HUD (STARTER PACK, 2x XP FOREVER, SKIP LVL): ícone grande saindo pela esquerda, nome à direita e
-- preço no selo do canto. Mesmas medidas em todas. `square` = a oferta como botão quadrado (celular).

local UiConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.UiConfig)

local Hud = require(script.Parent.HudStyle)
local HudFx = require(script.Parent.HudFx)
local Menu = require(script.Parent.Menu)
local MenuFx = require(script.Parent.MenuFx)
local Style = require(script.Parent.Style)

local BW, BH, PAD, TOP = 256, 96, 40, 20 -- PAD = sobra para o ícone passar da borda; TOP = selo do preço

local CELL = UiConfig.LowPoly.Cell -- quadrado: mesmo lado do botão TOP
local SQUARE_TOP = 12 -- sobra em cima do quadrado para o selo do preço

local PackBanner = { BW = BW, BH = BH, PAD = PAD, W = BW + PAD + 12, H = TOP + BH } -- 12 à direita: selo do preço

export type Banner = {
	Row: Frame,
	Title: TextLabel,
	Price: TextLabel,
	Pill: GuiObject,
	Icon: ImageLabel,
	Button: TextButton,
}

local function liven(icon: ImageLabel, button: TextButton, name: string)
	HudFx.enter(icon)
	if name == "ForeverXp" then
		HudFx.leap(icon, button)
	else
		HudFx.idle(icon)
	end
end

function PackBanner.new(
	parent: Instance,
	name: string,
	theme: string,
	image: string,
	text: string,
	onSale: boolean,
	click: () -> ()
): Banner
	local row = Menu.frame(parent, 0, 0, PackBanner.W, PackBanner.H)
	row.Name = name
	-- o ícone e o selo passam da borda do botão: esta área, atrás dele, faz essas sobras clicarem também
	local around = Instance.new("TextButton")
	around.Name = "Around"
	around.Text = ""
	around.BackgroundTransparency = 1
	around.Size = UDim2.fromScale(1, 1)
	around.ZIndex = 1
	around.Activated:Connect(click)
	around.Parent = row
	local button = Hud.button(row, theme, 0, 0, BH, UiConfig.LowPoly.Radius, click)
	button.Name = "Banner"
	button.ZIndex = 6
	button.Size = UDim2.fromOffset(BW, BH)
	button.Position = UDim2.fromOffset(PAD + BW / 2, TOP + BH / 2)
	MenuFx.mark(button, image)
	HudFx.sheen(button, UiConfig.LowPoly.Radius, 5)
	local icon = Menu.icon(button, image, 22, BH / 2 - 4, 128)
	icon.Rotation = -8
	icon.ZIndex = 8
	liven(icon, button, name)
	local tag = Style.heavy("Title", text, 28)
	tag.TextWrapped = false
	tag.LineHeight = 0.9
	tag.Position = UDim2.fromOffset(90, 17) -- meio da face do botão (sem a borda de baixo)
	tag.Size = UDim2.fromOffset(BW - 98, 60)
	tag.ZIndex = 11
	tag.Parent = button
	local pill = Hud.block(button, "Price", if onSale then "robux" else "offerBlocked", BW - 92, -20, 104, 36, -1, 12)
	local price = Menu.label(pill, 52, 17, "", 24)
	Menu.fitText(price, 90)
	price.TextScaled = true
	price.ZIndex = 13
	return { Row = row, Title = tag, Price = price, Pill = pill, Icon = icon, Button = button }
end

PackBanner.Square = CELL
PackBanner.SquareH = SQUARE_TOP + CELL

-- Botão quadrado no estilo do TOP: ícone, nome curto embaixo e preço no selo de cima.
function PackBanner.square(
	parent: Instance,
	name: string,
	theme: string,
	image: string,
	text: string,
	onSale: boolean,
	click: () -> ()
): Banner
	local row = Menu.frame(parent, 0, 0, CELL, PackBanner.SquareH)
	row.Name = name
	local button = Hud.button(row, theme, 0, SQUARE_TOP, CELL, UiConfig.LowPoly.Radius, click)
	button.Name = "Banner"
	MenuFx.mark(button, image)
	HudFx.sheen(button, UiConfig.LowPoly.Radius, 5)
	local icon = Menu.icon(button, image, CELL / 2, 42, 64)
	icon.ZIndex = 6
	liven(icon, button, name)
	local look = UiConfig.MenuIcon
	local tag = Hud.caption(button, "Title", text, CELL / 2, look.LabelY, CELL - 14, look.Text, 3)
	local pill = Hud.block(button, "Price", if onSale then "robux" else "offerBlocked", 16, -SQUARE_TOP, 84, 32, -1, 12)
	local price = Menu.label(pill, 42, 15, "", 20)
	Menu.fitText(price, 80)
	price.ZIndex = 13
	return { Row = row, Title = tag, Price = price, Pill = pill, Icon = icon, Button = button }
end

return PackBanner
