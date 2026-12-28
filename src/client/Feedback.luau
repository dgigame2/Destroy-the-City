--!strict
-- Feedback triplo de toda ação (Config/FeedbackConfig): SOM + SHAKE + NÚMERO pequeno, sempre juntos.
--   Feedback.play("LevelUpRow", { Gui = rótulo })            -- na UI: balança o rótulo e o número sai dele
--   Feedback.play("Xp", { World = posição, Amount = 5 })    -- no mundo: treme a câmera e o número sai do lugar
-- Todo botão do jogo ganha o feedback de "Click" sozinho (Feedback.init escuta o PlayerGui).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local ContentProvider = game:GetService("ContentProvider")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FeedbackConfig = require(Shared.Config.FeedbackConfig)
local SfxConfig = require(Shared.Config.SfxConfig)
local Shake = require(Shared.Logic.Shake)
local SfxMix = require(Shared.Logic.SfxMix)
local Motion = require(script.Parent.Ui.Motion)
local Style = require(script.Parent.Ui.Style)
local Options = require(script.Parent.Options)

local localPlayer = Players.LocalPlayer

local Feedback = {}

Feedback.lastClick = nil :: Vector2? -- centro do último botão clicado (px): de onde sai a animação de compra

-- NoNumber: só som e tremor, sem o texto flutuando (ex.: giro grátis da roleta, pedido do usuário)
-- Pitch: multiplica o tom do som (sequência de golpes subindo); Strength: multiplica o tremor da câmera
-- Volume: multiplica o volume do som (ex.: ação de outro jogador, mais baixa quanto mais longe)
export type Target = {
	Gui: GuiObject?,
	World: Vector3?,
	Amount: number?,
	Text: string?,
	NoNumber: boolean?,
	Pitch: number?,
	Strength: number?,
	Volume: number?,
}

local lastSound: { [string]: number } = {}
local lastVariant: { [string]: number } = {}
local lastOverClick = 0
local cameraShake = 0
local cameraStart = 0
local cameraSeconds = 0.1
local wobbling: { [GuiObject]: { Base: number, Token: number } } = {}
local merged: { [string]: { Label: TextLabel, Amount: number, At: number } } = {}

local soundFolder = Instance.new("Folder")
soundFolder.Name = "FeedbackSounds"
soundFolder.Parent = SoundService

local numberGui = Instance.new("ScreenGui")
numberGui.Name = "FeedbackNumbers"
numberGui.ResetOnSpawn = false
numberGui.DisplayOrder = 50
numberGui.IgnoreGuiInset = true

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function playSound(kind: string, spec: FeedbackConfig.Sound, pitch: number, volume: number): Sound?
	local now = os.clock()
	if now - (lastSound[kind] or 0) < spec.MinGap then
		return nil
	end
	local master = Options.volume("Sfx")
	if master <= 0 then
		return nil -- mudo não ocupa vaga
	end
	local priority = (SfxConfig.Priority :: { [string]: number })[kind] or 1
	local playing = soundFolder:GetChildren()
	local priorities = {}
	for i, other in playing do
		priorities[i] = (other:GetAttribute("Priority") :: number?) or 1
	end
	local slot = SfxMix.slot(priorities, priority, SfxConfig.MaxSounds)
	if slot == nil then
		return nil -- teto global: rajada + acerto + skill não empilham sem limite
	elseif slot > 0 then
		playing[slot]:Destroy()
	end
	lastSound[kind] = now
	local sound = Instance.new("Sound")
	sound.SoundId = spec.Id
	-- som repetitivo (Jitter > 0) também varia um pouco de volume; som "símbolo" (Jitter 0) não
	-- fwjelaa-ignore: paid-random-no-policy (sorteio só de volume/variação de som, nada é vendido por sorte)
	local variation = if spec.Jitter > 0 then 1 + (math.random() * 2 - 1) * SfxConfig.VolumeJitter else 1
	sound.Volume = spec.Volume * volume * variation * master
	sound.PlaybackSpeed = spec.Pitch * pitch + (math.random() * 2 - 1) * spec.Jitter
	local eq = spec.Eq
	if eq then
		local effect = Instance.new("EqualizerSoundEffect")
		effect.LowGain, effect.MidGain, effect.HighGain = eq[1], eq[2], eq[3]
		effect.Parent = sound
	end
	sound:SetAttribute("Priority", priority)
	sound.Parent = soundFolder
	sound:Play()
	sound.TimePosition = spec.Start or 0 -- depois do Play, senão ele volta ao zero
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	local length = spec.Length
	if length then
		local fade = TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, length - 0.2)
		TweenService:Create(sound, fade, { Volume = 0 }):Play()
	end
	task.delay(length or 4, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
	return sound
end

-- Balança o elemento (rotação), sem mexer na posição nem no layout.
local function wobble(gui: GuiObject, degrees: number, seconds: number)
	local entry = wobbling[gui]
	local base = if entry then entry.Base else gui.Rotation
	local token = (if entry then entry.Token else 0) + 1
	wobbling[gui] = { Base = base, Token = token }
	local start = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local current = wobbling[gui]
		if current == nil or current.Token ~= token or gui.Parent == nil then
			if current and current.Token == token then
				wobbling[gui] = nil -- sumiu no meio do balanço
			end
			connection:Disconnect()
			return
		end
		local t = (os.clock() - start) / seconds
		gui.Rotation = base + Shake.uiAngle(degrees, t)
		if t >= 1 then
			gui.Rotation = base
			wobbling[gui] = nil
			connection:Disconnect()
		end
	end)
end

local function shakeCamera(amount: number, seconds: number)
	if not Options.get().Shake or GuiService.ReducedMotionEnabled then
		return
	end
	local scale = (localPlayer:GetAttribute("Scale") :: number?) or 1
	cameraShake = Shake.add(cameraShake, amount * scale, FeedbackConfig.MaxCameraShake * scale)
	cameraStart = cameraShake
	cameraSeconds = math.max(seconds, 0.05)
end

local haptics: { [string]: HapticEffect } = {}
local lastHaptic = -math.huge

-- Vibração curta (celular e controle). Aparelho sem suporte ignora.
local function vibrate(kind: string)
	local spec = FeedbackConfig.Haptics[kind]
	local now = os.clock()
	if
		spec == nil
		or not Options.get().Shake
		or now - lastHaptic < spec.Gap
		or UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	then
		return
	end
	lastHaptic = now
	local effect = haptics[kind]
	if effect == nil then
		effect = Instance.new("HapticEffect")
		effect.Name = kind
		effect.Type = Enum.HapticEffectType.Custom
		effect:SetWaveformKeys({
			FloatCurveKey.new(0, spec.Power, Enum.KeyInterpolationMode.Linear),
			FloatCurveKey.new(spec.Ms, 0, Enum.KeyInterpolationMode.Linear),
		})
		effect.Parent = Workspace
		haptics[kind] = effect
	end
	effect:Play()
end

local function format(spec: FeedbackConfig.Number, amount: number): string
	return string.format(spec.Format, math.floor(amount + 0.5))
end

-- Ponto da tela de onde o número sai.
local function screenPoint(target: Target): Vector2?
	if target.Gui then
		local gui = target.Gui
		return gui.AbsolutePosition + Vector2.new(gui.AbsoluteSize.X / 2, 0)
	end
	local camera = Workspace.CurrentCamera
	if target.World and camera then
		local point, visible = camera:WorldToViewportPoint(target.World)
		if visible then
			return Vector2.new(point.X, point.Y)
		end
	end
	return nil
end

-- O elemento está aparecendo de verdade? (ele e todos os pais visíveis; HUD escondido atrás de janela não conta)
local function onScreen(gui: GuiObject): boolean
	local node: Instance? = gui
	while node and node:IsA("GuiObject") do
		if not node.Visible then
			return false
		end
		node = node.Parent
	end
	return true
end

local function showNumber(kind: string, spec: FeedbackConfig.Number, target: Target)
	if spec.Hidden or (target.Gui and not onScreen(target.Gui)) then
		return
	end
	local key = kind .. (if target.Gui then target.Gui:GetFullName() else "")
	local amount = target.Amount or 1
	local now = os.clock()
	local previous = merged[key]
	-- números seguidos do mesmo tipo no mesmo lugar viram um só ("+12")
	if previous and previous.Label.Parent and target.Text == nil then
		local total = Shake.merge(previous.Amount, previous.At, amount, now, spec.Merge)
		if total ~= amount then
			previous.Amount, previous.At = total, now
			previous.Label.Text = format(spec, total)
			return
		end
	end
	if target.Text == nil and not Options.get().Numbers then
		return
	end
	local point = screenPoint(target)
	if point == nil then
		return
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 1)
	local scale = spec.Scale or 1 -- XP: maior e com contorno preto grosso
	label.Size = UDim2.fromOffset(220 * scale, FeedbackConfig.NumberSize * scale)
	label.Position = UDim2.fromOffset(point.X + math.random(-12, 12), point.Y)
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	label.TextScaled = true
	label.Text = target.Text or format(spec, amount)
	label.TextColor3 = rgb(spec.Color)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = spec.Outline or 2
	stroke.Color = if spec.Outline then Color3.new(0, 0, 0) else Style.TextStroke
	stroke.Parent = label
	label.Parent = numberGui
	merged[key] = { Label = label, Amount = amount, At = now }
	local seconds = FeedbackConfig.NumberSeconds
	TweenService:Create(label, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = label.Position - UDim2.fromOffset(0, FeedbackConfig.NumberRise),
	}):Play()
	TweenService:Create(label, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
	}):Play()
	TweenService:Create(stroke, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
	}):Play()
	task.delay(seconds, function()
		label:Destroy()
	end)
end

-- Tremor de câmera avulso (impacto de desastre perto de você), com o mesmo teto dos outros tremores.
function Feedback.shake(amount: number, seconds: number)
	shakeCamera(amount, seconds)
end

-- Toca os três feedbacks de uma ação.
-- Devolve o Sound tocado (ou nil se o MinGap/teto cortou), para quem precisa pará-lo antes (ex.: carga do PULL).
function Feedback.play(kind: string, target: Target): Sound?
	local spec = FeedbackConfig.Kinds[kind] or SfxConfig.Kinds[kind]
	if spec == nil then
		warn("[Feedback] tipo desconhecido:", kind)
		return nil
	end
	if (SfxConfig.OverClick :: { [string]: boolean })[kind] then
		lastOverClick = os.clock()
	end
	local chosen = spec.Sound
	local variants = spec.Variants
	local index = 1
	if variants then
		index = SfxMix.variant(#variants + 1, lastVariant[kind], math.random())
		chosen = if index == 1 then spec.Sound else variants[index - 1]
	end
	local sound = playSound(kind, chosen, target.Pitch or 1, target.Volume or 1)
	if sound then
		lastVariant[kind] = index
	end
	vibrate(kind)
	if spec.Shake.Camera then
		shakeCamera(spec.Shake.Camera * (target.Strength or 1), spec.Shake.Seconds)
	end
	if spec.Shake.Ui and target.Gui then
		if onScreen(target.Gui) then
			wobble(target.Gui, spec.Shake.Ui, spec.Shake.Seconds)
		end
	elseif spec.Shake.Ui then
		-- ação sem elemento na tela: treme a câmera de leve no lugar
		shakeCamera(spec.Shake.Ui * 0.02, spec.Shake.Seconds)
	end
	if not target.NoNumber then
		showNumber(kind, spec.Number, target)
	end
	return sound
end

-- O que balança quando um botão é tocado: o próprio botão, ou o painel dele se o botão for invisível.
local function visualOf(button: GuiButton): GuiObject
	local parent = button.Parent
	if button.BackgroundTransparency >= 1 and parent and parent:IsA("GuiObject") then
		return parent
	end
	return button
end

local function hookButton(item: Instance)
	if item:IsA("GuiButton") and not item:GetAttribute("FeedbackHooked") then
		item:SetAttribute("FeedbackHooked", true)
		item.Activated:Connect(function()
			Feedback.lastClick = item.AbsolutePosition + item.AbsoluteSize / 2
			-- um quadro depois: se o clique abriu/fechou janela ou foi recusado, só aquele som toca
			task.delay(0, function()
				if os.clock() - lastOverClick > SfxConfig.SameClick then
					Feedback.play("Click", { Gui = visualOf(item) })
				end
			end)
		end)
		item.MouseEnter:Connect(function()
			local size = item.AbsoluteSize
			if
				UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
				and (size.X <= SfxConfig.HoverMaxWidth or size.Y <= SfxConfig.HoverMaxHeight)
			then
				Feedback.play("Hover", { NoNumber = true })
			end
		end)
	end
end

function Feedback.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	numberGui.Parent = playerGui
	-- baixa antes as variações de destruição: sem isso a primeira de cada uma sai atrasada
	task.spawn(function()
		local sounds: { Instance } = {} -- id solto é pedido como imagem e falha; o Sound diz o tipo
		local function add(id: string)
			local sound = Instance.new("Sound")
			sound.SoundId = id
			table.insert(sounds, sound)
		end
		for _, spec in FeedbackConfig.Kinds do
			local variants = spec.Variants
			if variants then
				add(spec.Sound.Id)
				for _, variant in variants do
					add(variant.Id)
				end
			end
		end
		ContentProvider:PreloadAsync(sounds)
	end)
	Motion.onPanel = function(kind: string)
		Feedback.play(kind, { NoNumber = true })
	end
	local function bought(who: unknown, _id: number, purchased: boolean)
		if purchased and (who == localPlayer or who == localPlayer.UserId) then
			Feedback.play("Purchase", { NoNumber = true })
		end
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(bought)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(bought)
	for _, item in playerGui:GetDescendants() do
		hookButton(item)
	end
	playerGui.DescendantAdded:Connect(hookButton)
	-- tremor da câmera: depois da câmera do Roblox se posicionar, a cada frame
	RunService:BindToRenderStep("FeedbackShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if cameraShake <= 0 then
			return
		end
		local camera = Workspace.CurrentCamera
		if camera then
			local s = cameraShake
			camera.CFrame *= CFrame.new((math.random() * 2 - 1) * s, (math.random() * 2 - 1) * s, 0)
		end
		cameraShake = Shake.decay(cameraShake, cameraStart, cameraSeconds, dt)
	end)
end

return Feedback
