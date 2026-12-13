--!strict
-- Janela SHOP: Bundles (skins), Starter Pack, Forever XP, Game Passes e Admin (esperando referência).
-- Ofertas em Config/MonetizationConfig; quem entrega é o servidor. Id 0 no site = botão "SOON".

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Remotes = require(Shared.Remotes)

local Style = require(script.Parent.Style)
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

local function buyProduct(key: string)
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
	onClick: () -> ()
)
	local theme = if owned then "gray" elseif onSale then "green" else "gray"
	local button = Menu.button(parent, theme, x, y, w, h, 11, if owned then nil else onClick)
	local text = if owned then "OWNED" else `{Style.Robux} {price}` -- sem id no site: o clique avisa COMING SOON
	Menu.label(button, w / 2, h / 2 - 2, text, PRICE_SIZE)
	return button
end

local function productOnSale(key: string): boolean
	for _, product in ProductConfig do
		if product.Key == key then
			return product.ProductId ~= 0
		end
	end
	return false
end

local function priceOf(key: string): string
	for _, product in ProductConfig do
		if product.Key == key then
			return product.PriceLabel
		end
	end
	return "?"
end

local function bundles(pane: ScrollingFrame, perks: any)
	local y = 6
	for _, bundle in MonetizationConfig.Bundles do
		local extra = bundle.Object ~= nil
		local h = 322 -- lista de vantagens termina em 244; a linha de baixo (objeto e preço) fica livre
		local card = Menu.block(pane, bundle.Color, 6, y, PW, h, 18, true)
		local title = Menu.label(card, 16, 24, bundle.Name, 24, "l")
		local forms: { ImageLabel } = {}
		local bonuses: { ImageLabel } = {}
		local tag = Menu.block(card, "orange", PW - 148, 10, 132, 28, 9)
		Menu.fitText(Menu.label(tag, 66, 13, bundle.Tag, 12), tag.Size.X.Offset)
		local skin = if extra then UiConfig.ShopArt.GalaxyDragon else UiConfig.ShopArt.CandySwirl
		local hero =
			Menu.icon(card, skin, if extra then 88 else 96, if extra then 90 else 98, if extra then 96 else 110)
		if extra then
			-- a linha de baixo é do objeto + preço: as formas ficam embaixo do tornado
			-- 2 fileiras de 7 sob o tornado (coluna da esquerda, antes das vantagens em x=190)
			for k, form in TornadoConfig.Forms do
				forms[k] =
					Menu.icon(card, UiConfig.FormIcons[form.Name], 22 + (k - 1) % 7 * 24, 158 + (k - 1) // 7 * 26, 22)
			end
		else
			-- linha de baixo livre: tornado grande em cima e todas as formas em 2 fileiras na caixa de baixo
			Menu.label(card, 96, 160, `ALL {#TornadoConfig.Forms} FORMS`, 12)
			local formSize, formStep = 30, 44
			local perRow = math.ceil(#TornadoConfig.Forms / 2)
			for k, form in TornadoConfig.Forms do
				local col, row = (k - 1) % perRow, (k - 1) // perRow
				forms[k] = Menu.icon(
					card,
					UiConfig.FormIcons[form.Name],
					14 + formSize / 2 + col * formStep,
					262 + row * 36,
					formSize
				)
			end
		end
		-- vantagens em grade: skin | XP, dano | scrap, e a name tag num bloco largo embaixo
		local colW = (PW - 202 - 8) / 2
		for k, perk in bundle.Perks do
			local wide = k == 5
			local w = if wide then PW - 202 else colW
			local ph = if wide then 50 else 64
			local x = 190 + if wide then 0 else (k - 1) % 2 * (colW + 8)
			local py = 48 + if wide then 144 else (k - 1) // 2 * 72
			local line = Menu.block(card, "navy", x, py, w, ph, 10)
			bonuses[k] = Menu.icon(line, perk.Icon, 24, ph / 2, 30)
			local text = Menu.paragraph(line, 46, 4, w - 52, ph - 8, perk.Text, 12)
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
		local left = stock[bundle.Key]
		-- faixa vermelha na coluna da esquerda (não encosta nas vantagens): edição limitada e quantas cópias restam
		local soldOut = left == 0
		local banner =
			Menu.block(card, if soldOut then "gray" else "red", 24, if extra then 204 else 178, 156, 48, 10, true)
		Menu.fitText(
			Menu.label(banner, 78, if soldOut then 24 else 16, if soldOut then "SOLD OUT" else "LIMITED", 11.5),
			banner.Size.X.Offset
		)
		if not soldOut then
			local remaining = Menu.label(
				banner,
				78,
				33,
				if left ~= nil then `{left}/{bundle.Limit} LEFT` else `ONLY {bundle.Limit}`,
				10.5
			)
			Menu.fitText(remaining, banner.Size.X.Offset)
		end
		if extra then
			local box = Menu.block(card, "purple", 14, 252, 322, 58, 12)
			for _, object in WindConfig.Objects do
				if object.Id == bundle.Object then
					table.insert(bonuses, Menu.icon(box, object.Icon, 30, 29, 48))
					break
				end
			end
			local name = Menu.label(box, 62, 19, "BABY DRAGON OBJECT", 14, "l")
			local detail =
				Menu.label(box, 62, 41, "Breathes fire on buildings · +25% XP", 10.5, "l", Color3.new(1, 1, 1))
			for _, label in { name, detail } do
				label.TextXAlignment = Enum.TextXAlignment.Left
				Menu.fitText(label, box.Size.X.Offset - label.Position.X.Offset)
			end
		end
		local price: GuiButton? = nil
		if left == 0 and not owned then
			local sold = Menu.button(card, "gray", PW - 180, 254, 164, 54, 11)
			Menu.label(sold, 82, 25, "SOLD OUT", PRICE_SIZE)
		else
			price = priceButton(
				card,
				PW - 180,
				254,
				164,
				54,
				priceOf(bundle.Key),
				owned,
				productOnSale(bundle.Key),
				function()
					buyProduct(bundle.Key)
				end
			)
		end
		if not owned and not soldOut then
			ShopMotion.bind(pane, card, {
				Title = title,
				Hero = hero,
				Icons = bonuses,
				Forms = forms,
				Price = if productOnSale(bundle.Key) then price else nil,
			})
		end
		y += h + 14
	end
	Menu.fitText(
		Menu.label(pane, PW / 2, y + 10, "Skin art is a placeholder until the models are ready", 11, "c", LIGHT),
		PW
	)
end

local function starter(pane: ScrollingFrame, perks: any)
	local pack = MonetizationConfig.Starter
	local owned = perks.Starter == true
	local sale = productOnSale(pack.Key)
	StarterCard.draw(pane, owned, sale, function(card)
		return priceButton(card, PW / 2 - 120, 312, 240, 50, pack.Price, owned, sale, function()
			buyProduct(pack.Key)
		end)
	end)
end

local function forever(pane: ScrollingFrame, perks: any)
	Menu.label(pane, PW / 2, 18, "FOREVER XP", 26)
	Menu.label(pane, PW / 2, 44, "Buy in order · each step replaces the last one · never expires", 11, "c", LIGHT)
	local have = tonumber(perks.Forever) or 0
	for step, def in MonetizationConfig.Forever do
		local nextOne = step == have + 1
		local theme = if step <= have then "green" elseif nextOne then "orange" else "gray"
		local card =
			Menu.block(pane, theme, 6 + ((step - 1) % 3) * 178, 62 + ((step - 1) // 3) * 158, 170, 148, 16, true)
		local icon = Menu.icon(card, icons.Xp, 40, 48, 52)
		if nextOne then
			ShopMotion.bind(pane, card, { Icons = { icon }, Starter = true })
		end
		Menu.label(card, 112, 48, `{def.Mult}x`, 34)
		Menu.label(card, 85, 82, "XP FOREVER", 11)
		if step <= have or nextOne then
			priceButton(card, 10, 94, 150, 46, def.Price, step <= have, productOnSale(def.Key), function()
				buyProduct(def.Key)
			end)
		else
			-- ainda não dá para comprar: cinza (igual ao botão de preço), preço no centro e cadeado normal no canto de cima do card
			local locked = Menu.block(card, "gray", 10, 94, 150, 46, 11)
			Menu.label(locked, 75, 21, `{Style.Robux} {def.Price}`, PRICE_SIZE)
			Menu.icon(card, icons.Lock, 146, 24, 34)
		end
	end
end

local function passes(pane: ScrollingFrame, owned: any)
	for k, pass in MonetizationConfig.Passes do
		local card = Menu.block(pane, "navy", 6 + ((k - 1) % 2) * 268, 6 + ((k - 1) // 2) * 140, 260, 130, 16)
		local icon = Menu.icon(card, pass.Icon, 40, 40, 62)
		if owned[pass.Key] ~= true then
			ShopMotion.bind(pane, card, { Icons = { icon } })
		end
		Menu.label(card, 76, 20, pass.Name, 16, "l")
		Menu.paragraph(card, 76, 36, 176, 34, pass.Text, 11)
		priceButton(card, 70, 76, 180, 46, pass.Price, owned[pass.Key] == true, pass.PassId ~= 0, function()
			if pass.PassId == 0 then
				InterfaceController.toast("COMING SOON")
			else
				MarketplaceService:PromptGamePassPurchase(localPlayer, pass.PassId)
			end
		end)
	end
end

local function admin(pane: ScrollingFrame)
	for k, event in MonetizationConfig.Admin do
		local card = Menu.block(pane, "navy", 6 + ((k - 1) % 3) * 180, 6 + ((k - 1) // 3) * 232, 172, 222, 16, true)
		local tag = Menu.block(card, "red", 26, 8, 120, 24, 8)
		Menu.label(tag, 60, 11, "ADMIN ABUSE", 11)
		ShopMotion.bind(pane, card, { Icons = { Menu.icon(card, event.Icon, 86, 68, 58) } })
		Menu.label(card, 86, 108, event.Name, 11.5)
		local text = Menu.paragraph(card, 10, 122, 152, 44, event.Text, 10.5)
		text.TextXAlignment = Enum.TextXAlignment.Center
		priceButton(card, 11, 168, 150, 44, event.Price, false, productOnSale(event.Key), function()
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

function ShopMenu.build(): Menu.Window
	local window = Menu.window("SHOP", icons.Basket, {
		{ Name = "BUNDLES", Icon = UiConfig.FormIcons["Void Storm"], Height = 730 },
		{ Name = "STARTER", Icon = icons.StarterPack, Height = 384 },
		{ Name = "FOREVER XP", Icon = icons.Xp, Height = 384 },
		{ Name = "PASSES", Icon = icons.Passes, Height = 580 },
		{ Name = "ADMIN", Icon = icons.Admin, Height = 480 },
	}, 760, 500)
	local function refresh()
		for _, pane in window.Panes do
			Menu.clear(pane)
		end
		local perks = decoded("Perks")
		bundles(window.Panes[1], perks)
		starter(window.Panes[2], perks)
		forever(window.Panes[3], perks)
		passes(window.Panes[4], decoded("Passes"))
		admin(window.Panes[5])
	end
	-- pergunta o estoque ao servidor sem travar a abertura; só redesenha se mudou
	local function fetchStock()
		local ok, result = pcall(function()
			return Remotes.func(Remotes.Names.Functions.BundleStock):InvokeServer()
		end)
		if not ok or type(result) ~= "table" then
			return
		end
		local changed = false
		for key, value in result do
			if stock[key] ~= value then
				stock[key] = value
				changed = true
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
	for _, attribute in { "Perks", "Passes" } do
		localPlayer:GetAttributeChangedSignal(attribute):Connect(function()
			if window.IsOpen() then
				refresh()
			end
		end)
	end
	return window
end

return ShopMenu
