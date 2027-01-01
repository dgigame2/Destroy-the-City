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
local Track = require(script.Parent.Parent.Track)
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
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
local Tornadoes = require(Shared.Tornadoes)
local ObjectCoach = require(script.Parent.ObjectCoach)
local BigNotice = require(script.Parent.BigNotice)
local RebirthGuide = require(script.Parent.RebirthGuide)
local SkillSwap = require(script.Parent.Parent.Ui.SkillSwap)
local UpgradePop = require(script.Parent.Parent.Ui.UpgradePop)
local Wind = require(Shared.Logic.Wind)
local Tutorial = require(Shared.Logic.Tutorial)
local ObjectDisplay = require(Shared.Logic.ObjectDisplay)
local UiLayout = require(Shared.Logic.UiLayout)
local Prices = require(Shared.Logic.Prices)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local WindConfig = require(Shared.Config.WindConfig)
local SfxConfig = require(Shared.Config.SfxConfig)
local CrateOpenConfig = require(Shared.Config.CrateOpenConfig)
local OnboardingConfig = require(Shared.Config.OnboardingConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local Remotes = require(Shared.Remotes)

local UiConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.UiConfig)
local Style = require(script.Parent.Parent.Ui.Style)
local AttributeJson = require(script.Parent.Parent.Ui.AttributeJson)
local SvgIcons = require(script.Parent.Parent.Ui.SvgIcons)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local Motion = require(script.Parent.Parent.Ui.Motion)
local Menu = require(script.Parent.Parent.Ui.Menu)
local PurchaseFx = require(script.Parent.Parent.Ui.PurchaseFx)
local ObjectGrid = require(script.Parent.Parent.Ui.ObjectGrid)
local WindowFx = require(script.Parent.Parent.Ui.WindowFx)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local CrateFx = require(script.Parent.Parent.Ui.CrateFx)
local CrateOdds = require(script.Parent.Parent.Ui.CrateOdds)
local CrateScene = require(script.Parent.Parent.Ui.CrateScene)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local Feedback = require(script.Parent.Parent.Feedback)
local ProductConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.ProductConfig)
local DragonPose = require(script.Parent.DragonPose)
local ObjectArea = require(script.Parent.ObjectArea)
local ObjectFx = require(script.Parent.ObjectFx)
local WindEffects = require(script.Parent.WindEffects)
local WindMotionPlayer = require(script.Parent.WindMotionPlayer)
local PaintballOffer = require(script.Parent.Parent.Ui.PaintballOffer)
local OrbitVisual = require(Shared.Logic.OrbitVisual)
local ViewCone = require(Shared.Logic.ViewCone)
local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local OrbitVisualConfig = require(Shared.Config.OrbitVisualConfig)
local RegionClient = require(script.Parent.RegionClient)
local Seen = require(script.Parent.Parent.Ui.Seen)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local CrateStrip = require(script.Parent.CrateStrip)
local GainNumbers = require(script.Parent.GainNumbers)
local PassSwitch = require(script.Parent.Parent.Ui.PassSwitch)
local PassModal = require(script.Parent.Parent.Ui.PassModal)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local TUTORIAL_STEPS = { "waiting", "find", "scrap", "buy", "equip", "equipForUpgrade", "gear" } -- passos do coach que ainda são tutorial
local CrateStripConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.CrateStripConfig)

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
	Dragons: { [PVInstance]: { Bone } }, -- Baby Dragon com ossos: bate as asas na órbita
	Away: number, -- quadros seguidos fora da tela (objetos dos outros no celular)
}
local visuals: { [Player]: Visual } = {}

local FREE_GREEN = Color3.fromRGB(120, 255, 110) -- caixa grátis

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
	table.clear(v.Dragons)
end

local function rebuild(player: Player)
	local ids = (player:GetAttribute("WindEquipped") :: string?) or ""
	local v = visuals[player]
	if v == nil then
		v = { Ids = "", Models = {}, Trails = {}, Dragons = {}, Away = 0 }
		visuals[player] = v
	end
	if v.Ids == ids then
		return
	end
	v.Ids = ids
	clear(v)
	for id in string.gmatch(ids, "[^,]+") do
		local model = WindEffects.orbitOverride(id) or buildModel(id)
		if ObjectFx.has(id) then
			ObjectFx.warm(id)
		else
			WindMotionPlayer.bind(id, model, player == localPlayer, QualityTier.current().Name == "Low")
		end
		table.insert(v.Models, model)
		v.Dragons[model] = if id == "BabyDragon" then DragonPose.bones(model) else nil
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
			and (Wind.unlocked(cfg, (player:GetAttribute("ObjectRank") :: number?) or 0) or v.Ids == cfg.Gift.Id)
			and player:GetAttribute("InMatch") == true
			and ((player:GetAttribute("Hp") :: number?) or 1) > 0
			and (player == localPlayer or (root.Position - camPos).Magnitude < FAR + 100) -- a câmera do próprio jogador se afasta com o nível
		local parent = if show then folder else nil
		for _, model in v.Models do
			local gone = ((model:GetAttribute("AwayUntil") :: number?) or 0) > t -- saiu da órbita para atacar
			local place = if gone then nil else parent
			if model.Parent ~= place then
				model.Parent = place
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
		-- objetos dos outros fora da tela (celular): só de vez em quando. O alcance cobre a órbita inteira
		local height = r * form.Height
		local away = player ~= localPlayer
			and camera ~= nil
			and QualityTier.current().Name == "Low"
			and ViewCone.hides(camera, root.Position + Vector3.new(0, height / 2, 0), height * 2)
		v.Away = if away then v.Away + 1 else 0
		if v.Away % SpinModelConfig.AwayEvery ~= 0 then
			continue
		end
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
			local bones = v.Dragons[model]
			if bones and model:IsA("Model") then
				-- voa de frente para onde vai, inclinado para dentro da curva
				local ahead = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				model:PivotTo(
					CFrame.fromMatrix(pos, ahead, Vector3.yAxis, ahead:Cross(Vector3.yAxis))
						* CFrame.Angles(orbit.DragonBank, 0, 0)
				)
				if model.Parent and (pos - camPos).Magnitude < orbit.DragonFlapDistance + r * 4 then
					DragonPose.apply(bones, model:GetScale(), t)
				end
			else
				model:PivotTo(CFrame.new(pos) * CFrame.Angles(t * 1.7 + i, -angle, t * 1.1))
			end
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
local function onFx(
	userId: number,
	id: string,
	x: number,
	z: number,
	radius: number,
	contacts: { Vector3 }?,
	stamp: number?
)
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
		ObjectArea.land(
			id,
			contacts or { Vector3.new(x, root.Position.Y, z) },
			root.Position,
			Tornado.radius(tcfg, (owner:GetAttribute("TornadoLevel") :: number?) or 1)
		)
		Feedback.play(SfxConfig.Objects[id] or "WindFx", { NoNumber = true })
	end
	local radiusOf = Tornado.radius(tcfg, (owner:GetAttribute("TornadoLevel") :: number?) or 1)
	local function skill(): boolean
		return Tornadoes.skilling(owner)
	end
	local visual = visuals[owner]
	local orbiting: PVInstance? = nil
	if visual then
		for index, equippedId in string.split(visual.Ids, ",") do
			if equippedId == id then
				orbiting = visual.Models[index]
			end
		end
	end
	if
		ObjectFx.play(id, {
			Folder = folder,
			From = root.Position,
			Tornado = radiusOf,
			At = Vector3.new(x, root.Position.Y, z),
			Radius = radius,
			Skill = skill,
			Build = buildModel,
			Owner = userId,
			Stamp = stamp,
			Home = if orbiting
				then function()
					return orbiting:GetPivot()
				end
				else nil,
			Away = if orbiting
				then function(seconds: number)
					orbiting:SetAttribute("AwayUntil", os.clock() + seconds)
				end
				else nil,
		}, contacts, Vector3.new(x, root.Position.Y, z))
	then
		return
	end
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
		Tornado = radiusOf,
		Skill = skill,
		Build = buildModel,
	})
end

-- Janela da coleção (arte em assets/ui/objects; mockup do usuário 28/11) --------------------------------------

local W, H, HEADER = 990, 540, 74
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
type Row = {
	Frame: ImageLabel,
	Sub: TextLabel,
	SetNext: (number?, { ObjectDisplay.Line }, number) -> (),
	Pieces: TextLabel,
	Button: ImageButton,
	Text: TextLabel,
	Star: ImageButton,
	StarText: TextLabel,
	SetName: (string, number?) -> (),
}

local function buildUi()
	local art = WindConfig.Art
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
	local openSkin = Hud.paint(openHit, "objects", UiConfig.LowPoly.Radius, 5)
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
	-- celular deitado: o nome da área fica separado, no meio, em cima do HP
	local regionDock = Instance.new("Frame")
	regionDock.Name = "RegionDock"
	regionDock.BackgroundTransparency = 1
	regionDock.AnchorPoint = Vector2.new(0.5, 1)
	regionDock.ZIndex = 5
	regionDock.Parent = gui
	local regionScale = Instance.new("UIScale")
	regionScale.Parent = regionDock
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
	regionLine.Size = UDim2.fromOffset(rowWidth, regionLook.Line)
	regionLine.Visible = false
	regionLine.Parent = wallet
	local regionName = Hud.caption(regionLine, "Name", "", 0, 0, rowWidth - regionLook.TextX, regionLook.Text, 4)
	regionName.AnchorPoint = Vector2.new(0, 0.5)
	regionName.Position = UDim2.new(0, regionLook.TextX, 0.5, 0)
	regionName.Size = UDim2.new(1, -regionLook.TextX - 4, 0, regionLook.Text)
	regionName.TextXAlignment = Enum.TextXAlignment.Left
	regionName.TextColor3 = Color3.fromHex(dock.Gold)
	local regionIcon = Menu.icon(regionLine, regionLook.Icon, regionLook.IconSize / 2, 0, regionLook.IconSize)
	regionIcon.Position = UDim2.new(0, regionLook.IconSize / 2, 0.5, 0)
	regionIcon.ZIndex = 6
	local function showRegion(region: { Name: string }?)
		regionLine.Visible = region ~= nil
		if region then
			regionName.Text = string.upper(region.Name)
			-- largura real do nome: com sobra à direita, o conjunto saía do centro da vida (celular)
			local size = TextService:GetTextSize(regionName.Text, 100, Enum.Font.GothamBlack, Vector2.new(1e5, 1e5))
			regionDock.Size = UDim2.fromOffset(regionLook.TextX + regionLook.Text * size.X / size.Y + 6, dock.WalletRow)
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
		local img = image("Icon", icon, UDim2.fromOffset(regionLook.IconSize, regionLook.IconSize), 6)
		img.ScaleType = Enum.ScaleType.Fit
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.new(0, img.Size.X.Offset / 2, 0.5, 0)
		img.Parent = line
		local amount = Style.heavy("Amount", "0", regionLook.Text)
		Menu.fitText(amount, rowWidth - regionLook.TextX)
		local outline = amount:FindFirstChildOfClass("UIStroke")
		if outline then -- contorno preto grosso (referência do usuário 28/11)
			outline.Thickness = 4
		end
		amount.TextScaled = true
		amount.TextXAlignment = Enum.TextXAlignment.Left
		amount.AnchorPoint = Vector2.new(0, 0.5)
		amount.Position = UDim2.new(0, regionLook.TextX, 0.5, 0)
		amount.Size = UDim2.new(1, -regionLook.TextX - 4, 0, regionLook.Text)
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
		scrapLine.Visible = Wind.unlocked(cfg, (localPlayer:GetAttribute("ObjectRank") :: number?) or 0)
		gearLine.Visible = Wind.gearsUnlocked(cfg, rebirths)
		local scrap = localPlayer:GetAttribute("Scrap") :: number?
		local gears = localPlayer:GetAttribute("Gears") :: number?
		scrapAmount.Text = commas(scrap or 0)
		gearAmount.Text = commas(gears or 0)
		scrapPop(scrap)
		gearPop(gears)
	end
	for _, name in { "Scrap", "Gears", "ObjectRank", "Rebirths" } do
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
	Style.paint(window, "windowObjects", 26)
	Style.flat(window)
	window.Parent = gui
	local windowLook, attachStage = WindowFx.stage()
	local panel = Motion.panel(window, windowLook)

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
			Free: Frame?,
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
		priceBack.Position = UDim2.fromScale(0.5, 0.86)
		priceBack.Size = UDim2.fromScale(0.76, 0.19)
		priceBack.ZIndex = 23
		priceBack.Visible = false
		Style.paint(priceBack, "shopBuy", 8, false)
		priceBack.Parent = base
		local caption = Style.heavy("Caption", `SLOT {i}`, 22)
		caption.AnchorPoint = Vector2.new(0.5, 1)
		caption.Position = UDim2.fromScale(0.5, 0.86)
		caption.Size = UDim2.fromScale(0.7, 0.19)
		caption.TextScaled = true
		caption.ZIndex = 24
		caption.Parent = base
		-- slot 2: também sai de graça num rebirth. "OR 5 (setas)" embaixo do preço
		local free: Frame? = nil
		if i == 2 then
			local row = Instance.new("Frame")
			row.Name = "FreeAtRebirth"
			row.BackgroundTransparency = 1
			row.AnchorPoint = Vector2.new(0.5, 1)
			row.Position = UDim2.fromScale(0.5, 0.89)
			row.Size = UDim2.fromScale(0.76, 0.19)
			row.ZIndex = 23
			row.Visible = false
			row.Parent = base
			local text = Style.heavy("Text", `OR {cfg.SecondSlotRebirth}`, 22)
			text.Size = UDim2.fromScale(0.62, 1)
			text.TextXAlignment = Enum.TextXAlignment.Right
			text.TextScaled = true
			text.ZIndex = 24
			text.Parent = row
			local arrows = image("Rebirth", UiConfig.Icons.Rebirth, UDim2.fromScale(0.28, 1.1), 24)
			arrows.AnchorPoint = Vector2.new(0, 0.5)
			arrows.Position = UDim2.fromScale(0.66, 0.5)
			arrows.ScaleType = Enum.ScaleType.Fit
			arrows.Parent = row
			free = row
		end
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
			Free = free,
			Caption = caption,
			Hit = hit,
			Id = nil,
		}
	end
	local iconOf: { [string]: string } = {}
	for _, object in WindConfig.Objects do
		iconOf[object.Id] = object.Icon
	end

	-- INVENTORY: grade rolável de ícones (Ui/ObjectGrid) à esquerda e o cartão do objeto escolhido à direita
	local list = Instance.new("Frame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromOffset(10, TABS + 10)
	list.Size = UDim2.new(1, -20, 1, -TABS - 20)
	list.ZIndex = 23
	list.Parent = inner
	local look = WindConfig.Inventory
	local tiles = Menu.frame(list, 0, 0, 0, 0)
	tiles.Name = "Tiles"
	tiles.ZIndex = 24
	local selectObject: (string) -> () = function() end
	local refresh: () -> () = function() end
	local picked: string? = nil -- objeto que o jogador tocou na grade (a seta das Gears espera por isso)
	local grid: ObjectGrid.Grid? = nil
	local function inventoryGrid(): ObjectGrid.Grid
		if grid then
			return grid
		end
		local made = ObjectGrid.build(tiles, look.Tiles, false, function(id)
			picked = id
			selectObject(id)
			refresh()
		end)
		made.Resize(tiles.Size.X.Offset, tiles.Size.Y.Offset)
		grid = made
		return made
	end

	local asking = false
	local justUpgraded: string? = nil -- melhorou agora: ataca quando a janela fechar
	local celebrate: (string, number) -> () = function() end -- melhora com Gears na tela (preenchido depois dos cartões)
	local upgrades: { [string]: Wind.Owned } = {}
	local function ask(name: string, id: string)
		if asking then
			return
		end
		asking = true
		local data = AttributeJson("Wind") or {}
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
					celebrate(id, receipt.Stars)
					justUpgraded = id
				end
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
	local displayCrates = table.clone(cfg.Crates)
	table.insert(displayCrates, WindConfig.OpCrate)
	for _, item in WindConfig.OpCrate.Items do
		crateOf[item.Id] = crateOf[item.Id] or WindConfig.OpCrate.Id
	end
	local crateButtons: {
		{
			Button: ImageButton,
			Cost: number,
			Crate: string,
			Amount: number,
			Text: TextLabel,
			Price: TextLabel,
			Full: string,
		}
	} =
		{}
	local opPrices = WindConfig.OpCratePrices
	local shownNewest = 0
	local focusNewest: () -> () = function() end
	local focusCrate: (number) -> () = function() end
	local focusSerial: any = nil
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
	local ensureCrates: () -> ()
	local function setTab(name: string)
		if name == "crates" then
			ensureCrates()
		end
		list.Visible = name == "inventory"
		cratesPane.Visible = name == "crates"
		CrateOdds.close()
		if name == "crates" then
			if window.Visible then
				Track.send("Menu", "CRATES")
			end
			task.defer(focusNewest)
		end
		for tabName, tab in tabButtons do
			tab.Button.Image = if tabName == name then art.ButtonBase else art.Other
		end
		refresh()
		if window.Visible then
			task.defer(WindowFx.enter, inner)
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
	attachStage({ Root = window, Header = header, Icon = chest, Tabs = tabHits :: any, Close = closeHit })
	-- Animação de abrir: a caixa balança, estoura e os objetos sorteados aparecem (cobre a janela até o OK).
	local overlay = Instance.new("Frame")
	overlay.Name = "Opening"
	overlay.BackgroundColor3 = Color3.fromRGB(8, 16, 40)
	local OVERLAY_FADE = 0.18
	overlay.BackgroundTransparency = OVERLAY_FADE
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
	local queued: { Id: string, Payload: any }? = nil -- caixa do AUTO que chegou com a anterior ainda abrindo
	local RESULT_TEXT = { new = "NEW!", star = "STAR UP!", piece = "+1 PIECE", scrap = "MAX", max = "MAX" }
	local RESULT_COLOR = { new = "#7CFF6B", star = "#FFD23C", piece = "#FFFFFF", scrap = "#9FE8FF", max = "#9FE8FF" }
	-- "scrap" = já no 5★; "max" = no 5★ sem crédito (nunca "+1 PIECE"). Scrap creditado pelo servidor aparece junto.
	local function resultText(result: any): string
		local many = if (result.Count or 1) > 1 then `x{result.Count} ` else "" -- BUY 10 junta os iguais
		if result.Result == "scrap" then
			return `{many}MAX +{result.Scrap} SCRAP`
		end
		local back = if (result.Scrap or 0) > 0 then ` +{result.Scrap} SCRAP` else ""
		return many .. (RESULT_TEXT[result.Result] or "MAX") .. back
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
	skipButton.Size = UDim2.fromOffset(260, 52)
	skipButton.Text = ""
	skipButton.BackgroundTransparency = 1
	skipButton.ZIndex = 48
	skipButton.Visible = false
	local skipLabel = Style.heavy("Label", "Click anywhere to skip", 20)
	skipLabel.Size = UDim2.fromScale(1, 1)
	skipLabel.ZIndex = 49
	skipLabel.Parent = skipButton
	skipButton.Parent = overlay
	UserInputService.InputBegan:Connect(function(input: InputObject) -- clique em qualquer parte da tela
		local kind = input.UserInputType
		if not (window.Visible and overlay.Visible) then
			return
		end
		if animating and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
			skipped = true
		end
	end)
	-- AUTO OPEN contínuo: ligar o interruptor só arma; o BUY liga o servidor (1 caixa a cada AutoCrateSeconds) e a janela mostra
	-- cada abertura com um STOP embaixo. HIDE fecha a janela e o servidor segue; TAP TO VIEW volta para a animação.
	local armed: { [string]: boolean } = {}
	local setServerAuto: (any, number?) -> boolean = function()
		return false
	end
	local stopButton, stopText = Style.artButton(
		"Stop",
		art.Buy,
		"STOP",
		UDim2.fromOffset(220, if compact then WindConfig.Compact.BuyH else 56),
		34
	)
	stopText.TextScaled = true
	stopText.AnchorPoint = Vector2.new(0.5, 0.5)
	stopText.Position = UDim2.fromScale(0.5, 0.47)
	stopText.Size = UDim2.fromScale(0.86, 0.56)
	stopButton.AnchorPoint = Vector2.new(0.5, 1)
	stopButton.Position = UDim2.new(0.5, 0, 1, -40)
	stopButton.ZIndex = 46
	stopText.ZIndex = 47
	stopButton.Visible = false
	stopButton.Parent = overlay
	local function cancelOpening()
		local wasAuto = stopButton.Visible
		stopButton.Visible = false
		if not opening and not wasAuto then
			return
		end
		gen += 1
		queued = nil
		overlay.Visible = false
		skipButton.Visible = false
		opening = false
		animating = false
	end
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Visible then
			cancelOpening()
			SkillSwap.close()
		end
	end)
	local function hideObjects()
		cancelOpening() -- invalida no início do fechamento, antes da animação do painel
		panel.Hide()
	end
	-- HIDE (só com o passe AUTO OPEN): fecha a janela durante a abertura; o servidor já entregou os objetos e a faixa do HUD os mostra
	local hideBox = CrateStripConfig.Hide
	local hideButton, hideText = Style.artButton("Hide", art.Other, "HIDE", UDim2.fromOffset(hideBox.W, hideBox.H), 34)
	hideText.TextScaled = true
	hideText.AnchorPoint = Vector2.new(0.5, 0.5)
	hideText.Position = UDim2.fromScale(0.5, 0.47)
	hideText.Size = UDim2.fromScale(0.7, 0.56)
	hideButton.AnchorPoint = Vector2.new(0.5, 1)
	-- centralizado acima da linha NEXT/BUY AGAIN (mesma altura de botão), onde não cobre cartões, X nem cabeçalho
	local function placeHide()
		local rowH = if compact then WindConfig.Compact.BuyH else 56
		local rowBottom = 40 -- deixa uma faixa abaixo do STOP para a dica de skip
		stopButton.Size = UDim2.fromOffset(220, rowH)
		stopButton.Position = UDim2.new(0.5, 0, 1, -rowBottom)
		hideButton.Size = UDim2.fromOffset(
			if compact then hideBox.CompactW else hideBox.W,
			if compact then hideBox.CompactH else hideBox.H
		)
		hideButton.Position = UDim2.new(0.5, 0, 1, -(rowBottom + rowH + hideBox.Gap))
	end
	placeHide()
	window:GetPropertyChangedSignal("Visible"):Connect(placeHide)
	hideButton.ZIndex = 48
	hideText.ZIndex = 49
	hideButton.Parent = overlay
	hideButton.Activated:Connect(function()
		cancelOpening() -- a janela fica aberta; o AUTO segue no mini painel do canto
		overlay.Visible = false
		CrateStrip.hidden()
	end)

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
		local many = count > cfg.BuyMany -- BUY 10: um cartão por prêmio, 5 em cima e 5 embaixo
		local rows = compact and count > 1 and not many -- estreito com vários prêmios: uma linha compacta por objeto
		local cardSize = if rows then UDim2.fromOffset(440, 66) else UDim2.fromOffset(200, 230)
		local spot = if rows
			then UDim2.new(0.5, 0, 0, 14 + 33 + (i - 1) * 74)
			else UDim2.fromScale(0.5 + (i - (count + 1) / 2) * 0.27, 0.4)
		local shrink = 1
		if many then
			spot = UDim2.fromScale(0.1 + (i - 1) % 5 * 0.2, if i <= 5 then 0.22 else 0.6)
			local probe = Menu.frame(overlay, 0, 0, 100, 100) -- escala da janela: AbsoluteSize vem em px de tela
			local ui = probe.AbsoluteSize.X / 100
			probe:Destroy()
			local room = overlay.AbsoluteSize / math.max(ui, 0.01)
			shrink = math.min(room.X * 0.19 / 200, room.Y * 0.35 / 230, 1)
		end
		glow(spot, tint, tier, if rows or many then 130 elseif count > 1 then 280 else 380)
		local card = Instance.new("Frame")
		card.Name = "Reveal"
		if many then
			local scaler = Instance.new("UIScale")
			scaler.Scale = shrink
			scaler.Parent = card
		end
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = if instant then spot else UDim2.new(spot.X.Scale, 0, spot.Y.Scale, spot.Y.Offset + 50)
		card.Size = if instant then cardSize else UDim2.fromOffset(0, 0)
		card.ZIndex = 43
		Style.paint(card, "windowObjectsTile", 18)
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
		Style.capText(name, if rows then 22 else 26)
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
		Style.capText(tag, if rows then 22 else 26)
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

	-- Non-blocking goal linked to the real Scrap/Gear balances.
	local coach = {
		Label = Style.heavy("Onboarding", "", 22),
		Step = nil :: ObjectCoach.Step?,
		Announced = nil :: ObjectCoach.Step?,
		Tip = nil :: string?, -- objeto da dica já mostrado
		Stale = false, -- mudou algo com a janela fechada: ao abrir, escolhe o objeto de novo
		StrongerUntil = 0, -- melhorou com Gears: até quando mostra NOW STRONGER antes do X
		Close = nil :: string?, -- acabou de equipar o 1º objeto ou de usar Gears: falta fechar (texto do RebirthGuide)
		GearsAt = nil :: number?, -- quando a seta das Gears pode começar (depois do aviso GEARS UNLOCKED!)
		Offered = {} :: { [string]: boolean }, -- preço da melhor caixa já avisada que o Scrap ainda paga
		HereUntil = 0, -- 1ª caixa com Scrap: até quando mostra onde os objetos ficam
		AgainAt = nil :: number?, -- quando pode lembrar de comprar outra caixa
		AgainOwned = 0,
		Again = false, -- a oferta da vez é esse lembrete
		OfferUntil = 0,
		OfferCrate = nil :: string?,
		OfferLast = nil :: string?, -- caixa já avisada: abrir OBJECTS volta a guiar até ela enquanto não for comprada
		OfferStage = nil :: string?,
		OfferDeadline = 0,
		OfferCooldown = 0,
		OfferOpened = false, -- a seta para a 1ª caixa nova da sessão dura até aqui
		Gift = false, -- a janela abriu sozinha com a caixa do rebirth: o OK fecha
		GiftBusy = false, -- esperando a hora de abrir a caixa do rebirth
		GiftTried = {} :: { [string]: boolean }, -- o servidor recusou: a caixa volta a esperar em CRATES, com o selo FREE
		First = false, -- abrindo a 1ª caixa do tutorial: termina com "SEE MY OBJECT", que leva ao INVENTORY
		Stage = nil :: string?, -- passo do nível 5 na tela (Onboarding.first) e quanto falta para sair da frente
		StageLeft = 0,
		StageTick = 0,
		Waited = nil :: string?, -- passo cujo tempo acabou: a vez passa para o próximo
		Scrap = nil :: ("on" | "over")?, -- lição da 1ª caixa com Scrap: avisou / o tempo da seta acabou (só volta com OBJECTS aberto)
		ScrapAt = 0, -- a seta espera o cartão YOU CAN BUY A CRATE! sair
	}
	local function stopCrateOffer()
		if coach.OfferCrate == nil then
			return
		end
		coach.OfferCrate, coach.OfferStage, coach.Again = nil, nil, false
		RebirthGuide.crateName = nil
		coach.OfferUntil, coach.OfferDeadline = 0, 0
		coach.OfferOpened = false
		coach.OfferCooldown = os.clock() + TutorialConfig.After.NewCrateCooldown
	end
	local function crateOfferStep(key: string, target: GuiObject): (string?, GuiObject?)
		local now = os.clock()
		if not coach.OfferCrate or now >= coach.OfferUntil then
			stopCrateOffer()
			return nil, nil
		end
		if coach.OfferStage ~= key then
			coach.OfferStage = key
			-- janela aberta: sem prazo aqui (o foco já some sozinho em After.Timeout por passo); fechar encerra
			coach.OfferUntil = if coach.OfferOpened
				then math.huge
				else math.min(coach.OfferDeadline, now + TutorialConfig.After.NewCrateSeconds)
		end
		return key, target
	end
	coach.Label.TextWrapped = true
	coach.Label.TextScaled = true
	coach.Label.BackgroundColor3 = Color3.fromRGB(16, 41, 66)
	coach.Label.BackgroundTransparency = 0.14
	coach.Label.TextColor3 = Color3.fromRGB(207, 242, 255)
	coach.Label.ZIndex = 25
	coach.Label.Visible = false
	coach.Label.Parent = inner
	corner(coach.Label, 8)

	-- termina só com o botão OK (sem NEXT / BUY AGAIN): no tutorial e na caixa paga em Robux
	local function onlyOk(crateDef: any): boolean
		return crateDef.Id == WindConfig.OpCrate.Id
			or coach.First
			or coach.Gift
			or localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
			or (coach.Step ~= nil and table.find(TUTORIAL_STEPS, coach.Step) ~= nil)
	end

	local function openScene(crateDef: any, results: { any }): CrateScene.Scene?
		local shown = {}
		for i, result in results do
			local object = Wind.find(cfg, result.Id) :: any
			if not object then
				return nil
			end
			shown[i] = {
				Id = result.Id,
				Name = object.Name,
				-- BUY 10: coluna estreita, só o Scrap que voltou
				Text = if #results > cfg.BuyMany and result.Result == "scrap"
					then `+{result.Scrap} SCRAP`
					else resultText(result),
				Color = Color3.fromHex(RESULT_COLOR[result.Result] or "#9FE8FF"),
				Tint = rgb(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 }),
				Tier = RARITY_TIER[object.Rarity] or 1,
			}
		end
		local auto = localPlayer:GetAttribute("AutoCrate") == crateDef.Id
		local scene = CrateScene.new(overlay, {
			Crate = crateDef.Id,
			Tint = rgb(crateDef.Color),
			Results = shown,
			Rate = if auto then CrateOpenConfig.AutoRate else 1,
			Reserve = if auto
				then CrateOpenConfig.ReserveHide + 20
				elseif onlyOk(crateDef) then CrateOpenConfig.ReserveOk
				else CrateOpenConfig.Reserve,
			Model = function(id: string): PVInstance
				return WindEffects.orbitOverride(id) or buildModel(id)
			end,
			Burst = burst,
			Bare = coach.Gift,
		})
		-- na cena nova o "Click anywhere to skip" fica na faixa dos botões, longe da caixa
		skipButton.AnchorPoint = Vector2.new(0.5, if auto or scene then 1 else 0)
		skipButton.Size = UDim2.fromOffset(260, if auto then 26 else 52)
		skipButton.Position = if auto
			then UDim2.new(0.5, 0, 1, -8)
			elseif scene then UDim2.new(0.5, 0, 1, -18)
			else UDim2.new(0.5, 0, 0.45, math.ceil(OPEN_BOX.BoxSize * 0.59) + 6)
		return scene
	end

	local openCrateAgain: (string, number) -> () = function() end -- ligado ao openCrate (definido depois)
	local function playOpening(crateDef: any, results: { { Id: string, Result: string } }, box: ImageLabel)
		gen += 1
		local mine = gen
		local alive = function()
			return mine == gen and not skipped
		end
		local t0 = os.clock()
		local base = OPEN_BOX.BoxSize
		local theme = CrateFx.theme(crateDef.Id)
		-- caixa com modelo 3D: a cena nova faz tudo até os botões; sem modelo, segue a abertura antiga
		local scene = openScene(crateDef, results)
		box.Visible = scene == nil
		local stage = Menu.frame(overlay, 0, 0, base * 1.45, base * 1.45)
		stage.Name = "OpeningCrateFx"
		stage.AnchorPoint = Vector2.new(0.5, 0.5)
		stage.Position = UDim2.fromScale(0.5, 0.45)
		stage.ZIndex = 41
		local effect = CrateFx.build(stage, theme, 41)
		local pose = RunService.Heartbeat:Connect(function()
			local e = os.clock() - t0
			stage.Visible = e < 0.85 and scene == nil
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
				if scene then
					scene.Destroy()
				end
				return
			end
			if scene then
				scene.Finish()
				placed = count
			end
			for i = placed + 1, count do
				maxTier = math.max(maxTier, placeCard(i, count, results[i], true))
			end
			animating = false
			skipButton.Visible = false
			-- AUTO OPEN ligado nesta caixa: sem NEXT/BUY AGAIN, só STOP; o resultado fica um instante e a próxima abertura o substitui
			if localPlayer:GetAttribute("AutoCrate") == crateDef.Id then
				stopButton.Visible = true
				task.delay(CrateStripConfig.Auto.Hold, function()
					if mine == gen then
						opening = false
						local nextOne = queued
						queued = nil
						if localPlayer:GetAttribute("AutoCrate") ~= crateDef.Id then
							overlay.Visible = false -- o AUTO parou nesse meio tempo: não deixa o resultado preso sem botão
						elseif nextOne then
							CrateStrip.showAuto(nextOne.Id, nextOne.Payload) -- a próxima já, sem esperar o servidor
						else
							task.delay(WindConfig.AutoCrateSeconds + 1, function() -- parado: diz o motivo
								local scrap = (localPlayer:GetAttribute("Scrap") :: number?) or 0
								if
									mine == gen
									and localPlayer:GetAttribute("AutoCrate") == crateDef.Id
									and scrap < crateDef.Price
								then
									InterfaceController.toast("AUTO OPEN: WAITING FOR SCRAP")
								end
							end)
						end
					end
				end)
				return
			end
			-- depois do tutorial: NEXT (fecha, volta para CRATES) e BUY AGAIN (o mesmo BUY da caixa; repete caixa e
			-- quantidade). No tutorial (e na caixa paga em Robux) fica o botão único "Ok" logo abaixo.
			if not onlyOk(crateDef) then
				local size = UDim2.fromOffset(220, if compact then WindConfig.Compact.BuyH else 56)
				local bottom = if compact then -8 else -24
				local nextHit, nextText = Style.artButton("Next", art.Buy, "NEXT", size, 34)
				nextText.TextScaled = true
				nextText.AnchorPoint = Vector2.new(0.5, 0.5)
				nextText.Position = UDim2.fromScale(0.5, 0.47)
				nextText.Size = UDim2.fromScale(0.86, 0.56)
				nextHit.AnchorPoint = Vector2.new(1, 1)
				nextHit.Position = UDim2.new(0.5, -8, 1, bottom)
				nextHit.ZIndex = 46
				nextText.ZIndex = 47
				nextHit.Parent = overlay
				nextHit.Activated:Once(function()
					if mine == gen then
						overlay.Visible = false
						opening = false
					end
				end)

				local cost = crateDef.Price * count
				local again, againText = Style.artButton("BuyAgain", art.Other, "BUY AGAIN", size, 24)
				again.AnchorPoint = Vector2.new(0, 1)
				again.Position = UDim2.new(0.5, 8, 1, bottom)
				again.ZIndex = 46
				againText.ZIndex = 47
				againText.TextScaled = true
				againText.Position = UDim2.fromOffset(0, 4)
				againText.Size = UDim2.new(1, 0, 0, 20)
				againText.TextXAlignment = Enum.TextXAlignment.Center
				local priceRow = Menu.frame(again, 0, 24, 0, 24)
				priceRow.Name = "Price"
				priceRow.Size = UDim2.new(1, 0, 0, 24)
				priceRow.ZIndex = 47
				local priceLayout = Instance.new("UIListLayout")
				priceLayout.FillDirection = Enum.FillDirection.Horizontal
				priceLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
				priceLayout.VerticalAlignment = Enum.VerticalAlignment.Center
				priceLayout.SortOrder = Enum.SortOrder.LayoutOrder
				priceLayout.Padding = UDim.new(0, 5)
				priceLayout.Parent = priceRow
				local token = image("ScrapIcon", art.ScrapIcon, UDim2.fromOffset(26, 26), 48)
				token.Parent = priceRow
				local formatted = (tostring(cost):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
				local priceText = Style.heavy("ScrapCost", formatted, 18)
				priceText.Size = UDim2.fromOffset(0, 23)
				priceText.AutomaticSize = Enum.AutomaticSize.X
				priceText.LayoutOrder = 1
				priceText.ZIndex = 48
				priceText.Parent = priceRow
				again.Parent = overlay
				-- mesma arte do BUY: laranja com Scrap suficiente, apagada sem; o saldo muda ao vivo
				local function sync()
					again.Image = if ((localPlayer:GetAttribute("Scrap") :: number?) or 0) >= cost
						then art.Buy
						else art.Other
				end
				local scrapWatch = localPlayer:GetAttributeChangedSignal("Scrap"):Connect(sync)
				again.Destroying:Once(function()
					scrapWatch:Disconnect()
				end)
				sync()
				again.Activated:Connect(function()
					if mine ~= gen or cratePending then
						return -- uma compra por clique (openCrate soma gen e trava com cratePending)
					end
					opening = false
					task.spawn(openCrateAgain, crateDef.Id, count)
				end)
				return
			end
			local okHit, okText = Style.artButton(
				if crateDef.Id == WindConfig.OpCrate.Id then "PaidOk" else "Ok", -- a seta do tutorial procura "Ok"
				art.Buy,
				if coach.First then "SEE MY OBJECT" else "OK",
				UDim2.fromOffset(330, if compact then WindConfig.Compact.BuyH else 66),
				34
			)
			okText.TextScaled = true -- "SEE MY OBJECT" cabe dentro do botão
			okText.AnchorPoint = Vector2.new(0.5, 0.5)
			okText.Position = UDim2.fromScale(0.5, 0.47)
			okText.Size = UDim2.fromScale(0.86, 0.56)
			okHit.AnchorPoint = Vector2.new(0.5, 1)
			okHit.Position = UDim2.new(0.5, 0, 1, if compact then -8 else -24)
			okHit.ZIndex = 46
			okText.ZIndex = 47
			okHit.Parent = overlay
			okHit.Activated:Once(function()
				if mine == gen then
					if coach.Gift then
						hideObjects() -- veio sozinha: volta direto ao jogo, o OBJECTS fica avisando
						return
					end
					overlay.Visible = false
					opening = false
					local first = coach.First
					coach.First = false
					if first or coach.Step == "equip" then
						if first and coach.Step ~= "equip" then
							coach.Close = "CloseNew" -- já tem um objeto equipado: mostra o inventário e manda fechar
							coach.HereUntil = os.clock() + TutorialConfig.After.EquipHereSeconds
							coach.AgainAt = os.clock() + TutorialConfig.After.CrateAgainAfter
						end
						if first and (localPlayer:GetAttribute("WindEquipped") or "") == "" then
							coach.Close, coach.Waited = nil, nil -- passou do EQUIP sem equipar: agora ensina
						end
						setTab("inventory")
						if results[1] then
							selectObject(results[1].Id)
							refresh()
						end
					end
				end
			end)
		end

		if scene then
			scene.Run(alive)
			finish()
			return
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

	-- mostra na janela a abertura que o servidor já confirmou
	local function present(crateDef: any, payload: any)
		for _, child in overlay:GetChildren() do
			if child ~= skipButton and child ~= hideButton and child ~= stopButton then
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
		if localPlayer:GetAttribute("CratesBlocked") == true then
			InterfaceController.toast(WindConfig.CrateBlocked)
			return
		end
		coach.First = coach.Step == "buy" -- guardado já: a compra confirmada muda o passo antes da animação acabar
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
		-- o servidor já entregou: a faixa do HUD mostra o ganho mesmo se a janela foi fechada (HIDE) durante a espera
		if finished and ok and success and type(payload) == "table" then
			CrateStrip.push(crateId, payload)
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
		present(crateDef, payload)
	end

	-- OP CRATE (Robux): o recibo chega com a tela de compra do Roblox ainda por cima. A abertura espera o jogador fechá-la.
	local paying = false
	local function payOpCrate(product: any)
		paying = product ~= nil and product.ProductId ~= 0
		buyProduct(product)
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function()
		paying = false
	end)

	-- AUTO OPEN com a janela de caixas aberta (ex.: depois de TAP TO VIEW): cada abertura do servidor roda a animação normal
	CrateStrip.showAuto = function(crateId: string, payload: any)
		if type(payload) ~= "table" or #payload == 0 then
			return
		end
		local isPaid = crateId == WindConfig.OpCrate.Id
		if isPaid then
			task.wait(0.2) -- o aviso da compra chega junto: a animação dela toca antes da abertura
		end
		while isPaid and (paying or opening or cratePending or PurchaseFx.busy()) do
			task.wait(0.1)
		end
		if
			not window.Visible
			or not panel.IsOpen()
			or not cratesPane.Visible
			or (CrateStrip.isHidden() and not isPaid)
		then
			return
		end
		if opening or cratePending then
			queued = { Id = crateId, Payload = payload } -- abre assim que a atual terminar
			return
		end
		local crateDef: any = if isPaid then WindConfig.OpCrate else nil
		for _, def in cfg.Crates do
			if def.Id == crateId then
				crateDef = def
			end
		end
		if not crateDef then
			return
		end
		gen += 1
		opening = true
		present(crateDef, payload)
	end

	local autoCfg = CrateStripConfig.Auto
	local function ownsAuto(): boolean
		local text = localPlayer:GetAttribute("Passes")
		local okJson, value = pcall(function()
			return HttpService:JSONDecode(text :: string)
		end)
		return type(text) == "string" and okJson and type(value) == "table" and value[autoCfg.Key] == true
	end
	-- HIDE só com o AUTO rodando: sem ele a abertura termina só com NEXT / BUY AGAIN
	local function fitHide()
		hideButton.Visible = localPlayer:GetAttribute(autoCfg.Attribute) ~= nil
	end
	fitHide()
	localPlayer:GetAttributeChangedSignal(autoCfg.Attribute):Connect(fitHide)
	-- liga/desliga o laço do servidor; devolve se o servidor aceitou (recusa vira aviso)
	setServerAuto = function(wanted: any, amount: number?): boolean
		local okCall, success, reason = pcall(function()
			return Remotes.func(Remotes.Names.Functions.AutoCrate):InvokeServer(wanted, amount)
		end)
		if okCall and success == false and type(reason) == "string" then
			InterfaceController.toast(string.upper(reason))
		end
		return okCall and success == true
	end
	local function autoOpenClick(crateId: string)
		if localPlayer:GetAttribute("CratesBlocked") == true then
			return
		end
		if not ownsAuto() then
			PassModal.offer(autoCfg.Key)
			return
		end
		if localPlayer:GetAttribute(autoCfg.Attribute) == crateId then -- já rodando: desligar para
			armed[crateId] = nil
			setServerAuto(false)
		elseif armed[crateId] then
			armed[crateId] = nil
		else
			armed[crateId] = true
			InterfaceController.toast("AUTO OPEN ON - PRESS BUY", nil, true)
		end
		refresh()
	end
	-- BUY com o AUTO armado: liga o laço do servidor; a janela espera a 1ª abertura (até AutoCrateSeconds) com STOP embaixo
	local function startAuto(def: any, amount: number)
		if opening or cratePending or not ownsAuto() then
			return
		end
		cratePending = true
		CrateStrip.shown()
		task.spawn(function()
			local ok = setServerAuto(def.Id, amount)
			cratePending = false
			if not ok or not window.Visible then
				return
			end
			armed[def.Id] = nil
			stopButton.Visible = true -- aparece junto com a abertura (nada de caixa parada esperando)
			refresh()
			local first = queued
			queued = nil
			if first then
				CrateStrip.showAuto(first.Id, first.Payload)
			else
				task.delay(1.5, function()
					local scrap = (localPlayer:GetAttribute("Scrap") :: number?) or 0
					if not opening and localPlayer:GetAttribute("AutoCrate") == def.Id and scrap < def.Price then
						InterfaceController.toast("AUTO OPEN: WAITING FOR SCRAP")
					end
				end)
			end
		end)
	end
	stopButton.Activated:Connect(function()
		table.clear(armed)
		stopButton.Visible = false
		if not opening then
			overlay.Visible = false -- sem abertura em andamento: fecha a espera; a que está rodando termina normal
		end
		task.spawn(setServerAuto, false)
		refresh()
	end)
	localPlayer:GetAttributeChangedSignal(autoCfg.Attribute):Connect(function()
		if localPlayer:GetAttribute(autoCfg.Attribute) == nil then -- o servidor parou (sem saldo, tudo no máximo, passe, restrição)
			stopButton.Visible = false
			if not opening then
				overlay.Visible = false
			end
		end
	end)
	local function syncAuto(view: any, def: any, visible: boolean)
		if not view.Auto then
			return
		end
		view.Auto.Root.Visible = visible and view.AutoFits ~= false
		if not visible then
			return
		end
		local have = ownsAuto()
		local on = have and (localPlayer:GetAttribute(autoCfg.Attribute) == def.Id or armed[def.Id] == true)
		if have then
			view.Auto.Set(on, if on then "ON" else "OFF", false)
		else
			view.Auto.Set(false, "OFF", false)
		end
	end

	type CrateView = {
		Card: Frame,
		Header: TextLabel,
		Hero: Frame,
		Fx: CrateFx.Rig,
		Icon: ImageLabel,
		Odds: TextLabel,
		Lock: TextLabel,
		FreeEdge: Frame,
		Chips: { { Chip: Frame, Icon: ImageLabel, Text: TextLabel, Rarity: TextLabel } },
		Buys: { ImageButton },
		Blocked: ImageButton,
		Auto: PassSwitch.Switch?,
		PaidNote: TextLabel?,
		AutoFits: boolean?,
	}
	local crateViews: { CrateView } = {}
	local function buildCrate(index: number, crateDef: any)
		local paid = crateDef.Id == WindConfig.OpCrate.Id
		local view: CrateView = {} :: any
		view.Chips, view.Buys = {}, {}
		local card = Instance.new("Frame")
		card.Name = crateDef.Id
		card.LayoutOrder = index * 2 -- o ímpar seguinte é da gaveta CHANCES (CrateOdds)
		card.Size = UDim2.new(0, WindConfig.Compact.CardWide, 1, 0)
		card.ZIndex = 24
		Style.paint(card, "windowObjectsTile", 18)
		card.Parent = cratesPane
		view.Card = card
		WindowFx.card(card, index)
		local theme = CrateFx.theme(crateDef.Id)
		-- nome direto no card (posição e tamanho em applyLayout); a arte grande logo abaixo já mostra a caixa
		local cardName = Style.heavy("Name", crateDef.Name, 20)
		cardName.ZIndex = 26
		cardName.Parent = card
		view.Header = cardName
		local hero = Menu.frame(card, 0, 0, 138, 132)
		hero.Name = "CrateHero"
		hero.ZIndex = 25
		view.Hero = hero
		view.Fx = CrateFx.build(hero, theme, 25)
		local crateIcon = image("Icon", crateDef.Icon, UDim2.fromScale(0.94, 0.94), 27)
		crateIcon.ScaleType = Enum.ScaleType.Fit
		crateIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		crateIcon.Parent = hero
		view.Icon = crateIcon
		CrateFx.pose(view.Fx, crateIcon, 0, true)
		-- chances (ODDS, exigência de item pago aleatório): um quadradinho por objeto com o ícone e a % real
		local percents: { [string]: number } = {}
		for _, odd in Wind.crateOdds(crateDef :: any) do
			percents[odd.Id] = odd.Percent
		end
		local oddsTitle = Style.label("Odds", "CHANCES", 18)
		oddsTitle.AnchorPoint = Vector2.new(0.5, 0)
		oddsTitle.Position = UDim2.new(0.5, 0, 0, 268)
		oddsTitle.Size = UDim2.new(1, -16, 0, 22)
		oddsTitle.TextColor3 = Color3.fromRGB(255, 228, 90)
		oddsTitle.ZIndex = 26
		oddsTitle.Parent = card
		-- CHANCES: botão que abre, do lado do cartão, a folha com nome, raridade e % de cada objeto
		CrateOdds.attach(card, oddsTitle, crateDef, percents, function(width, owner)
			cratesPane.CanvasSize =
				UDim2.fromOffset(#displayCrates * cardStep - 10 + (if width > 0 then width + 10 else 0), 0)
			if width <= 0 then
				return
			end
			-- rola só o que faltar para a folha aparecer inteira, sem esconder a caixa dela
			local k = owner.AbsoluteSize.X / owner.Size.X.Offset
			local left = owner.AbsolutePosition.X - cratesPane.AbsolutePosition.X
			local missing = left + owner.AbsoluteSize.X + (width + 10) * k - cratesPane.AbsoluteWindowSize.X
			local shift = math.min(math.max(missing, 0), math.max(left, 0))
			if shift > 0 then
				local to = Vector2.new(cratesPane.CanvasPosition.X + shift, 0)
				TweenService:Create(cratesPane, TweenInfo.new(0.28, Enum.EasingStyle.Quint), { CanvasPosition = to })
					:Play()
			end
		end)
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
			local rarityText = Style.label("Rarity", if paid then object.Name else object.Rarity, 12)
			rarityText.AnchorPoint = Vector2.new(0.5, 0)
			rarityText.Position = UDim2.new(0.5, 0, 0, 3)
			rarityText.Size = UDim2.new(1, 2, 0, 15)
			rarityText.TextColor3 = Color3.new(1, 1, 1):Lerp(tint, 0.68)
			rarityText.ZIndex = 26
			local rarityLimit = rarityText:FindFirstChildOfClass("UITextSizeConstraint")
			if rarityLimit then
				rarityLimit.MinTextSize = 8 -- "Uncommon" e "Legendary" não cabem na ficha com o piso de 14
			end
			rarityText.TextScaled = true
			rarityText.Parent = chip
			local chipIcon = image("Icon", object.Icon, UDim2.fromOffset(48, 48), 27)
			chipIcon.AnchorPoint = Vector2.new(0.5, 0)
			chipIcon.Position = UDim2.new(0.5, 0, 0, 19)
			chipIcon.Parent = chip
			local chipText = Style.heavy("Chance", CrateOdds.percent(percents[item.Id] or 0), 22)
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
		-- caixa grátis (presente do rebirth): selo e borda verdes
		-- borda por dentro: a lista de caixas corta o que passa do cartão
		local edge = Instance.new("Frame")
		edge.Name = "FreeEdge"
		edge.BackgroundTransparency = 1
		edge.Position = UDim2.fromOffset(4, 4)
		edge.Size = UDim2.new(1, -8, 1, -8)
		edge.ZIndex = 28
		edge.Visible = false
		local line = Instance.new("UIStroke")
		line.Color = FREE_GREEN
		line.Thickness = 4
		line.Parent = edge
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 15)
		round.Parent = edge
		edge.Parent = card
		view.FreeEdge = edge
		openCrateAgain = openCrate
		local amounts: { number } = if paid then WindConfig.OpCrateAmounts else { 1, cfg.BuyMany }
		local buyGap = if paid then 6 else 12
		local buyInset = -(16 + (#amounts - 1) * buyGap) / #amounts
		for i, amount in amounts do
			local plannedPrice = if paid then opPrices[amount] else nil
			local cost = crateDef.Price * amount
			local buy, buyText = Style.artButton(
				"Buy",
				if paid then art.RobuxBuy else art.Other,
				"BUY " .. amount,
				UDim2.new(1 / #amounts, buyInset, 0, 56),
				24
			)
			buy.AnchorPoint = Vector2.new(0, 1)
			buy.Position = UDim2.new((i - 1) / #amounts, 8 + (i - 1) * (buyInset + buyGap), 1, -8)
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
			if not paid then
				local token = image("ScrapIcon", art.ScrapIcon, UDim2.fromOffset(26, 26), 27)
				token.Parent = priceRow
			end
			local formatted = (tostring(cost):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
			local priceText = Style.heavy(
				"ScrapCost",
				if plannedPrice then Style.Robux .. " " .. tostring(plannedPrice) else formatted,
				18
			)
			priceText.Size = UDim2.fromOffset(0, 23)
			priceText.AutomaticSize = Enum.AutomaticSize.X
			priceText.LayoutOrder = 1
			priceText.ZIndex = 27
			priceText.Parent = priceRow
			buy.Parent = card
			table.insert(view.Buys, buy)
			if paid then
				local product = productByKey("OpCrate" .. amount)
				local function show()
					priceText.Text = `{Style.Robux} {priceOf(product)}`
				end
				show()
				ReplicatedStorage:GetAttributeChangedSignal(Prices.attr(product.Key)):Connect(show)
				buy.Activated:Connect(function()
					payOpCrate(product)
				end)
			else
				table.insert(crateButtons, {
					Button = buy,
					Cost = cost,
					Crate = crateDef.Id,
					Amount = amount,
					Text = buyText,
					Price = priceText,
					Full = formatted,
				})
				buy.Activated:Connect(function()
					if armed[crateDef.Id] and localPlayer:GetAttribute("AutoCrate") ~= crateDef.Id then
						startAuto(crateDef, amount)
						return
					end
					openCrate(crateDef.Id, amount)
				end)
			end
		end
		-- item aleatório pago proibido para este jogador: no lugar dos BUY, um botão apagado que diz por quê
		local blocked, blockedText =
			Style.artButton("Blocked", art.Other, WindConfig.CrateBlocked, UDim2.new(1, -16, 0, 56), 20)
		blocked.AnchorPoint = Vector2.new(0.5, 1)
		blocked.Position = UDim2.new(0.5, 0, 1, -8)
		blocked.ZIndex = 25
		blocked.Interactable = false
		blocked.Visible = false
		blockedText.ZIndex = 26
		blockedText.AnchorPoint = Vector2.new(0.5, 0.5)
		blockedText.Position = UDim2.fromScale(0.5, 0.5)
		blockedText.Size = UDim2.new(1, -20, 1, -12)
		blockedText.TextScaled = true
		blockedText.TextWrapped = true
		blockedText.TextXAlignment = Enum.TextXAlignment.Center
		blocked.Parent = card
		view.Blocked = blocked
		-- AUTO OPEN (passe AutoCrate): vale para esta caixa; sem o passe mostra OFF e o clique abre a compra
		if paid then
			local note =
				Style.label("PaidNote", `MAX COPY: {WindConfig.OpCrateMaxCopyScrap // 1000}K SCRAP (PER CRATE)`, 14)
			note.TextScaled = true
			note.TextWrapped = true
			note.ZIndex = 26
			note.Parent = card
			view.PaidNote = note
		else
			local auto = PassSwitch.new(card, "AUTO OPEN", 27)
			view.Auto = auto
			auto.Hit.Activated:Connect(function()
				autoOpenClick(crateDef.Id)
			end)
		end
		table.insert(crateViews, view)
	end

	-- Tela estreita: a janela encolhe para a tela (escala fixa), cabeçalho e abas compactos, caixas em vitrine
	-- horizontal (a próxima caixa aparece pela borda), BUY com alvo >= 44 px. Largo: mesmas medidas de sempre.
	local K = WindConfig.Compact
	-- tela muito baixa (~280 px úteis): encolhe mais um pouco para o BUY não cobrir as chances da caixa
	local function compactScale(area: Vector2): number
		return UiLayout.objectsScale(area.X, area.Y, K)
	end
	local function applyLayout(c: boolean, area: Vector2)
		compact = c
		placeHide()
		window.Size = if c
			then UDim2.fromOffset(
				math.min(W, (area.X - 12) / compactScale(area)),
				math.min(H, (area.Y - 12) / compactScale(area))
			)
			else UDim2.fromOffset(W, H)
		local head = if c then K.Header else HEADER
		local tabsBottom = if c then K.Tabs + 4 else TABS + 10
		local coachHeight = if c then K.CoachH else 34
		-- celular deitado: a dica fica ao lado das abas; numa linha própria, o BUY das caixas subia em cima das chances
		local coachRoom = window.Size.X.Offset - 20 - K.CoachX - 12
		local beside = c and coachRoom >= K.CoachMinW
		coach.Label.Position = if beside then UDim2.fromOffset(K.CoachX, 4) else UDim2.fromOffset(12, tabsBottom)
		coach.Label.Size = if beside then UDim2.fromOffset(coachRoom, 52) else UDim2.new(1, -28, 0, coachHeight)
		local top = tabsBottom + (if coach.Label.Visible and not beside then coachHeight + 4 else 0) -- onde começam lista e caixas dentro de Inner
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
		slotCol.Visible = not c and not coach.Gift
		list.Position = UDim2.fromOffset(10, top)
		list.Size = UDim2.new(1, -20, 1, -top - 10)
		local gridW = window.Size.X.Offset + inner.Size.X.Offset - 20 - look.DetailW - look.Gap
		local gridH = window.Size.Y.Offset + inner.Size.Y.Offset - top - 10
		tiles.Size = UDim2.fromOffset(gridW, gridH)
		if grid then
			grid.Resize(gridW, gridH)
		end
		CrateOdds.close()
		cratesPane.Position = UDim2.fromOffset(10, top)
		cratesPane.Size = UDim2.new(1, -20, 1, -top - 10)
		cratesPane.ScrollBarThickness = 6
		cardStep = (if c then K.CardW else K.CardWide) + 10
		cratesPane.CanvasSize = UDim2.fromOffset(#displayCrates * cardStep - 10, 0)
		for i, hit in tabHits do
			local w = if c then 200 else 230
			hit.Size = UDim2.fromOffset(w, if c then 52 else 46)
			hit.Position = UDim2.fromOffset(12 + (i - 1) * (w + 12), if c then 4 else 6)
		end

		local m: any = if c then WindConfig.CrateCard.Compact else WindConfig.CrateCard.Wide
		local place = UiLayout.crateCard(gridH, c, WindConfig.CrateCard, K.BuyH)
		for _, v in crateViews do
			v.Card.Size = UDim2.new(0, if c then K.CardW else K.CardWide, 1, 0)
			v.Header.Position = UDim2.fromOffset(7, m.NameY)
			v.Header.Size = UDim2.new(1, -14, 0, m.NameH)
			local anchor = if c then Vector2.zero else Vector2.new(0.5, 0)
			v.Hero.AnchorPoint = anchor
			v.Hero.Position = if c then UDim2.fromOffset(m.HeroX, place.HeroY) else UDim2.new(0.5, 0, 0, place.HeroY)
			v.Hero.Size = UDim2.fromOffset(m.HeroW, place.HeroH)
			v.Odds.AnchorPoint = anchor
			v.Odds.Position = if c then UDim2.fromOffset(m.ChipX, place.OddsY) else UDim2.new(0.5, 0, 0, place.OddsY)
			v.Odds.Size = UDim2.fromOffset(if c then 104 else 130, m.OddsH)
			v.Odds.TextSize = if c then 13 else 16
			for i, entry in v.Chips do
				entry.Chip.AnchorPoint = anchor
				entry.Chip.Position = if c
					then UDim2.fromOffset(m.ChipX + (i - 1) * m.ChipStep, place.ChipY)
					else UDim2.new(0.5, (i - 2) * m.ChipStep, 0, place.ChipY)
				entry.Chip.Size = UDim2.fromOffset(m.ChipW, m.ChipH)
				local iconSize = if c then 34 else 46
				-- nome longo (Mini Black Hole, na caixa OP): 2 linhas, ícone menor e mais baixo
				local two = #entry.Rarity.Text > 10
				entry.Rarity.Size = UDim2.new(1, 2, 0, if two then 24 else 15)
				entry.Rarity.TextWrapped = true
				entry.Icon.Position = UDim2.new(0.5, 0, 0, if two then 25 else 19)
				local side = if two then iconSize - (if c then 4 else 8) else iconSize
				entry.Icon.Size = UDim2.fromOffset(side, side)
				entry.Text.TextSize = if c then 17 else 20
				entry.Rarity.TextSize = if c then 11 else 12
			end
			v.Blocked.Size = UDim2.new(1, -16, 0, if c then K.BuyH else m.BuyH)
			v.Blocked.Position = UDim2.new(0.5, 0, 1, -m.Bottom)
			local n = #v.Buys
			local gap = if n > 2 then 6 else 12
			local inset = -(16 + (n - 1) * gap) / n
			for i, buy in v.Buys do
				buy.Size = UDim2.new(1 / n, inset, 0, if c then K.BuyH else m.BuyH)
				buy.Position = UDim2.new((i - 1) / n, 8 + (i - 1) * (inset + gap), 1, -m.Bottom)
			end
			-- AUTO OPEN: largo = faixa entre a arte e as chances (a arte encolhe); celular = faixa livre embaixo das chances
			v.Odds.Visible = true
			local auto = if v.Auto then v.Auto.Root else v.PaidNote
			if not auto then
				continue
			end
			if v.Auto and not c then
				-- largo: o AUTO OPEN fica DENTRO da parte ressaltada (a arte da caixa), embaixo; a caixa encolhe para dar lugar
				local strip = autoCfg.WideH + 4
				auto.Parent = v.Hero
				auto.AnchorPoint = Vector2.new(0.5, 1)
				auto.Size = UDim2.fromOffset(K.CardWide - 28, autoCfg.WideH) -- largura do cartão, não só da arte
				auto.Position = UDim2.fromScale(0.5, 1)
				v.Icon.Size = UDim2.new(1, 0, 1, -strip)
				local name = auto:FindFirstChild("Title") :: TextLabel?
				if name then
					name.Text = "AUTO OPEN"
				end
				v.Fx.IconY = UDim.new(0.5, -strip / 2)
				v.AutoFits = true
				continue
			end
			if v.Auto then -- celular: faixa embaixo, no cartão (a arte volta ao tamanho cheio)
				auto.Parent = v.Card
				v.Icon.Size = UDim2.fromScale(0.94, 0.94)
				v.Fx.IconY = UDim.new(0.46, 0)
			end
			auto.AnchorPoint = Vector2.new(0.5, 0)
			if c then
				local y = math.max(place.HeroY + place.HeroH, place.ChipY + m.ChipH) + 6
				local room = place.BuyY - 6 - y
				auto.Size = UDim2.new(1, -16, 0, math.min(autoCfg.CompactH, room))
				auto.Position = UDim2.new(0.5, 0, 0, y)
				local fits = room >= autoCfg.CompactMinH
				v.AutoFits = fits or v.Auto ~= nil
				local name = auto:FindFirstChild("Title") :: TextLabel?
				if name then
					name.Text = if fits then "AUTO OPEN" else "AUTO"
				end
				-- caixa OP: sem faixa livre, o limite de cópias ocupa a linha do DROP ODDS (as fichas já mostram as chances)
				local note = v.PaidNote
				if note then
					note.Text =
						`MAX COPY: {WindConfig.OpCrateMaxCopyScrap // 1000}K SCRAP{if fits then " (PER CRATE)" else ""}`
					v.Odds.Visible = fits
					if not fits then
						auto.Size = UDim2.new(1, -120, 0, m.OddsH)
						auto.Position = UDim2.new(0.5, 52, 0, place.OddsY)
					end
				end
				-- sem faixa livre: o AUTO vira o 1º botão da linha do BUY
				if v.Auto and not fits then
					local w = autoCfg.RowW
					auto.AnchorPoint = Vector2.new(0, 1)
					auto.Size = UDim2.fromOffset(w, K.BuyH)
					auto.Position = UDim2.new(0, 8, 1, -m.Bottom)
					local cut = -(w + 22 + 6 * (n - 1)) / n
					for i, buy in v.Buys do
						buy.Size = UDim2.new(1 / n, cut, 0, K.BuyH)
						buy.Position = UDim2.new((i - 1) / n, w + 14 + (i - 1) * (cut + 6), 1, -m.Bottom)
					end
				end
			else
				local y = place.OddsY - 4 - autoCfg.WideH
				v.Hero.Size = UDim2.fromOffset(m.HeroW, math.max(40, math.min(place.HeroH, y - 2 - place.HeroY)))
				auto.Size = UDim2.new(1, -28, 0, autoCfg.WideH)
				auto.Position = UDim2.new(0.5, 0, 0, y)
				v.AutoFits = true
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
	ensureCrates = function()
		if #crateViews == 0 then
			for index, def in displayCrates do
				buildCrate(index, def)
			end
			applyLayout(compact, gui.AbsoluteSize)
		end
	end
	setTab("inventory")
	-- a caixa mais nova que o jogador pode comprar fica à vista; as anteriores ficam à esquerda (rola) e as próximas,
	-- travadas, à direita
	focusCrate = function(index: number)
		local view = crateViews[index]
		if not view then
			return
		end
		local serial = {}
		focusSerial = serial
		local function apply(): number
			-- As posições absolutas incluem a escala da janela no celular e no PC.
			local card = view.Card
			local x = Tutorial.focusScroll(
				cratesPane.CanvasPosition.X,
				card.AbsolutePosition.X,
				card.AbsoluteSize.X,
				cratesPane.AbsolutePosition.X,
				cratesPane.AbsoluteWindowSize.X,
				cratesPane.AbsoluteCanvasSize.X - cratesPane.AbsoluteWindowSize.X
			)
			cratesPane.CanvasPosition = Vector2.new(x, 0)
			return cratesPane.CanvasPosition.X
		end
		local at = apply()
		task.delay(0.5, function() -- janela já no tamanho final; quem rolou nesse meio-tempo fica onde está
			if focusSerial == serial and math.abs(cratesPane.CanvasPosition.X - at) < 1 then
				apply()
			end
		end)
	end
	focusNewest = function()
		focusCrate(shownNewest)
	end

	local rows: { [string]: Row } = {}
	local shown: string? = nil
	celebrate = function(id, rank)
		local object, row = objectOf(id), rows[id]
		if object and row then
			UpgradePop.show(row.Frame, {
				Icon = object.Icon,
				Stars = rank,
				MaxStars = cfg.MaxStars,
				Gains = ObjectDisplay.rich(ObjectDisplay.gains(object, math.max(rank - 1, 1))),
			})
		end
	end
	-- cartão: ícone, nome, estrelas + peças, efeito e botões embaixo; tudo cabe na altura da lista
	local function buildRow(object: typeof(ObjectGrid.List[1]))
		local row = image(object.Id, art.Row, UDim2.new(0, look.DetailW, 1, 0), 24)
		row.AnchorPoint = Vector2.new(1, 0)
		row.Position = UDim2.fromScale(1, 0)
		row.Visible = false
		row.ScaleType = Enum.ScaleType.Slice
		row.SliceCenter = Rect.new(24, 24, 744, 72)
		row.Parent = list

		local icon = image("Icon", object.Icon, UDim2.fromOffset(look.Icon, look.Icon), 25)
		icon.Position = UDim2.fromOffset(look.Pad, look.Pad)
		icon.Parent = row

		local textX = look.Pad * 2 + look.Icon
		local label = Style.heavy("Name", "", 32)
		label.RichText = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Position = UDim2.fromOffset(textX, look.Pad)
		label.Size = UDim2.new(1, -textX - look.Pad, 0, look.NameH)
		label.TextWrapped = false
		label.TextScaled = true
		Style.capText(label, 28, 13)
		label.ZIndex = 25
		label.Parent = row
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
			group.Position = UDim2.fromOffset(textX, look.StarsY)
			group.ZIndex = 26
			group.Parent = row
			strip = group
			for i = 1, cfg.MaxStars do
				local badge =
					SvgIcons.image(group, "Rank" .. i, UDim2.fromOffset(ar.InventoryStar, ar.InventoryStar), 26)
				badge.Position = UDim2.fromOffset((i - 1) * (ar.InventoryStar + ar.InventoryGap), 0)
				badges[i] = badge
				badge:GetPropertyChangedSignal("IsLoaded"):Connect(updateName)
			end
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
		sub.RichText = true
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextYAlignment = Enum.TextYAlignment.Top
		local about = Instance.new("Frame") -- tópicos em cima, próxima estrela embaixo
		about.Name = "About"
		about.BackgroundTransparency = 1
		about.ZIndex = 25
		about.Parent = row
		sub.ZIndex = 25
		sub.TextWrapped = true
		sub.TextScaled = true
		Style.capText(sub, 22, 11)
		sub.Parent = about
		local nextRow = Instance.new("Frame")
		nextRow.Name = "NextStar"
		nextRow.BackgroundTransparency = 1
		nextRow.AnchorPoint = Vector2.new(0, 1)
		nextRow.ZIndex = 25
		nextRow.Parent = about
		local function rankStar(): (ImageLabel, TextLabel)
			local star = image("Star", UiConfig.Icons.Star, UDim2.new(), 25)
			star.AnchorPoint = Vector2.new(0, 0.5)
			star.Parent = nextRow
			local rank = Style.heavy("Rank", "", 19)
			rank.Size = UDim2.fromScale(1, 1.06) -- o miolo da estrela fica um pouco abaixo do meio
			rank.ZIndex = 26
			rank.Parent = star
			return star, rank
		end
		local starNow, rankNow = rankStar()
		local starNext, rankNext = rankStar()
		local arrow = Style.heavy("Arrow", "→", 50)
		arrow.ZIndex = 25
		arrow.Parent = nextRow
		local gainText = Style.heavy("Gains", "", 19)
		gainText.RichText = true
		gainText.TextXAlignment = Enum.TextXAlignment.Left
		gainText.ZIndex = 25
		gainText.TextWrapped = true
		gainText.TextScaled = true
		Style.capText(gainText, 19, 8)
		gainText.Parent = nextRow
		-- rank = estrelas de hoje (nil: não é seu ou já está no máximo)
		local function setNext(rank: number?, gains: { ObjectDisplay.Line }, topics: number)
			local small = look.Compact
			local top = if compact then small.SubY else look.SubY
			about.Position = UDim2.fromOffset(look.Pad, top)
			about.Size = UDim2.new(1, -2 * look.Pad, 1, -top - look.ButtonH - 2 * look.Pad)
			nextRow.Visible = rank ~= nil
			if not rank then
				sub.Size = UDim2.fromScale(1, 1)
				return
			end
			if compact then
				sub.Size = UDim2.fromScale(small.Topics, 1)
				nextRow.Size = UDim2.fromScale(1 - small.Topics, 1)
				nextRow.Position = UDim2.fromScale(small.Topics, 1)
			else
				local share = math.clamp(#gains / (#gains + topics), look.NextShare[1], look.NextShare[2])
				sub.Size = UDim2.fromScale(1, 1 - share)
				nextRow.Size = UDim2.fromScale(1, share)
				nextRow.Position = UDim2.fromScale(0, 1)
			end
			local size = if compact then small.NextStar else look.NextStar
			local gap = if compact then small.NextArrow else look.NextArrow
			local gainsX = 2 * size + gap + (if compact then small.NextGap else look.NextGap)
			starNow.Size = UDim2.fromOffset(size, size)
			starNow.Position = UDim2.fromScale(0, 0.5)
			starNext.Size = starNow.Size
			starNext.Position = UDim2.new(0, size + gap, 0.5, 0)
			rankNow.TextSize = size * 0.42
			rankNext.TextSize = size * 0.42
			arrow.TextSize = gap * 1.45
			arrow.Position = UDim2.fromOffset(size, 0)
			arrow.Size = UDim2.new(0, gap, 1, 0)
			gainText.Position = UDim2.fromOffset(gainsX, 0)
			gainText.Size = UDim2.new(1, -gainsX, 1, 0)
			rankNow.Text, rankNext.Text = tostring(rank), tostring(rank + 1)
			gainText.Text = if #gains > 0 then ObjectDisplay.rich(gains) else "SAME BUFF"
		end
		local pieces = Style.heavy("Pieces", "", 15)
		pieces.TextXAlignment = Enum.TextXAlignment.Left
		pieces.TextColor3 = Color3.fromRGB(224, 234, 255)
		local piecesX = textX + (ar.InventoryStar + ar.InventoryGap) * cfg.MaxStars + look.Pad
		pieces.Position = UDim2.fromOffset(piecesX, look.StarsY)
		pieces.Size = UDim2.new(1, -piecesX - look.Pad, 0, ar.InventoryStar)
		pieces.ZIndex = 25
		pieces.Parent = row

		local button, text = Style.artButton("Action", art.Locked, "", UDim2.new(), 24)
		button.AnchorPoint = Vector2.new(1, 1)
		button.Position = UDim2.new(1, -look.Pad, 1, -look.Pad)
		button.ZIndex = 25
		text.ZIndex = 26
		button.Parent = row
		-- Gears: +1★ direto (só aparece com o objeto, Gears abertos e abaixo de 5★)
		-- botão +1★: "+1 ★" em cima, engrenagem + preço embaixo; amarelo só se dá para comprar
		local starHit, starTop =
			Style.artButton("Star", art.Buy, "", UDim2.new(look.StarW, -look.Pad, 0, look.ButtonH), 19)
		starHit.AnchorPoint = Vector2.new(0, 1)
		starHit.Position = UDim2.new(0, look.Pad, 1, -look.Pad)
		starHit.ZIndex = 25
		starHit.Parent = row
		-- duas linhas centradas na face do botão (a arte tem moldura em cima e sombra embaixo)
		local face = Instance.new("Frame")
		face.Name = "Face"
		face.BackgroundTransparency = 1
		face.Position = UDim2.fromScale(0.08, 0.09)
		face.Size = UDim2.fromScale(0.84, 0.74)
		face.ZIndex = 26
		face.Parent = starHit
		local function line(name: string, y: number, words: TextLabel, picture: ImageLabel, iconFirst: boolean)
			local holder = Instance.new("Frame")
			holder.Name = name
			holder.BackgroundTransparency = 1
			holder.Position = UDim2.fromScale(0, y)
			holder.Size = UDim2.fromScale(1, 0.5)
			holder.ZIndex = 26
			holder.Parent = face
			local flow = Instance.new("UIListLayout")
			flow.FillDirection = Enum.FillDirection.Horizontal
			flow.HorizontalAlignment = Enum.HorizontalAlignment.Center
			flow.VerticalAlignment = Enum.VerticalAlignment.Center
			flow.Padding = UDim.new(0, 5)
			flow.SortOrder = Enum.SortOrder.LayoutOrder
			flow.Parent = holder
			picture.ScaleType = Enum.ScaleType.Fit
			picture.LayoutOrder = if iconFirst then 0 else 2
			picture.Parent = holder
			words.AutomaticSize = Enum.AutomaticSize.X
			words.Size = UDim2.fromScale(0, 1)
			words.LayoutOrder = 1
			words.ZIndex = 26
			words.Parent = holder
		end
		starTop.Text = "+1"
		line("Gain", 0, starTop, image("StarIcon", UiConfig.Icons.Star, UDim2.fromOffset(20, 20), 27), false)
		local starText = Style.heavy("Cost", "", 18)
		line("Price", 0.5, starText, image("Gear", art.GearIcon, UDim2.fromOffset(17, 17), 26), true)
		starHit.Activated:Connect(function()
			ask(Remotes.Names.Functions.WindStar, object.Id)
		end)
		-- sem o botão da estrela, o de equipar ocupa a largura toda
		local function fitButtons()
			button.Size = if starHit.Visible
				then UDim2.new(1 - look.StarW, -2 * look.Pad, 0, look.ButtonH)
				else UDim2.new(1, -2 * look.Pad, 0, look.ButtonH)
		end
		starHit:GetPropertyChangedSignal("Visible"):Connect(fitButtons)
		fitButtons()
		rows[object.Id] = {
			Frame = row,
			Sub = sub,
			SetNext = setNext,
			Pieces = pieces,
			Button = button,
			Text = text,
			Star = starHit,
			StarText = starText,
			SetName = setName,
		}
		button.Activated:Connect(function()
			local data = AttributeJson("Wind") or {}
			local owned = data.Owned and data.Owned[object.Id]
			if owned then
				local equipped = data.Equipped or {}
				local old = if Wind.activeBuff(cfg, object.Id) and not table.find(equipped, object.Id)
					then Wind.skillObject(cfg, data :: any)
					else nil
				if old then -- só cabe um objeto de skill: pergunta antes de trocar
					Feedback.play("Denied", { NoNumber = true })
					SkillSwap.ask(window, objectOf(old) :: any, object, function()
						ask(Remotes.Names.Functions.WindEquip, object.Id)
					end)
				else
					ask(Remotes.Names.Functions.WindEquip, object.Id)
				end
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

	selectObject = function(wanted: string)
		local object = Wind.find(cfg, wanted) or ObjectGrid.List[1]
		local id = object.Id
		if not rows[id] then
			buildRow(object)
		end
		if shown and shown ~= id then
			rows[shown].Frame.Visible = false
		end
		shown = id
		rows[id].Frame.Visible = true
		inventoryGrid().Select(id)
	end

	-- clicar num slot ocupado tira o objeto dele (mesmo remote do botão UNEQUIP); num slot travado (já liberada a
	-- janela) abre a compra dele
	local ownedSlots, ownedThird, windLocked = cfg.FreeSlots, false, true
	local function slotProductOf(i: number): any
		return productByKey(if i == cfg.FreeSlots + 1 then "WindSlot" else "WindSlotPack")
	end
	for i, view in slotViews do
		view.Hit.Activated:Connect(function()
			if view.Id then
				ask(Remotes.Names.Functions.WindEquip, view.Id)
			elseif not windLocked and Wind.slotIndex(i, ownedSlots, ownedThird) == nil then
				buyProduct(slotProductOf(i))
			end
		end)
	end

	local function setButton(row: Row, id: string, text: string)
		row.Button.Image = id
		row.Text.Text = text
		Style.shopCaption(row.Text, id == art.RobuxBuy)
	end

	-- selo (número, MenuFx.badge) do botão OBJECTS: objeto novo ainda não visto (até abrir a janela) ou caixa que dá para comprar com o Scrap. Abrir a janela marca TUDO como
	-- visto: a bolinha só volta com novidade (objeto ou caixa que ainda não estava ao alcance). Só na sessão.
	-- Seta verde (MenuFx.upgrade): os Gears pagam a melhoria de algum objeto; fica até gastar.
	local seen = { Objects = Seen.new(), Todo = Seen.new() }
	seen.Todo.mark({}) -- sem linha de base: o que já dá para fazer ao entrar também avisa
	local todo: { string } = {}
	local lastOwned: { string } = {}
	-- a janela abre no nível do presente (Wind.open), ou com o objeto de presente (WindConfig.Gift)
	local function canOpen(data: any): boolean
		return Wind.unlocked(cfg, (localPlayer:GetAttribute("ObjectRank") :: number?) or 0)
			or (data ~= nil and data.Owned ~= nil and data.Owned[cfg.Gift.Id] ~= nil)
	end
	-- caixa do rebirth: só ela por cima do jogo, sem a janela OBJECTS atrás
	local bared: { any } = {}
	local function bareWindow(on: boolean)
		overlay.BackgroundTransparency = if on then 1 else OVERLAY_FADE
		overlay.ClipsDescendants = not on
		if on then
			for _, child in window:GetChildren() do
				local key = if child:IsA("GuiObject") then "Visible" elseif child:IsA("UIStroke") then "Enabled" else nil
				if key and child ~= overlay and (child :: any)[key] then
					(child :: any)[key] = false
					table.insert(bared, { Item = child, Key = key })
				end
			end
			table.insert(
				bared,
				{ Item = window, Key = "BackgroundTransparency", Value = window.BackgroundTransparency }
			)
			window.BackgroundTransparency = 1
		else
			for _, entry in bared do
				entry.Item[entry.Key] = if entry.Value ~= nil then entry.Value else true
			end
			table.clear(bared)
		end
	end
	local giveCrate: (any) -> () = function() end -- ligado depois do toggleWindow
	local function attention()
		local data = AttributeJson("Wind")
		if data == nil then
			return
		end
		local rebirths = (localPlayer:GetAttribute("ObjectRank") :: number?) or 0
		if not canOpen(data) then
			MenuFx.badge(openHit, "count", 0)
			MenuFx.upgrade(openHit, false)
			MenuFx.free(openHit, false)
			MenuFx.beckon(openHit, openChest, 0, 0)
			stopCrateOffer()
			return
		end
		local owned = data.Owned or {}
		local scrap = (localPlayer:GetAttribute("Scrap") :: number?) or 0
		local gears = (localPlayer:GetAttribute("Gears") :: number?) or 0
		-- Gears olham o rebirth de verdade, não o ObjectRank
		local gearsOn = Wind.gearsUnlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0)
		table.clear(lastOwned)
		table.clear(todo)
		for id in owned do
			table.insert(lastOwned, id)
		end
		MenuFx.upgrade(openHit, gearsOn and next(Wind.gearReady(cfg, owned, gears)) ~= nil)
		if localPlayer:GetAttribute("CratesBlocked") ~= true then
			-- O selo também funciona antes de criar os botões da vitrine.
			local access = { Legacy = data.Legacy == true, FreeCrates = data.FreeCrates, Scrap = scrap }
			for _, def in cfg.Crates do
				if Wind.cratePurchaseCost(cfg, access :: any, def, 1, rebirths) then
					table.insert(todo, "crate:" .. def.Id)
				end
			end
		end
		if window.Visible and not coach.Gift then
			seen.Objects.mark(lastOwned)
			seen.Todo.mark(todo)
		end
		-- caixa grátis: a do rebirth abre sozinha (giveCrate); a do nível 5, que é do tutorial, espera com o FREE verde
		local free, gift = false, nil :: any
		if localPlayer:GetAttribute("CratesBlocked") ~= true then
			local access = { Legacy = data.Legacy == true, FreeCrates = data.FreeCrates } :: any
			for _, def in cfg.Crates do
				if Wind.isFreeCrate(data, def.Id, 1) and Wind.canBuy(cfg, access, def, rebirths) then
					if def.Id == cfg.Crates[1].Id or coach.GiftTried[def.Id] then
						free = true
					else
						gift = def
					end
				end
			end
		end
		if gift and not coach.GiftBusy then
			coach.GiftBusy = true
			task.spawn(giveCrate, gift)
		end
		MenuFx.free(openHit, free)
		if free then
			MenuFx.upgrade(openHit, false)
		end
		local fresh = seen.Objects.count(lastOwned)
		MenuFx.badge(openHit, "count", if free then 0 else fresh + seen.Todo.count(todo))
		MenuFx.beckon(openHit, openChest, fresh, 0) -- objeto novo: contorno piscando até abrir a janela
		-- First affordable Scrap crate: one nonblocking hint, not a reward banner.
		local ready = localPlayer:GetAttribute("Entered") == true
			and localPlayer:GetAttribute("InMatch") == true
			and ((localPlayer:GetAttribute("Hp") :: number?) or 0) > 0
			and localPlayer:GetAttribute("TutorialDone") == true
			and localPlayer:GetAttribute("TutorialActive") ~= true
			and localPlayer:GetAttribute("CratesBlocked") == false
			and localPlayer:GetAttribute("AutoCrate") == nil
			and (coach.Step == nil or coach.Step == "complete")
			and not coach.GiftBusy
		local access = {
			Legacy = data.Legacy == true,
			FreeCrates = data.FreeCrates,
			Scrap = scrap,
			PurchasedCrates = data.PurchasedCrates,
		}
		local now = os.clock()
		local ownedCount = 0
		for _ in owned do
			ownedCount += 1
		end
		local offer = coach.OfferCrate
		if offer then
			if
				not ready
				or now >= coach.OfferUntil
				or (coach.Again and (scrap < cfg.Crates[1].Price or ownedCount ~= coach.AgainOwned))
				or (not coach.Again and not Wind.newCrateAffordable(cfg, access :: any, offer, rebirths))
			then
				stopCrateOffer()
			end
			return
		end
		if not ready or panel.IsOpen() or now < coach.OfferCooldown then
			return
		end
		-- o aviso só vale para a PRIMEIRA caixa nova: some para sempre depois da 1ª compra com Scrap (salva) e não repete na sessão
		local bought = false
		if type(data.PurchasedCrates) == "table" then
			for id, done in data.PurchasedCrates do
				bought = bought or (done == true and id ~= cfg.Crates[1].Id)
			end
		end
		local best = Wind.newCrateGuide(cfg, access :: any, rebirths, coach.Offered)
		-- a 1ª caixa (NEIGHBORHOOD) o tutorial já mostrou: o aviso é da PUBLIC WORKS para cima
		-- caixa de graça do rebirth: avisa sempre, uma vez por sessão
		if
			best
			and best.Id ~= cfg.Crates[1].Id
			and ((not bought and coach.OfferLast == nil) or Wind.isFreeCrate(access :: any, best.Id, 1))
		then
			coach.Offered[best.Id] = true
			coach.OfferCrate, coach.OfferLast = best.Id, best.Id
			coach.OfferUntil = now + TutorialConfig.After.NewCrateSeconds
			coach.OfferDeadline = now + TutorialConfig.After.NewCrateSeconds * 3
			return
		end
		-- já comprou a 1ª com Scrap e juntou para outra: lembra uma vez por sessão que caixa traz objeto novo
		local again = cfg.Crates[1]
		if localPlayer:GetAttribute("ScrapCrate") ~= true or coach.Offered.Again then
			return
		end
		coach.AgainAt = coach.AgainAt or now + TutorialConfig.After.CrateAgainAfter
		if
			now >= (coach.AgainAt :: number)
			and scrap >= again.Price
			and ownedCount < TutorialConfig.After.CrateAgainOwned
			and Wind.canBuy(cfg, access :: any, again, rebirths)
		then
			coach.Offered.Again = true
			coach.Again, coach.AgainOwned = true, ownedCount
			coach.OfferCrate = again.Id
			coach.OfferUntil = now + TutorialConfig.After.NewCrateSeconds
			coach.OfferDeadline = now + TutorialConfig.After.NewCrateSeconds * 3
		end
	end

	refresh = function()
		local data = AttributeJson("Wind") or {}
		local owned = data.Owned or {}
		local equipped = data.Equipped or {}
		local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
		local slots = data.Slots or cfg.FreeSlots
		local scrap = (localPlayer:GetAttribute("Scrap") :: number?) or 0
		local gears = (localPlayer:GetAttribute("Gears") :: number?) or 0
		local gearsOn = Wind.gearsUnlocked(cfg, (localPlayer:GetAttribute("Rebirths") :: number?) or 0)
		-- early = OBJECTS ainda fechado; sem objeto nenhum (locked) o botão mostra o aviso e não abre
		local rebirthsNow = (localPlayer:GetAttribute("ObjectRank") :: number?) or 0
		local early = not Wind.unlocked(cfg, rebirthsNow)
		local locked = not canOpen(data)
		openLock.Visible = locked
		local face = openSkin.Parent :: Frame
		face.BackgroundColor3 = if locked then Color3.fromRGB(150, 150, 160) else Color3.new(1, 1, 1)
		openChest.ImageColor3 = if locked then Color3.fromRGB(150, 150, 160) else Color3.new(1, 1, 1)
		scrapIcon.Visible, scrapText.Visible = not early, not early
		gearIcon.Visible, gearText.Visible = not early and gearsOn, not early and gearsOn
		scrapText.Text = `SCRAP {math.floor(scrap)}   `
		gearText.Text = `GEARS {gears}   `
		slotsText.Text = if early then `MORE OBJECTS AT LVL {cfg.Gift.Level}` else `SLOTS {#equipped}/{slots}`
		local third = data.Third == true
		for i, view in slotViews do
			local index = Wind.slotIndex(i, slots, third)
			local id = if locked or index == nil then nil else equipped[index]
			view.Id = id
			view.Lock.Visible = locked or index == nil
			view.Base.Image = if id then art.SlotOn else art.SlotEmpty
			view.Icon.Image = if id then iconOf[id] or "" else ""
			view.Icon.Visible = id ~= nil
		end
		ownedSlots, ownedThird, windLocked = slots, third, early
		-- todo slot travado mostra o preço no card (o clique compra); o 2 mostra também o rebirth em que sai de graça
		for i, view in slotViews do
			local slotProduct = slotProductOf(i)
			local buyable = not early and Wind.slotIndex(i, slots, third) == nil and slotProduct ~= nil
			view.PriceBack.Visible = buyable and slotProduct.ProductId ~= 0
			view.Caption.Text = if buyable then `{Style.Robux} {priceOf(slotProduct)}` else `SLOT {i}`
			Style.shopCaption(view.Caption, view.PriceBack.Visible)
			if view.Free then
				view.Free.Visible = buyable
				-- cadeado e preço sobem para caber a linha do rebirth
				view.Lock.Position = UDim2.fromScale(0.5, if buyable then 0.3 else 0.42)
				view.Lock.Size = if buyable then UDim2.fromScale(0.42, 0.42) else UDim2.fromScale(0.5, 0.5)
				view.Caption.Position = UDim2.fromScale(0.5, if buyable then 0.69 else 0.86)
				view.PriceBack.Position = view.Caption.Position
			end
		end
		-- sem permissão para caixa paga (PolicyService, servidor): Blocked no lugar do BUY (as ODDS continuam à vista)
		local restricted = localPlayer:GetAttribute("CratesBlocked") == true
		local access = { Legacy = data.Legacy == true, FreeCrates = data.FreeCrates }
		for index, view in crateViews do
			local def = displayCrates[index]
			local paid = def.Id == WindConfig.OpCrate.Id
			local open = Wind.canBuy(cfg, access :: any, def, rebirthsNow)
			view.Lock.Visible = not open
			syncAuto(view, def, open and not restricted)
			local blocked = restricted
			if paid then -- OP CRATE: paga com Robux, vale a regra do Roblox direto
				blocked = localPlayer:GetAttribute("PaidRandomRestricted") ~= false
			end
			view.Blocked.Visible = open and blocked
			local free = open and not blocked and Wind.isFreeCrate(access :: any, def.Id, 1)
			view.FreeEdge.Visible = free
			-- celular: não cabe sem tapar as chances; ficam a borda e o botão verdes
			MenuFx.free(view.Card, free and not compact, UDim2.new(1, -12, 0, 40))
			view.Icon.ImageColor3 = if open then Color3.new(1, 1, 1) else Color3.fromRGB(120, 120, 130)
			for _, buy in view.Buys do
				buy.Visible = open and not blocked
			end
			for _, entry in crateButtons do
				if entry.Button.Parent == view.Card then
					local gift = Wind.isFreeCrate(access :: any, entry.Crate, entry.Amount)
					entry.Button.Image = if gift
						then art.RobuxBuy -- o botão verde
						elseif scrap >= entry.Cost then art.Buy
						else art.Other
					entry.Price.Text = if gift then "FREE" else entry.Full
					entry.Text.Text = if gift then "OPEN" else `BUY {entry.Amount}`
					local token = (entry.Price.Parent :: Instance):FindFirstChild("ScrapIcon")
					if token then
						(token :: ImageLabel).Visible = not gift
					end
				end
			end
		end
		local newest = Wind.crateSpotlight(cfg, { Legacy = access.Legacy, Scrap = scrap } :: any, rebirthsNow)
		local scrapReady = ObjectCoach.scrapLesson(cfg) == "buy" and (coach.Scrap ~= "over" or panel.IsOpen())
		if scrapReady and coach.Waited == "buy" and coach.Scrap == nil then
			coach.Waited = nil -- era a caixa de graça
		end
		local step, hint, tipId, message = ObjectCoach.read(
			cfg,
			rebirthsNow,
			data,
			scrap,
			gears,
			localPlayer:GetAttribute("CratesBlocked"),
			cratesPane.Visible,
			picked,
			(localPlayer:GetAttribute("Rebirths") :: number?) == 0,
			coach.Waited,
			scrapReady
		)
		if step == "buy" and scrapReady and coach.Scrap == nil then
			coach.Scrap = "on"
			if not panel.IsOpen() then
				coach.ScrapAt = os.clock() + OrbConfig.Notice.NewsSeconds
				BigNotice.show(cfg.Crates[1].Icon, "YOU CAN BUY A CRATE!", "OPEN OBJECTS", UiConfig.Toast.Color :: any)
				Feedback.play("Reward", { NoNumber = true })
			end
		end
		local previousStep = coach.Step
		coach.Step = step
		coach.Label.Text = hint or ""
		if coach.Label.Visible ~= (hint ~= nil) then
			coach.Label.Visible = hint ~= nil
			local area = gui.AbsoluteSize
			if area.X > 0 and area.Y > 0 then
				applyLayout(compact, area)
			end
		end
		-- o aviso sai do passo (saldo real), nunca só do rebirth: não manda comprar sem Scrap/Gears
		if previousStep == "equip" and step ~= "equip" and #equipped > 0 and panel.IsOpen() then
			coach.Close = "Close" -- a seta manda fechar (RebirthGuide)
		elseif previousStep == "gear" and step == "complete" and panel.IsOpen() then
			coach.Close = "CloseGears"
			coach.StrongerUntil = os.clock() + TutorialConfig.After.StrongerSeconds
		elseif
			(step == "gear" or step == "equipForUpgrade")
			and coach.GearsAt == nil
			and localPlayer:GetAttribute("InMatch") == true
		then
			local delay = TutorialConfig.After.GearsDelay
			coach.GearsAt = os.clock() + delay + OrbConfig.Notice.NewsSeconds
			task.delay(delay, function()
				if coach.Step ~= "gear" and coach.Step ~= "equipForUpgrade" then
					return
				end
				BigNotice.show(
					art.GearIcon,
					"GEARS UNLOCKED!",
					`+{OnboardingConfig.FirstRebirthGears} GEARS: UPGRADE AN OBJECT`,
					UiConfig.Toast.Color :: any
				)
				Feedback.play("Reward", { NoNumber = true })
			end)
		elseif localPlayer:GetAttribute("InMatch") == true and step ~= coach.Announced then
			if message and not panel.IsOpen() then
				InterfaceController.toast(message, nil, true)
				coach.Announced = step
			end
		end
		-- Ao abrir, show() chama refresh com os dados atuais.
		local draw = window.Visible
		if draw then
			inventoryGrid().Update(owned, equipped, if gearsOn then Wind.gearReady(cfg, owned, gears) else nil)
			if tipId and tipId ~= coach.Tip then
				selectObject(tipId)
			elseif coach.Stale or shown == nil then
				selectObject(tipId or equipped[1] or next(owned) or ObjectGrid.List[1].Id)
			end
		end
		coach.Stale = not window.Visible
		coach.Tip = tipId
		local newestIndex = if step == "buy" then 1 elseif newest then table.find(cfg.Crates, newest) or 1 else 1
		-- AUTO OPEN rodando: a lista abre na caixa dele; senão, na da oferta ou na melhor que dá para comprar
		local wantedCrate = localPlayer:GetAttribute("AutoCrate") or (if step ~= "buy" then coach.OfferCrate else nil)
		if wantedCrate then
			for i, def in cfg.Crates do
				if def.Id == wantedCrate then
					newestIndex = i
					break
				end
			end
		end
		if newestIndex ~= shownNewest then
			shownNewest = newestIndex
		end
		for _, object in if draw then WindConfig.Objects else {} do
			if object.Id ~= shown then
				continue
			end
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
			local topics = ObjectDisplay.lines(
				object,
				if mine then mine.Stars else nil,
				level,
				if UserInputService.PreferredInput == Enum.PreferredInput.Touch
					then ""
					else ` [{Options.keyText("ObjectSkill")}]`
			)
			row.Sub.Text = ObjectDisplay.rich(topics)
			local rank = if mine and mine.Stars < cfg.MaxStars then mine.Stars else nil
			row.SetNext(rank, if rank then ObjectDisplay.gains(object, rank) else {}, #topics)
			row.Pieces.Text = ""
			if not Wind.usable(cfg, object.Id, rebirthsNow) then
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
						if object.Source == "Event" then "EVENT ONLY" else string.upper(object.Source)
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
		local banner = PaintballOffer.banner()
		local d = UiLayout.hudDock(
			area.X,
			area.Y,
			Style.hudScale(gui),
			touch,
			dock,
			-screen.Min.Y,
			screen.Height,
			if banner then dock.FreeReserve else nil
		)
		local dockY, _, dockScale = PaintballOffer.desktopDock(area.Y, d, dock, not touch and banner)
		openScale.Scale = dockScale
		local r = UiLayout.leftMenu(d.Horizontal, dock, touch, d.Compact).Objects
		openHit.Position =
			UDim2.fromOffset((if touch then 6 else 10) + r.X * dockScale, dockY + (r.Y + r.H / 2) * dockScale)
		walletScale.Scale = d.Wallet
		regionScale.Scale = d.Wallet
		local split = touch and area.X > area.Y -- deitado: área no meio, moedas no canto da esquerda
		regionLine.Parent = if split then regionDock else wallet
		regionLine.Size = if split
			then UDim2.fromScale(1, 1)
			elseif touch then UDim2.fromOffset(regionLook.Slots[1], dock.WalletRow)
			else UDim2.fromOffset(dock.WalletWidth, regionLook.Line)
		local row, x, y = true, if touch then 6 else 14, d.WalletY
		if split then
			local left = 6 + dock.MenuPad * d.Scale
			x = left
			if banner then
				local blockTop = d.Y - (dock.MenuTop + dock.Cell / 2) * d.Scale
				local place =
					UiLayout.leftTop(blockTop, dock.MobileCoinRow * d.Wallet, PaintballOffer.TouchHeight, dock.FreeMin)
				row = place.Row
				y = -2
				if not row then
					x = left + place.H * PaintballOffer.Width / PaintballOffer.Height + UiConfig.Gap
				end
			end
			local pvp = localPlayer.PlayerGui:FindFirstChild("PvpHud")
			local hp = pvp and pvp:FindFirstChild("Hp")
			if hp and hp:IsA("GuiObject") then
				regionDock.Position = UDim2.fromOffset(
					hp.AbsolutePosition.X + hp.AbsoluteSize.X / 2 - gui.AbsolutePosition.X,
					hp.AbsolutePosition.Y - gui.AbsolutePosition.Y - 6
				)
			end
		end
		local lineH = if split then dock.MobileCoinRow else dock.WalletRow
		for i, line in { scrapLine, gearLine } do
			line.Size = if touch
				then UDim2.fromOffset(regionLook.Slots[i + 1], lineH)
				else UDim2.fromOffset(dock.WalletWidth, regionLook.Line)
		end
		wallet.Size = if not touch
			then UDim2.fromOffset(dock.WalletWidth, dock.WalletHeight)
			elseif not split then UDim2.fromOffset(dock.MobileRow * 3, lineH)
			elseif row then UDim2.fromOffset(regionLook.Slots[2] + regionLook.Slots[3], lineH)
			else UDim2.fromOffset(regionLook.Slots[2], lineH * 2)
		walletList.FillDirection = if touch and row then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		walletList.Padding = UDim.new(0, if touch then 0 else 6)
		wallet.Position = UDim2.fromOffset(x, y)
	end

	local function resize()
		local area = gui.AbsoluteSize
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local full = math.min((area.X - 16) / W, (area.Y - 16) / H) -- tela grande: a janela cresce junto
		local c = full < WindConfig.Compact.Below
		applyLayout(c, area)
		panel.Fit(Style.compact(if c then compactScale(area) else full, UiConfig.WindowFloor))
		fitDock()
	end
	Style.onResize(gui, resize)
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(fitDock)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitDock)
	local counted = localPlayer:GetAttribute(PaintballOffer.SecondsAttribute) ~= nil
	localPlayer:GetAttributeChangedSignal(PaintballOffer.SecondsAttribute):Connect(function()
		local available = localPlayer:GetAttribute(PaintballOffer.SecondsAttribute) ~= nil
		if counted ~= available then
			counted = available
			fitDock()
		end
	end)
	localPlayer:GetAttributeChangedSignal(PaintballOffer.OwnedAttribute):Connect(fitDock)
	localPlayer:GetAttributeChangedSignal(PaintballOffer.SeenAttribute):Connect(fitDock)
	task.spawn(function() -- o HP é do PvpClient: a carteira segue o lugar dele
		local pvp = localPlayer:WaitForChild("PlayerGui"):WaitForChild("PvpHud", 30)
		local hp = pvp and pvp:WaitForChild("Hp", 30)
		if hp and hp:IsA("GuiObject") then
			hp:GetPropertyChangedSignal("AbsolutePosition"):Connect(fitDock)
			hp:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitDock)
			fitDock()
		end
	end)
	resize()

	local function toggleWindow(delayed: boolean?)
		-- travado: só o aviso na tela, a janela não abre
		if not canOpen(AttributeJson("Wind")) then
			-- diz também para que serve o Scrap (no rebirth 0 ele ainda não aparece); sem caixa paga, só o requisito
			Feedback.play("Denied", { NoNumber = true })
			InterfaceController.toast(
				if localPlayer:GetAttribute("CratesBlocked") == true
					then `REQUIRES LVL {cfg.Gift.Level}`
					else `LVL {cfg.Gift.Level} OPENS OBJECTS: BUY THEM WITH SCRAP`,
				nil,
				true
			)
			return
		end
		if panel.IsOpen() then
			hideObjects()
		else
			local function show()
				Track.send("Menu", "OBJECTS")
				panel.Show()
				localPlayer:SetAttribute("TutorialObjectsOpened", true)
				if coach.OfferLast then -- o prazo do aviso no botão pode ter acabado: dentro da janela ele recomeça
					coach.OfferCrate, coach.OfferStage = coach.OfferLast, nil
					coach.OfferUntil = os.clock() + TutorialConfig.After.NewCrateSeconds
					coach.OfferDeadline = os.clock() + TutorialConfig.After.NewCrateSeconds * 3
				end
				refresh()
				if coach.Step == "buy" or coach.Step == "scrap" or localPlayer:GetAttribute("AutoCrate") then
					setTab("crates")
				elseif
					coach.Step == "gear"
					or coach.Step == "equipForUpgrade"
					or coach.Step == "moreGears"
					or coach.Step == "equip"
				then
					coach.Tip = nil -- a dica volta a escolher o objeto dela
					setTab("inventory")
				elseif cratesPane.Visible then
					task.defer(focusNewest)
				end
				refresh()
			end
			if delayed then
				MenuFx.later(show)
			else
				show()
			end
		end
	end
	-- próximo botão do 1º objeto, para a seta do RebirthGuide
	RebirthGuide.objects = function(): (string?, GuiObject?)
		if coach.OfferCrate and os.clock() >= coach.OfferUntil then
			stopCrateOffer()
		end
		if not panel.IsOpen() then
			if coach.OfferOpened then
				stopCrateOffer()
			end
			coach.Close, picked = nil, nil
			local upgraded = justUpgraded
			justUpgraded = nil
			if upgraded and RebirthGuide.strike then
				task.spawn(RebirthGuide.strike, upgraded)
			end
			coach.First = false
			if ((localPlayer:GetAttribute("Rebirths") :: number?) or 0) == 0 then
				local stage: string? = coach.Step
				local now = os.clock()
				if (stage ~= "equip" and stage ~= "skill" and stage ~= "buy") or now < coach.ScrapAt then
					stage = nil
				end
				if stage ~= coach.Stage then
					coach.Stage, coach.StageLeft = stage, TutorialConfig.After.Timeout
				elseif gui.Enabled and localPlayer:GetAttribute("LevelUpHold") ~= true then -- outra janela por cima: não conta
					coach.StageLeft -= math.min(now - coach.StageTick, 1)
				end
				coach.StageTick = now
				if stage and coach.Waited ~= stage and coach.StageLeft <= 0 then
					coach.Waited = stage -- não fez a tempo: passa ao próximo passo
					if stage == "buy" and coach.Scrap then
						coach.Scrap = "over"
					end
					refresh()
				end
			end
			local key = if coach.Step == "buy" and coach.Scrap
				then if coach.Scrap == "on" and os.clock() >= coach.ScrapAt then "ScrapObjects" else nil
				elseif coach.Step == "buy" and coach.Waited ~= "buy" then "Objects"
				elseif coach.Step == "equip" or coach.Step == "equipForUpgrade" then "Equip"
				elseif coach.Step == "gear" and os.clock() >= (coach.GearsAt or math.huge) then "Gears"
				else nil
			if key == nil and coach.OfferCrate then
				return crateOfferStep(if coach.Again then "CrateAgain" else "NewCrate", openHit)
			end
			return key, openHit
		end
		if coach.OfferCrate then
			coach.OfferOpened = true
		end
		if coach.Gift then
			return nil, nil
		elseif opening then
			local ok = overlay.Visible and overlay:FindFirstChild("Ok")
			return if ok then "See" else nil, ok :: GuiObject?
		elseif coach.Close then
			local upgraded = rows[justUpgraded or shown or ""]
			if coach.Close == "CloseGears" and upgraded and os.clock() < coach.StrongerUntil then
				return "Stronger", upgraded.Frame
			end
			local worn = (AttributeJson("Wind") or {}).Equipped or {}
			if
				coach.Close == "CloseNew"
				and os.clock() < coach.HereUntil
				and rows[shown or ""]
				and not table.find(worn, shown) -- já equipou: passa direto para o X
			then
				return "EquipHere", rows[shown :: string].Button
			end
			return coach.Close, closeHit
		elseif coach.Step == "buy" then
			if not cratesPane.Visible then
				return if coach.Scrap then "NewCrateTab" else "Crates", tabButtons.crates.Button
			end
			return if coach.Scrap then "NewCrateBuy" else "Buy", crateViews[1].Buys[1]
		elseif coach.Step == "equip" and coach.Tip then
			if cratesPane.Visible then
				return "Inventory", tabButtons.inventory.Button
			end
			-- o cartão aberto pode ser o de outro objeto (o que acabou de sair da caixa): o botão da dica ficava escondido
			-- e a seta sumia. Vale equipar qualquer um que o jogador tenha.
			local data = AttributeJson("Wind") or {}
			local open = if shown and data.Owned and data.Owned[shown] then shown else nil
			if open == nil then
				return "PickObject", tiles:FindFirstChild(coach.Tip, true) :: GuiObject?
			end
			return "EquipNow", rows[open].Button
		elseif coach.Step == "equipForUpgrade" and coach.Tip then
			if cratesPane.Visible then
				return "Inventory", tabButtons.inventory.Button
			elseif picked ~= coach.Tip then
				return "PickObject", tiles:FindFirstChild(coach.Tip, true) :: GuiObject?
			end
			return "EquipForUpgrade", rows[coach.Tip].Button
		elseif coach.Step == "gear" and coach.Tip then
			if cratesPane.Visible then
				return "Inventory", tabButtons.inventory.Button
			elseif picked ~= coach.Tip then
				return "PickObject", tiles:FindFirstChild(coach.Tip, true) :: GuiObject?
			end
			return "Upgrade", rows[coach.Tip].Star
		elseif coach.OfferCrate then
			if not cratesPane.Visible then
				return crateOfferStep("NewCrateTab", tabButtons.crates.Button)
			end
			for index, def in cfg.Crates do
				if def.Id == coach.OfferCrate then
					local view = crateViews[index]
					if not view then
						return nil, nil
					end
					if coach.OfferStage ~= "NewCrateBuy" then
						-- A aba pode já estar aberta em outra posição.
						crateOfferStep("NewCrateBuy", view.Card)
						task.defer(focusCrate, index)
						return nil, nil
					end
					local buy, card = view.Buys[1], view.Card
					local x, width = card.AbsolutePosition.X, card.AbsoluteSize.X
					local left = cratesPane.AbsolutePosition.X
					local right = left + cratesPane.AbsoluteWindowSize.X
					if buy.Visible and width > 0 and x >= left - 2 and x + width <= right + 2 then -- 2: arredondamento da rolagem
						return crateOfferStep("NewCrateBuy", card)
					end
					break -- player can scroll away; never point through clipped cards
				end
			end
		end
		return nil, nil
	end
	CrateStrip.open = function()
		if not panel.IsOpen() then
			toggleWindow()
		end
		setTab("crates")
		CrateStrip.shown()
	end
	-- caixa do rebirth: espera a tela ficar livre, abre no servidor e mostra a animação por cima do jogo
	giveCrate = function(crateDef: any)
		task.wait(WindConfig.RebirthCrateDelay) -- o jogador vê primeiro que fez o rebirth
		while
			not gui.Enabled
			or panel.IsOpen()
			or PassModal.isOpen()
			or PurchaseFx.busy()
			or opening
			or cratePending
			or localPlayer:GetAttribute("LevelUpHold") == true
			or localPlayer:GetAttribute("InMatch") ~= true
			or localPlayer:GetAttribute("AutoCrate") ~= nil
			or ((localPlayer:GetAttribute("Hp") :: number?) or 0) <= 0
		do
			task.wait(0.25)
		end
		local data = AttributeJson("Wind")
		if data == nil or not Wind.isFreeCrate(data, crateDef.Id, 1) then
			coach.GiftBusy = false
			return -- já abriu por outro caminho
		end
		opening, cratePending = true, true
		local ok, success, payload = pcall(function()
			return Remotes.func(Remotes.Names.Functions.WindCrate):InvokeServer(crateDef.Id, 1)
		end)
		opening, cratePending = false, false
		if not ok or not success or type(payload) ~= "table" or #payload == 0 then
			coach.GiftTried[crateDef.Id] = true
		elseif not panel.IsOpen() then
			coach.Gift = true
			bareWindow(true)
			panel.Show()
			setTab("crates")
			gen += 1
			opening = true
			present(crateDef, payload)
			local banner = Style.heavy("GiftTitle", "YOU EARNED A CRATE!", 34)
			banner.AnchorPoint = Vector2.new(0.5, 1)
			banner.Position = UDim2.new(0.5, 0, 0, 6) -- acima da caixa: não cobre o objeto que sai
			banner.Size = UDim2.new(1, -40, 0, 40)
			banner.TextColor3 = Color3.fromRGB(255, 225, 74)
			banner.ZIndex = 47
			banner.Parent = overlay
		end
		coach.GiftBusy = false
		attention()
	end
	openHit.Activated:Connect(function()
		toggleWindow(true)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and Options.matches("Objects", input) then
			toggleWindow()
		end
	end)
	closeHit.Activated:Connect(function()
		stopCrateOffer()
		hideObjects()
	end)
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Visible then
			coach.Gift = false
			bareWindow(false)
			if coach.OfferOpened then
				stopCrateOffer()
			end
			attention() -- bolinha do botão e aviso de caixa nova que ficou calado com a janela aberta
		end
	end)
	localPlayer:GetAttributeChangedSignal("Wind"):Connect(refresh)
	local function scrapDue(): boolean
		return coach.Scrap == nil and ObjectCoach.scrapLesson(cfg) == "buy"
	end
	localPlayer:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		if window.Visible or scrapDue() then
			refresh()
		end
	end)
	localPlayer:GetAttributeChangedSignal("PaidRandomRestricted"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("CratesBlocked"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal(CrateStripConfig.Auto.Attribute):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("Passes"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("InMatch"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("Entered"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("TutorialDone"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("TutorialActive"):Connect(refresh)
	localPlayer:GetAttributeChangedSignal("Hp"):Connect(function()
		if coach.OfferCrate and ((localPlayer:GetAttribute("Hp") :: number?) or 0) <= 0 then
			stopCrateOffer()
		end
	end)
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(function()
		coach.Scrap = nil -- a lição é só antes do 1º rebirth
		if not canOpen(AttributeJson("Wind")) then
			window.Visible = false
		end
		refresh()
	end)
	-- peça de objeto que a cidade deu (+1 piece, sem subir de estrela): "+1 NOME PIECE" amarelo na faixa de cima da tela.
	-- Com a janela aberta ou o AUTO OPEN rodando as peças já aparecem na abertura da caixa: nada aqui.
	local lastPieces: { [string]: { Stars: number, Pieces: number } }? = nil
	localPlayer:GetAttributeChangedSignal("Wind"):Connect(function()
		local state = AttributeJson("Wind")
		local owned = if state and type(state.Owned) == "table" then state.Owned else nil
		if owned == nil then
			return
		end
		local before = lastPieces
		local now: { [string]: { Stars: number, Pieces: number } } = {}
		for id, mine in owned do
			now[id] = { Stars = mine.Stars or 0, Pieces = mine.Pieces or 0 }
		end
		lastPieces = now
		if before == nil or window.Visible or opening or localPlayer:GetAttribute("AutoCrate") ~= nil then
			return
		end
		for id, mine in now do
			local old = before[id]
			local object = Wind.find(cfg, id) :: any
			if old and object and mine.Stars == old.Stars and mine.Pieces > old.Pieces then
				local name = string.upper(object.Name)
				GainNumbers.area("Piece:" .. id, mine.Pieces - old.Pieces, function(total)
					return `+{math.floor(total + 0.5)} {name} PIECE`
				end)
			end
		end
	end)
	localPlayer:GetAttributeChangedSignal("Gears"):Connect(function()
		if window.Visible or coach.Step == "moreGears" then
			refresh()
		else
			attention()
		end
	end)
	localPlayer:GetAttributeChangedSignal("Scrap"):Connect(function()
		local balance = (localPlayer:GetAttribute("Scrap") :: number?) or 0
		if window.Visible or scrapDue() or (coach.Step == "scrap" and balance >= cfg.Crates[1].Price) then
			refresh()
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
