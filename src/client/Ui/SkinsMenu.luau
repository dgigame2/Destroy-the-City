--!strict
-- Guarda-roupa: a forma vem do nível. Só a aparência é selecionada por aqui.

local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local SkinConfig = require(Shared.Config.TornadoSkinConfig)
local Ui = require(Shared.Config.UiConfig)
local IndexConfig = require(Shared.Config.IndexConfig)
local Tornado = require(Shared.Logic.Tornado)
local SkinSizing = require(Shared.Logic.SkinSizing)
local TornadoSkins = require(Shared.Logic.TornadoSkins)
local Remotes = require(Shared.Remotes)
local Models = require(script.Parent.Parent.City.VisualModels)
local Menu = require(script.Parent.Menu)
local PaintballOffer = require(script.Parent.PaintballOffer)
local PaintballPreview = require(script.Parent.PaintballPreview)
local WindowFx = require(script.Parent.WindowFx)

local SkinsMenu = {}
local player = Players.LocalPlayer
local cfg = TornadoConfig :: Tornado.Config
local look = IndexConfig.Cosmetics
local YELLOW = Color3.fromRGB(255, 228, 90)
local options = {
	{ Id = SkinConfig.Default, Name = "DEFAULT", Bundle = "", Art = "", Color = "purple" },
}
for _, bundle in Monetization.Bundles do
	table.insert(options, {
		Id = bundle.Skin,
		Name = bundle.Name,
		Bundle = bundle.Key,
		Art = if bundle.Skin == "Candy" then Ui.ShopArt.CandySwirl else Ui.ShopArt.GalaxyDragon,
		Color = bundle.Color,
	})
end
table.insert(
	options,
	{ Id = "Paintball", Name = "PAINTBALL", Bundle = "", Art = PaintballOffer.Icon, Color = "purple" }
)

local ERROR_TEXT: { [string]: string } = {
	not_owned = "BUNDLE NOT OWNED",
	profile_unavailable = "PROFILE LOADING — TRY AGAIN",
	rate_limited = "PLEASE WAIT AND TRY AGAIN",
}

local function getOwned(): { [string]: boolean }
	local raw = player:GetAttribute("Perks")
	if type(raw) == "string" then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and type(data) == "table" and type(data.Bundles) == "table" then
			return data.Bundles
		end
	end
	return {}
end

local function formIndex(): number
	local level = tonumber(player:GetAttribute("TornadoLevel")) or 1
	return Tornado.form(cfg, level)
end

local function baseName(form: string): string
	return (form:gsub(" ", "_"))
end

local function previewModel(view: ViewportFrame, model: Model)
	local cf, size = model:GetBoundingBox()
	local normalSize = Models.previewSize(model.Name) or math.max(size.X, size.Z, size.Y, 0.1)
	model:PivotTo(model:GetPivot() - cf.Position)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	local direction = Vector3.new(2.6, 1.1, 3.4).Unit
	camera.CFrame = CFrame.lookAt(
		direction * SkinSizing.previewDistance(normalSize, SkinConfig.PreviewSpan, camera.FieldOfView),
		Vector3.zero
	)
	camera.Parent = view
	view.CurrentCamera = camera
	model.Parent = view
end

-- Malha que não baixa deixaria o quadro vazio: mostra a arte no lugar.
local function artIfMissing(model: Model, view: ViewportFrame, art: ImageLabel)
	task.spawn(function()
		local missing = false
		ContentProvider:PreloadAsync({ model }, function(_, fetched)
			missing = missing or fetched ~= Enum.AssetFetchStatus.Success
		end)
		if missing and model.Parent == view then -- o jogador pode ter trocado de skin enquanto baixava
			view.CurrentCamera = nil
			view:ClearAllChildren()
			art.Visible = true
		end
	end)
end

function SkinsMenu.build(
	parent: Frame,
	active: () -> boolean,
	canShop: () -> boolean,
	openBundle: (string) -> (),
	openFree: (string?) -> ()
): (string?) -> ()
	local width = look.Detail
	local listX = 6 + width + look.Gap
	local listW = parent.Size.X.Offset - width - look.Gap
	local preview = Menu.block(parent, "windowIndexTile", 6, 0, width, 0, 18, true)
	preview.Size = UDim2.new(0, width, 1, -look.ActionH - 4)
	WindowFx.card(preview, 0)
	local viewX = look.Edge + look.Arrow + 2
	local viewW = width - 2 * viewX
	local viewport = Instance.new("ViewportFrame")
	viewport.BackgroundTransparency = 1
	viewport.Position = UDim2.fromOffset(viewX, look.Line)
	viewport.Size = UDim2.new(0, viewW, 1, -look.Line - 28) -- 28: faixa da linha de baixo
	viewport.Ambient = Color3.fromRGB(165, 170, 190)
	viewport.LightColor = Color3.fromRGB(255, 245, 235)
	viewport.LightDirection = Vector3.new(-0.4, -0.7, -0.6)
	viewport.ZIndex = 2
	viewport.Parent = preview
	local image = Menu.icon(preview, "", width / 2, 0, look.PreviewSide)
	image.Position = UDim2.fromScale(0.5, 0.5)
	local paintball = PaintballPreview.new(preview, 0, 0, viewW, look.PreviewSide, false, true)
	paintball.Root.AnchorPoint = Vector2.new(0.5, 0.5)
	paintball.Root.Position = UDim2.fromScale(0.5, 0.5)
	paintball.Root.BackgroundTransparency = 1 -- sem caixa dentro da caixa
	paintball.Root.Visible = false
	local formLabel = Menu.label(preview, width / 2, 15, "", 11)
	Menu.scaleText(formLabel, width - 20, 17)
	-- uma linha só embaixo: aviso do último pedido ou o que a skin escolhida faz nesta forma
	local footer = Menu.label(preview, 0, 0, "", 10)
	footer.Position = UDim2.new(0.5, 0, 1, -18)
	Menu.scaleText(footer, width - 20, 16)
	local selected = (player:GetAttribute(SkinConfig.Attribute) :: string?) or SkinConfig.Default
	local index = formIndex()
	local shownCurrent = true
	local asking = false
	local status = ""
	local refresh: () -> ()
	local function step(delta: number)
		index = ((index + delta - 1) % #cfg.Forms) + 1
		shownCurrent = index == formIndex()
		status = ""
		refresh()
	end
	for _, dir in { -1, 1 } do
		local size = look.Arrow
		local button = Menu.button(preview, "purple", 0, 0, size, size, 12, function()
			step(dir)
		end)
		local x = look.Edge + size / 2
		button.Position = UDim2.new(0, if dir < 0 then x else width - x, 0.5, 0)
		Menu.label(button, size / 2, Menu.mid(size), if dir < 0 then "<" else ">", 20)
	end

	local cards: { TextButton } = {}
	local names: { TextLabel } = {}
	local locks: { ImageLabel } = {}
	-- Ícone de cada cartão = o Breeze naquela skin; a arte fica enquanto o modelo não existe.
	local thumbs: { { Skin: string, Art: ImageLabel, View: ViewportFrame, Done: boolean } } = {}
	local list = Menu.scrollList(parent, listX, listW, 0)
	local cardW = (listW - look.ScrollBar - 2 * look.Pad - look.CardGap * (look.Cols - 1)) / look.Cols
	for i, option in options do
		local card = Menu.button(list, "windowIndexTile", 0, 0, cardW, cardW, 12, function()
			selected = option.Id
			status = ""
			refresh()
		end)
		local art = if option.Art ~= "" then option.Art else Ui.FormIcons.Breeze
		local icon = Menu.icon(card, art, 0, 0, 0)
		icon.Position = UDim2.new(0.5, 0, 0.5, -13)
		icon.Size = UDim2.new(1, -12, 1, -34)
		local view = Instance.new("ViewportFrame")
		view.Name = "Thumb"
		view.BackgroundTransparency = 1
		view.AnchorPoint = icon.AnchorPoint
		view.Position = icon.Position
		view.Size = icon.Size
		view.ZIndex = icon.ZIndex
		view.Ambient = viewport.Ambient
		view.LightColor = viewport.LightColor
		view.LightDirection = viewport.LightDirection
		view.Visible = false
		view.Parent = card
		table.insert(thumbs, { Skin = option.Id, Art = icon, View = view, Done = false })
		local name = Menu.label(card, 0, 0, option.Name, 11)
		name.Position = UDim2.new(0.5, 0, 1, -20)
		Menu.scaleText(name, cardW - 14, 16)
		local lock = Menu.icon(card, Monetization.Icons.Lock, 0, 0, look.Lock)
		lock.Position = UDim2.new(1, -18, 0, 18)
		lock.ZIndex = 4
		WindowFx.card(card, i)
		cards[i], names[i], locks[i] = card, name, lock
	end
	Menu.cardGrid(list, cards, look, look.SkinRows, look.SkinMaxH)

	local function chosen(): typeof(options[1])
		for _, option in options do
			if option.Id == selected then
				return option
			end
		end
		return options[1]
	end
	local action = Menu.button(parent, "purple", 0, 0, width, look.ActionH, 10, function()
		local option = chosen()
		if asking then
			return
		end
		if option.Id == "Paintball" and not PaintballOffer.state() then
			openFree(cfg.Forms[index].Name)
			return
		end
		if option.Bundle ~= "" and not getOwned()[option.Bundle] then
			if canShop() then
				openBundle(option.Bundle)
			else
				status = "SHOP OPENS AFTER TUTORIAL"
				refresh()
			end
			return
		end
		local equipped = player:GetAttribute(SkinConfig.Attribute) or SkinConfig.Default
		if equipped == option.Id then
			refresh()
			return
		end
		asking = true
		status = "EQUIPPING..."
		refresh()
		task.spawn(function()
			local ok, accepted, reason = pcall(function()
				return Remotes.func(Remotes.Names.Functions.EquipSkin):InvokeServer(option.Id)
			end)
			asking = false
			status = if ok and accepted == true
				then "SKIN UPDATED"
				else ERROR_TEXT[tostring(reason)] or "COULD NOT EQUIP SKIN"
			refresh()
			if ok and accepted == true then
				WindowFx.burst(action)
			end
		end)
	end)
	action.Position = UDim2.new(0, 6 + width / 2, 1, -look.ActionH / 2)
	WindowFx.card(action, 2)
	local actionText = Menu.label(action, width / 2, Menu.mid(look.ActionH), "", 15)
	Menu.scaleText(actionText, width - 24, 22)

	local function readyModel(form: string, skin: string): string?
		local preferred = TornadoSkins.modelName(SkinConfig, form, skin)
		if preferred and Models.hasSkin(preferred) then
			return preferred
		end
		local fallback = TornadoSkins.fallbackModelName(SkinConfig, form, skin)
		return if fallback and Models.hasSkin(fallback) then fallback else nil
	end

	local rendered = ""
	refresh = function()
		if not active() then
			rendered = ""
			viewport.CurrentCamera = nil
			viewport:ClearAllChildren()
			paintball.Clear()
			return
		end
		for _, thumb in thumbs do
			if not thumb.Done then
				local name = if thumb.Skin == SkinConfig.Default then nil else readyModel(SkinConfig.Form, thumb.Skin)
				local model = if name
					then Models.cloneSkin(name)
					elseif thumb.Skin == SkinConfig.Default then Models.clone(baseName(SkinConfig.Form))
					else nil
				if model then
					previewModel(thumb.View, model)
					thumb.View.Visible = true
					thumb.Art.Visible = false
					thumb.Done = true
					artIfMissing(model, thumb.View, thumb.Art)
				end
			end
		end
		local owned = getOwned()
		local equipped = player:GetAttribute(SkinConfig.Attribute) or SkinConfig.Default
		local actual = cfg.Forms[formIndex()].Name
		local form = cfg.Forms[index].Name
		local selectedModel = readyModel(form, selected)
		local skinReady = selectedModel ~= nil
		local displayModel = if selectedModel and skinReady then selectedModel else baseName(form)
		formLabel.Text = string.upper(form) .. (if form == actual then "  •  CURRENT" else "  •  PREVIEW")
		local showingPaintball = selected == "Paintball"
		paintball.Root.Visible = showingPaintball
		viewport.Visible = not showingPaintball
		if showingPaintball then
			viewport.CurrentCamera = nil
			viewport:ClearAllChildren()
			image.Visible = false
			rendered = if paintball.Show(form) then displayModel else ""
		elseif rendered ~= displayModel then
			paintball.Clear()
			viewport.CurrentCamera = nil
			viewport:ClearAllChildren()
			local model = if skinReady then Models.cloneSkin(displayModel) else Models.clone(displayModel)
			if model then
				previewModel(viewport, model)
				artIfMissing(model, viewport, image)
			end
			-- A arte de vitrine nunca finge ser a versão da forma que ainda não tem modelo.
			local art = chosen().Art
			image.Image = if skinReady and art ~= "" then art else Ui.FormIcons[form] or ""
			image.Visible = model == nil
			rendered = if model then displayModel else ""
		end
		local looks = if selected == SkinConfig.Default
			then "SKINS ONLY CHANGE LOOKS"
			elseif not skinReady or rendered ~= displayModel then "NO SKIN ON THIS FORM"
			elseif selectedModel == SkinConfig.Models.Dragon then "GALAXY + BABY DRAGON"
			elseif selected == "Paintball" then "PAINTBALL"
			elseif selected == "Dragon" then "GALAXY DRAGON"
			else "CANDY SWIRL"
		for i, option in options do
			Menu.repaint(cards[i], if option.Id == selected then option.Color else "windowIndexTile", 12)
			local mine
			if option.Id == "Paintball" then
				mine = PaintballOffer.state()
			else
				mine = option.Bundle == "" or owned[option.Bundle] == true
			end
			locks[i].Visible = not mine
			names[i].TextColor3 = if option.Id == equipped then YELLOW else Color3.new(1, 1, 1)
		end
		local option = chosen()
		local free = option.Id == "Paintball"
		local ownedHere = (free and PaintballOffer.state())
			or (not free and (option.Bundle == "" or owned[option.Bundle] == true))
		local appliesHere = option.Id == SkinConfig.Default or readyModel(actual, option.Id) ~= nil
		footer.Text = if status ~= ""
			then status
			elseif not ownedHere then (if free then "PLAY 10 MINUTES TO UNLOCK" else "BUNDLE REQUIRED")
			elseif not appliesHere then "BASE LOOK ON THIS FORM"
			else looks
		actionText.Text = if asking
			then "WAIT..."
			elseif not ownedHere then if free then "FREE REWARDS" elseif canShop() then "GET BUNDLE" else "LOCKED"
			elseif equipped == option.Id then "EQUIPPED"
			elseif not appliesHere then "SAVE PREFERENCE"
			else "EQUIP"
		Menu.repaint(
			action,
			if not ownedHere
				then (if free then "purple" else "orange")
				elseif equipped == option.Id then "gray"
				else "cyan",
			10
		)
	end
	-- Baixa as malhas das prévias antes de a janela abrir (primeiro a forma atual e a dos cartões).
	task.spawn(function()
		local forms = { cfg.Forms[formIndex()].Name, SkinConfig.Form }
		for _, form in cfg.Forms do
			table.insert(forms, form.Name)
		end
		local done: { [string]: boolean } = {}
		for _, form in forms do
			if done[form] then
				continue
			end
			done[form] = true
			local models: { Instance } = {}
			for _, option in options do
				local name = if option.Id == SkinConfig.Default then nil else readyModel(form, option.Id)
				local model = if name
					then Models.cloneSkin(name)
					elseif option.Id == SkinConfig.Default then Models.clone(baseName(form))
					else nil
				if model then
					table.insert(models, model)
				end
			end
			ContentProvider:PreloadAsync(models)
			for _, model in models do
				model:Destroy()
			end
		end
	end)
	player:GetAttributeChangedSignal("Perks"):Connect(refresh)
	player:GetAttributeChangedSignal(PaintballOffer.OwnedAttribute):Connect(refresh)
	local assets = ReplicatedStorage:FindFirstChild("SkillAssets")
	if assets then
		assets.ChildAdded:Connect(function(child)
			if selected == "Paintball" and child.Name:match("_Paintball$") then
				task.defer(refresh)
			end
		end)
	end
	player:GetAttributeChangedSignal(SkinConfig.Attribute):Connect(function()
		if not active() then
			selected = (player:GetAttribute(SkinConfig.Attribute) :: string?) or SkinConfig.Default
		end
		refresh()
	end)
	player:GetAttributeChangedSignal("TornadoLevel"):Connect(function()
		if shownCurrent then
			index = formIndex()
		end
		refresh()
	end)
	return function(prefer: string?)
		if prefer then
			selected = prefer
			index = formIndex()
			if prefer ~= SkinConfig.Default and readyModel(cfg.Forms[index].Name, prefer) == nil then
				for i, form in cfg.Forms do
					if readyModel(form.Name, prefer) ~= nil then
						index = i
						break
					end
				end
			end
			shownCurrent = index == formIndex()
			status = ""
		end
		refresh()
	end
end

return SkinsMenu
