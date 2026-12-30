--!strict
-- Botão SPRINT (liga/desliga) acima dos botões PULL/SKILL. Quem não tem o passe vê OFF + preço; o clique abre a compra.
-- Estado ligado = atributo PerkSpeed > 0 (servidor); posse = atributo Passes (JSON). Só aparece depois do tutorial.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local SprintHudConfig = require(Shared.Config.SprintHudConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Remotes = require(Shared.Remotes)

local Style = require(script.Parent.Parent.Ui.Style)
local Motion = require(script.Parent.Parent.Ui.Motion)
local PassModal = require(script.Parent.Parent.Ui.PassModal)

local cfg = table.clone(SprintHudConfig) :: any
if UserInputService.TouchEnabled then
	for key, value in SprintHudConfig.Touch :: any do
		cfg[key] = value
	end
end
local localPlayer = Players.LocalPlayer

local SprintButton = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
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

local height = math.max(cfg.H, UiConfig.MinTouch)
local mid = (height - Style.Depth) / 2 -- centro da face do bloco (a faixa de baixo não conta)
local textX = 8 + cfg.Icon + 4
local switchW = cfg.Switch.W

export type Face = {
	Root: Frame,
	Icon: ImageLabel,
	Title: TextLabel,
	Track: Frame,
	Click: TextButton,
	Set: (on: boolean) -> (),
}

-- O desenho do botão (ícone, nome e interruptor). O AUTO SKILL usa o mesmo, para os dois serem iguais.
function SprintButton.face(parent: Instance, name: string, iconId: string, text: string): Face
	local root = Instance.new("Frame")
	root.Name = name
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(1, 1)
	root.Size = UDim2.fromOffset(cfg.W, height)
	root.Parent = parent

	Style.flat(root) -- cartão liso, sem studs (26/12); a cor e a bolinha já dizem se está ligado
	-- dois blocos empilhados (ligado = ciano; desligado = azul-acinzentado): trocar Visible evita repintar o mesmo Frame
	local offBlock = Style.block("Off", "slate", UDim2.fromScale(1, 1), 1, 14, false)
	offBlock.Parent = root
	local onBlock = Style.block("On", "cyan", UDim2.fromScale(1, 1), 1, 14, false)
	onBlock.Parent = root

	local icon = Style.art("Icon", iconId, UDim2.fromOffset(cfg.Icon, cfg.Icon), 3)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromOffset(8, mid)
	icon.Parent = root

	local title = Style.heavy("Title", text, cfg.TextSize)
	title.AnchorPoint = Vector2.new(0, 0.5)
	title.Position = UDim2.fromOffset(textX, mid)
	title.Size = UDim2.fromOffset(cfg.W - textX - switchW - 14, cfg.TextSize + 6)
	title.TextScaled = true
	Style.capText(title, cfg.TextSize, 9)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 3
	title.Parent = root

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -8, 0, mid)
	track.Size = UDim2.fromOffset(switchW, cfg.Switch.H)
	track.Visible = switchW > 0
	track.ZIndex = 3
	track.Parent = root
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0.5, 0)
	trackCorner.Parent = track
	local trackLine = Instance.new("UIStroke")
	trackLine.Thickness = 2
	trackLine.Parent = track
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

	local first = true
	local function set(on: boolean)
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
		icon.ImageColor3 = if on then Color3.new(1, 1, 1) else rgb(cfg.OffIcon)
	end
	return { Root = root, Icon = icon, Title = title, Track = track, Click = click, Set = set }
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

	local face = SprintButton.face(gui, "Sprint", MonetizationConfig.Icons.TurboWind, "SPRINT")
	local root, icon, title, track, click = face.Root, face.Icon, face.Title, face.Track, face.Click

	-- SPRINT grátis: tempo no lugar do nome e barra redonda embaixo
	local bar = Instance.new("Frame")
	bar.Name = "TrialBar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.BackgroundColor3 = Color3.fromRGB(11, 20, 48)
	bar.ZIndex = 3
	bar.Visible = false
	bar.Parent = root
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.ZIndex = 4
	fill.Parent = bar
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.35
	shine.BorderSizePixel = 0
	shine.Position = UDim2.new(0, 4, 0.18, 0)
	shine.Size = UDim2.new(1, -8, 0.2, 0)
	shine.ZIndex = 5
	shine.Parent = fill
	for _, part in { bar, fill, shine } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = part
	end
	local barLine = Instance.new("UIStroke")
	barLine.Thickness = 2
	barLine.Parent = bar
	local tint = Instance.new("UIGradient")
	tint.Rotation = 90
	tint.Parent = fill
	local yellow = ColorSequence.new(Color3.fromRGB(255, 236, 100), Color3.fromRGB(255, 154, 18))
	local red = ColorSequence.new(Color3.fromRGB(255, 130, 112), Color3.fromRGB(214, 18, 44))

	local function trialLeft(): number?
		local left = localPlayer:GetAttribute("SprintTrialLeft")
		return if type(left) == "number" and left > 0 then left else nil
	end
	local wasTrial = false
	local columnW = 0 -- largura desenhada do PULL (PC: a da coluna SKILL/PULL); o botão fica igual, para alinhar os dois lados
	local redraw = false
	local function widthOf(base: number): number
		return math.max(base, columnW)
	end
	local function drawTrial(left: number?)
		local trial = cfg.Trial
		if redraw or (left ~= nil) ~= wasTrial then
			redraw = false
			wasTrial = left ~= nil
			local w, h = widthOf(if left then trial.W else cfg.W), if left then trial.H else height
			local y = if left then (h - Style.Depth - trial.Bar) / 2 - 1 else mid
			root.Size = UDim2.fromOffset(w, h)
			icon.Position = UDim2.fromOffset(8, y)
			track.Position = UDim2.new(1, -8, 0, y)
			title.Position = UDim2.fromOffset(textX, y)
			title.Size = UDim2.fromOffset(w - textX - switchW - 14, (if left then trial.Text else cfg.TextSize) + 6)
			Style.capText(title, if left then trial.Text else cfg.TextSize, 9)
			title.TextXAlignment = if left then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			bar.Visible = left ~= nil
			bar.Position = UDim2.new(0.5, 0, 0, h - Style.Depth - 6)
			bar.Size = UDim2.new(1, -20, 0, trial.Bar)
			title.Text = "SPRINT"
			title.TextColor3 = Color3.new(1, 1, 1)
		end
		if left then
			local low = left <= cfg.LowSeconds
			title.Text = string.format("%d:%02d", left // 60, left % 60)
			title.TextColor3 = if low then Color3.fromRGB(255, 141, 125) else Color3.fromRGB(255, 225, 74)
			tint.Color = if low then red else yellow
			-- nunca mais fina que a altura: a ponta fica sempre redonda
			local full = widthOf(trial.W) - 20
			fill.Size = UDim2.new(
				0,
				math.max(trial.Bar, full * math.min(1, left / MonetizationConfig.SprintTrial.Seconds)),
				1,
				0
			)
		end
	end

	local function refresh()
		local left = if owned() then nil else trialLeft()
		drawTrial(left)
		local have = owned() or left ~= nil
		local on = have and isOn()
		face.Set(on)
		root.Visible = left ~= nil
			or (
				localPlayer:GetAttribute("TutorialDone") == true
				and localPlayer:GetAttribute(RewardsConfig.TutorialFlag) ~= true
			)
	end

	-- lugar: logo acima de PULL/SKILL (toque: BurstButton; PC: Keys), com a mesma borda direita; lê o retângulo real deles
	local function place()
		local pvp = playerGui:FindFirstChild("PvpHud")
		local top: number? = nil
		local edge = cfg.Edge
		if pvp then
			for _, name in { "BurstButton", "Keys" } do
				local item = pvp:FindFirstChild(name)
				if item and item:IsA("GuiObject") and item.Visible then
					top = item.AbsolutePosition.Y - gui.AbsolutePosition.Y
					edge = gui.AbsolutePosition.X + gui.AbsoluteSize.X - (item.AbsolutePosition.X + item.AbsoluteSize.X)
					local column = math.round(item.AbsoluteSize.X)
					if column ~= columnW then
						columnW = column
						redraw = true
						refresh()
					end
					break
				end
			end
		end
		local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or gui.AbsoluteSize
		local y = if top then top - cfg.Gap else viewport.Y * 0.7
		root.Position = UDim2.new(1, -edge, 0, math.max(y, root.AbsoluteSize.Y))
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
				item:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
				item:GetPropertyChangedSignal("Visible"):Connect(place)
			end
		end
		place()
	end)

	click.Activated:Connect(function()
		if owned() or trialLeft() then
			Remotes.event(Remotes.Names.Events.Sprint):FireServer(not isOn())
		else
			PassModal.offer(cfg.Key)
		end
	end)

	for _, attribute in { "Passes", cfg.Attribute, RewardsConfig.TutorialFlag, "TutorialDone", "SprintTrialLeft" } do
		localPlayer:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()
	place()
end

return SprintButton
