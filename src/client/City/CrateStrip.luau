--!strict
-- Faixa de caixas no HUD: últimos objetos ganhos (abertura manual ou AUTO OPEN), acima do botão SPRINT.
-- Toque abre a janela OBJECTS na aba CRATES (CrateStrip.open, ligado pelo WindClient). Some no tutorial e sem caixas.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateStripConfig = require(Shared.Config.CrateStripConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Wind = require(Shared.Logic.Wind)
local Remotes = require(Shared.Remotes)

local Style = require(script.Parent.Parent.Ui.Style)
local Motion = require(script.Parent.Parent.Ui.Motion)

local cfg = CrateStripConfig
local localPlayer = Players.LocalPlayer

local CrateStrip = {}
CrateStrip.open = function() end :: () -> ()
CrateStrip.showAuto = function(_crateId: string, _results: any) end :: (string, any) -> ()

type Entry = { Id: string, Result: string }
local items: { Entry } = {}
local serial = 0
local refresh: () -> () = function() end
local slideFrom = 0
local hiddenMode = false -- HIDE usado com AUTO OPEN ligado: só então a faixa aparece

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- results: { {Id, Result, Scrap} } na ordem do sorteio; o último fica à esquerda
function CrateStrip.push(_crateId: string, results: any)
	if type(results) ~= "table" then
		return
	end
	local count = 0
	for _, r in results do
		if type(r) == "table" and type(r.Id) == "string" and Wind.find(WindConfig, r.Id) then
			table.insert(items, 1, { Id = r.Id, Result = tostring(r.Result) })
			count += 1
		end
	end
	if count == 0 then
		return
	end
	while #items > cfg.Slots do
		table.remove(items)
	end
	slideFrom = count
	refresh()
end

-- HIDE: o AUTO OPEN segue num mini painel no canto (por cima das janelas), com STOP
function CrateStrip.isHidden(): boolean
	return hiddenMode
end

function CrateStrip.hidden()
	hiddenMode = localPlayer:GetAttribute(cfg.Auto.Attribute) ~= nil
	refresh()
end

-- janela de caixas aberta de novo: a faixa some
function CrateStrip.shown()
	hiddenMode = false
	refresh()
end

function CrateStrip.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "CrateStrip"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 21 -- acima das janelas (Menus 20): com OBJECTS aberta o painel continua usável
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local stripW = cfg.Slots * cfg.Icon + (cfg.Slots - 1) * cfg.Gap
	local stopH = 44
	local textH = cfg.CaptionH + 4 + stopH
	local fullH = cfg.Icon + 2 + textH
	local root = Instance.new("Frame")
	root.Name = "Strip"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(1, 1)
	root.Size = UDim2.fromOffset(stripW, fullH)
	root.Visible = false
	root.Parent = gui

	-- fundo escuro só atrás da faixa (BlurEffect borraria o jogo todo): duas camadas, a de fora mais fraca, para a borda ficar suave
	for layer, pad in cfg.Backdrop.Pads do
		local back = Instance.new("Frame")
		back.Name = `Backdrop{layer}`
		back.BackgroundColor3 = Color3.new(0, 0, 0)
		back.BackgroundTransparency = cfg.Backdrop.Transparency[layer]
		back.AnchorPoint = Vector2.new(0.5, 0.5)
		back.Position = UDim2.fromScale(0.5, 0.5)
		back.Size = UDim2.new(1, pad * 2, 1, pad * 2)
		back.ZIndex = 0
		back.Active = false
		back.Parent = root
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, cfg.Backdrop.Radius + pad)
		round.Parent = back
	end
	local slots: { { Frame: Frame, Icon: ImageLabel, Stroke: UIStroke } } = {}
	for i = 1, cfg.Slots do
		local frame = Instance.new("Frame")
		frame.Name = `Slot{i}`
		frame.Size = UDim2.fromOffset(cfg.Icon, cfg.Icon)
		frame.Position = UDim2.fromOffset((i - 1) * (cfg.Icon + cfg.Gap), 0)
		frame.BackgroundColor3 = Color3.fromRGB(13, 24, 50)
		frame.Visible = false
		frame.Parent = root
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 9)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Parent = frame
		local icon = Style.art("Icon", "", UDim2.fromOffset(cfg.Icon - 8, cfg.Icon - 8), 3)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Parent = frame
		slots[i] = { Frame = frame, Icon = icon, Stroke = stroke }
	end
	local caption = Style.heavy("Caption", "", cfg.CaptionSize)
	caption.AnchorPoint = Vector2.new(0.5, 1)
	caption.Position = UDim2.new(0.5, 0, 1, -stopH - 4)
	caption.Size = UDim2.new(1, 0, 0, cfg.CaptionH)
	caption.TextColor3 = rgb(cfg.Yellow)
	caption.Parent = root

	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 10
	hit.Parent = root
	hit.Activated:Connect(function()
		CrateStrip.open()
	end)

	local stop = Instance.new("TextButton")
	stop.Name = "Stop"
	stop.Text = "STOP"
	stop.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	stop.TextSize = 22
	stop.TextColor3 = Color3.new(1, 1, 1)
	stop.BackgroundColor3 = Color3.fromRGB(220, 58, 66)
	stop.AnchorPoint = Vector2.new(0.5, 1)
	stop.Position = UDim2.fromScale(0.5, 1)
	stop.Size = UDim2.new(1, 0, 0, stopH)
	stop.ZIndex = 11
	local stopCorner = Instance.new("UICorner")
	stopCorner.CornerRadius = UDim.new(0, 10)
	stopCorner.Parent = stop
	local stopLine = Instance.new("UIStroke")
	stopLine.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stopLine.Thickness = 2
	stopLine.Parent = stop
	stop.Parent = root
	stop.Activated:Connect(function()
		pcall(function()
			Remotes.func(Remotes.Names.Functions.AutoCrate):InvokeServer(false)
		end)
	end)

	local function autoCrate(): any
		local id = localPlayer:GetAttribute(cfg.Auto.Attribute)
		for _, def in WindConfig.Crates do
			if def.Id == id then
				return def
			end
		end
		return nil
	end

	-- lugar: acima do SPRINT (rente à direita); sem altura livre abaixo do QUESTS/BUFFS, encolhe a faixa
	local function place()
		local sprint = playerGui:FindFirstChild("SprintHud")
		if sprint and not (sprint :: ScreenGui).Enabled and root.Position ~= UDim2.new() then
			return -- janela aberta (HUD desligado): fica onde estava
		end
		local anchor = sprint and sprint:FindFirstChild("Sprint")
		local auto = sprint and sprint:FindFirstChild("AutoSkill") -- fica em cima do SPRINT
		if auto and (auto :: GuiObject).Visible then
			anchor = auto
		end
		local bottom: number
		if anchor and anchor:IsA("GuiObject") and anchor.Visible and (sprint :: ScreenGui).Enabled then
			bottom = anchor.AbsolutePosition.Y - gui.AbsolutePosition.Y - cfg.AboveGap
		else
			bottom = gui.AbsoluteSize.Y * 0.7
		end
		local limit = 0
		for _, path in { { "QuestHud", "Panel" }, { "BuffHud", "Column" } } do
			local screen = playerGui:FindFirstChild(path[1])
			local item = screen and screen:FindFirstChild(path[2])
			if item and item:IsA("GuiObject") and item.Visible and (screen :: ScreenGui).Enabled then
				local right = item.AbsolutePosition.X + item.AbsoluteSize.X
				if right > gui.AbsoluteSize.X - stripW - 8 then
					limit = math.max(limit, item.AbsolutePosition.Y + item.AbsoluteSize.Y - gui.AbsolutePosition.Y + 8)
				end
			end
		end
		local room = bottom - limit
		local showIcons = room >= fullH
		-- sem altura para tudo: texto e STOP (o STOP nunca some)
		local height = if showIcons then fullH else textH
		root.Size = UDim2.fromOffset(stripW, height)
		root.Position = UDim2.new(1, -6, 0, bottom)
		root:SetAttribute("Icons", showIcons)
		root:SetAttribute("Room", room)
	end
	Style.onResize(gui, place)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(place)
	end
	task.spawn(function()
		local sprint = playerGui:WaitForChild("SprintHud", 30)
		local anchor = sprint and sprint:WaitForChild("Sprint", 5)
		if anchor and anchor:IsA("GuiObject") then
			anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
			anchor:GetPropertyChangedSignal("Visible"):Connect(place)
		end
		local auto = sprint and sprint:WaitForChild("AutoSkill", 5)
		if auto and auto:IsA("GuiObject") then
			auto:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
			auto:GetPropertyChangedSignal("Visible"):Connect(place)
		end
		place()
	end)

	refresh = function()
		local restricted = localPlayer:GetAttribute("CratesBlocked") == true
		local tutorial = localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
		local crate = autoCrate()
		if crate == nil then
			hiddenMode = false
		end
		local show = not restricted and not tutorial and crate ~= nil and hiddenMode
		root.Visible = show
		if not show then
			return
		end
		place()
		local icons = root:GetAttribute("Icons") == true
		caption.Text = "AUTO OPENING - TAP"
		for i, s in slots do
			local entry = items[i]
			local object = if entry then Wind.find(WindConfig, entry.Id) else nil
			s.Frame.Visible = icons and object ~= nil
			if object then
				local tint = rgb(WindConfig.RarityColor[object.Rarity] or { 255, 255, 255 })
				s.Icon.Image = object.Icon
				s.Stroke.Color = tint
				s.Frame.BackgroundColor3 = Color3.fromRGB(13, 24, 50):Lerp(tint, 0.25)
			end
		end
		-- novos entram à esquerda e empurram os outros; item novo ou raro ganha um pop curto
		if slideFrom > 0 and icons and not GuiService.ReducedMotionEnabled then
			for i, s in slots do
				if i > slideFrom and s.Frame.Visible then
					local rest = (i - 1) * (cfg.Icon + cfg.Gap)
					s.Frame.Position = UDim2.fromOffset(rest - slideFrom * (cfg.Icon + cfg.Gap), 0)
					TweenService:Create(
						s.Frame,
						TweenInfo.new(cfg.SlideTime, Enum.EasingStyle.Quad),
						{ Position = UDim2.fromOffset(rest, 0) }
					):Play()
				end
			end
			local first = items[1]
			local object = if first then Wind.find(WindConfig, first.Id) else nil
			if object then
				local tier = cfg.Tier[object.Rarity] or 1
				if first.Result == "new" or tier >= cfg.HighlightFrom then
					Motion.pop(slots[1].Frame)
				end
			end
		end
		slideFrom = 0
		serial += 1
		local mine = serial
		task.delay(cfg.Linger + 0.1, function()
			if mine == serial then
				refresh()
			end
		end)
	end

	Remotes.event(Remotes.Names.Events.AutoCrateOpened).OnClientEvent:Connect(function(crateId: string, results: any)
		if crateId ~= WindConfig.OpCrate.Id then -- a faixa é só do AUTO; a paga não entrega o resultado antes da animação
			CrateStrip.push(crateId, results)
		end
		CrateStrip.showAuto(crateId, results) -- com a janela aberta, a abertura aparece na animação normal
	end)
	for _, attribute in { cfg.Auto.Attribute, "Scrap", "CratesBlocked", RewardsConfig.TutorialFlag } do
		localPlayer:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()
end

return CrateStrip
