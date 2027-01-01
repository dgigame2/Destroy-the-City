--!strict
-- A lógica de movimento da SHOP em versão discreta para o HUD: entrada com mola, brilho diagonal de vez em quando,
-- ícone que se mexe sozinho e reação em evento. Tudo parado com a tela escondida ou em movimento reduzido.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared.Config.HudFxConfig)
local Motion = require(script.Parent.Motion)

local HudFx = {}
local seeds = 0
local shines: { [GuiObject]: () -> () } = setmetatable({}, { __mode = "k" }) :: any
local free: { Frame } = {}

local function nextSeed(): number
	seeds += 1
	return seeds % C.Sheen.Steps
end

-- Na tela e podendo se mexer. Atributo "Still" na peça (ou num pai) = parada: oferta já comprada, prêmio não pronto.
function HudFx.live(target: GuiObject): boolean
	if GuiService.ReducedMotionEnabled then
		return false
	end
	local node: Instance? = target
	while node do
		if node:GetAttribute("Still") or (node:IsA("GuiObject") and not node.Visible) then
			return false
		elseif node:IsA("LayerCollector") then
			return node.Enabled
		end
		node = node.Parent
	end
	return false
end

-- Brilho diagonal por cima do alvo (radius < 0 = cápsula/círculo). Some junto com o alvo.
-- manual = não passa sozinho: só com HudFx.beat/react.
function HudFx.sheen(target: GuiObject, radius: number, z: number?, manual: boolean?)
	local S = C.Sheen
	local glint = Instance.new("Frame")
	glint.Name = "HudSheen"
	glint.BackgroundColor3 = Color3.new(1, 1, 1)
	glint.BorderSizePixel = 0
	glint.Size = UDim2.fromScale(1, 1)
	glint.ZIndex = z or target.ZIndex
	glint.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if radius < 0 then UDim.new(0.5, 0) else UDim.new(0, radius)
	corner.Parent = glint
	local band = Instance.new("UIGradient")
	band.Rotation = S.Angle
	band.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 1),
		NumberSequenceKeypoint.new(0.5, S.Clear),
		NumberSequenceKeypoint.new(0.62, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	band.Parent = glint
	glint.Parent = target
	local sweep =
		TweenService:Create(band, TweenInfo.new(S.Time, Enum.EasingStyle.Linear), { Offset = Vector2.new(1, 0) })
	sweep.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed then
			glint.Visible = false
		end
	end)
	local function shine()
		if HudFx.live(target) then
			sweep:Cancel()
			band.Offset = Vector2.new(-1, 0)
			glint.Visible = true
			sweep:Play()
		end
	end
	shines[target] = shine
	-- a função guarda o próprio alvo, então a tabela fraca nunca soltava os destruídos
	target.Destroying:Once(function()
		shines[target] = nil
	end)
	if manual then
		return
	end
	local offset = nextSeed() * S.Step
	task.spawn(function()
		task.wait(offset)
		while glint.Parent do
			shine()
			task.wait(S.Every)
		end
	end)
end

-- Entrada com mola: agora e sempre que a ScreenGui volta (depois de fechar uma janela). O alvo não pode ter
-- outra UIScale de layout; usa a própria.
function HudFx.enter(target: GuiObject)
	local E = C.Enter
	local scale = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = target
	local delay = nextSeed() * E.Step
	local function play()
		if HudFx.live(target) then
			scale.Scale = E.From
			local info = TweenInfo.new(E.Time, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay)
			TweenService:Create(scale, info, { Scale = 1 }):Play()
		end
	end
	local gui = target:FindFirstAncestorWhichIsA("ScreenGui")
	if gui then
		gui:GetPropertyChangedSignal("Enabled"):Connect(play)
	end
	play()
end

-- Balancinho do ícone de tempos em tempos (só Rotation). `act` troca o balanço por outra animação.
function HudFx.idle(target: GuiObject, act: (() -> ())?, every: number?)
	local I = C.Idle
	local home = target.Rotation
	local info = TweenInfo.new(I.Time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 1, true)
	local wiggle = TweenService:Create(target, info, { Rotation = home + I.Tilt })
	local offset = nextSeed() * I.Step
	task.spawn(function()
		task.wait(offset)
		while target.Parent do
			task.wait(every or I.Every)
			if HudFx.live(target) then
				if act then
					act()
				else
					target.Rotation = home
					wiggle:Play()
				end
			end
		end
	end)
end

-- Reação a evento (subiu de nível, recarga pronta, buff novo): brilho, pulinho (só se ancorado no centro, senão
-- cresceria torto) e poucas faíscas em volta, reaproveitadas.
function HudFx.react(target: GuiObject)
	if not HudFx.live(target) then
		return
	end
	local shine = shines[target]
	if shine then
		shine()
	end
	if target.AnchorPoint == Vector2.new(0.5, 0.5) then
		Motion.pop(target)
	end
	local gui = target:FindFirstAncestorWhichIsA("ScreenGui")
	if not gui then
		return
	end
	local B = C.Burst
	local center = target.AbsolutePosition + target.AbsoluteSize / 2 - gui.AbsolutePosition
	local reach = B.Reach + math.min(target.AbsoluteSize.X, target.AbsoluteSize.Y) / 2
	for i = 1, B.Count do
		local bit = table.remove(free)
		if not bit or not pcall(function()
			(bit :: Frame).Parent = gui
		end) then
			local made = Instance.new("Frame")
			made.Name = "HudSpark"
			made.AnchorPoint = Vector2.new(0.5, 0.5)
			made.BorderSizePixel = 0
			made.BackgroundColor3 = Color3.fromHex(B.Color)
			made.ZIndex = 20
			made.Parent = gui
			bit = made
		end
		local spark = bit :: Frame
		local angle = i / B.Count * math.pi * 2
		spark.Position = UDim2.fromOffset(center.X, center.Y)
		spark.Size = UDim2.fromOffset(B.Size, B.Size)
		spark.Rotation = 45
		spark.Visible = true
		local info = TweenInfo.new(B.Time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local tween = TweenService:Create(spark, info, {
			Position = UDim2.fromOffset(center.X + math.cos(angle) * reach, center.Y + math.sin(angle) * reach),
			Size = UDim2.new(),
		})
		tween.Completed:Once(function()
			spark.Visible = false
			table.insert(free, spark)
		end)
		tween:Play()
	end
end

-- XP FOREVER: de tempos em tempos o ícone agacha, salta dando uma volta inteira e cai, com brilho e faíscas no botão.
function HudFx.leap(icon: GuiObject, button: GuiObject)
	local L = C.Leap
	local home, size, turn = icon.Position, icon.Size, icon.Rotation
	local low = UDim2.fromOffset(size.X.Offset * (2 - L.Squash), size.Y.Offset * L.Squash)
	local function go(time: number, style: Enum.EasingStyle, way: Enum.EasingDirection, goal: { [string]: any })
		TweenService:Create(icon, TweenInfo.new(time, style, way), goal):Play()
		task.wait(time)
	end
	HudFx.idle(icon, function()
		go(L.Crouch, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, { Size = low })
		go(L.Up, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			Size = size,
			Position = home - UDim2.fromOffset(0, L.Height),
			Rotation = turn + 180,
		})
		go(L.Down, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = home, Rotation = turn + 360 })
		icon.Rotation = turn
		HudFx.react(button)
		go(L.Crouch, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, { Size = low })
		go(L.Crouch, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = size })
	end, L.Every)
end

-- Batida que chama atenção: cresce, volta e descansa (C.Beat), com o texto um pouco atrás. Usa a escala do
-- Motion.button, então para com o mouse em cima/apertado (atributo "Busy"). Ao aparecer: HudFx.react.
function HudFx.beat(target: GuiButton, label: GuiObject)
	local B = C.Beat
	local scale = target:FindFirstChildOfClass("UIScale") :: UIScale
	local accent = Instance.new("UIScale")
	accent.Parent = label
	local function tweens(object: UIScale, peak: number, lag: number): (Tween, Tween)
		local up = TweenInfo.new(B.Up, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, false, lag)
		local down = TweenInfo.new(B.Down, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, false, lag)
		return TweenService:Create(object, up, { Scale = peak }), TweenService:Create(object, down, { Scale = 1 })
	end
	local up, down = tweens(scale, B.Scale, 0)
	local textUp, textDown = tweens(accent, B.Text, B.Lag)
	local shownAt = os.clock()
	target:GetPropertyChangedSignal("Visible"):Connect(function()
		if target.Visible then
			shownAt = os.clock()
			HudFx.react(target)
		end
	end)
	task.spawn(function()
		local count = 0
		while target.Parent do
			if HudFx.live(target) and not target:GetAttribute("Busy") and os.clock() - shownAt >= B.Delay then
				local shine = shines[target]
				if shine and count % B.ShineEvery == 0 then
					shine()
				end
				count += 1
				up:Play()
				textUp:Play()
				task.wait(B.Up)
				if not target:GetAttribute("Busy") then
					down:Play()
				end
				textDown:Play()
				task.wait(B.Down)
			end
			task.wait(B.Rest)
		end
	end)
end

-- Posição e tamanho do alvo sem a escala da batida/hover: quem se posiciona em volta dele não treme junto.
function HudFx.rest(target: GuiObject): (Vector2, Vector2)
	local scale = target:FindFirstChildOfClass("UIScale")
	local size = target.AbsoluteSize / math.max(if scale then scale.Scale else 1, 0.01)
	return target.AbsolutePosition + (target.AbsoluteSize - size) * target.AnchorPoint, size
end

-- Borda de baixo do painel de XP (com o EVOLVE, mesmo escondido: o lugar é fixo), em px de `gui`. Aviso nasce abaixo.
function HudFx.belowXp(gui: LayerCollector): number
	local hud = gui.Parent and gui.Parent:FindFirstChild("TornadoHud")
	local bar = hud and hud:FindFirstChild("XpBar")
	if not (bar and bar:IsA("GuiObject")) then
		return 0
	end
	local bottom = bar.AbsolutePosition.Y + bar.AbsoluteSize.Y
	local evolve = bar:FindFirstChild("Evolve")
	if evolve and evolve:IsA("GuiObject") then
		local at, size = HudFx.rest(evolve)
		bottom = math.max(bottom, at.Y + size.Y)
	end
	return bottom - gui.AbsolutePosition.Y
end

-- Igual, mas também abaixo da faixa da orb enquanto ela está na tela.
function HudFx.belowTop(gui: LayerCollector): number
	local bottom = HudFx.belowXp(gui)
	local holder = gui.Parent and gui.Parent:FindFirstChild("OrbStrip")
	local strip = holder and holder:FindFirstChild("Strip")
	if strip and strip:IsA("GuiObject") and strip.Visible and (holder :: ScreenGui).Enabled then
		bottom = math.max(bottom, strip.AbsolutePosition.Y + strip.AbsoluteSize.Y - gui.AbsolutePosition.Y)
	end
	local tutorial = gui.Parent and gui.Parent:FindFirstChild("TutorialBanner")
	local banner = tutorial and tutorial:FindFirstChildOfClass("Frame")
	if banner and banner.Visible and (tutorial :: ScreenGui).Enabled then
		bottom = math.max(bottom, banner.AbsolutePosition.Y + banner.AbsoluteSize.Y + 8 - gui.AbsolutePosition.Y)
	end
	return bottom
end

return HudFx
