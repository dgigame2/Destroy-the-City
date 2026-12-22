--!strict
-- Vitrine das ofertas (Starter e bundles): quadro fundo com degradê, raios, sombra no chão e placa na base.
local Menu = require(script.Parent.Menu)

export type Look = { Hero: { string }, Rays: { string }, Shadow: string }

local OfferStage = {}
local INSET = 8

local function gradient(parent: GuiObject, colors: { string }, rotation: number): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex(colors[1])),
		ColorSequenceKeypoint.new(0.43, Color3.fromHex(colors[2])),
		ColorSequenceKeypoint.new(1, Color3.fromHex(colors[3])),
	})
	g.Parent = parent
	return g
end

-- Sombra oval no chão; crie antes do ícone que fica em cima dela. x, y = centro.
function OfferStage.shadow(parent: Instance, x: number, y: number, w: number, h: number, color: string): Frame
	local shadow = Menu.frame(parent, x - w / 2, y - h / 2, w, h)
	shadow.Name = "ArtShadow"
	shadow.BackgroundColor3 = Color3.fromHex(color)
	shadow.BackgroundTransparency = 0.32
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = shadow
	return shadow
end

function OfferStage.hairline(parent: Instance, x: number, y: number, w: number)
	local line = Menu.frame(parent, x, y, w, 2)
	line.BackgroundColor3 = Color3.new(1, 1, 1)
	line.BackgroundTransparency = 0.68
end

-- Título pequeno à esquerda (textW) com a linha fina até a borda. y = centro.
function OfferStage.heading(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	text: string,
	size: number,
	textW: number,
	color: Color3
)
	local label = Menu.label(parent, x, y, text, size, "l", color)
	label.TextXAlignment = Enum.TextXAlignment.Left
	Menu.fitText(label, textW)
	OfferStage.hairline(parent, x + textW, y - 1, w - textW)
end

-- Raios em volta de (x, y). O giro é do ShopMotion.
function OfferStage.rays(parent: Instance, x: number, y: number, span: number, colors: { string }): Frame
	local burst = Menu.frame(parent, x - span / 2, y - span / 2, span, span)
	burst.Name = "Sunburst"
	local count, rayWidth = 8, math.max(span / 13, 3)
	for i = 0, count - 1 do
		local ray = Menu.frame(burst, (span - rayWidth) / 2, 0, rayWidth, span)
		ray.BorderSizePixel = 0
		ray.Rotation = i * 180 / count
		ray.BackgroundTransparency = 0
		ray.BackgroundColor3 = Color3.new(1, 1, 1)
		local fade = gradient(ray, { colors[2], colors[1], colors[2] }, 90)
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.25),
			NumberSequenceKeypoint.new(0.5, 0.73),
			NumberSequenceKeypoint.new(0.8, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	return burst
end

-- Devolve raios, arte e o texto da placa. A arte termina antes da placa e os raios nunca vazam do quadro.
function OfferStage.hero(
	parent: Instance,
	theme: string,
	x: number,
	y: number,
	w: number,
	h: number,
	look: Look,
	art: string,
	badge: string,
	badgeColor: Color3,
	badgeW: number,
	badgeH: number
): (Frame, ImageLabel, TextLabel)
	local well = Menu.block(parent, theme, x, y, w, h, 16)
	well.Name = "OfferHero"
	local field = Menu.frame(well, INSET, INSET, w - INSET * 2, h - 20)
	field.Name = "Field"
	field.BackgroundTransparency = 0
	field.BackgroundColor3 = Color3.new(1, 1, 1)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = field
	gradient(field, look.Hero, 23)

	local badgeY = h - 14 - badgeH
	local size = math.min(144, badgeY - INSET - 2, w - INSET * 2)
	local centerY = math.floor((INSET + badgeY) / 2)
	local span = math.min(size + 12, w - INSET * 2, (centerY - INSET) * 2)
	local burst = OfferStage.rays(well, w / 2, centerY, span, look.Rays)
	burst.ZIndex = 3
	OfferStage.shadow(well, w / 2, centerY + size * 0.43, size * 0.74, size * 0.11, look.Shadow).ZIndex = 3
	local image = Menu.icon(well, art, w / 2, centerY, size)
	image.ZIndex = 4

	local plate = Menu.block(well, theme, (w - badgeW) / 2, badgeY, badgeW, badgeH, 9)
	plate.ZIndex = 5
	local text =
		Menu.label(plate, badgeW / 2, Menu.mid(badgeH), badge, if badgeH >= 34 then 12 else 10, nil, badgeColor)
	Menu.fitText(text, badgeW)
	text.Size = UDim2.fromOffset(badgeW - 12, math.min(badgeH - 8, 22))
	return burst, image, text
end

return OfferStage
