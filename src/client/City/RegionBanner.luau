--!strict
-- Banner de região: ao cruzar o limite (RegionClient.onRegionChanged) mostra o nome grande e "LV 9+ · texto"
-- embaixo do EVOLVE, por UiConfig.RegionBanner.Hold segundos. Entrada: desce e aparece, nome com overshoot, linha
-- de baixo logo depois. Saída: sobe e some rápido. Região nova no meio reinicia. No tutorial fica embaixo do objetivo
-- e só aparece depois da 1ª destruição (não disputa com a 1ª instrução).
-- Só texto com contorno sobre uma faixa escura que some nas pontas (não tapa o jogo nem recebe clique).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RewardsConfig = require(Shared.Config.RewardsConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local UiConfig = require(Shared.Config.UiConfig)

local HudFx = require(script.Parent.Parent.Ui.HudFx)
local Motion = require(script.Parent.Parent.Ui.Motion)
local NoticeQueue = require(script.Parent.Parent.Ui.NoticeQueue)
local Style = require(script.Parent.Parent.Ui.Style)
local RegionClient = require(script.Parent.RegionClient)

local look = UiConfig.RegionBanner
local YELLOW = Color3.fromHex("#FFD36E")
local LIGHT = Color3.fromHex("#F5F8FF")

local RegionBanner = {}

local localPlayer = Players.LocalPlayer

local function line(parent: Instance, y: number, h: number, color: Color3): TextLabel
	local label = Style.heavy("Line", "", h)
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromOffset(look.W / 2, y)
	label.Size = UDim2.fromOffset(look.W, h)
	label.TextScaled = true
	label.TextColor3 = color
	label.ZIndex = 3
	-- o mínimo conta em px de tela (sem o UIScale) e cortava a frase; quem garante >= 12 px é o fit.Scale
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MinTextSize = 1
	end
	label.Parent = parent
	return label
end

local function fade(label: TextLabel, transparency: number)
	label.TextTransparency = transparency
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Transparency = transparency
	end
end

function RegionBanner.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "RegionBanner"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3 -- acima do HUD, abaixo das janelas
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local H = look.Name + 4 + look.Info
	local root = Instance.new("Frame")
	root.Name = "Banner"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Size = UDim2.fromOffset(look.W, H)
	root.Visible = false
	root.Active = false
	root.Parent = gui
	local fit = Instance.new("UIScale") -- tamanho da tela
	fit.Parent = root
	local band = Instance.new("Frame") -- faixa escura que some nas pontas
	band.Name = "Band"
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	band.Position = UDim2.fromScale(0.5, 0.5)
	band.Size = UDim2.new(1, 0, 1, 12)
	band.BackgroundColor3 = Color3.new(0, 0, 0)
	band.BorderSizePixel = 0
	band.ZIndex = 1
	band.Parent = root
	local edges = Instance.new("UIGradient")
	edges.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.55),
		NumberSequenceKeypoint.new(0.75, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	edges.Parent = band
	local name = line(root, 0, look.Name, Color3.new(1, 1, 1))
	local namePop = Instance.new("UIScale")
	namePop.Parent = name
	local info = line(root, look.Name + 4, look.Info, LIGHT)
	local shineName = Motion.gleam(name)

	-- embaixo do EVOLVE (mesmo se ele estiver escondido: o lugar é fixo), no centro
	local function anchorY(): number
		local below = 0
		if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then -- o objetivo do tutorial vem logo abaixo do EVOLVE
			local tutorialGui = playerGui:FindFirstChild("TutorialBanner")
			local objective = tutorialGui and tutorialGui:FindFirstChildOfClass("Frame")
			local used = if objective then objective.Size.Y.Offset else 0
			below = (if used > 0 then used else TutorialConfig.Banner.H) + TutorialConfig.Banner.Gap
		end
		local tornadoHud = playerGui:FindFirstChild("TornadoHud")
		local evolve = tornadoHud and tornadoHud:FindFirstChild("Evolve", true)
		local guide = playerGui:FindFirstChild("OrbStrip")
		local strip = guide and guide:FindFirstChild("Strip")
		local bar = evolve and evolve.Parent
		-- celular deitado: a faixa fica ao lado da barra de XP, não embaixo; aí quem manda é o EVOLVE
		local under = strip
			and strip:IsA("GuiObject")
			and bar
			and bar:IsA("GuiObject")
			and strip.AbsolutePosition.Y > bar.AbsolutePosition.Y + bar.AbsoluteSize.Y
		if under and strip and strip:IsA("GuiObject") and strip.Visible then
			return strip.AbsolutePosition.Y + strip.AbsoluteSize.Y - gui.AbsolutePosition.Y + look.Gap
		end
		if evolve and evolve:IsA("GuiObject") then
			local at, size = HudFx.rest(evolve) -- sem a batida do botão
			return at.Y + size.Y - gui.AbsolutePosition.Y + look.Gap + below
		end
		return gui.AbsoluteSize.Y * 0.28 + below
	end

	local serial = 0
	local playing: { Tween } = {}
	local function tween(
		object: Instance,
		seconds: number,
		style: Enum.EasingStyle,
		dir: Enum.EasingDirection,
		at: number,
		goal: { [string]: any }
	): Tween
		local item = TweenService:Create(object, TweenInfo.new(seconds, style, dir, 0, false, at), goal)
		item:Play()
		table.insert(playing, item)
		return item
	end
	local function stop()
		for _, item in playing do
			item:Cancel()
		end
		table.clear(playing)
	end

	local function hide(id: number)
		if id ~= serial then
			return
		end
		stop()
		local quadIn = Enum.EasingDirection.In
		local quad = Enum.EasingStyle.Quad
		local y = root.Position.Y.Offset
		tween(root, look.Out, quad, quadIn, 0, { Position = UDim2.new(0.5, 0, 0, y - look.Drop) })
		tween(band, look.Out, quad, quadIn, 0, { BackgroundTransparency = 1 })
		for _, label in { name, info } do
			tween(label, look.Out, quad, quadIn, 0, { TextTransparency = 1 })
			local stroke = label:FindFirstChildOfClass("UIStroke")
			if stroke then
				tween(stroke, look.Out, quad, quadIn, 0, { Transparency = 1 })
			end
		end
		task.delay(look.Out, function()
			if id == serial then
				root.Visible = false
			end
		end)
	end

	local function show(region: { Name: string, Info: string, Recommended: string? })
		serial += 1
		local mine = serial
		stop()
		name.Text = string.upper(region.Name)
		local rec = region.Recommended
		info.Text = if rec and rec ~= "" then `{rec}  ·  {region.Info}` else region.Info
		info.TextColor3 = if rec and rec ~= "" then YELLOW else LIGHT
		fit.Scale = Style.compact(math.max(Style.hudScale(gui), look.MinScale), UiConfig.MinText / look.Info)
		local y = anchorY()
		root.Visible = true
		if GuiService.ReducedMotionEnabled then
			root.Position = UDim2.new(0.5, 0, 0, y)
			band.BackgroundTransparency = 0
			namePop.Scale = 1
			fade(name, 0)
			fade(info, 0)
		else
			local out, quad = Enum.EasingDirection.Out, Enum.EasingStyle.Quad
			root.Position = UDim2.new(0.5, 0, 0, y - look.Drop)
			band.BackgroundTransparency = 1
			namePop.Scale = 0.7
			fade(name, 1)
			fade(info, 1)
			tween(root, look.In, quad, out, 0, { Position = UDim2.new(0.5, 0, 0, y) })
			tween(band, look.In, quad, out, 0, { BackgroundTransparency = 0 })
			tween(namePop, look.In, Enum.EasingStyle.Back, out, 0, { Scale = 1 })
			for i, label in { name, info } do
				local at = (i - 1) * look.Stagger
				tween(label, look.In, quad, out, at, { TextTransparency = 0 })
				local stroke = label:FindFirstChildOfClass("UIStroke")
				if stroke then
					tween(stroke, look.In, quad, out, at, { Transparency = 0 })
				end
			end
		end
		shineName()
		task.delay(look.In + look.Stagger + look.Hold, hide, mine)
	end

	-- mesma fila do "YOU GOT" e dos avisos, para nunca ficarem os dois na tela. Região nova com o banner aberto
	-- reinicia na hora.
	local latest: any = nil
	local showing = false
	local endsAt = 0
	local function present()
		show(latest)
		endsAt = os.clock() + look.In + look.Stagger + look.Hold + look.Out
	end
	local function announce(region: any)
		latest = region
		if showing then
			present()
			return
		end
		NoticeQueue.push(function()
			showing = true
			present()
			while os.clock() < endsAt do
				task.wait()
			end
		end, function()
			showing = false
			serial += 1
			stop()
			root.Visible = false
		end, "region")
	end

	-- celular no tutorial: a faixa da região nascia em cima da dica
	local function tipUp(): boolean
		local tip = playerGui:FindFirstChild("TutorialBanner")
		local frame = tip and tip:FindFirstChildOfClass("Frame")
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
			and localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
			and frame ~= nil
			and frame.Visible
	end

	local held = false -- região escondida pela 1ª instrução: aparece depois do aviso da 1ª destruição
	local function offer(region: any)
		held = localPlayer:GetAttribute("TutorialDone") == false
			and localPlayer:GetAttribute("TutorialFirstDestroy") ~= true
		if region and not held then
			if not tipUp() then
				announce(region)
				return
			end
			task.spawn(function() -- espera a dica sair; se trocou de região, a nova já cuida de si
				while tipUp() do
					task.wait(0.3)
				end
				if RegionClient.current() == region then
					announce(region)
				end
			end)
		end
	end
	localPlayer:GetAttributeChangedSignal("TutorialFirstDestroy"):Connect(function()
		if held and localPlayer:GetAttribute("TutorialFirstDestroy") == true then
			held = false
			task.delay(TutorialConfig.NoteSeconds, function()
				offer(RegionClient.current())
			end)
		end
	end)
	RegionClient.onRegionChanged(offer)
	offer(RegionClient.current())
end

return RegionBanner
