--!strict
-- Enfeites e animações do menu da esquerda (prévia aprovada mockups/menu-esquerdo.html): marca d'água, selos,
-- brilho no texto, animação própria do ícone no mouse/toque, burst no clique e o pulinho do REWARDS com prêmio.
-- Números em UiConfig.LeftMenu. Movimento reduzido (GuiService.ReducedMotionEnabled) desliga tudo que mexe.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)
local Style = require(script.Parent.Style)
local Motion = require(script.Parent.Motion)
local HudFx = require(script.Parent.HudFx)

local cfg = UiConfig.LeftMenu
local MenuFx = {}

type Pose = { Pos: UDim2, Size: UDim2, Rot: number }
type Badge = { Root: Frame, Scale: UIScale, Text: TextLabel?, Kind: string, Tween: Tween?, On: boolean }

local runs: { [GuiObject]: number } = setmetatable({}, { __mode = "k" }) :: any
local busyUntil: { [GuiObject]: number } = setmetatable({}, { __mode = "k" }) :: any
local bases: { [GuiObject]: Pose } = setmetatable({}, { __mode = "k" }) :: any
local nudging: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local badges: { [GuiObject]: Badge } = setmetatable({}, { __mode = "k" }) :: any

local function reduced(): boolean
	return GuiService.ReducedMotionEnabled
end

local function shown(target: GuiObject): boolean
	local gui = target:FindFirstAncestorWhichIsA("ScreenGui")
	return gui ~= nil and gui.Enabled and target.Visible
end

-- Quadro { tempo, sobe, giro, escala X, escala Y } vira posição/tamanho/giro. Com Pivot, gira em volta de um ponto
-- acima do centro (alça da cesta): o centro anda junto para o pivô ficar parado.
local function pose(base: Pose, f: { number }, pivot: number?)
	local px, py = 0, 0
	if pivot then
		local h = base.Size.Y.Offset * pivot
		local a, b = math.rad(base.Rot), math.rad(base.Rot + f[3])
		px = h * (math.sin(a) - math.sin(b))
		py = h * (math.cos(b) - math.cos(a))
	end
	return {
		Position = base.Pos + UDim2.fromOffset(px, f[2] + py),
		Rotation = base.Rot + f[3],
		Size = UDim2.fromOffset(base.Size.X.Offset * f[4], base.Size.Y.Offset * f[5]),
	}
end

local function rest(icon: GuiObject, base: Pose)
	icon.Position, icon.Size, icon.Rotation = base.Pos, base.Size, base.Rot
end

-- Toca uma animação de quadros no ícone; uma nova no mesmo ícone corta a anterior.
local function play(icon: GuiObject, anim: any)
	local base = bases[icon]
	if not base then
		return
	end
	local token = (runs[icon] or 0) + 1
	runs[icon] = token
	if reduced() then
		rest(icon, base)
		return
	end
	task.spawn(function()
		local last = 0
		for _, f in anim.Frames do
			if runs[icon] ~= token then
				return
			end
			local dt = (f[1] - last) * anim.Time
			last = f[1]
			if dt > 0 then
				local info = TweenInfo.new(dt, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				TweenService:Create(icon, info, pose(base, f, anim.Pivot)):Play()
				task.wait(dt)
			end
		end
	end)
end

local function gleam(label: TextLabel, order: number)
	local g = cfg.Gleam
	local white = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = g.Angle
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, white),
		ColorSequenceKeypoint.new(0.42, white),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(g.Color[1], g.Color[2], g.Color[3])),
		ColorSequenceKeypoint.new(0.58, white),
		ColorSequenceKeypoint.new(1, white),
	})
	gradient.Offset = Vector2.new(-1, 0)
	gradient.Parent = label
	local sweep =
		TweenService:Create(gradient, TweenInfo.new(g.Sweep, Enum.EasingStyle.Linear), { Offset = Vector2.new(1, 0) })
	task.spawn(function()
		task.wait(order * g.Delay)
		while label.Parent do
			if not reduced() and shown(label) then
				gradient.Offset = Vector2.new(-1, 0)
				sweep:Play()
			end
			task.wait(g.Sweep + g.Pause)
		end
	end)
end

-- 12/8/6 cópias do ícone saem da borda do botão (retângulo) e andam para fora encolhendo e sumindo. Ficam na
-- ScreenGui com ZIndex 0: sempre atrás do botão (e da grade), nunca por cima.
local function burst(hit: GuiObject, icon: ImageLabel, spec: any)
	local gui = hit:FindFirstAncestorWhichIsA("ScreenGui")
	if reduced() or not spec or not gui then
		return
	end
	local size = hit.AbsoluteSize
	local k = size.Y / math.max(hit.Size.Y.Offset, 1)
	local center = hit.AbsolutePosition + size / 2 - gui.AbsolutePosition
	local info = TweenInfo.new(spec.Time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	for i = 0, spec.Count - 1 do
		local ex, ey, ux, uy = UiLayout.burstEdge(size.X, size.Y, i * 2 * math.pi / spec.Count)
		local s = (spec.Size + (i % 3) * (if spec.Size > 25 then 8 else 4)) * k
		local d = spec.Distance * k
		local p = Instance.new("ImageLabel")
		p.Name = "Burst"
		p.BackgroundTransparency = 1
		p.Image = icon.Image
		p.ScaleType = Enum.ScaleType.Fit
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Position = UDim2.fromOffset(center.X + ex, center.Y + ey)
		p.Size = UDim2.fromOffset(s, s)
		p.ZIndex = 0
		p.Parent = gui
		local tween = TweenService:Create(p, info, {
			Position = UDim2.fromOffset(center.X + ex + ux * d, center.Y + ey + uy * d),
			Size = UDim2.fromOffset(s * cfg.Burst.End, s * cfg.Burst.End),
			ImageTransparency = 1,
		})
		tween.Completed:Once(function()
			p:Destroy()
		end)
		tween:Play()
	end
end

-- Marca d'água: o mesmo ícone, grande e quase transparente, atrás do conteúdo, cortado na face do botão.
local opening = false

-- Abre a janela depois de cfg.OpenDelay (só no clique no botão), para o burst aparecer antes de Menu.focus esconder o HUD.
-- Cliques durante a espera são ignorados. Com movimento reduzido (sem burst) abre na hora.
function MenuFx.later(open: () -> ())
	if reduced() or cfg.OpenDelay <= 0 then
		open()
		return
	end
	if opening then
		return
	end
	opening = true
	Motion.onPanel("Open") -- já no clique (senão o Click toca antes); o Show repetido cai no MinGap
	task.delay(cfg.OpenDelay, function()
		opening = false
		open()
	end)
end

function MenuFx.mark(hit: GuiObject, id: string)
	local base = hit:FindFirstChild("Base")
	local face = base and base:FindFirstChild("Face")
	if not (face and face:IsA("GuiObject")) then
		return
	end
	face.ClipsDescendants = true
	local mark = Instance.new("ImageLabel")
	mark.Name = "Mark"
	mark.BackgroundTransparency = 1
	mark.Image = id
	mark.ImageTransparency = cfg.MarkTransparency
	mark.ScaleType = Enum.ScaleType.Fit
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.Size = UDim2.fromOffset(cfg.Mark, cfg.Mark)
	mark.ZIndex = face.ZIndex
	mark.Parent = face
end

-- Liga num botão do menu: escala de hover/clique, animação do ícone (mouse ou toque), burst no clique e o brilho
-- do texto ("Text"). title = chave em UiConfig.LeftMenu.Anim/Burst; order = vez no ciclo do brilho (0..4).
function MenuFx.wire(hit: GuiButton, icon: ImageLabel, title: string, order: number)
	hit:SetAttribute("Hover", cfg.Hover)
	hit:SetAttribute("Press", cfg.Press)
	bases[icon] = { Pos = icon.Position, Size = icon.Size, Rot = icon.Rotation }
	local anim = (cfg.Anim :: any)[title]
	local function wiggle()
		if anim then
			busyUntil[icon] = os.clock() + anim.Time
			play(icon, anim)
		end
	end
	HudFx.sheen(hit, UiConfig.LowPoly.Radius, 5) -- abaixo do ícone e do texto (6)
	HudFx.enter(icon)
	HudFx.idle(icon, function()
		if os.clock() >= (busyUntil[icon] or 0) then
			wiggle()
		end
	end)
	hit.MouseEnter:Connect(wiggle)
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			wiggle()
		end
	end)
	hit.Activated:Connect(function()
		burst(hit, icon, (cfg.Burst :: any)[title])
	end)
	local label = hit:FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		gleam(label, order)
	end
end

-- Pulinho leve repetido no ícone (REWARDS com prêmio pronto). Um loop só por ícone; desligar para e volta ao
-- lugar. Não toca com a tela escondida nem por cima da animação de hover.
function MenuFx.nudge(icon: GuiObject, on: boolean)
	if (nudging[icon] == true) == on then
		return
	end
	nudging[icon] = if on then true else nil
	local base = bases[icon]
	if not on then
		if base and os.clock() >= (busyUntil[icon] or 0) then
			runs[icon] = (runs[icon] or 0) + 1
			rest(icon, base)
		end
		return
	end
	local nudge = cfg.Anim.Nudge
	task.spawn(function()
		while nudging[icon] and icon.Parent do
			if not reduced() and shown(icon) and os.clock() >= (busyUntil[icon] or 0) then
				play(icon, nudge)
			end
			task.wait(nudge.Time)
		end
	end)
end

-- Chama a atenção do botão enquanto count > 0: contorno amarelo pulsando (um Tween em loop) e balanço do ícone a cada
-- cfg.Beckon.Every s; quando surge aviso novo (de 0 para > 0 ou count sobe) toca o Alarm uma vez. slot atrasa o balanço
-- para dois botões não pularem juntos. count 0 para tudo na hora. Sem loop por quadro; movimento reduzido: só o contorno
-- (parado). O ícone precisa ter passado por MenuFx.wire.
type Beckon = { On: boolean, Last: number, Ring: Frame, Stroke: UIStroke, Pulse: Tween?, Token: number }
local beckons: { [GuiObject]: Beckon } = setmetatable({}, { __mode = "k" }) :: any

function MenuFx.beckon(hit: GuiObject, icon: GuiObject, count: number, slot: number)
	local b = cfg.Beckon
	local entry = beckons[hit]
	if not entry then
		local ring = Instance.new("Frame")
		ring.Name = "Beckon"
		ring.BackgroundTransparency = 1
		ring.Size = UDim2.fromScale(1, 1)
		ring.ZIndex = 7
		ring.Visible = false
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, UiConfig.LowPoly.Radius)
		corner.Parent = ring
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(b.Ring.Color[1], b.Ring.Color[2], b.Ring.Color[3])
		stroke.Thickness = b.Ring.Thickness
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Transparency = b.Ring.Dim
		stroke.Parent = ring
		ring.Parent = hit
		entry = { On = false, Last = 0, Ring = ring, Stroke = stroke, Pulse = nil, Token = 0 }
		beckons[hit] = entry
	end
	assert(entry, "beckon")
	local on = count > 0
	local rose = on and (not entry.On or count > entry.Last)
	entry.Last = count
	if on ~= entry.On then
		entry.On = on
		entry.Token += 1
		entry.Ring.Visible = on
		if entry.Pulse then
			entry.Pulse:Cancel()
			entry.Pulse = nil
		end
		if on then
			entry.Stroke.Transparency = if reduced() then b.Ring.Bright else b.Ring.Dim
			if not reduced() then
				local pulse = TweenService:Create(
					entry.Stroke,
					TweenInfo.new(b.Ring.Time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Transparency = b.Ring.Bright }
				)
				entry.Pulse = pulse
				pulse:Play()
			end
			local token = entry.Token
			task.spawn(function()
				task.wait(slot * b.OffsetEach)
				while entry.On and entry.Token == token and hit.Parent do
					if not reduced() and shown(hit) and os.clock() >= (busyUntil[icon] or 0) then
						play(icon, b.Hop)
					end
					task.wait(b.Every)
				end
			end)
		end
	end
	if rose and not reduced() and shown(hit) then
		busyUntil[icon] = os.clock() + b.Alarm.Time
		play(icon, b.Alarm)
	end
end

local function circle(parent: Instance, name: string, d: number, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(d, d)
	f.BorderSizePixel = 0
	f.ZIndex = z
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	f.Parent = parent
	return f
end

-- Selo de notificação no canto do botão. kind: "new" (SHOP, bolinha NEW), "count" (REWARDS, número de prêmios
-- prontos) ou "dot" (OBJECTS/INDEX, bolinha sem texto). value <= 0 esconde. Respira de leve enquanto aparece.
function MenuFx.badge(target: GuiObject, kind: "new" | "count" | "dot", value: number)
	local b = cfg.Badge
	local entry = badges[target]
	if not entry then
		local d = if kind == "new" then b.New elseif kind == "count" then b.Count else b.Dot
		local at = if kind == "new" then b.NewAt elseif kind == "count" then b.CountAt else b.DotAt
		local root = Instance.new("Frame")
		root.Name = "Badge"
		root.BackgroundTransparency = 1
		root.AnchorPoint = Vector2.new(0.5, 0.5)
		root.Position = UDim2.new(1, at[1], 0, at[2])
		root.Size = UDim2.fromOffset(d + b.Ring, d + b.Ring)
		root.ZIndex = 8
		root.Visible = false
		local scale = Instance.new("UIScale")
		scale.Parent = root
		local ink = circle(root, "Ink", d + b.Ring, 8)
		ink.BackgroundColor3 = Color3.new(0, 0, 0)
		local fill = circle(ink, "Fill", d - b.Rim * 2, 9)
		fill.BackgroundColor3 = Color3.new(1, 1, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(Color3.fromHex(b.Top), Color3.fromHex(b.Bottom))
		gradient.Parent = fill
		local rim = Instance.new("UIStroke")
		rim.Color = Color3.fromHex(b.RimColor)
		rim.Thickness = b.Rim
		rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		rim.Parent = fill
		local text: TextLabel? = nil
		if kind ~= "dot" then
			local label = Style.heavy("Text", "NEW", if kind == "new" then b.NewText else b.CountText)
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(0.5, 0.5)
			label.Size = UDim2.fromScale(1, 1)
			label.ZIndex = 10
			local stroke = label:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Thickness = 2
			end
			label.Parent = fill
			text = label
		end
		root.Parent = target
		local made: Badge = { Root = root, Scale = scale, Text = text, Kind = kind, Tween = nil, On = false }
		badges[target] = made
		entry = made
	end
	assert(entry, "badge")
	local on = value > 0
	if entry.Text and entry.Kind == "count" then
		entry.Text.Text = tostring(math.min(math.floor(value), 9))
	end
	if on == entry.On then
		return
	end
	entry.On = on
	entry.Root.Visible = on
	if entry.Tween then
		entry.Tween:Cancel()
		entry.Tween = nil
	end
	entry.Scale.Scale = 1
	if on and not reduced() then
		local tween = TweenService:Create(
			entry.Scale,
			TweenInfo.new(cfg.Badge.BreatheTime / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = cfg.Badge.Breathe }
		)
		entry.Tween = tween
		tween:Play()
	end
end

return MenuFx
