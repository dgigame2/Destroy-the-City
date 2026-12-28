--!strict
-- QUESTS e TOP: dois botões no canto de cima à direita. PC: uma barra por quest embaixo deles (o botão QUESTS esconde e
-- mostra). Celular: QUESTS abre uma janela com as mesmas quests. A linha inteira resgata; a resposta do servidor libera o
-- efeito de coleta. TOP abre Ui/TopMenu.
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
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Rewards = require(Shared.Logic.Rewards)

local Motion = require(script.Parent.Parent.Ui.Motion)
local Menu = require(script.Parent.Parent.Ui.Menu)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local NativeText = require(script.Parent.Parent.Ui.NativeText)
local Style = require(script.Parent.Parent.Ui.Style)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local ProgressBar = require(script.Parent.Parent.Ui.ProgressBar)
local Pulse = require(script.Parent.Parent.Ui.Pulse)
local RewardsData = require(script.Parent.Parent.Ui.RewardsData)
local TopMenu = require(script.Parent.Parent.Ui.TopMenu)
local WindowFx = require(script.Parent.Parent.Ui.WindowFx)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local RebirthGuide = require(script.Parent.RebirthGuide)

local look = UiConfig.QuestHud
local cell = UiConfig.LowPoly
local big = look.Window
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

local function shine(track: Frame): Tween
	local glint = Instance.new("Frame")
	glint.BorderSizePixel = 0
	glint.BackgroundColor3 = WHITE
	glint.Size = UDim2.fromScale(1, 1)
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = glint
	glint.Parent = track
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
	Icon: ImageLabel,
	Prize: TextLabel,
	Coin: ImageLabel, -- ícone da moeda do prêmio (Scrap ou Gears), à direita do "+N"
	Bar: ProgressBar.Bar,
	Gleam: Frame,
	Sweep: Tween,
	Pulse: Pulse.Pulse,
	PulseScale: UIScale,
	Claim: TextLabel, -- o texto CLAIM (cinza enquanto o servidor não responde)
	Write: (goal: RewardsData.Goal, done: boolean) -> (),
	Animating: boolean,
	Last: number,
	SourceText: string,
	Index: number,
	Done: boolean,
	Full: string,
}

-- Partes comuns da barra do PC e do cartão do celular: botão com pop, brilho e pulso de CLAIM.
local function makeRow(parent: Instance, x: number, y: number, w: number, h: number): (TextButton, Frame, UIScale)
	local button = Instance.new("TextButton")
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Position = UDim2.fromOffset(x, y)
	button.Size = UDim2.fromOffset(w, h)
	button.ZIndex = 3
	button.Visible = false
	button.Parent = parent
	-- conteúdo num filho (o pop mexe no UIScale dele, não no tamanho do toque)
	local content = Menu.frame(button, w / 2, h / 2, w, h)
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	local pop = Instance.new("UIScale")
	pop.Parent = content
	return button, content, pop
end

local function finishRow(
	button: TextButton,
	pop: UIScale,
	icon: ImageLabel,
	prize: TextLabel,
	coin: ImageLabel,
	bar: ProgressBar.Bar,
	claim: TextLabel,
	pulseOn: GuiObject,
	write: (goal: RewardsData.Goal, done: boolean) -> ()
): Row
	prize.TextColor3 = PRIZE
	coin.ZIndex = 5
	local gleam = Menu.frame(bar.Root, 0, 0, bar.Root.Size.X.Offset, bar.Root.Size.Y.Offset)
	gleam.Visible = false
	local pulseScale = Instance.new("UIScale")
	pulseScale.Parent = pulseOn
	return {
		Button = button,
		Pop = pop,
		Icon = icon,
		Prize = prize,
		Coin = coin,
		Bar = bar,
		Gleam = gleam,
		Sweep = shine(gleam),
		Pulse = Pulse.new(pulseScale, look.Pulse, look.PulseTime),
		PulseScale = pulseScale,
		Claim = claim,
		Write = write,
		Animating = false,
		Last = -1,
		SourceText = "",
		Index = 0,
		Done = false,
		Full = "",
	}
end

-- PC: a barra É a linha. Nome e progresso dentro dela, prêmio à direita; pronta = verde e CLAIM.
local function slimRow(parent: Instance, i: number): Row
	local button, content, pop = makeRow(parent, 0, (i - 1) * (look.Row + look.Gap), look.W, look.Row)
	local x = look.Icon * 0.45
	local bar = ProgressBar.new(content, x, 0, look.W - x, look.Row, ProgressBar.color("Quest"), 2)
	local icon = Menu.icon(content, "", look.Icon / 2, look.Row / 2, look.Icon)
	icon.ZIndex = 6
	local coinX = look.W - look.CoinPad - look.Coin / 2
	local coin = Menu.icon(content, COIN.Scrap, coinX, look.Row / 2, look.Coin)
	local prizeRight = coinX - look.Coin / 2 - 3
	local prize =
		Hud.caption(content, "Prize", "", prizeRight - look.PrizeW / 2, look.Row / 2, look.PrizeW, look.Name, 2)
	prize.TextXAlignment = Enum.TextXAlignment.Right
	prize.ZIndex = 5
	local nameX = look.Icon + 4
	local nameW = prizeRight - look.PrizeW - 4 - nameX
	local name = Hud.caption(content, "Name", "", nameX + nameW / 2, look.Row / 2, nameW, look.Name, 2.4)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.ZIndex = 5
	return finishRow(button, pop, icon, prize, coin, bar, name, name, function(goal, done)
		local short = (look.Short :: any)[goal.Kind or ""] or string.upper(goal.Text)
		NativeText.plain(
			name,
			if done then "CLAIM" else Rewards.goalShort(short, goal.Kind, goal.Progress, goal.Target)
		)
	end)
end

-- Celular: cartão da janela QUESTS, com o nome inteiro, a barra, o prêmio e o botão CLAIM (ou quanto falta).
local function bigRow(parent: Instance, i: number, w: number): Row
	local button, content, pop = makeRow(parent, 0, (i - 1) * (big.Row + big.Gap), w, big.Row)
	local tile = Menu.block(content, "windowSettingsTile", 0, 0, w, big.Row, 16)
	WindowFx.card(tile, i)
	local mid = Menu.mid(big.Row)
	local icon = Menu.icon(content, "", big.BarX / 2 + 2, mid, big.Icon)
	icon.ZIndex = 5
	local name = Menu.label(content, big.BarX, mid - 21, "", big.Name, "l")
	name.TextXAlignment = Enum.TextXAlignment.Left
	Menu.scaleText(name, big.BarW, 28)
	name.ZIndex = 5
	local bar = ProgressBar.new(content, big.BarX, mid + 2, big.BarW, big.Bar, ProgressBar.color("Quest"), 4)
	local prize = Menu.label(content, big.PrizeX - 4, mid, "", 20)
	prize.AnchorPoint = Vector2.new(1, 0.5)
	prize.ZIndex = 5
	local coin = Menu.icon(content, COIN.Scrap, big.PrizeX + big.Coin / 2, mid, big.Coin)
	local claimX = w - big.ClaimW - 14
	local face = Menu.block(content, "green", claimX, mid - big.ClaimH / 2, big.ClaimW, big.ClaimH, 14)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromOffset(claimX + big.ClaimW / 2, mid)
	face.ZIndex = 5
	local claim = Menu.label(face, big.ClaimW / 2, Menu.mid(big.ClaimH), "CLAIM", 18)
	local left = Menu.label(content, claimX + big.ClaimW / 2, mid, "", 15)
	left.TextColor3 = WAIT
	left.ZIndex = 5
	return finishRow(button, pop, icon, prize, coin, bar, claim, face, function(goal, done)
		if goal.Kind == "Destroy" or goal.Kind == "Props" then
			NativeText.set(
				name,
				if goal.Kind == "Destroy" then "quest_destroy_buildings" else "quest_smash_props",
				{ count = goal.Target },
				string.upper(goal.Text)
			)
		else
			NativeText.plain(name, string.upper(goal.Text))
		end
		NativeText.plain(bar.Label, Rewards.goalProgress(goal.Kind, goal.Progress, goal.Target))
		face.Visible, left.Visible = done, not done
		local rest = math.ceil(goal.Target - goal.Progress)
		left.Text = if goal.Kind == "Minutes"
			then `{rest} MIN LEFT`
			elseif goal.Kind == "XpBar" then `{100 - math.floor(goal.Progress / goal.Target * 100)}% LEFT`
			else `{rest} LEFT`
	end)
end

function QuestHud.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "QuestHud"
	gui.ClipToDeviceSafeArea = false -- celular: acompanha a barra de XP até a borda
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- abaixo da janela OBJECTS (WindClient, 2)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	local touch = UserInputService.TouchEnabled

	-- Panel = os dois botões (e a lista do PC), encostado na direita. O tamanho dele é o que os vizinhos desviam.
	local pitch = look.Row + look.Gap
	local pair = cell.GridStep + cell.Cell
	local panelW = if touch then pair else look.W
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.BackgroundTransparency = 1
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Size = UDim2.fromOffset(panelW, cell.Cell)
	panel.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = panel

	local listShown = 0 -- segundos (os.clock) em que a lista aberta foi apresentada
	local collected = false -- já coletou uma quest nesta sessão: a seta não ensina mais
	local collapsed = false -- PC: lista escondida
	local pending: { [number]: boolean } = {} -- índice do servidor -> CLAIM enviado, esperando a resposta
	local burst: (row: Row, full: string, currency: string) -> ()
	local refresh: () -> ()

	local topWindow = TopMenu.build()
	local questWindow: Menu.Window? = if touch
		then Menu.window("QUESTS", look.HeaderIcon, {}, big.W, big.H, "orange")
		else nil

	local function isOpen(): boolean
		return if questWindow then questWindow.IsOpen() else not collapsed
	end

	local function button(
		theme: string,
		icon: string,
		text: string,
		x: number,
		order: number,
		activate: () -> ()
	): TextButton
		local hit = Hud.button(panel, theme, x, 0, cell.Cell, cell.Radius, activate)
		MenuFx.mark(hit, icon)
		MenuFx.wire(hit, Hud.shortcut(hit, icon, text), text, order)
		return hit
	end
	local hit = button("quests", look.HeaderIcon, "QUESTS", panelW - pair, 5, function()
		if not isOpen() then
			localPlayer:SetAttribute("TutorialQuestsOpened", true)
			listShown = if listShown == 0 then os.clock() else listShown -- abriu sozinho: a seta não pede de novo
		end
		if questWindow then
			MenuFx.later(questWindow.Open)
		else
			collapsed = not collapsed
			refresh()
		end
	end)
	hit.Name = "Toggle" -- KillFeed mede a largura livre por este nome
	local topButton = button("top", MonetizationConfig.Icons.Crown, "TOP", panelW - cell.Cell, 6, function()
		MenuFx.later(topWindow.Open)
	end)
	topButton.Name = "Top"

	local list: ScrollingFrame
	if questWindow then
		local pad = 32
		list = Menu.scrollList(questWindow.Root, pad, big.W - pad * 2, 0)
		list.Position = UDim2.fromOffset(pad, 96)
		list.Size = UDim2.fromOffset(big.W - pad * 2, big.H - 96 - 28)
	else
		list = Menu.scrollList(panel, 0, look.W, 0)
		list.Position = UDim2.fromOffset(0, cell.Cell + look.Gap)
		list.ScrollBarThickness = 0
	end
	list.Name = "Box"

	local rows: { Row } = {}
	for i = 1, ROWS do
		local row = if questWindow then bigRow(list, i, big.W - 64) else slimRow(list, i)
		row.Button.Name = "Quest" .. i
		rows[i] = row
		row.Button.Activated:Connect(function()
			if not row.Done or pending[row.Index] then
				return
			end
			pending[row.Index] = true
			row.Pop.Scale = if GuiService.ReducedMotionEnabled then 1 else 0.94 -- apertada/cinza até o servidor responder (efeito só se ele aceitar)
			row.Claim.TextColor3 = WAIT
			local full = row.Full
			RewardsData.claim("Goal", row.Index, function(info)
				collected = true
				-- moeda que o servidor pagou de fato (Gears na resposta = Gears; senão Scrap)
				burst(row, full, if type(info) == "table" and (info.Gears or 0) > 0 then "Gears" else "Scrap")
			end)
		end)
	end

	local function syncEffects()
		local ready = 0
		for _, row in rows do
			local done = row.Done and row.Button.Visible
			ready += if done then 1 else 0
			local y = row.Button.AbsolutePosition.Y - list.AbsolutePosition.Y
			local play = done
				and isOpen()
				and (questWindow ~= nil or (gui.Enabled and panel.Visible))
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
					row.PulseScale.Scale = 1
				end
			end
		end
		-- com a lista do PC à vista a barra verde já avisa
		MenuFx.badge(hit, "count", if questWindow or collapsed then ready else 0)
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(syncEffects)
	gui:GetPropertyChangedSignal("Enabled"):Connect(syncEffects)
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(syncEffects)

	-- estouro do CLAIM: peças criadas uma vez e reaproveitadas (px reais da tela, fora do UIScale)
	-- tela própria, acima da janela QUESTS do celular (UiConfig.MenuFocus.Keep)
	local fxGui = Instance.new("ScreenGui")
	fxGui.Name = "QuestFx"
	fxGui.ResetOnSpawn = false
	fxGui.DisplayOrder = 30
	fxGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	fxGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	fxGui.Parent = playerGui
	local fx = Instance.new("Frame")
	fx.Name = "Fx"
	fx.BackgroundTransparency = 1
	fx.Size = UDim2.fromOffset(0, 0)
	fx.ZIndex = 20
	fx.Parent = fxGui
	local rise = Style.heavy("Rise", "", 22)
	rise.TextColor3 = PRIZE
	rise.Size = UDim2.fromOffset(0, 24)
	rise.Parent = fx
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
		local dest = coin.AbsolutePosition + coin.AbsoluteSize / 2 - fxGui.AbsolutePosition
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
		local center = row.Button.AbsolutePosition + row.Button.AbsoluteSize / 2 - fxGui.AbsolutePosition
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
		-- mesma escala dos botões do menu da esquerda (MenuController)
		local menu = playerGui:FindFirstChild("MenuButtons")
		local grid = menu and menu:FindFirstChild("Grid")
		local menuScale = grid and grid:FindFirstChildOfClass("UIScale")
		fit.Scale = if menuScale then menuScale.Scale else Style.hudScale(gui)
		local origin = gui.AbsolutePosition
		local top = if touch then look.TouchTop else look.Top * Style.hudScale(gui)
		if touch and gui.AbsoluteSize.X > gui.AbsoluteSize.Y then -- deitado: na altura da barra de XP
			local hud = playerGui:FindFirstChild("TornadoHud")
			local bar = hud and hud:FindFirstChild("XpBar")
			if bar and bar:IsA("GuiObject") and bar.AbsoluteSize.X > 0 then
				top = bar.AbsolutePosition.Y - origin.Y
			end
		end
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
		panel.Position = UDim2.new(1, -(if touch then look.TouchRight else look.Right), 0, top)
	end

	refresh = function()
		-- esconde pelo Visible (não pelo Enabled: o Menu.focus liga/desliga as ScreenGuis)
		local goals = {}
		for _, goal in RewardsData.snapshot().Goals do
			if not goal.Claimed and #goals < ROWS then
				table.insert(goals, goal)
			end
		end
		-- só depois do 1º rebirth (atributo Rebirths, o mesmo que o resto do HUD lê); antes disso não ocupa espaço
		local reborn = ((localPlayer:GetAttribute("Rebirths") :: number?) or 0) >= 1
		panel.Visible = reborn and localPlayer:GetAttribute(RewardsConfig.TutorialFlag) ~= true
		hit.Visible = #goals > 0
		if questWindow then
			list.CanvasSize = UDim2.fromOffset(0, #goals * (big.Row + big.Gap) - big.Gap)
		else
			-- quantas linhas cabem acima dos botões do PvpHud (skill/ataque/vida) que ficam na faixa do painel
			local room = #goals
			local pvp = playerGui:FindFirstChild("PvpHud")
			local left = panel.AbsolutePosition.X
			for _, item in if pvp and pvp:IsA("ScreenGui") and pvp.Enabled then pvp:GetChildren() else {} do
				if item:IsA("GuiObject") and item.Visible and item.AbsolutePosition.X + item.AbsoluteSize.X > left then
					local free = item.AbsolutePosition.Y - 8 - panel.AbsolutePosition.Y
					if free > 0 then
						room = math.clamp(math.floor((free / fit.Scale - cell.Cell) / pitch), 0, room)
					end
				end
			end
			list.Visible = not collapsed and room > 0
			list.Size = UDim2.fromOffset(look.W, room * pitch - look.Gap)
			list.CanvasSize = UDim2.fromOffset(0, #goals * pitch - look.Gap)
			list.ScrollBarThickness = if #goals > room then 4 else 0
			panel.Size = UDim2.fromOffset(panelW, cell.Cell + (if list.Visible then room * pitch else 0))
		end
		local animate = isOpen() and not GuiService.ReducedMotionEnabled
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
			if done and not row.Done and gained and not isOpen() and not guided and panel.Visible then
				InterfaceController.toast("QUEST DONE! OPEN QUESTS TO COLLECT", nil, true)
			end
			row.Index = goal.Index
			row.Done = done
			row.Full = goal.Prize
			row.SourceText = goal.Text
			local iconId = (look.Icons :: any)[goal.Kind or ""] or ""
			row.Icon.Image = iconId
			row.Icon.Visible = iconId ~= ""
			row.Prize.Text = goal.Short
			row.Coin.Image = COIN[goal.Currency] or COIN.Scrap
			if changed then
				row.Write(goal, done)
				local moving = animate and gained
				row.Bar.Set(
					math.clamp(goal.Progress / goal.Target, 0, 1),
					nil,
					ProgressBar.color(if done then "QuestDone" else "Quest"),
					if moving then look.FillTime else nil
				)
				if moving then
					Motion.pop(row.Icon)
				end
				row.Last = goal.Progress
			end
			if not pending[goal.Index] then
				row.Claim.TextColor3 = WHITE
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
		local open = isOpen()
		for _, row in rows do
			if row.Done and row.Button.Visible then
				if not open then
					return "QuestReady", hit
				end
				return if pending[row.Index] then nil else "Collect", row.Button
			end
		end
		if not open then
			return if listShown == 0 then "Quests" else nil, hit
		end
		if listShown == 0 then
			listShown = os.clock()
		end
		return if os.clock() - listShown < TutorialConfig.After.QuestListSeconds then "QuestList" else nil, list
	end

	if questWindow then
		questWindow.OnOpen = refresh
	end
	Style.onResize(gui, function()
		place()
		refresh()
	end)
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
