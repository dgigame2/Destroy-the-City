--!strict
-- SPRINT grátis: abriu o ESC com o atributo SprintOffer ligado (servidor), uma faixa larga cruza o meio da tela.
-- Com o menu do Roblox aberto ele cobre o meio e o jogo não recebe clique: o tênis e o nome ficam nos dois lados.
-- Fechou o menu, tudo corre para o meio e o CLAIM aparece. As tiras de cima e de baixo são do Ui/PauseMarquee.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(Shared.Remotes)

local Ui = script.Parent.Parent.Ui
local Feedback = require(script.Parent.Parent.Feedback)
local Hud = require(Ui.HudStyle)
local Style = require(Ui.Style)

local localPlayer = Players.LocalPlayer

local H = 270 -- altura da faixa (px de design)
local STAY = 15 -- s com o CLAIM na tela sem resposta
local LINES = 9

local SprintTrial = {}

local function frame(parent: Instance, name: string, w: number, h: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(w, h)
	f.Parent = parent
	return f
end

local function text(parent: Instance, value: string, size: number, y: number, w: number): TextLabel
	local label = Style.heavy("Title", value, size)
	label.TextWrapped = false
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0.5, y)
	label.Size = UDim2.fromOffset(w, size * 1.2)
	label.ZIndex = 5
	label.Parent = parent
	return label
end

function SprintTrial.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SprintTrial"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 21 -- acima das tiras do ESC (20)
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local dim = Instance.new("Frame")
	dim.Name = "Dim"
	dim.BackgroundColor3 = Color3.fromRGB(5, 8, 20)
	dim.BorderSizePixel = 0
	dim.Size = UDim2.fromScale(1, 1)
	dim.Parent = gui

	local band = Instance.new("Frame")
	band.Name = "Band"
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.BackgroundColor3 = Color3.new(1, 1, 1)
	band.BorderSizePixel = 0
	band.Rotation = -3
	band.ZIndex = 2
	band.Parent = gui
	local blue = Color3.fromRGB(10, 111, 208)
	local color = Instance.new("UIGradient")
	color.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, blue),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(53, 214, 255)),
		ColorSequenceKeypoint.new(1, blue),
	})
	color.Parent = band
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromRGB(5, 7, 15)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = band

	local lines: { { Frame: Frame, Speed: number, Phase: number } } = {}
	for i = 1, LINES do
		local line = Instance.new("Frame")
		line.Name = "Speed"
		line.BackgroundColor3 = Color3.new(1, 1, 1)
		line.BackgroundTransparency = 0.45
		line.BorderSizePixel = 0
		line.Size = UDim2.fromScale(0.08 + (i * 0.37 % 1) * 0.08, 0.035)
		line.Position = UDim2.fromScale(-1, 0.06 + 0.86 * (i - 1) / (LINES - 1))
		line.ZIndex = 3
		line.Parent = band
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = line
		table.insert(lines, { Frame = line, Speed = 1.1 + (i * 0.61 % 1) * 0.9, Phase = i * 0.29 })
	end

	local content = frame(band, "Content", 0, 0)
	content.ZIndex = 4
	local fit = Instance.new("UIScale")
	fit.Parent = content
	local shoe = frame(content, "Shoe", 270, 210)
	local shoeArt = Style.art("Icon", MonetizationConfig.Icons.TurboWind, UDim2.fromScale(1, 1), 5)
	shoeArt.ScaleType = Enum.ScaleType.Fit
	shoeArt.AnchorPoint = Vector2.new(0.5, 0.5)
	shoeArt.Position = UDim2.fromScale(0.5, 0.5)
	shoeArt.Parent = shoe
	local words = frame(content, "Words", 460, 150)
	local wordsFit = Instance.new("UIScale")
	wordsFit.Parent = words
	text(words, "FREE SPRINT", 62, -30, 460)
	local minutes = text(words, `{MonetizationConfig.SprintTrial.Seconds // 60} MINUTES`, 38, 40, 460)
	minutes.TextColor3 = Color3.fromRGB(255, 225, 74)

	local claim: () -> ()
	local close: () -> ()
	local claimBox = frame(content, "Claim", 320, 100)
	local claimFit = Instance.new("UIScale")
	claimFit.Parent = claimBox
	local claimHit = Hud.button(claimBox, "green", 0, 0, 100, 22, function()
		claim()
	end)
	claimHit.Size = UDim2.fromScale(1, 1)
	claimHit.Position = UDim2.fromScale(0.5, 0.5)
	local claimText = text(claimHit, "CLAIM", 48, -3, 300)
	claimText.ZIndex = 9

	local no = Instance.new("TextButton")
	no.Name = "NoThanks"
	no.Text = ""
	no.BackgroundTransparency = 1
	no.AnchorPoint = Vector2.new(0.5, 0.5)
	no.Position = UDim2.new(0.5, 400, 0.5, 72)
	no.Size = UDim2.fromOffset(260, 66)
	no.ZIndex = 4
	no.Parent = content
	text(no, "NO THANKS", 24, 0, 260)
	no.Activated:Connect(function()
		close()
	end)

	local shown, claiming = false, false
	local wait = 0 -- s com o CLAIM à vista
	local running: RBXScriptConnection? = nil

	local function move(target: Instance, goal: { [string]: any }, seconds: number, style: Enum.EasingStyle?)
		local time = if GuiService.ReducedMotionEnabled then 0 else seconds
		TweenService:Create(target, TweenInfo.new(time, style or Enum.EasingStyle.Back), goal):Play()
	end

	-- menuOpen: peças nos lados do menu do Roblox; senão, no meio com o CLAIM
	local function layout(menuOpen: boolean, seconds: number)
		local view = gui.AbsoluteSize
		local k = math.clamp(math.min(view.X / 1463, view.Y / 764) * 1.15, 0.5, 1.6)
		fit.Scale = k
		edge.Thickness = 8 * k
		band.Size = UDim2.new(1.15, 0, 0, H * k)
		local side = view.X / 2 / k -- meia tela em px de design
		move(shoe, { Position = UDim2.new(0.5, if menuOpen then 150 - side else -420, 0.5, 0) }, seconds)
		move(words, { Position = UDim2.new(0.5, if menuOpen then side - 150 else -30, 0.5, 0) }, seconds)
		move(wordsFit, { Scale = if menuOpen then 0.56 else 1 }, seconds)
		claimBox.Position = UDim2.new(0.5, 400, 0.5, -26)
		claimBox.Visible = not menuOpen
		no.Visible = not menuOpen
		move(dim, { BackgroundTransparency = if menuOpen then 1 else 0.45 }, seconds, Enum.EasingStyle.Quad)
	end

	close = function()
		shown = false
		gui.Enabled = false
		if running then
			running:Disconnect()
			running = nil
		end
	end

	claim = function()
		if claiming then
			return
		end
		claiming = true
		local ok, got = pcall(function()
			return Remotes.func(Remotes.Names.Functions.ClaimSprintTrial):InvokeServer()
		end)
		claiming = false
		Feedback.play(if ok and got == true then "Reward" else "Denied", { NoNumber = true })
		close()
	end

	local function animate(dt: number)
		if claimBox.Visible and not claiming then
			wait += dt
			if wait >= STAY then
				close()
				return
			end
		end
		if GuiService.ReducedMotionEnabled then
			return
		end
		local now = os.clock()
		for _, line in lines do
			line.Frame.Position =
				UDim2.fromScale(1.1 - ((now * line.Speed + line.Phase) % 1) * 1.4, line.Frame.Position.Y.Scale)
		end
		-- o tênis corre no lugar; o CLAIM pulsa
		shoeArt.Rotation = -4 + 7 * math.sin(now * 13)
		shoeArt.Position = UDim2.new(0.5, 0, 0.5, -14 * math.abs(math.sin(now * 13)))
		claimFit.Scale = 1 + 0.05 * math.sin(now * 6)
	end

	GuiService.MenuOpened:Connect(function()
		if localPlayer:GetAttribute("SprintOffer") ~= true and not shown then
			return
		end
		wait = 0
		if shown then
			layout(true, 0.25)
			return
		end
		shown = true
		gui.Enabled = true
		dim.BackgroundTransparency = 1
		layout(true, 0)
		band.Position = UDim2.fromScale(-0.7, 0.5)
		move(band, { Position = UDim2.fromScale(0.5, 0.5) }, 0.45)
		if running == nil then
			running = RunService.RenderStepped:Connect(animate)
		end
	end)
	GuiService.MenuClosed:Connect(function()
		if shown then
			layout(false, 0.4)
		end
	end)
	Style.onResize(gui, function()
		if shown then
			layout(GuiService.MenuIsOpen, 0)
		end
	end)
end

return SprintTrial
