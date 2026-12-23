--!strict
-- Janela SHOP: Bundles (skins), Starter Pack, Forever XP, Game Passes e Admin (esperando referência).
-- Ofertas em Config/MonetizationConfig; quem entrega é o servidor. Id 0 no site = botão "SOON".

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local BundleInventory = require(Shared.Logic.BundleInventory)
local Ledger = require(Shared.Logic.LimitedPassLedger)
local Prices = require(Shared.Logic.Prices)
local UiMotion = require(Shared.Logic.UiMotion)
local ProductConfig = require(Shared.Config.ProductConfig)
local ShopFxConfig = require(Shared.Config.ShopFxConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local TornadoSkinConfig = require(Shared.Config.TornadoSkinConfig)
local BundleFormArt = require(Shared.Config.BundleFormArtConfig)
local TornadoSkins = require(Shared.Logic.TornadoSkins)
local Remotes = require(Shared.Remotes)

local VisualModels = require(script.Parent.Parent.City.VisualModels)
local Style = require(script.Parent.Style)
local ShopPalette = require(Shared.Config.ShopPalette)
local OfferPalette = require(Shared.Config.OfferPalette)
local Menu = require(script.Parent.Menu)
local NativeText = require(script.Parent.NativeText)
local ShopMotion = require(script.Parent.ShopMotion)
local ShopFx = require(script.Parent.ShopFx)
local StarterCard = require(script.Parent.StarterCard)
local OfferStage = require(script.Parent.OfferStage)
local ProgressBar = require(script.Parent.ProgressBar)
local WindConfig = require(Shared.Config.WindConfig)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local localPlayer = Players.LocalPlayer
local icons = MonetizationConfig.Icons
local PW = 600 -- largura útil do painel
-- uma oferta por página; PAGE_H = altura do painel (janela - 79, Menu.window)
local PAGE_H, CARD_Y, CARD_H = 256, 2, 246
local LIGHT = Color3.fromRGB(228, 244, 255)
local YELLOW = Color3.fromHex(ShopPalette.Action)
local ICON_WELL = Color3.fromHex(ShopPalette.Well)
local XP_GOLD = Color3.fromHex(ShopPalette.StarterAccent)

local ShopMenu = {}

local stock: { [string]: number } = {} -- cópias que restam de cada bundle (o servidor conta)
local stockChecked = false
local STOCK_REFRESH_SECONDS = 10

local function decoded(attribute: string): any
	local text = localPlayer:GetAttribute(attribute)
	if type(text) ~= "string" then
		return {}
	end
	local ok, value = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	return if ok and type(value) == "table" then value else {}
end

local PRICE_SIZE = 17 -- todos os preços e botões do Shop com o mesmo tamanho de texto
local CONFIRM_SECONDS = 3
local pending: { Button: GuiButton, Hint: Frame }? = nil

local function cancelConfirm()
	local current = pending
	pending = nil
	if current then
		current.Hint:Destroy()
	end
end

-- Cartões vivos da montagem atual (Key da oferta) e o estado de compra de cada um. O estado é só desenho e sobrevive
-- quando a página é refeita.
type Live = { Fx: ShopFx.Card, Page: number }
local live: { [string]: Live } = {}
local pageNow = 0 -- página em montagem
local buying: { [string]: { State: ShopFx.Buying, Turn: number } } = {}

local function remember(key: string, fx: ShopFx.Card)
	live[key] = { Fx = fx, Page = pageNow }
	local now = buying[key]
	if now and now.State ~= "idle" then
		fx.SetState(now.State)
	end
end

local function purchase(key: string, event: string)
	local now = buying[key] or { State = "idle" :: ShopFx.Buying, Turn = 0 }
	local nextState = UiMotion.purchase(now.State, event) :: ShopFx.Buying
	if nextState == now.State and event ~= "prompt" then
		return
	end
	local turn = now.Turn + 1
	buying[key] = { State = nextState, Turn = turn }
	local card = live[key]
	if card then
		card.Fx.SetState(nextState)
	end
	if nextState ~= "idle" then
		local seconds = if nextState == "paid" then ShopFxConfig.Buy.PaidSeconds else ShopFxConfig.Buy.PromptSeconds
		task.delay(seconds, function()
			if buying[key].Turn == turn then
				purchase(key, "expire")
			end
		end)
	end
end

local function finished(key: string, purchased: boolean)
	purchase(key, if purchased then "paid" else "cancel")
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
	if userId ~= localPlayer.UserId then
		return
	end
	for _, product in ProductConfig do
		if product.ProductId ~= 0 and product.ProductId == productId then
			finished(product.Key, purchased)
		end
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if player ~= localPlayer or passId == 0 then
		return
	end
	for _, pass in MonetizationConfig.Passes do
		if pass.PassId == passId then
			finished(pass.Key, purchased)
		end
	end
	for _, bundle in MonetizationConfig.Bundles do
		if bundle.PassMode and bundle.GamePassId == passId then
			finished(bundle.Key, purchased)
		end
	end
end)

local function refuse(key: string, text: string)
	purchase(key, "cancel")
	InterfaceController.toast(text)
end

local function passBundle(key: string): MonetizationConfig.Bundle?
	for _, bundle in MonetizationConfig.Bundles do
		if bundle.Key == key and bundle.PassMode then
			return bundle
		end
	end
	return nil
end

local function buyProduct(key: string)
	local pass = passBundle(key)
	if pass then
		if not Ledger.enabled(pass.PassMode, pass.PassLaunchEnabled, pass.GamePassId) then
			refuse(key, "COMING SOON")
			return
		end
		if type(ReplicatedStorage:GetAttribute(Prices.attr(key))) ~= "number" then
			refuse(key, "PRICE UNAVAILABLE")
			return
		end
		if stock[key] == nil then
			refuse(key, "STOCK UNAVAILABLE")
			return
		end
		if stock[key] <= 0 then
			refuse(key, "SOLD OUT")
			return
		end
		task.spawn(function()
			local ok, opened, reason = pcall(function()
				return Remotes.func(Remotes.Names.Functions.BeginBundlePassPurchase):InvokeServer(key)
			end)
			if not ok or not opened then
				refuse(
					key,
					if reason == "sold_out"
						then "SOLD OUT"
						elseif reason == "owned" then "ALREADY OWNED"
						elseif reason == "unconfigured" then "COMING SOON"
						elseif reason == "prompt_pending" or reason == "reserved_elsewhere" then "CHECKOUT ALREADY OPEN"
						else "PURCHASE UNAVAILABLE"
				)
			end
		end)
		return
	end
	if stock[key] == 0 then
		refuse(key, "SOLD OUT")
		return
	end
	for _, product in ProductConfig do
		if product.Key == key and product.ProductId ~= 0 then
			MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
			return
		end
	end
	refuse(key, "COMING SOON")
end

-- Botão de preço. owned = já tem; price "SOON" quando a oferta ainda não existe no site.
local function priceButton(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	price: string,
	owned: boolean,
	onSale: boolean,
	onClick: () -> (),
	key: string, -- oferta (estado de compra e ShopFx)
	blockedText: string?
)
	local buyable = not owned and onSale
	local theme = if buyable then "shopBuy" elseif owned then "shopOwned" else "shopBlocked"
	local button = Menu.button(parent, theme, x, y, w, h, 11, nil, true)
	ShopFx.button(button)
	if not owned then
		button.Activated:Connect(function()
			if not onSale or (pending and pending.Button == button) then
				cancelConfirm()
				if onSale then
					purchase(key, "prompt")
				end
				onClick()
				return
			end
			cancelConfirm()
			local hint = Style.block("BuyConfirm", "shopData", UDim2.fromOffset(w + 12, 28), 12, 8)
			hint.AnchorPoint = Vector2.new(0.5, 1)
			hint.Position = UDim2.new(0.5, 0, 0, -3)
			local label = Style.heavy("Text", "CLICK AGAIN TO BUY!", 13)
			label.Size = UDim2.new(1, -6, 1, -2)
			label.Position = UDim2.fromOffset(3, 0)
			label.ZIndex = 13
			label.Parent = hint
			hint.Parent = button
			local current = { Button = button, Hint = hint }
			pending = current
			task.delay(CONFIRM_SECONDS, function()
				if pending == current then
					cancelConfirm()
				end
			end)
		end)
	end
	local text = if owned then "OWNED" elseif buyable then `BUY  {Style.Robux} {price}` else blockedText or "COMING SOON"
	local face = button:FindFirstChild("Face") or button
	local label = Menu.label(face, w / 2, Menu.mid(h), text, PRICE_SIZE)
	Menu.fitText(label, w)
	label.Size = UDim2.fromOffset(label.Size.X.Offset, math.min(label.Size.Y.Offset, h - 12))
	label.TextScaled = true
	if owned then
		Style.ownedCaption(label)
	else
		Style.shopCaption(label, buyable)
	end
	return button, label
end

local function productOnSale(key: string): boolean
	local pass = passBundle(key)
	if pass then
		local left = stock[key]
		return Ledger.enabled(pass.PassMode, pass.PassLaunchEnabled, pass.GamePassId)
			and left ~= nil
			and left > 0
			and type(ReplicatedStorage:GetAttribute(Prices.attr(key))) == "number"
	end
	for _, product in ProductConfig do
		if product.Key == key then
			return product.ProductId ~= 0
		end
	end
	return false
end

local function priceOf(key: string): string
	local pass = passBundle(key)
	if pass then
		return Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(key)), "SOON")
	end
	for _, product in ProductConfig do
		if product.Key == key then
			return product.PriceLabel
		end
	end
	return "?"
end

local function percent(bonus: number): string
	return string.format("+%d%%", math.floor(bonus * 100 + 0.5))
end

-- Página de um bundle. Esquerda: vitrine da skin e as formas. Direita: trilha de bônus em cima; embaixo, objeto
-- (ou como equipar) ao lado de estoque + preço.
local SIDE_X, SIDE_W = 230, 358
local BUY_X, BUY_Y, BUY_W = 408, 182, 180
local function bundlePage(
	pane: Instance,
	scroll: ScrollingFrame,
	perks: any,
	manageSkin: (string) -> (),
	bundle: MonetizationConfig.Bundle
)
	local extra = bundle.Object ~= nil
	local isGalaxy = bundle.Skin == "Dragon"
	local accent = Color3.fromHex(if isGalaxy then ShopPalette.GalaxyInk else ShopPalette.CandyInk)
	local tile = if isGalaxy then "shopGalaxyTile" else "shopCandyTile"
	local card = Menu.block(pane, if isGalaxy then "shopGalaxy" else "shopCandy", 6, CARD_Y, PW, CARD_H, 18, false)
	local look = if isGalaxy then OfferPalette.Galaxy else OfferPalette.Candy
	local title = Menu.label(card, SIDE_X, 19, bundle.Name, 19, "l", accent)
	title.TextXAlignment = Enum.TextXAlignment.Left
	Menu.fitText(title, 250) -- até a etiqueta
	local forms: { ImageLabel } = {}
	local bonuses: { ImageLabel } = {}
	local ready: { [string]: boolean } = {}
	local readyCount = 0
	local legacyBreeze = false
	for _, form in TornadoConfig.Forms do
		local prefab = TornadoSkins.modelName(TornadoSkinConfig, form.Name, bundle.Skin)
		local fallback = TornadoSkins.fallbackModelName(TornadoSkinConfig, form.Name, bundle.Skin)
		if prefab and VisualModels.hasSkin(prefab) then
			ready[form.Name] = true
			readyCount += 1
		elseif isGalaxy and fallback and VisualModels.hasSkin(fallback) then
			legacyBreeze = true
		end
	end
	local tag = Menu.block(card, tile, PW - 128, 10, 116, 26, 9)
	Menu.fitText(Menu.label(tag, 58, Menu.mid(26), bundle.Tag, 12, nil, accent), tag.Size.X.Offset)
	local bundleArt = if isGalaxy then BundleFormArt.Dragon else BundleFormArt.Candy
	local skin = if isGalaxy and not ready.Breeze
		then UiConfig.ShopArt.GalaxyDragon
		else bundleArt.Breeze or UiConfig.ShopArt.CandySwirl
	local availability = if readyCount == 0
		then (if legacyBreeze then "CLASSIC BREEZE" else "SKIN PREVIEW")
		elseif readyCount == 1 and ready.Breeze then "BREEZE READY"
		else string.format("%d FORMS READY", readyCount)
	local burst, portrait, availabilityLabel =
		OfferStage.hero(card, tile, 12, 10, 206, 136, look, skin, availability, YELLOW, 160, 26)
	if readyCount > 0 and not (readyCount == 1 and ready.Breeze) then
		NativeText.set(availabilityLabel, "shop_preview_forms", { count = readyCount }, availability)
	end
	local formSize, formStep = 26, 29.5
	local perRow = math.ceil(#TornadoConfig.Forms / 2)
	for k, form in TornadoConfig.Forms do
		local asset = bundleArt[form.Name]
		if not asset or (isGalaxy and not ready[form.Name]) then
			continue
		end
		local col, row = (k - 1) % perRow, (k - 1) // perRow
		local cx, cy = 25 + col * formStep, 177 + row * 28
		OfferStage.shadow(card, cx, cy + formSize / 2 - 1, 20, 5, look.Shadow)
		forms[k] = Menu.icon(card, asset, cx, cy, formSize)
		forms[k].Name = "Preview_" .. (form.Name:gsub(" ", "_"))
	end
	if next(forms) then
		OfferStage.heading(card, 14, 155, 202, "ALL FORMS", 9.5, 92, accent)
	end
	-- trilha: ícone grande, valor e nome embaixo, direto no card (sem caixa)
	local skinValue, skinDetail = tostring(readyCount), "SKIN\nFORMS"
	if readyCount == 0 then
		skinValue, skinDetail = "SKIN", if legacyBreeze then "CLASSIC\nBREEZE" else "PREVIEW\nONLY"
	elseif readyCount == 1 and ready.Breeze then
		skinValue, skinDetail = "SKIN", "BREEZE\nFORM"
	end
	local trail = {
		{ skinValue, skinDetail },
		{ percent(bundle.Xp), "XP\nFOREVER" },
		{ percent(bundle.Damage), "DAMAGE" },
		{ percent(bundle.Scrap), "SCRAP\nFOREVER" },
		{ bundle.Label, if isGalaxy then "ANIMATED\nTAG" else "NAME\nTAG" },
	}
	local w = SIDE_W / #trail
	for k, item in trail do
		local column = Menu.frame(card, SIDE_X + (k - 1) * w, 38, w, 92)
		local icon = if k == 1 then UiConfig.FormIcons["Void Storm"] else bundle.Perks[k].Icon
		OfferStage.shadow(column, w / 2, 41, 34, 7, look.Shadow)
		bonuses[k] = Menu.icon(column, icon, w / 2, 21, 42)
		local value = Menu.label(column, w / 2, 54, item[1], 14, nil, YELLOW)
		Menu.fitText(value, w + 10) -- fitText tira 12: sobra 1 px de cada lado
		local detail = Menu.label(column, w / 2, 62, item[2], 9.5)
		Menu.fitText(detail, w + 10)
		detail.AnchorPoint = Vector2.new(0.5, 0)
		detail.Size = UDim2.fromOffset(w - 2, 30)
		detail.TextYAlignment = Enum.TextYAlignment.Top
	end
	OfferStage.hairline(card, SIDE_X, 131, SIDE_W)
	local owned = perks.Bundles ~= nil and perks.Bundles[bundle.Key] == true
	local left = if bundle.Limit > 0 then stock[bundle.Key] else nil
	local fraction, stockCopy = BundleInventory.bar(bundle.Limit, left, stockChecked)
	if stockCopy then
		local stockTitle =
			Menu.label(card, BUY_X + BUY_W / 2, 144, "LIMITED STOCK", 15, nil, Color3.fromHex(ShopPalette.StockInk))
		Menu.fitText(stockTitle, BUY_W + 8)
		local outline = stockTitle:FindFirstChildOfClass("UIStroke")
		if outline then -- vermelho direto no rosa/roxo some: o contorno branco separa
			outline.Color = Color3.new(1, 1, 1)
			outline.Thickness = 2.5
		end
		local meter = ProgressBar.new(card, BUY_X, 155, BUY_W, 25, Color3.fromHex(ShopPalette.StockInk))
		meter.Set(fraction or 0, stockCopy)
		local remaining = BundleInventory.count(left)
		if remaining then
			NativeText.set(
				meter.Label,
				if remaining == 0 then "shop_stock_sold" else "shop_stock_left",
				{ count = math.min(remaining, bundle.Limit), total = bundle.Limit },
				stockCopy
			)
		end
	end
	-- mesmo desenho nos dois bundles: título com linha, ícone com raios e sombra, texto à direita
	local infoW = BUY_X - SIDE_X - 10
	local infoIcon = icons.Skin
	if extra then
		for _, object in WindConfig.Objects do
			if object.Id == bundle.Object then
				infoIcon = object.Icon
				break
			end
		end
	end
	OfferStage.heading(card, SIDE_X, 144, infoW, if extra then "BONUS OBJECT" else "HOW TO EQUIP", 9.5, 118, accent)
	local cy = if extra then 172 else 175
	OfferStage.rays(card, SIDE_X + 21, cy, 46, look.Rays)
	OfferStage.shadow(card, SIDE_X + 21, cy + 18, 32, 6, look.Shadow)
	table.insert(bonuses, Menu.icon(card, infoIcon, SIDE_X + 21, cy, 38))
	local function info(x: number, y: number, width: number, text: string, size: number, color: Color3?, height: number)
		local label = Menu.label(card, x, y, text, size, "l", color)
		label.TextXAlignment = Enum.TextXAlignment.Left
		Menu.fitText(label, width + 12)
		label.Size = UDim2.fromOffset(width, height)
	end
	local textX, textW = SIDE_X + 48, infoW - 48
	if extra then
		info(textX, 158, textW, "BABY DRAGON", 10, accent, 17)
		info(textX, 172, textW, "+25% XP", 13, YELLOW, 20)
		info(textX, 186, textW, "Breathes fire", 9.5, nil, 16)
	else
		info(textX, 164, textW, "EQUIP IT IN", 12.5, YELLOW, 20)
		info(textX, 181, textW, "INDEX > SKINS", 12.5, nil, 20)
	end
	-- aviso claro: botão que já abre a skin no INDEX
	local where = Menu.button(
		card,
		if isGalaxy then "shopGalaxyAction" else "shopCandyAction",
		SIDE_X,
		195,
		infoW,
		31,
		9,
		function()
			manageSkin(bundle.Skin)
		end
	)
	where.Name = "WhereToEquip"
	Menu.fitText(Menu.label(where, infoW / 2, Menu.mid(31), "WHERE TO EQUIP >", 12), infoW - 8)
	local price: GuiButton? = nil
	local priceLabel: TextLabel? = nil
	if owned then
		local manage = Menu.button(card, "shopNav", BUY_X, BUY_Y, BUY_W, 44, 11, function()
			manageSkin(bundle.Skin)
		end)
		Menu.fitText(Menu.label(manage, BUY_W / 2, Menu.mid(44), "MANAGE SKIN", 13), BUY_W)
	elseif left == 0 then
		local sold = Menu.button(card, "shopBlocked", BUY_X, BUY_Y, BUY_W, 44, 11)
		Style.shopCaption(Menu.label(sold, BUY_W / 2, Menu.mid(44), "SOLD OUT", PRICE_SIZE), false)
	else
		price, priceLabel = priceButton(
			card,
			BUY_X,
			BUY_Y,
			BUY_W,
			44,
			priceOf(bundle.Key),
			owned,
			productOnSale(bundle.Key),
			function()
				buyProduct(bundle.Key)
			end,
			bundle.Key,
			if bundle.Limit > 0 and left == nil then stockCopy else nil
		)
	end
	local sale = productOnSale(bundle.Key)
	local fx = ShopFx.card(card, portrait, {
		Key = bundle.Key,
		Seed = if isGalaxy then 3 else 1,
		Icons = {},
		Button = price,
		Label = priceLabel,
		OnSale = sale,
	})
	remember(bundle.Key, fx)
	ShopMotion.bind(scroll, card, {
		Title = title,
		Ambient = burst,
		Icons = bonuses,
		Forms = forms,
		Price = if sale then price else nil,
		Live = fx,
	})
end

-- Cartão pequeno (passe, degrau, evento): a arte, o fundo e o botão ganham vida pelo ShopFx.
local function enliven(
	scroll: ScrollingFrame,
	card: Frame,
	icon: ImageLabel,
	key: string,
	look: string,
	seed: number,
	onSale: boolean,
	button: GuiButton,
	label: TextLabel
)
	local fx = ShopFx.card(card, icon, {
		Key = look,
		Seed = seed,
		Icons = { icon.Image },
		Button = button,
		Label = label,
		OnSale = onSale,
	})
	remember(key, fx)
	ShopMotion.bind(scroll, card, { Icons = {}, Live = fx })
end

local function starter(pane: Instance, scroll: ScrollingFrame, perks: any)
	local pack = MonetizationConfig.Starter
	local owned = perks.Starter == true
	local sale = productOnSale(pack.Key)
	local fx = StarterCard.strip(pane, scroll, CARD_Y, owned, sale, function(_card, x, y, w, h)
		local button, label = priceButton(_card, x, y, w, h, pack.Price, owned, sale, function()
			buyProduct(pack.Key)
		end, pack.Key)
		if sale and not owned then
			StarterCard.bindPrice(label, true, "BUY  ")
		end
		return button, label
	end)
	remember(pack.Key, fx)
end

local function forever(pane: Instance, scroll: ScrollingFrame, perks: any)
	local intro = Menu.label(
		pane,
		PW / 2 + 6,
		11,
		"Buy in order · each step replaces the last one · never expires",
		11,
		"c",
		LIGHT
	)
	Menu.fitText(intro, PW)
	intro.TextScaled = true
	local have = tonumber(perks.Forever) or 0
	for step, def in MonetizationConfig.Forever do
		local nextOne = step == have + 1
		local theme = if nextOne then "offerGold" elseif step <= have then "shopPanel" else "shopBlocked"
		local card =
			Menu.block(pane, theme, 6 + ((step - 1) % 3) * 202, 20 + ((step - 1) // 3) * 115, 196, 111, 16, false)
		local icon = Menu.icon(card, icons.Xp, 32, 29, 38)
		Menu.label(card, 90, 28, `{def.Mult}x`, 24, nil, if step <= have or nextOne then XP_GOLD else LIGHT)
		Menu.label(card, 154, 28, "XP\nFOREVER", 9.5)
		if step <= have or nextOne then
			local sale = nextOne and productOnSale(def.Key)
			local button, label = priceButton(card, 12, 49, 172, 44, def.Price, step <= have, sale, function()
				buyProduct(def.Key)
			end, def.Key)
			enliven(scroll, card, icon, def.Key, "Forever", step, sale, button, label)
		else
			-- Degraus indisponíveis: somente o cadeado central, sem texto de compra.
			local locked = Menu.block(card, "shopBlocked", 12, 49, 172, 44, 11)
			Menu.icon(locked, icons.Lock, 86, Menu.mid(44), 29)
		end
	end
end

-- Cartão de passe: título no alto, disco claro com o ícone à esquerda, benefício à direita e o botão embaixo, na
-- largura toda. Os seis cabem numa página (3 x 2). Cor de fundo por passe (Config). Texto longo (VIP) mostra um
-- resumo e o botão "i" abre tudo.
local PASS_W, PASS_H = 196, 120
local function passes(pane: Instance, scroll: ScrollingFrame, owned: any)
	for k, pass in MonetizationConfig.Passes do
		if pass.ShopHidden then
			continue -- fica no fim da lista: não abre buraco na grade
		end
		local card = Menu.block(
			pane,
			pass.Theme,
			6 + ((k - 1) % 3) * (PASS_W + 6),
			CARD_Y + ((k - 1) // 3) * (PASS_H + 6),
			PASS_W,
			PASS_H,
			16,
			false
		)
		Menu.label(card, 14, 16, pass.Name, 12, "l")
		local disc = Menu.frame(card, 13, 26, 32, 32)
		disc.BackgroundColor3 = ICON_WELL
		disc.BackgroundTransparency = 0.72
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = disc
		local icon = Menu.icon(card, pass.Icon, 29, 42, 32)
		-- com o botão "i" no canto, o texto começa abaixo dele
		local text = Menu.paragraph(
			card,
			50,
			if pass.Short then 36 else 28,
			136,
			if pass.Short then 24 else 30,
			pass.Short or pass.Text,
			9.5
		)
		text.TextXAlignment = Enum.TextXAlignment.Center
		local have, sale = owned[pass.Key] == true, pass.PassId ~= 0
		local button, label = priceButton(card, 12, 60, 172, 44, pass.Price, have, sale, function()
			if pass.PassId == 0 then
				InterfaceController.toast("COMING SOON")
			else
				MarketplaceService:PromptGamePassPurchase(localPlayer, pass.PassId)
			end
		end, pass.Key)
		enliven(scroll, card, icon, pass.Key, pass.Key, k, sale and not have, button, label)
		if pass.Short then -- "i": todos os benefícios antes de comprar (sem hover)
			local sheet = Menu.block(pane, "shopShell", 6, CARD_Y, PW, CARD_H, 16, false) -- cobre a página
			sheet.ZIndex = 6
			sheet.Visible = false
			Menu.label(sheet, PW / 2, 28, pass.Name, 20)
			Menu.paragraph(sheet, 60, 60, PW - 120, 100, pass.Text, 14)
			local close = Menu.button(sheet, "shopNav", PW / 2 - 70, CARD_H - 58, 140, 46, 11, function()
				sheet.Visible = false
			end)
			Menu.label(close, 70, Menu.mid(46), "BACK", 15)
			local function show()
				sheet.Visible = true
			end
			local more = Menu.button(card, "cyan", PASS_W - 39, 10, 26, 26, 13, show)
			more.Name = "Info"
			Menu.label(more, 13, Menu.mid(26), "i", 15)
			local hit = Instance.new("TextButton") -- alvo de 44 px em volta da bolinha
			hit.Text = ""
			hit.BackgroundTransparency = 1
			hit.Position = UDim2.fromOffset(-9, -9)
			hit.Size = UDim2.fromOffset(44, 44)
			hit.ZIndex = more.ZIndex + 4
			hit.Activated:Connect(show)
			hit.Parent = more
		end
	end
end

-- Cartão de evento (3 por página): ícone e nome em cima, etiqueta, texto e o botão na largura toda.
-- Vale para o servidor inteiro (por isso a etiqueta).
local ADMIN_W, ADMIN_PER_PAGE = 196, 3
local function admin(pane: Instance, scroll: ScrollingFrame, first: number)
	for k = first, math.min(first + ADMIN_PER_PAGE - 1, #MonetizationConfig.Admin) do
		local event = MonetizationConfig.Admin[k]
		local card =
			Menu.block(pane, "offerViolet", 6 + (k - first) * (ADMIN_W + 6), CARD_Y, ADMIN_W, CARD_H, 16, false)
		local icon = Menu.icon(card, event.Icon, 36, 36, 52)
		local name = Menu.paragraph(card, 68, 8, ADMIN_W - 76, 56, event.Name, 10.5)
		name.TextYAlignment = Enum.TextYAlignment.Center
		local tag = Menu.block(card, "shopGalaxyTile", 12, 68, ADMIN_W - 24, 28, 8)
		Menu.fitText(Menu.label(tag, (ADMIN_W - 24) / 2, Menu.mid(28), "WHOLE SERVER", 11), ADMIN_W - 24)
		Menu.paragraph(card, 12, 101, ADMIN_W - 24, 76, event.Text, 9.5)
		local sale = productOnSale(event.Key)
		local button, label = priceButton(card, 12, 178, ADMIN_W - 24, 44, event.Price, false, sale, function()
			buyProduct(event.Key)
		end, event.Key)
		enliven(scroll, card, icon, event.Key, event.Key, k, sale, button, label)
	end
end

-- Quantas ofertas o jogador ainda não tem (selo "!" do SHOP): pacote não comprado e com cópias, Starter, próximo
-- degrau do FOREVER XP e passes. Conta as SOON (Id 0) também: hoje todas são, e o usuário quer o selo no SHOP.
function ShopMenu.offers(): number
	local perks, owned = decoded("Perks"), decoded("Passes")
	local n = 0
	for _, bundle in MonetizationConfig.Bundles do
		local have = perks.Bundles ~= nil and perks.Bundles[bundle.Key] == true
		if not have and stock[bundle.Key] ~= 0 then
			n += 1
		end
	end
	if perks.Starter ~= true then
		n += 1
	end
	local step = MonetizationConfig.Forever[(tonumber(perks.Forever) or 0) + 1]
	if step then
		n += 1
	end
	for _, pass in MonetizationConfig.Passes do
		if owned[pass.Key] ~= true and not pass.ShopHidden then
			n += 1
		end
	end
	return n
end

function ShopMenu.build(manageSkin: (string) -> ()): (Menu.Window, (string) -> ())
	local window = Menu.window("SHOP", icons.Basket, {
		{ Name = "STARTER", Icon = icons.StarterPack, Height = 0 },
		{ Name = "PASSES", Icon = icons.Passes, Height = 0 },
		{ Name = "BUNDLES", Icon = icons.BundleTab, Height = 0 },
		{ Name = "FOREVER XP", Icon = icons.Xp, Height = 0 },
		{ Name = "ADMIN", Icon = icons.Admin, Height = 0 },
	}, 652, PAGE_H + 79, "shopHeader", true)
	local scroll = window.Panes[1]
	-- Páginas de PAGE_H (a altura do painel): uma oferta inteira por vez, sem sobra da vizinha.
	local keys: { string } = {} -- chave de cada página, na ordem
	local owner: { number } = {} -- aba de cada página
	local tops: { [number]: number } = {} -- primeira página (de 0) de cada aba; nil se a seção não existe
	local rest = 0 -- onde a rolagem parou, em páginas (1.4 = entre a segunda e a terceira)
	local moving: Tween? = nil
	local function go(page: number, animated: boolean)
		rest = math.clamp(page, 0, math.max(#keys - 1, 0))
		if moving then
			moving:Cancel()
			moving = nil
		end
		local goal = Vector2.new(0, rest * scroll.AbsoluteSize.Y)
		if not animated or GuiService.ReducedMotionEnabled then
			scroll.CanvasPosition = goal
			task.defer(
				function() -- o tamanho novo da rolagem só vale depois do layout; antes disso a posição é cortada
					if not moving then
						scroll.CanvasPosition = Vector2.new(0, rest * scroll.AbsoluteSize.Y)
					end
				end
			)
			return
		end
		local tween = TweenService:Create(
			scroll,
			TweenInfo.new(ShopFxConfig.Scroll.Time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CanvasPosition = goal }
		)
		moving = tween
		tween.Completed:Once(function()
			if moving == tween then
				moving = nil
			end
		end)
		tween:Play()
	end
	local function position(): number
		return scroll.CanvasPosition.Y / math.max(scroll.AbsoluteSize.Y, 1)
	end
	local function visible(): number -- página (de 0) que mais aparece
		return math.clamp(math.round(position()), 0, math.max(#keys - 1, 0))
	end
	local unsettled = false -- a rolagem ainda não parou
	local openedAt = -math.huge
	local celebration = 0 -- > 0: um cartão comemora; ninguém refaz as páginas até acabar
	local function refresh()
		if celebration > 0 then
			return
		end
		table.clear(live)
		if unsettled and not moving then
			rest = position()
		end
		local near = math.round(rest)
		local shown = keys[near + 1] -- atualizar estoque/posse não tira o jogador da oferta que ele via
		cancelConfirm()
		Menu.clear(scroll)
		table.clear(keys)
		table.clear(owner)
		table.clear(tops)
		local perks, ownedPasses = decoded("Perks"), decoded("Passes")
		local function page(tab: number, key: string): Frame
			local index = #keys
			pageNow = index
			tops[tab] = tops[tab] or index
			table.insert(keys, key)
			table.insert(owner, tab)
			return Menu.frame(scroll, 0, index * PAGE_H, PW + 12, PAGE_H)
		end
		window.ShowTab(1, perks.Starter ~= true)
		if perks.Starter ~= true then
			starter(page(1, "Starter"), scroll, perks)
		end
		passes(page(2, "Passes"), scroll, ownedPasses)
		for _, bundle in MonetizationConfig.Bundles do
			bundlePage(page(3, bundle.Key), scroll, perks, manageSkin, bundle)
		end
		forever(page(4, "Forever"), scroll, perks)
		for first = 1, #MonetizationConfig.Admin, ADMIN_PER_PAGE do
			admin(page(5, `Admin{first}`), scroll, first)
		end
		scroll.CanvasSize = UDim2.fromOffset(0, #keys * PAGE_H)
		go((table.find(keys, shown or "") or near + 1) - 1 + rest - near, false)
		window.Mark(owner[math.round(rest) + 1])
		if os.clock() - openedAt < ShopFxConfig.Panel.Open then -- o estoque pode refazer as páginas na abertura
			for _, card in live do
				card.Fx.Opened() -- só estoura quem estiver na tela
			end
		end
	end
	window.Root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Root.Visible then
			cancelConfirm()
		end
	end)
	window.OnTab = function(index: number)
		cancelConfirm()
		go(tops[index] or 0, true)
	end
	local touches: { [InputObject]: boolean } = {}
	local function letGo() -- o jogador mexeu: a mão dele vale mais que o ajuste
		if moving then
			moving:Cancel()
			moving = nil
		end
	end
	UserInputService.TouchStarted:Connect(function(input)
		touches[input] = true
		letGo()
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			letGo()
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		touches[input] = nil
	end)
	local change = 0
	local function settle() -- rolagem parada de vez e dedo/mouse solto: só acerta o que já está quase alinhado
		change += 1
		unsettled = true
		local mine = change
		task.delay(ShopFxConfig.Scroll.Quiet, function()
			if mine ~= change or #keys == 0 or not window.IsOpen() then
				return
			end
			if next(touches) or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				settle()
				return
			end
			unsettled = false
			local at = position()
			local goal = UiMotion.page(at, #keys, ShopFxConfig.Scroll.Near)
			if goal and math.abs(at - goal) > 0.004 then
				go(goal, true)
			else
				rest = math.clamp(at, 0, #keys - 1)
			end
		end)
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function() -- aba ativa acompanha a rolagem
		if #keys == 0 then
			return
		end
		window.Mark(owner[visible() + 1])
		settle()
	end)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() -- a escala mudou: continua na mesma oferta
		go(rest, false)
	end)
	-- Atualiza apenas com a loja aberta e só redesenha quando o saldo confirmado muda.
	local fetching = false
	local function fetchStock()
		if fetching then
			return
		end
		fetching = true
		local ok, result = pcall(function()
			return Remotes.func(Remotes.Names.Functions.BundleStock):InvokeServer()
		end)
		fetching = false
		local changed = not stockChecked
		stockChecked = true
		if ok and type(result) == "table" then
			for _, bundle in MonetizationConfig.Bundles do
				local value = BundleInventory.count(result[bundle.Key])
				if value ~= nil and bundle.Limit > 0 then
					value = math.min(value, bundle.Limit)
					if stock[bundle.Key] ~= value then
						stock[bundle.Key] = value
						changed = true
					end
				end
			end
		end
		if changed and window.IsOpen() then
			refresh()
		end
	end
	window.OnOpen = function()
		celebration = 0
		if not window.IsOpen() then
			unsettled = false -- fechou no meio de uma rolagem: vale a última posição guardada
			openedAt = os.clock()
		end
		refresh()
		task.spawn(fetchStock)
	end
	task.spawn(function()
		while true do
			task.wait(STOCK_REFRESH_SECONDS)
			if window.IsOpen() then
				fetchStock()
			end
		end
	end)
	-- Comemora os cartões confirmados que estão na tela e só depois refaz as páginas. false = nenhum à vista.
	local function celebrate(list: { string }): boolean
		local at = visible()
		local any = false
		for _, key in list do
			purchase(key, "confirm")
			local card = live[key]
			if card and card.Page == at and window.IsOpen() then
				card.Fx.Celebrate()
				any = true
			end
		end
		if any then
			cancelConfirm()
			local mine = os.clock()
			celebration = mine
			task.delay(ShopFxConfig.Buy.Show, function()
				if celebration == mine then
					celebration = 0
					if window.IsOpen() then
						refresh()
					end
				end
			end)
		end
		return any
	end
	-- A posse publicada pelo servidor é a única confirmação de compra; nil = o save ainda não chegou.
	local function ownedKeys(attribute: string): { [string]: boolean }?
		if type(localPlayer:GetAttribute(attribute)) ~= "string" then
			return nil
		end
		local data = decoded(attribute)
		if attribute == "Passes" then
			return data
		end
		local have: { [string]: boolean } = { [MonetizationConfig.Starter.Key] = data.Starter == true }
		for _, bundle in MonetizationConfig.Bundles do
			have[bundle.Key] = type(data.Bundles) == "table" and data.Bundles[bundle.Key] == true
		end
		for step, def in MonetizationConfig.Forever do
			have[def.Key] = (tonumber(data.Forever) or 0) >= step
		end
		return have
	end
	for _, attribute in { "Perks", "Passes" } do
		local before = ownedKeys(attribute)
		localPlayer:GetAttributeChangedSignal(attribute):Connect(function()
			local now = ownedKeys(attribute)
			local fresh = {}
			for key, has in now or {} do
				if before and has == true and before[key] ~= true then
					-- posse de game pass também chega ao entrar no jogo: só vale como compra se o botão foi usado aqui
					local asked = buying[key] ~= nil and buying[key].State ~= "idle"
					if asked or not (attribute == "Passes" or passBundle(key)) then
						table.insert(fresh, key)
					end
				end
			end
			before = now
			if not celebrate(fresh) and window.IsOpen() then
				refresh()
			end
		end)
	end
	-- Evento de ADMIN não vira posse: a confirmação é o aviso de entrega do servidor (Grants.give).
	Remotes.event(Remotes.Names.Events.RewardGranted).OnClientEvent:Connect(function(text)
		for _, event in MonetizationConfig.Admin do
			local now = buying[event.Key]
			if now and now.State ~= "idle" and text == "+ " .. event.Name then
				celebrate({ event.Key })
			end
		end
	end)
	for _, bundle in MonetizationConfig.Bundles do
		if bundle.PassMode then
			ReplicatedStorage:GetAttributeChangedSignal(Prices.attr(bundle.Key)):Connect(function()
				if window.IsOpen() then
					refresh()
				end
			end)
		end
	end
	return window,
		function(bundleKey: string)
			window.Open()
			go((table.find(keys, bundleKey) or (tops[3] or 0) + 1) - 1, false)
		end
end

return ShopMenu
