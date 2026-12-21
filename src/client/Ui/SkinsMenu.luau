--!strict
-- Guarda-roupa: a forma vem do nível. Só a aparência é selecionada por aqui.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.MonetizationConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local SkinConfig = require(Shared.Config.TornadoSkinConfig)
local Ui = require(Shared.Config.UiConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoSkins = require(Shared.Logic.TornadoSkins)
local Remotes = require(Shared.Remotes)
local Models = require(script.Parent.Parent.City.VisualModels)
local Menu = require(script.Parent.Menu)

local SkinsMenu = {}
local player = Players.LocalPlayer
local cfg = TornadoConfig :: Tornado.Config
local WIDTH = 536
local PREVIEW_H = 236
local ROW = 74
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
SkinsMenu.Height = PREVIEW_H + ROW * #options + 84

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
	local width = math.max(size.X, size.Z, size.Y, 0.1)
	model:PivotTo(model:GetPivot() - cf.Position)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	local direction = Vector3.new(2.6, 1.1, 3.4).Unit
	camera.CFrame = CFrame.lookAt(direction * width * 2.12, Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	model.Parent = view
end

function SkinsMenu.build(
	parent: Frame,
	active: () -> boolean,
	canShop: () -> boolean,
	openBundle: (string) -> ()
): (string?) -> ()
	local preview = Menu.block(parent, "navy", 6, 4, WIDTH, PREVIEW_H, 18, true)
	local viewport = Instance.new("ViewportFrame")
	viewport.BackgroundTransparency = 1
	viewport.Position = UDim2.fromOffset(12, 62)
	viewport.Size = UDim2.fromOffset(WIDTH - 24, 136)
	viewport.Ambient = Color3.fromRGB(165, 170, 190)
	viewport.LightColor = Color3.fromRGB(255, 245, 235)
	viewport.LightDirection = Vector3.new(-0.4, -0.7, -0.6)
	viewport.ZIndex = 2
	viewport.Parent = preview
	local image = Menu.icon(preview, "", WIDTH / 2, 130, 112)
	local formLabel = Menu.label(preview, WIDTH / 2, 30, "", 19)
	Menu.fitText(formLabel, WIDTH - 160)
	local previewLabel = Menu.label(preview, WIDTH / 2, 210, "", 14)
	Menu.fitText(previewLabel, WIDTH - 24)
	local selected = (player:GetAttribute(SkinConfig.Attribute) :: string?) or SkinConfig.Default
	local index = formIndex()
	local shownCurrent = true
	local asking = false
	local status = Menu.label(parent, WIDTH / 2 + 6, SkinsMenu.Height - 50, "", 13)
	Menu.fitText(status, WIDTH)
	local note = Menu.label(parent, WIDTH / 2 + 6, SkinsMenu.Height - 26, "SKINS CHANGE APPEARANCE ONLY", 12)
	Menu.fitText(note, WIDTH)
	local refresh: () -> ()
	local function step(delta: number)
		index = ((index + delta - 1) % #cfg.Forms) + 1
		shownCurrent = index == formIndex()
		status.Text = ""
		refresh()
	end
	for _, dir in { -1, 1 } do
		local button = Menu.button(preview, "purple", if dir < 0 then 12 else WIDTH - 72, 10, 60, 49, 12, function()
			step(dir)
		end)
		Menu.label(button, 30, Menu.mid(49), if dir < 0 then "<" else ">", 20)
	end

	local rows: { { Card: GuiObject, Detail: TextLabel, Action: TextButton, Text: TextLabel } } = {}
	for i, option in options do
		local row = Menu.button(parent, "navy", 6, PREVIEW_H + 12 + (i - 1) * ROW, WIDTH, ROW - 7, 12, function()
			selected = option.Id
			status.Text = ""
			refresh()
		end)
		local art = if option.Art ~= "" then option.Art else Ui.FormIcons.Breeze
		Menu.icon(row, art, 40, 30, 50)
		Menu.fitText(Menu.label(row, 73, 20, option.Name, 15, "l"), 258)
		local detail = Menu.label(row, 73, 43, "", 11, "l", Color3.fromRGB(208, 230, 255))
		Menu.fitText(detail, 258)
		local action = Menu.button(row, "purple", WIDTH - 186, 7, 174, 49, 10, function()
			if asking then
				return
			end
			selected = option.Id
			if option.Bundle ~= "" and not getOwned()[option.Bundle] then
				if canShop() then
					openBundle(option.Bundle)
				else
					status.Text = "SHOP UNLOCKS AFTER THE TUTORIAL"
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
			status.Text = "EQUIPPING..."
			refresh()
			task.spawn(function()
				local ok, accepted, reason = pcall(function()
					return Remotes.func(Remotes.Names.Functions.EquipSkin):InvokeServer(option.Id)
				end)
				asking = false
				status.Text = if ok and accepted == true
					then "SKIN UPDATED"
					else ERROR_TEXT[tostring(reason)] or "COULD NOT EQUIP SKIN"
				refresh()
			end)
		end)
		local actionText = Menu.label(action, 87, Menu.mid(49), "", 12)
		Menu.fitText(actionText, 174)
		rows[i] = { Card = row, Detail = detail, Action = action, Text = actionText }
	end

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
			return
		end
		local owned = getOwned()
		local equipped = player:GetAttribute(SkinConfig.Attribute) or SkinConfig.Default
		local actual = cfg.Forms[formIndex()].Name
		local form = cfg.Forms[index].Name
		local selectedModel = readyModel(form, selected)
		local skinReady = selectedModel ~= nil
		local displayModel = if selectedModel and skinReady then selectedModel else baseName(form)
		formLabel.Text = string.upper(form) .. (if form == actual then "  •  CURRENT FORM" else "  •  PREVIEW")
		if rendered ~= displayModel then
			viewport.CurrentCamera = nil
			viewport:ClearAllChildren()
			local model = if skinReady then Models.cloneSkin(displayModel) else Models.clone(displayModel)
			if model then
				previewModel(viewport, model)
			end
			-- A arte de vitrine nunca finge ser a versão da forma que ainda não tem modelo.
			image.Image = Ui.FormIcons[form] or ""
			image.Visible = model == nil
			rendered = if model then displayModel else ""
		end
		previewLabel.Text = if selected == SkinConfig.Default
			then "DEFAULT LOOK"
			elseif not skinReady or rendered ~= displayModel then "SKIN NOT AVAILABLE ON THIS FORM"
			elseif selectedModel == SkinConfig.Models.Dragon then "GALAXY DRAGON  •  BABY DRAGON"
			elseif selected == "Dragon" then "GALAXY DRAGON"
			else "CANDY SWIRL"
		for i, option in options do
			local row = rows[i]
			local selectedHere = option.Id == selected
			local ownedHere = option.Bundle == "" or owned[option.Bundle] == true
			local appliesHere = option.Bundle == "" or readyModel(actual, option.Id) ~= nil
			Menu.repaint(row.Card, if selectedHere then option.Color else "navy", 12)
			row.Detail.Text = if not ownedHere
				then "BUNDLE REQUIRED"
				elseif not appliesHere then if equipped == option.Id
					then "BASE LOOK ACTIVE ON THIS FORM"
					else "BASE LOOK ON THIS FORM"
				elseif equipped == option.Id then "ACTIVE APPEARANCE"
				else "READY TO EQUIP"
			row.Text.Text = if asking
				then "WAIT..."
				elseif not ownedHere then if canShop() then "GET BUNDLE" else "LOCKED"
				elseif equipped == option.Id then "EQUIPPED"
				elseif not appliesHere then "SAVE PREFERENCE"
				else "EQUIP"
			Menu.repaint(
				row.Action,
				if not ownedHere then "orange" elseif equipped == option.Id then "gray" else "green",
				10
			)
		end
	end
	player:GetAttributeChangedSignal("Perks"):Connect(refresh)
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
			status.Text = ""
		end
		refresh()
	end
end

return SkinsMenu
