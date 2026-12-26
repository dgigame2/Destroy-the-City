--!strict
-- Movimento da SHOP para ofertas, avisos e tutorial: mola, saída encolhendo, brilho diagonal, faíscas e rajada.
-- Só decoração. Repetições param quando a peça some; movimento reduzido não anima nada.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared.Config.OfferFxConfig)
local QualityTier = require(script.Parent.Parent.City.QualityTier)

local OfferFx = {}
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)

local function scaleOf(target: GuiObject): UIScale
	local found = target:FindFirstChildOfClass("UIScale")
	if found then
		return found
	end
	local scale = Instance.new("UIScale")
	scale.Parent = target
	return scale
end

-- Entrada com mola. Usa o UIScale que o alvo já tiver; `to` = a escala de layout dele.
function OfferFx.enter(target: GuiObject, to: number?, from: number?)
	local scale, goal = scaleOf(target), to or 1
	if GuiService.ReducedMotionEnabled then
		scale.Scale = goal
		return
	end
	scale.Scale = goal * (from or C.From)
	TweenService:Create(scale, TweenInfo.new(C.Enter, Enum.EasingStyle.Back), { Scale = goal }):Play()
end

-- Saída encolhendo; `done` esconde. Cancelar o tween devolvido (ou chamar enter) não chama `done`.
function OfferFx.exit(target: GuiObject, done: () -> (), to: number?): Tween?
	if GuiService.ReducedMotionEnabled then
		done()
		return nil
	end
	local scale = scaleOf(target)
	local info = TweenInfo.new(C.Exit, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local tween = TweenService:Create(scale, info, { Scale = (to or 1) * C.To })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			done()
		end
	end)
	tween:Play()
	return tween
end

-- Chama start quando `root` aparece na tela (ele, os pais e a ScreenGui) e stop quando some.
function OfferFx.live(root: GuiObject, start: () -> (), stop: () -> ())
	local running = false
	local watched: { RBXScriptConnection } = {}
	local function sync()
		local on = not GuiService.ReducedMotionEnabled
		local node: Instance? = root
		local inGui = false
		while on and node do
			if node:IsA("GuiObject") then
				on = node.Visible
			elseif node:IsA("LayerCollector") then
				on, inGui = node.Enabled, true
				break
			end
			node = node.Parent
		end
		on = on and inGui
		if on ~= running then
			running = on
			if on then
				start()
			else
				stop()
			end
		end
	end
	local function watch()
		for _, connection in watched do
			connection:Disconnect()
		end
		table.clear(watched)
		local node: Instance? = root
		while node do
			if node:IsA("GuiObject") then
				table.insert(watched, node:GetPropertyChangedSignal("Visible"):Connect(sync))
			elseif node:IsA("LayerCollector") then
				table.insert(watched, node:GetPropertyChangedSignal("Enabled"):Connect(sync))
				break
			end
			node = node.Parent
		end
		sync()
	end
	root.AncestryChanged:Connect(watch)
	local reduced = GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(sync)
	root.Destroying:Once(function()
		reduced:Disconnect()
	end)
	watch()
end

-- Faixa de brilho diagonal que passa sobre `target`. Devolve o Frame (esconder = desligar).
function OfferFx.shine(target: GuiObject, radius: UDim, inset: number?, time: number?, rest: number?): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Shine"
	frame.BackgroundColor3 = WHITE
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(inset or 0, inset or 0)
	frame.Size = UDim2.new(1, -2 * (inset or 0), 1, -2 * (inset or 0))
	frame.ZIndex = target.ZIndex
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = frame
	local g = Instance.new("UIGradient")
	g.Rotation = C.ShineAngle
	g.Offset = Vector2.new(-1, 0)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, C.ShineClear),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = frame
	local info = TweenInfo.new(
		time or C.Shine,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.Out,
		-1,
		false,
		rest or C.ShineRest
	)
	local tween = TweenService:Create(g, info, { Offset = Vector2.new(1, 0) })
	frame.Parent = target
	-- parado, a faixa fica fora do quadro (Offset -1): nada branco aparece
	OfferFx.live(frame, function()
		tween:Play()
	end, function()
		tween:Cancel()
		g.Offset = Vector2.new(-1, 0)
	end)
	return frame
end

local function rainbow(shift: number, sat: number, value: number): ColorSequence
	local keys = {}
	for i = 0, 6 do -- volta inteira do matiz: as duas pontas têm a mesma cor
		table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6 + shift) % 1, sat, value)))
	end
	return ColorSequence.new(keys)
end

-- Pinta um botão já montado (Menu.button) de arco-íris andando: face, borda clara e faixa de baixo escura.
function OfferFx.rainbow(button: GuiObject)
	local R = C.Rainbow
	local layers: { { Gradient: UIGradient, Sat: number, Value: number } } = {}
	for name, look in { Face = { R.Sat, R.Value }, Edge = { R.EdgeSat, 1 }, Lip = { R.Sat, R.LipValue } } do
		local target = button:FindFirstChild(name, true) :: GuiObject
		local gradient = target:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
		gradient.Rotation = 0
		gradient.Parent = target
		target.BackgroundColor3 = WHITE
		table.insert(layers, { Gradient = gradient, Sat = look[1], Value = look[2] })
	end
	local function show(shift: number)
		for _, layer in layers do
			layer.Gradient.Color = rainbow(shift, layer.Sat, layer.Value)
		end
	end
	show(0)
	local run = 0
	OfferFx.live(button, function()
		run += 1
		local mine = run
		task.spawn(function()
			while run == mine do
				show(-os.clock() / R.Lap % 1)
				task.wait(R.Step)
			end
		end)
	end, function()
		run += 1
	end)
end

-- Elementos do selo se mexendo: sobe/desce e inclina (target) e/ou pulsa de tamanho (beat). `phase` atrasa o início
-- para os elementos não irem juntos. Só roda com o selo à mostra (live); parado, volta ao lugar de origem.
function OfferFx.float(target: GuiObject, phase: number, tilt: boolean, beat: boolean)
	local F = C.Float
	local home, turn = target.Position, target.Rotation
	local info = TweenInfo.new(F.Time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, phase)
	local tweens: { Tween } = {}
	local scale: UIScale? = nil
	if beat then
		scale = Instance.new("UIScale")
		scale.Parent = target
		table.insert(tweens, TweenService:Create(scale, info, { Scale = F.Beat }))
	else
		local goal: { [string]: any } = { Position = home - UDim2.fromOffset(0, F.Rise) }
		if tilt then
			goal.Rotation = turn + F.Tilt
		end
		table.insert(tweens, TweenService:Create(target, info, goal))
	end
	OfferFx.live(target, function()
		for _, tween in tweens do
			tween:Play()
		end
	end, function()
		for _, tween in tweens do
			tween:Cancel()
		end
		target.Position, target.Rotation = home, turn
		if scale then
			scale.Scale = 1
		end
	end)
end

local function diamond(parent: GuiObject, z: number): Frame
	local p = Instance.new("Frame")
	p.Name = "Spark"
	p.AnchorPoint = CENTER
	p.BorderSizePixel = 0
	p.BackgroundColor3 = WHITE
	p.Rotation = 45
	p.Size = UDim2.new()
	p.ZIndex = z
	p.Parent = parent
	return p
end

-- Faíscas paradas que piscam em `points` (fração do alvo).
function OfferFx.twinkle(target: GuiObject, points: { Vector2 }, z: number)
	local tweens: { Tween } = {}
	local parts: { Frame } = {}
	for i, at in points do
		local p = diamond(target, z)
		p.Position = UDim2.fromScale(at.X, at.Y)
		table.insert(parts, p)
		local info = TweenInfo.new(
			C.Twinkle + i * 0.11, -- cada uma no seu ritmo
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true,
			C.TwinkleRest
		)
		table.insert(tweens, TweenService:Create(p, info, { Size = UDim2.fromOffset(C.TwinkleSize, C.TwinkleSize) }))
	end
	OfferFx.live(target, function()
		for _, tween in tweens do
			tween:Play()
		end
	end, function()
		for i, tween in tweens do
			tween:Cancel()
			parts[i].Size = UDim2.new()
		end
	end)
end

local pools: { [GuiObject]: { Frame } } = setmetatable({}, { __mode = "k" }) :: any

-- Rajada de um evento, com peças reaproveitadas por alvo. `parent` não pode ter UIListLayout.
function OfferFx.burst(parent: GuiObject, at: UDim2)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local count = if QualityTier.current().Name == "Low" then C.Sparks // 2 else C.Sparks
	local pool = pools[parent]
	if not pool then
		pool = {}
		for _ = 1, count do
			table.insert(pool, diamond(parent, parent.ZIndex + 20))
		end
		pools[parent] = pool
	end
	local gold = Color3.fromHex(C.Gold)
	local info = TweenInfo.new(C.SparkTime, Enum.EasingStyle.Quad)
	for i, p in pool do
		local angle = i / #pool * 2 * math.pi
		local reach = C.Near + math.random() * (C.Far - C.Near)
		p.BackgroundColor3 = if i % 2 == 0 then WHITE else gold
		p.BackgroundTransparency = 0
		p.Position = at
		p.Size = UDim2.fromOffset(C.SparkSize, C.SparkSize)
		TweenService:Create(p, info, {
			Position = at + UDim2.fromOffset(math.cos(angle) * reach, math.sin(angle) * reach * 0.7),
			Size = UDim2.new(),
			BackgroundTransparency = 1,
		}):Play()
	end
end

return OfferFx
