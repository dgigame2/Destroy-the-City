--!strict
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)
local Logic = require(Shared.Logic.UiMotion)
local QualityTier = require(script.Parent.Parent.City.QualityTier)
local c = UiConfig.Motion
local Motion = {}

-- "Open"/"Close" das janelas; o Feedback.init liga o som aqui (require direto daria ciclo com o Style).
Motion.onPanel = function(_kind: string) end

local glides: { [GuiObject]: { Goal: UDim2, Key: string, Tween: Tween? } } = setmetatable({}, { __mode = "k" }) :: any

local function scaleFor(target: GuiObject): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = target
	return scale
end

-- O icone e o texto ficam independentes. OBJECTS ja usa a escala do botao para o layout.
function Motion.accent(icon: GuiObject, turn: number?)
	icon:SetAttribute("MotionTurn", turn or c.Tilt)
end

function Motion.button(button: GuiButton, visual: GuiObject?)
	local target = visual or button
	local scale = scaleFor(target)
	-- descida pelo AnchorPoint: não briga com quem muda a Position (glide, layout)
	local rest: Vector2? = nil
	local hover, selected = false, false
	local held: InputObject? = nil
	local function update()
		local down = held ~= nil
		local hot = hover or selected
		button:SetAttribute("Busy", down or hot) -- a batida (HudFx.beat) espera: usa esta mesma escala
		-- atributos "Hover"/"Press" no botão trocam a escala padrão (menu da esquerda: UiConfig.LeftMenu)
		local press = (button:GetAttribute("Press") :: number?) or c.Press
		local goal = if down then press elseif hot then (button:GetAttribute("Hover") :: number?) or c.Hover else 1
		-- "Release" = segundos da mola ao soltar; "Lift" = px que a face sobe no hover
		local time = if down
			then c.DownTime
			else (button:GetAttribute("Release") :: number?) or (if hot then c.HoverTime else c.ReleaseTime)
		local lift = (button:GetAttribute("Lift") :: number?) or 0
		local info = TweenInfo.new(
			if GuiService.ReducedMotionEnabled then 0 else time,
			if down then Enum.EasingStyle.Quad else Enum.EasingStyle.Back
		)
		TweenService:Create(scale, info, { Scale = if GuiService.ReducedMotionEnabled then 1 else goal }):Play()
		if (down or lift > 0) and not rest then
			rest = target.AnchorPoint
		end
		if rest then
			local offset = if GuiService.ReducedMotionEnabled then 0 elseif down then c.Drop elseif hot then -lift else 0
			local drop = offset / math.max(target.AbsoluteSize.Y, 1)
			TweenService:Create(target, info, { AnchorPoint = rest - Vector2.new(0, drop) }):Play()
		end
		for _, child in button:GetChildren() do
			local turn = child:GetAttribute("MotionTurn")
			if turn and child:IsA("GuiObject") then
				local angle = if GuiService.ReducedMotionEnabled then 0 elseif down then -turn elseif hot then turn else 0
				TweenService:Create(child, info, { Rotation = angle }):Play()
			end
		end
	end
	-- hover/clique termina por qualquer motivo: a ScreenGui desliga (Menu.focus esconde o HUD ao abrir uma janela, e o
	-- MouseLeave nunca chega), o botão esconde ou sai da árvore. Sem isto o botão fica preso na escala de hover.
	local function reset()
		if hover or held or selected then
			hover, held, selected = false, nil, false
			update()
		end
	end
	local watched: ScreenGui? = nil
	local watching: RBXScriptConnection? = nil
	local function watch()
		local gui = button:FindFirstAncestorWhichIsA("ScreenGui")
		if gui == watched then
			return
		end
		if watching then
			watching:Disconnect()
		end
		watched = gui
		watching = if gui then gui:GetPropertyChangedSignal("Enabled"):Connect(reset) else nil
		reset()
	end
	button.AncestryChanged:Connect(watch)
	button:GetPropertyChangedSignal("Visible"):Connect(reset)
	watch()
	button.MouseEnter:Connect(function()
		if Input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			hover = true
			update()
		end
	end)
	button.MouseLeave:Connect(function()
		hover = false
		held = nil
		update()
	end)
	button.SelectionGained:Connect(function()
		selected = true
		update()
	end)
	button.SelectionLost:Connect(function()
		selected = false
		held = nil
		update()
	end)
	button.InputBegan:Connect(function(input)
		if held or not button.Active or not button.Interactable then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.ButtonA
		then
			held = input
			if input.UserInputType == Enum.UserInputType.Touch then
				hover = false
			end
			update()
		end
	end)
	local function release(input: InputObject)
		if held == input then
			held = nil
			update()
		end
	end
	button.InputEnded:Connect(release)
	button.Activated:Connect(release)
end

export type PanelLook = {
	Open: number,
	Close: number,
	From: number,
	To: number,
	OnShow: (fresh: boolean) -> (), -- fresh = estava fechada; false = reabriu no meio do fechamento
	OnHide: () -> (),
}

-- Uma unica escala. Guardar a medida final separada evita acumular zoom ao reabrir.
function Motion.panel(root: GuiObject, look: PanelLook?)
	local scale = scaleFor(root)
	local base = 1
	local current: Tween? = nil
	local closing = false
	local function stop()
		local old = current
		current = nil
		closing = false
		if old then
			old:Cancel()
		end
	end
	local function fit(value: number)
		if value == base then
			return
		end
		base = value
		if not closing then
			stop()
			scale.Scale = base
		end
	end
	local function show()
		if root.Visible and not closing then
			return
		end
		Motion.onPanel("Open")
		stop()
		local fresh = not root.Visible
		if fresh then
			scale.Scale = base * (if look then look.From else c.StartScale)
		end
		root.Visible = true
		if look then
			look.OnShow(fresh)
		end
		if GuiService.ReducedMotionEnabled then
			scale.Scale = base
		else
			local tween = TweenService:Create(
				scale,
				TweenInfo.new(if look then look.Open else c.Open, Enum.EasingStyle.Back),
				{ Scale = base }
			)
			current = tween
			tween:Play()
		end
	end
	local function hide()
		if closing or not root.Visible then
			return
		end
		Motion.onPanel("Close")
		stop()
		if look then
			look.OnHide()
		end
		if GuiService.ReducedMotionEnabled then
			root.Visible = false
			return
		end
		closing = true
		local tween = TweenService:Create(
			scale,
			TweenInfo.new(if look then look.Close else c.Close, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Scale = base * (if look then look.To else c.StartScale) }
		)
		current = tween
		tween.Completed:Once(function(state)
			if current == tween and state == Enum.PlaybackState.Completed then
				current = nil
				closing = false
				root.Visible = false
			end
		end)
		tween:Play()
	end
	root:GetPropertyChangedSignal("Visible"):Connect(function()
		if not root.Visible then
			stop()
			scale.Scale = base
		end
	end)
	return {
		Fit = fit,
		Show = show,
		Hide = hide,
		IsOpen = function()
			return root.Visible and not closing
		end,
	}
end

function Motion.pop(target: GuiObject)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local scale = target:FindFirstChildOfClass("UIScale") or scaleFor(target)
	scale.Scale = c.Pop
	TweenService:Create(scale, TweenInfo.new(c.PopTime, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function Motion.coin(icon: GuiObject)
	local previous: number? = nil
	local last = -math.huge
	return function(value: number?)
		if Logic.gained(previous, value) and os.clock() - last >= c.CoinInterval then
			last = os.clock()
			Motion.pop(icon)
		end
		previous = value
	end
end

function Motion.gleam(label: TextLabel)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = c.GleamAngle
	local white = Color3.new(1, 1, 1)
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, white),
		ColorSequenceKeypoint.new(0.35, white),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(unpack(c.GleamColor))),
		ColorSequenceKeypoint.new(0.65, white),
		ColorSequenceKeypoint.new(1, white),
	})
	gradient.Offset = Vector2.new(-1, 0)
	gradient.Parent = label
	local tween = TweenService:Create(
		gradient,
		TweenInfo.new(c.GleamTime, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, c.Open),
		{ Offset = Vector2.new(1, 0) }
	)
	return function()
		tween:Cancel()
		gradient.Offset = Vector2.new(-1, 0)
		if not GuiService.ReducedMotionEnabled then
			tween:Play()
		end
	end
end

-- O atributo replicado confirma a recompensa. A primeira leitura e apenas o save.
function Motion.rebirth(holder: GuiObject, player: Player)
	local previous = player:GetAttribute("Rebirths") :: number?
	local b = c.Burst
	local particles: { ImageLabel } = {}
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		local value = player:GetAttribute("Rebirths") :: number?
		local gained = Logic.gained(previous, value)
		previous = value
		if not gained or GuiService.ReducedMotionEnabled then
			return
		end
		for i = 1, b.Count do
			local icon = particles[i]
			if not icon then
				icon = Instance.new("ImageLabel")
				icon.Name = "RebirthSpark"
				icon.BackgroundTransparency = 1
				icon.AnchorPoint = Vector2.new(0.5, 0.5)
				icon.Image = UiConfig.Icons.RebirthArrows
				icon.ZIndex = b.Layer
				icon.Parent = holder
				particles[i] = icon
			end
			icon.Size = UDim2.fromOffset(b.Size, b.Size)
			icon.Position = UDim2.fromScale(0.5, 1)
			icon.Rotation = 0
			icon.ImageTransparency = 0
			local x, y, turn = Logic.arrow(b, i)
			TweenService:Create(icon, TweenInfo.new(b.Duration, Enum.EasingStyle.Quad), {
				Position = UDim2.new(0.5, x, 1, y),
				Rotation = turn,
				ImageTransparency = 1,
				Size = UDim2.new(),
			}):Play()
		end
	end)
end

-- Leva o elemento até `goal` com um tween curto (Quad Out). Sem animar: 1ª posição, `key` diferente (ex.: tamanho da
-- tela mudou) ou movimento reduzido. Destino igual ao atual não reinicia nada; destino novo no meio do caminho
-- redireciona a partir de onde o elemento está agora.
function Motion.glide(target: GuiObject, goal: UDim2, key: string)
	local state = glides[target]
	if not state or state.Key ~= key or GuiService.ReducedMotionEnabled then
		if state and state.Tween then
			state.Tween:Cancel()
		end
		glides[target] = { Goal = goal, Key = key }
		target.Position = goal
		return
	end
	if state.Goal == goal then
		return
	end
	state.Goal = goal
	if state.Tween then
		state.Tween:Cancel()
	end
	local time = if QualityTier.current().Name == "Low" then c.GlideLow else c.GlideTime
	local tween = TweenService:Create(
		target,
		TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = goal }
	)
	state.Tween = tween
	tween:Play()
end

return Motion
