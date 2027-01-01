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
local AdminDrop = require(Shared.Logic.AdminDrop)
local BundleInventory = require(Shared.Logic.BundleInventory)
local Ledger = require(Shared.Logic.LimitedPassLedger)
local Prices = require(Shared.Logic.Prices)
local UiMotion = require(Shared.Logic.UiMotion)
local Wind = require(Shared.Logic.Wind)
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
local EventPreview = require(script.Parent.EventPreview)
local Menu = require(script.Parent.Menu)
local NativeText = require(script.Parent.NativeText)
local PurchaseFx = require(script.Parent.PurchaseFx)
local ShopMotion = require(script.Parent.ShopMotion)
local Feedback = require(script.Parent.Parent.Feedback)
local ShopFx = require(script.Parent.ShopFx)
local SkinZoom = require(script.Parent.SkinZoom)
local StarterCard = require(script.Parent.StarterCard)
local OfferStage = require(script.Parent.OfferStage)
local ProgressBar = require(script.Parent.ProgressBar)
local WindConfig = require(Shared.Config.WindConfig)
local UiPalette = require(Shared.Config.UiPalette)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local PassModal = require(script.Parent.PassModal)

local localPlayer = Players.LocalPlayer
local icons = MonetizationConfig.Icons
local PW = 600 -- largura útil do painel
-- uma oferta por página; PAGE_H = altura do painel (Menu.window)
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
local CLICK_SLOP = 12 -- px: mexeu mais que isso, era arrastar a rolagem, não clique
local HINT_OUT = 0.14 -- contorno apagando
-- mão apontando no canto do cartão armado (arte do usuário, assets/ui/guia/MaoAmarela.svg)
local HAND = { Image = "rbxassetid://95816286707116", Size = 46, Tilt = -28, Tap = 9, Time = 0.35 }
local pending: { Button: GuiButton, Label: TextLabel, Text: string, Ring: Frame, Hand: GuiObject }? = nil
local function cancelConfirm(animated: boolean?)
	local current = pending
	pending = nil
	if not current then
		return
	end
	current.Label.Text = current.Text
	current.Hand:Destroy()
	local ring = current.Ring
	local line = ring:FindFirstChildOfClass("UIStroke")
	if not animated or GuiService.ReducedMotionEnabled or not line then
		ring:Destroy()
		return
	end
	local out = TweenService:Create(line, TweenInfo.new(HINT_OUT), { Transparency = 1 })
	out.Completed:Once(function()
		ring:Destroy()
	end)
	out:Play()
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
			finished((product.Key:gsub("^Gift_", "")), purchased) -- o cartão do GIFTS usa a chave simples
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

-- modo presente: a mesma loja, mas cada botão dá de presente (produto "Gift_<chave>") e o que EU já tenho não trava nada
local giftActive = false
local function sellKey(key: string): string
	return if giftActive then "Gift_" .. key else key
end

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
	if giftActive then
		-- presente: nome e ícone da oferta para o PassModal escolher o jogador; o servidor confere o resto e responde em texto
		if stock[key] == 0 then
			refuse(key, "SOLD OUT")
			return
		end
		local gift = nil
		for _, product in ProductConfig do
			if product.Key == "Gift_" .. key and product.ProductId ~= 0 then
				gift = product
			end
		end
		if gift == nil then
			refuse(key, "COMING SOON")
			return
		end
		local bundle = passBundle(key)
		PassModal.pick({
			Key = key,
			Name = if bundle then bundle.Name else (string.gsub(gift.Name, "^Gift: ", "")),
			Icon = icons.Gift,
		})
		return
	end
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
	blockedText: string?,
	verb: string?
)
	local buyable = not owned and onSale
	local theme = if buyable then "shopBuy" elseif owned then "shopOwned" else "shopBlocked"
	local button = Menu.button(parent, theme, x, y, w, h, 11, nil, true)
	ShopFx.button(button)
	local attribute = Prices.attr(sellKey(key))
	price = Prices.label(ReplicatedStorage:GetAttribute(attribute), price)
	local label: TextLabel
	if not owned then
		-- compra: direto no botão, ou o 2º clique no cartão
		local function buy()
			for i = 0, 2 do -- pim pim pim: três toques subindo de tom
				task.delay(i * 0.11, function()
					Feedback.play("LevelUpRow", { NoNumber = true, Pitch = 1 + i * 0.2 })
				end)
			end
			cancelConfirm(true)
			if onSale then
				purchase(key, "prompt")
			end
			onClick()
		end
		-- clique no cartão, FORA do botão: arma o "CLICK AGAIN TO BUY!"
		local function activate()
			if pending and pending.Button == button then
				buy()
				return
			end
			cancelConfirm(true) -- a etiqueta de outra oferta some animada enquanto a nova aparece
			if blockedText == "SOLD OUT" or blockedText == WindConfig.CrateBlocked then
				onClick() -- esgotado / sem estoque confirmado: aviso direto, sem etiqueta
				return
			end
			-- contorno dourado no cartão inteiro da oferta armada; some junto com a etiqueta
			local ring = Instance.new("Frame")
			ring.Name = "ArmedRing"
			ring.BackgroundTransparency = 1
			ring.Size = UDim2.fromScale(1, 1)
			ring.ZIndex = 59
			local ringCorner = Instance.new("UICorner")
			local cardCorner = parent:FindFirstChildOfClass("UICorner")
			ringCorner.CornerRadius = if cardCorner then cardCorner.CornerRadius else UDim.new(0, 16)
			ringCorner.Parent = ring
			local ringLine = Instance.new("UIStroke")
			ringLine.Color = Color3.fromRGB(255, 201, 60)
			ringLine.Thickness = 4
			ringLine.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			ringLine.Parent = ring
			ring.Parent = parent
			local hand = Instance.new("ImageLabel")
			hand.Name = "ArmedHand"
			hand.BackgroundTransparency = 1
			hand.Image = HAND.Image
			hand.AnchorPoint = Vector2.new(0.5, 0.5)
			hand.Position = UDim2.new(1, -HAND.Size / 2 + 14, 0, HAND.Size / 2 - 14) -- passa um pouco do canto
			hand.Size = UDim2.fromOffset(HAND.Size, HAND.Size)
			hand.Rotation = HAND.Tilt
			hand.ZIndex = 60
			hand.Parent = parent
			if not GuiService.ReducedMotionEnabled then -- toquinho: vai e volta na direção do dedo
				TweenService:Create(
					hand,
					TweenInfo.new(HAND.Time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Position = hand.Position + UDim2.fromOffset(-HAND.Tap / 2, -HAND.Tap), Rotation = HAND.Tilt - 6 }
				):Play()
			end
			Feedback.play("LevelUpRow", { NoNumber = true, Pitch = 1 })
			-- o aviso troca o texto do próprio botão (mantém o preço): nada cobre o ícone nem a quantidade
			local current = { Button = button, Label = label, Text = label.Text, Ring = ring, Hand = hand }
			label.Text = `CLICK AGAIN  {Style.Robux} {price}`
			pending = current
			task.delay(CONFIRM_SECONDS, function()
				if pending == current then
					cancelConfirm(true)
				end
			end)
		end
		button.Activated:Connect(function()
			if blockedText == "SOLD OUT" or blockedText == WindConfig.CrateBlocked then
				onClick()
			else
				buy()
			end
		end)
		-- o resto do cartão pede confirmação; o toque no próprio botão não conta aqui, e arrastar a rolagem (toque ou
		-- mouse) passa de CLICK_SLOP px e também não
		if parent:IsA("GuiObject") then
			local startAt: Vector3? = nil
			local startKind: Enum.UserInputType? = nil
			parent.InputBegan:Connect(function(input: InputObject)
				local kind = input.UserInputType
				if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
					startAt, startKind = input.Position, kind
				end
			end)
			parent.InputEnded:Connect(function(input: InputObject)
				local from = startAt
				if from and input.UserInputType == startKind and (input.Position - from).Magnitude < CLICK_SLOP then
					startAt = nil
					local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
					for _, object in gui and gui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) or {} do
						if object == button or object:IsDescendantOf(button) then
							return
						end
					end
					activate()
				end
			end)
		end
	end
	local text = if owned
		then "OWNED"
		elseif buyable then `{verb or "BUY"}  {Style.Robux} {price}`
		else blockedText or "COMING SOON"
	local face = button:FindFirstChild("Face") or button
	label = Menu.label(face, w / 2, Menu.mid(h), text, PRICE_SIZE)
	Menu.fitText(label, w)
	label.Size = UDim2.fromOffset(label.Size.X.Offset, math.min(label.Size.Y.Offset, h - 12))
	label.TextScaled = true
	if owned then
		Style.ownedCaption(label)
	else
		Style.shopCaption(label, buyable)
	end
	if buyable then -- o preço da região chega depois de o cartão existir
		local shown = label
		local watch = ReplicatedStorage:GetAttributeChangedSignal(attribute):Connect(function()
			price = Prices.label(ReplicatedStorage:GetAttribute(attribute), price)
			if not (pending and pending.Button == button) then
				shown.Text = `{verb or "BUY"}  {Style.Robux} {price}`
			end
		end)
		button.Destroying:Once(function()
			watch:Disconnect()
		end)
	end
	return button, label
end

local function productOnSale(key: string): boolean
	if giftActive then -- presente: vale o produto Gift_<chave>; bundle limitado também precisa de estoque
		if passBundle(key) and (stock[key] or 0) <= 0 then
			return false
		end
		key = "Gift_" .. key
		for _, product in ProductConfig do
			if product.Key == key then
				return product.ProductId ~= 0
			end
		end
		return false
	end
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
	if giftActive then
		key = "Gift_" .. key
		for _, product in ProductConfig do
			if product.Key == key then
				return product.PriceLabel
			end
		end
		return "?"
	end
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

-- Página de um bundle. Esquerda: a skin grande (setas trocam a forma, roda/pinça dão zoom). Direita: bônus em quadros,
-- estoque, WHERE TO EQUIP e preço.
local SIDE_X, SIDE_W = 230, 358
local BUY_X, BUY_Y, BUY_W = 408, 182, 180
local formShown: { [string]: number } = {} -- forma à vista em cada bundle: refazer a página (estoque) não volta para a 1ª

-- Quadro de bônus: ícone à esquerda, valor em cima e nome embaixo. Devolve o ícone.
local function perkTile(
	card: Instance,
	x: number,
	y: number,
	w: number,
	color: string,
	image: string,
	value: string,
	detail: string
): (ImageLabel, Frame)
	local tile = Menu.frame(card, x, y, w, 44)
	tile.Name = "PerkTile"
	tile.BackgroundTransparency = 0.55
	tile.BackgroundColor3 = Color3.fromHex(color)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = tile
	local icon = Menu.icon(tile, image, 20, 22, 34)
	local function line(y0: number, text: string, size: number, height: number, ink: Color3?)
		local label = Menu.label(tile, 41, y0, text, size, "l", ink)
		label.TextXAlignment = Enum.TextXAlignment.Left
		Menu.fitText(label, w - 41 + 10)
		label.Size = UDim2.fromOffset(w - 47, height)
	end
	if detail:find("\n") then -- objeto: nome menor em cima e duas linhas
		line(11, value, 8.5, 14, YELLOW)
		line(29, detail, 9, 25)
	else
		line(14, value, 13, 20, YELLOW)
		line(30, detail, 9, 15)
	end
	return icon, tile
end

-- A prévia em movimento liga e para junto com as camadas do cartão.
local function together(fx: ShopFx.Card, preview: { Start: () -> (), Stop: () -> () })
	return {
		Start = function()
			fx.Start()
			preview.Start()
		end,
		Stop = function()
			fx.Stop()
			preview.Stop()
		end,
	}
end

local function bundlePage(
	pane: Instance,
	scroll: ScrollingFrame,
	perks: any,
	manageSkin: (string) -> (),
	bundle: MonetizationConfig.Bundle
)
	local isGalaxy = bundle.Skin == "Dragon"
	local accent = Color3.fromHex(if isGalaxy then ShopPalette.GalaxyInk else ShopPalette.CandyInk)
	local tile = if isGalaxy then "shopGalaxyTile" else "shopCandyTile"
	local card = Menu.block(pane, if isGalaxy then "shopGalaxy" else "shopCandy", 6, CARD_Y, PW, CARD_H, 18, false)
	local look = if isGalaxy then OfferPalette.Galaxy else OfferPalette.Candy
	local title = Menu.label(card, SIDE_X, 19, bundle.Name, 19, "l", accent)
	title.TextXAlignment = Enum.TextXAlignment.Left
	Menu.fitText(title, SIDE_W)
	local readyCount = 0
	local legacyBreeze = false
	local bundleArt = if isGalaxy then BundleFormArt.Dragon else BundleFormArt.Candy
	local arts: { string } = {} -- imagem de cada forma pronta, na ordem da evolução
	for _, form in TornadoConfig.Forms do
		local prefab = TornadoSkins.modelName(TornadoSkinConfig, form.Name, bundle.Skin)
		local fallback = TornadoSkins.fallbackModelName(TornadoSkinConfig, form.Name, bundle.Skin)
		local ready = prefab ~= nil and VisualModels.hasSkin(prefab)
		if ready then
			readyCount += 1
		elseif isGalaxy and fallback and VisualModels.hasSkin(fallback) then
			legacyBreeze = true
		end
		local asset = bundleArt[form.Name]
		if asset and (ready or not isGalaxy) then
			table.insert(arts, asset)
		end
	end
	if #arts == 0 then
		arts = { if isGalaxy then UiConfig.ShopArt.GalaxyDragon else UiConfig.ShopArt.CandySwirl }
	end
	local portrait: ImageLabel
	local resetZoom: () -> ()
	local zoomScale: UIScale
	local hasDragon = bundle.Object ~= nil and EventPreview.has(bundle.Object)
	local pages = #arts + (if hasDragon then 1 else 0) -- a última mostra o objeto que vem junto atacando
	local preview: EventPreview.Preview? = nil
	local visible, onObject = false, false -- cartão na tela; página do objeto escolhida
	local function playObject()
		if preview then
			preview.Frame.Visible = onObject
			if onObject and visible then
				preview.Start()
			else
				preview.Stop()
			end
		end
	end
	local stage = OfferStage.skin(card, tile, look, pages, function(index)
		formShown[bundle.Key] = index
		onObject = index > #arts
		portrait.Visible = true
		if onObject then -- a arte do objeto fica até o 3D começar
			local object = Wind.find(WindConfig :: any, bundle.Object :: string)
			portrait.Image = if object then object.Icon else ""
			zoomScale.Scale = 1
			resetZoom()
			playObject()
			return
		end
		playObject()
		portrait.Image = arts[index]
		zoomScale.Scale = 1
		resetZoom()
	end)
	-- a escala do zoom fica num quadro em volta: a arte continua com a animação dela (ShopFx)
	local zoomFrame = Menu.frame(stage.Stage, 0, 0, OfferStage.SkinW, OfferStage.SkinH)
	zoomFrame.Name = "Zoom"
	zoomFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	zoomFrame.Position = UDim2.fromOffset(OfferStage.SkinW / 2, OfferStage.SkinH / 2)
	zoomFrame.ZIndex = 4
	zoomScale = Instance.new("UIScale")
	zoomScale.Parent = zoomFrame
	portrait = Menu.icon(zoomFrame, "", OfferStage.SkinW / 2, 85, 174)
	portrait.ZIndex = 4
	resetZoom = SkinZoom.bind(stage.Stage, function(zoom)
		zoomScale.Scale = zoom
	end, scroll)
	if hasDragon then
		preview = EventPreview.new(stage.Stage, 0, 0, OfferStage.SkinW, 172, { bundle.Object :: string }, portrait);
		(preview :: EventPreview.Preview).Frame.ZIndex = 5
	end
	stage.Select(formShown[bundle.Key] or 1)

	-- SEE IT só no bundle que tem objeto para ver: é o que traz de volta para as formas da skin
	local skinValue, skinDetail = tostring(readyCount), "SKIN FORMS"
	if hasDragon then
		skinValue, skinDetail = `{readyCount} SKIN FORMS`, "SEE IT >"
	end
	if readyCount == 0 then
		skinValue, skinDetail = "SKIN", if legacyBreeze then "CLASSIC BREEZE" else "PREVIEW ONLY"
	end
	local list = {
		{ UiConfig.FormIcons["Void Storm"], skinValue, skinDetail },
		{ bundle.Perks[2].Icon, percent(bundle.Xp), "XP FOREVER" },
		{ bundle.Perks[3].Icon, percent(bundle.Damage), "DAMAGE" },
		{ bundle.Perks[4].Icon, percent(bundle.Scrap), "SCRAP FOREVER" },
		{ bundle.Perks[5].Icon, bundle.Label, if isGalaxy then "ANIMATED TAG" else "NAME TAG" },
	}
	for _, object in WindConfig.Objects do
		if object.Id == bundle.Object then
			table.insert(
				list,
				{ object.Icon, "BABY DRAGON", if hasDragon then "+25% XP\nSEE IT >" else "+25% XP\nBreathes fire" }
			)
		end
	end
	-- 3 em cima; embaixo 3, ou 2 mais largos
	local bonuses: { ImageLabel } = {}
	local bottom = #list - 3
	for k, item in list do
		local row = (k - 1) // 3
		local columns = if row == 0 then 3 else bottom
		local step = (SIDE_W + 5) / columns
		local icon, box = perkTile(
			card,
			SIDE_X + ((k - 1) % 3) * step,
			36 + row * 48,
			step - 5,
			look.Shadow,
			item[1],
			item[2],
			item[3]
		)
		table.insert(bonuses, icon)
		local seeSkin = k == 1 and hasDragon and readyCount > 0
		if k == 6 or seeSkin then -- o objeto que vem junto e as formas da skin: em destaque
			box.BackgroundTransparency = 0.2
			local line = Instance.new("UIStroke")
			line.Color = YELLOW
			line.Thickness = 2
			line.Parent = box
		end
		-- toque: SKIN FORMS volta para a skin (1ª forma); BABY DRAGON, o dragão soprando fogo
		if seeSkin or (k == 6 and hasDragon) then
			local see = Instance.new("TextButton")
			see.Name = if k == 1 then "SeeSkin" else "SeeObject"
			see.Text = ""
			see.BackgroundTransparency = 1
			see.Size = UDim2.fromScale(1, 1)
			see.ZIndex = 8
			see.Parent = box
			see.Activated:Connect(function()
				stage.Select(if k == 1 then 1 else pages)
			end)
		end
	end
	local owned = not giftActive and perks.Bundles ~= nil and perks.Bundles[bundle.Key] == true -- presente: o meu não trava
	local left = if bundle.Limit > 0 then stock[bundle.Key] else nil
	local fraction, stockCopy = BundleInventory.bar(bundle.Limit, left, stockChecked)
	if stockCopy then
		local stockTitle =
			Menu.label(card, SIDE_X + SIDE_W / 2, 143, "LIMITED STOCK", 15, nil, Color3.fromHex(ShopPalette.StockInk))
		Menu.fitText(stockTitle, SIDE_W)
		local outline = stockTitle:FindFirstChildOfClass("UIStroke")
		if outline then -- vermelho direto no rosa/roxo some: o contorno branco separa
			outline.Color = Color3.new(1, 1, 1)
			outline.Thickness = 2.5
		end
		local meter = ProgressBar.new(card, SIDE_X, 155, SIDE_W, 25, Color3.fromHex(ShopPalette.StockInk))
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
	local whereW = BUY_X - SIDE_X - 6
	local where = Menu.button(
		card,
		if isGalaxy then "shopGalaxyAction" else "shopCandyAction",
		SIDE_X,
		BUY_Y,
		whereW,
		44,
		11,
		function() -- abre a skin no INDEX
			manageSkin(bundle.Skin)
		end
	)
	where.Name = "WhereToEquip"
	Menu.fitText(Menu.label(where, whereW / 2, Menu.mid(44), "WHERE TO EQUIP >", 13), whereW)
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
			if bundle.Limit > 0 and left == nil then stockCopy else nil,
			if giftActive then "GIFT" else nil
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
		Ambient = stage.Burst,
		Icons = bonuses,
		Price = if sale then price else nil,
		Live = together(fx, {
			Start = function()
				visible = true
				playObject()
			end,
			Stop = function()
				visible = false
				playObject()
			end,
		}),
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
	label: TextLabel,
	preview: EventPreview.Preview?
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
	ShopMotion.bind(scroll, card, { Icons = {}, Live = if preview then together(fx, preview) else fx })
end

local function starter(pane: Instance, scroll: ScrollingFrame, perks: any)
	local pack = MonetizationConfig.Starter
	local owned = perks.Starter == true and not giftActive
	local sale = productOnSale(pack.Key)
	local fx = StarterCard.strip(pane, scroll, CARD_Y, owned, sale, function(_card, x, y, w, h)
		local button, label = priceButton(
			_card,
			x,
			y,
			w,
			h,
			if giftActive then priceOf(pack.Key) else pack.Price,
			owned,
			sale,
			function()
				buyProduct(pack.Key)
			end,
			pack.Key,
			nil,
			if giftActive then "GIFT" else nil
		)
		if sale and not owned and not giftActive then -- presente tem produto e preço próprios (priceButton)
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
	local have = if giftActive then 0 else tonumber(perks.Forever) or 0 -- presente: qualquer degrau, o meu não trava
	for step, def in MonetizationConfig.Forever do
		local nextOne = giftActive or step == have + 1
		local theme = if nextOne then "offerGold" elseif step <= have then "shopPanel" else "shopBlocked"
		local card =
			Menu.block(pane, theme, 6 + ((step - 1) % 3) * 202, 20 + ((step - 1) // 3) * 115, 196, 111, 16, false)
		local icon = Menu.icon(card, icons.Xp, 32, 29, 38)
		Menu.label(card, 90, 28, `{def.Mult}x`, 24, nil, if step <= have or nextOne then XP_GOLD else LIGHT)
		Menu.label(card, 154, 28, "XP\nFOREVER", 9.5)
		if step <= have or nextOne then
			local sale = nextOne and productOnSale(def.Key)
			local button, label = priceButton(
				card,
				12,
				49,
				172,
				44,
				if giftActive then priceOf(def.Key) else def.Price,
				step <= have,
				sale,
				function()
					buyProduct(def.Key)
				end,
				def.Key,
				nil,
				if giftActive then "GIFT" else nil
			)
			enliven(scroll, card, icon, def.Key, "Forever", step, sale, button, label)
		else
			-- Degraus indisponíveis: somente o cadeado central, sem texto de compra.
			local locked = Menu.block(card, "shopBlocked", 12, 49, 172, 44, 11)
			Menu.icon(locked, icons.Lock, 86, Menu.mid(44), 29)
		end
	end
end

-- 2x XP por 15 min (Developer Product XpBoost): faixa da largura toda, embaixo dos XP FOREVER.
local BOOST_H = 76
local function xpBoost(pane: Instance, scroll: ScrollingFrame)
	local def = MonetizationConfig.XpBoost
	local sale = productOnSale(def.Key)
	local card = Menu.block(pane, "offerGold", 6, CARD_Y, PW, BOOST_H, 16, false)
	local icon = Menu.icon(card, icons.Xp, 48, BOOST_H / 2 - 2, 52)
	Menu.label(card, 150, BOOST_H / 2 - 2, `{def.Mult}x XP`, 26, nil, XP_GOLD)
	Menu.label(card, 290, BOOST_H / 2 - 2, `{def.Seconds // 60} MINUTES`, 18)
	local button, label = priceButton(card, PW - 212, 12, 200, 48, priceOf(def.Key), false, sale, function()
		buyProduct(def.Key)
	end, def.Key)
	enliven(scroll, card, icon, def.Key, "Forever", 7, sale, button, label)
end

-- Cartão de passe: título no alto, disco claro com o ícone à esquerda, benefício à direita e o botão embaixo, na
-- largura toda. Os seis cabem numa página (3 x 2). Cor de fundo por passe (Config). Texto longo (VIP) mostra um
-- resumo e o botão "i" abre tudo.
local PASS_W, PASS_H = 196, 120
local VIP_TOP, VIP_H, VIP_GAP, VIP_BUY_W = 48, 62, 8, 240 -- grade do VIP PERKS (3 x 2) e o botão de compra embaixo
-- gift: modo presente (todos os passes, inclusive os ShopHidden; o botão escolhe o jogador). 6 cartões por página a partir de first.
-- Folha do botão "i": cobre a página com `title` e o que `fill` montar. Devolve a função que abre.
local function infoSheet(pane: Instance, title: string, fill: (Frame) -> ()): () -> ()
	local sheet = Menu.block(pane, "shopShell", 6, CARD_Y, PW, CARD_H, 16, false)
	sheet.ZIndex = 6
	sheet.Visible = false
	local body: Frame? = nil -- montado ao abrir e destruído ao fechar: os cartões só animam com a janela à vista
	local function hide()
		cancelConfirm()
		sheet.Visible = false
		if body then
			body:Destroy()
			body = nil
		end
	end
	return function()
		if body then
			return
		end
		sheet.Visible = true
		local b = Menu.frame(sheet, 0, 0, PW, CARD_H)
		body = b
		Menu.label(b, PW / 2, 24, title, 22)
		local close = Menu.button(b, "shopNav", PW - 50, 8, 38, 38, 12, hide)
		close.Name = "Close" -- a etiqueta CLICK AGAIN TO BUY! deixa este canto livre
		Menu.label(close, 19, Menu.mid(38), "X", 17)
		fill(b)
	end
end

-- Alvo de toque de pelo menos 44 px em volta de um botão pequeno.
local function hitArea(button: GuiObject, w: number, h: number, onClick: () -> ())
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AnchorPoint = Vector2.new(0.5, 0.5)
	hit.Position = UDim2.fromScale(0.5, 0.5)
	hit.Size = UDim2.fromOffset(math.max(44, w), math.max(44, h))
	hit.ZIndex = button.ZIndex + 4
	hit.Activated:Connect(onClick)
	hit.Parent = button
end

-- Botão "i": o Info.svg do usuário (assets/ui/icons_novos) em Frames, nas medidas do SVG; não depende de imagem no grupo.
local INFO = 26
local function infoButton(card: Instance, w: number, onClick: () -> ())
	local palette = ShopPalette.Info
	local ink, white = Color3.fromHex(palette.Outline), Color3.new(1, 1, 1)
	local root = Menu.frame(card, w - 39, 10, INFO, INFO)
	root.Name = "Info"
	local function shape(x: number, y: number, width: number, height: number, radius: number, color: Color3): Frame
		local part = Instance.new("Frame")
		part.BorderSizePixel = 0
		part.BackgroundColor3 = color
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.Position = UDim2.fromScale((x - 52) / 920, (y - 52) / 920)
		part.Size = UDim2.fromScale(width / 920, height / 920)
		part.ZIndex = root.ZIndex
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(radius, 0)
		corner.Parent = part
		part.Parent = root
		return part
	end
	shape(512, 512, 920, 920, 0.5, ink)
	local face, shade = Color3.fromHex(palette.Face), Color3.fromHex(palette.Shade)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, face),
		ColorSequenceKeypoint.new(0.82, face),
		ColorSequenceKeypoint.new(0.83, shade),
		ColorSequenceKeypoint.new(1, shade),
	})
	gradient.Parent = shape(512, 512, 830, 830, 0.5, white)
	shape(255, 224, 146, 31, 0.5, white).Rotation = -37
	shape(512, 298, 178, 178, 0.5, ink) -- contorno do "i" por baixo do branco
	shape(512, 608, 182, 393, 0.42, ink)
	shape(512, 298, 130, 130, 0.5, white)
	shape(512, 608, 134, 345, 0.42, white)
	hitArea(root, INFO, INFO, onClick)
end

-- Quadro da folha (grade 3 x 2): ícone, valor grande e legenda.
local function infoTile(
	body: Frame,
	scroll: ScrollingFrame,
	theme: string,
	key: string,
	cell: number,
	image: string,
	big: string,
	small: string
)
	local cw = (PW - 28 - 2 * VIP_GAP) // 3
	local x, y = 14 + (cell % 3) * (cw + VIP_GAP), VIP_TOP + (cell // 3) * (VIP_H + VIP_GAP)
	local tile = Menu.block(body, theme, x, y, cw, VIP_H, 14, false)
	local art = Menu.icon(tile, image, 34, VIP_H / 2, 42)
	Menu.fitText(Menu.label(tile, 122, 22, big, 24), cw - 76)
	Menu.fitText(Menu.label(tile, 122, VIP_H - 16, small, 12), cw - 76)
	local fx = ShopFx.card(tile, art, { Key = key, Seed = cell + 1, Icons = {}, OnSale = false })
	ShopMotion.bind(scroll, tile, { Icons = {}, Live = fx })
end

local function passes(pane: Instance, scroll: ScrollingFrame, owned: any, gift: boolean?, first: number?)
	local from = first or 1
	for k = from, math.min(from + 5, #MonetizationConfig.Passes) do
		local pass = MonetizationConfig.Passes[k]
		if pass.ShopHidden and not gift then
			continue -- fica no fim da lista: não abre buraco na grade
		end
		local slot = k - from
		local card = Menu.block(
			pane,
			pass.Theme,
			6 + (slot % 3) * (PASS_W + 6),
			CARD_Y + (slot // 3) * (PASS_H + 6),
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
			if pass.Short then 36 else 26,
			136,
			if pass.Short then 24 else 33, -- 2 linhas de 12 px na janela reduzida
			pass.Short or pass.Text,
			9.5
		)
		text.TextXAlignment = Enum.TextXAlignment.Center
		local key = pass.Key -- no GIFTS o "Gift_" entra em sellKey, priceOf e productOnSale
		local have = not gift and owned[pass.Key] == true
		local sale = if gift then productOnSale(pass.Key) else pass.PassId ~= 0
		local price = if gift
			then Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(sellKey(key))), priceOf(key))
			else pass.Price
		local function buy()
			if gift and sale then
				PassModal.pick(pass.Key) -- presente: escolhe o jogador (o servidor abre a compra)
			elseif gift or pass.PassId == 0 then
				InterfaceController.toast("COMING SOON")
			else
				MarketplaceService:PromptGamePassPurchase(localPlayer, pass.PassId)
			end
		end
		local button, label =
			priceButton(card, 12, 60, 172, 44, price, have, sale, buy, key, nil, if gift then "GIFT" else nil)
		enliven(scroll, card, icon, key, pass.Key, k, sale and not have, button, label)
		if pass.Short then -- "i": VIP PERKS, grade 3 x 2 com os números do config, e a compra no pé da janela
			local show = infoSheet(pane, "VIP PERKS", function(body)
				local vip = MonetizationConfig.Vip
				local perks = {
					{ icons.Xp, percent(MonetizationConfig.VipXp), "XP" },
					{ UiConfig.BuffHud.Icons.XpLow, percent(vip.BuffTime - 1), "BUFF TIME" },
					{ icons.ScrapBig, `{vip.LoginMult}x`, "DAILY SCRAP" },
					{ icons.Arrows, "ORB", "MAGNET" },
					{ icons.Star, `{vip.QuestPay}x`, "QUEST PRIZES" },
					{ icons.Crown, "GOLD", "TAG + CHAT" },
				}
				for i, perk in perks do
					infoTile(body, scroll, pass.Theme, "VIP", i - 1, perk[1], perk[2], perk[3])
				end
				priceButton(
					body,
					(PW - VIP_BUY_W) / 2,
					VIP_TOP + 2 * (VIP_H + VIP_GAP) + 2,
					VIP_BUY_W,
					44,
					price,
					have,
					sale,
					buy,
					key,
					nil,
					if gift then "GIFT" else nil
				)
			end)
			infoButton(card, PASS_W, show)
		end
	end
end

-- Pacotes de moeda (ProductConfig, Grant.Kind Scrap/Gears): uma fileira de cada, ícone que cresce com a quantia.
-- Scrap só a partir do rebirth das caixas; conta restrita (item aleatório pago) nem vê os dele, e os 4 de Gears ficam em
-- 2 por fileira, com o dobro da largura, para a página não ficar meio vazia; Gears a partir do rebirth deles.
local PACK_W, PACK_H, PACK_GAP = 144, 122, 6
local function thousands(n: number): string
	return (string.reverse(string.gsub(string.reverse(tostring(n)), "(%d%d%d)", "%1,")):gsub("^,", ""))
end
local function packs(pane: Instance, scroll: ScrollingFrame)
	local rebirths = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
	local rank = (localPlayer:GetAttribute("ObjectRank") :: number?) or 0
	local restricted = localPlayer:GetAttribute("PaidRandomRestricted") ~= false
	local perRow = if restricted then 2 else 4
	local w = if restricted then PACK_W * 2 + PACK_GAP else PACK_W
	for row, coin in if restricted then { "Gears" } else { "Scrap", "Gears" } do
		local i = 0
		for _, product in ProductConfig do
			if product.Grant.Kind ~= coin then
				continue
			end
			i += 1
			local lock: string? = nil
			if giftActive then -- presente: a trava é de quem recebe (o servidor responde)
				lock = nil
			elseif coin == "Scrap" and rank < WindConfig.UnlockRebirths then
				lock = `LVL {WindConfig.Gift.Level}`
			elseif coin == "Gears" and rebirths < WindConfig.GearsUnlock then
				lock = `REBIRTH {WindConfig.GearsUnlock}`
			end
			local sale = lock == nil and productOnSale(product.Key)
			local card = Menu.block(
				pane,
				if coin == "Scrap" then "offerOrange" else "offerSteel",
				6 + (i - 1) % perRow * (w + PACK_GAP),
				CARD_Y + (row - 1 + (i - 1) // perRow) * (PACK_H + PACK_GAP),
				w,
				PACK_H,
				16,
				false
			)
			local art = if coin == "Gears"
				then (icons.GearPacks[product.Key] or icons.Gear)
				else (icons.ScrapPacks[product.Key] or icons.Scrap)
			-- Gears: a arte tem mais folga em volta, então entra maior (62 a 68 px); Scrap 40, 45, 50, 55 px
			local size = if coin == "Gears" then 62 + (i - 1) * 2 else 40 + (i - 1) * 5
			local icon = Menu.icon(card, art, w / 2 - 34, 36, size)
			local amount = Menu.label(card, w / 2 + 30, 34, thousands(product.Grant.Amount), 20)
			Menu.fitText(amount, 74) -- 66..140: sem encostar no ícone (até 55 px, de 10 a 66)
			local price =
				Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(sellKey(product.Key))), priceOf(product.Key))
			local button, label = priceButton(card, 8, 70, w - 16, 44, price, false, sale, function()
				if lock then
					InterfaceController.toast(lock)
				else
					buyProduct(product.Key)
				end
			end, product.Key, lock, if giftActive then "GIFT" else nil)
			enliven(
				scroll,
				card,
				icon,
				product.Key,
				if coin == "Scrap" then "PackScrap" else "PackGears",
				i + row * 4,
				sale,
				button,
				label
			)
		end
	end
end

-- Cartão de evento (3 por página): ícone e nome em cima, etiqueta, texto e o botão na largura toda.
-- Vale para o servidor inteiro (por isso a etiqueta).
local ADMIN_W, ADMIN_PER_PAGE = 196, 3

-- Prêmios de um golpe do objeto `id` para ESTE jogador (o que ele já tem ou não abriu sai da conta): ícone, chance, nome.
local function eventOdds(id: string): { { string } }
	local drop = MonetizationConfig.EventDrop
	local rebirths = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
	local objects = decoded("Wind").Owned
	local owned = type(objects) == "table" and objects[id] ~= nil
	local object = Wind.find(WindConfig :: any, id) :: any
	local looks: { [string]: { string } } = {
		Object = { object.Icon, string.upper(object.Name) },
		Gears = { icons.Gear, if drop.Gears == 1 then "1 GEAR" else `{drop.Gears} GEARS` },
		Scrap = { icons.ScrapBig, `{drop.Scrap} SCRAP` },
		XpBar = { icons.Xp, `{percent(drop.XpBar)} XP BAR` },
		XpBuff = { UiConfig.BuffHud.Icons.XpLow, `{drop.XpMult}x XP {drop.XpSeconds}s` },
	}
	local out = {}
	if owned then -- já tem: não sai de novo, e a lista diz por quê
		table.insert(out, { looks.Object[1], "OWNED", looks.Object[2] })
	end
	for _, odd in
		AdminDrop.odds(
			drop,
			owned,
			Wind.unlocked(WindConfig :: any, (localPlayer:GetAttribute("ObjectRank") :: number?) or 0),
			Wind.gearsUnlocked(WindConfig :: any, rebirths)
		)
	do
		table.insert(out, { looks[odd.Kind][1], string.format("%g%%", odd.Chance * 100), looks[odd.Kind][2] })
	end
	return out
end

local function admin(pane: Instance, scroll: ScrollingFrame, first: number)
	for k = first, math.min(first + ADMIN_PER_PAGE - 1, #MonetizationConfig.Admin) do
		local event = MonetizationConfig.Admin[k]
		local card =
			Menu.block(pane, "offerViolet", 6 + (k - first) * (ADMIN_W + 6), CARD_Y, ADMIN_W, CARD_H, 16, false)
		local icon = Menu.icon(card, event.Icon, ADMIN_W / 2, 103, 80)
		local prizes: { string }? = (event :: any).Objects -- evento com sorteio: divide a linha com o botão das chances
		local tagW = ADMIN_W - (if prizes then 58 else 24) -- abre espaço para o "i" no canto
		local name = Menu.label(card, 12, 18, event.Name, 14, "l", Color3.fromHex(UiPalette.Muted))
		name.TextXAlignment = Enum.TextXAlignment.Left
		Menu.fitText(name, tagW)
		local tag = Menu.block(card, "shopGalaxyTile", 12, 30, tagW, 28, 8)
		Menu.fitText(Menu.label(tag, tagW / 2, Menu.mid(28), "WHOLE SERVER", 11), tagW)
		-- o evento acontecendo, no lugar do ícone
		local preview = if prizes then EventPreview.new(card, 12, 62, ADMIN_W - 24, 83, prizes, icon) else nil
		Menu.paragraph(card, 12, 147, ADMIN_W - 24, 29, event.Text, 9)
		-- conta restrita (item aleatório pago) vê o aviso no lugar do BUY
		local blocked = prizes ~= nil and localPlayer:GetAttribute("PaidRandomRestricted") ~= false
		local sale = not blocked and productOnSale(event.Key)
		local function buyButton(parent: Instance, x: number, y: number, w: number)
			local button, label = priceButton(parent, x, y, w, 44, event.Price, false, sale, function()
				if blocked then
					InterfaceController.toast(WindConfig.CrateBlocked)
				else
					buyProduct(event.Key)
				end
			end, event.Key, if blocked then WindConfig.CrateBlocked else nil)
			if blocked then -- texto comprido: duas linhas
				label.Size = UDim2.fromOffset(w - 12, 34)
				label.TextWrapped = true
			end
			return button, label
		end
		local button, label = buyButton(card, 12, 178, ADMIN_W - 24)
		if prizes then -- regra do Roblox: todas as chances antes da compra, e o "i" sozinho não vale (precisa da palavra)
			local show = infoSheet(
				pane,
				if event.Key == "AdminShark" then "ODDS PER JUMP" else "ODDS PER HIT",
				function(body)
					for row, id in prizes do
						for i, odd in eventOdds(id) do
							infoTile(
								body,
								scroll,
								"offerViolet",
								event.Key,
								(row - 1) * 3 + i - 1,
								odd[1],
								odd[2],
								odd[3]
							)
						end
					end
					buyButton(body, (PW - VIP_BUY_W) / 2, VIP_TOP + 2 * (VIP_H + VIP_GAP) + 2, VIP_BUY_W)
				end
			)
			infoButton(card, ADMIN_W, show)
			Menu.label(card, ADMIN_W - 26, 44, "INFO", 9) -- a palavra fica: chance paga não pode só o "i"
		end
		enliven(scroll, card, icon, event.Key, event.Key, k, sale, button, label, preview)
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
		{ Name = "STARTER", Icon = icons.StarterPack, Height = 0, Width = 70 },
		{ Name = "PASSES", Icon = icons.Passes, Height = 0, Width = 63 },
		{ Name = "BUNDLES", Icon = icons.BundleTab, Height = 0, Width = 74 },
		{ Name = "XP", Icon = icons.Xp, Height = 0, Width = 38 },
		{ Name = "PACKS", Icon = icons.ScrapBig, Height = 0, Width = 57 },
		{ Name = "ADMIN", Icon = icons.Admin, Height = 0, Width = 59 },
		{ Name = "GIFTS", Icon = icons.Gift, Height = 0, Width = 84, Theme = "green" },
	}, 670, PAGE_H + Menu.ShopTop + 11, "shopHeader", true)
	local scroll = window.Panes[1]
	-- Páginas de PAGE_H (a altura do painel): uma oferta inteira por vez, sem sobra da vizinha. No modo presente a dos
	-- últimos passes só tem a altura das fileiras dela, senão o vão parecia o fim da loja e escondia os bundles.
	local keys: { string } = {} -- chave de cada página, na ordem
	local owner: { number } = {} -- aba de cada página
	local tops: { [number]: number } = {} -- começo de cada aba; nil se a seção não existe
	local starts: { number } = {} -- começo de cada página, em alturas de painel
	local total = 0 -- altura de todas as páginas, em alturas de painel
	local rest = 0 -- onde a rolagem parou, em alturas de painel
	local moving: Tween? = nil
	local giftMode = false -- modo presente: a mesma loja (sem ADMIN), e o botão dá de presente
	local function home(): number -- quem já tem o STARTER abre a loja na página seguinte
		return if not giftMode and decoded("Perks").Starter == true then 1 else 0
	end
	local function go(at: number, animated: boolean)
		rest = math.clamp(at, 0, math.max(total - 1, 0))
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
		return math.max(UiMotion.page(position(), starts) - 1, 0)
	end
	-- a barra do Roblox é fina e some no fundo: desenha a nossa, num trilho com contorno e espaço dos dois lados
	local R = ShopFxConfig.Rail
	scroll.ScrollBarThickness = 0
	scroll.ScrollBarImageTransparency = 1 -- com espessura 0 ainda sobrava um risco de 1 px
	local rail = Instance.new("TextButton")
	rail.Name = "Rail"
	rail.Text = ""
	rail.AutoButtonColor = false
	rail.BackgroundTransparency = 1
	rail.Position = UDim2.fromOffset(R.X + R.W / 2 - R.Hit / 2, Menu.ShopTop + CARD_Y + R.Stroke)
	local railH = CARD_H - 2 * R.Stroke -- o contorno fica alinhado com o dos cartões
	rail.Size = UDim2.fromOffset(R.Hit, railH)
	rail.ZIndex = 5
	rail.Parent = window.Root
	local function bar(parent: Instance, x: number, y: number, w: number, h: number, color: Color3): Frame
		local frame = Menu.frame(parent, x, y, w, h)
		frame.BackgroundTransparency = 0
		frame.BackgroundColor3 = color
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = frame
		return frame
	end
	local track = bar(rail, (R.Hit - R.W) / 2, 0, R.W, railH, Color3.fromHex(R.Color))
	track.Name = "Track"
	local edge = Instance.new("UIStroke")
	edge.Thickness = R.Stroke
	edge.Parent = track
	local room = railH - 2 * R.Pad
	local thumb = bar(track, R.Pad, R.Pad, R.W - 2 * R.Pad, room, YELLOW)
	thumb.Name = "Thumb"
	local function syncRail()
		local h = room * math.clamp(1 / math.max(total, 1), R.Min, 1)
		local at = math.clamp(position() / math.max(total - 1, 1), 0, 1)
		thumb.Size = UDim2.fromOffset(R.W - 2 * R.Pad, h)
		thumb.Position = UDim2.fromOffset(R.Pad, R.Pad + (room - h) * at)
		rail.Visible = #keys > 1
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
		local near = UiMotion.page(rest, starts)
		local offset = rest - (starts[near] or 0)
		local shown = keys[near] -- atualizar estoque/posse não tira o jogador da oferta que ele via
		cancelConfirm()
		Menu.clear(scroll)
		table.clear(keys)
		table.clear(owner)
		table.clear(tops)
		table.clear(starts)
		total = 0
		local perks, ownedPasses = decoded("Perks"), decoded("Passes")
		local function page(tab: number, key: string, height: number?): Frame
			local start, h = total, height or PAGE_H
			pageNow = #keys
			tops[tab] = tops[tab] or start
			table.insert(keys, key)
			table.insert(owner, tab)
			table.insert(starts, start)
			total += h / PAGE_H
			return Menu.frame(scroll, 0, start * PAGE_H, PW + 12, h)
		end
		-- modo presente: as mesmas abas da loja (sem ADMIN)
		for _, tab in { 1, 2, 3, 4, 5 } do
			window.ShowTab(tab, true)
		end
		window.ShowTab(6, not giftMode)
		starter(page(1, "Starter"), scroll, perks) -- quem já tem (comprou ou ganhou) vê OWNED
		if giftMode then
			-- passes: cartão e animações da aba PASSES, com o botão GIFT (inclui os ShopHidden)
			for first = 1, #MonetizationConfig.Passes, 6 do
				local rows = math.ceil(math.min(#MonetizationConfig.Passes - first + 1, 6) / 3)
				local height = if rows == 2 then PAGE_H else CARD_Y + rows * (PASS_H + 6)
				passes(page(2, `Gift{first}`, height), scroll, ownedPasses, true, first)
			end
		else
			passes(page(2, "Passes"), scroll, ownedPasses)
			local extra = 0 -- além dos 6 da primeira página (os ShopHidden ficam no fim da lista)
			for k = 7, #MonetizationConfig.Passes do
				extra += if MonetizationConfig.Passes[k].ShopHidden then 0 else 1
			end
			if extra > 0 then
				local height = CARD_Y + math.ceil(extra / 3) * (PASS_H + 6)
				passes(page(2, "Passes7", height), scroll, ownedPasses, false, 7)
			end
		end
		for _, bundle in MonetizationConfig.Bundles do
			bundlePage(page(3, bundle.Key), scroll, perks, manageSkin, bundle)
		end
		forever(page(4, "Forever"), scroll, perks)
		if not giftMode then -- o 2x XP de 15 min não tem produto de presente
			xpBoost(page(4, "XpBoost", CARD_Y + BOOST_H + 6), scroll)
		end
		packs(page(5, "Packs"), scroll)
		if not giftMode then
			for first = 1, #MonetizationConfig.Admin, ADMIN_PER_PAGE do
				admin(page(6, `Admin{first}`), scroll, first)
			end
		end
		scroll.CanvasSize = UDim2.fromOffset(0, total * PAGE_H)
		syncRail()
		go((starts[table.find(keys, shown or "") or near] or 0) + offset, false)
		window.Mark(owner[UiMotion.page(rest, starts)])
		if os.clock() - openedAt < ShopFxConfig.Panel.Open then -- o estoque pode refazer as páginas na abertura
			for _, card in live do
				card.Fx.Opened() -- só estoura quem estiver na tela
			end
		end
	end
	-- modo presente: troca título, ícone e o texto da aba GIFT (vira BACK); depois refaz as páginas
	local headerTitle = window.Header:FindFirstChild("Text") :: TextLabel?
	local headerIcon = window.Header:FindFirstChild("Icon") :: ImageLabel?
	local giftTab = window.Tabs[7]:FindFirstChild("Text") :: TextLabel?
	local function setGiftMode(on: boolean)
		if giftMode == on then
			return
		end
		giftMode = on
		giftActive = on
		cancelConfirm()
		rest = home()
		if headerTitle then
			headerTitle.Text = if on then "GIFT" else "SHOP"
		end
		if headerIcon then
			headerIcon.Image = if on then icons.Gift else icons.Basket
		end
		if giftTab then
			giftTab.Text = if on then "BACK" else "GIFTS"
		end
		refresh()
	end
	window.Root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Root.Visible then
			cancelConfirm()
			setGiftMode(false)
		end
	end)
	window.OnTab = function(index: number)
		cancelConfirm()
		if index == 7 then
			setGiftMode(not giftMode) -- GIFT / BACK: modo presente da loja
			return
		end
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
	-- clicar no trilho ou arrastar a barra; ao soltar, para na oferta mais perto
	local dragging: InputObject? = nil
	local function drag(input: InputObject)
		local half = thumb.AbsoluteSize.Y / 2
		local from, length = track.AbsolutePosition.Y + half, math.max(track.AbsoluteSize.Y - 2 * half, 1)
		local at = math.clamp((input.Position.Y - from) / length, 0, 1)
		scroll.CanvasPosition = Vector2.new(0, at * math.max(total - 1, 0) * scroll.AbsoluteSize.Y)
	end
	rail.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			letGo()
			dragging = input
			drag(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		local held = dragging
		if
			held
			and (
				input == held
				or held.UserInputType == Enum.UserInputType.MouseButton1
					and input.UserInputType == Enum.UserInputType.MouseMovement
			)
		then
			drag(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == dragging then
			dragging = nil
			go(starts[visible() + 1] or 0, true)
		end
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
			local goal = UiMotion.snap(at, starts, ShopFxConfig.Scroll.Near)
			if goal and math.abs(at - goal) > 0.004 then
				go(goal, true)
			else
				rest = math.clamp(at, 0, math.max(total - 1, 0))
			end
		end)
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function() -- aba ativa acompanha a rolagem
		if #keys == 0 then
			return
		end
		window.Mark(owner[visible() + 1])
		syncRail()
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
			if #keys == 0 then
				rest = home()
			end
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
	for _, attribute in { "Rebirths", "ObjectRank", "PaidRandomRestricted" } do -- trava dos pacotes de moeda e dos eventos com sorteio
		localPlayer:GetAttributeChangedSignal(attribute):Connect(function()
			if window.IsOpen() then
				refresh()
			end
		end)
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
						if attribute == "Perks" and passBundle(key) then -- bundle vendido como passe: o servidor não manda RewardGranted
							PurchaseFx.show(key, "", "buy")
						end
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
			go(starts[table.find(keys, bundleKey) or 0] or tops[3] or 0, false)
		end
end

return ShopMenu
