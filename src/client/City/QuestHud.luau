--!strict
-- QUESTS: medalha da tarefa, progresso e prêmio ("+N" + ícone de Scrap ou Gears). A linha inteira resgata.
-- A resposta do servidor libera o efeito de coleta. Recolher preserva o aviso.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WindConfig = require(Shared.Config.WindConfig)
local RetentionConfig = require(Shared.Config.RetentionConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Rewards = require(Shared.Logic.Rewards)

local Motion = require(script.Parent.Parent.Ui.Motion)
local Menu = require(script.Parent.Parent.Ui.Menu)
local NativeText = require(script.Parent.Parent.Ui.NativeText)
local Style = require(script.Parent.Parent.Ui.Style)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local HudFx = require(script.Parent.Parent.Ui.HudFx)
local ProgressBar = require(script.Parent.Parent.Ui.ProgressBar)
local RewardsData = require(script.Parent.Parent.Ui.RewardsData)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local Track = require(script.Parent.Parent.Track)
local RebirthGuide = require(script.Parent.RebirthGuide)

local look = UiConfig.QuestHud
local ROWS = RetentionConfig.GoalCount + RetentionConfig.ExtraGoalsMax
local WHITE = Color3.new(1, 1, 1)
local WAIT = Color3.fromRGB(170, 170, 170)

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local DONE, PRIZE = rgb(look.Done), rgb(look.Prize)
-- ícone de cada moeda de quest (mudou o símbolo da moeda: muda aqui, na carteira e no voo juntos)
local COIN = { Scrap = WindConfig.Art.ScrapIcon, Gears = WindConfig.Art.GearIcon }
-- linha da carteira (WindClient: Coin1 = Scrap, Coin2 = Gears) para onde as moedas voam
local WALLET_LINE = { Scrap = "Coin1", Gears = "Coin2" }

local QuestHud = {}

local localPlayer = Players.LocalPlayer

-- texto com contorno fino (os textos daqui são pequenos)
local function text(parent: Instance, name: string, size: number, color: Color3): TextLabel
	local label = Style.heavy(name, "", size)
	label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	label.Size = UDim2.fromOffset(0, size + 2)
	label.TextColor3 = color
	label.ZIndex = 4
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = if size >= look.Title then 2.8 else 1.85
	end
	label.Parent = parent
	return label
end

-- traço reto de (x1,y1) a (x2,y2): usado para desenhar a marca de ok (sem emoji/fonte)
local function stroke(parent: Instance, x1: number, y1: number, x2: number, y2: number, width: number, color: Color3)
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = color
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
	bar.Size = UDim2.fromOffset(math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + width / 2, width)
	bar.Rotation = math.deg(math.atan2(y2 - y1, x2 - x1))
	bar.ZIndex = 5
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = bar
	local line = Instance.new("UIStroke")
	line.Color = Color3.new(0, 0, 0)
	line.Thickness = 1
	line.Parent = bar
	bar.Parent = parent
end

local function rounded(parent: Instance, width: number, height: number, color: Color3, radius: number): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromOffset(width, height)
	frame.BackgroundColor3 = color
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function outline(frame: Frame, color: Color3)
	local edge = Instance.new("UIStroke")
	edge.Color = color
	edge.Parent = frame
end

-- Cabecalho com o icone de missoes, ou o pergaminho local sem upload.
local function header(box: Frame)
	local strip = Style.block("Header", "orange", UDim2.fromOffset(look.W, look.HeaderH + 4), 2, look.HeaderGap)
	strip.Parent = box
	local title = text(strip, "Title", look.Title, WHITE)
	title.Text = "QUESTS"
	title.AutomaticSize = Enum.AutomaticSize.X
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.new(0.5, look.Scroll / 3, 0.5, -2)
	local size = look.Scroll
	local imageId = look.HeaderIcon
	if imageId and imageId ~= "" then
		local icon = Menu.icon(strip, imageId, 0, 0, size)
		icon.Name = "Scroll"
		icon.Position = UDim2.new(0.5, -look.Title * 2.55, 0.5, -2)
		icon.ZIndex = 3
		return
	end
	-- Fallback quando a arte ainda nao estiver configurada.
	local ink = Color3.new(0, 0, 0)
	local paper = rounded(strip, size * 0.76, size * 0.85, rgb(look.HeaderPaper), size / 8)
	paper.Name = "Scroll"
	paper.AnchorPoint = Vector2.new(0.5, 0.5)
	paper.Position = UDim2.new(0.5, -look.Title * 2.55, 0.5, -2)
	paper.Rotation = -9
	paper.ZIndex = 3
	outline(paper, ink)
	for _, v in { 0, 1 } do
		local roll = rounded(paper, size * 0.95, size / 5, rgb(look.HeaderPaper), size / 8)
		roll.AnchorPoint = Vector2.new(0.5, 0.5)
		roll.Position = UDim2.fromScale(0.5, v)
		outline(roll, ink)
	end
	stroke(paper, size * 0.19, size * 0.42, size * 0.32, size * 0.55, 1, ink)
	stroke(paper, size * 0.32, size * 0.55, size * 0.56, size * 0.28, 1, ink)
	local seal = rounded(paper, size / 3, size / 3, rgb(look.HeaderSeal), size)
	seal.Position = UDim2.fromScale(0.72, 0.65)
	seal.ZIndex = 6
	outline(seal, ink)
end

local function shine(track: Frame): Tween
	local glint = rounded(track, 0, 0, WHITE, look.Bar / 2)
	glint.Size = UDim2.fromScale(1, 1)
	glint.ZIndex = 3
	local glow = Instance.new("UIGradient")
	glow.Rotation = UiConfig.Motion.GleamAngle
	glow.Offset = Vector2.new(-1, 0)
	glow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 1),
		NumberSequenceKeypoint.new(0.5, 0.42),
		NumberSequenceKeypoint.new(0.62, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	glow.Parent = glint
	return TweenService:Create(
		glow,
		TweenInfo.new(look.ShineTime, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, look.ShineDelay),
		{ Offset = Vector2.new(1, 0) }
	)
end

type Row = {
	Button: TextButton,
	Pop: UIScale,
	Name: TextLabel,
	Icon: ImageLabel,
	Prize: TextLabel,
	Coin: ImageLabel, -- ícone da moeda do prêmio (Scrap ou Gears), à direita do "+N"
	Check: Frame,
	Bar: ProgressBar.Bar,
	Sweep: Tween,
	Pulse: Tween,
	ClaimScale: UIScale,
	Animating: boolean,
	Gleam: Frame,
	Content: Frame,
	Last: number,
	SourceText: string,
	Divider: Frame,
	BarText: TextLabel,
	Index: number,
	Done: boolean,
	Full: string,
}

function QuestHud.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "QuestHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- abaixo da janela OBJECTS (WindClient, 2)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local innerW = look.W - look.Pad * 2
	local pitch = look.Row + look.Gap

	-- Panel = seta + caixa, encostado na direita; recolher = desliza a caixa para fora e deixa só a seta
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.BackgroundTransparency = 1
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Size = UDim2.fromOffset(look.W, 0)
	panel.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = panel

	local box = Style.block("Box", "navy", UDim2.fromOffset(look.W, 0), 1, look.HeaderGap, false)
	box.Parent = panel
	header(box)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Missions"
	list.Position = UDim2.fromOffset(0, look.Head)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 0
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ZIndex = 3
	list.Parent = box
	local barW = innerW - look.Inset
	local rowsToShow = RetentionConfig.GoalCount

	local rows: { Row } = {}
	local collected = false -- já coletou uma quest nesta sessão: a seta não ensina mais
	local listShown = 0 -- segundos (os.clock) em que a lista aberta foi apresentada
	local pending: { [number]: boolean } = {} -- índice do servidor -> CLAIM enviado, esperando a resposta
	local burst: (row: Row, full: string, currency: string) -> ()

	for i = 1, ROWS do
		-- a linha inteira é o botão (toque = Row + Gap, sem cobrir a vizinha)
		local button = Instance.new("TextButton")
		button.Name = "Quest" .. i
		button.Text = ""
		button.AutoButtonColor = false
		button.BackgroundTransparency = 1
		button.Position = UDim2.fromOffset(look.Pad, (i - 1) * pitch)
		button.Size = UDim2.fromOffset(innerW, pitch)
		button.ZIndex = 3
		button.Visible = false
		button.Parent = list
		-- conteúdo num filho (o pop mexe no UIScale dele, não no tamanho)
		local content = Instance.new("Frame")
		content.BackgroundTransparency = 1
		content.Size = UDim2.fromOffset(innerW, look.Row)
		content.AnchorPoint = Vector2.new(0.5, 0.5)
		content.Position = UDim2.fromScale(0.5, 0.5)
		local divider = rounded(button, innerW, 1, rgb(look.Divider), 0)
		divider.Position = UDim2.new(0, 0, 1, -1)
		content.Parent = button
		local pop = Instance.new("UIScale")
		pop.Parent = content

		local name = text(content, "Name", look.Name, WHITE)
		name.Position = UDim2.fromOffset(look.Inset, 0)
		name.TextXAlignment = Enum.TextXAlignment.Left
		-- coluna do prêmio = RewardW + 2 LabelInset, à direita: "+N" e o ícone da moeda.
		-- O nome termina PrizeGap antes da coluna (antes o fim do nome e o "+N" podiam se cruzar).
		local column = look.RewardW + UiConfig.LabelInset * 2
		Menu.fitText(name, barW - column - look.PrizeGap)
		name.TextScaled = true -- TextWrapped=false pode desligar a escala no Roblox
		local kindIcon = Menu.icon(content, "", look.Icon / 2, look.Row / 2, look.Icon)
		kindIcon.Name = "KindIcon"
		HudFx.idle(kindIcon)
		local prizeHeight = look.Row - look.Bar
		local coin = Menu.icon(content, COIN.Scrap, innerW - look.PrizeIcon / 2, prizeHeight / 2, look.PrizeIcon)
		coin.Name = "Coin"
		coin.ZIndex = 4
		local prize = text(content, "Prize", look.PrizeText, PRIZE)
		prize.AnchorPoint = Vector2.new(1, 0)
		prize.Position = UDim2.fromOffset(innerW - look.PrizeIcon - look.PrizeGap, 0)
		prize.TextXAlignment = Enum.TextXAlignment.Right
		prize.Size = UDim2.fromOffset(column - look.PrizeIcon - look.PrizeGap, prizeHeight)

		local bar =
			ProgressBar.new(content, look.Inset, look.Row - look.Bar, barW, look.Bar, ProgressBar.color("Quest"), 2)
		local gleam = Menu.frame(bar.Root, 0, 0, barW, look.Bar)
		gleam.Visible = false
		local sweep = shine(gleam)
		local barText = text(bar.Root, "Count", look.BarText, WHITE)
		barText.AnchorPoint = Vector2.new(0.5, 0.5)
		barText.Position = UDim2.fromScale(0.5, 0.5)
		barText.AutomaticSize = Enum.AutomaticSize.X
		barText.ZIndex = 6
		local claimScale = Instance.new("UIScale")
		claimScale.Parent = barText
		local pulse = TweenService:Create(
			claimScale,
			TweenInfo.new(look.PulseTime, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = look.Pulse }
		)
		local s = look.Check
		local check = Menu.frame(barText, -s - UiConfig.LabelInset, 0, s, s)
		check.Name = "Check"
		check.AnchorPoint = Vector2.new(0, 0.5)
		check.Position = UDim2.new(0, -s - UiConfig.LabelInset, 0.5, 0)
		check.Visible = false
		stroke(check, s * 0.12, s * 0.55, s * 0.4, s * 0.85, 2, WHITE)
		stroke(check, s * 0.4, s * 0.85, s * 0.92, s * 0.15, 2, WHITE)

		local row: Row = {
			Button = button,
			Pop = pop,
			Name = name,
			Icon = kindIcon,
			Prize = prize,
			Coin = coin,
			Check = check,
			Bar = bar,
			Sweep = sweep,
			Pulse = pulse,
			ClaimScale = claimScale,
			Animating = false,
			Gleam = gleam,
			Content = content,
			Last = -1,
			SourceText = "",
			Divider = divider,
			BarText = barText,
			Index = i,
			Done = false,
			Full = "",
		}
		rows[i] = row
		button.Activated:Connect(function()
			if not row.Done or pending[row.Index] then
				return
			end
			pending[row.Index] = true
			row.Pop.Scale = if GuiService.ReducedMotionEnabled then 1 else 0.94 -- apertada/cinza até o servidor responder (efeito só se ele aceitar)
			row.BarText.TextColor3 = WAIT
			local full = row.Full
			RewardsData.claim("Goal", row.Index, function(info)
				collected = true
				-- moeda que o servidor pagou de fato (Gears na resposta = Gears; senão Scrap)
				burst(row, full, if type(info) == "table" and (info.Gears or 0) > 0 then "Gears" else "Scrap")
			end)
		end)
	end

	-- recolher: aberto = botão escuro com ">" dentro da faixa do título; recolhido = aba laranja com "<" e o ícone das
	-- quests. Toque estendido (Hit) por um botão invisível maior
	local arrow = Menu.frame(panel, 0, 0, look.Arrow, look.Arrow)
	arrow.Name = "Toggle"
	arrow.ZIndex = 7
	local tab = Hud.block(arrow, "Tab", "orange", 0, 0, look.Tab, look.HeaderH, 10, 1)
	for _, d in tab:GetDescendants() do
		if d.Name == "Halftone" then -- na aba pequena os pontinhos pareciam "..."
			d:Destroy()
		end
	end
	local tabIcon = Menu.icon(arrow, look.HeaderIcon, look.Tab * 0.64, look.HeaderH / 2, look.HeaderH - 5)
	tabIcon.ZIndex = 8
	local back = rounded(arrow, look.Arrow, look.Arrow, Color3.fromRGB(20, 22, 40), 8)
	outline(back, Color3.new(0, 0, 0))
	local arrowText = text(arrow, "Arrow", look.Title, WHITE)
	arrowText.AnchorPoint = Vector2.new(0.5, 0.5)
	arrowText.Size = UDim2.fromOffset(look.Arrow, look.Arrow)
	arrowText.ZIndex = 8
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.AnchorPoint = Vector2.new(0.5, 0.5)
	hit.Position = UDim2.fromScale(0.5, 0.5)
	hit.ZIndex = 9
	hit.Selectable = true
	hit.Parent = arrow

	-- celular: abre recolhido (só a aba com a setinha); o jogador abre/fecha e o estado vale até sair do jogo
	local collapsed = UserInputService.TouchEnabled
	local slide: Tween? = nil
	local badge = rounded(arrow, look.ScrapSize, look.ScrapSize, rgb(look.HeaderSeal), look.ScrapSize)
	badge.Name = "ClaimReady"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.fromScale(0.96, 0.08)
	badge.ZIndex = 9
	outline(badge, Color3.new(0, 0, 0))
	local alert = text(badge, "Alert", look.BarText, WHITE)
	alert.Text = "!"
	alert.Size = UDim2.fromScale(1, 1)
	alert.ZIndex = 10
	local function syncEffects()
		local ready = false
		for _, row in rows do
			local done = row.Done and row.Button.Visible
			ready = ready or done
			local y = row.Button.AbsolutePosition.Y - list.AbsolutePosition.Y
			local play = done
				and gui.Enabled
				and panel.Visible
				and not collapsed
				and not GuiService.ReducedMotionEnabled
				and y + row.Button.AbsoluteSize.Y > 0
				and y < list.AbsoluteSize.Y
			if play ~= row.Animating then
				row.Animating = play
				row.Gleam.Visible = play
				if play then
					row.Sweep:Play()
					row.Pulse:Play()
				else
					row.Sweep:Cancel()
					row.Pulse:Cancel()
					row.ClaimScale.Scale = 1
				end
			end
		end
		badge.Visible = collapsed and ready
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(syncEffects)
	gui:GetPropertyChangedSignal("Enabled"):Connect(syncEffects)
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(syncEffects)
	local function applyCollapse(animate: boolean)
		tab.Visible = collapsed
		tabIcon.Visible, back.Visible = collapsed, not collapsed
		arrowText.Text = if collapsed then "<" else ">"
		local w, h = if collapsed then look.Tab else look.Arrow, if collapsed then look.HeaderH else look.Arrow
		arrow.Size = UDim2.fromOffset(w, h)
		-- aberto: na altura do título (faixa HeaderH + 4, texto 2 px acima do meio)
		arrow.Position = UDim2.fromOffset(
			look.W - w - (if collapsed then 4 else look.ArrowPad),
			if collapsed then 0 else (look.HeaderH - h) / 2 - 1 -- a faixa tem sombra embaixo
		)
		arrowText.Position = UDim2.fromScale(if collapsed then 0.2 else 0.5, 0.48)
		hit.Size = UDim2.fromOffset(math.max(w, look.Hit), look.Hit)
		local dest = UDim2.fromOffset(if collapsed then look.W + 16 else 0, 0)
		panel.Size = if collapsed then UDim2.fromOffset(look.W, look.HeaderH) else box.Size
		syncEffects()
		if slide then
			slide:Cancel()
		end
		box.Visible = true
		if not animate or GuiService.ReducedMotionEnabled then
			box.Position = dest
			box.Visible = not collapsed
			return
		end
		local info = TweenInfo.new(
			look.Slide,
			Enum.EasingStyle.Quad,
			if collapsed then Enum.EasingDirection.In else Enum.EasingDirection.Out
		)
		local tween = TweenService:Create(box, info, { Position = dest })
		tween.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and collapsed then
				box.Visible = false
			end
		end)
		slide = tween
		tween:Play()
	end
	hit.Activated:Connect(function()
		if not gui.Enabled or not panel.Visible then
			return
		end
		collapsed = not collapsed
		if not collapsed then
			localPlayer:SetAttribute("TutorialQuestsOpened", true)
			Track.send("Guide", "Opened QUESTS")
		end
		applyCollapse(true)
	end)

	-- estouro do CLAIM: peças criadas uma vez e reaproveitadas (px reais da tela, fora do UIScale)
	local fx = Instance.new("Frame")
	fx.Name = "Fx"
	fx.BackgroundTransparency = 1
	fx.Size = UDim2.fromOffset(0, 0) -- tamanho 0: quem desvia do HUD (StarterHud, NEW LEVEL) não vê uma tela cheia
	fx.ZIndex = 20
	fx.Parent = gui
	local rise = text(fx, "Rise", 16, PRIZE)
	rise.AnchorPoint = Vector2.new(0.5, 0.5)
	rise.AutomaticSize = Enum.AutomaticSize.X
	rise.ZIndex = 21
	rise.Visible = false
	local riseStroke = rise:FindFirstChildOfClass("UIStroke")
	local sparks: { Frame } = {}
	for i = 1, look.Burst do
		local spark = Instance.new("Frame")
		spark.BorderSizePixel = 0
		spark.BackgroundColor3 = if i % 2 == 0 then DONE else PRIZE
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Size = UDim2.fromOffset(7, 7)
		spark.Rotation = 45
		spark.ZIndex = 20
		spark.Visible = false
		spark.Parent = fx
		sparks[i] = spark
	end
	-- A carteira ainda pode estar bloqueada no primeiro rebirth.
	local chips: { ImageLabel } = {}
	for i = 1, look.Chips do
		local chip = Menu.icon(fx, COIN.Scrap, 0, 0, look.ChipSize)
		chip.ZIndex = 21
		chip.ImageTransparency = 1
		chips[i] = chip
	end
	local function fly(center: Vector2, currency: string)
		local screen = playerGui:FindFirstChild("WindObjects")
		local wallet = screen and screen:FindFirstChild("Currencies")
		local line = wallet and wallet:FindFirstChild(WALLET_LINE[currency] or "Coin1")
		local coin = line and line:FindFirstChild("Icon")
		if
			not (
				screen
				and screen:IsA("ScreenGui")
				and screen.Enabled
				and line
				and line:IsA("Frame")
				and line.Visible
				and coin
				and coin:IsA("ImageLabel")
			)
		then
			return
		end
		local dest = coin.AbsolutePosition + coin.AbsoluteSize / 2 - gui.AbsolutePosition
		for i, chip in chips do
			chip.Image = COIN[currency] or COIN.Scrap
			chip.Position = UDim2.fromOffset(center.X, center.Y)
			chip.ImageTransparency = 0
			local tween = TweenService:Create(
				chip,
				TweenInfo.new(
					look.Flight,
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.InOut,
					0,
					false,
					(i - 1) * look.FlightStep
				),
				{ Position = UDim2.fromOffset(dest.X, dest.Y) }
			)
			tween.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed then
					chip.ImageTransparency = 1
				end
			end)
			tween:Play()
		end
	end
	local serial = 0
	burst = function(row: Row, full: string, currency: string)
		serial += 1
		local mine = serial
		local center = row.Button.AbsolutePosition + row.Button.AbsoluteSize / 2 - gui.AbsolutePosition
		local reduced = GuiService.ReducedMotionEnabled
		rise.Text = full
		rise.Position = UDim2.fromOffset(center.X, center.Y)
		rise.TextTransparency = 0
		if riseStroke then
			riseStroke.Transparency = 0
		end
		rise.Visible = true
		local out = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.25)
		local goal: { [string]: any } = { TextTransparency = 1 }
		if not reduced then
			goal.Position = UDim2.fromOffset(center.X, center.Y - look.Rise)
		end
		TweenService:Create(rise, out, goal):Play()
		if riseStroke then
			TweenService:Create(riseStroke, out, { Transparency = 1 }):Play()
		end
		task.delay(0.96, function()
			if mine == serial then
				rise.Visible = false
			end
		end)
		if reduced then
			return
		end
		fly(center, currency)
		row.Pop.Scale = UiConfig.Motion.Hover
		TweenService:Create(row.Pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local reach = row.Button.AbsoluteSize.X * 0.45
		for i, spark in sparks do
			local angle = (i / #sparks) * math.pi * 2
			spark.Position = UDim2.fromOffset(center.X, center.Y)
			spark.BackgroundTransparency = 0
			spark.Visible = true
			TweenService:Create(spark, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(
					center.X + math.cos(angle) * reach,
					center.Y + math.sin(angle) * reach * 0.6
				),
				BackgroundTransparency = 1,
			}):Play()
		end
		task.delay(0.42, function()
			if mine == serial then
				for _, spark in sparks do
					spark.Visible = false
				end
			end
		end)
	end

	-- lugar: encostado na direita, embaixo do painel de XP se ele ocupar a faixa da direita
	local function place()
		local touch = UserInputService.TouchEnabled
		local floor = if touch then look.TouchMin else look.MinScale * look.PcK
		local full = math.clamp(
			Style.hudScale(gui) / look.Ref * (if touch then look.TouchK else look.PcK),
			floor,
			math.max(floor, gui.AbsoluteSize.X * 0.34 / look.W)
		)
		fit.Scale = Style.compact(full, UiConfig.MinText / look.Name)
		local origin = gui.AbsolutePosition
		local top = if UserInputService.TouchEnabled then look.TouchTop else look.PcTop * Style.hudScale(gui)
		local band = gui.AbsoluteSize.X - panel.Size.X.Offset * fit.Scale - 8
		for _, path in
			{ { "TornadoHud", "XpBar" }, { "MenuButtons", "Grid", "RewardsSlot" }, { "TornadoHud", "XpBar", "Evolve" } }
		do
			local screen = playerGui:FindFirstChild(path[1])
			local item = screen and screen:FindFirstChild(path[2])
			if item and path[3] then
				item = item:FindFirstChild(path[3])
			end
			if
				item
				and item:IsA("GuiObject")
				and screen
				and screen:IsA("ScreenGui")
				and screen.Enabled
				and item.Visible
			then
				if item.AbsolutePosition.X + item.AbsoluteSize.X - origin.X > band then
					top = math.max(top, item.AbsolutePosition.Y + item.AbsoluteSize.Y - origin.Y + 8)
				end
			end
		end
		panel.Position = UDim2.new(1, if UserInputService.TouchEnabled then -4 else -10, 0, top)
	end

	local function refresh()
		-- esconde pelo Visible (não pelo Enabled: o Menu.focus liga/desliga as ScreenGuis)
		-- quantas linhas cabem acima dos botões do PvpHud (skill/ataque/vida) que ficam na faixa do painel: nunca sobrepor
		local room = rowsToShow
		local pvp = playerGui:FindFirstChild("PvpHud")
		local left = panel.AbsolutePosition.X
		for _, item in if pvp and pvp:IsA("ScreenGui") and pvp.Enabled then pvp:GetChildren() else {} do
			if item:IsA("GuiObject") and item.Visible and item.AbsolutePosition.X + item.AbsoluteSize.X > left then
				local free = item.AbsolutePosition.Y - 8 - panel.AbsolutePosition.Y
				if free > 0 then
					local fits = math.floor((free / fit.Scale - look.Head - look.Pad + look.Gap) / pitch)
					room = math.clamp(math.min(room, fits), 0, ROWS)
				end
			end
		end
		local goals = {}
		for _, goal in RewardsData.snapshot().Goals do
			if not goal.Claimed and #goals < ROWS then
				table.insert(goals, goal)
			end
		end
		local shown = math.min(room, #goals)
		-- só depois do 1º rebirth (atributo Rebirths, o mesmo que o resto do HUD lê); antes disso não ocupa espaço
		local reborn = ((localPlayer:GetAttribute("Rebirths") :: number?) or 0) >= 1
		panel.Visible = reborn and shown > 0 and localPlayer:GetAttribute(RewardsConfig.TutorialFlag) ~= true
		local height = look.Head + shown * pitch + look.Pad - look.Gap
		list.Size = UDim2.fromOffset(look.W, shown * pitch)
		list.CanvasSize = UDim2.fromOffset(0, #goals * pitch)
		list.ScrollBarThickness = if #goals > shown then look.Gap / 2 else 0
		list.ScrollingEnabled = #goals > shown
		box.Size = UDim2.fromOffset(look.W, height)
		panel.Size = if collapsed then UDim2.fromOffset(look.W, look.HeaderH) else box.Size
		local animate = gui.Enabled and panel.Visible and not collapsed and not GuiService.ReducedMotionEnabled
		for i, row in rows do
			local goal = goals[i]
			row.Button.Visible = goal ~= nil
			if not goal then
				row.Last = -1
				row.Done = false
				continue
			end
			local done = Rewards.goalDone(goal)
			local replaced = row.SourceText ~= goal.Text or row.Index ~= goal.Index or goal.Progress < row.Last
			local gained = not replaced and row.Last >= 0 and goal.Progress > row.Last
			local changed = replaced or row.Last ~= goal.Progress or row.Done ~= done
			-- no 1º rebirth, até a primeira coleta, quem avisa é a seta (RebirthGuide.quests)
			local guided = not collected and localPlayer:GetAttribute("Rebirths") == WindConfig.UnlockRebirths
			if done and not row.Done and gained and collapsed and not guided and panel.Visible then
				InterfaceController.toast("QUEST DONE! OPEN QUESTS TO COLLECT", nil, true)
			end
			row.Index = goal.Index
			row.Done = done
			row.Full = goal.Prize
			row.Divider.Visible = i < #goals
			row.SourceText = goal.Text
			if goal.Kind == "Destroy" or goal.Kind == "Props" then
				NativeText.set(
					row.Name,
					if goal.Kind == "Destroy" then "quest_destroy_buildings" else "quest_smash_props",
					{ count = goal.Target },
					goal.Text
				)
			else
				NativeText.plain(row.Name, goal.Text)
			end
			local iconId = (look.Icons :: any)[goal.Kind or ""] or ""
			row.Icon.Image = iconId
			row.Icon.Visible = iconId ~= ""
			row.Prize.Text = goal.Short
			row.Coin.Image = COIN[goal.Currency] or COIN.Scrap
			row.Check.Visible = done
			if changed then
				local progressText = if done
					then "CLAIM"
					else Rewards.goalProgress(goal.Kind, goal.Progress, goal.Target)
				if not done and goal.Kind == "Minutes" then
					NativeText.set(
						row.BarText,
						"quest_minutes",
						{ count = math.floor(math.clamp(goal.Progress, 0, goal.Target)) },
						progressText
					)
				else
					NativeText.plain(row.BarText, progressText)
				end
				row.BarText.Position =
					UDim2.new(0.5, if done then (look.Check + UiConfig.LabelInset) / 2 else 0, 0.5, 0)
				local pct = math.clamp(goal.Progress / goal.Target, 0, 1)
				local moving = animate and gained
				row.Bar.Set(
					pct,
					nil,
					ProgressBar.color(if done then "QuestDone" else "Quest"),
					if moving then look.FillTime else nil
				)
				if moving then
					Motion.pop(row.Icon)
				end
				if animate and replaced and row.Last >= 0 then
					row.Content.Position = UDim2.new(0.5, look.EnterX, 0.5, 0)
					TweenService:Create(
						row.Content,
						TweenInfo.new(look.EnterTime, Enum.EasingStyle.Quad),
						{ Position = UDim2.fromScale(0.5, 0.5) }
					):Play()
				end
				row.Last = goal.Progress
			end
			if not pending[goal.Index] then
				row.BarText.TextColor3 = WHITE
				if row.Pop.Scale < 1 then
					row.Pop.Scale = 1
				end
			end
		end
		syncEffects()
	end

	-- próximo passo das quests, para a seta do RebirthGuide: abrir, ver a lista e coletar a primeira
	RebirthGuide.quests = function(): (string?, GuiObject?)
		if collected or not panel.Visible or localPlayer:GetAttribute("Rebirths") ~= WindConfig.UnlockRebirths then
			return nil, nil
		end
		for _, row in rows do
			if row.Done and row.Button.Visible then
				if collapsed then
					return "QuestReady", hit
				end
				return if pending[row.Index] then nil else "Collect", row.Button
			end
		end
		if collapsed then
			return if listShown == 0 then "Quests" else nil, hit
		end
		if listShown == 0 then
			listShown = os.clock()
		end
		return if os.clock() - listShown < TutorialConfig.After.QuestListSeconds then "QuestList" else nil, box
	end

	Style.onResize(gui, function()
		place()
		refresh()
	end)
	applyCollapse(false)
	place()
	refresh()
	RewardsData.onChanged(function()
		table.clear(pending) -- o servidor respondeu (a quest pega já foi trocada ou o claim falhou)
		refresh()
	end)
	localPlayer:GetAttributeChangedSignal(RewardsConfig.TutorialFlag):Connect(refresh)
	local priorRebirth = localPlayer:GetAttribute("Rebirths") :: number?
	localPlayer:GetAttributeChangedSignal("Rebirths"):Connect(function()
		local rebirth = localPlayer:GetAttribute("Rebirths") :: number?
		if
			priorRebirth ~= nil
			and rebirth ~= nil
			and priorRebirth < WindConfig.UnlockRebirths
			and rebirth >= WindConfig.UnlockRebirths
			and localPlayer:GetAttribute("InMatch") == true
			and localPlayer:GetAttribute("TutorialQuestsOpened") ~= true
		then
			collapsed = true -- no 1º desbloqueio, deixa a seta abrir a lista também no PC
			applyCollapse(false)
		end
		priorRebirth = rebirth
		refresh()
	end)
	task.spawn(function()
		while gui.Parent do
			place()
			refresh()
			task.wait(1)
		end
	end)
end

return QuestHud
