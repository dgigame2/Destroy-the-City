--!strict
-- Vitrine das ofertas (Starter e bundles): quadro fundo com degradê, raios, sombra no chão e placa na base.
local Menu = require(script.Parent.Menu)
local Motion = require(script.Parent.Motion)
local ShopFx = require(script.Parent.ShopFx)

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

-- Seta fina e branca (traço com contorno escuro) no centro de um botão sem fundo.
function OfferStage.arrow(parent: Instance, x: number, y: number, left: boolean): TextButton
	local W, H = 44, 64 -- alvo de toque
	local button = Instance.new("TextButton")
	button.Name = if left then "PreviousForm" else "NextForm"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromOffset(x, y)
	button.Size = UDim2.fromOffset(W, H)
	button.ZIndex = 6
	button.Parent = parent
	for _, layer in { { 6.5, Color3.fromRGB(20, 12, 34) }, { 3, Color3.new(1, 1, 1) } } do
		for _, line in { { -10, 0, 10, 0 }, { 3, -7, 10, 0 }, { 10, 0, 3, 7 } } do
			local side = if left then -1 else 1
			local ax, ay, bx, by = line[1] * side, line[2], line[3] * side, line[4]
			local thick = layer[1] :: number
			local stroke = Instance.new("Frame")
			stroke.Name = "ArrowStroke"
			stroke.BorderSizePixel = 0
			stroke.BackgroundColor3 = layer[2] :: Color3
			stroke.AnchorPoint = Vector2.new(0.5, 0.5)
			stroke.Position = UDim2.fromOffset(W / 2 + (ax + bx) / 2, H / 2 + (ay + by) / 2)
			stroke.Size = UDim2.fromOffset(math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2) + thick, thick)
			stroke.Rotation = math.deg(math.atan2(by - ay, bx - ax))
			stroke.ZIndex = if thick > 4 then 1 else 2
			local cap = Instance.new("UICorner")
			cap.CornerRadius = UDim.new(0.5, 0)
			cap.Parent = stroke
			stroke.Parent = button
		end
	end
	Motion.button(button)
	ShopFx.button(button)
	return button
end

export type SkinStage = {
	Stage: TextButton, -- área recortada onde vai a skin (imagem ou 3D)
	Burst: Frame,
	Select: (index: number) -> (), -- troca a forma: contador e onSelect
}

OfferStage.SkinW, OfferStage.SkinH = 190, 206 -- área da skin

-- Vitrine alta de uma skin (bundles e FREE SKIN): skin grande, uma seta fina de cada lado, no meio da altura, e "1/14".
function OfferStage.skin(
	parent: Instance,
	theme: string,
	look: Look,
	count: number,
	onSelect: (index: number) -> ()
): SkinStage
	local W, H = OfferStage.SkinW, OfferStage.SkinH
	local well = Menu.block(parent, theme, 12, 10, W + INSET * 2, H + 20, 16)
	well.Name = "OfferHero"
	-- botão: segura o clique (não arma a compra do cartão) e deixa arrastar a rolagem
	local stage = Instance.new("TextButton")
	stage.Name = "Stage"
	stage.Text = ""
	stage.AutoButtonColor = false
	stage.BorderSizePixel = 0
	stage.BackgroundColor3 = Color3.new(1, 1, 1)
	stage.Position = UDim2.fromOffset(INSET, INSET)
	stage.Size = UDim2.fromOffset(W, H)
	stage.ClipsDescendants = true
	stage.ZIndex = 2
	stage.Parent = well
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = stage
	gradient(stage, look.Hero, 23)
	local burst = OfferStage.rays(stage, W / 2, 85, 170, look.Rays)
	burst.ZIndex = 3
	OfferStage.shadow(stage, W / 2, 149, 90, 12, look.Shadow).ZIndex = 3
	local counter = Menu.label(well, INSET + W / 2, 194, "", 16)
	counter.Name = "Counter"
	counter.ZIndex = 6
	local index = 1
	local function pick(at: number)
		index = (at - 1) % math.max(count, 1) + 1
		counter.Text = if count > 1 then `{index}/{count}` else ""
		onSelect(index)
	end
	if count > 1 then
		for _, step in { -1, 1 } do
			local left = step < 0
			OfferStage.arrow(well, if left then 24 else INSET * 2 + W - 24, INSET + H / 2, left).Activated
				:Connect(function()
					pick(index + step)
				end)
		end
	end
	return { Stage = stage, Burst = burst, Select = pick }
end

return OfferStage
