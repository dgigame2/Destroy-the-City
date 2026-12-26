--!strict
-- "NEW LEVEL!" ao subir de nível: só texto (com contorno) e a imagem da forma, sem fundo, no centro da tela.
-- De cima para baixo: NEW LEVEL!, nome da forma, imagem da forma, DAMAGE e HP (antes → depois).
-- Vem antes da animação de evolução: o tornado espera a tela fechar (TornadoClient + LevelUpFx) e ela some sozinha.
-- Entrada em etapas (UiConfig.LevelUp.Intro): brilho, título bate com som, tornado salta girando, onda e faíscas,
-- nome sobe, linhas estouram uma a uma com som. Tudo por Tween com DelayTime: pular cancela tudo de uma vez.
-- Movimento reduzido (GuiService.ReducedMotionEnabled): aparece pronta, sem pulos.
-- Clique/toque no bloco pula (só o bloco recebe clique). Encolhe até não encostar no HUD, nos botões e, no toque, no anel do
-- analógico e no pulo (Logic/LevelUp.place).

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PvpConfig = require(Shared.Config.PvpConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local LevelUp = require(Shared.Logic.LevelUp)
local Pvp = require(Shared.Logic.Pvp)
local Tornado = require(Shared.Logic.Tornado)
local UiLayout = require(Shared.Logic.UiLayout)

local Feedback = require(script.Parent.Parent.Feedback)
local Track = require(script.Parent.Parent.Track)
local Style = require(script.Parent.Parent.Ui.Style)
local OfferFx = require(script.Parent.Parent.Ui.OfferFx)

local cfg = TornadoConfig :: Tornado.Config
local look = UiConfig.LevelUp
local intro = look.Intro
local YELLOW = Color3.fromRGB(255, 228, 90)
local GREEN = Color3.fromRGB(150, 255, 120)
local GOLD = Color3.fromRGB(255, 200, 40)
local PURPLE = Color3.fromRGB(150, 70, 255)
local BLUE = Color3.fromRGB(50, 170, 255)

local LevelUpScreen = {}

-- Retângulo (espaço AbsolutePosition) de tudo que está visível dentro de `object`; nil = nada visível.
local function visibleBox(object: Instance, skip: Instance, box: UiLayout.Rect?): UiLayout.Rect?
	if object == skip or (object:IsA("GuiObject") and not object.Visible) then
		return box
	end
	if object:IsA("GuiObject") and object.AbsoluteSize.X > 0 and object.AbsoluteSize.Y > 0 then
		local p, s = object.AbsolutePosition, object.AbsoluteSize
		box = if box
			then {
				X0 = math.min(box.X0, p.X),
				Y0 = math.min(box.Y0, p.Y),
				X1 = math.max(box.X1, p.X + s.X),
				Y1 = math.max(box.Y1, p.Y + s.Y),
			}
			else UiLayout.rect(p.X, p.Y, s.X, s.Y)
	end
	for _, child in object:GetChildren() do
		box = visibleBox(child, skip, box)
	end
	return box
end

-- O que não pode ser coberto: cada peça visível do HUD e, no toque, o anel do analógico e o pulo.
local function blockedRects(skip: Instance, withHud: boolean): { UiLayout.Rect }
	local rects = {}
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, name in look.Avoid do
		if not withHud then
			break
		end
		local gui = playerGui and playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") and gui.Enabled then
			for _, child in gui:GetChildren() do
				local box = visibleBox(child, skip, nil)
				if box then
					table.insert(rects, box)
				end
			end
		end
	end
	if UserInputService.TouchEnabled then
		-- zonas em px da tela inteira; AbsolutePosition começa abaixo da barra do Roblox
		local view = (Workspace.CurrentCamera :: Camera).ViewportSize
		local inset = GuiService:GetGuiInset()
		local pad = UiConfig.TouchPad
		local side = look.Stick * math.min(view.X, view.Y)
		local jump = UiLayout.touchZones(view.X, view.Y, pad)[2]
		for _, zone in { UiLayout.rect(0, view.Y - side - pad, side + pad, side + pad), jump } do
			table.insert(
				rects,
				{ X0 = zone.X0 - inset.X, Y0 = zone.Y0 - inset.Y, X1 = zone.X1 - inset.X, Y1 = zone.Y1 - inset.Y }
			)
		end
	end
	return rects
end

-- Texto solto com contorno preto, cabendo na caixa (TextScaled).
local function text(parent: Instance, y: number, h: number, color: Color3): TextLabel
	local label = Style.heavy("Text", "", h)
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromOffset(look.W / 2, y)
	label.Size = UDim2.fromOffset(look.W, h)
	label.TextScaled = true
	label.TextColor3 = color
	label.ZIndex = 31
	label.Parent = parent
	return label
end

-- Brilho atrás do tornado (não é fundo sólido): discos transparentes na cor da forma, mais fortes no meio, e
-- raios que giram devagar (um Tween em loop, pausado quando a tela some). Devolve (pintar(cor), giro, caixa).
local function glow(parent: Instance, y: number): ((Color3) -> (), Tween, Frame)
	local box = look.Image
	local holder = Instance.new("Frame")
	holder.Name = "Glow"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.fromOffset(look.W / 2, y)
	holder.Size = UDim2.fromOffset(box, box)
	holder.ZIndex = 30
	holder.Parent = parent
	local tinted: { GuiObject } = {}
	local rays = Instance.new("Frame")
	rays.Name = "Rays"
	rays.BackgroundTransparency = 1
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(look.RaysReach, look.RaysReach)
	rays.ZIndex = 30
	rays.Parent = holder
	for i = 1, look.Rays do
		local bar = Instance.new("Frame")
		bar.Name = "Ray"
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.new(0, look.RayWidth, 1, 0)
		bar.Rotation = (i - 1) * 180 / look.Rays
		bar.BackgroundColor3 = if i % 2 == 1 then PURPLE else BLUE -- sunburst roxo e azul elétrico (Supertornado)
		bar.BorderSizePixel = 0
		bar.ZIndex = 30
		local fade = Instance.new("UIGradient") -- some nas pontas: raio que nasce do centro
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = bar
		bar.Parent = rays
	end
	for i, transparency in look.Glow do
		local disc = Instance.new("Frame")
		disc.Name = "Disc"
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.fromScale(0.5, 0.5)
		local size = 1 - (i - 1) * 0.22
		disc.Size = UDim2.fromScale(size, size)
		disc.BackgroundTransparency = transparency
		disc.BorderSizePixel = 0
		disc.ZIndex = 30
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = disc
		disc.Parent = holder
		table.insert(tinted, disc)
	end
	local spin = TweenService:Create(
		rays,
		TweenInfo.new(look.SpinSeconds, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
		{ Rotation = 360 }
	)
	return function(color: Color3)
		for _, part in tinted do
			part.BackgroundColor3 = color
		end
	end, spin, holder
end

-- UIScale de "pop" num filho (o UIScale do bloco é só o tamanho da tela; nunca dois no mesmo objeto).
local function popScale(object: GuiObject): UIScale
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = object
	return pop
end

-- Monta o bloco (escondido) dentro de `gui` e devolve show(de, para, rebirths). Clique no bloco pula.
local HOLD_MAX = 12 -- s

function LevelUpScreen.new(gui: ScreenGui): (number, number, number) -> ()
	local W = look.W
	local root = Instance.new("TextButton")
	root.Name = "LevelUp"
	root.Text = ""
	root.AutoButtonColor = false
	root.Selectable = false
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.ZIndex = 30
	root.Visible = false
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local y = 0
	local title = text(root, y, look.Title, YELLOW)
	title.Text = "NEW TORNADO UNLOCKED!"
	y += look.Title + look.Gap
	local formName = text(root, y, look.Name, GOLD)
	y += look.Name + look.Gap
	local paint, spin, glowBox = glow(root, y)
	local glowPop = popScale(glowBox)
	local image = Instance.new("ImageLabel")
	image.Name = "Form"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromOffset(W / 2, y + look.Image / 2)
	image.Size = UDim2.fromOffset(look.Form, look.Form)
	image.ScaleType = Enum.ScaleType.Fit
	image.ZIndex = 31
	image.Parent = root
	local imagePop = popScale(image)
	-- onda (anel que abre e some) e faíscas que voam do tornado: pintadas uma vez, reaproveitadas a cada nível
	local burst = intro.Burst
	local ring = Instance.new("Frame")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.ZIndex = 30
	local ringRound = Instance.new("UICorner")
	ringRound.CornerRadius = UDim.new(0.5, 0)
	ringRound.Parent = ring
	local ringLine = Instance.new("UIStroke")
	ringLine.Thickness = 8
	ringLine.Color = Color3.new(1, 1, 1)
	ringLine.Parent = ring
	ring.Parent = glowBox
	local ring2 = ring:Clone() -- segundo anel de vento, um pouco depois do primeiro
	ring2.Name = "Ring2"
	local ringLine2 = ring2:FindFirstChildOfClass("UIStroke")
	assert(ringLine2, "Ring2 sem UIStroke")
	ring2.Parent = glowBox
	-- estrelas paradas que piscam em volta do tornado (OfferFx.twinkle: só enquanto a tela está visível)
	OfferFx.twinkle(glowBox, {
		Vector2.new(0.14, 0.22),
		Vector2.new(0.88, 0.16),
		Vector2.new(0.05, 0.62),
		Vector2.new(0.95, 0.56),
		Vector2.new(0.3, 0.02),
		Vector2.new(0.72, 0.97),
	}, 33)
	local sparks: { Frame } = {}
	for i = 1, burst.Sparks do
		local spark = Instance.new("Frame")
		spark.Name = "Spark"
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Rotation = 45 -- losango
		spark.BackgroundColor3 = if i % 2 == 0 then Color3.new(1, 1, 1) else YELLOW
		spark.BorderSizePixel = 0
		spark.ZIndex = 32
		spark.Parent = glowBox
		table.insert(sparks, spark)
	end
	y += look.Image + look.Gap
	-- evolução: ícone da forma anterior > ícone da nova
	local evo = Instance.new("Frame")
	evo.Name = "Evolution"
	evo.BackgroundTransparency = 1
	evo.AnchorPoint = Vector2.new(0.5, 0)
	evo.Position = UDim2.fromOffset(W / 2, y)
	evo.Size = UDim2.fromOffset(W, look.Evo)
	evo.ZIndex = 31
	evo.Parent = root
	local evoLayout = Instance.new("UIListLayout")
	evoLayout.FillDirection = Enum.FillDirection.Horizontal
	evoLayout.SortOrder = Enum.SortOrder.LayoutOrder -- ícone antigo, seta, ícone novo
	evoLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	evoLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	evoLayout.Padding = UDim.new(0, 16)
	evoLayout.Parent = evo
	local function evoIcon(order: number): ImageLabel
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.fromOffset(look.EvoIcon, look.EvoIcon)
		icon.ScaleType = Enum.ScaleType.Fit
		icon.LayoutOrder = order
		icon.ZIndex = 31
		icon.Parent = evo
		return icon
	end
	local evoFrom = evoIcon(1)
	local evoArrow = Style.heavy("Arrow", "→", look.EvoIcon)
	evoArrow.AutomaticSize = Enum.AutomaticSize.X
	evoArrow.Size = UDim2.fromOffset(0, look.EvoIcon)
	evoArrow.TextColor3 = YELLOW
	evoArrow.LayoutOrder = 2
	evoArrow.ZIndex = 31
	evoArrow.Parent = evo
	local evoTo = evoIcon(3)
	local evoPop = popScale(evo)
	y += look.Evo + look.Gap
	local nameY = look.Title + look.Gap
	local rowsTop = y

	-- gui própria sem recuo nenhum: cobre a tela toda, inclusive a faixa dos botões do Roblox
	local function fullScreen(name: string, order: number): ScreenGui
		local screen = Instance.new("ScreenGui")
		screen.Name = name
		screen.DisplayOrder = order
		screen.ResetOnSpawn = false
		screen.ScreenInsets = Enum.ScreenInsets.None
		screen.Parent = gui.Parent
		return screen
	end

	-- cidade levemente escurecida e desfocada atrás do bloco (não pega clique; some aos poucos)
	local dim = Instance.new("Frame")
	dim.Name = "LevelUpDim"
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.BorderSizePixel = 0
	dim.Size = UDim2.fromScale(1, 1) -- reajustada na hora de mostrar (cobre também a barra de cima)
	dim.ZIndex = 29
	dim.Visible = false
	dim.Parent = fullScreen("LevelUpShade", 0)
	local blur = Instance.new("BlurEffect")
	blur.Name = "LevelUpBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting
	local rowLabels = {
		text(root, rowsTop, look.Row, GREEN),
		text(root, rowsTop + look.Row + look.Gap, look.Row, GREEN),
	}
	local rowPops = { popScale(rowLabels[1]), popScale(rowLabels[2]) }
	local titlePop = popScale(title)
	local skip = text(root, 0, look.Skip, Color3.new(1, 1, 1))
	skip.Text = if UserInputService.TouchEnabled then "TAP ANYWHERE TO SKIP" else "CLICK ANYWHERE TO SKIP"

	-- clarão da revelação (tela toda, não pega clique)
	local flash = Instance.new("Frame")
	flash.Name = "LevelUpFlash"
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.Size = UDim2.fromScale(1, 1)
	flash.ZIndex = 40
	flash.Parent = fullScreen("LevelUpFlashGui", 2)

	-- vento que se concentra no tornado antes da revelação: 3 anéis que encolhem (ficam na raiz: o brilho só abre depois)
	local gatherRings: { Frame } = {}
	local gatherLines: { UIStroke } = {}
	for i, color in { PURPLE, BLUE, Color3.new(1, 1, 1) } do
		local g = Instance.new("Frame")
		g.Name = "Gather"
		g.BackgroundTransparency = 1
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Position = image.Position
		g.ZIndex = 32
		g.Visible = false
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = g
		local line = Instance.new("UIStroke")
		line.Thickness = 5 + (3 - i)
		line.Color = color
		line.Parent = g
		g.Parent = root
		gatherRings[i], gatherLines[i] = g, line
	end

	-- raios pequenos (piscam de vez em quando, um por vez) e partículas que orbitam o tornado
	local bolts: { Frame } = {}
	for i = 1, 4 do
		local b = Instance.new("Frame")
		b.Name = "Bolt"
		b.BackgroundTransparency = 1
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.5)
		b.Size = UDim2.fromScale(1, 1)
		b.Rotation = (i - 1) * 90 + 25
		b.ZIndex = 33
		b.Visible = false
		for _, seg in { { -6, 22, 54, 18 }, { 8, 66, 46, -24 }, { -2, 106, 50, 16 } } do
			local s = Instance.new("Frame")
			s.Name = "Segment"
			s.AnchorPoint = Vector2.new(0.5, 0.5)
			s.BorderSizePixel = 0
			s.BackgroundColor3 = Color3.fromRGB(205, 235, 255)
			s.Position = UDim2.new(0.5, seg[1], 0.5, look.Image * 0.28 + seg[2])
			s.Size = UDim2.fromOffset(5, seg[3])
			s.Rotation = seg[4]
			s.ZIndex = 33
			s.Parent = b
		end
		b.Parent = glowBox
		table.insert(bolts, b)
	end
	local orbits: { Tween } = {}
	for index, spec in { { 0.44, 10, 11, 7 }, { 0.31, 7, 8, -11 } } do
		local o = Instance.new("Frame")
		o.Name = "Orbit"
		o.BackgroundTransparency = 1
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Position = UDim2.fromScale(0.5, 0.5)
		o.Size = UDim2.fromScale(1, 1)
		o.ZIndex = 33
		for i = 1, spec[2] do
			local a = i / spec[2] * 2 * math.pi
			local d = Instance.new("Frame")
			d.Name = "Mote"
			d.AnchorPoint = Vector2.new(0.5, 0.5)
			d.Rotation = 45
			d.BorderSizePixel = 0
			d.BackgroundColor3 = if i % 3 == 0
				then Color3.new(1, 1, 1)
				elseif i % 3 == 1 then PURPLE:Lerp(BLUE, 0.3)
				else BLUE
			d.Position = UDim2.new(0.5, math.cos(a) * look.Image * spec[1], 0.5, math.sin(a) * look.Image * spec[1])
			d.Size = UDim2.fromOffset(spec[3] - (i % 2) * 3, spec[3] - (i % 2) * 3)
			d.ZIndex = 33
			d.Parent = o
		end
		o.Parent = glowBox
		table.insert(
			orbits,
			TweenService:Create(
				o,
				TweenInfo.new(math.abs(spec[4]), Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
				{ Rotation = if index == 1 then 360 else -360 }
			)
		)
	end

	-- DAMAGE/HP contando até o valor novo: um NumberValue por linha (um Tween só), texto refeito a cada mudança
	local rowStats: { { Name: string, From: number, To: number } } = {}
	local counters: { NumberValue } = {}
	local function rowText(i: number, value: number)
		local stat = rowStats[i]
		if stat then
			rowLabels[i].Text = `{stat.Name}  {LevelUp.format(stat.From)} → {LevelUp.format(value)}`
		end
	end
	for i = 1, #rowLabels do
		local counter = Instance.new("NumberValue")
		counter.Parent = root
		counter.Changed:Connect(function(value)
			rowText(i, value)
		end)
		counters[i] = counter
	end

	-- HUD, outras ScreenGuis, contornos amarelos do tutorial: escondidos enquanto a tela está aberta e SEMPRE devolvidos
	-- (fechar, pular, nova tela, morte, rebirth). Guarda só o que ela mesma escondeu.
	local hudGuis: { ScreenGui } = {}
	local hudParts: { GuiObject } = {}
	local hudHidden = false
	local trail: Highlight? = nil
	local trailWatch: RBXScriptConnection? = nil
	local trailWas = false
	local function hideHud()
		if hudHidden then
			return
		end
		hudHidden = true
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		for _, list in { look.Avoid, look.HideExtra } do
			for _, name in list do
				local other = playerGui and playerGui:FindFirstChild(name)
				if other and other:IsA("ScreenGui") and other ~= gui and other.Enabled then
					other.Enabled = false
					table.insert(hudGuis, other)
				end
			end
		end
		for _, child in gui:GetChildren() do
			if child:IsA("GuiObject") and child.Visible and child ~= root then
				child.Visible = false
				table.insert(hudParts, child)
			end
		end
		local found = Workspace:FindFirstChild("TutorialDestructible") -- trilha do tutorial: só desliga, a lógica é do TutorialClient
		if found and found:IsA("Highlight") then
			trail, trailWas = found, found.Enabled
			found.Enabled = false
			trailWatch = found:GetPropertyChangedSignal("Enabled"):Connect(function()
				if hudHidden and found.Enabled then
					found.Enabled = false
				end
			end)
		end
	end
	-- tornado parado (e no modelo antigo) enquanto a tela está aberta; restoreHud sempre solta
	local held: BasePart? = nil
	local function release()
		Players.LocalPlayer:SetAttribute("LevelUpHold", nil)
		if held then
			held.Anchored = false
			held = nil
		end
	end
	local function hold()
		release()
		Players.LocalPlayer:SetAttribute("LevelUpHold", true)
		local character = Players.LocalPlayer.Character
		local body = character and character:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") and not body.Anchored then
			body.Anchored = true
			held = body
		end
	end
	local function restoreHud()
		release()
		if not hudHidden then
			return
		end
		hudHidden = false
		for _, other in hudGuis do
			other.Enabled = true
		end
		for _, part in hudParts do
			part.Visible = true
		end
		table.clear(hudGuis)
		table.clear(hudParts)
		if trailWatch then
			trailWatch:Disconnect()
			trailWatch = nil
		end
		if trail then
			trail.Enabled = trailWas
			trail = nil
		end
	end
	gui.Destroying:Once(restoreHud)

	-- texto + contorno somem/aparecem juntos
	local function fadeText(label: TextLabel, transparency: number)
		label.TextTransparency = transparency
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = transparency
		end
	end

	local serial = 0
	local exit: Tween? = nil -- saída em curso (uma tela nova a cancela)
	local playing: { Tween } = {}
	local shift = 0 -- soma ao início de cada etapa (depois da concentração do vento)
	local function tween(
		object: Instance,
		seconds: number,
		style: Enum.EasingStyle,
		at: number,
		goal: { [string]: any }
	)
		local info = TweenInfo.new(seconds, style, Enum.EasingDirection.Out, 0, false, at + shift)
		local item = TweenService:Create(object, info, goal)
		item:Play()
		table.insert(playing, item)
	end
	local function stopIntro()
		for _, item in playing do
			item:Cancel()
		end
		table.clear(playing)
		flash.BackgroundTransparency = 1
		for _, g in gatherRings do
			g.Visible = false
		end
		for _, b in bolts do
			b.Visible = false
		end
	end

	-- estado final (sem animação): usado no movimento reduzido
	local function settle()
		glowPop.Scale, titlePop.Scale, imagePop.Scale = 1, 1, 1
		image.Rotation = 0
		image.Size = UDim2.fromOffset(look.Form, look.Form)
		image.ImageTransparency = 0
		formName.Position = UDim2.fromOffset(W / 2, nameY)
		fadeText(title, 0)
		fadeText(formName, 0)
		skip.TextTransparency = 0.25
		for _, pop in rowPops do
			pop.Scale = 1
		end
		ring.Visible = false
		ring2.Visible = false
		evoPop.Scale = 1
		for _, spark in sparks do
			spark.Visible = false
		end
	end

	-- toca a entrada em etapas; os sons só tocam se a tela ainda for esta (`mine`)
	local function playIntro(mine: number, rowCount: number)
		local back, quad = Enum.EasingStyle.Back, Enum.EasingStyle.Quad
		local g, t, f, n, r, k = intro.Glow, intro.Title, intro.Form, intro.Name, intro.Rows, intro.Skip
		-- 1) vento se concentra: anéis (roxo, azul, branco) encolhem até o centro, um depois do outro
		shift = 0
		local o = intro.Gather
		local full = look.Image * 1.5
		for i, ringFrame in gatherRings do
			local line = gatherLines[i]
			ringFrame.Visible = true
			ringFrame.Size = UDim2.fromOffset(full, full)
			line.Transparency = 0.85
			local at = (i - 1) * o * 0.18
			tween(ringFrame, o * 0.8, quad, at, { Size = UDim2.fromOffset(look.Image * 0.12, look.Image * 0.12) })
			tween(line, o * 0.8, quad, at, { Transparency = 0 })
			task.delay(o, function()
				if mine == serial then
					ringFrame.Visible = false
				end
			end)
		end
		-- 2) clarão e a revelação (tudo abaixo começa depois da concentração)
		shift = o
		tween(flash, 0.07, quad, 0, { BackgroundTransparency = look.Flash })
		tween(flash, 0.4, quad, 0.07, { BackgroundTransparency = 1 })
		-- brilho abre atrás do tornado
		glowPop.Scale = 0
		tween(glowPop, g.Time, back, g.At, { Scale = 1 })
		-- título: começa grande e transparente e "bate" no tamanho certo
		titlePop.Scale = t.From
		fadeText(title, 1)
		tween(titlePop, t.Time, quad, t.At, { Scale = 1 })
		tween(title, t.Time * 0.6, quad, t.At, { TextTransparency = 0 })
		local titleStroke = title:FindFirstChildOfClass("UIStroke")
		if titleStroke then
			tween(titleStroke, t.Time * 0.6, quad, t.At, { Transparency = 0 })
		end
		task.delay(o + f.At, function() -- impacto: som junto com o aparecimento do tornado
			if mine == serial then
				Feedback.play("LevelUpSlam", { Gui = title, NoNumber = true })
			end
		end)
		-- tornado salta (overshoot) girando
		imagePop.Scale = 0
		image.Rotation = f.Spin
		tween(imagePop, f.Time, back, f.At, { Scale = 1 })
		tween(image, f.Time, back, f.At, { Rotation = 0 })
		-- "gira em 3D": largura abre de 0 até cheia (como virar de lado) e depois balança de leve, sem parar
		local wide, narrow = UDim2.fromOffset(look.Form, look.Form), UDim2.fromOffset(look.Form * 0.8, look.Form)
		image.Size = wide -- vem do fundo, do centro: cresce de 0 e aparece rápido
		image.ImageTransparency = 1
		tween(image, f.Time * 0.7, quad, f.At, { ImageTransparency = 0 })
		local sway = TweenService:Create(
			image,
			TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, f.At + f.Time + shift),
			{ Size = narrow }
		)
		sway:Play()
		table.insert(playing, sway)
		-- onda abre e some; faíscas voam para fora e somem
		ring.Visible = true
		ring.Size = UDim2.fromScale(0.35, 0.35)
		ringLine.Transparency = 0
		tween(ring, burst.Time, quad, burst.At, { Size = UDim2.fromScale(burst.Grow, burst.Grow) })
		tween(ringLine, burst.Time, quad, burst.At, { Transparency = 1 })
		ring2.Visible = true
		ring2.Size = UDim2.fromScale(0.35, 0.35)
		ringLine2.Transparency = 0
		tween(
			ring2,
			burst.Time * 1.2,
			quad,
			burst.At + 0.18,
			{ Size = UDim2.fromScale(burst.Grow * 1.3, burst.Grow * 1.3) }
		)
		tween(ringLine2, burst.Time * 1.2, quad, burst.At + 0.18, { Transparency = 1 })
		evoPop.Scale = 0 -- evolução (ícones) estoura logo depois do nome
		tween(evoPop, n.Time, back, n.At + 0.1, { Scale = 1 })
		for i, spark in sparks do
			local angle = (i / #sparks + math.random() * 0.06) * 2 * math.pi
			local reach = burst.Reach * (0.7 + math.random() * 0.3)
			spark.Visible = true
			spark.Position = UDim2.fromScale(0.5, 0.5)
			spark.Size = UDim2.fromOffset(burst.SparkSize, burst.SparkSize)
			spark.BackgroundTransparency = 0
			tween(spark, burst.Time, quad, burst.At, {
				Position = UDim2.new(0.5, math.cos(angle) * reach, 0.5, math.sin(angle) * reach),
				Size = UDim2.fromOffset(burst.SparkSize * 0.3, burst.SparkSize * 0.3),
				BackgroundTransparency = 1,
			})
		end
		-- nome sobe aparecendo
		formName.Position = UDim2.fromOffset(W / 2, nameY + n.Rise)
		fadeText(formName, 1)
		tween(formName, n.Time, quad, n.At, { Position = UDim2.fromOffset(W / 2, nameY), TextTransparency = 0 })
		local nameStroke = formName:FindFirstChildOfClass("UIStroke")
		if nameStroke then
			tween(nameStroke, n.Time, quad, n.At, { Transparency = 0 })
		end
		-- linhas estouram uma a uma, cada uma com som
		for i, pop in rowPops do
			local at = r.At + (i - 1) * r.Step
			pop.Scale = 0
			tween(pop, r.Time, back, at, { Scale = 1 })
			if i <= rowCount then
				counters[i].Value = rowStats[i].From -- parte do valor antigo e conta até o novo
				rowText(i, rowStats[i].From)
				tween(counters[i], look.Count, quad, at + r.Time, { Value = rowStats[i].To })
				-- impacto no fim da contagem: estufa e volta
				tween(pop, 0.1, quad, at + r.Time + look.Count, { Scale = 1.3 })
				tween(pop, 0.2, back, at + r.Time + look.Count + 0.1, { Scale = 1 })
			end
			if i <= rowCount then
				task.delay(o + at + r.Time + look.Count, function() -- som no fim da contagem (o impacto)
					if mine == serial then
						Feedback.play("LevelUpRow", { Gui = rowLabels[i], NoNumber = true, Pitch = 1 + (i - 1) * 0.12 })
					end
				end)
			end
		end
		-- "skip" por último, discreto
		skip.TextTransparency = 1
		tween(skip, k.Time, quad, k.At, { TextTransparency = 0.25 })
	end

	-- some (encolhendo rápido, sem overshoot) e invalida o que estava agendado; `id` velho não fecha uma tela mais nova
	local function close(id: number)
		if id ~= serial or not root.Visible then
			return
		end
		Track.send("Guide", "New tornado closed")
		restoreHud() -- o HUD volta já (também quando o jogador pula a tela)
		serial += 1
		local mine = serial
		stopIntro() -- pular no meio da entrada: para tudo onde está e sai a partir dali
		local out = TweenService:Create(
			scale,
			TweenInfo.new(look.Fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Scale = 0 }
		)
		exit = out
		out.Completed:Connect(function()
			if mine == serial then
				root.Visible = false
				spin:Pause()
				for _, orbit in orbits do
					orbit:Cancel()
				end
			end
		end)
		out:Play()
		-- cidade volta ao normal aos poucos (mais devagar que o bloco, que some rápido)
		local fade = TweenInfo.new(look.DimOut, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(dim, fade, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(blur, fade, { Size = 0 }):Play()
		task.delay(look.DimOut, function()
			if mine == serial then
				dim.Visible = false
				blur.Enabled = false
			end
		end)
	end
	local shownAt = 0 -- ignora o clique que já vinha sendo repetido quando a tela abriu
	UserInputService.InputBegan:Connect(function(input) -- clique/toque em qualquer parte da tela pula
		local kind = input.UserInputType
		if
			os.clock() - shownAt > 0.4
			and (
				kind == Enum.UserInputType.MouseButton1
				or kind == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.ButtonA
			)
		then
			close(serial)
		end
	end)
	-- morte ou rebirth no meio da tela: fecha e devolve o HUD na hora
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("Hp"):Connect(function()
		if ((player:GetAttribute("Hp") :: number?) or 1) <= 0 then
			close(serial)
			restoreHud()
		end
	end)
	player:GetAttributeChangedSignal("Rebirths"):Connect(function()
		close(serial)
		restoreHud()
	end)

	-- maior forma já vista (salva no servidor): lida AGORA, antes de qualquer subida desta sessão
	local seen = (Players.LocalPlayer:GetAttribute("FormBest") :: number?) or 0
	return function(from: number, to: number, rebirths: number)
		close(serial) -- a carta anterior sai para não ficar por cima do novo "LEVEL UP!"
		if Tornado.form(cfg, from) == Tornado.form(cfg, to) then
			return -- só aparece ao trocar de forma (ex.: Breeze -> Dust Devil), não a cada nível
		end
		if not LevelUp.isNew(seen, Tornado.form(cfg, to)) then
			return -- já viu esta forma (antes de um rebirth ou em outra sessão): nunca de novo
		end
		seen = Tornado.form(cfg, to)
		shownAt = os.clock()
		serial += 1
		local mine = serial
		hold()
		task.delay(HOLD_MAX, function() -- nunca deixa o jogador travado se a tela falhar
			if mine == serial then
				release()
			end
		end)
		task.defer(function()
			if mine ~= serial then
				return
			end
			stopIntro()
			if exit then
				exit:Cancel()
				exit = nil
			end
			local form = cfg.Forms[Tornado.form(cfg, to)]
			formName.Text = string.upper(form.Name)
			image.Image = UiConfig.FormIcons[form.Name] or ""
			local h, sat = Color3.fromRGB(form.Color[1], form.Color[2], form.Color[3]):ToHSV()
			local vivid = Color3.fromHSV(h, math.min(sat * 1.4, 1), 1) -- cor da forma, mais viva (como o aro do HUD)
			paint(vivid)
			ringLine.Color = vivid:Lerp(Color3.new(1, 1, 1), 0.5)
			ringLine2.Color = vivid
			evoFrom.Image = UiConfig.FormIcons[cfg.Forms[Tornado.form(cfg, from)].Name] or ""
			evoTo.Image = image.Image
			local rows = LevelUp.rows(cfg, function(level)
				return Pvp.maxHp(PvpConfig :: any, level)
			end, from, to, rebirths)
			table.clear(rowStats)
			local numbers: { [string]: { number } } = {
				DAMAGE = { Tornado.dps(cfg, from, rebirths), Tornado.dps(cfg, to, rebirths) },
				HP = { Pvp.maxHp(PvpConfig :: any, from), Pvp.maxHp(PvpConfig :: any, to) },
			}
			for i, label in rowLabels do
				local row = rows[i]
				label.Visible = row ~= nil
				label.Text = if row then `{row.Name}  {row.Text}` else ""
			end
			for i, row in rows do
				local pair = numbers[row.Name]
				if pair then
					rowStats[i] = { Name = row.Name, From = pair[1], To = pair[2] }
				end
			end
			local skipTop = rowsTop + #rows * (look.Row + look.Gap)
			skip.Position = UDim2.fromOffset(W / 2, skipTop)
			local H = skipTop + look.Skip
			root.Size = UDim2.fromOffset(W, H)

			hideHud()
			root.Visible = false -- fora das contas do lugar livre
			local area = gui.AbsoluteSize
			local origin = gui.AbsolutePosition
			local x, top, k = LevelUp.place(
				UiLayout.rect(origin.X, origin.Y, area.X, area.Y),
				blockedRects(root, false), -- o HUD fica escondido durante a tela: só os controles de toque limitam
				W,
				H,
				Style.compact(Style.hudScale(gui) * look.Scale, UiConfig.MinText / look.Skip),
				look.MinScale,
				UiConfig.Gap
			)
			root.Position = UDim2.fromOffset(x - origin.X + W * k / 2, top - origin.Y + H * k / 2)
			scale.Scale = k -- tamanho da tela fixo; quem pula são os filhos (UIScale "Pop")
			root.Visible = true
			dim.Visible, blur.Enabled = true, true
			if GuiService.ReducedMotionEnabled then
				dim.BackgroundTransparency, blur.Size = look.Dim, look.Blur / 2
			else
				local fade = TweenInfo.new(look.DimIn, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				TweenService:Create(dim, fade, { BackgroundTransparency = look.Dim }):Play()
				TweenService:Create(blur, fade, { Size = look.Blur }):Play()
			end
			spin:Play()
			for _, orbit in orbits do
				orbit:Play()
			end
			if not GuiService.ReducedMotionEnabled then
				task.spawn(function() -- um raio por vez, de tempos em tempos
					task.wait(intro.Gather + 0.5)
					while mine == serial and root.Visible do
						local b = bolts[math.random(#bolts)]
						b.Visible = true
						task.wait(0.09)
						b.Visible = false
						task.wait(0.3 + math.random() * 0.5)
					end
				end)
			end
			if GuiService.ReducedMotionEnabled then
				settle()
			else
				playIntro(mine, #rows)
			end
			task.delay(
				intro.Skip.At
					+ intro.Skip.Time
					+ look.Hold
					+ (if GuiService.ReducedMotionEnabled then 0 else intro.Gather),
				close,
				mine
			)
		end)
	end
end

return LevelUpScreen
