--!strict
-- Objetos no Vento no CLIENTE (o servidor decide tudo: server/Match/WindService):
--   * órbita: os objetos equipados de cada jogador (atributo "WindEquipped") giram em volta do tornado dele,
--     em 3 alturas; modelo da cidade em miniatura (ou uma bola colorida quando não há modelo);
--   * efeito: WindFx (anel/clarão na cor do objeto) quando um buff dispara;
--   * botão OBJECTS + janela: coleção, estrelas, peças, equipar e comprar com Scrap.
-- shortcut: janela simples (Style.window/button), sem ícone 3D por objeto; refinar com a arte do HUD depois.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Builder = require(Shared.City.Builder)
local CityWorld = require(Shared.City.CityWorld)
local Templates = require(Shared.Buildings.Templates)
local Tornado = require(Shared.Logic.Tornado)
local Wind = require(Shared.Logic.Wind)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Remotes = require(Shared.Remotes)

local UiConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.UiConfig)
local MonetizationConfig =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.MonetizationConfig)
local Style = require(script.Parent.Parent.Ui.Style)
local Menu = require(script.Parent.Parent.Ui.Menu)
local Options = require(script.Parent.Parent.Options)
local ProductConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.ProductConfig)
local WindEffects = require(script.Parent.WindEffects)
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

local localPlayer = Players.LocalPlayer
local tcfg = TornadoConfig :: Tornado.Config
local cfg = (WindConfig :: any) :: Wind.Config

local ORBIT_SPIN = 0.6 -- voltas por segundo
local ORBIT_DISTANCE = 1.35 -- x raio do tornado
local HEIGHTS = { 0.5, 1.5, 2.5 } -- x raio: pé, meio, boca
local SIZE = 0.45 -- maior lado do objeto, x raio
local FAR = 260 -- studs: longe da câmera não desenha

local folder: Folder? = nil
type Visual = { Ids: string, Models: { PVInstance } }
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
	local template = (Templates :: any)[id]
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
end

local function rebuild(player: Player)
	local ids = (player:GetAttribute("WindEquipped") :: string?) or ""
	local v = visuals[player]
	if v == nil then
		v = { Ids = "", Models = {} }
		visuals[player] = v
	end
	if v.Ids == ids then
		return
	end
	v.Ids = ids
	clear(v)
	for id in string.gmatch(ids, "[^,]+") do
		table.insert(v.Models, buildModel(id))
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
			and (root.Position - camPos).Magnitude < FAR + 100
		for _, model in v.Models do
			model.Parent = if show then folder else nil
		end
		if not show or root == nil then
			continue
		end
		local r = Tornado.radius(tcfg, (player:GetAttribute("TornadoLevel") :: number?) or 1)
		local n = #v.Models
		for i, model in v.Models do
			local angle = t * ORBIT_SPIN * math.pi * 2 + (i - 1) * math.pi * 2 / n
			local y = HEIGHTS[(i - 1) % #HEIGHTS + 1] * r
			local pos = root.Position
				+ Vector3.new(math.cos(angle) * r * ORBIT_DISTANCE, y - r * 0.3, math.sin(angle) * r * ORBIT_DISTANCE)
			setSize(model, r * SIZE)
			model:PivotTo(CFrame.new(pos) * CFrame.Angles(t * 1.7 + i, -angle, t * 1.1))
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
local function onFx(userId: number, id: string, x: number, z: number, radius: number)
	if userId ~= localPlayer.UserId and not Options.get().OtherFx then
		return
	end
	local owner = Players:GetPlayerByUserId(userId)
	-- fwjelaa-ignore: findfirstchild-chain (resultado guardado e conferido logo abaixo)
	local root = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local camera = Workspace.CurrentCamera
	if root == nil or owner == nil or folder == nil or camera == nil then
		return
	end
	if (camera.CFrame.Position - root.Position).Magnitude > FAR then
		return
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

local W, H, HEADER, ROW = 990, 500, 74, 92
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

local function stroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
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
	Label: TextLabel,
	Sub: TextLabel,
	Button: ImageButton,
	Text: TextLabel,
	Star: ImageButton,
	StarText: TextLabel,
}

local function buildUi()
	local art = WindConfig.Art
	local navy = Color3.fromRGB(18, 32, 72)
	local gui = Instance.new("ScreenGui")
	gui.Name = "WindObjects"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	-- botão OBJECTS: base quadrada azul com studs + baú + nome embaixo (arte do usuário 28/11)
	local openHit = Instance.new("ImageButton")
	openHit.Name = "OpenObjects"
	openHit.BackgroundTransparency = 1
	openHit.Image = art.ButtonBase
	openHit.AnchorPoint = Vector2.new(0, 0.5)
	openHit.Position = UDim2.new(0, 10, 0.42, 0)
	openHit.Size = UDim2.fromOffset(96, 96)
	openHit.ZIndex = 5
	openHit.Parent = gui
	Style.skin(openHit)
	local openChest = image("Chest", art.ButtonChest, UDim2.fromScale(0.72, 0.72), 6)
	openChest.AnchorPoint = Vector2.new(0.5, 0.5)
	openChest.Position = UDim2.fromScale(0.5, 0.44)
	openChest.Parent = openHit
	local openText = Style.heavy("Text", "OBJECTS", 22)
	openText.AnchorPoint = Vector2.new(0.5, 1)
	openText.Position = UDim2.new(0.5, 0, 1, -6)
	openText.Size = UDim2.new(1, 10, 0, 26)
	openText.ZIndex = 7
	openText.Parent = openHit
	local openLock = image("Lock", UiConfig.Icons.LockClosed, UDim2.new(), 8)
	openLock.AnchorPoint = Vector2.new(1, 0)
	openLock.Position = UDim2.new(1, 4, 0, -4)
	openLock.Size = UDim2.fromOffset(30, 30)
	openLock.ZIndex = 8
	openLock.Parent = openHit
	local openScale = Instance.new("UIScale")
	openScale.Parent = openHit
	openHit.MouseButton1Down:Connect(function()
		openChest.Size = UDim2.fromScale(0.66, 0.66)
	end)
	local function openRelease()
		openChest.Size = UDim2.fromScale(0.72, 0.72)
	end
	openHit.MouseButton1Up:Connect(openRelease)
	openHit.MouseLeave:Connect(openRelease)

	-- moedas no canto superior esquerdo, abaixo dos botões do Roblox (ícone + número, uma embaixo da outra); cada uma só depois de abrir
	local wallet = Instance.new("Frame")
	wallet.Name = "Currencies"
	wallet.BackgroundTransparency = 1
	wallet.Position = UDim2.fromOffset(12, 12)
	wallet.Size = UDim2.fromOffset(240, 140)
	wallet.ZIndex = 5
	wallet.Parent = gui
	local walletList = Instance.new("UIListLayout")
	walletList.Padding = UDim.new(0, 6)
	walletList.SortOrder = Enum.SortOrder.LayoutOrder
	walletList.Parent = wallet
	local walletScale = Instance.new("UIScale")
	walletScale.Parent = wallet
	local function coin(order: number, icon: string): (Frame, TextLabel)
		local line = Instance.new("Frame")
		line.Name = `Coin{order}`
		line.BackgroundTransparency = 1
		line.LayoutOrder = order
		line.Size = UDim2.new(1, 0, 0, 62)
		line.Parent = wallet
		local img = image("Icon", icon, UDim2.fromOffset(62, 62), 6)
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = line
		local amount = Style.heavy("Amount", "0", 50)
		local outline = amount:FindFirstChildOfClass("UIStroke")
		if outline then -- contorno preto grosso (referência do usuário 28/11)
			outline.Thickness = 5
		end
		amount.TextXAlignment = Enum.TextXAlignment.Left
		amount.Position = UDim2.fromOffset(70, 0)
		amount.Size = UDim2.new(1, -70, 1, 0)
		amount.ZIndex = 6
		amount.Parent = line
		return line, amount
	end
	local scrapLine, scrapAmount = coin(1, art.ScrapIcon)
	local gearLine, gearAmount = coin(2, art.GearIcon)
	local function commas(n: number): string
		local s = tostring(math.floor(n))
		return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end
	local function updateWallet()
		local rebirths = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
		scrapLine.Visible = Wind.unlocked(cfg, rebirths)
		gearLine.Visible = Wind.gearsUnlocked(cfg, rebirths)
		scrapAmount.Text = commas((localPlayer:GetAttribute("Scrap") :: number?) or 0)
		gearAmount.Text = commas((localPlayer:GetAttribute("Gears") :: number?) or 0)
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
	local fit = Instance.new("UIScale")
	fit.Parent = window

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(14, 12)
	header.Size = UDim2.new(1, -28, 0, HEADER)
	header.ZIndex = 21
	Style.paint(header, "orange", 16)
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
		local label = Style.heavy(`Text{order}`, "", 28)
		label.LayoutOrder = order
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Size = UDim2.fromOffset(0, 40)
		label.ZIndex = 23
		label.Parent = info
		return label
	end
	local function infoIcon(order: number, id: string): ImageLabel
		local icon = image(`Icon{order}`, id, UDim2.fromOffset(40, 40), 23)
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
	local slotViews: { { Base: ImageLabel, Icon: ImageLabel, Lock: ImageLabel, Hit: TextButton, Id: string? } } = {}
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
		slotViews[i] = { Base = base, Icon = icon, Lock = lock, Hit = hit, Id = nil }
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
	track.Position = UDim2.new(1, -10, 0, 12)
	track.Size = UDim2.new(0, 12, 1, -24)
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
	list.Position = UDim2.fromOffset(10, 10)
	list.Size = UDim2.new(1, -18, 1, -20) -- a barra cai no meio do trilho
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
		track.Visible = frac < 1
	end
	for _, prop in { "CanvasPosition", "AbsoluteCanvasSize", "AbsoluteWindowSize" } do
		list:GetPropertyChangedSignal(prop):Connect(placeThumb)
	end
	task.defer(placeThumb)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local asking = false
	local function ask(name: string, id: string)
		if asking then
			return
		end
		asking = true
		local ok, success, reason = pcall(function()
			return Remotes.func(name):InvokeServer(id)
		end)
		asking = false
		if ok and not success and type(reason) == "string" then
			InterfaceController.toast(string.upper(reason))
		end
	end

	-- OBJECT CRATE (Robux, sorteio): primeira linha da lista, com as chances na descrição
	do
		local crate = image("Crate", art.Row, UDim2.new(1, -24, 0, ROW), 24)
		crate.LayoutOrder = 0
		crate.ScaleType = Enum.ScaleType.Slice
		crate.SliceCenter = Rect.new(24, 24, 744, 72)
		crate.Parent = list
		local crateIcon = image("Icon", MonetizationConfig.Icons.Chest, UDim2.fromOffset(84, 84), 25)
		crateIcon.AnchorPoint = Vector2.new(0, 0.5)
		crateIcon.Position = UDim2.new(0, 14, 0.5, 0)
		crateIcon.Parent = crate
		local crateName = Style.heavy("Name", "OBJECT CRATE", 32)
		crateName.TextXAlignment = Enum.TextXAlignment.Left
		crateName.Position = UDim2.fromOffset(112, 8)
		crateName.Size = UDim2.new(1, -352, 0, 40)
		crateName.ZIndex = 25
		crateName.Parent = crate
		local chances = {}
		for _, odd in MonetizationConfig.Crate.Odds do
			table.insert(chances, `{odd.Rarity} {odd.Weight}%`)
		end
		local crateSub = Style.heavy("Sub", "Random object · " .. table.concat(chances, " · "), 24)
		crateSub.TextXAlignment = Enum.TextXAlignment.Left
		crateSub.Position = UDim2.fromOffset(112, 50)
		crateSub.Size = UDim2.new(1, -352, 0, 30)
		crateSub.ZIndex = 25
		crateSub.TextScaled = true
		crateSub.Parent = crate
		local product = nil
		for _, candidate in ProductConfig do
			if candidate.Key == "ObjectCrate" then
				product = candidate
			end
		end
		local onSale = product ~= nil and product.ProductId ~= 0
		local crateButton, crateText = Style.artButton(
			"Action",
			if onSale then art.Buy else art.Other,
			if onSale then `R$ {product.PriceLabel}` else "SOON",
			UDim2.fromOffset(210, 66),
			30
		)
		crateButton.AnchorPoint = Vector2.new(1, 0.5)
		crateButton.Position = UDim2.new(1, -14, 0.5, 0)
		crateButton.ZIndex = 25
		crateText.ZIndex = 26
		crateButton.Parent = crate
		crateButton.Activated:Connect(function()
			if onSale then
				MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
			else
				InterfaceController.toast("COMING SOON")
			end
		end)
	end

	local rows: { [string]: Row } = {}
	for index, object in WindConfig.Objects do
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
		label.Position = UDim2.fromOffset(112, 8)
		label.Size = UDim2.new(1, -492, 0, 40) -- espaço para o botão de Gears + o botão principal
		label.ZIndex = 25
		label.Parent = row
		local sub = Style.heavy("Sub", "", 24)
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Position = UDim2.fromOffset(112, 50)
		sub.Size = UDim2.new(1, -492, 0, 30)
		sub.ZIndex = 25
		sub.TextScaled = true -- descrição + peças encolhem em vez de vazar
		local subMax = Instance.new("UITextSizeConstraint")
		subMax.MaxTextSize = 24
		subMax.Parent = sub
		sub.Parent = row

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
		rows[object.Id] =
			{ Label = label, Sub = sub, Button = button, Text = text, Star = starHit, StarText = starText }
		button.Activated:Connect(function()
			local data = HttpService:JSONDecode((localPlayer:GetAttribute("Wind") :: string?) or "{}")
			local owned = data.Owned and data.Owned[object.Id]
			if owned then
				ask(Remotes.Names.Functions.WindEquip, object.Id)
			elseif object.Source == "City" and object.Price then
				ask(Remotes.Names.Functions.WindBuy, object.Id)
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

	-- clicar num slot ocupado tira o objeto dele (mesmo remote do botão UNEQUIP)
	for _, view in slotViews do
		view.Hit.Activated:Connect(function()
			if view.Id then
				ask(Remotes.Names.Functions.WindEquip, view.Id)
			end
		end)
	end

	local function setButton(row: Row, id: string, text: string)
		row.Button.Image = id
		row.Text.Text = text
	end

	local function refresh()
		local ok, data = pcall(function()
			return HttpService:JSONDecode((localPlayer:GetAttribute("Wind") :: string?) or "{}")
		end)
		if not ok or type(data) ~= "table" then
			data = {}
		end
		local owned = data.Owned or {}
		local equipped = data.Equipped or {}
		local slots = data.Slots or cfg.FreeSlots
		local scrap = (localPlayer:GetAttribute("Scrap") :: number?) or 0
		local gears = (localPlayer:GetAttribute("Gears") :: number?) or 0
		local gearsOn = Wind.gearsUnlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0)
		-- travado até o rebirth 1: a janela é só vitrine (o botão mostra o aviso e não abre)
		local locked = not Wind.unlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0)
		openLock.Visible = locked
		openHit.ImageColor3 = if locked then Color3.fromRGB(150, 150, 160) else Color3.new(1, 1, 1)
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
		for _, object in WindConfig.Objects do
			local row = rows[object.Id]
			local mine = owned[object.Id]
			local cost = mine and cfg.GearCost[mine.Stars]
			row.Star.Visible = not locked and gearsOn and cost ~= nil
			row.StarText.Text = if cost then tostring(cost) else ""
			row.Star.Image = if cost and gears >= cost then art.Buy else art.Other
			local color = hex(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 })
			local rarity = `<font color="{color}">({object.Rarity})</font>`
			row.Sub.Text = object.Text
			if locked then
				row.Label.Text = `{object.Name} {rarity}`
				setButton(row, art.Locked, "LOCKED")
			elseif mine then
				local nextCost = cfg.StarCost[mine.Stars]
				row.Label.Text = `{object.Name} <font color="#FFD23C">{stars(mine.Stars)}</font>`
				row.Sub.Text = object.Text
					.. (if nextCost then `  ·  pieces {mine.Pieces}/{nextCost}` else "  ·  MAX")
				local on = table.find(equipped, object.Id) ~= nil
				setButton(row, if on then art.Unequip else art.Equip, if on then "UNEQUIP" else "EQUIP")
			else
				row.Label.Text = `{object.Name} {rarity}`
				if object.Source == "City" and object.Price then
					setButton(row, if scrap >= object.Price then art.Buy else art.Other, `BUY {object.Price}`)
				elseif object.Source == "Robux" then
					local product = productOf(object.Id)
					local onSale = product ~= nil and product.ProductId ~= 0
					setButton(
						row,
						if onSale then art.Buy else art.Other,
						if onSale then `R$ {product.PriceLabel}` else "SOON"
					)
				else
					setButton(
						row,
						art.Other,
						if object.Source == "City" then "DROP ONLY" else string.upper(object.Source)
					)
				end
			end
		end
	end

	local function resize()
		local area = gui.AbsoluteSize
		fit.Scale = math.min(1, (area.X - 16) / W, (area.Y - 16) / H)
		openScale.Scale = Style.hudScale(gui)
		walletScale.Scale = Style.hudScale(gui)
	end
	Style.onResize(gui, resize)
	resize()

	local function toggleWindow()
		-- travado: só o aviso na tela, a janela não abre
		if not Wind.unlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0) then
			InterfaceController.toast(`REQUIRES REBIRTH {cfg.UnlockRebirths}`)
			return
		end
		window.Visible = not window.Visible
		if window.Visible then
			refresh()
		end
	end
	openHit.Activated:Connect(toggleWindow)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and Options.matches("Objects", input) then
			toggleWindow()
		end
	end)
	closeHit.Activated:Connect(function()
		window.Visible = false
	end)
	localPlayer:GetAttributeChangedSignal("Wind"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(function()
		if not Wind.unlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0) then
			window.Visible = false
		end
		refresh()
	end)
	localPlayer:GetAttributeChangedSignal("Gears"):Connect(function()
		if window.Visible then
			refresh()
		end
	end)
	localPlayer:GetAttributeChangedSignal("Scrap"):Connect(function()
		if window.Visible then
			refresh()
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
