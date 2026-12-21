--!strict
-- A mesma oferta no atalho e no Shop. A tela so explica os beneficios; a compra continua com o chamador.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Perks = require(Shared.Logic.Perks)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ShopPalette = require(Shared.Config.ShopPalette)
local Menu = require(script.Parent.Menu)
local SvgIcons = require(script.Parent.SvgIcons)
local ShopMotion = require(script.Parent.ShopMotion)
local icons = MonetizationConfig.Icons
local PW = 536
local LIGHT = Color3.fromRGB(228, 244, 255)
local GOLD = Color3.fromHex(ShopPalette.StarterAccent)
local StarterCard = {}

type Benefit = { Icon: string, Value: string, Detail: string, Rank: boolean? }

local function formatted(amount: number): string
	local reverse = string.reverse(tostring(amount))
	local grouped = string.gsub(reverse, "(%d%d%d)", "%1,")
	return string.reverse((string.gsub(grouped, ",$", "")))
end

local function benefits(): { Benefit }
	local pack = MonetizationConfig.Starter
	local rebirths = (Players.LocalPlayer:GetAttribute("Rebirths") :: number?) or 0
	local plural = if pack.Slots == 1 then "" else "S"
	local slots = `+{pack.Slots} OBJECT SLOT{plural}`
	local slot: Benefit = if Perks.starterRebirth(rebirths) > rebirths
		then { Icon = icons.SlotPlus, Value = "REBIRTH 1", Detail = slots }
		else { Icon = icons.SlotPlus, Value = `+{pack.Slots} SLOT{plural}`, Detail = "OBJECTS" }
	return {
		{ Icon = icons.Scrap, Value = formatted(pack.Scrap), Detail = "SCRAP" },
		{ Icon = icons.Gear, Value = formatted(pack.Gears), Detail = "GEARS" },
		{ Icon = icons.Barrel, Value = string.upper(pack.Object), Detail = `{pack.Stars} STARS MIN.`, Rank = true },
		slot,
		{ Icon = icons.NameTag, Value = pack.Label, Detail = "NAME TAG" },
	}
end

local function left(
	box: Instance,
	x: number,
	y: number,
	w: number,
	content: string,
	size: number,
	color: Color3?,
	lineHeight: number?
)
	local label = Menu.label(box, x, y, content, size, "l", color)
	label.TextXAlignment = Enum.TextXAlignment.Left
	-- Mantem area da linha separada do tamanho de fonte e do relevo.
	Menu.fitText(label, w)
	if lineHeight then
		label.Size = UDim2.fromOffset(label.Size.X.Offset, lineHeight)
	end
	label.TextScaled = true
	return label
end

local function perk(
	card: Frame,
	item: Benefit,
	x: number,
	y: number,
	w: number,
	h: number,
	compact: boolean
): ImageLabel
	local tile = Menu.block(card, "shopData", x, y, w, h, 10)
	local textX = if compact then 36 else 58
	local rankId = SvgIcons.id("StarFull")
	local showRank = item.Rank == true and not compact and rankId ~= ""
	local textW = w - textX - (if showRank then 24 else 0)
	local art = Menu.icon(tile, item.Icon, if compact then 18 else 28, Menu.mid(h), if compact then 25 else 38)
	left(
		tile,
		textX,
		if compact then 12 else 14,
		textW,
		item.Value,
		if compact then 12 else 16,
		nil,
		if compact then 18 else 21
	)
	local detail = left(
		tile,
		textX,
		if compact then 29 else 33,
		textW,
		item.Detail,
		if compact then 10 else 11,
		LIGHT,
		if compact then 14 else 16
	)
	if showRank then
		local star = SvgIcons.image(tile, "Rank", UDim2.fromOffset(18, 18), detail.ZIndex + 1)
		star.AnchorPoint = Vector2.new(1, 0.5)
		star.Position = UDim2.fromOffset(w - 10, Menu.mid(h))
		star.Image = rankId
	end
	return art
end

local function boost(card: Frame, x: number, y: number, w: number, h: number, compact: boolean): ImageLabel
	local pack = MonetizationConfig.Starter
	local banner = Menu.block(card, "shopData", x, y, w, h, 12)
	local icon = Menu.icon(banner, icons.Xp, if compact then 22 else 36, h / 2, if compact then 31 else 47)
	local textX = if compact then 44 else 69
	left(
		banner,
		textX,
		if compact then 14 else 18,
		w - textX,
		`{pack.BoostMult}x XP BOOST`,
		if compact then 16 else 22,
		LIGHT,
		if compact then 21 else 27
	)
	left(
		banner,
		textX,
		if compact then 34 else 43,
		w - textX,
		`{pack.BoostSeconds // 60} MIN OF PLAYTIME`,
		if compact then 11 else 13,
		LIGHT,
		if compact then 15 else 19
	)
	return icon
end

local function oneTime(parent: Frame, midX: number, y: number, width: number)
	local height = 34
	local badge = Menu.block(parent, "shopData", midX - width / 2, y, width, height, 9)
	local text = Menu.label(badge, width / 2, Menu.mid(height), "ONE-TIME PACK", 12, nil, GOLD)
	Menu.fitText(text, width)
	text.Size = UDim2.fromOffset(text.Size.X.Offset, 22)
	text.TextScaled = true
end

local HERO_WIDTH = 180
local RAY_SPAN = 156

local function hero(parent: Frame, x: number, y: number, height: number, lobby: boolean?): (Frame, ImageLabel)
	local well = Menu.block(parent, "shopData", x, y, HERO_WIDTH, height, 16)
	well.Name = "StarterHero"
	local field = Menu.frame(well, 8, 8, HERO_WIDTH - 16, height - 20)
	field.Name = "AmberField"
	field.BackgroundTransparency = 0
	field.BackgroundColor3 = Color3.new(1, 1, 1)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = field
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(94, 33, 20)),
		ColorSequenceKeypoint.new(0.48, Color3.fromRGB(174, 70, 23)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(62, 25, 24)),
	})
	if lobby then
		gradient.Rotation = 23
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("090F21")),
			ColorSequenceKeypoint.new(0.43, Color3.fromHex("46304F")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("0C1329")),
		})
	end
	gradient.Parent = field

	local centerY = math.floor(height * 0.44)
	local burst = Menu.frame(well, (HERO_WIDTH - RAY_SPAN) / 2, centerY - RAY_SPAN / 2, RAY_SPAN, RAY_SPAN)
	burst.Name = "AmberSunburst"
	burst.ZIndex = 3
	local count = if lobby then 8 else 6
	local rayWidth = if lobby then 12 else 10
	for i = 0, count - 1 do
		local ray = Menu.frame(burst, (RAY_SPAN - rayWidth) / 2, 0, rayWidth, RAY_SPAN)
		ray.BorderSizePixel = 0
		ray.Rotation = i * 180 / count
		ray.BackgroundTransparency = 0
		ray.BackgroundColor3 = if lobby then Color3.new(1, 1, 1) else GOLD
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, if lobby then 0.25 else 0.45),
			NumberSequenceKeypoint.new(0.5, if lobby then 0.73 else 0.83),
			NumberSequenceKeypoint.new(0.8, if lobby then 0.25 else 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		if lobby then
			fade.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("D78334")),
				ColorSequenceKeypoint.new(0.5, Color3.fromHex("FFE4A3")),
				ColorSequenceKeypoint.new(1, Color3.fromHex("D78334")),
			})
		end
		fade.Parent = ray
	end
	if lobby then
		local shadow = Menu.frame(well, 37, centerY + 55, 106, 16)
		shadow.Name = "LobbyArtShadow"
		shadow.ZIndex = 3
		shadow.BackgroundColor3 = Color3.fromHex("090C19")
		shadow.BackgroundTransparency = 0.32
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = shadow
	end
	local image = Menu.icon(well, icons.StarterPack, HERO_WIDTH / 2, centerY, 144)
	image.ZIndex = 4
	oneTime(well, HERO_WIDTH / 2, height - 52, 148)
	return burst, image
end

-- O relevo e os studs originais ficam; apenas a face do preview no lobby ganha a luz violeta.
local function shadeLobby(card: Frame)
	local face = card:FindFirstChild("Face", true)
	local gradient = face and face:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Rotation = 22
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("0B142C")),
			ColorSequenceKeypoint.new(0.39, Color3.fromHex("31244B")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("0B1327")),
		})
	end
	local rule = Menu.frame(card, 20, 50, PW - 40, 2)
	rule.Name = "LobbyWarmDivider"
	rule.BackgroundColor3 = GOLD
	rule.BackgroundTransparency = 0
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.62, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = rule
end

function StarterCard.draw(pane: ScrollingFrame, owned: boolean, onSale: boolean, makeButton: (Frame) -> GuiButton)
	local card = Menu.block(pane, "shopPanel", 6, 6, PW, 372, 20)
	card.Name = "StarterLobbyPreview"
	shadeLobby(card)
	local title = left(card, 20, 30, 353, "STARTER PACK", 30)
	oneTime(card, 448, 12, 144)
	local art, portrait = hero(card, 20, 58, 232, true)
	local rx, rw = 213, PW - 233
	local bonuses: { ImageLabel } = { boost(card, rx, 58, rw, 61, true) }
	left(card, rx, 134, rw, "YOURS TO KEEP", 12, LIGHT)
	local cw = (rw - 7) / 2
	for k, item in benefits() do
		bonuses[#bonuses + 1] = perk(
			card,
			item,
			rx + ((k - 1) % 2) * (cw + 7),
			149 + ((k - 1) // 2) * 53,
			if k == 5 then rw else cw,
			48,
			true
		)
	end
	local button = makeButton(card)
	if not owned then
		ShopMotion.bind(
			pane,
			card,
			{
				Title = title,
				Icons = bonuses,
				Ambient = art,
				LobbyPortrait = portrait,
				Price = if onSale then button else nil,
			}
		)
	end
end

-- Na loja, a arte ocupa a esquerda e a coluna da direita termina no botao de preco existente.
local STRIP_H = 320
function StarterCard.strip(
	parent: Instance,
	scroll: ScrollingFrame,
	y: number,
	owned: boolean,
	onSale: boolean,
	makeButton: (Frame, number, number, number, number) -> GuiButton
): number
	local card = Menu.block(parent, "shopPanel", 6, y, PW, STRIP_H, 20)
	local art = hero(card, 14, 18, 282)
	local rx, rw = 207, PW - 222
	local title = left(card, rx, 24, rw, "STARTER PACK", 24)
	local bonuses: { ImageLabel } = { boost(card, rx, 45, rw, 47, true) }
	left(card, rx, 104, rw, "YOURS TO KEEP", 10, LIGHT)
	local cw = (rw - 7) / 2
	for k, item in benefits() do
		bonuses[#bonuses + 1] = perk(
			card,
			item,
			rx + ((k - 1) % 2) * (cw + 7),
			116 + ((k - 1) // 2) * 47,
			if k == 5 then rw else cw,
			42,
			true
		)
	end
	local button = makeButton(card, rx, 264, rw, 46)
	if not owned then
		ShopMotion.bind(
			scroll,
			card,
			{ Title = title, Icons = bonuses, Ambient = art, Price = if onSale then button else nil }
		)
	end
	return STRIP_H
end

return StarterCard
