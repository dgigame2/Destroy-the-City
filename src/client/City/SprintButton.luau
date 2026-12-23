--!strict
-- Botão SPRINT (liga/desliga) acima dos botões PULL/SKILL. Quem não tem o passe vê OFF + preço; o clique abre a compra.
-- Estado ligado = atributo PerkSpeed > 0 (servidor); posse = atributo Passes (JSON). Só aparece depois do tutorial.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local SprintHudConfig = require(Shared.Config.SprintHudConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Remotes = require(Shared.Remotes)

local Style = require(script.Parent.Parent.Ui.Style)
local Motion = require(script.Parent.Parent.Ui.Motion)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local cfg = SprintHudConfig
local localPlayer = Players.LocalPlayer

local SprintButton = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function pass(): any
	for _, p in MonetizationConfig.Passes do
		if p.Key == cfg.Key then
			return p
		end
	end
	return nil
end

local function owned(): boolean
	local text = localPlayer:GetAttribute("Passes")
	if type(text) ~= "string" then
		return false
	end
	local ok, value = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	return ok and type(value) == "table" and value[cfg.Key] == true
end

local function isOn(): boolean
	local speed = localPlayer:GetAttribute(cfg.Attribute)
	return type(speed) == "number" and speed > 0
end

function SprintButton.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "SprintHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 0 -- mesma faixa do PvpHud (HUD < menus)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local root = Instance.new("Frame")
	root.Name = "Sprint"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(1, 1)
	root.Size = UDim2.fromOffset(cfg.W, math.max(cfg.H, UiConfig.MinTouch))
	root.Parent = gui

	-- dois blocos empilhados (ligado = ciano; desligado = escuro): trocar Visible evita repintar o mesmo Frame
	local offBlock = Style.block("Off", "dark", UDim2.fromScale(1, 1), 1, 14, false)
	offBlock.Parent = root
	local onBlock = Style.block("On", "cyan", UDim2.fromScale(1, 1), 1, 14, false)
	onBlock.Parent = root

	local icon = Style.art("Icon", MonetizationConfig.Icons.TurboWind, UDim2.fromOffset(cfg.Icon, cfg.Icon), 3)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 8, 0.5, -2)
	icon.Parent = root

	local textX = 8 + cfg.Icon + 4
	local switchW = cfg.Switch.W
	local title = Style.heavy("Title", "SPRINT", cfg.TextSize)
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.new(0, textX, 0.5, -11)
	title.Size = UDim2.fromOffset(cfg.W - textX - switchW - 14, cfg.TextSize + 2)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 3
	title.Parent = root

	local sub = Style.heavy("Sub", "", cfg.SubSize)
	sub.AnchorPoint = Vector2.new(0, 0.5)
	sub.Position = UDim2.new(0, textX, 0.5, 8)
	sub.Size = title.Size
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.ZIndex = 3
	sub.Parent = root

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -8, 0.5, -2)
	track.Size = UDim2.fromOffset(switchW, cfg.Switch.H)
	track.ZIndex = 3
	track.Parent = root
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0.5, 0)
	trackCorner.Parent = track
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.BackgroundColor3 = rgb(cfg.Knob)
	knob.Size = UDim2.fromOffset(cfg.Switch.Knob, cfg.Switch.Knob)
	knob.ZIndex = 4
	knob.Parent = track
	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(0.5, 0)
	knobCorner.Parent = knob
	local inset = (cfg.Switch.H - cfg.Switch.Knob) / 2

	local click = Instance.new("TextButton")
	click.Name = "Click"
	click.BackgroundTransparency = 1
	click.Text = ""
	click.Size = UDim2.fromScale(1, 1)
	click.ZIndex = 6
	click.Parent = root
	Motion.button(click, root)

	local p = pass()
	local first = true
	local function refresh()
		local have = owned()
		local on = have and isOn()
		onBlock.Visible = on
		offBlock.Visible = not on
		track.BackgroundColor3 = rgb(if on then cfg.OnTrack else cfg.OffTrack)
		local x = if on then switchW - cfg.Switch.Knob - inset else inset
		local goal = UDim2.fromOffset(x, cfg.Switch.H / 2)
		if first or GuiService.ReducedMotionEnabled then
			knob.Position = goal
		else
			TweenService:Create(knob, TweenInfo.new(cfg.SlideTime, Enum.EasingStyle.Quad), { Position = goal }):Play()
		end
		first = false
		if have then
			sub.Text = if on then "ON" else "OFF"
			sub.TextColor3 = if on then Color3.new(1, 1, 1) else rgb(cfg.Yellow)
		else
			sub.Text = "OFF"
			sub.TextColor3 = rgb(cfg.Yellow)
		end
		root.Visible = localPlayer:GetAttribute(RewardsConfig.TutorialFlag) ~= true
	end

	-- lugar: logo acima de PULL/SKILL (toque: BurstButton; PC: Keys), rente à direita; lê o retângulo real deles
	local function place()
		local pvp = playerGui:FindFirstChild("PvpHud")
		local top: number? = nil
		if pvp then
			for _, name in { "BurstButton", "Keys" } do
				local item = pvp:FindFirstChild(name)
				if item and item:IsA("GuiObject") and item.Visible then
					top = item.AbsolutePosition.Y - gui.AbsolutePosition.Y
					break
				end
			end
		end
		local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or gui.AbsoluteSize
		local y = if top then top - cfg.Gap else viewport.Y * 0.7
		root.Position = UDim2.new(1, -cfg.Edge, 0, math.max(y, root.AbsoluteSize.Y))
	end
	Style.onResize(gui, place)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(place)
	end
	-- o PvpHud posiciona os botões depois de nós: reencaixa quando eles mudam de lugar
	task.spawn(function()
		local pvp = playerGui:WaitForChild("PvpHud", 30)
		if not pvp then
			return
		end
		for _, name in { "BurstButton", "Keys" } do
			local item = pvp:WaitForChild(name, 5)
			if item and item:IsA("GuiObject") then
				item:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
				item:GetPropertyChangedSignal("Visible"):Connect(place)
			end
		end
		place()
	end)

	click.Activated:Connect(function()
		if owned() then
			Remotes.event(Remotes.Names.Events.Sprint):FireServer(not isOn())
		elseif not p or p.PassId == 0 then
			InterfaceController.toast("COMING SOON")
		else
			MarketplaceService:PromptGamePassPurchase(localPlayer, p.PassId)
		end
	end)

	for _, attribute in { "Passes", cfg.Attribute, RewardsConfig.TutorialFlag } do
		localPlayer:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()
	place()
end

return SprintButton
