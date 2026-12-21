--!strict
-- Janela SHOP: Bundles (skins), Starter Pack, Forever XP, Game Passes e Admin (esperando referência).
-- Ofertas em Config/MonetizationConfig; quem entrega é o servidor. Id 0 no site = botão "SOON".

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local BundleInventory = require(Shared.Logic.BundleInventory)
local Ledger = require(Shared.Logic.LimitedPassLedger)
local Prices = require(Shared.Logic.Prices)
local ProductConfig = require(Shared.Config.ProductConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local TornadoSkinConfig = require(Shared.Config.TornadoSkinConfig)
local BundleFormArt = require(Shared.Config.BundleFormArtConfig)
local TornadoSkins = require(Shared.Logic.TornadoSkins)
local Remotes = require(Shared.Remotes)

local VisualModels = require(script.Parent.Parent.City.VisualModels)
local Style = require(script.Parent.Style)
local ShopPalette = require(Shared.Config.ShopPalette)
local Menu = require(script.Parent.Menu)
local ShopMotion = require(script.Parent.ShopMotion)
local StarterCard = require(script.Parent.StarterCard)
local WindConfig = require(Shared.Config.WindConfig)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local localPlayer = Players.LocalPlayer
local icons = MonetizationConfig.Icons
local PW = 536 -- largura útil do painel
local LIGHT = Color3.fromRGB(228, 244, 255)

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
			InterfaceController.toast("COMING SOON")
			return
		end
		if type(ReplicatedStorage:GetAttribute(Prices.attr(key))) ~= "number" then
			InterfaceController.toast("PRICE UNAVAILABLE")
			return
		end
		if stock[key] == nil then
			InterfaceController.toast("STOCK UNAVAILABLE")
			return
		end
		if stock[key] <= 0 then
			InterfaceController.toast("SOLD OUT")
			return
		end
		task.spawn(function()
			local ok, opened, reason = pcall(function()
				return Remotes.func(Remotes.Names.Functions.BeginBundlePassPurchase):InvokeServer(key)
			end)
			if not ok or not opened then
				InterfaceController.toast(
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
		InterfaceController.toast("SOLD OUT")
		return
	end
	for _, product in ProductConfig do
		if product.Key == key and product.ProductId ~= 0 then
			MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
			return
		end
	end
	InterfaceController.toast("COMING SOON")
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
	blockedText: string?
)
	local buyable = not owned and onSale
	local theme = if buyable then "shopBuy" else "shopBlocked"
	local button = Menu.button(parent, theme, x, y, w, h, 11)
	if not owned then
		button.Activated:Connect(function()
			if not onSale or (pending and pending.Button == button) then
				cancelConfirm()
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
	local label = Menu.label(button, w / 2, Menu.mid(h), text, PRICE_SIZE)
	Menu.fitText(label, w)
	label.Size = UDim2.fromOffset(label.Size.X.Offset, math.min(label.Size.Y.Offset, h - 12))
	label.TextScaled = true
	Style.shopCaption(label, buyable)
	return button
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

local BUNDLE_HEIGHT = 356
local BUNDLE_GAP = 14
local GALAXY_EXTRA_HEIGHT = 90 -- duas fileiras de formas e uma linha só para objeto/preço

local function bundleHeight(hasObject: boolean): number
	return BUNDLE_HEIGHT + (if hasObject then GALAXY_EXTRA_HEIGHT else 0)
end

local function bundles(pane: Instance, scroll: ScrollingFrame, perks: any, manageSkin: (string) -> ()): number
	local y = 6
	for _, bundle in MonetizationConfig.Bundles do
		local extra = bundle.Object ~= nil
		local h = bundleHeight(extra)
		local lower = if extra then GALAXY_EXTRA_HEIGHT else 0
		local card = Menu.block(pane, "shopPanel", 6, y, PW, h, 18, false)
		local title = Menu.label(card, 16, 24, bundle.Name, 24, "l")
		local forms: { ImageLabel } = {}
		local bonuses: { ImageLabel } = {}
		local ready: { [string]: boolean } = {}
		local readyCount = 0
		local isGalaxy = bundle.Skin == "Dragon"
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
		local tag = Menu.block(card, "shopData", PW - 148, 10, 132, 28, 9)
		Menu.fitText(Menu.label(tag, 66, 13, bundle.Tag, 12), tag.Size.X.Offset)
		local bundleArt = if isGalaxy then BundleFormArt.Dragon else BundleFormArt.Candy
		local skin = if isGalaxy and not ready.Breeze
			then UiConfig.ShopArt.GalaxyDragon
			else bundleArt.Breeze or UiConfig.ShopArt.CandySwirl
		local hero =
			Menu.icon(card, skin, if extra then 88 else 96, if extra then 90 else 98, if extra then 96 else 110)
		local availability = if readyCount == 0
			then (if legacyBreeze then "CLASSIC BREEZE" else "SKIN PREVIEW")
			elseif readyCount == 1 and ready.Breeze then "BREEZE SKIN AVAILABLE"
			else string.format("%d FORMS READY", readyCount)
		Menu.label(card, if extra then 88 else 96, 160, availability, 11)
		local formSize, formStep = 36, 44
		local perRow = math.ceil(#TornadoConfig.Forms / 2)
		for k, form in TornadoConfig.Forms do
			local asset = bundleArt[form.Name]
			if not asset or (isGalaxy and not ready[form.Name]) then
				continue
			end
			local col, row = (k - 1) % perRow, (k - 1) // perRow
			forms[k] = Menu.icon(
				card,
				asset,
				14 + formSize / 2 + col * formStep,
				(if extra then 275 else 262) + row * (if extra then 40 else 36),
				formSize
			)
			forms[k].Name = "Preview_" .. (form.Name:gsub(" ", "_"))
		end
		-- vantagens em grade: skin | XP, dano | scrap, e a name tag num bloco largo embaixo
		local colW = (PW - 202 - 8) / 2
		for k, perk in bundle.Perks do
			local wide = k == 5
			local w = if wide then PW - 202 else colW
			local ph = if wide then 50 else 64
			local x = 190 + if wide then 0 else (k - 1) % 2 * (colW + 8)
			local py = 48 + if wide then 144 else (k - 1) // 2 * 72
			local line = Menu.block(card, "shopData", x, py, w, ph, 10)
			bonuses[k] = Menu.icon(line, perk.Icon, 24, ph / 2, 30)
			local availability = if readyCount == 0
				then (if legacyBreeze then "SKIN: CLASSIC BREEZE" else "SKIN: PREVIEW ONLY FOR NOW")
				elseif readyCount == 1 and ready.Breeze then "SKIN: BREEZE (MORE FORMS LATER)"
				else string.format("SKIN: %d FORMS READY", readyCount)
			local copy = if k == 1 then availability else perk.Text
			local text = Menu.paragraph(line, 46, 4, w - 52, ph - 8, copy, 12)
			text.TextYAlignment = Enum.TextYAlignment.Center
			local constraint = text:FindFirstChildOfClass("UITextSizeConstraint")
			if constraint then
				constraint.MinTextSize = 1
				constraint.MaxTextSize = text.TextSize
			end
			text.TextScaled = true
			text.TextColor3 = Color3.new(1, 1, 1)
		end
		local owned = perks.Bundles ~= nil and perks.Bundles[bundle.Key] == true
		local left = if bundle.Limit > 0 then stock[bundle.Key] else nil
		local soldOut = left == 0
		local fraction, stockCopy = BundleInventory.bar(bundle.Limit, left, stockChecked)
		if stockCopy then
			local banner = Menu.block(card, "shopData", 24, if extra then 204 else 178, 156, 48, 10)
			Menu.fitText(Menu.label(banner, 78, 9, "LIMITED STOCK", 10), 156)
			local track = Menu.frame(banner, 10, 19, 136, 8)
			track.BackgroundTransparency = 0
			track.BackgroundColor3 = Color3.fromHex(ShopPalette.StockTrack)
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = track
			if fraction and fraction > 0 then
				local fill = Menu.frame(track, 0, 0, 0, 0)
				fill.Size = UDim2.fromScale(fraction, 1)
				fill.BackgroundTransparency = 0
				fill.BackgroundColor3 = Color3.fromHex(ShopPalette.Stock)
				local fillRound = round:Clone()
				fillRound.Parent = fill
			end
			Menu.fitText(Menu.label(banner, 78, 35, stockCopy, 9.5), 156)
		end
		if extra then
			local box = Menu.block(card, "shopData", 14, 252 + lower, 322, 58, 12)
			for _, object in WindConfig.Objects do
				if object.Id == bundle.Object then
					table.insert(bonuses, Menu.icon(box, object.Icon, 30, 29, 48))
					break
				end
			end
			local name = Menu.label(box, 62, 19, "BABY DRAGON OBJECT", 14, "l")
			local detail =
				Menu.label(box, 62, 41, "Breathes fire on buildings · +25% XP", 11, "l", Color3.new(1, 1, 1))
			for _, label in { name, detail } do
				label.TextXAlignment = Enum.TextXAlignment.Left
				Menu.fitText(label, box.Size.X.Offset - label.Position.X.Offset)
			end
		end
		local price: GuiButton? = nil
		if owned then
			local manage = Menu.button(card, "shopData", PW - 180, 254 + lower, 164, 54, 11, function()
				manageSkin(bundle.Skin)
			end)
			Menu.fitText(Menu.label(manage, 82, Menu.mid(54), "MANAGE SKIN", 13), 164)
		elseif left == 0 then
			local sold = Menu.button(card, "shopBlocked", PW - 180, 254 + lower, 164, 54, 11)
			Style.shopCaption(Menu.label(sold, 82, Menu.mid(54), "SOLD OUT", PRICE_SIZE), false)
		else
			price = priceButton(
				card,
				PW - 180,
				254 + lower,
				164,
				54,
				priceOf(bundle.Key),
				owned,
				productOnSale(bundle.Key),
				function()
					buyProduct(bundle.Key)
				end,
				if bundle.Limit > 0 and left == nil then stockCopy else nil
			)
		end
		if not owned and not soldOut then
			ShopMotion.bind(scroll, card, {
				Title = title,
				Hero = hero,
				Icons = bonuses,
				Forms = forms,
				Price = if productOnSale(bundle.Key) then price else nil,
			})
		end
		local guideHeight = 36
		local guide = Menu.block(card, "shopData", 14, 314 + lower, PW - 28, guideHeight, 9)
		local guideText =
			Menu.label(guide, (PW - 28) / 2, Menu.mid(guideHeight), "EQUIP SKINS IN INDEX > FORMS > SKINS", 12.5)
		Menu.fitText(guideText, PW - 28)
		guideText.Size = UDim2.fromOffset(guideText.Size.X.Offset, 23)
		guideText.TextScaled = true
		y += h + BUNDLE_GAP
	end
	return y
end

local function starter(pane: Instance, scroll: ScrollingFrame, perks: any): number
	local pack = MonetizationConfig.Starter
	local owned = perks.Starter == true
	local sale = productOnSale(pack.Key)
	return StarterCard.strip(pane, scroll, 6, owned, sale, function(_card, x, y, w, h)
		return priceButton(_card, x, y, w, h, pack.Price, owned, sale, function()
			buyProduct(pack.Key)
		end)
	end)
end

local function forever(pane: Instance, scroll: ScrollingFrame, perks: any)
	local intro =
		Menu.label(pane, PW / 2, 10, "Buy in order · each step replaces the last one · never expires", 11, "c", LIGHT)
	Menu.fitText(intro, PW)
	intro.TextScaled = true
	local have = tonumber(perks.Forever) or 0
	for step, def in MonetizationConfig.Forever do
		local nextOne = step == have + 1
		local theme = if step <= have or nextOne then "shopPanel" else "shopBlocked"
		local card =
			Menu.block(pane, theme, 6 + ((step - 1) % 3) * 178, 28 + ((step - 1) // 3) * 158, 170, 148, 16, true)
		local icon = Menu.icon(card, icons.Xp, 40, 48, 52)
		if nextOne then
			ShopMotion.bind(scroll, card, { Icons = { icon }, Starter = true })
		end
		Menu.label(card, 112, 48, `{def.Mult}x`, 34)
		Menu.label(card, 85, 82, "XP FOREVER", 11)
		if step <= have or nextOne then
			priceButton(card, 10, 94, 150, 46, def.Price, step <= have, productOnSale(def.Key), function()
				buyProduct(def.Key)
			end)
		else
			-- ainda não dá para comprar: cinza (igual ao botão de preço), preço no centro e cadeado normal no canto de cima do card
			local locked = Menu.block(card, "shopBlocked", 10, 94, 150, 46, 11)
			local label = Menu.label(locked, 75, Menu.mid(46), `LOCKED  {Style.Robux} {def.Price}`, 13)
			Menu.fitText(label, 150)
			label.TextScaled = true
			Style.shopCaption(label, false)
			Menu.icon(card, icons.Lock, 146, 24, 34)
		end
	end
end

-- Cartão de passe no estilo V4: título no alto, disco claro com o ícone à esquerda, benefício à direita e o botão
-- logo abaixo dele. Cor de fundo por passe (Config). Texto longo (VIP) mostra um resumo e DETAILS abre tudo.
local PASS_W, PASS_H = 262, 150
local function passes(pane: Instance, scroll: ScrollingFrame, owned: any)
	for k, pass in MonetizationConfig.Passes do
		local card = Menu.block(
			pane,
			"shopPanel",
			6 + ((k - 1) % 2) * (PASS_W + 6),
			6 + ((k - 1) // 2) * (PASS_H + 8),
			PASS_W,
			PASS_H,
			16,
			true
		)
		Menu.label(card, 14, 20, pass.Name, 17, "l")
		local disc = Menu.frame(card, 12, 40, 84, 84)
		disc.BackgroundColor3 = LIGHT
		disc.BackgroundTransparency = 0.72
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = disc
		local icon = Menu.icon(card, pass.Icon, 54, 82, 74)
		if owned[pass.Key] ~= true then
			ShopMotion.bind(scroll, card, { Icons = { icon } })
		end
		local text = Menu.paragraph(card, 104, 42, 150, 44, pass.Short or pass.Text, 12.5)
		text.TextXAlignment = Enum.TextXAlignment.Center
		priceButton(card, 104, 92, 150, 40, pass.Price, owned[pass.Key] == true, pass.PassId ~= 0, function()
			if pass.PassId == 0 then
				InterfaceController.toast("COMING SOON")
			else
				MarketplaceService:PromptGamePassPurchase(localPlayer, pass.PassId)
			end
		end)
		if pass.Short then -- DETAILS: todos os benefícios antes de comprar (sem hover)
			local sheet = Menu.block(card, "navy", 0, 0, PASS_W, PASS_H, 16, false)
			sheet.ZIndex = 6
			sheet.Visible = false
			Menu.paragraph(sheet, 14, 14, PASS_W - 28, PASS_H - 70, pass.Text, 13)
			local close = Menu.button(sheet, "red", PASS_W / 2 - 60, PASS_H - 52, 120, 38, 11, function()
				sheet.Visible = false
			end)
			Menu.label(close, 60, 17, "BACK", 15)
			local more = Menu.button(card, "navy", 150, 6, 100, 26, 8, function()
				sheet.Visible = true
			end)
			Menu.label(more, 50, 11, "DETAILS", 12)
		end
	end
end

-- Cartão de evento (2 colunas): ícone e nome em cima, texto em 11 (12 px depois da escala do celular) e o botão
-- na largura toda. Vale para o servidor inteiro (por isso a etiqueta).
local ADMIN_W, ADMIN_H = 264, 218
local function admin(pane: Instance, scroll: ScrollingFrame)
	for k, event in MonetizationConfig.Admin do
		local card = Menu.block(
			pane,
			"shopPanel",
			6 + ((k - 1) % 2) * (ADMIN_W + 8),
			6 + ((k - 1) // 2) * (ADMIN_H + 8),
			ADMIN_W,
			ADMIN_H,
			16,
			true
		)
		local icon = Menu.icon(card, event.Icon, 48, 44, 62)
		local name = Menu.label(card, 90, 28, event.Name, 13, "l")
		name.TextXAlignment = Enum.TextXAlignment.Left
		Menu.fitText(name, ADMIN_W - 90 - 8)
		local tag = Menu.block(card, "shopData", 90, 43, 146, 32, 8)
		local tagText = Menu.label(tag, 73, Menu.mid(32), "WHOLE SERVER", 12, nil)
		Menu.fitText(tagText, tag.Size.X.Offset)
		tagText.Size = UDim2.fromOffset(tagText.Size.X.Offset, 21)
		tagText.TextScaled = true
		ShopMotion.bind(scroll, card, { Icons = { icon } })
		Menu.paragraph(card, 12, 78, ADMIN_W - 24, 84, event.Text, 11)
		priceButton(card, 12, 166, ADMIN_W - 24, 40, event.Price, false, productOnSale(event.Key), function()
			buyProduct(event.Key)
		end)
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
		if owned[pass.Key] ~= true then
			n += 1
		end
	end
	return n
end

-- Capsula de secao: nome no centro entre duas linhas finas (V4). Devolve a altura usada.
local HEADER_H = 40
local function sectionHeader(parent: Instance, text: string): number
	for _, side in { 0, 1 } do
		local line = Menu.frame(parent, if side == 0 then 6 else PW / 2 + 110, 19, PW / 2 - 104, 2)
		line.BackgroundColor3 = Color3.fromRGB(80, 110, 160)
		line.BackgroundTransparency = 0.3
	end
	local capsule = Menu.block(parent, "dark", PW / 2 - 100, 4, 212, 30, 15, false)
	Menu.label(capsule, 106, 13, text, 14)
	return HEADER_H
end

function ShopMenu.build(manageSkin: (string) -> ()): (Menu.Window, (string) -> ())
	local order = { "STARTER", "PASSES", "BUNDLES", "FOREVER XP", "ADMIN" }
	local window = Menu.window("SHOP", icons.Basket, {
		{ Name = "STARTER", Icon = icons.StarterPack, Height = 0 },
		{ Name = "PASSES", Icon = icons.Passes, Height = 0 },
		{ Name = "BUNDLES", Icon = icons.BundleTab, Height = 0 },
		{ Name = "FOREVER XP", Icon = icons.Xp, Height = 0 },
		{ Name = "ADMIN", Icon = icons.Admin, Height = 0 },
	}, 760, 500, nil, true)
	local scroll = window.Panes[1]
	local tops: { number } = {} -- y de cada secao no painel unico (0 se a secao nao existe)
	local function refresh()
		local keep = scroll.CanvasPosition -- atualizar estoque/posse nao joga o jogador de volta ao topo
		cancelConfirm()
		Menu.clear(scroll)
		local perks, ownedPasses = decoded("Perks"), decoded("Passes")
		local y = 0
		local function section(index: number, title: string, draw: (Frame) -> number)
			tops[index] = y
			local holder = Menu.frame(scroll, 0, y, PW + 12, 10)
			local used = sectionHeader(holder, title)
			local body = Menu.frame(holder, 0, used, PW + 12, 10)
			local height = draw(body)
			holder.Size = UDim2.fromOffset(PW + 12, used + height)
			y += used + height + 6
		end
		if perks.Starter ~= true then
			section(1, "Starter Pack", function(body)
				return starter(body, scroll, perks) + 12
			end)
		else
			tops[1] = 0
		end
		section(2, "Gamepasses", function(body)
			passes(body, scroll, ownedPasses)
			return 6 + math.ceil(#MonetizationConfig.Passes / 2) * 158
		end)
		section(3, "Bundles", function(body)
			return bundles(body, scroll, perks, manageSkin)
		end)
		section(4, "Forever XP", function(body)
			forever(body, scroll, perks)
			return 28 + math.ceil(#MonetizationConfig.Forever / 3) * 158
		end)
		section(5, "Admin Events", function(body)
			admin(body, scroll)
			return 6 + math.ceil(#MonetizationConfig.Admin / 2) * (ADMIN_H + 8)
		end)
		scroll.CanvasSize = UDim2.fromOffset(0, y)
		scroll.CanvasPosition = keep
	end
	-- CanvasPosition vem em pixels da tela; os tops, em pixels do painel (UIScale da janela): converte.
	local function factor(): number
		return scroll.AbsoluteCanvasSize.Y / math.max(scroll.CanvasSize.Y.Offset, 1)
	end
	window.Root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Root.Visible then
			cancelConfirm()
		end
	end)
	window.OnTab = function(index: number)
		cancelConfirm()
		local k = factor()
		local reach = math.max(scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y, 0)
		local goal = Vector2.new(0, math.min((tops[index] or 0) * k, reach))
		if GuiService.ReducedMotionEnabled then
			scroll.CanvasPosition = goal
		else
			TweenService:Create(
				scroll,
				TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CanvasPosition = goal }
			):Play()
		end
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function() -- aba ativa acompanha a rolagem
		local current = 1
		local at = scroll.CanvasPosition.Y / factor()
		for index = 1, #order do
			if (tops[index] or 0) <= at + 24 then
				current = index
			end
		end
		if scroll.CanvasPosition.Y >= scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y - 2 then
			current = #order -- fim da lista: a ultima secao nunca alcanca o topo
		end
		window.Mark(current)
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
	for _, attribute in { "Perks", "Passes" } do
		localPlayer:GetAttributeChangedSignal(attribute):Connect(function()
			if window.IsOpen() then
				refresh()
			end
		end)
	end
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
			local offset = 0
			local found = false
			for _, bundle in MonetizationConfig.Bundles do
				if bundle.Key == bundleKey then
					found = true
					break
				end
				offset += bundleHeight(bundle.Object ~= nil) + BUNDLE_GAP
			end
			local top = (tops[3] or 0) + HEADER_H + (if found then offset else 0)
			task.defer(function()
				if window.IsOpen() then
					local reach = math.max(scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y, 0)
					scroll.CanvasPosition = Vector2.new(0, math.min(top * factor(), reach))
				end
			end)
		end
end

return ShopMenu
