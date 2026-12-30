--!strict
-- INDEX > SKINS: as skins lado a lado, cada uma na forma que o jogador tem agora. A forma vem do nível; aqui só se
-- escolhe a aparência.

local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local SkinConfig = require(Shared.Config.TornadoSkinConfig)
local Ui = require(Shared.Config.UiConfig)
local Tornado = require(Shared.Logic.Tornado)
local SkinSizing = require(Shared.Logic.SkinSizing)
local TornadoSkins = require(Shared.Logic.TornadoSkins)
local Remotes = require(Shared.Remotes)
local Models = require(script.Parent.Parent.City.VisualModels)
local Menu = require(script.Parent.Menu)
local PaintballOffer = require(script.Parent.PaintballOffer)
local IndexShelf = require(script.Parent.IndexShelf)
local WindowFx = require(script.Parent.WindowFx)

local SkinsMenu = {}
local player = Players.LocalPlayer
local cfg = TornadoConfig :: Tornado.Config
local options = {
	{ Id = SkinConfig.Default, Name = "DEFAULT", Bundle = "", Art = "" },
}
for _, bundle in Monetization.Bundles do
	table.insert(options, {
		Id = bundle.Skin,
		Name = bundle.Name,
		Bundle = bundle.Key,
		Art = if bundle.Skin == "Candy" then Ui.ShopArt.CandySwirl else Ui.ShopArt.GalaxyDragon,
	})
end
table.insert(options, { Id = "Paintball", Name = "PAINTBALL", Bundle = "", Art = PaintballOffer.Icon })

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

local function readyModel(form: string, skin: string): string?
	local preferred = TornadoSkins.modelName(SkinConfig, form, skin)
	if preferred and Models.hasSkin(preferred) then
		return preferred
	end
	local fallback = TornadoSkins.fallbackModelName(SkinConfig, form, skin)
	return if fallback and Models.hasSkin(fallback) then fallback else nil
end

-- Devolve o refresh (chamar ao mostrar a aba); `prefer` escolhe uma skin.
function SkinsMenu.build(
	parent: Frame,
	active: () -> boolean,
	canShop: () -> boolean,
	openBundle: (string) -> (),
	openFree: (string?) -> ()
): (string?) -> ()
	local selected = (player:GetAttribute(SkinConfig.Attribute) :: string?) or SkinConfig.Default
	local asking = false
	local status = ""
	local refresh: () -> ()
	local names = {}
	for i, option in options do
		names[i] = option.Name
	end

	local function chosen(): (typeof(options[1]), number)
		for i, option in options do
			if option.Id == selected then
				return option, i
			end
		end
		return options[1], 1
	end
	local function has(option: typeof(options[1])): boolean
		if option.Id == "Paintball" then
			return PaintballOffer.state()
		end
		return option.Bundle == "" or getOwned()[option.Bundle] == true
	end

	local shelf: IndexShelf.Shelf
	shelf = IndexShelf.build(parent, names, function(i)
		selected = options[i].Id
		status = ""
		refresh()
	end, function()
		local option = chosen()
		if asking then
			return
		end
		if not has(option) then
			if option.Id == "Paintball" then
				openFree(cfg.Forms[formIndex()].Name)
			elseif canShop() then
				openBundle(option.Bundle)
			else
				status = "SHOP OPENS AFTER TUTORIAL"
				refresh()
			end
			return
		end
		if (player:GetAttribute(SkinConfig.Attribute) or SkinConfig.Default) == option.Id then
			return
		end
		asking = true
		refresh()
		task.spawn(function()
			local ok, accepted, reason = pcall(function()
				return Remotes.func(Remotes.Names.Functions.EquipSkin):InvokeServer(option.Id)
			end)
			asking = false
			local done = ok and accepted == true
			status = if done then "" else ERROR_TEXT[tostring(reason)] or "COULD NOT EQUIP SKIN"
			refresh()
			if done then
				WindowFx.burst(shelf.Action)
			end
		end)
	end)

	-- desenho de cada coluna: a arte fica enquanto o modelo não chega
	local views: { { Art: ImageLabel, View: ViewportFrame, Lock: ImageLabel, Shown: string } } = {}
	for i, option in options do
		local stage = shelf.Cells[i].Stage
		local art = Menu.icon(stage, if option.Art ~= "" then option.Art else Ui.FormIcons.Breeze, 0, 0, 0)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(0.9, 0.9)
		local view = Instance.new("ViewportFrame")
		view.Name = "Skin"
		view.BackgroundTransparency = 1
		view.Size = UDim2.fromScale(1, 1)
		view.Ambient = Color3.fromRGB(165, 170, 190)
		view.LightColor = Color3.fromRGB(255, 245, 235)
		view.LightDirection = Vector3.new(-0.4, -0.7, -0.6)
		view.ZIndex = 2
		view.Parent = stage
		local lock = Menu.icon(stage, Monetization.Icons.Lock, 0, 0, 26)
		lock.Position = UDim2.new(1, -16, 1, -16)
		lock.ZIndex = 4
		views[i] = { Art = art, View = view, Lock = lock, Shown = "" }
	end

	local function draw(i: number, form: string)
		local slot, option = views[i], options[i]
		local skin = if option.Id == SkinConfig.Default
			then nil
			else readyModel(form, option.Id) or readyModel(SkinConfig.Form, option.Id)
		local name = skin or (if option.Id == SkinConfig.Default then baseName(form) else "")
		if name == slot.Shown then
			return
		end
		slot.View.CurrentCamera = nil
		slot.View:ClearAllChildren()
		local model = if skin then Models.cloneSkin(skin) elseif name ~= "" then Models.clone(name) else nil
		slot.Art.Visible = model == nil
		slot.Shown = if model then name else ""
		if model then
			previewModel(slot.View, model)
			artIfMissing(model, slot.View, slot.Art)
		end
	end

	refresh = function()
		if not active() then
			return
		end
		local form = cfg.Forms[formIndex()].Name
		local equipped = player:GetAttribute(SkinConfig.Attribute) or SkinConfig.Default
		for i, option in options do
			draw(i, form)
			local mine = has(option)
			views[i].Lock.Visible = not mine
			local state = if option.Id == equipped
				then "EQUIPPED"
				elseif mine then "OWNED"
				elseif option.Id == "Paintball" then "FREE"
				else "BUNDLE"
			shelf.Mark(i, state, option.Id == equipped)
		end
		local option, index = chosen()
		local free, mine = option.Id == "Paintball", has(option)
		local sub = if status ~= ""
			then status
			elseif not mine then (if free then "PLAY 10 MINUTES TO GET IT" else `COMES IN THE {option.Name} BUNDLE`)
			elseif option.Id == SkinConfig.Default then "YOUR TORNADO WITHOUT A SKIN"
			elseif readyModel(form, option.Id) == nil then `NO SKIN FOR {string.upper(form)} YET`
			else "ONLY CHANGES THE LOOK"
		local text = if asking
			then "WAIT..."
			elseif not mine then (if free then "GET IT FREE" elseif canShop() then "SEE BUNDLE" else "LOCKED")
			elseif equipped == option.Id then "EQUIPPED"
			else "EQUIP"
		local theme = if not mine
			then (if free then "freeReward" else "orange")
			elseif equipped == option.Id then "gray"
			else "cyan"
		shelf.Show(index, option.Name, sub, text, theme)
	end
	for _, name in { "Perks", PaintballOffer.OwnedAttribute, "TornadoLevel" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	local assets = ReplicatedStorage:FindFirstChild("SkillAssets")
	if assets then
		assets.ChildAdded:Connect(function(child)
			if child.Name:match("_Paintball$") then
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
	return function(prefer: string?)
		if prefer then
			selected, status = prefer, ""
		end
		refresh()
	end
end

return SkinsMenu
