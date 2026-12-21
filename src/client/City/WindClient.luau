--!strict
-- Objetos no Vento no CLIENTE (o servidor decide tudo: server/Match/WindService):
--   * órbita: os objetos equipados de cada jogador (atributo "WindEquipped") giram em volta do tornado dele,
--     em 3 alturas; modelo da cidade em miniatura (ou uma bola colorida quando não há modelo);
--   * efeito: WindFx (anel/clarão na cor do objeto) quando um buff dispara;
--   * botão OBJECTS + janela: coleção, estrelas, peças, equipar e caixas (Scrap) com animação de abrir.
-- shortcut: janela simples (Style.window/button), sem ícone 3D por objeto; refinar com a arte do HUD depois.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builder = require(Shared.City.Builder)
local CityWorld = require(Shared.City.CityWorld)
local Templates = require(Shared.Buildings.Templates)
local Tornado = require(Shared.Logic.Tornado)
local Tutorial = require(Shared.Logic.Tutorial)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Wind = require(Shared.Logic.Wind)
local ObjectDisplay = require(Shared.Logic.ObjectDisplay)
local UiLayout = require(Shared.Logic.UiLayout)
local Prices = require(Shared.Logic.Prices)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Remotes = require(Shared.Remotes)

local UiConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.UiConfig)
local Style = require(script.Parent.Parent.Ui.Style)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Menu = require(script.Parent.Parent.Ui.Menu)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local CrateFx = require(script.Parent.Parent.Ui.CrateFx)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local Feedback = require(script.Parent.Parent.Feedback)
local ProductConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.ProductConfig)
local WindEffects = require(script.Parent.WindEffects)
local WindMotionPlayer = require(script.Parent.WindMotionPlayer)
local OrbitVisual = require(Shared.Logic.OrbitVisual)
local OrbitVisualConfig = require(Shared.Config.OrbitVisualConfig)
local RegionClient = require(script.Parent.RegionClient)
local Seen = require(script.Parent.Parent.Ui.Seen)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local WindClient = {}

local function productOf(id: string): any
	for _, product in ProductConfig do
		if product.Grant.Kind == "WindObject" and product.Grant.Id == id then
			return product
		end
	end
	return nil
end

local function productByKey(key: string): any
	for _, product in ProductConfig do
		if product.Key == key then
			return product
		end
	end
	return nil
end

-- preço real do site (PriceService põe Price_<Key> no ReplicatedStorage); sem ele, o texto da Config
local function priceOf(product: any): string
	return Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(product.Key)), product.PriceLabel)
end

local function buyProduct(product: any)
	if product and product.ProductId ~= 0 then
		MarketplaceService:PromptProductPurchase(Players.LocalPlayer, product.ProductId)
	else
		InterfaceController.toast("COMING SOON")
	end
end

local localPlayer = Players.LocalPlayer
local tcfg = TornadoConfig :: Tornado.Config
local cfg = (WindConfig :: any) :: Wind.Config

local ORBIT_SPIN = 0.6 -- voltas por segundo
local orbit = OrbitVisualConfig.Orbit
local FAR = 260 -- studs: longe da câmera não desenha

local folder: Folder? = nil
type Visual = {
	Ids: string,
	Models: { PVInstance },
	Trails: { [PVInstance]: WindEffects.MeteorTrail },
}
local visuals: { [Player]: Visual } = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function objectOf(id: string): any
	return Wind.find(cfg, id)
end

local function palette(): any
	local id = ReplicatedStorage:GetAttribute("MatchMap") :: string?
	local map = id and CityWorld.map(id)
	return map and map.Palette
end

-- Miniatura do objeto: modelo da cidade (mesmo nome) ou bola colorida.
local function buildModel(id: string): PVInstance
	local object = objectOf(id)
	local template = (Templates :: any)[(object and object.Template) or id]
	local pal = palette()
	if template and pal then
		local ok, model = pcall(Builder.build, template, pal, 1, CFrame.identity)
		if ok and model then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
					d.CastShadow = false
				end
			end
			local extent = model:GetExtentsSize()
			local biggest = math.max(extent.X, extent.Y, extent.Z, 0.1)
			-- escala em que o maior lado = 1 stud; a órbita multiplica pelo tamanho que quer
			model:SetAttribute("UnitScale", model:GetScale() / biggest)
			return model
		end
	end
	local own = WindEffects.model(id)
	if own then
		return own
	end
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one
	ball.Material = Enum.Material.Neon
	ball.Color = if object then rgb(object.Color) else Color3.new(1, 1, 1)
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false
	return ball
end

local function clear(v: Visual)
	for _, m in v.Models do
		m:Destroy()
	end
	table.clear(v.Models)
	table.clear(v.Trails)
end

local function rebuild(player: Player)
	local ids = (player:GetAttribute("WindEquipped") :: string?) or ""
	local v = visuals[player]
	if v == nil then
		v = { Ids = "", Models = {}, Trails = {} }
		visuals[player] = v
	end
	if v.Ids == ids then
		return
	end
	v.Ids = ids
	clear(v)
	for id in string.gmatch(ids, "[^,]+") do
		local model = WindEffects.orbitOverride(id) or buildModel(id)
		WindMotionPlayer.bind(id, model, player == localPlayer, QualityTier.current().Name == "Low")
		table.insert(v.Models, model)
		if id == "Meteor" and model:IsA("Model") then
			local trail = WindEffects.meteorTrail(model)
			if trail then
				v.Trails[model] = trail
			end
		end
	end
end

local function setSize(model: PVInstance, size: number)
	if model:IsA("Model") then
		local scale = ((model:GetAttribute("UnitScale") :: number?) or 1) * size
		if math.abs(model:GetScale() - scale) > scale * 0.02 then
			model:ScaleTo(scale)
		end
	elseif model:IsA("BasePart") then
		model.Size = Vector3.one * size
	end
end

local function update()
	local camera = Workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	local t = os.clock()
	for player, v in visuals do
		if #v.Models == 0 then
			continue
		end
		-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local show = root ~= nil
			and Wind.unlocked(cfg, (player:GetAttribute("Rebirths") :: number?) or 0)
			and player:GetAttribute("InMatch") == true
			and ((player:GetAttribute("Hp") :: number?) or 1) > 0
			and (player == localPlayer or (root.Position - camPos).Magnitude < FAR + 100) -- a câmera do próprio jogador se afasta com o nível
		local parent = if show then folder else nil
		for _, model in v.Models do
			if model.Parent ~= parent then
				model.Parent = parent
			end
		end
		if not show or root == nil then
			for _, trail in v.Trails do
				WindEffects.setMeteorTrail(trail, false)
				trail.Root = nil
				trail.LastPosition = nil
			end
			continue
		end
		local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
		local r = Tornado.radius(tcfg, level)
		local form = tcfg.Forms[Tornado.form(tcfg, level)]
		local fx = TornadoConfig.Visual
		local smokeScale = fx.OrbitRadiusScale + fx.SmokeWidthScale * 1.4 / 2
		local n = #v.Models
		for i, model in v.Models do
			local angle = t * ORBIT_SPIN * math.pi * 2 + (i - 1) * math.pi * 2 / n
			local fraction = orbit.HeightFractions[(i - 1) % #orbit.HeightFractions + 1]
			local bandWidth = fx.BandWidthAtBase + (fx.BandWidthAtTop - fx.BandWidthAtBase) * fraction
			local halfModel = orbit.ModelSize * math.sqrt(3) / 2
			local y = math.max(form.Height * fraction, halfModel + orbit.Clearance)
			local distance = OrbitVisual.clearRadius(
				orbit.MinimumRadius,
				Tornado.visualRadius(form, fraction),
				math.max(1 + bandWidth / 2, smokeScale),
				math.abs(form.Bend) * fraction,
				orbit.ModelSize,
				orbit.Clearance
			)
			local pos = root.Position
				+ Vector3.new(
					math.cos(angle) * r * distance,
					y * r - TornadoConfig.RootToGround,
					math.sin(angle) * r * distance
				)
			setSize(model, r * orbit.ModelSize)
			local trail = v.Trails[model]
			if trail then
				local settings = OrbitVisualConfig.MeteorTrail
				local last = trail.LastPosition
				if
					trail.Root ~= root
					or (last and OrbitVisual.warped((pos - last).Magnitude, r, settings.WarpMin, settings.WarpRadius))
				then
					WindEffects.setMeteorTrail(trail, false)
				end
				trail.Root = root
				trail.LastPosition = pos
			end
			model:PivotTo(CFrame.new(pos) * CFrame.Angles(t * 1.7 + i, -angle, t * 1.1))
			if trail then
				local enabled = player == localPlayer or Options.get().OtherFx
				WindEffects.setMeteorTrail(trail, enabled, QualityTier.current().Name ~= "Low")
			end
		end
	end
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("WindEquipped"):Connect(function()
		rebuild(player)
	end)
	rebuild(player)
end

-- Um buff disparou: desenha o efeito daquele objeto (client/City/WindEffects).
local function onFx(userId: number, id: string, x: number, z: number, radius: number, contacts: { Vector3 }?)
	-- Low (celular): só o efeito do próprio jogador; cada buff dos outros cria ~30 Parts e ~30 conexões Heartbeat.
	if userId ~= localPlayer.UserId and (not Options.get().OtherFx or QualityTier.current().Name == "Low") then
		return
	end
	local owner = Players:GetPlayerByUserId(userId)
	-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
	local root = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local camera = Workspace.CurrentCamera
	if root == nil or owner == nil or folder == nil or camera == nil then
		return
	end
	if userId ~= localPlayer.UserId and (camera.CFrame.Position - root.Position).Magnitude > FAR then
		return
	end
	local own = userId == localPlayer.UserId
	if own then
		Feedback.play("WindFx", { NoNumber = true })
	end
	local visual = visuals[owner]
	local object = objectOf(id)
	if contacts and visual and object then
		for index, equippedId in string.split(visual.Ids, ",") do
			local model = visual.Models[index]
			if
				equippedId == id
				and model
				and WindMotionPlayer.play(
					model,
					contacts,
					folder,
					QualityTier.current().Name == "Low",
					rgb(object.Color)
				)
			then
				return
			end
		end
	end
	WindEffects.play(id, {
		Folder = folder,
		From = root.Position,
		At = Vector3.new(x, root.Position.Y - 2, z),
		Radius = radius,
		Tornado = Tornado.radius(tcfg, (owner:GetAttribute("TornadoLevel") :: number?) or 1),
		Build = buildModel,
	})
end

-- Janela da coleção (arte em assets/ui/objects; mockup do usuário 28/11) --------------------------------------

local W, H, HEADER, ROW = 990, 540, 74, 92
local TABS = 56 -- altura da barra INVENTORY / CRATES no topo da área branca
local SLOTCOL = 140 -- coluna fixa dos 3 slots à direita da lista (a janela cresceu essa largura)
local hudArt = require(Shared.Config.UiConfig).HudArt

local function stars(n: number): string
	return string.rep("★", n) .. string.rep("☆", cfg.MaxStars - n)
end

local function hex(c: { number }): string
	return string.format("#%02X%02X%02X", c[1], c[2], c[3])
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function image(name: string, id: string, size: UDim2, z: number): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.Image = id
	img.Size = size
	img.ZIndex = z
	Style.skin(img)
	return img
end

-- Textura de stud repetida (infinita) por cima de uma superfície, com os mesmos cantos dela.
local function studs(parent: GuiObject, z: number, radius: number, transparency: number)
	local tile = image("Studs", WindConfig.Art.Stud, UDim2.fromScale(1, 1), z)
	tile.ScaleType = Enum.ScaleType.Tile
	tile.TileSize = UDim2.fromOffset(32, 32)
	tile.ImageTransparency = transparency
	corner(tile, radius)
	tile.Parent = parent
end

type Row = {
	Sub: TextLabel,
	Pieces: TextLabel,
	Button: ImageButton,
	Text: TextLabel,
	Star: ImageButton,
	StarText: TextLabel,
	SetName: (string, number?) -> (),
}

local function buildUi()
	local art = WindConfig.Art
	local navy = Color3.fromRGB(18, 32, 72)
	local gui = Instance.new("ScreenGui")
	gui.Name = "WindObjects"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	-- botão OBJECTS: base quadrada azul com studs + baú + nome embaixo (arte do usuário 28/11)
	local openHit = Instance.new("ImageButton")
	openHit.Name = "OpenObjects"
	openHit.BackgroundTransparency = 1
	openHit.Image = ""
	openHit.AnchorPoint = Vector2.new(0, 0.5)
	openHit.Size = UDim2.fromOffset(96, 96)
	openHit.ZIndex = 5
	openHit.Parent = gui
	local openSkin = Hud.paint(openHit, "cyan", UiConfig.LowPoly.Radius, 5)
	local openChest = Hud.shortcut(openHit, art.ButtonChest, "OBJECTS")
	openChest.Name = "Chest"
	MenuFx.mark(openHit, art.ButtonChest)
	local openLock = image("Lock", UiConfig.Icons.LockClosed, UDim2.new(), 8)
	openLock.AnchorPoint = Vector2.new(1, 0)
	openLock.Position = UDim2.new(1, 4, 0, -4)
	openLock.Size = UDim2.fromOffset(30, 30)
	openLock.ZIndex = 8
	openLock.Parent = openHit
	local openScale = Instance.new("UIScale")
	openScale.Parent = openHit
	Motion.button(openHit, openChest)
	MenuFx.wire(openHit, openChest, "OBJECTS", 1)

	-- moedas no canto superior esquerdo, abaixo dos botões do Roblox (ícone + número, uma embaixo da outra); cada uma só depois de abrir
	local wallet = Instance.new("Frame")
	wallet.Name = "Currencies"
	wallet.BackgroundTransparency = 1
	local dock = UiConfig.LowPoly
	local rowWidth = dock.WalletWidth
	wallet.ZIndex = 5
	wallet.Parent = gui
	local walletList = Instance.new("UIListLayout")
	walletList.SortOrder = Enum.SortOrder.LayoutOrder
	walletList.Parent = wallet
	local walletScale = Instance.new("UIScale")
	walletScale.Parent = wallet
	-- REGIÃO em cima do dinheiro: nome grande ("AIRPORT") e "You're here!" embaixo (RegionClient informa a troca)
	local regionLook = UiConfig.RegionHud
	local regionLine = Instance.new("Frame")
	regionLine.Name = "Region"
	regionLine.BackgroundTransparency = 1
	regionLine.LayoutOrder = 0
	regionLine.Size = UDim2.fromOffset(rowWidth, regionLook.H)
	regionLine.Visible = false
	regionLine.Parent = wallet
	local regionName =
		Hud.caption(regionLine, "Name", "", 0, regionLook.H / 2, rowWidth - regionLook.H, regionLook.Name, 4)
	regionName.AnchorPoint = Vector2.new(0, 0.5)
	regionName.Position = UDim2.fromOffset(regionLook.H, regionLook.H / 2)
	regionName.Size = UDim2.fromOffset(rowWidth - regionLook.H - 8, regionLook.Name + 4)
	regionName.TextXAlignment = Enum.TextXAlignment.Left
	regionName.TextColor3 = Color3.fromHex(dock.Gold)
	local regionIcon = Menu.icon(regionLine, regionLook.Icon, regionLook.H / 2, regionLook.H / 2, regionLook.H)
	regionIcon.ZIndex = 6
	local function showRegion(region: { Name: string }?)
		regionLine.Visible = region ~= nil
		if region then
			regionName.Text = string.upper(region.Name)
		end
	end
	RegionClient.onRegionChanged(showRegion)
	showRegion(RegionClient.current())

	local function coin(order: number, icon: string): (Frame, TextLabel, (number?) -> ())
		local line = Instance.new("Frame")
		line.Name = `Coin{order}`
		line.BackgroundTransparency = 1
		line.LayoutOrder = order
		line.Size = UDim2.fromOffset(rowWidth, dock.WalletRow)
		line.Parent = wallet
		local img = image("Icon", icon, UDim2.fromOffset(68, 68), 6)
		img.ScaleType = Enum.ScaleType.Fit
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.new(0, img.Size.X.Offset / 2, 0.5, 0)
		img.Parent = line
		local amount = Style.heavy("Amount", "0", 46)
		Menu.fitText(amount, rowWidth - 70)
		local outline = amount:FindFirstChildOfClass("UIStroke")
		if outline then -- contorno preto grosso (referência do usuário 28/11)
			outline.Thickness = 5
		end
		amount.TextScaled = true
		amount.TextXAlignment = Enum.TextXAlignment.Left
		amount.Position = UDim2.fromOffset(70, 0)
		amount.Size = UDim2.new(1, -80, 1, 0)
		amount.ZIndex = 6
		amount.Parent = line
		return line, amount, Motion.coin(img)
	end
	local scrapLine, scrapAmount, scrapPop = coin(1, art.ScrapIcon)
	local gearLine, gearAmount, gearPop = coin(2, art.GearIcon)
	local function commas(n: number): string
		local s = tostring(math.floor(n))
		return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end
	local function updateWallet()
		local rebirths = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
		scrapLine.Visible = Wind.unlocked(cfg, rebirths)
		gearLine.Visible = Wind.gearsUnlocked(cfg, rebirths)
		local scrap = localPlayer:GetAttribute("Scrap") :: number?
		local gears = localPlayer:GetAttribute("Gears") :: number?
		scrapAmount.Text = commas(scrap or 0)
		gearAmount.Text = commas(gears or 0)
		scrapPop(scrap)
		gearPop(gears)
	end
	for _, name in { "Scrap", "Gears", "Rebirths" } do
		localPlayer:GetAttributeChangedSignal(name):Connect(updateWallet)
	end
	updateWallet()

	-- moldura: azul claro com contorno escuro, cabeçalho azul e painel de dentro
	local window = Instance.new("Frame")
	window.Name = "Objects"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromOffset(W, H)
	window.Visible = false
	Menu.exclusive(window)
	window.Active = true
	window.ZIndex = 20
	Style.paint(window, "navy", 26)
	window.Parent = gui
	local panel = Motion.panel(window)

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(14, 12)
	header.Size = UDim2.new(1, -28, 0, HEADER)
	header.ZIndex = 21
	Style.paint(header, "cyan", 16) -- cor do botão OBJECTS
	header.Parent = window

	local chest = image("Chest", art.Chest, UDim2.fromOffset(78, 78), 23)
	chest.AnchorPoint = Vector2.new(0, 0.5)
	chest.Position = UDim2.new(0, 18, 0.5, 0)
	chest.Parent = header
	local title = Style.heavy("Title", "OBJECTS", 44)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.new(0, 104, 0.5, 0)
	title.Size = UDim2.fromOffset(330, 50)
	title.ZIndex = 23
	title.Parent = header
	-- direita do cabeçalho: [sucata] SCRAP n  [engrenagem] GEARS n  SLOTS a/b (alinhado à direita, cresce p/ esquerda)
	local info = Instance.new("Frame")
	info.Name = "Info"
	info.BackgroundTransparency = 1
	info.AnchorPoint = Vector2.new(1, 0.5)
	info.Position = UDim2.new(1, -90, 0.5, 0)
	info.Size = UDim2.fromOffset(540, 50)
	info.ZIndex = 23
	info.Parent = header
	local infoList = Instance.new("UIListLayout")
	infoList.FillDirection = Enum.FillDirection.Horizontal
	infoList.HorizontalAlignment = Enum.HorizontalAlignment.Right
	infoList.VerticalAlignment = Enum.VerticalAlignment.Center
	infoList.SortOrder = Enum.SortOrder.LayoutOrder
	infoList.Padding = UDim.new(0, 6)
	infoList.Parent = info
	local function infoText(order: number): TextLabel
		local label = Style.heavy(`Text{order}`, "", 24)
		label.LayoutOrder = order
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, 40)
		label.ZIndex = 23
		label.Parent = info
		return label
	end
	local function infoIcon(order: number, id: string): ImageLabel
		local icon = image(`Icon{order}`, id, UDim2.fromOffset(36, 36), 23)
		icon.LayoutOrder = order
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Parent = info
		return icon
	end
	local scrapIcon, scrapText = infoIcon(1, art.ScrapIcon), infoText(2)
	local gearIcon, gearText = infoIcon(3, art.GearIcon), infoText(4)
	local slotsText = infoText(5)
	scrapText.Text, gearText.Text = "", ""
	local closeHit, closeText = Style.artButton("Close", hudArt.WindowClose, "X", UDim2.fromOffset(60, 60), 34)
	closeText.ZIndex = 25
	closeHit.AnchorPoint = Vector2.new(1, 0.5)
	closeHit.Position = UDim2.new(1, -14, 0.5, 0)
	closeHit.ZIndex = 24
	closeHit.Parent = header

	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.Position = UDim2.fromOffset(14, HEADER + 22)
	inner.Size = UDim2.new(1, -28 - SLOTCOL - 10, 1, -HEADER - 36)
	inner.BackgroundTransparency = 1
	inner.ZIndex = 21
	inner.Parent = window
	studs(inner, 21, 18, 0.6)

	-- slots: só indicadores (equipar/tirar continua nos botões da lista); quadrados pela altura da coluna
	local slotCol = Instance.new("Frame")
	slotCol.Name = "Slots"
	slotCol.BackgroundTransparency = 1
	slotCol.AnchorPoint = Vector2.new(1, 0)
	slotCol.Position = UDim2.new(1, -14, 0, HEADER + 22)
	slotCol.Size = UDim2.new(0, SLOTCOL, 1, -HEADER - 36)
	slotCol.ZIndex = 21
	slotCol.Parent = window
	local slotLayout = Instance.new("UIListLayout")
	slotLayout.Padding = UDim.new(0, 12)
	slotLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	slotLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
	slotLayout.Parent = slotCol
	local slotViews: {
		{
			Base: ImageLabel,
			Icon: ImageLabel,
			Lock: ImageLabel,
			PriceBack: Frame,
			Caption: TextLabel,
			Hit: TextButton,
			Id: string?,
		}
	} =
		{}
	for i = 1, cfg.MaxSlots do
		local base = image(`Slot{i}`, art.SlotEmpty, UDim2.new(1, 0, 1 / cfg.MaxSlots, -8), 22)
		base.LayoutOrder = i
		base.ScaleType = Enum.ScaleType.Fit
		local square = Instance.new("UIAspectRatioConstraint")
		square.DominantAxis = Enum.DominantAxis.Height
		square.Parent = base
		base.Parent = slotCol
		local icon = image("Icon", "", UDim2.fromScale(0.6, 0.6), 23)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.42)
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Parent = base
		local lock = image("Lock", art.SlotLock, UDim2.fromScale(0.5, 0.5), 23)
		lock.AnchorPoint = Vector2.new(0.5, 0.5)
		lock.Position = UDim2.fromScale(0.5, 0.42)
		lock.ScaleType = Enum.ScaleType.Fit
		lock.Parent = base
		local priceBack = Instance.new("Frame")
		priceBack.Name = "RobuxPriceBack"
		priceBack.BackgroundTransparency = 1
		priceBack.AnchorPoint = Vector2.new(0.5, 1)
		priceBack.Position = UDim2.fromScale(0.5, 0.94)
		priceBack.Size = UDim2.fromScale(0.9, 0.2)
		priceBack.ZIndex = 23
		priceBack.Visible = false
		Style.paint(priceBack, "green", 8, false)
		priceBack.Parent = base
		local caption = Style.heavy("Caption", `SLOT {i}`, 22)
		caption.AnchorPoint = Vector2.new(0.5, 1)
		caption.Position = UDim2.fromScale(0.5, 0.94)
		caption.Size = UDim2.fromScale(0.9, 0.2)
		caption.TextScaled = true
		caption.ZIndex = 24
		caption.Parent = base
		local hit = Instance.new("TextButton")
		hit.Name = "Hit"
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 25
		hit.Parent = base
		slotViews[i] = {
			Base = base,
			Icon = icon,
			Lock = lock,
			PriceBack = priceBack,
			Caption = caption,
			Hit = hit,
			Id = nil,
		}
	end
	local iconOf: { [string]: string } = {}
	for _, object in WindConfig.Objects do
		iconOf[object.Id] = object.Icon
	end

	-- barra de rolagem desenhada (sem esticar imagem): trilho azul-claro estreito + puxador arredondado
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = Color3.fromRGB(214, 244, 255)
	track.AnchorPoint = Vector2.new(1, 0)
	track.Position = UDim2.new(1, -10, 0, TABS + 12)
	track.Size = UDim2.new(0, 12, 1, -TABS - 24)
	track.ZIndex = 22
	corner(track, 6)
	stroke(track, navy, 2)
	track.Parent = inner
	local thumb = Instance.new("Frame")
	thumb.Name = "Thumb"
	thumb.BackgroundColor3 = Color3.fromRGB(36, 149, 232)
	thumb.AnchorPoint = Vector2.new(0.5, 0)
	thumb.ZIndex = 23
	corner(thumb, 4)
	stroke(thumb, navy, 2)
	thumb.Parent = track

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(10, TABS + 10)
	list.Size = UDim2.new(1, -18, 1, -TABS - 20) -- a barra cai no meio do trilho
	list.ScrollBarThickness = 0 -- a barra é o Track/Thumb acima
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 23
	list.Parent = inner
	local function placeThumb()
		local view, canvas = list.AbsoluteWindowSize.Y, list.AbsoluteCanvasSize.Y
		local frac = if canvas > 0 then math.clamp(view / canvas, 0.15, 1) else 1
		local room = math.max(canvas - view, 1)
		local t = math.clamp(list.CanvasPosition.Y / room, 0, 1)
		thumb.Size = UDim2.new(0, 6, frac, -6)
		thumb.Position = UDim2.new(0.5, 0, (1 - frac) * t, 3)
		track.Visible = frac < 1 and list.Visible
	end
	for _, prop in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize", "Visible" } do
		list:GetPropertyChangedSignal(prop):Connect(placeThumb)
	end
	task.defer(placeThumb)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local asking = false
	local upgrades: { [string]: Wind.Owned } = {}
	local refresh: () -> () = function() end
	local function ask(name: string, id: string)
		if asking then
			return
		end
		asking = true
		local data = HttpService:JSONDecode((localPlayer:GetAttribute("Wind") :: string?) or "{}")
		local unequip = table.find(data.Equipped or {}, id) ~= nil
		local ok, success, reason, upgraded = pcall(function()
			return Remotes.func(name):InvokeServer(id)
		end)
		asking = false
		if ok and success then -- som só com o servidor confirmando
			if name == Remotes.Names.Functions.WindStar then
				local receipt = ObjectDisplay.upgradeReceipt(upgraded)
				if receipt then
					upgrades[id] = receipt
					refresh()
					local object = objectOf(id)
					if object then
						InterfaceController.toast(`{object.Name} UPGRADED: {receipt.Stars} STARS`, nil, true)
					end
				end
				localPlayer:SetAttribute("TutorialGearsUpgraded", true)
			end
			if name == Remotes.Names.Functions.WindEquip then
				Feedback.play("Equip", { NoNumber = true, Pitch = if unequip then 0.75 else 1 })
			else
				Feedback.play("Reward", { NoNumber = true })
			end
		elseif ok and type(reason) == "string" then
			InterfaceController.toast(string.upper(reason))
		else
			Feedback.play("Denied", { NoNumber = true })
		end
	end

	-- Abas INVENTORY / CRATES e a aba das caixas de Scrap (08/12): cada objeto da cidade sai de uma caixa.
	local crateOf: { [string]: string } = {}
	for _, crateDef in cfg.Crates do
		for _, item in crateDef.Items do
			crateOf[item.Id] = crateDef.Id
		end
	end
	local crateButtons: { { Button: ImageButton, Cost: number, Open: boolean } } = {}
	local shownNewest = 0
	local focusNewest: () -> () = function() end
	local cardStep = 0 -- largura de um cartão + espaço (applyLayout): quanto rolar para chegar na caixa nova

	local cratesPane = Instance.new("ScrollingFrame")
	cratesPane.Name = "Crates"
	cratesPane.BackgroundTransparency = 1
	cratesPane.BorderSizePixel = 0
	cratesPane.ScrollBarThickness = 0
	cratesPane.ScrollingDirection = Enum.ScrollingDirection.X
	cratesPane.CanvasSize = UDim2.new()
	cratesPane.Position = UDim2.fromOffset(10, TABS + 10)
	cratesPane.Size = UDim2.new(1, -20, 1, -TABS - 20)
	cratesPane.Visible = false
	cratesPane.ZIndex = 23
	cratesPane.Parent = inner
	local cratesLayout = Instance.new("UIListLayout")
	cratesLayout.FillDirection = Enum.FillDirection.Horizontal
	cratesLayout.Padding = UDim.new(0, 10)
	cratesLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cratesLayout.Parent = cratesPane

	local tabButtons: { [string]: { Button: ImageButton } } = {}
	local tabHits: { ImageButton } = {}
	local function setTab(name: string)
		list.Visible = name == "inventory"
		cratesPane.Visible = name == "crates"
		if name == "crates" then
			task.defer(focusNewest)
		end
		for tabName, tab in tabButtons do
			tab.Button.Image = if tabName == name then art.ButtonBase else art.Other
		end
	end
	for index, tabName in { "inventory", "crates" } do
		local hit, hitText = Style.artButton("Tab", art.Other, string.upper(tabName), UDim2.fromOffset(230, 46), 26)
		hitText.ZIndex = 25
		hit.AnchorPoint = Vector2.new(0, 0)
		hit.Position = UDim2.fromOffset(12 + (index - 1) * 242, 6)
		hit.ZIndex = 24
		hit.Parent = inner
		tabButtons[tabName] = { Button = hit }
		tabHits[index] = hit
		hit.Activated:Connect(function()
			setTab(tabName)
		end)
	end
	-- Animação de abrir: a caixa balança, estoura e os objetos sorteados aparecem (cobre a janela até o OK).
	local overlay = Instance.new("Frame")
	overlay.Name = "Opening"
	overlay.BackgroundColor3 = Color3.fromRGB(8, 16, 40)
	overlay.BackgroundTransparency = 0.18
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.Active = true
	overlay.ClipsDescendants = true -- brilho e confete nunca passam da janela
	overlay.Visible = false
	overlay.ZIndex = 40
	corner(overlay, 26)
	overlay.Parent = window
	local compact = false -- tela estreita: janela encolhida, abertura em linhas (applyLayout mais abaixo)
	local opening = false
	local cratePending = false -- independent of gear upgrades / equipping
	local animating = false -- true somente depois da compra confirmada e antes do resumo
	local gen = 0 -- geração da apresentação; fechar a janela invalida a que estava rodando
	local RESULT_TEXT = { new = "NEW!", star = "STAR UP!", piece = "+1 PIECE", scrap = "MAX", max = "MAX" }
	local RESULT_COLOR = { new = "#7CFF6B", star = "#FFD23C", piece = "#FFFFFF", scrap = "#9FE8FF", max = "#9FE8FF" }
	-- "scrap" = já no 5★ e o servidor creditou Scrap (mostra o valor creditado); "max" = no 5★ sem crédito (nunca "+1 PIECE").
	local function resultText(result: any): string
		if result.Result == "scrap" then
			return `MAX +{result.Scrap} SCRAP`
		end
		return RESULT_TEXT[result.Result] or "MAX"
	end

	-- Tier da raridade: quanto maior, mais raios, confete e tremida na revelação.
	local RARITY_TIER =
		{ Common = 1, Uncommon = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Event = 4, Exclusive = 4 }
	local skipped = false -- PULAR: cancela o resto da cena e mostra o resumo
	local OPEN_BOX = WindConfig.Opening
	local skipButton = Instance.new("TextButton")
	skipButton.Name = "Skip"
	skipButton.AutoButtonColor = false
	skipButton.AnchorPoint = Vector2.new(0.5, 0)
	skipButton.Position = UDim2.new(0.5, 0, 0.45, math.ceil(OPEN_BOX.BoxSize * 0.59) + 6)
	skipButton.Size = UDim2.fromOffset(180, 52)
	skipButton.Text = ""
	skipButton.BackgroundTransparency = 1
	skipButton.ZIndex = 48
	skipButton.Visible = false
	local skipLabel = Style.heavy("Label", "Click to skip", 20)
	skipLabel.Size = UDim2.fromScale(1, 1)
	skipLabel.ZIndex = 49
	skipLabel.Parent = skipButton
	skipButton.Parent = overlay
	skipButton.Activated:Connect(function()
		if animating then
			skipped = true
		end
	end)
	overlay.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if animating and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			skipped = true
		end
	end)
	local function cancelOpening()
		if not opening then
			return
		end
		gen += 1
		overlay.Visible = false
		skipButton.Visible = false
		opening = false
		animating = false
	end
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Visible then
			cancelOpening()
		end
	end)
	local function hideObjects()
		cancelOpening() -- invalida no início do fechamento, antes da animação do painel
		panel.Hide()
	end

	-- Confete: quadradinhos que saem de um ponto, giram, caem e somem (ficam atrás dos cartões).
	local function burst(at: UDim2, color: Color3, amount: number, reach: number)
		for _ = 1, amount do
			local bit = Instance.new("Frame")
			bit.Name = "Bit"
			bit.AnchorPoint = Vector2.new(0.5, 0.5)
			bit.Position = at
			-- fwjelaa-ignore: paid-random-no-policy (math.random só para confete; sorteio das caixas é do servidor, em Scrap)
			bit.Size = UDim2.fromOffset(math.random(6, 12), math.random(6, 12))
			bit.BackgroundColor3 = if math.random() < 0.5
				then color
				else Color3.new(1, 1, 1):Lerp(color, math.random() * 0.5)
			bit.BorderSizePixel = 0
			bit.Rotation = math.random(0, 90)
			bit.ZIndex = 42
			bit.Parent = overlay
			local angle = math.random() * math.pi * 2
			local dist = reach * (0.5 + math.random() * 0.5)
			local fly = TweenService:Create(
				bit,
				TweenInfo.new(0.7 + math.random() * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{
					Position = UDim2.new(
						at.X.Scale,
						at.X.Offset + math.cos(angle) * dist,
						at.Y.Scale,
						at.Y.Offset + math.sin(angle) * dist + 40
					),
					Rotation = bit.Rotation + math.random(-270, 270),
					BackgroundTransparency = 1,
				}
			)
			fly.Completed:Once(function()
				bit:Destroy()
			end)
			fly:Play()
		end
	end

	-- Brilho atrás do item: círculo suave + raios girando, na cor da raridade.
	local function glow(at: UDim2, color: Color3, tier: number, diameter: number)
		local halo = Instance.new("Frame")
		halo.Name = "Halo"
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = at
		halo.Size = UDim2.fromOffset(diameter * 0.6, diameter * 0.6)
		halo.BackgroundColor3 = color
		halo.BackgroundTransparency = 0.86 - tier * 0.06
		halo.ZIndex = 41
		corner(halo, 999)
		halo.Parent = overlay
		TweenService:Create(
			halo,
			TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(diameter, diameter) }
		):Play()
		local rays = Instance.new("Frame")
		rays.Name = "Rays"
		rays.AnchorPoint = Vector2.new(0.5, 0.5)
		rays.Position = at
		rays.Size = UDim2.fromOffset(diameter, diameter)
		rays.BackgroundTransparency = 1
		rays.ZIndex = 41
		rays.Parent = overlay
		for i = 1, 2 + tier * 2 do
			local bar = Instance.new("Frame")
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.fromScale(0.5, 0.5)
			bar.Size = UDim2.new(1, 0, 0, 12 + tier * 2)
			bar.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35)
			bar.BorderSizePixel = 0
			bar.Rotation = (i - 1) * 180 / (2 + tier * 2)
			bar.ZIndex = 41
			local fade = Instance.new("UIGradient")
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.15),
				NumberSequenceKeypoint.new(1, 1),
			})
			fade.Parent = bar
			bar.Parent = rays
		end
		TweenService:Create(rays, TweenInfo.new(24, Enum.EasingStyle.Linear), { Rotation = 360 }):Play()
	end

	-- Abertura em linha do tempo absoluta (os.clock): a caixa pousa, balança, comprime, abre e os prêmios
	-- aparecem todos juntos (80-100 ms de diferença). PULAR cancela o resto e mostra o resumo na hora.
	local function ease(a: number): number
		return 1 - (1 - a) * (1 - a)
	end
	local function lerp(a: number, b: number, t: number): number
		return a + (b - a) * t
	end

	-- Marca do resultado (documento, seção 7): NEW! a silhueta ganha cor e o selo assenta; STAR UP! o objeto sobe em
	-- espiral e uma estrela encaixa; +1 PIECE uma peça encaixa. Sem número: o servidor só confirma o tipo do resultado.
	local function decorate(
		card: Frame,
		icon: ImageLabel,
		kind: string,
		rows: boolean,
		instant: boolean,
		tint: Color3,
		objectId: string
	)
		local badgeAt = if rows then UDim2.new(0, 62, 0.5, -20) else UDim2.new(0.5, 58, 0, 22)
		local pieceAt = if rows then UDim2.new(0, 62, 0.5, 20) else UDim2.new(0.5, 58, 0, 112)
		local function mark(name: string, image_: string, color: Color3, at: UDim2): ImageLabel
			local m = image(name, image_, UDim2.fromOffset(if instant then 26 else 0, if instant then 26 else 0), 46)
			m.AnchorPoint = Vector2.new(0.5, 0.5)
			m.Position = at
			m.ImageColor3 = color
			m.Parent = card
			return m
		end
		local function pop(m: ImageLabel, delay: number)
			TweenService:Create(
				m,
				TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay),
				{ Size = UDim2.fromOffset(26, 26), Rotation = 0 }
			):Play()
		end
		if kind == "new" then
			local badge = mark("Discovered", UiConfig.Icons.Star, Color3.fromHex("7CFF6B"), badgeAt)
			if instant then
				return
			end
			icon.ImageColor3 = Color3.new(0.06, 0.08, 0.16) -- silhueta escura
			TweenService:Create(icon, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { ImageColor3 = Color3.new(1, 1, 1) })
				:Play()
			pop(badge, 0.22)
		elseif kind == "star" then
			local badge = mark("StarUp", UiConfig.Icons.Star, Color3.fromHex("FFD23C"), badgeAt)
			if instant then
				return
			end
			badge.Rotation = -180
			local rise = if rows then 12 else 46
			local home = icon.Position
			TweenService:Create(icon, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(home.X.Scale, home.X.Offset + 10, home.Y.Scale, home.Y.Offset - rise),
				Rotation = 200,
			}):Play()
			task.delay(0.2, function() -- ápice: inverte e volta girando para o lugar
				if icon.Parent then
					TweenService:Create(
						icon,
						TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ Position = home, Rotation = 360 }
					):Play()
				end
			end)
			pop(badge, 0.3) -- a estrela encaixa quando o objeto volta
		elseif kind == "piece" then
			local pieceTint = tint -- cor da caixa de onde o objeto sai (a da raridade é branca nos comuns)
			for _, def in cfg.Crates do
				for _, item in def.Items do
					if item.Id == objectId then
						pieceTint = rgb(def.Color)
					end
				end
			end
			local piece = mark("Piece", UiConfig.Icons.Star, pieceTint, pieceAt)
			piece.Image = ""
			piece.BackgroundTransparency = 0
			piece.BackgroundColor3 = pieceTint
			corner(piece, 5)
			if instant then
				return
			end
			piece.Position = UDim2.new(pieceAt.X.Scale, pieceAt.X.Offset + 50, pieceAt.Y.Scale, pieceAt.Y.Offset - 50)
			piece.Rotation = 40
			TweenService
				:Create(piece, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.15), {
					Size = UDim2.fromOffset(22, 22),
					Position = pieceAt,
					Rotation = 0,
				})
				:Play()
			local size = icon.Size
			TweenService:Create(
				icon,
				TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true, 0.38),
				{ Size = UDim2.fromOffset(size.X.Offset * 1.08, size.Y.Offset * 1.08) }
			):Play()
		end
	end

	-- Cartão de resultado: instantâneo (resumo do pular) ou com entrada elástica.
	local function placeCard(i: number, count: number, result: any, instant: boolean): number
		local object = Wind.find(cfg, result.Id) :: any
		if not object then
			return 0
		end
		local tier = RARITY_TIER[object.Rarity] or 1
		local tint = rgb(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 })
		local rows = compact and count > 1 -- estreito com vários prêmios: uma linha compacta por objeto
		local cardSize = if rows then UDim2.fromOffset(440, 66) else UDim2.fromOffset(200, 230)
		local spot = if rows
			then UDim2.new(0.5, 0, 0, 14 + 33 + (i - 1) * 74)
			else UDim2.fromScale(0.5 + (i - (count + 1) / 2) * 0.27, 0.4)
		glow(spot, tint, tier, if rows then 130 elseif count > 1 then 280 else 380)
		local card = Instance.new("Frame")
		card.Name = "Reveal"
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = if instant then spot else UDim2.new(spot.X.Scale, 0, spot.Y.Scale, spot.Y.Offset + 50)
		card.Size = if instant then cardSize else UDim2.fromOffset(0, 0)
		card.ZIndex = 43
		Style.paint(card, "navy", 18)
		stroke(card, tint, 2 + tier)
		card.Parent = overlay
		local icon =
			image("Icon", object.Icon, if rows then UDim2.fromOffset(54, 54) else UDim2.fromOffset(130, 130), 44)
		icon.AnchorPoint = if rows then Vector2.new(0, 0.5) else Vector2.new(0.5, 0)
		icon.Position = if rows then UDim2.new(0, 10, 0.5, 0) else UDim2.new(0.5, 0, 0, 14)
		icon.Parent = card
		local name = Style.heavy("Name", string.upper(object.Name), if rows then 22 else 26)
		name.AnchorPoint = if rows then Vector2.zero else Vector2.new(0.5, 0)
		name.Position = if rows then UDim2.fromOffset(76, 6) else UDim2.new(0.5, 0, 0, 150)
		name.Size = if rows then UDim2.new(1, -86, 0, 28) else UDim2.new(1, -10, 0, 30)
		if rows then
			name.TextXAlignment = Enum.TextXAlignment.Left
		end
		name.TextScaled = true
		local nameLimit = name:FindFirstChildOfClass("UITextSizeConstraint")
		if nameLimit then
			nameLimit.MaxTextSize = if rows then 22 else 26
		end
		name.ZIndex = 44
		name.Parent = card
		local tag = Style.heavy(
			"Tag",
			`<font color="{RESULT_COLOR[result.Result] or "#9FE8FF"}">{resultText(result)}</font>`,
			if rows then 22 else 26
		)
		tag.RichText = true
		tag.AnchorPoint = if rows then Vector2.zero else Vector2.new(0.5, 0)
		tag.Position = if rows then UDim2.fromOffset(76, 34) else UDim2.new(0.5, 0, 0, 184)
		tag.Size = if rows then UDim2.new(1, -86, 0, 26) else UDim2.new(1, -10, 0, 30)
		if rows then
			tag.TextXAlignment = Enum.TextXAlignment.Left
		end
		tag.TextScaled = true
		local tagLimit = tag:FindFirstChildOfClass("UITextSizeConstraint")
		if tagLimit then
			tagLimit.MaxTextSize = if rows then 22 else 26
		end
		tag.ZIndex = 44
		tag.Parent = card
		decorate(card, icon, result.Result, rows, instant, tint, result.Id)
		if not instant then
			Feedback.play(if tier >= 3 then "CrateRare" else "CrateReveal", { NoNumber = true })
			burst(spot, tint, 4 + tier * 6, 130 + tier * 25)
			TweenService:Create(
				card,
				TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Size = cardSize, Position = spot }
			):Play()
		end
		return tier
	end

	-- Dicas opcionais no próprio contexto, uma vez por passo, apenas no primeiro desbloqueio.
	local taught = {}
	local function teachObjects()
		local rebirths = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
		if rebirths ~= cfg.UnlockRebirths then
			return
		end
		local blob = localPlayer:GetAttribute("Wind")
		if type(blob) ~= "string" then
			return
		end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, blob)
		if not ok or type(data) ~= "table" then
			return
		end
		local restricted = localPlayer:GetAttribute("PaidRandomRestricted") ~= false
		local crate = Tutorial.affordableCrate(
			cfg,
			rebirths,
			(localPlayer:GetAttribute("Scrap") :: number?) or 0,
			data.Legacy == true,
			restricted
		)
		local tip = Tutorial.objectTip(
			true,
			type(data.Equipped) == "table" and #data.Equipped > 0,
			type(data.Owned) == "table" and next(data.Owned) ~= nil,
			restricted,
			crate ~= nil
		)
		if tip == nil or taught[tip] then
			return
		end
		taught[tip] = true
		local text = if tip == "equip"
			then TutorialConfig.Text.Equip
			elseif tip == "crate" then TutorialConfig.Text.Crate
			else TutorialConfig.Text.Scrap
		InterfaceController.toast(text, nil, true)
	end

	local function playOpening(crateDef: any, results: { { Id: string, Result: string } }, box: ImageLabel)
		gen += 1
		local mine = gen
		local alive = function()
			return mine == gen and not skipped
		end
		local t0 = os.clock()
		local base = OPEN_BOX.BoxSize
		local theme = CrateFx.theme(crateDef.Id)
		local stage = Menu.frame(overlay, 0, 0, base * 1.45, base * 1.45)
		stage.Name = "OpeningCrateFx"
		stage.AnchorPoint = Vector2.new(0.5, 0.5)
		stage.Position = UDim2.fromScale(0.5, 0.45)
		stage.ZIndex = 41
		local effect = CrateFx.build(stage, theme, 41)
		local pose = RunService.Heartbeat:Connect(function()
			local e = os.clock() - t0
			stage.Visible = e < 0.85
			CrateFx.pose(effect, nil, e, GuiService.ReducedMotionEnabled)
			local w, h, rot, fade = base, base, 0, 0
			if e < 0.14 then
				local s = lerp(0.55, 1.06, ease(e / 0.14))
				w, h = base * s, base * s
			elseif e < 0.37 then
				local a = (e - 0.14) / 0.23
				local k = math.sin(a * math.pi)
				w, h, rot = base * (1 + 0.05 * k), base * (1 - 0.07 * k), -6 * k
			elseif e < 0.61 then
				local a = (e - 0.37) / 0.24
				rot = 9 * math.sin(a * math.pi * 2) * (1 - a * 0.4)
			elseif e < 0.70 then
				local a = ease((e - 0.61) / 0.09)
				w, h = base * lerp(1, 0.94, a), base * lerp(1, 0.9, a)
			elseif e < 0.85 then
				local a = (e - 0.70) / 0.15
				w, h, fade = base * lerp(0.94, 1.18, ease(a)), base * lerp(0.9, 1.18, ease(a)), a * a
			else
				fade = 1
			end
			box.Size = UDim2.fromOffset(w, h)
			box.Rotation = rot
			box.ImageTransparency = fade
		end)
		local function untilTime(e: number): boolean
			while alive() and os.clock() - t0 < e do
				RunService.Heartbeat:Wait()
			end
			return alive()
		end
		local tint = theme.Tint
		local count = #results
		local maxTier = 1
		local placed = 0
		-- Gesto da caixa (igual em todos os resultados dela, não promete prêmio): Neighborhood levanta a bandeirinha,
		-- Public Works sopra duas rajadas, Airport traça uma faixa de vento que curva para cima.
		local gestureFx: { GuiObject } = {}
		local gesture = OPEN_BOX.Gestures[crateDef.Id]
		local function fxFrame(color: Color3, size: UDim2, at: UDim2, radius: number?): Frame
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.BackgroundColor3 = color
			f.BorderSizePixel = 0
			f.Size = size
			f.Position = at
			f.ZIndex = 41
			corner(f, radius or 999)
			f.Parent = overlay
			table.insert(gestureFx, f)
			return f
		end
		local boxAt = UDim2.fromScale(0.5, 0.45)
		local function around(dx: number, dy: number): UDim2
			return UDim2.new(boxAt.X.Scale, dx, boxAt.Y.Scale, dy)
		end
		local flag: Frame? = nil
		local band: Frame? = nil
		local function gestureStart() -- no pouso
			if gesture == "Flag" then
				local f =
					fxFrame(Color3.fromRGB(230, 50, 50), UDim2.fromOffset(26, 0), around(base * 0.3, -base * 0.4), 4)
				f.AnchorPoint = Vector2.new(0, 1)
				flag = f
				TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(26, 30),
				}):Play()
			elseif gesture == "Wind" then
				local b =
					fxFrame(Color3.fromRGB(235, 250, 255), UDim2.fromOffset(base * 1.2, 8), around(0, -base * 0.12))
				b.BackgroundTransparency = 1
				band = b
				TweenService:Create(b, TweenInfo.new(0.2), { BackgroundTransparency = 0.35 }):Play()
			end
		end
		local function gestureOpen() -- na abertura
			if gesture == "Flag" and flag then
				local f = flag
				TweenService:Create(f, TweenInfo.new(0.06), { Rotation = 14 }):Play()
				task.delay(0.06, function() -- treme uma vez
					if f.Parent then
						TweenService:Create(f, TweenInfo.new(0.12, Enum.EasingStyle.Bounce), { Rotation = 0 }):Play()
					end
				end)
			elseif gesture == "Puffs" then
				for _, side in { -1, 1 } do
					local p =
						fxFrame(Color3.fromRGB(235, 250, 255), UDim2.fromOffset(18, 10), around(side * base * 0.35, 0))
					TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Position = around(side * base * 0.95, -base * 0.05),
						Size = UDim2.fromOffset(60, 14),
						BackgroundTransparency = 1,
					}):Play()
				end
			elseif gesture == "Wind" and band then
				TweenService:Create(band, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = around(base * 0.4, -base * 0.75),
					Rotation = -38,
					BackgroundTransparency = 1,
				}):Play()
			end
		end
		local function finish()
			pose:Disconnect()
			stage:Destroy()
			for _, f in gestureFx do
				f:Destroy()
			end
			box:Destroy()
			if mine ~= gen then
				return
			end
			for i = placed + 1, count do
				maxTier = math.max(maxTier, placeCard(i, count, results[i], true))
			end
			animating = false
			skipButton.Visible = false
			local okHit, okText = Style.artButton(
				"Ok",
				art.Buy,
				"OK",
				UDim2.fromOffset(220, if compact then WindConfig.Compact.BuyH else 66),
				34
			)
			okHit.AnchorPoint = Vector2.new(0.5, 1)
			okHit.Position = UDim2.new(0.5, 0, 1, if compact then -8 else -24)
			okHit.ZIndex = 46
			okText.ZIndex = 47
			okHit.Parent = overlay
			okHit.Activated:Once(function()
				if mine == gen then
					overlay.Visible = false
					opening = false
					teachObjects()
				end
			end)
		end

		if untilTime(OPEN_BOX.LandAt) then
			Feedback.play("CrateTick", { NoNumber = true, Pitch = 0.8 }) -- batida seca no pouso
			gestureStart()
		end
		if untilTime(OPEN_BOX.RockAt) then
			Feedback.play("CrateTick", { NoNumber = true, Pitch = 1.05 })
		end
		if untilTime(OPEN_BOX.RockAt + 0.12) then
			Feedback.play("CrateTick", { NoNumber = true, Pitch = 1.2 })
		end
		if untilTime(OPEN_BOX.OpenAt) then -- um impacto só: anel de vento + clarão curto
			Feedback.shake(0.5, 0.25)
			gestureOpen()
			local ring = Instance.new("Frame")
			ring.Name = "WindRing"
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.fromScale(0.5, 0.45)
			ring.Size = UDim2.fromOffset(base * 0.7, base * 0.28)
			ring.BackgroundTransparency = 1
			ring.ZIndex = 41
			corner(ring, 999)
			local ringStroke = stroke(ring, tint:Lerp(Color3.new(1, 1, 1), 0.4), 8)
			ring.Parent = overlay
			local grow = TweenService:Create(
				ring,
				TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = UDim2.fromOffset(base * 2.2, base * 0.9) }
			)
			grow:Play()
			TweenService:Create(ringStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			local flash = Instance.new("Frame")
			flash.BackgroundColor3 = tint:Lerp(Color3.new(1, 1, 1), 0.55)
			flash.BackgroundTransparency = 0.74
			flash.Size = UDim2.fromScale(1, 1)
			flash.ZIndex = 45
			corner(flash, 26)
			flash.Parent = overlay
			local fade = TweenService:Create(flash, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
			fade.Completed:Once(function()
				flash:Destroy()
			end)
			fade:Play()
		end
		local revealAt = OPEN_BOX.RevealAt
		if untilTime(revealAt) then
			Feedback.shake(0.45, 0.25) -- uma batida forte por lote
		end
		for i, result in results do
			if not untilTime(revealAt + (i - 1) * OPEN_BOX.Stagger) then
				break
			end
			placed = i
			maxTier = math.max(maxTier, placeCard(i, count, result, false))
		end
		untilTime(revealAt + (count - 1) * OPEN_BOX.Stagger + OPEN_BOX.SettleTime)
		finish()
	end

	-- não olhar gui.Enabled: a janela mora na "Menus" e o foco (Menu.focus) desliga a WindObjects enquanto ela está aberta
	local function openCrate(crateId: string, amount: number)
		if opening or not panel.IsOpen() or not cratesPane.Visible then
			return
		end
		if cratePending then
			InterfaceController.toast("CHECKING LAST CRATE PURCHASE", nil, true)
			return
		end
		local crateDef: any
		for _, def in cfg.Crates do
			if def.Id == crateId then
				crateDef = def
			end
		end
		if not crateDef then
			return
		end
		-- Attributes drive the hint. Only WindCrate decides payment; a stale balance cannot block it.
		if localPlayer:GetAttribute("PaidRandomRestricted") == true then
			InterfaceController.toast("CRATES ARE NOT AVAILABLE FOR YOU")
			return
		end
		-- The opening animation and skip button stay hidden until the server confirms.
		gen += 1
		opening = true
		cratePending = true
		animating = false
		overlay.Visible = false
		skipButton.Visible = false
		local pending = gen
		local finished, ok, success, payload = false, false, false, nil
		task.spawn(function()
			ok, success, payload = pcall(function()
				return Remotes.func(Remotes.Names.Functions.WindCrate):InvokeServer(crateId, amount)
			end)
			finished = true
			cratePending = false
		end)
		-- sem resposta no prazo: devolve o controle (sem reenviar: o servidor pode ter cobrado; o inventário sincroniza)
		local started = os.clock()
		while not finished and os.clock() - started < OPEN_BOX.RequestTimeout do
			task.wait(0.05)
		end
		if pending ~= gen or not window.Visible or not panel.IsOpen() or not cratesPane.Visible then
			cancelOpening()
			return -- janela fechada durante a espera: inventário sincroniza sem ressuscitar a animação
		end
		if not finished then
			InterfaceController.toast("NO ANSWER - CHECK YOUR OBJECTS")
			overlay.Visible = false
			opening = false
			animating = false
			return
		end
		if not ok or not success then
			if ok and type(payload) == "string" then
				InterfaceController.toast(string.upper(payload))
			else
				InterfaceController.toast("COULD NOT OPEN CRATE")
			end
			overlay.Visible = false
			opening = false
			animating = false
			return
		end
		if type(payload) ~= "table" or #payload == 0 then
			opening = false
			return
		end
		for _, child in overlay:GetChildren() do
			if child ~= skipButton then
				child:Destroy()
			end
		end
		skipped = false
		animating = true
		local box = image("Box", crateDef.Icon, UDim2.fromOffset(OPEN_BOX.BoxSize * 0.9, OPEN_BOX.BoxSize * 0.9), 42)
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Position = UDim2.fromScale(0.5, 0.45)
		box.Parent = overlay
		overlay.Visible = true
		skipButton.Visible = true
		task.spawn(playOpening, crateDef, payload, box)
	end

	type CrateView = {
		Card: Frame,
		Header: Frame,
		Hero: Frame,
		Fx: CrateFx.Rig,
		Icon: ImageLabel,
		Odds: TextLabel,
		Lock: TextLabel,
		Chips: { { Chip: Frame, Icon: ImageLabel, Text: TextLabel, Rarity: TextLabel } },
		Buys: { ImageButton },
	}
	local crateViews: { CrateView } = {}
	for index, crateDef in cfg.Crates do
		local view: CrateView = {} :: any
		view.Chips, view.Buys = {}, {}
		local card = Instance.new("Frame")
		card.Name = crateDef.Id
		card.LayoutOrder = index
		card.Size = UDim2.new(0, WindConfig.Compact.CardWide, 1, 0)
		card.ZIndex = 24
		Style.paint(card, "navy", 18)
		card.Parent = cratesPane
		view.Card = card
		local theme = CrateFx.theme(crateDef.Id)
		local plate = Style.block("CrateHeader", theme.Header, UDim2.new(1, -14, 0, 40), 25, 12)
		plate.Position = UDim2.fromOffset(7, 5)
		plate.Parent = card
		view.Header = plate
		local badge = image("Badge", crateDef.Icon, UDim2.fromOffset(32, 32), 26)
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Position = UDim2.new(0, 7, 0.5, -2)
		badge.Parent = plate
		local cardName = Style.heavy("Name", crateDef.Name, 20)
		cardName.Position = UDim2.fromOffset(43, 0)
		cardName.Size = UDim2.new(1, -51, 1, -4)
		cardName.ZIndex = 26
		cardName.Parent = plate
		local hero = Menu.frame(card, 0, 0, 138, 132)
		hero.Name = "CrateHero"
		hero.ZIndex = 25
		view.Hero = hero
		view.Fx = CrateFx.build(hero, theme, 25)
		local crateIcon = image("Icon", crateDef.Icon, UDim2.fromScale(0.94, 0.94), 27)
		crateIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		crateIcon.Position = UDim2.fromScale(0.5, 0.46)
		crateIcon.Parent = hero
		view.Icon = crateIcon
		CrateFx.pose(view.Fx, crateIcon, 0, true)
		-- chances (ODDS, exigência de item pago aleatório): um quadradinho por objeto com o ícone e a % real
		local percents: { [string]: number } = {}
		for _, odd in Wind.crateOdds(crateDef :: any) do
			percents[odd.Id] = odd.Percent
		end
		local oddsTitle = Style.label("Odds", "DROP ODDS", 18)
		oddsTitle.AnchorPoint = Vector2.new(0.5, 0)
		oddsTitle.Position = UDim2.new(0.5, 0, 0, 268)
		oddsTitle.Size = UDim2.new(1, -16, 0, 22)
		oddsTitle.TextColor3 = Color3.fromRGB(228, 244, 255)
		oddsTitle.ZIndex = 26
		oddsTitle.Parent = card
		view.Odds = oddsTitle
		for i, item in crateDef.Items do
			local object = Wind.find(cfg, item.Id) :: any
			local chip = Instance.new("Frame")
			chip.Name = item.Id
			chip.AnchorPoint = Vector2.new(0.5, 0)
			chip.Position = UDim2.new(0.5, (i - 2) * 68, 0, 184)
			chip.Size = UDim2.fromOffset(62, 82)
			chip.ZIndex = 25
			local tint = rgb(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 })
			chip.BackgroundColor3 = Color3.fromRGB(13, 24, 50):Lerp(tint, 0.17)
			corner(chip, 9)
			stroke(chip, tint, 1.5).Transparency = 0.26
			chip.Parent = card
			-- raridade (cor e nome) fica separada da chance: a % de baixo é a chance NESTA caixa, não a raridade
			local rarityText = Style.label("Rarity", object.Rarity, 12)
			rarityText.AnchorPoint = Vector2.new(0.5, 0)
			rarityText.Position = UDim2.new(0.5, 0, 0, 3)
			rarityText.Size = UDim2.new(1, -4, 0, 15)
			rarityText.TextColor3 = Color3.new(1, 1, 1):Lerp(tint, 0.68)
			rarityText.ZIndex = 26
			rarityText.Parent = chip
			local chipIcon = image("Icon", object.Icon, UDim2.fromOffset(48, 48), 27)
			chipIcon.AnchorPoint = Vector2.new(0.5, 0)
			chipIcon.Position = UDim2.new(0.5, 0, 0, 19)
			chipIcon.Parent = chip
			local pct = percents[item.Id] or 0
			local pctText = string.format("%.1f", pct):gsub("%.0$", "")
			local chipText = Style.heavy("Chance", `{pctText}%`, 22)
			chipText.AnchorPoint = Vector2.new(0.5, 1)
			chipText.Position = UDim2.new(0.5, 0, 1, -3)
			chipText.Size = UDim2.new(1, -6, 0, 20)
			chipText.BackgroundColor3 = Color3.fromRGB(9, 17, 38)
			chipText.BackgroundTransparency = 0.15
			corner(chipText, 6)
			chipText.ZIndex = 28
			chipText.Parent = chip
			table.insert(view.Chips, { Chip = chip, Icon = chipIcon, Text = chipText, Rarity = rarityText })
		end
		local lockText = Style.heavy("Lock", `UNLOCKS AT REBIRTH {crateDef.Rebirth}`, 20)
		lockText.AnchorPoint = Vector2.new(0.5, 1)
		lockText.Position = UDim2.new(0.5, 0, 1, -12)
		lockText.Size = UDim2.new(1, -16, 0, 40)
		lockText.TextScaled = true
		lockText.TextColor3 = Color3.fromRGB(255, 214, 120)
		lockText.Visible = false
		lockText.ZIndex = 26
		lockText.Parent = card
		view.Lock = lockText
		for i, amount in { 1, cfg.BuyMany } do
			local cost = crateDef.Price * amount
			local buy, buyText = Style.artButton("Buy", art.Other, "BUY " .. amount, UDim2.new(0.5, -14, 0, 56), 24)
			buy.AnchorPoint = Vector2.new(if i == 1 then 0 else 1, 1)
			buy.Position = UDim2.new(if i == 1 then 0 else 1, if i == 1 then 8 else -8, 1, -8)
			buy.ZIndex = 25
			buyText.ZIndex = 26
			buyText.TextScaled = true
			buyText.Position = UDim2.fromOffset(0, 4)
			buyText.Size = UDim2.new(1, 0, 0, 20)
			buyText.TextXAlignment = Enum.TextXAlignment.Center
			local priceRow = Menu.frame(buy, 0, 24, 0, 24)
			priceRow.Name = "Price"
			priceRow.Size = UDim2.new(1, 0, 0, 24)
			priceRow.ZIndex = 26
			local priceLayout = Instance.new("UIListLayout")
			priceLayout.FillDirection = Enum.FillDirection.Horizontal
			priceLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			priceLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			priceLayout.SortOrder = Enum.SortOrder.LayoutOrder
			priceLayout.Padding = UDim.new(0, 5)
			priceLayout.Parent = priceRow
			local token = image("ScrapIcon", art.ScrapIcon, UDim2.fromOffset(26, 26), 27)
			token.Parent = priceRow
			local formatted = (tostring(cost):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
			local priceText = Style.heavy("ScrapCost", formatted, 18)
			priceText.Size = UDim2.fromOffset(0, 23)
			priceText.AutomaticSize = Enum.AutomaticSize.X
			priceText.LayoutOrder = 1
			priceText.ZIndex = 27
			priceText.Parent = priceRow
			buy.Parent = card
			table.insert(view.Buys, buy)
			table.insert(crateButtons, { Button = buy, Cost = cost, Open = false })
			buy.Activated:Connect(function()
				openCrate(crateDef.Id, amount)
			end)
		end
		table.insert(crateViews, view)
	end

	-- Tela estreita: a janela encolhe para a tela (escala fixa), cabeçalho e abas compactos, caixas em vitrine
	-- horizontal (a próxima caixa aparece pela borda), BUY com alvo >= 44 px. Largo: mesmas medidas de sempre.
	local K = WindConfig.Compact
	local function applyLayout(c: boolean, area: Vector2)
		compact = c
		window.Size = if c
			then UDim2.fromOffset(math.min(W, (area.X - 12) / K.Scale), math.min(H, (area.Y - 12) / K.Scale))
			else UDim2.fromOffset(W, H)
		local head = if c then K.Header else HEADER
		local top = if c then K.Tabs + 4 else TABS + 10 -- onde começam lista e caixas dentro de Inner
		header.Position = if c then UDim2.fromOffset(10, 8) else UDim2.fromOffset(14, 12)
		header.Size = UDim2.new(1, if c then -20 else -28, 0, head)
		local chestSize = if c then 44 else 78
		chest.Size = UDim2.fromOffset(chestSize, chestSize)
		chest.Position = UDim2.new(0, if c then 10 else 18, 0.5, 0)
		title.TextSize = if c then 30 else 44
		title.Position = UDim2.new(0, if c then 60 else 104, 0.5, 0)
		info.Position = UDim2.new(1, if c then -66 else -90, 0.5, 0)
		for _, child in info:GetChildren() do
			if child:IsA("TextLabel") then
				child.TextSize = if c then 18 else 24
			elseif child:IsA("ImageLabel") then
				child.Size = UDim2.fromOffset(if c then 28 else 36, if c then 28 else 36)
			end
		end
		closeHit.Size = UDim2.fromOffset(if c then 52 else 60, if c then 52 else 60)
		closeHit.Position = UDim2.new(1, if c then -6 else -14, 0.5, 0)
		inner.Position = if c then UDim2.fromOffset(10, 8 + head + 8) else UDim2.fromOffset(14, HEADER + 22)
		inner.Size = if c
			then UDim2.new(1, -20, 1, -(8 + head + 8) - 8)
			else UDim2.new(1, -28 - SLOTCOL - 10, 1, -HEADER - 36)
		slotCol.Visible = not c
		track.Position = UDim2.new(1, -10, 0, top + 2)
		track.Size = UDim2.new(0, 12, 1, -top - 14)
		list.Position = UDim2.fromOffset(10, top)
		list.Size = UDim2.new(1, -18, 1, -top - 10)
		cratesPane.Position = UDim2.fromOffset(10, top)
		cratesPane.Size = UDim2.new(1, -20, 1, -top - 10)
		cratesPane.ScrollBarThickness = 6
		cardStep = (if c then K.CardW else K.CardWide) + 10
		cratesPane.CanvasSize = UDim2.fromOffset(#crateViews * cardStep - 10, 0)
		for i, hit in tabHits do
			local w = if c then 200 else 230
			hit.Size = UDim2.fromOffset(w, if c then 52 else 46)
			hit.Position = UDim2.fromOffset(12 + (i - 1) * (w + 12), if c then 4 else 6)
		end

		for _, v in crateViews do
			v.Card.Size = UDim2.new(0, if c then K.CardW else K.CardWide, 1, 0)
			v.Header.Position = UDim2.fromOffset(7, if c then 3 else 5)
			v.Header.Size = UDim2.new(1, -14, 0, if c then 34 else 40)
			v.Hero.AnchorPoint = if c then Vector2.zero else Vector2.new(0.5, 0)
			v.Hero.Position = if c then UDim2.fromOffset(6, 34) else UDim2.new(0.5, 0, 0, 43)
			v.Hero.Size = if c then UDim2.fromOffset(103, 101) else UDim2.fromOffset(144, 128)
			v.Odds.AnchorPoint = if c then Vector2.zero else Vector2.new(0.5, 0)
			v.Odds.Position = if c then UDim2.fromOffset(112, 37) else UDim2.new(0.5, 0, 0, 170)
			v.Odds.Size = if c then UDim2.new(1, -120, 0, 18) else UDim2.new(1, -16, 0, 22)
			v.Odds.TextSize = if c then 14 else 18
			for i, entry in v.Chips do
				entry.Chip.AnchorPoint = if c then Vector2.zero else Vector2.new(0.5, 0)
				entry.Chip.Position = if c
					then UDim2.fromOffset(112 + (i - 1) * 72, 54)
					else UDim2.new(0.5, (i - 2) * 94, 0, 192)
				entry.Chip.Size = if c then UDim2.fromOffset(68, 76) else UDim2.fromOffset(84, 88)
				local iconSize = if c then 34 else 46
				entry.Icon.Size = UDim2.fromOffset(iconSize, iconSize)
				entry.Text.TextSize = if c then 17 else 20
				entry.Rarity.TextSize = if c then 11 else 12
			end
			for _, buy in v.Buys do
				buy.Size = UDim2.new(0.5, -14, 0, if c then K.BuyH else 56)
				buy.Position = UDim2.new(buy.Position.X.Scale, buy.Position.X.Offset, 1, if c then -4 else -8)
			end
		end
	end
	-- Atualiza só as caixas em tela. O resto da interface não se move.
	local nextFrame = 0
	local idle = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now < nextFrame or not window.Visible or not cratesPane.Visible or opening then
			return
		end
		nextFrame = now + 1 / 24
		local left = cratesPane.AbsolutePosition.X
		local right = left + cratesPane.AbsoluteWindowSize.X
		local still = GuiService.ReducedMotionEnabled
		for i, view in crateViews do
			local x = view.Card.AbsolutePosition.X
			if x < right and x + view.Card.AbsoluteSize.X > left then
				CrateFx.pose(view.Fx, view.Icon, now + i * 0.41, still)
			end
		end
	end)
	window.Destroying:Once(function()
		idle:Disconnect()
	end)
	setTab("inventory")
	-- a caixa mais nova que o jogador pode comprar fica à vista; as anteriores ficam à esquerda (rola) e as próximas,
	-- travadas, à direita
	focusNewest = function()
		cratesPane.CanvasPosition = Vector2.new(math.max(0, (shownNewest - 1) * cardStep), 0)
	end

	local rows: { [string]: Row } = {}
	for index, object in ObjectDisplay.sorted(WindConfig.Objects, WindConfig.RarityRank) do
		local row = image(object.Id, art.Row, UDim2.new(1, -24, 0, ROW), 24)
		row.LayoutOrder = index
		row.ScaleType = Enum.ScaleType.Slice
		row.SliceCenter = Rect.new(24, 24, 744, 72)
		row.Parent = list

		local icon = image("Icon", object.Icon, UDim2.fromOffset(84, 84), 25)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 14, 0.5, 0)
		icon.Parent = row

		local label = Style.heavy("Name", "", 32)
		label.RichText = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Position = UDim2.fromOffset(112, 5)
		label.Size = UDim2.new(1, -476, 0, 32)
		label.TextWrapped = false
		label.TextScaled = true
		local nameLimit = label:FindFirstChildOfClass("UITextSizeConstraint")
		if nameLimit then
			nameLimit.MinTextSize = 13
			nameLimit.MaxTextSize = 31
		end
		-- Raridade e nome compartilham somente a largura anterior aos controles.
		label.ZIndex = 25
		label.Parent = row
		local normalNameSize = label.Size
		local ar = UiConfig.EmojiArt
		local strip: Frame? = nil
		local badges: { ImageLabel } = {}
		local full, empty = SvgIcons.id("StarFull"), SvgIcons.id("StarEmpty")
		local currentName, count = "", nil :: number?
		local function updateName()
			local ready = strip ~= nil and count ~= nil
			for _, badge in badges do
				ready = ready and badge.IsLoaded
			end
			label.Size = if ready
				then UDim2.new(
					normalNameSize.X.Scale,
					normalNameSize.X.Offset - ar.InventoryGap - (ar.InventoryStar + ar.InventoryGap) * cfg.MaxStars,
					normalNameSize.Y.Scale,
					normalNameSize.Y.Offset
				)
				else normalNameSize
			label.TextTruncate = if ready then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None
			label.Text = if count and not ready
				then `{currentName} <font color="#FFD23C">{stars(count)}</font>`
				else currentName
			if strip then
				strip.Visible = ready
			end
		end
		if full ~= "" and empty ~= "" then
			local group = Instance.new("Frame")
			group.Name = "RankArt"
			group.BackgroundTransparency = 1
			group.AnchorPoint = Vector2.new(0, 0.5)
			group.ZIndex = 26
			group.Parent = label
			strip = group
			for i = 1, cfg.MaxStars do
				local badge =
					SvgIcons.image(group, "Rank" .. i, UDim2.fromOffset(ar.InventoryStar, ar.InventoryStar), 26)
				badge.Position = UDim2.fromOffset((i - 1) * (ar.InventoryStar + ar.InventoryGap), -ar.InventoryStar / 2)
				badges[i] = badge
				badge:GetPropertyChangedSignal("IsLoaded"):Connect(updateName)
			end
			local function locateStrip()
				local width = label.AbsoluteSize.X
				if width > 0 then
					group.Position = UDim2.new(math.min(1, label.TextBounds.X / width), ar.InventoryGap, 0.5, 0)
				end
			end
			label:GetPropertyChangedSignal("TextBounds"):Connect(locateStrip)
			label:GetPropertyChangedSignal("AbsoluteSize"):Connect(locateStrip)
		end
		local function setName(name: string, rank: number?)
			if name == currentName and rank == count then
				return
			end
			currentName, count = name, rank
			if rank then
				for i, badge in badges do
					badge.Image = if i <= rank then full else empty
				end
			end
			updateName()
		end
		local sub = Style.heavy("Sub", "", 22)
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Position = UDim2.fromOffset(112, 39)
		sub.Size = UDim2.new(1, -476, 0, 34)
		sub.ZIndex = 25
		sub.TextWrapped = true
		sub.TextScaled = true
		local subMax = sub:FindFirstChildOfClass("UITextSizeConstraint")
		if subMax then
			subMax.MinTextSize = 13
			subMax.MaxTextSize = 22
		end
		sub.Parent = row
		local pieces = Style.heavy("Pieces", "", 14)
		pieces.TextXAlignment = Enum.TextXAlignment.Left
		pieces.TextColor3 = Color3.fromRGB(224, 234, 255)
		pieces.Position = UDim2.fromOffset(112, 73)
		pieces.Size = UDim2.new(1, -476, 0, 16)
		pieces.ZIndex = 25
		pieces.Parent = row

		local button, text = Style.artButton("Action", art.Locked, "", UDim2.fromOffset(210, 66), 30)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -14, 0.5, 0)
		button.ZIndex = 25
		text.ZIndex = 26
		button.Parent = row
		-- Gears: +1★ direto (só aparece com o objeto, Gears abertos e abaixo de 5★)
		-- botão +1★: "+1 ★" em cima, engrenagem + preço embaixo; amarelo só se dá para comprar
		local starHit, starTop = Style.artButton("Star", art.Buy, "", UDim2.fromOffset(120, 76), 32)
		starHit.AnchorPoint = Vector2.new(1, 0.5)
		starHit.Position = UDim2.new(1, -234, 0.5, 0)
		starHit.ZIndex = 25
		starTop.RichText = true
		starTop.Text = "+1     "
		local starIcon = image("StarIcon", UiConfig.Icons.Star, UDim2.fromOffset(34, 34), 27)
		starIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		starIcon.Position = UDim2.new(0.5, 22, 0.31, 0)
		starIcon.Parent = starHit
		starTop.Size = UDim2.fromScale(1, 0.55)
		starTop.Position = UDim2.fromScale(0, 0.04)
		starTop.ZIndex = 26
		starHit.Parent = row
		local price = Instance.new("Frame")
		price.Name = "Price"
		price.BackgroundTransparency = 1
		price.Position = UDim2.fromScale(0, 0.56)
		price.Size = UDim2.fromScale(1, 0.38)
		price.ZIndex = 26
		price.Parent = starHit
		local priceList = Instance.new("UIListLayout")
		priceList.FillDirection = Enum.FillDirection.Horizontal
		priceList.HorizontalAlignment = Enum.HorizontalAlignment.Center
		priceList.VerticalAlignment = Enum.VerticalAlignment.Center
		priceList.Padding = UDim.new(0, 4)
		priceList.SortOrder = Enum.SortOrder.LayoutOrder
		priceList.Parent = price
		local priceIcon = image("Gear", art.GearIcon, UDim2.fromOffset(24, 24), 26)
		priceIcon.ScaleType = Enum.ScaleType.Fit
		priceIcon.Parent = price
		local starText = Style.heavy("Cost", "", 24)
		starText.AutomaticSize = Enum.AutomaticSize.X
		starText.Size = UDim2.fromOffset(0, 28)
		starText.LayoutOrder = 1
		starText.ZIndex = 26
		starText.Parent = price
		starHit.Activated:Connect(function()
			ask(Remotes.Names.Functions.WindStar, object.Id)
		end)
		-- When the available row is narrow, move the controls below the copy instead of
		-- shrinking the text into the negative width left by two fixed-size buttons.
		local previousCompact: boolean? = nil
		local previousStar: boolean? = nil
		local function fitRow()
			local width = row.AbsoluteSize.X
			if width <= 0 then
				return
			end
			local narrow = width < 615
			local showStar = starHit.Visible
			if narrow == previousCompact and showStar == previousStar then
				return
			end
			previousCompact, previousStar = narrow, showStar
			row.Size = UDim2.new(1, -24, 0, if narrow then 160 else ROW)
			icon.Size = UDim2.fromOffset(if narrow then 60 else 84, if narrow then 60 else 84)
			icon.Position = if narrow then UDim2.fromOffset(8, 39) else UDim2.new(0, 14, 0.5, 0)
			label.Position = UDim2.fromOffset(if narrow then 76 else 112, 5)
			normalNameSize = UDim2.new(1, if narrow then -88 else -476, 0, 32)
			sub.Position = UDim2.fromOffset(if narrow then 76 else 112, 39)
			sub.Size = UDim2.new(1, if narrow then -88 else -476, 0, if narrow then 47 else 34)
			pieces.Position = UDim2.fromOffset(if narrow then 76 else 112, if narrow then 87 else 73)
			pieces.Size = UDim2.new(1, if narrow then -88 else -476, 0, 16)
			-- 54 design px remains a full-size touch target at the compact 0.85 scale.
			button.Size = if narrow
				then UDim2.new(if showStar then 0.56 else 1, -16, 0, 54)
				else UDim2.fromOffset(210, 66)
			button.Position = if narrow then UDim2.new(1, -8, 0, 130) else UDim2.new(1, -14, 0.5, 0)
			starHit.Size = if narrow then UDim2.new(0.44, -12, 0, 54) else UDim2.fromOffset(120, 76)
			starHit.Position = if narrow then UDim2.new(0.44, -4, 0, 130) else UDim2.new(1, -234, 0.5, 0)
			text.TextSize = if narrow then 22 else 30
			starTop.TextSize = if narrow then 21 else 32
			starIcon.Size = UDim2.fromOffset(if narrow then 23 else 34, if narrow then 23 else 34)
			starIcon.Position = UDim2.new(0.5, if narrow then 16 else 22, 0.31, 0)
			priceIcon.Size = UDim2.fromOffset(if narrow then 18 else 24, if narrow then 18 else 24)
			starText.TextSize = if narrow then 17 else 24
			starText.Size = UDim2.fromOffset(0, if narrow then 21 else 28)
			updateName()
		end
		row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRow)
		starHit:GetPropertyChangedSignal("Visible"):Connect(fitRow)
		fitRow()
		rows[object.Id] = {
			Sub = sub,
			Pieces = pieces,
			Button = button,
			Text = text,
			Star = starHit,
			StarText = starText,
			SetName = setName,
		}
		button.Activated:Connect(function()
			local data = HttpService:JSONDecode((localPlayer:GetAttribute("Wind") :: string?) or "{}")
			local owned = data.Owned and data.Owned[object.Id]
			if owned then
				ask(Remotes.Names.Functions.WindEquip, object.Id)
			elseif crateOf[object.Id] then
				setTab("crates") -- o objeto vem de uma caixa: leva para a aba CRATES
			elseif object.Source == "Robux" then
				local product = productOf(object.Id)
				if product and product.ProductId ~= 0 then
					MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
				else
					InterfaceController.toast("COMING SOON")
				end
			end
		end)
	end

	-- clicar num slot ocupado tira o objeto dele (mesmo remote do botão UNEQUIP); num slot travado (já liberada a
	-- janela) abre a compra de 1 slot
	local ownedSlots, windLocked = cfg.FreeSlots, true
	for i, view in slotViews do
		view.Hit.Activated:Connect(function()
			if view.Id then
				ask(Remotes.Names.Functions.WindEquip, view.Id)
			elseif not windLocked and i > ownedSlots then
				buyProduct(productByKey("WindSlot"))
			end
		end)
	end

	local function setButton(row: Row, id: string, text: string)
		row.Button.Image = id
		row.Text.Text = text
	end

	-- selo (bolinha, MenuFx.badge) do botão OBJECTS: objeto novo ainda não visto (até abrir a janela), objeto que dá para subir
	-- de estrela com os Gears que o jogador tem, ou caixa que dá para comprar com o Scrap. Só na sessão (Ui/Seen).
	local seenObjects = Seen.new()
	local lastOwned: { string } = {}
	local function attention()
		local text = localPlayer:GetAttribute("Wind")
		if type(text) ~= "string" then
			return
		end
		local ok, data = pcall(function()
			return HttpService:JSONDecode(text)
		end)
		if not ok or type(data) ~= "table" then
			return
		end
		local rebirths = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
		if not Wind.unlocked(cfg, rebirths) then
			MenuFx.badge(openHit, "dot", 0)
			return
		end
		local owned = data.Owned or {}
		local scrap = (localPlayer:GetAttribute("Scrap") :: number?) or 0
		local gears = (localPlayer:GetAttribute("Gears") :: number?) or 0
		table.clear(lastOwned)
		local count = 0
		for id, mine in owned do
			table.insert(lastOwned, id)
			local cost = if mine.Stars < cfg.MaxStars then Wind.gearCost(cfg, id, mine.Stars) else nil
			if Wind.gearsUnlocked(cfg, rebirths) and cost ~= nil and gears >= cost then
				count += 1
			end
		end
		count += seenObjects.count(lastOwned)
		if localPlayer:GetAttribute("PaidRandomRestricted") ~= true then
			for _, buy in crateButtons do
				if buy.Open and scrap >= buy.Cost then
					count += 1
					break
				end
			end
		end
		MenuFx.badge(openHit, "dot", if window.Visible then 0 else count)
	end

	refresh = function()
		local ok, data = pcall(function()
			return HttpService:JSONDecode((localPlayer:GetAttribute("Wind") :: string?) or "{}")
		end)
		if not ok or type(data) ~= "table" then
			data = {}
		end
		local owned = data.Owned or {}
		local equipped = data.Equipped or {}
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local slots = data.Slots or cfg.FreeSlots
		local scrap = (localPlayer:GetAttribute("Scrap") :: number?) or 0
		local gears = (localPlayer:GetAttribute("Gears") :: number?) or 0
		local gearsOn = Wind.gearsUnlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0)
		-- travado até o rebirth 1: a janela é só vitrine (o botão mostra o aviso e não abre)
		local locked = not Wind.unlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0)
		openLock.Visible = locked
		local face = openSkin.Parent :: Frame
		face.BackgroundColor3 = if locked then Color3.fromRGB(150, 150, 160) else Color3.new(1, 1, 1)
		openChest.ImageColor3 = if locked then Color3.fromRGB(150, 150, 160) else Color3.new(1, 1, 1)
		scrapIcon.Visible, scrapText.Visible = not locked, not locked
		gearIcon.Visible, gearText.Visible = not locked and gearsOn, not locked and gearsOn
		scrapText.Text = `SCRAP {math.floor(scrap)}   `
		gearText.Text = `GEARS {gears}   `
		slotsText.Text = if locked then `UNLOCKS AT REBIRTH {cfg.UnlockRebirths}` else `SLOTS {#equipped}/{slots}`
		for i, view in slotViews do
			local id = if locked or i > slots then nil else equipped[i]
			view.Id = id
			view.Lock.Visible = locked or i > slots
			view.Base.Image = if id then art.SlotOn else art.SlotEmpty
			view.Icon.Image = if id then iconOf[id] or "" else ""
			view.Icon.Visible = id ~= nil
		end
		ownedSlots, windLocked = slots, locked
		-- slot travado mostra o preço no card (o clique compra 1 slot)
		local slotProduct = productByKey("WindSlot")
		for i, view in slotViews do
			local buyable = not locked and i > slots and slotProduct ~= nil
			view.PriceBack.Visible = buyable and slotProduct.ProductId ~= 0
			view.Caption.Text = if buyable then `{Style.Robux} {priceOf(slotProduct)}` else `SLOT {i}`
		end
		-- sem permissão para caixa paga (PolicyService, servidor): o BUY some (as ODDS continuam à vista)
		local restricted = localPlayer:GetAttribute("PaidRandomRestricted") == true
		local rebirthsNow = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
		local access = { Legacy = data.Legacy == true }
		for index, view in crateViews do
			local def = cfg.Crates[index]
			local open = Wind.canBuy(cfg, access :: any, def, rebirthsNow)
			view.Lock.Visible = not open
			view.Icon.ImageColor3 = if open then Color3.new(1, 1, 1) else Color3.fromRGB(120, 120, 130)
			for _, buy in view.Buys do
				buy.Visible = open and not restricted
			end
			for _, entry in crateButtons do
				if entry.Button.Parent == view.Card then
					entry.Open = open
					entry.Button.Image = if scrap >= entry.Cost then art.Buy else art.Other
				end
			end
		end
		local newest = Wind.crateSpotlight(cfg, { Legacy = access.Legacy, Scrap = scrap } :: any, rebirthsNow)
		local newestIndex = if newest then table.find(cfg.Crates, newest) or 1 else 1
		if newestIndex ~= shownNewest then
			shownNewest = newestIndex
		end
		for _, object in WindConfig.Objects do
			local row = rows[object.Id]
			local replicated = owned[object.Id]
			local confirmed = upgrades[object.Id]
			local mine, caughtUp = ObjectDisplay.newestOwned(replicated, confirmed)
			if caughtUp then
				upgrades[object.Id] = nil
			end
			local cost = if mine and mine.Stars < cfg.MaxStars then Wind.gearCost(cfg, object.Id, mine.Stars) else nil
			row.Star.Visible = not locked and gearsOn and cost ~= nil
			row.StarText.Text = if cost then tostring(cost) else ""
			row.Star.Image = if cost and gears >= cost then art.Buy else art.Other
			local color = hex(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 })
			local rarity = `<font color="{color}">({object.Rarity})</font>`
			local name = `{object.Name} {rarity}`
			row.Sub.Text = ObjectDisplay.describe(object, if mine then mine.Stars else nil, level)
			row.Pieces.Text = ""
			if locked then
				row.SetName(name, nil)
				setButton(row, art.Locked, "LOCKED")
			elseif mine then
				local nextCost = if mine.Stars < cfg.MaxStars then Wind.starCost(cfg, object.Id, mine.Stars) else nil
				row.SetName(name, mine.Stars)
				row.Pieces.Text = if nextCost then `PIECES {mine.Pieces}/{nextCost}` else "MAX"
				local on = table.find(equipped, object.Id) ~= nil
				setButton(row, if on then art.Unequip else art.Equip, if on then "UNEQUIP" else "EQUIP")
			else
				row.SetName(name, nil)
				if crateOf[object.Id] then
					setButton(row, art.Other, "IN A CRATE")
				elseif object.Source == "Robux" then
					local product = productOf(object.Id)
					local onSale = product ~= nil and product.ProductId ~= 0
					setButton(
						row,
						if onSale then art.RobuxBuy else art.Other,
						if onSale then `{Style.Robux} {priceOf(product)}` else "SOON"
					)
				else
					setButton(
						row,
						art.Other,
						if object.Source == "City"
							then "DROP ONLY"
							elseif object.Source == "Event" then "EVENT ONLY"
							else string.upper(object.Source)
					)
				end
			end
		end
		attention()
	end

	local function fitDock()
		local area = gui.AbsoluteSize
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local touch = UserInputService.TouchEnabled
		local screen = GuiService:GetInsetArea(Enum.ScreenInsets.None)
		local d = UiLayout.hudDock(area.X, area.Y, Style.hudScale(gui), touch, dock, -screen.Min.Y, screen.Height)
		local width = if touch then dock.MobileRow else dock.WalletWidth
		wallet.Size = if touch
			then UDim2.fromOffset(width * 3, dock.WalletRow)
			else UDim2.fromOffset(width, dock.WalletHeight)
		walletList.FillDirection = if touch then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		walletList.Padding = UDim.new(0, if touch then 0 else 6)
		regionLine.Size = UDim2.fromOffset(width, regionLook.H)
		regionName.Size = UDim2.fromOffset(width - regionLook.H - 8, regionLook.Name + 4)
		scrapLine.Size = UDim2.fromOffset(width, dock.WalletRow)
		gearLine.Size = UDim2.fromOffset(width, dock.WalletRow)
		openScale.Scale = d.Scale
		local r = UiLayout.leftMenu(d.Horizontal, dock, touch, d.Compact).Objects
		openHit.Position = UDim2.fromOffset((if touch then 6 else 10) + r.X * d.Scale, d.Y + (r.Y + r.H / 2) * d.Scale)
		wallet.Position = UDim2.fromOffset(if touch then 6 else 14, d.WalletY)
		walletScale.Scale = d.Wallet
	end

	local function resize()
		local area = gui.AbsoluteSize
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local full = math.min(1, (area.X - 16) / W, (area.Y - 16) / H)
		local c = full < WindConfig.Compact.Below
		applyLayout(c, area)
		panel.Fit(if c then WindConfig.Compact.Scale else full)
		fitDock()
	end
	Style.onResize(gui, resize)
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(fitDock)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitDock)
	resize()

	local function toggleWindow(delayed: boolean?)
		-- travado: só o aviso na tela, a janela não abre
		if not Wind.unlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0) then
			InterfaceController.toast(`REQUIRES REBIRTH {cfg.UnlockRebirths}`)
			return
		end
		if panel.IsOpen() then
			hideObjects()
		else
			local function show()
				panel.Show()
				localPlayer:SetAttribute("TutorialObjectsOpened", true)
				seenObjects.mark(lastOwned)
				refresh()
				if cratesPane.Visible then
					task.defer(focusNewest)
				end
				teachObjects()
			end
			if delayed then
				MenuFx.later(show)
			else
				show()
			end
		end
	end
	openHit.Activated:Connect(function()
		toggleWindow(true)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and Options.matches("Objects", input) then
			toggleWindow()
		end
	end)
	closeHit.Activated:Connect(hideObjects)
	localPlayer:GetAttributeChangedSignal("Wind"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		if window.Visible then
			refresh()
		end
	end)
	localPlayer:GetAttributeChangedSignal("PaidRandomRestricted"):Connect(function()
		refresh()
		if panel.IsOpen() then
			teachObjects()
		end
	end)
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(function()
		if not Wind.unlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0) then
			window.Visible = false
		end
		refresh()
	end)
	localPlayer:GetAttributeChangedSignal("Gears"):Connect(function()
		if window.Visible then
			refresh()
		else
			attention()
		end
	end)
	localPlayer:GetAttributeChangedSignal("Scrap"):Connect(function()
		if window.Visible then
			refresh()
			if not opening then
				teachObjects()
			end
		else
			attention()
		end
	end)
	refresh()
end

function WindClient.init()
	local f = Instance.new("Folder")
	f.Name = "WindObjects"
	f.Parent = Workspace
	folder = f
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		local v = visuals[player]
		if v then
			clear(v)
			visuals[player] = nil
		end
	end)
	-- o mapa (paleta) pode chegar depois: refaz os modelos quando chegar
	ReplicatedStorage:GetAttributeChangedSignal("MatchMap"):Connect(function()
		for player, v in visuals do
			v.Ids = ""
			rebuild(player)
		end
	end)
	Remotes.unreliable(Remotes.Names.Unreliable.WindFx).OnClientEvent:Connect(onFx)
	RunService.RenderStepped:Connect(update)
	task.spawn(buildUi)
end

return WindClient
