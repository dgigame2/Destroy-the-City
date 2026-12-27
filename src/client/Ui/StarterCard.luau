--!strict
-- A mesma oferta no atalho e no Shop. A tela so explica os beneficios; a compra continua com o chamador.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Prices = require(Shared.Logic.Prices)
local ProductConfig = require(Shared.Config.ProductConfig)
local Style = require(script.Parent.Style)
local Perks = require(Shared.Logic.Perks)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ShopPalette = require(Shared.Config.ShopPalette)
local OfferPalette = require(Shared.Config.OfferPalette)
local Menu = require(script.Parent.Menu)
local ShopFx = require(script.Parent.ShopFx)
local ShopMotion = require(script.Parent.ShopMotion)
local OfferStage = require(script.Parent.OfferStage)
local icons = MonetizationConfig.Icons
local PW = 536
local LIGHT = Color3.fromRGB(228, 244, 255)
local GOLD = Color3.fromHex(ShopPalette.StarterAccent)
local BOOST_INK = Color3.fromHex(ShopPalette.Action) -- direto no card vermelho o GOLD fica com contraste < 3
local offerColors = OfferPalette.Starter
local tileTheme = "shopStarterTile" -- draw (janela STARTER PACK) e strip (SHOP, vermelho) trocam antes de montar
local StarterCard = {}

-- Shared by the HUD badge and both Starter purchase surfaces; never changes eligibility or the prompt.
function StarterCard.bindPrice(label: TextLabel, showCurrent: boolean, prefix: string)
	local pack = MonetizationConfig.Starter
	local fallback = pack.Price
	for _, product in ProductConfig do
		if product.Key == pack.Key then
			fallback = product.PriceLabel
			break
		end
	end
	local attribute = Prices.attr(pack.Key)
	local function refresh()
		local quote = if showCurrent then ReplicatedStorage:GetAttribute(attribute) else nil
		label.Text = `{prefix}{Style.Robux} {Prices.label(quote, fallback)}`
	end
	if showCurrent then
		local watch = ReplicatedStorage:GetAttributeChangedSignal(attribute):Connect(refresh)
		label.Destroying:Once(function()
			watch:Disconnect()
		end)
	end
	refresh()
end

type Benefit = { Icon: string, Value: string, Detail: string }

local function formatted(amount: number): string
	local reverse = string.reverse(tostring(amount))
	local grouped = string.gsub(reverse, "(%d%d%d)", "%1,")
	return string.reverse((string.gsub(grouped, ",$", "")))
end

-- Conta restrita (item aleatório pago): o servidor troca o Scrap e o 2x XP do pacote por NoScrapBoost (Grants).
local function noPaidScrap(): boolean
	return Players.LocalPlayer:GetAttribute("PaidRandomRestricted") == true
end

local function benefits(): { Benefit }
	local pack = MonetizationConfig.Starter
	local rebirths = (Players.LocalPlayer:GetAttribute("Rebirths") :: number?) or 0
	local plural = if pack.Slots == 1 then "" else "S"
	local slots = `+{pack.Slots} OBJECT SLOT{plural}`
	local slot: Benefit = if Perks.starterRebirth(rebirths) > rebirths
		then { Icon = icons.SlotPlus, Value = "REBIRTH 1", Detail = slots }
		else { Icon = icons.SlotPlus, Value = `+{pack.Slots} SLOT{plural}`, Detail = "OBJECTS" }
	local rest: { Benefit } = {
		{ Icon = icons.Gear, Value = formatted(pack.Gears), Detail = "GEARS" },
		{ Icon = icons.Barrel, Value = `{pack.Stars}+ STARS`, Detail = string.upper(pack.Object) },
		slot,
		{ Icon = icons.NameTag, Value = pack.Label, Detail = "NAME TAG" },
	}
	if not noPaidScrap() then
		table.insert(rest, 1, { Icon = icons.Scrap, Value = formatted(pack.Scrap), Detail = "SCRAP" })
	end
	return rest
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

-- Ficha: titulo com linha ate a borda e um item por linha (nome a esquerda, valor encostado na direita). Sem caixa.
local ROW_TEXT, ROW_NAME = 38, 150
local function sheet(
	card: Frame,
	x: number,
	titleY: number,
	titleSize: number,
	titleW: number,
	y: number,
	w: number,
	rowH: number,
	bonuses: { ImageLabel }
)
	OfferStage.heading(card, x, titleY, w, "YOURS TO KEEP", titleSize, titleW, LIGHT)
	for k, item in benefits() do
		local top = y + (k - 1) * rowH
		if k > 1 then
			OfferStage.hairline(card, x, top - 1, w)
		end
		local row = Menu.frame(card, x, top, w, rowH)
		bonuses[#bonuses + 1] = Menu.icon(row, item.Icon, 18, rowH / 2, math.min(25, rowH - 2))
		left(row, ROW_TEXT, rowH / 2, ROW_NAME, item.Detail, 11, LIGHT)
		local valueX = ROW_TEXT + ROW_NAME
		local value = left(row, valueX, rowH / 2, w - valueX, item.Value, 13, BOOST_INK)
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.Position = UDim2.fromOffset(w - 2, rowH / 2)
		value.TextXAlignment = Enum.TextXAlignment.Right
	end
end

local function boost(card: Frame, x: number, y: number, w: number, h: number): ImageLabel
	local pack = MonetizationConfig.Starter
	local mult, seconds = pack.BoostMult, pack.BoostSeconds
	if noPaidScrap() then
		mult, seconds = pack.NoScrapBoost.Mult, pack.NoScrapBoost.Seconds
	end
	local banner = Menu.frame(card, x, y, w, h)
	local icon = Menu.icon(banner, icons.Xp, 36, h / 2, 47)
	left(banner, 69, 18, w - 69, `{mult}x XP BOOST`, 22, BOOST_INK, 27)
	left(banner, 69, 43, w - 69, `{seconds // 60} MIN OF PLAYTIME`, 13, LIGHT, 19)
	return icon
end

local function hero(parent: Frame, x: number, y: number, height: number): (Frame, ImageLabel)
	local look = { Hero = offerColors.Hero, Rays = offerColors.Medal.Rays, Shadow = offerColors.Medal.Shadow }
	local burst, image =
		OfferStage.hero(parent, tileTheme, x, y, 180, height, look, icons.StarterPack, "ONE-TIME PACK", GOLD, 148, 34)
	return burst, image
end

local function divider(card: Frame)
	local rule = Menu.frame(card, 20, 50, PW - 40, 2)
	rule.Name = "LobbyWarmDivider"
	rule.BackgroundColor3 = Color3.fromHex(offerColors.Medal.Rays[2])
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
	tileTheme = "shopStarterTile"
	local card = Menu.block(pane, "shopStarter", 6, 6, PW, 372, 20)
	card.Name = "StarterLobbyPreview"
	divider(card)
	local title = left(card, 20, 30, 353, "STARTER PACK", 30, Color3.fromHex(offerColors.TitleInk))
	local art, portrait = hero(card, 20, 58, 232)
	local rx, rw = 213, PW - 233
	local bonuses: { ImageLabel } = { boost(card, rx, 58, rw, 61) }
	sheet(card, rx, 134, 12, 160, 149, rw, 31, bonuses)
	local button = makeButton(card)
	if not owned then
		ShopMotion.bind(pane, card, {
			Title = title,
			Icons = bonuses,
			Ambient = art,
			LobbyPortrait = portrait,
			Price = if onSale then button else nil,
		})
	end
end

-- Na loja: pagina inteira. Arte a esquerda; ficha a direita e, embaixo dela, o boost ao lado do preco.
-- makeButton usa Menu.button com faced (ShopFx mexe so na face) e devolve tambem o texto do preco.
local STRIP_W, STRIP_H = 600, 246
function StarterCard.strip(
	parent: Instance,
	scroll: ScrollingFrame,
	y: number,
	owned: boolean,
	onSale: boolean,
	makeButton: (Frame, number, number, number, number) -> (GuiButton, TextLabel)
): ShopFx.Card
	tileTheme = "shopStripTile"
	local card = Menu.block(parent, "shopStrip", 6, y, STRIP_W, STRIP_H, 20)
	local art, portrait = hero(card, 12, 11, 215)
	local rx, rw = 206, STRIP_W - 220
	local title = left(card, rx, 22, rw, "STARTER PACK", 22, Color3.fromHex(offerColors.TitleInk))
	local bonuses: { ImageLabel } = {}
	sheet(card, rx, 50, 10, 136, 60, rw, 22, bonuses)
	bonuses[#bonuses + 1] = boost(card, rx, 170, 222, 54)
	local button, label = makeButton(card, rx + 230, 176, rw - 230, 46)
	local fx = ShopFx.card(card, portrait, {
		Key = "Starter",
		Seed = 0,
		Icons = { icons.Scrap, icons.Gear, icons.Xp },
		Button = button,
		Label = label,
		OnSale = onSale,
	})
	if not owned then
		ShopMotion.bind(scroll, card, {
			Title = title,
			Icons = bonuses,
			Ambient = art,
			Price = if onSale then button else nil,
			Live = fx,
		})
	end
	return fx
end

return StarterCard
