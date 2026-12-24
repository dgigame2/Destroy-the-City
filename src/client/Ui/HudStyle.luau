--!strict
-- Bases do HUD de partida. Icones e rotulos ficam fora da camada de acabamento.

local config = game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config
local UiConfig = require(config.UiConfig)
local UiPalette = require(config.UiPalette)
local OfferPalette = require(config.OfferPalette)
local Motion = require(script.Parent.Motion)
local Style = require(script.Parent.Style)
local Menu = require(script.Parent.Menu)
local c = UiConfig.LowPoly
local white = Color3.new(1, 1, 1)
local ink = Color3.fromHex(c.Ink)
local Hud = {}

local offerThemes = {
	starterMedal = OfferPalette.Starter.Shell,
	skipMedal = OfferPalette.Skip.Shell,
	starterTitle = OfferPalette.Starter.Nameplate,
	skipTitle = OfferPalette.Skip.Nameplate,
}

local function isMedal(theme: string): boolean
	return theme == "offer" or theme == "starterMedal" or theme == "skipMedal"
end

local function round(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if radius < 0 then UDim.new(0.5, 0) else UDim.new(0, radius)
	corner.Parent = parent
end

local function layer(parent: GuiObject, name: string, radius: number, z: number, inset: number, bottom: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = UDim2.fromOffset(inset, inset)
	f.Size = UDim2.new(1, -2 * inset, 1, -2 * inset - bottom)
	f.BackgroundColor3 = white
	f.BorderSizePixel = 0
	f.ZIndex = z
	round(f, radius)
	f.Parent = parent
	return f
end

function Hud.colors(theme: string): ColorSequence
	if theme == "robux" then
		return ColorSequence.new(Color3.fromHex(UiPalette.Buy[1]), Color3.fromHex(UiPalette.Buy[2]))
	end
	if theme == "offerBlocked" then
		return ColorSequence.new(Color3.fromHex(UiPalette.Blocked[1]), Color3.fromHex(UiPalette.Blocked[2]))
	end
	local p = offerThemes[theme] or (c.Colors :: any)[theme]
	local offer = isMedal(theme)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex(p[1])),
		ColorSequenceKeypoint.new(if offer then 0.22 else 0.13, Color3.fromHex(p[2])),
		ColorSequenceKeypoint.new(if offer then 0.47 else 0.84, Color3.fromHex(p[3])),
		ColorSequenceKeypoint.new(1, Color3.fromHex(p[4])),
	})
end

local function finish(face: Frame, r: number)
	local gleam = layer(face, "Reflex", r, face.ZIndex, 0, 0)
	local g = Instance.new("UIGradient")
	g.Rotation = 43
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.86),
		NumberSequenceKeypoint.new(0.33, 0.93),
		NumberSequenceKeypoint.new(0.335, 1),
		NumberSequenceKeypoint.new(0.62, 1),
		NumberSequenceKeypoint.new(0.625, 0.94),
		NumberSequenceKeypoint.new(0.73, 0.96),
		NumberSequenceKeypoint.new(0.735, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = gleam
	for _, side in if r < 0 then {} else { 0, 1 } do -- em forma redonda os pontinhos do canto sobravam para fora
		local dot = Instance.new("TextLabel")
		dot.Name = "Halftone"
		dot.BackgroundTransparency = 1
		dot.TextColor3 = if side == 0 then white else ink
		dot.TextTransparency = if side == 0 then 0.65 else 0.8
		dot.Font = Enum.Font.GothamBold
		dot.TextSize = 8
		dot.LineHeight = 0.66
		dot.TextXAlignment = Enum.TextXAlignment.Left
		dot.TextYAlignment = Enum.TextYAlignment.Top
		local b = utf8.char(0x2022)
		dot.Text = "   "
			.. string.rep(b, 4)
			.. "\n"
			.. string.rep(b, 5)
			.. "\n"
			.. string.rep(b, 4)
			.. "\n"
			.. string.rep(b, 3)
			.. "\n"
			.. b
			.. b

		dot.AnchorPoint = Vector2.new(side, side)
		local gap = (if r < 0 then 12 else math.max(6, r * 0.32)) * (1 - side * 2)
		dot.Position = UDim2.new(side, gap, side, gap)
		dot.Size = UDim2.fromOffset(c.Dot, c.Dot)
		dot.Rotation = side * 180
		dot.ZIndex = face.ZIndex
		dot.Parent = face
	end
end

function Hud.paint(target: GuiObject, theme: string, radius: number, z: number, flat: boolean?): UIGradient
	local base = layer(target, "Base", radius, z, 0, 0)
	base.BackgroundColor3 = ink
	local inset = if flat then 0 else c.Outline
	local r = if radius < 0 then radius else math.max(0, radius - inset)
	local face = layer(base, "Face", r, z, inset, if flat then 0 else c.Lift)
	local g = Instance.new("UIGradient")
	g.Rotation = if isMedal(theme) then 36 else 90
	g.Color = Hud.colors(theme)
	g.Parent = face
	if not flat then
		local edge = Instance.new("UIStroke")
		edge.Color = white
		edge.Thickness = 1.5
		edge.Transparency = 0.64
		edge.Parent = face
	end
	if theme ~= "track" and theme ~= "key" and (not flat or theme == "health" or theme == "xp") then
		finish(face, r)
	end
	return g
end

function Hud.block(
	parent: GuiObject,
	name: string,
	theme: string,
	x: number,
	y: number,
	w: number,
	h: number,
	r: number,
	z: number
): Frame
	local f = Menu.frame(parent, x, y, w, h)
	f.Name = name
	f.ZIndex = z
	Hud.paint(f, theme, r, z)
	return f
end

function Hud.button(
	parent: Instance,
	theme: string,
	x: number,
	y: number,
	size: number,
	radius: number,
	callback: () -> ()
): (TextButton, UIGradient)
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AutoButtonColor = false
	hit.AnchorPoint = Vector2.new(0.5, 0.5)
	hit.Position = UDim2.fromOffset(x + size / 2, y + size / 2)
	hit.Size = UDim2.fromOffset(size, size)
	hit.ZIndex = 2
	local g = Hud.paint(hit, theme, radius, 1)
	Motion.button(hit)
	hit.Activated:Connect(callback)
	hit.Parent = parent
	return hit, g
end

function Hud.caption(
	parent: GuiObject,
	name: string,
	content: string,
	x: number,
	y: number,
	w: number,
	size: number,
	thickness: number
): TextLabel
	local label = Style.hudText(parent, name, x, y, w, size, thickness)
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	label.Text = content
	Menu.fitText(label, w + UiConfig.LabelInset * 2)
	label.TextScaled = true
	return label
end

function Hud.shortcut(hit: GuiButton, id: string, title: string): ImageLabel
	local icon = Menu.icon(
		hit,
		id,
		c.Cell / 2,
		UiConfig.MenuIcon.Y,
		if title == "OBJECTS"
			then UiConfig.MenuIcon.Chest
			elseif title == "SETTINGS" then UiConfig.MenuIcon.Gear
			else UiConfig.MenuIcon.Size
	)
	if title == "SETTINGS" then
		icon.Rotation = UiConfig.MenuIcon.GearTilt
	end
	icon.ZIndex = 6
	Hud.caption(hit, "Text", title, c.Cell / 2, UiConfig.MenuIcon.LabelY, c.Cell - 14, UiConfig.MenuIcon.Text, 3)
	return icon
end

function Hud.price(button: GuiButton, w: number, y: number, amount: string, robuxAvailable: boolean?): TextLabel
	local theme = if robuxAvailable then "robux" else "offerBlocked"
	local pill = Hud.block(button, "Price", theme, (button.Size.X.Offset - w) / 2, y, w, 46, -1, 9)
	local price = Menu.label(pill, w / 2, 21, amount, 25)
	Menu.fitText(price, w - 4)
	price.TextScaled = true
	price.ZIndex = 10
	if robuxAvailable then
		Style.shopCaption(price, true)
	end
	return price
end

return Hud
