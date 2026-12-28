--!strict
-- Animação de compra com Robux (aprovada em 26/12 no docs/exemplos/compra-animacoes.html). Só decoração: quem entrega é o
-- servidor; aqui chega o RewardGranted com a chave do produto.
--   janela aberta: o ícone sai do botão, vira medalha no meio da janela, puxa energia e estoura (PurchaseFxConfig.Window)
--   tela do jogo: o ícone voa até o tornado, é engolido e o prêmio salta (Swallow); SKIP LVL corta a tela numa faixa (Band)
-- Um desenho por quadro só enquanto toca (até ~4 s). Clique na janela pula. Movimento reduzido: quadro final parado.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local C = require(Shared.Config.PurchaseFxConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local PurchaseCard = require(Shared.Logic.PurchaseCard)
local Tornado = require(Shared.Logic.Tornado)
local Feedback = require(script.Parent.Parent.Feedback)
local QualityTier = require(script.Parent.Parent.City.QualityTier)
local Menu = require(script.Parent.Menu)
local NoticeQueue = require(script.Parent.NoticeQueue)
local Style = require(script.Parent.Style)

local PurchaseFx = {}

type Stage = { Root: Frame, Scale: UIScale, K: number }
type Piece = { Gui: GuiObject, X: number, Y: number, Vx: number, Vy: number, R: number, Vr: number, Life: number }
type Draw = (t: number, dt: number) -> ()

local localPlayer = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local YELLOW = Color3.fromHex("FFE13A")
local GREEN = Color3.fromHex("7DFF6A")
local CENTER = Vector2.new(0.5, 0.5)
local TAU = math.pi * 2
local STILL = 2.2 -- movimento reduzido: tempo do quadro parado

local active, serial = 0, 0
local playing = false -- uma animação de janela por vez
local promptClosed = -math.huge -- hora em que o jogador fechou a última confirmação do Roblox

local function onPrompt(_: any, _: any, bought: boolean)
	if bought then
		promptClosed = os.clock()
	end
end
MarketplaceService.PromptProductPurchaseFinished:Connect(onPrompt)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(onPrompt)

-- ───── contas do movimento ─────

local function seg(t: number, from: number, to: number): number
	return math.clamp((t - from) / (to - from), 0, 1)
end
local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function out(k: number): number
	return 1 - (1 - k) ^ 3
end
local function io(k: number): number
	return if k < 0.5 then 4 * k ^ 3 else 1 - (-2 * k + 2) ^ 3 / 2
end
local function back(k: number): number
	return if k <= 0 then 0 else (k - 1) ^ 2 * (2.9 * (k - 1) + 1.9) + 1
end

-- ───── peças ─────

local function box(parent: Instance, w: number, h: number, color: Color3, z: number, round: boolean?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = CENTER
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = f
	end
	f.Parent = parent
	return f
end

local function picture(parent: Instance, id: string, size: number, z: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.AnchorPoint = CENTER
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromOffset(size, size)
	i.ScaleType = Enum.ScaleType.Fit
	i.Image = id
	i.ZIndex = z
	i.Parent = parent
	return i
end

local function stage(parent: Instance, k: number): Stage
	local root = box(parent, 0, 0, WHITE, 2)
	root.BackgroundTransparency = 1
	root.Position = UDim2.fromScale(0.5, 0.5)
	local scale = Instance.new("UIScale")
	scale.Scale = k
	scale.Parent = root
	return { Root = root, Scale = scale, K = k }
end

local function place(gui: GuiObject, x: number, y: number)
	gui.Position = UDim2.fromOffset(x, y)
end

-- Texto que entra com mola: devolve a função que aplica a escala (0 = escondido).
local function words(parent: Instance, text: string, size: number, color: Color3, x: number, y: number): (number) -> ()
	local label = Style.heavy("Text", text, size)
	label.AnchorPoint = CENTER
	label.Size = UDim2.fromOffset(980, size * 1.3)
	label.TextColor3 = color
	label.ZIndex = 12
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = math.max(3, size * 0.1)
	end
	place(label, x, y)
	local scale = Instance.new("UIScale")
	scale.Parent = label
	label.Visible = false
	label.Parent = parent
	return function(k: number)
		label.Visible = k > 0
		scale.Scale = math.max(k, 0.01)
	end
end

-- Medalha: disco na cor do cartão, aro branco e o ícone passando um pouco da borda.
local function medal(
	parent: Instance,
	icon: string,
	color: Color3
): (x: number, y: number, r: number, tilt: number) -> ()
	local disc = box(parent, 100, 100, WHITE, 8, true)
	local fill = Instance.new("UIGradient")
	fill.Rotation = 60
	fill.Color = ColorSequence.new(color:Lerp(WHITE, 0.75), color)
	fill.Parent = disc
	local edge = Instance.new("UIStroke")
	edge.Color = WHITE
	edge.Thickness = 6
	edge.Parent = disc
	local art = picture(disc, icon, 0, 9)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(1.3, 1.3)
	disc.Visible = false
	return function(x, y, r, tilt)
		disc.Visible = r > 0
		disc.Size = UDim2.fromOffset(r * 2, r * 2)
		place(disc, x, y)
		art.Rotation = tilt
	end
end

-- Raios que giram atrás da medalha.
local function rays(
	parent: Instance,
	length: number,
	bars: number,
	color: Color3,
	z: number
): (number, number, number, number) -> ()
	local hub = box(parent, 0, 0, color, z)
	local fades: { Frame } = {}
	for i = 1, bars do
		local bar = box(hub, length * 0.11, length * 2, color, z)
		bar.Rotation = i * 180 / bars
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = bar
		fades[i] = bar
	end
	return function(x, y, turn, alpha)
		hub.Visible = alpha > 0
		hub.Rotation = turn
		place(hub, x, y)
		for _, bar in fades do
			bar.BackgroundTransparency = 1 - alpha
		end
	end
end

local function ring(
	parent: Instance,
	color: Color3,
	z: number
): (x: number, y: number, r: number, w: number, alpha: number) -> ()
	local f = box(parent, 10, 10, color, z, true)
	f.BackgroundTransparency = 1
	local line = Instance.new("UIStroke")
	line.Color = color
	line.Parent = f
	return function(x, y, r, w, alpha)
		f.Visible = alpha > 0.01
		f.Size = UDim2.fromOffset(r * 2, r * 2)
		place(f, x, y)
		line.Thickness, line.Transparency = w, 1 - alpha
	end
end

-- Confete e moedas: `burst` solta, `step` anda (chamado a cada quadro).
local function confetti(parent: Instance): ((number, number, number, number, number) -> (), (number) -> ())
	local pieces: { Piece } = {}
	local icons = { C.ScrapIcon, C.GearIcon }
	local function burst(x: number, y: number, count: number, power: number, up: number)
		for i = 1, count do
			local angle, speed = math.random() * TAU, (0.25 + math.random() * 0.75) * power
			local coin = i % 9 == 0
			local gui: GuiObject = if coin
				then picture(parent, icons[1 + i % 2], 30, 10)
				else box(
					parent,
					math.random(7, 14),
					math.random(5, 9),
					Color3.fromHex(C.Confetti[1 + i % #C.Confetti]),
					10
				)
			place(gui, x, y)
			table.insert(pieces, {
				Gui = gui,
				X = x,
				Y = y,
				Vx = math.cos(angle) * speed * 1.35,
				Vy = math.sin(angle) * speed - up,
				R = math.random(0, 360),
				Vr = math.random(-500, 500),
				Life = 1.6 + math.random(),
			})
		end
	end
	local function step(dt: number)
		for i = #pieces, 1, -1 do
			local p = pieces[i]
			p.Life -= dt
			if p.Life <= 0 then
				p.Gui:Destroy()
				table.remove(pieces, i)
				continue
			end
			p.Vy += C.Gravity * dt
			p.Vx *= 1 - math.min(1.5 * dt, 1)
			p.Vy *= 1 - math.min(1.1 * dt, 1)
			p.X += p.Vx * dt
			p.Y += p.Vy * dt
			p.R += p.Vr * dt
			place(p.Gui, p.X, p.Y)
			p.Gui.Rotation = p.R
			local fade = 1 - math.min(p.Life / 0.4, 1)
			if p.Gui:IsA("ImageLabel") then
				p.Gui.ImageTransparency = fade
			else
				p.Gui.BackgroundTransparency = fade
			end
		end
	end
	return burst, step
end

local function pieceCount(): number
	return (C.Pieces :: any)[QualityTier.current().Name] or C.Pieces.Medium
end

-- Chama `draw` a cada quadro até `finish`. `still` = instante mostrado parado no movimento reduzido.
local function loop(draw: Draw, finish: number, still: number, alive: () -> boolean, skipped: (() -> boolean)?)
	local began, last = os.clock(), os.clock()
	local reduced = GuiService.ReducedMotionEnabled
	local ahead = 0
	while alive() do
		local now = os.clock()
		local t = now - began + ahead
		if skipped and skipped() and t < finish - 0.28 then
			if reduced then
				return
			end
			ahead += finish - 0.28 - t
			t = finish - 0.28
		end
		if t >= (if reduced then STILL else finish) then
			return
		end
		draw(if reduced then still else t, math.min(now - last, 0.05))
		last = now
		RunService.RenderStepped:Wait()
	end
end

-- Ação de um instante só (estouro + som). No movimento reduzido fica só o som.
local function once(action: (boolean) -> ()): (boolean) -> ()
	local done = false
	return function(ready: boolean)
		if ready and not done then
			done = true
			action(GuiService.ReducedMotionEnabled)
		end
	end
end

local function colorsOf(card: PurchaseCard.Card): (Color3, Color3)
	local pair = (C.Colors :: any)[card.Color]
	return Color3.fromHex(pair[1]), Color3.fromHex(pair[2])
end

local function iconOf(card: PurchaseCard.Card): string
	if card.Icon ~= "Form" then
		return card.Icon
	end
	local level = (localPlayer:GetAttribute("TornadoLevel") :: number?) or 1
	local cfg = TornadoConfig :: Tornado.Config
	return (UiConfig.FormIcons :: any)[cfg.Forms[Tornado.form(cfg, level)].Name] or C.XpIcon
end

-- Centro do último botão clicado, no desenho de um palco com o centro em `center` (px) e escala `k`.
local function clickAt(center: Vector2, k: number, fallback: Vector2): Vector2
	local at = Feedback.lastClick
	return if at then (at - center) / k else fallback
end

-- ───── dentro da janela ─────

local function inWindow(root: GuiObject, card: PurchaseCard.Card, fromClick: boolean)
	local W, BOOM = C.Window, C.Window.Boom
	local finish = if card.Kind == "Crate" then W.CrateEnd else W.End
	local light, dark = colorsOf(card)
	local real = root:FindFirstChildOfClass("UIScale")
	local zoom = if real then math.max(real.Scale, 0.01) else 1
	-- começa embaixo do cabeçalho (OBJECTS tem o X dentro dele; nas outras o X fica solto)
	local head = root:FindFirstChild("Header") or root:FindFirstChild("Close")
	local top = if head and head:IsA("GuiObject")
		then (head.AbsolutePosition.Y + head.AbsoluteSize.Y - root.AbsolutePosition.Y) / zoom + 6
		else 60

	-- a moldura das janelas comuns do Menu.window fica 14 px para dentro; SHOP e OBJECTS vão até a borda
	local rim = if root.Name == "SHOP" or root.Name == "FREE SKIN" or root:FindFirstChild("Header") then 14 else 28

	local skip = false
	local cover = Instance.new("TextButton") -- segura o clique: não compra outra coisa por baixo; clicar pula
	cover.Name = "PurchaseFx"
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.BackgroundTransparency = 1
	cover.Position = UDim2.fromOffset(rim, top)
	cover.Size = UDim2.new(1, -2 * rim, 1, -top - rim + 2)
	cover.ZIndex = 100
	cover.Activated:Connect(function()
		skip = true
	end)
	cover.Parent = root

	local size = cover.AbsoluteSize / zoom
	local k = math.max(math.min(size.X / W.W, size.Y / W.H), 0.2)

	local pane = Instance.new("CanvasGroup")
	pane.Size = UDim2.fromScale(1, 1)
	pane.BackgroundColor3 = dark:Lerp(Color3.fromHex("0C1024"), 0.45)
	pane.GroupTransparency = 1
	pane.BorderSizePixel = 0
	pane.Parent = cover
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = pane
	local behind, front = stage(pane, k), stage(cover, k)

	local glow = picture(behind.Root, C.Glow, 760, 1)
	glow.ScaleType = Enum.ScaleType.Stretch
	glow.ImageColor3 = light
	glow.ImageTransparency = 0.45
	local halo = box(behind.Root, 400, 400, light, 2, true)
	halo.BackgroundTransparency = 0.86
	local raysBig, raysSmall = rays(behind.Root, 620, 7, light, 3), rays(behind.Root, 480, 5, WHITE, 3)
	local pull: { Frame } = {}
	for i = 1, if QualityTier.current().Name == "Low" then 10 else 20 do
		pull[i] = box(behind.Root, 60, math.random(3, 6), WHITE, 4, true)
	end
	local closing = { ring(behind.Root, WHITE, 5), ring(behind.Root, YELLOW, 5), ring(behind.Root, light, 5) }
	local wave, waveInner = ring(behind.Root, WHITE, 5), ring(behind.Root, YELLOW, 5)
	local flash = box(pane, 0, 0, WHITE, 20)
	flash.Position, flash.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	flash.BackgroundTransparency = 1

	local disc = medal(front.Root, iconOf(card), light)
	local thanks = words(front.Root, "THANK YOU!", 40, GREEN, 0, -164)
	local name = words(front.Root, card.Name, if #card.Name > 14 then 50 else 62, WHITE, 0, 112)
	local sub = words(front.Root, card.Sub, 32, YELLOW, 0, 170)
	local burst, step = confetti(front.Root)
	local count = pieceCount()
	local boom = once(function(reduced)
		Feedback.play("Reward", { NoNumber = true })
		if not reduced then
			burst(0, -10, count, 760, 170)
		end
	end)
	local sides = once(function(reduced)
		if not reduced then
			burst(-W.W / 2, -120, count // 3, 520, 240)
			burst(W.W / 2, -120, count // 3, 520, 240)
		end
	end)

	local center = cover.AbsolutePosition + cover.AbsoluteSize / 2
	local from = if fromClick then clickAt(center, k * zoom, Vector2.zero) else Vector2.zero
	from = Vector2.new(math.clamp(from.X, -W.W / 2, W.W / 2), math.clamp(from.Y, -W.H / 2, W.H / 2))

	local function draw(t: number, dt: number)
		local leave = seg(t, finish - 0.28, finish)
		pane.GroupTransparency = 1 - math.min(seg(t, 0.05, 0.24), 1 - leave)
		front.Scale.Scale = k * math.max(1 - leave, 0.01)
		local beat = 400 * (1 + 0.03 * math.sin(t * 5))
		halo.Size = UDim2.fromOffset(beat, beat)
		local before = t < BOOM
		for i, line in pull do
			local phase = (t * 1.5 + i * 0.618) % 1
			local angle = i * 2.399
			local d = mix(620, 110, phase * phase)
			line.Visible = before
			line.Rotation = math.deg(angle)
			line.BackgroundTransparency = 1 - math.sin(phase * math.pi) * 0.85 * seg(t, 0.18, 0.4)
			place(line, math.cos(angle) * d, math.sin(angle) * d)
		end
		for i, draws in closing do
			local s = seg(t, 0.08 + i * 0.22, 0.5 + i * 0.22)
			draws(0, 0, mix(430, 90, io(s)), mix(3, 7, s), if before then math.sin(s * math.pi) else 0)
		end
		local lit = if before then 0 else seg(t, BOOM, BOOM + 0.3)
		raysBig(0, 0, t * 20, 0.55 * lit)
		raysSmall(0, 0, -t * 13, 0.2 * lit)
		local s = seg(t, BOOM, BOOM + 0.5)
		wave(0, 0, mix(95, 520, out(s)), mix(16, 1, s), if before then 0 else 1 - s)
		waveInner(0, 0, mix(80, 400, out(s)), mix(12, 1, s), if before then 0 else 1 - s)
		flash.BackgroundTransparency = if before then 1 else 1 - 0.8 * (1 - seg(t, BOOM, BOOM + 0.3))

		local fly = out(seg(t, 0, 0.36))
		local shake = if before then seg(t, 0.55, BOOM) * 5 else 0
		local r = mix(26, 82, back(seg(t, 0.12, 0.46))) * (1 - 0.16 * io(seg(t, 0.95, BOOM)))
		if not before then
			local e = t - BOOM
			r = 82 * (1 + 0.62 * math.exp(-7 * e) * math.cos(e * 13))
		end
		disc(
			mix(from.X, 0, fly) + math.sin(t * 95) * shake,
			mix(from.Y, -10, fly)
				- math.sin(fly * math.pi) * 46
				+ math.cos(t * 83) * shake
				- out(seg(t, BOOM + 0.05, BOOM + 0.35)) * 24,
			r,
			if before then 0 else math.sin(t * 2.4) * 3
		)
		thanks(back(seg(t, BOOM + 0.1, BOOM + 0.4)))
		name(back(seg(t, BOOM + 0.2, BOOM + 0.52)))
		sub(back(seg(t, BOOM + 0.42, BOOM + 0.7)))
		boom(t >= BOOM)
		sides(t >= BOOM + 0.35)
		step(dt)
	end
	local ok, err = pcall(loop, draw, finish, BOOM + 0.9, function()
		return root.Visible and cover.Parent ~= nil
	end, function()
		return skip
	end)
	cover:Destroy()
	if not ok then
		error(err, 0)
	end
end

-- ───── na tela do jogo ─────

-- Tornado do jogador no palco (centro da tela = 0,0); fora da vista = meio da tela.
local function tornadoAt(k: number): Vector2
	local camera = Workspace.CurrentCamera
	local character = localPlayer.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if camera and body and body:IsA("BasePart") then
		local p = camera:WorldToViewportPoint(body.Position)
		if p.Z > 0 then
			local at = (Vector2.new(p.X, p.Y) - camera.ViewportSize / 2) / k
			return Vector2.new(math.clamp(at.X, -260, 260), math.clamp(at.Y, -80, 130))
		end
	end
	return Vector2.new(0, 34)
end

local function swallow(s: Stage, card: PurchaseCard.Card, from: Vector2): Draw
	local EAT, finish = C.Swallow.Eat, C.Swallow.End
	local light = colorsOf(card)
	local art = iconOf(card)
	local eye = tornadoAt(s.K)
	local glow = picture(s.Root, C.Glow, 520, 1)
	glow.ScaleType = Enum.ScaleType.Stretch
	glow.ImageColor3 = light
	-- fitas de vento: cada uma é uma fila curta de pedaços que seguem a curva
	local PIECES = 5
	local wind: { Frame } = {}
	for i = 0, (if QualityTier.current().Name == "Low" then 4 else 8) * PIECES - 1 do
		table.insert(wind, box(s.Root, 40, 8, if (i // PIECES) % 3 == 0 then WHITE else light, 3, true))
	end
	local ribbons = #wind / PIECES
	local tail: { Frame } = {}
	for i = 1, 6 do
		tail[i] = box(s.Root, 10, 10, if i % 2 == 0 then WHITE else light, 5, true)
	end
	local flyer = picture(s.Root, art, 62, 6)
	local wave, waveInner = ring(s.Root, WHITE, 4), ring(s.Root, light, 4)
	local shine = rays(s.Root, 190, 5, WHITE, 7)
	local disc = medal(s.Root, art, light)
	local name = words(s.Root, card.Name, if #card.Name > 14 then 50 else 58, WHITE, 0, -6)
	local sub = words(s.Root, card.Sub, 36, YELLOW, 0, 50)
	local burst, step = confetti(s.Root)
	local eat = once(function(reduced)
		Feedback.play("Reward", { NoNumber = true })
		if not reduced then
			burst(eye.X, eye.Y - 60, pieceCount(), 620, 330)
		end
	end)
	-- botão, volta e meia no tornado, boca do funil
	local function path(u: number): (number, number, number, number)
		if u < 0.36 then
			local a = io(u / 0.36)
			return mix(from.X, eye.X + 185, a),
				mix(from.Y, eye.Y - 40, a) - math.sin(a * math.pi) * 70,
				mix(62, 84, a),
				0
		end
		local a = (u - 0.36) / 0.64
		local b, r = a * TAU * 1.75, mix(185, 14, a ^ 3 * 0.55 + a * 0.45)
		return eye.X + math.cos(b) * r,
			eye.Y - 40 + math.sin(b) * r * 0.42 - a * 46,
			mix(84, 26, a) * (1 + 0.2 * math.sin(b)),
			if math.sin(b) < -0.25 and a > 0.05 then 0.4 else 0
	end
	return function(t, dt)
		local ate = t >= EAT
		local leave = seg(t, finish - 0.3, finish)
		s.Scale.Scale = s.K * math.max(1 - leave, 0.01)
		local blow = seg(t, 0.15, 0.5) * (1 - seg(t, 2.2, 2.8))
		for i, bar in wind do
			local ribbon, piece = (i - 1) // PIECES, (i - 1) % PIECES
			local a = (t * 0.95 + ribbon / ribbons) % 1
			local r, b = mix(46, 176, a ^ 0.7), t * 9 + ribbon * 2.2 - piece * 0.26
			local along, depth = -math.sin(b), math.cos(b) * 0.26 -- direção da curva neste ponto
			bar.Size = UDim2.fromOffset(
				r * 0.3 * math.sqrt(along * along + depth * depth) + 6,
				mix(4, 10, math.sin(a * math.pi)) * (1 - piece / 7)
			)
			bar.Rotation = math.deg(math.atan2(depth, along))
			bar.BackgroundTransparency = 1 - blow * math.sin(a * math.pi) * (if math.sin(b) < 0 then 0.35 else 0.95)
			place(bar, eye.X + math.cos(b) * r, eye.Y + mix(118, -150, a) + math.sin(b) * r * 0.26)
		end
		local u = seg(t, 0.08, EAT)
		flyer.Visible = not ate
		local x, y, size, clear = path(u)
		place(flyer, x, y)
		flyer.Size = UDim2.fromOffset(size, size)
		flyer.Rotation = math.deg(u * 12)
		flyer.ImageTransparency = clear
		for i, dot in tail do
			local v = u - i * 0.027
			dot.Visible = not ate and v > 0
			if dot.Visible then
				local tx, ty, ts = path(v)
				local d = ts * 0.52 * (1 - i / 9)
				dot.Size = UDim2.fromOffset(d, d)
				dot.BackgroundTransparency = 0.5 + i / 14
				place(dot, tx, ty)
			end
		end
		eat(ate)
		glow.Visible = ate
		glow.ImageTransparency = 0.25 + 0.75 * seg(t, EAT, EAT + 1.1)
		place(glow, eye.X, eye.Y)
		local q = seg(t, EAT, EAT + 0.6)
		wave(eye.X, eye.Y, mix(40, 430, out(q)), mix(20, 2, q), if ate then 1 - q else 0)
		waveInner(eye.X, eye.Y, mix(20, 330, out(q)), mix(16, 2, q), if ate then 1 - q else 0)
		local rise = out(seg(t, EAT, EAT + 0.35))
		local mx, my = mix(eye.X, 0, rise), mix(eye.Y - 20, -100, rise)
		shine(mx, my, t * 40, 0.5 * seg(t, EAT, EAT + 0.2))
		disc(mx, my, if ate then 52 * back(seg(t, EAT, EAT + 0.36)) else 0, math.sin(t * 3) * 4)
		name(back(seg(t, EAT + 0.16, EAT + 0.46)))
		sub(back(seg(t, EAT + 0.32, EAT + 0.6)))
		step(dt)
	end
end

-- SKIP LVL: faixa inclinada; medalha e textos moram dentro dela e inclinam junto.
local function band(s: Stage, card: PurchaseCard.Card, from: Vector2, width: number): Draw
	local B = C.Band
	local HIT, finish = B.Hit, B.End
	local light, dark = colorsOf(card)
	local art = iconOf(card)
	local holder = box(s.Root, 0, 0, dark, 3)
	holder.Rotation = B.Tilt
	local strip = box(holder, width, B.H, Color3.fromHex("07080F"), 3)
	local fill = box(strip, 0, 0, WHITE, 3)
	fill.Position, fill.Size = UDim2.fromScale(0.5, 0.5), UDim2.new(1, 0, 1, -24)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(light, dark)
	g.Parent = fill
	for _, y in { -74, 74 } do
		local edge = box(strip, 0, 5, WHITE, 4)
		edge.Position, edge.Size = UDim2.new(0.5, 0, 0.5, y), UDim2.new(1, 0, 0, 5)
	end
	local speed: { Frame } = {}
	for i = 1, 14 do
		speed[i] = box(holder, 90 + (i % 5) * 30, 4, WHITE, 4)
		speed[i].BackgroundTransparency = 0.68
	end
	local flyer = picture(s.Root, art, 62, 9)
	local shine = rays(holder, 84, 5, WHITE, 5) -- 84 = metade da faixa: não passa da borda
	local disc = medal(holder, art, light)
	local texts = box(holder, 0, 0, WHITE, 6)
	local name = words(texts, card.Name, if #card.Name > 12 then 46 else 60, WHITE, 0, -17)
	local sub = words(texts, card.Sub, 32, YELLOW, 0, 37)
	local burst, step = confetti(s.Root)
	local hit = once(function(reduced)
		Feedback.play("Reward", { NoNumber = true })
		if not reduced then
			burst(-240, 0, pieceCount(), 620, 220)
		end
	end)
	return function(t, dt)
		local landed = t >= HIT
		local gone = seg(t, finish - 0.32, finish) ^ 3 * (width + 200)
		local shake = if landed then math.exp(-9 * (t - HIT)) * 9 else 0
		place(holder, math.sin(t * 90) * shake, math.cos(t * 77) * shake)
		place(strip, mix(-width - 200, 0, out(seg(t, 0.08, 0.3))) + gone, 0)
		for i, line in speed do
			local a = (t * 1.7 + i * 0.37) % 1
			line.Visible = landed and gone == 0
			place(line, mix(-width / 2, width / 2, a), -58 + (i * 41) % 116)
		end
		local fly = io(seg(t, 0, HIT))
		flyer.Visible = not landed
		place(flyer, mix(from.X, -240, fly), mix(from.Y, 0, fly))
		local size = 62 * mix(1, 1.9, seg(t, 0, HIT) ^ 3)
		flyer.Size = UDim2.fromOffset(size, size)
		flyer.Rotation = math.deg(t * 9)
		hit(landed)
		local e = math.max(t - HIT, 0)
		shine(-240 + gone, 0, t * 57, if landed then 0.6 * (1 - seg(t, HIT + 0.2, HIT + 1.2)) else 0)
		disc(
			-240 + gone,
			0,
			if landed then 60 * (1 + 0.4 * math.exp(-9 * e) * math.cos(e * 16)) else 0,
			math.sin(t * 3) * 3
		)
		place(texts, mix(850, 95, back(seg(t, HIT, HIT + 0.3))) + gone, 0)
		name(if landed then 1 else 0)
		sub(if t >= HIT + 0.1 then back(seg(t, HIT + 0.1, HIT + 0.42)) else 0)
		step(dt)
	end
end

local function onScreen(card: PurchaseCard.Card, fromClick: boolean, gui: ScreenGui)
	-- NEW TORNADO por cima (LevelUpScreen) ou janela aberta (Menu.focus desliga a tela): espera a vez
	task.wait(0.1)
	local giveUp = os.clock() + 60
	while (localPlayer:GetAttribute("LevelUpHold") == true or not gui.Enabled) and os.clock() < giveUp do
		task.wait(0.1)
	end
	local view = gui.AbsoluteSize
	local k = math.min(view.Y / 636, view.X / 900)
	local s = stage(gui, k)
	local from = Vector2.new(0, -190) -- faixa que leva até a orb
	if fromClick then
		from = clickAt(gui.AbsolutePosition + view / 2, k, from)
	end
	local function alive(): boolean
		return gui.Parent ~= nil
	end
	if card.Band then
		loop(band(s, card, from, view.X / k + 160), C.Band.End, 1.4, alive)
	else
		loop(swallow(s, card, from), C.Swallow.End, 2, alive)
	end
end

-- ───── entrada ─────

local function run(card: PurchaseCard.Card, how: string?)
	if how == "buy" or how == "sent" then
		-- a confirmação do Roblox ainda pode estar por cima
		local giveUp = os.clock() + C.PromptWait
		while os.clock() - promptClosed > 15 and os.clock() < giveUp do
			task.wait(0.1)
		end
		promptClosed = -math.huge
	end
	local fromClick = how ~= "gift" and card.Kind ~= "Orb"
	while playing do
		task.wait(0.1)
	end
	local root = Menu.current()
	if root then
		playing = true
		local ok, err = pcall(inWindow, root, card, fromClick)
		playing = false
		if not ok then
			error(err, 0)
		end
		return
	end
	serial += 1
	local gui = Instance.new("ScreenGui")
	gui.Name = "PurchaseFx"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 26 -- igual ao BigNotice
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	local done = false
	NoticeQueue.push(function()
		onScreen(card, fromClick, gui)
	end, function()
		gui:Destroy()
		done = true
	end, `purchase:{serial}`)
	while not done do
		task.wait(0.1)
	end
end

-- Alguma compra esperando a vez ou tocando agora?
function PurchaseFx.busy(): boolean
	return active > 0
end

-- `text` = o que o servidor entregou; how: "buy" (espera a confirmação do Roblox fechar) | "sent" | "gift" | nil (agora).
-- false = esta chave não tem animação (quem chama usa o aviso antigo).
function PurchaseFx.show(key: string?, text: string, how: string?): boolean
	local card = PurchaseCard.of(C :: any, key, text, how)
	if card == nil then
		return false
	end
	active += 1
	task.spawn(function()
		local ok, err = pcall(run, card, how)
		active -= 1
		if not ok then
			warn("[PurchaseFx]", err)
		end
	end)
	return true
end

return PurchaseFx
