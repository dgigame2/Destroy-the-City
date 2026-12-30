--!strict
-- Janelas de passe: oferta (PassModal.offer) e escolha de jogador para presente (PassModal.pick). Uma por vez, sobre a
-- tela "Menus". A compra do presente é do servidor (GiftPass); o preço do passe abre o Roblox (PassId 0 = COMING SOON).

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GiftUiConfig = require(Shared.Config.GiftUiConfig)
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Gifts = require(Shared.Logic.Gifts)
local Prices = require(Shared.Logic.Prices)
local Remotes = require(Shared.Remotes)

local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local Track = require(script.Parent.Parent.Track)
local Menu = require(script.Parent.Menu)
local Style = require(script.Parent.Style)
local UiPalette = require(Shared.Config.UiPalette)

local cfg = GiftUiConfig
local localPlayer = Players.LocalPlayer
local icons = MonetizationConfig.Icons

local PassModal = {}

type Modal = { Body: Frame, Close: () -> (), OnClose: (() -> ())? }
local current: Modal? = nil

local function passOf(key: string): any
	for _, pass in MonetizationConfig.Passes do
		if pass.Key == key then
			return pass
		end
	end
	return nil
end

-- Passes e Perks são JSON no Player (replicam para todos)
local function decoded(player: Player, attribute: string): any
	local text = player:GetAttribute(attribute)
	if type(text) ~= "string" then
		return nil
	end
	local ok, value = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	return if ok and type(value) == "table" then value else nil
end

local function owns(player: Player, key: string): boolean
	local passes = decoded(player, "Passes")
	return passes ~= nil and passes[key] == true
end

-- Starter Pack, bundle ou Forever XP que este jogador já tem (moeda nunca)
local function ownsProduct(player: Player, key: string): boolean
	local perks = decoded(player, "Perks")
	for _, product in ProductConfig do
		if product.Key == key then
			return perks ~= nil
				and type(perks.Bundles) == "table"
				and type(perks.Forever) == "number"
				and Gifts.owned(perks, product.Grant.Kind, product.Grant.Id, product.Grant.Amount)
		end
	end
	return false
end
PassModal.owns = owns

function PassModal.isOpen(): boolean
	return current ~= nil
end

function PassModal.close()
	if current then
		current.Close()
	end
end

local function shell(w: number, h: number, title: string, icon: string): Modal
	PassModal.close()
	Track.send("Offer", title)
	local screen = Menu.screen()
	local layer = Instance.new("TextButton")
	layer.Name = "PassModal"
	layer.Text = ""
	layer.AutoButtonColor = false
	layer.BackgroundColor3 = Color3.new(0, 0, 0)
	layer.BackgroundTransparency = cfg.Backdrop
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 50
	layer.Parent = screen
	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Position = UDim2.fromScale(0.5, 0.5)
	content.Size = UDim2.fromOffset(w, h)
	content.ZIndex = 51
	content.Parent = layer
	local scale = Instance.new("UIScale")
	scale.Parent = content
	-- o fundo escuro também cobre a faixa da barra do Roblox (fora da área segura da tela "Menus")
	local strip = Instance.new("TextButton")
	strip.Name = "TopStrip"
	strip.Text = ""
	strip.AutoButtonColor = false
	strip.BorderSizePixel = 0
	strip.BackgroundColor3 = Color3.new(0, 0, 0)
	strip.BackgroundTransparency = cfg.Backdrop
	strip.ZIndex = 1
	strip.Parent = layer
	local function fit()
		local area = screen.AbsoluteSize
		local full = math.max(math.min((area.X - 16) / w, (area.Y - 16) / h, cfg.MaxScale), 0.3)
		-- piso: o botão de compra continua com 44 px
		scale.Scale = UiLayout.span(full, w, h, area.X, area.Y, UiConfig.WindowSpan.Offer, 44 / cfg.Offer.ButtonH)
		local at = screen.AbsolutePosition + GuiService:GetGuiInset() -- AbsolutePosition já desconta a barra do Roblox
		strip.Position = UDim2.fromOffset(-at.X, -at.Y)
		strip.Size = UDim2.new(1, at.X, 0, at.Y)
	end
	local resize = screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local body = Menu.block(content, "shopShell", 0, 0, w, h, 22, false)
	body.Active = true -- o clique na janela não chega ao fundo (que fecha)
	local header = Menu.block(body, "shopHeader", 12, 12, w - 24, cfg.HeaderH, 14, false)
	Menu.icon(header, icon, 32, Menu.mid(cfg.HeaderH), 40)
	local name = Menu.label(header, 60, Menu.mid(cfg.HeaderH), title, 24, "l", Color3.fromHex(UiPalette.Text))
	Menu.fitText(name, w - 24 - 60 - 64)
	name.AnchorPoint = Vector2.new(0, 0.5)

	local modal: Modal = { Body = body, Close = function() end }
	modal.Close = function()
		if current == modal then
			current = nil
		end
		resize:Disconnect()
		if modal.OnClose then
			modal.OnClose()
		end
		layer:Destroy()
	end
	local closeButton = Menu.button(header, "red", w - 24 - 54, 6, 44, 44, 12, modal.Close)
	closeButton.Name = "Close"
	Menu.label(closeButton, 22, 22, "X", 18)
	layer.Activated:Connect(modal.Close)
	strip.Activated:Connect(modal.Close)
	current = modal
	return modal
end

function PassModal.offer(key: string)
	local pass = passOf(key)
	if not pass then
		return
	end
	local o = cfg.Offer
	local modal = shell(o.W, o.H, pass.Name, pass.Icon)
	local body = modal.Body
	local well = Menu.block(body, "dark", 12, o.WellY, o.W - 24, o.WellH, 14, false)
	Menu.icon(well, pass.Icon, (o.W - 24) / 2, o.WellH / 2, o.Art)
	local text = Menu.paragraph(body, 24, o.TextY, o.W - 48, o.TextH, pass.Text, 16)
	text.TextXAlignment = Enum.TextXAlignment.Center

	local priceW = o.W - 24 - o.Gap - o.GiftW
	local price = Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(key)), pass.Price)
	local buy = Menu.button(body, "shopBuy", 12, o.ButtonY, priceW, o.ButtonH, 12, function()
		if pass.PassId == 0 then
			InterfaceController.toast("COMING SOON")
		else
			MarketplaceService:PromptGamePassPurchase(localPlayer, pass.PassId)
		end
	end, true)
	local buyFace = buy:FindFirstChild("Face") or buy
	local buyText = Menu.label(buyFace, priceW / 2, Menu.mid(o.ButtonH), `{Style.Robux} {price}`, 26)
	Menu.fitText(buyText, priceW)
	buyText.TextColor3 = Color3.new(1, 1, 1) -- branco com contorno, o maior texto da janela

	local giftX = 12 + priceW + o.Gap
	local gift = Menu.button(body, "cyan", giftX, o.ButtonY, o.GiftW, o.ButtonH, 12, function()
		PassModal.pick(key)
	end, true)
	local giftFace = gift:FindFirstChild("Face") or gift
	Menu.icon(giftFace, icons.Gift, 30, Menu.mid(o.ButtonH), 40)
	Menu.label(giftFace, 90, Menu.mid(o.ButtonH), "GIFT", 17)

	-- a compra chegou (atributo Passes): a oferta não faz mais sentido
	local watch = localPlayer:GetAttributeChangedSignal("Passes"):Connect(function()
		if owns(localPlayer, key) then
			modal.Close()
		end
	end)
	modal.OnClose = function()
		watch:Disconnect()
	end
end

-- Oferta de um produto avulso (ex.: 3x XP da orb rara), no mesmo estilo da oferta de passe: arte, texto e um botão de
-- compra. Devolve a função que fecha.
function PassModal.product(
	title: string,
	icon: string,
	description: string,
	price: string,
	onBuy: () -> (),
	onClose: (() -> ())?
): () -> ()
	local o = cfg.Offer
	local modal = shell(o.W, o.H, title, icon)
	local body = modal.Body
	local well = Menu.block(body, "dark", 12, o.WellY, o.W - 24, o.WellH, 14, false)
	Menu.icon(well, icon, (o.W - 24) / 2, o.WellH / 2, o.Art)
	local text = Menu.paragraph(body, 24, o.TextY, o.W - 48, o.TextH, description, 16)
	text.TextXAlignment = Enum.TextXAlignment.Center
	local buy = Menu.button(body, "shopBuy", 12, o.ButtonY, o.W - 24, o.ButtonH, 12, onBuy, true)
	local face = buy:FindFirstChild("Face") or buy
	local label = Menu.label(face, (o.W - 24) / 2, Menu.mid(o.ButtonH), `{Style.Robux} {price}`, 26)
	Menu.fitText(label, o.W - 24)
	label.TextColor3 = Color3.new(1, 1, 1)
	modal.OnClose = onClose
	return modal.Close
end

-- item: a chave de um passe, ou { Key, Name, Icon? } de qualquer oferta da loja (Starter, bundle, Forever, pacote)
function PassModal.pick(item: string | { Key: string, Name: string, Icon: string? })
	local key = if type(item) == "string" then item else item.Key
	local pass = if type(item) == "string" then passOf(item) else item
	if not pass then
		return
	end
	local isPass = passOf(key) ~= nil
	local ownedBy = if isPass then owns else ownsProduct
	local p = cfg.Pick
	local modal = shell(p.W, p.H, `GIFT {pass.Name}`, (pass :: any).Icon or icons.Gift)
	local body = modal.Body
	local top = cfg.HeaderH + 24
	local list = Instance.new("ScrollingFrame")
	list.Name = "Players"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Position = UDim2.fromOffset(12, top)
	list.Size = UDim2.fromOffset(p.W - 24, p.H - top - 12)
	list.ZIndex = 3
	list.Parent = body
	local empty = Menu.label(body, p.W / 2, top + 60, "NO ONE ELSE HERE", 16)
	empty.Visible = false

	local rowW = p.W - 24 - 10
	local busy = false
	local watches: { RBXScriptConnection } = {}
	local function rebuild()
		for _, c in watches do
			c:Disconnect()
		end
		table.clear(watches)
		for _, child in list:GetChildren() do
			child:Destroy()
		end
		local others: { Player } = {}
		for _, other in Players:GetPlayers() do
			if other ~= localPlayer then
				table.insert(others, other)
			end
		end
		table.sort(others, function(a, b)
			return string.lower(a.DisplayName) < string.lower(b.DisplayName)
		end)
		empty.Visible = #others == 0
		list.CanvasSize = UDim2.fromOffset(0, #others * (p.RowH + p.RowGap))
		for i, other in others do
			local has = ownedBy(other, key)
			table.insert(
				watches,
				other:GetAttributeChangedSignal(if isPass then "Passes" else "Perks"):Connect(function()
					if ownedBy(other, key) ~= has then
						rebuild()
					end
				end)
			)
			local row = Menu.button(
				list,
				if has then "shopOwned" else "shopPanel",
				0,
				(i - 1) * (p.RowH + p.RowGap),
				rowW,
				p.RowH,
				12,
				function()
					if has or busy then
						return
					end
					busy = true
					task.spawn(function()
						local ok, success, reason = pcall(function()
							return Remotes.func((Remotes.Names.Functions :: any).GiftPass)
								:InvokeServer(key, other.UserId)
						end)
						busy = false
						if ok and success == true then
							modal.Close() -- o servidor já abriu a compra do Roblox
						elseif ok and type(reason) == "string" then
							InterfaceController.toast(reason)
						else
							InterfaceController.toast("COULD NOT SEND GIFT")
						end
					end)
				end,
				true
			)
			row.Name = `Player{i}`
			local face = row:FindFirstChild("Face") or row
			local avatar = Instance.new("ImageLabel")
			avatar.Name = "Avatar"
			avatar.BackgroundColor3 = Color3.fromRGB(20, 30, 60)
			avatar.Position = UDim2.fromOffset(8, (p.RowH - 5 - p.Avatar) / 2)
			avatar.Size = UDim2.fromOffset(p.Avatar, p.Avatar)
			avatar.ZIndex = 3
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0, 8)
			round.Parent = avatar
			avatar.Parent = face
			task.spawn(function()
				local okImg, image = pcall(function()
					return Players:GetUserThumbnailAsync(
						other.UserId,
						Enum.ThumbnailType.HeadShot,
						Enum.ThumbnailSize.Size100x100
					)
				end)
				if okImg and avatar.Parent then
					avatar.Image = image
				end
			end)
			local nameWidth = rowW - 66 - (if has then 80 else 12)
			local display = Menu.label(face, 66, 20, other.DisplayName, 13, "l")
			Menu.fitText(display, nameWidth)
			display.AnchorPoint = Vector2.new(0, 0.5)
			local handle = Menu.label(face, 66, 42, `@{other.Name}`, 9, "l", Color3.fromRGB(190, 210, 235))
			Menu.fitText(handle, nameWidth)
			handle.AnchorPoint = Vector2.new(0, 0.5)
			if has then
				local tag = Menu.label(face, rowW - 44, Menu.mid(p.RowH), "OWNED", 11)
				Style.ownedCaption(tag)
			end
		end
	end
	rebuild()
	local added = Players.PlayerAdded:Connect(rebuild)
	local removed = Players.PlayerRemoving:Connect(function()
		task.delay(0.2, rebuild) -- ainda está em GetPlayers durante o evento
	end)
	modal.OnClose = function()
		added:Disconnect()
		removed:Disconnect()
		for _, c in watches do
			c:Disconnect()
		end
	end
end

return PassModal
