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

local function bundles(pane: Instance, scroll: ScrollingFrame, perks: any)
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
				Menu.label(box, 62, 41, "Breathes fire on buildings · +25% XP", 11, "l", Color3.new(1, 1, 1))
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
			ShopMotion.bind(scroll, card, {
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
	Menu.label(pane, PW / 2, 10, "Buy in order · each step replaces the last one · never expires", 11, "c", LIGHT)
	local have = tonumber(perks.Forever) or 0
	for step, def in MonetizationConfig.Forever do
		local nextOne = step == have + 1
		local theme = if step <= have then "green" elseif nextOne then "orange" else "gray"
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
			local locked = Menu.block(card, "gray", 10, 94, 150, 46, 11)
			Menu.label(locked, 75, 21, `{Style.Robux} {def.Price}`, PRICE_SIZE)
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
			pass.Theme,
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
			"navy",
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
		local tag = Menu.block(card, "red", 90, 46, 124, 24, 8)
		Menu.fitText(Menu.label(tag, 62, 10, "WHOLE SERVER", 11), tag.Size.X.Offset)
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

function ShopMenu.build(): Menu.Window
	local order = { "STARTER", "PASSES", "BUNDLES", "FOREVER XP", "ADMIN" }
	local window = Menu.window("SHOP", icons.Basket, {
		{ Name = "STARTER", Icon = icons.StarterPack, Height = 0 },
		{ Name = "PASSES", Icon = icons.Passes, Height = 0 },
		{ Name = "BUNDLES", Icon = UiConfig.FormIcons["Void Storm"], Height = 0 },
		{ Name = "FOREVER XP", Icon = icons.Xp, Height = 0 },
		{ Name = "ADMIN", Icon = icons.Admin, Height = 0 },
	}, 760, 500, nil, true)
	local scroll = window.Panes[1]
	local tops: { number } = {} -- y de cada secao no painel unico (0 se a secao nao existe)
	local function refresh()
		local keep = scroll.CanvasPosition -- atualizar estoque/posse nao joga o jogador de volta ao topo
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
			bundles(body, scroll, perks)
			return 6 + #MonetizationConfig.Bundles * 336 + 24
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
	window.OnTab = function(index: number)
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
