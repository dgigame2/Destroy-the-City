--!strict
-- NEW TORNADO UNLOCKED!: tela cheia ao chegar numa forma pela 1ª vez.
-- 1) carga: a forma antiga gira cada vez mais rápido no centro, com anéis de vento e destroços fechando nela;
-- 2) clarão: a nova nasce no lugar (EvolveStage, 3D), com ondas e faíscas, e o título bate;
-- 3) o palco desliza para a esquerda e entram o nome e os cartões: DAMAGE, HP, SKILL (antiga -> nova) e PULL.
-- Vem antes da animação de evolução na cidade: o tornado espera a tela fechar (TornadoClient + LevelUpFx).
-- 1º toque durante a animação = mostra tudo pronto; o seguinte fecha. Movimento reduzido: já aparece pronta.
-- Tempos e tamanhos em UiConfig.LevelUp; contas em Logic/LevelUp.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local PvpConfig = require(Shared.Config.PvpConfig)
local SkillConfig = require(Shared.Config.SkillConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local LevelUp = require(Shared.Logic.LevelUp)
local Pvp = require(Shared.Logic.Pvp)
local Skills = require(Shared.Logic.Skills)
local Tornado = require(Shared.Logic.Tornado)

local Feedback = require(script.Parent.Parent.Feedback)
local OfferFx = require(script.Parent.Parent.Ui.OfferFx)
local Style = require(script.Parent.Parent.Ui.Style)
local EvolveStage = require(script.Parent.EvolveStage)

local cfg = TornadoConfig :: Tornado.Config
local look = UiConfig.LevelUp
local intro = look.Intro
local WHITE = Color3.new(1, 1, 1)
local YELLOW = Color3.fromRGB(255, 228, 90)
local GREEN = Color3.fromRGB(150, 255, 120)
local GREY = Color3.fromRGB(176, 190, 214)
local CENTER = Vector2.new(0.5, 0.5)
local HOLD_MAX = 14 -- s: nunca deixa o jogador travado se a tela falhar

local LevelUpScreen = {}

local function box(parent: Instance, name: string, z: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end

local function round(parent: Instance, radius: UDim)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
end

-- UIScale de "pop" num filho (o UIScale do bloco é só o tamanho da tela; nunca dois no mesmo objeto)
local function popScale(object: GuiObject): UIScale
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = object
	return pop
end

-- Texto com contorno que cabe na caixa.
local function words(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	left: boolean?
): TextLabel
	local label = Style.heavy("Text", "", h)
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
	label.TextScaled = true
	label.TextColor3 = color
	label.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	label.ZIndex = 34
	label.Parent = parent
	return label
end

local function picture(parent: Instance, id: string, x: number, y: number, side: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Image = id
	image.ScaleType = Enum.ScaleType.Fit
	image.Position = UDim2.fromOffset(x, y)
	image.Size = UDim2.fromOffset(side, side)
	image.ZIndex = 34
	image.Parent = parent
	return image
end

type Card = { Frame: Frame, Pop: UIScale, Edge: UIStroke }
local function card(parent: Instance, x: number, y: number, w: number, h: number): Card
	local frame = box(parent, "Card", 33)
	frame.AnchorPoint = CENTER
	frame.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = Color3.fromRGB(14, 24, 46)
	frame.BackgroundTransparency = 0.12
	round(frame, UDim.new(0, 16))
	local edge = Instance.new("UIStroke")
	edge.Thickness = 3
	edge.Parent = frame
	return { Frame = frame, Pop = popScale(frame), Edge = edge }
end

local function vividOf(form: any): Color3
	local h, sat = Color3.fromRGB(form.Color[1], form.Color[2], form.Color[3]):ToHSV()
	return Color3.fromHSV(h, math.min(sat * 1.4, 1), 1) -- cor da forma, mais viva (como o aro do HUD)
end

local function gainText(list: { LevelUp.Gain }): string
	local parts = {}
	for _, item in list do
		table.insert(parts, `<font color="#FFFFFF">{item.Name}</font> {item.Text}`)
	end
	return table.concat(parts, "   ")
end

-- Monta o bloco (escondido) dentro de `gui` e devolve show(de, para, rebirths).
function LevelUpScreen.new(gui: ScreenGui): (number, number, number) -> ()
	local W, side = look.W, look.StageSide
	local root = Instance.new("TextButton")
	root.Name = "LevelUp"
	root.Text = ""
	root.AutoButtonColor = false
	root.Selectable = false
	root.BackgroundTransparency = 1
	root.AnchorPoint = CENTER
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(W, look.H)
	root.ZIndex = 30
	root.Visible = false
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = root

	-- gui própria sem recuo nenhum: cobre a tela toda, inclusive a faixa dos botões do Roblox
	local function fullScreen(name: string, order: number, color: Color3): Frame
		local screen = Instance.new("ScreenGui")
		screen.Name = name
		screen.DisplayOrder = order
		screen.ResetOnSpawn = false
		screen.ScreenInsets = Enum.ScreenInsets.None
		screen.Parent = gui.Parent
		local frame = box(screen, name, 1)
		frame.BackgroundColor3 = color
		frame.Size = UDim2.fromScale(1, 1)
		return frame
	end
	local dim = fullScreen("LevelUpShade", 0, Color3.fromRGB(6, 8, 22))
	dim.Visible = false
	local flash = fullScreen("LevelUpFlashGui", 2, WHITE)
	local blur = Instance.new("BlurEffect")
	blur.Name = "LevelUpBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting

	-- ===== palco
	local stageY = look.Title + side / 2
	local middle, leftSide = UDim2.fromOffset(W / 2, stageY), UDim2.fromOffset(side / 2, stageY)
	local holder = box(root, "Stage", 30)
	holder.AnchorPoint = CENTER
	holder.Size = UDim2.fromOffset(side, side)
	local rays = box(holder, "Rays", 30)
	rays.AnchorPoint = CENTER
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(1.7, 1.7)
	local raysPop = popScale(rays)
	local rayBars: { Frame } = {}
	for i = 1, look.Rays do
		local bar = box(rays, "Ray", 30)
		bar.AnchorPoint = CENTER
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.new(0, if i % 2 == 0 then 22 else 44, 1, 0)
		bar.Rotation = (i - 1) * 180 / look.Rays
		bar.BackgroundTransparency = 0
		local fade = Instance.new("UIGradient") -- some nas pontas: raio que nasce do centro
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = bar
		rayBars[i] = bar
	end
	local spin = TweenService:Create(
		rays,
		TweenInfo.new(look.SpinSeconds, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
		{ Rotation = 360 }
	)
	-- brilho macio: discos quase transparentes, um dentro do outro
	local halo = box(holder, "Halo", 30)
	halo.AnchorPoint = CENTER
	halo.Position = UDim2.fromScale(0.5, 0.5)
	halo.Size = UDim2.fromScale(1, 1)
	local discs: { Frame } = {}
	for i = 1, look.Discs do
		local disc = box(halo, "Disc", 30)
		disc.AnchorPoint = CENTER
		disc.Position = UDim2.fromScale(0.5, 0.5)
		disc.Size = UDim2.fromScale(1 - (i - 1) / look.Discs, 1 - (i - 1) / look.Discs)
		disc.BackgroundTransparency = 0.94
		round(disc, UDim.new(0.5, 0))
		discs[i] = disc
	end
	local haloPop = popScale(halo)
	local function ring(name: string, z: number): (Frame, UIStroke)
		local frame = box(holder, name, z)
		frame.AnchorPoint = CENTER
		frame.Position = UDim2.fromScale(0.5, 0.5)
		frame.Visible = false
		round(frame, UDim.new(0.5, 0))
		local line = Instance.new("UIStroke")
		line.Thickness = 6
		line.Parent = frame
		return frame, line
	end
	local gather: { { Frame: Frame, Line: UIStroke } } = {}
	for i = 1, look.Rings do
		local frame, line = ring("Gather", 33)
		gather[i] = { Frame = frame, Line = line }
	end
	local waves: { { Frame: Frame, Line: UIStroke } } = {}
	for i = 1, 2 do
		local frame, line = ring("Wave", 31)
		waves[i] = { Frame = frame, Line = line }
	end
	local actor = box(holder, "Actor", 32) -- modelo 3D ou, sem ele, a imagem da forma
	actor.AnchorPoint = CENTER
	actor.Position = UDim2.fromScale(0.5, 0.5)
	actor.Size = UDim2.fromScale(1, 1)
	local actorPop = popScale(actor)
	local stage = EvolveStage.new(actor, side, 32)
	local image = picture(actor, "", 0, 0, side)
	image.ZIndex = 32
	local sparks: { Frame } = {}
	for i = 1, look.Sparks do
		local spark = box(holder, "Spark", 33)
		spark.AnchorPoint = CENTER
		spark.Rotation = 45
		spark.Visible = false
		sparks[i] = spark
	end
	OfferFx.twinkle(holder, {
		Vector2.new(0.1, 0.24),
		Vector2.new(0.9, 0.18),
		Vector2.new(0.05, 0.66),
		Vector2.new(0.95, 0.6),
		Vector2.new(0.74, 0.95),
	}, 33)

	-- ===== textos e cartões
	local title = words(root, W / 2, look.Title / 2, W, look.Title, YELLOW)
	title.AnchorPoint = CENTER
	local titlePop = popScale(title)
	local x, w, gap = look.ColumnX, look.ColumnW, look.Gap
	local y = look.Title + (side - (look.Name + look.StatH + look.SkillH + look.PullH + 3 * gap)) / 2
	local formName = words(root, x + w / 2, y + look.Name / 2, w, look.Name, WHITE)
	formName.AnchorPoint = CENTER
	local namePop = popScale(formName)
	y += look.Name + gap
	local half = (w - gap) / 2
	local cards: { Card } = {}
	local statValues: { TextLabel } = {}
	for i, stat in { { "DAMAGE", UiConfig.BuffHud.Icons.Build }, { "HP", UiConfig.HudArt.Heart } } do
		local c = card(root, x + (i - 1) * (half + gap), y, half, look.StatH)
		picture(c.Frame, stat[2], 12, look.StatH / 2 - 27, 54)
		words(c.Frame, 76, 12, half - 88, 26, WHITE, true).Text = stat[1]
		statValues[i] = words(c.Frame, 76, 44, half - 88, 34, GREEN, true)
		cards[i] = c
	end
	y += look.StatH + gap
	local skillCard = card(root, x, y, w, look.SkillH)
	picture(skillCard.Frame, UiConfig.HudArt.SkillIcon, 14, 16, 76)
	local oldSkill = words(skillCard.Frame, 104, 12, w - 120, 22, GREY, true)
	local newSkill = words(skillCard.Frame, 104, 38, w - 120, 42, WHITE, true)
	local skillInfo = words(skillCard.Frame, 16, 98, w - 32, 24, WHITE, true)
	local skillGain = words(skillCard.Frame, 16, 134, w - 32, 27, GREEN, true)
	cards[3] = skillCard
	y += look.SkillH + gap
	local pullCard = card(root, x, y, w, look.PullH)
	picture(pullCard.Frame, MonetizationConfig.Icons.Blast, 14, look.PullH / 2 - 32, 64)
	words(pullCard.Frame, 92, 12, w - 108, 28, WHITE, true).Text = "PULL"
	local pullGain = words(pullCard.Frame, 92, 48, w - 108, 27, GREEN, true)
	cards[4] = pullCard
	skillGain.RichText, pullGain.RichText = true, true
	local skip = words(root, 0, look.H - look.Skip, W, look.Skip, WHITE)
	skip.Text = if UserInputService.TouchEnabled then "TAP TO CONTINUE" else "CLICK TO CONTINUE"

	-- DAMAGE/HP contando até o valor novo: um NumberValue por cartão (um Tween só), texto refeito a cada mudança
	local stats: { LevelUp.Row } = {}
	local counters: { NumberValue } = {}
	local function statText(i: number, value: number)
		local stat = stats[i]
		if stat then
			statValues[i].Text = `{LevelUp.format(stat.From)} → {LevelUp.format(value)}`
		end
	end
	for i = 1, #statValues do
		local counter = Instance.new("NumberValue")
		counter.Parent = root
		counter.Changed:Connect(function(value)
			statText(i, value)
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

	local serial = 0
	local exit: Tween? = nil -- saída em curso (uma tela nova a cancela)
	local playing: { Tween } = {}
	local timers: { thread } = {}
	local ready = false -- tudo já está na tela: o próximo toque fecha
	local shownAt = 0
	local colorBefore, colorAfter = WHITE, WHITE
	local imageBefore, imageAfter = "", ""

	-- passe FAST EVOLVE: a entrada inteira na metade do tempo
	local function pace(): number
		return if Players.LocalPlayer:GetAttribute("FastEvolve") then TornadoConfig.Evolve.Fast.Scale else 1
	end
	local function tween(
		object: Instance,
		seconds: number,
		at: number,
		goal: { [string]: any },
		style: Enum.EasingStyle?
	)
		local info = TweenInfo.new(
			seconds * pace(),
			style or Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out,
			0,
			false,
			math.max(at, 0) * pace()
		)
		local item = TweenService:Create(object, info, goal)
		item:Play()
		table.insert(playing, item)
	end
	local function later(at: number, run: () -> ())
		table.insert(timers, task.delay(at * pace(), run))
	end
	local function stopIntro()
		for _, item in playing do
			item:Cancel()
		end
		table.clear(playing)
		for _, timer in timers do
			if coroutine.status(timer) == "suspended" then
				task.cancel(timer)
			end
		end
		table.clear(timers)
		flash.BackgroundTransparency = 1
		for _, list in { gather, waves } do
			for _, item in list do
				item.Frame.Visible = false
			end
		end
		for _, spark in sparks do
			spark.Visible = false
		end
	end
	local function paint(color: Color3)
		for _, disc in discs do
			disc.BackgroundColor3 = color
		end
		for i, bar in rayBars do
			bar.BackgroundColor3 = if i % 2 == 0 then color:Lerp(WHITE, 0.45) else color
		end
	end

	-- estado final, sem animação (movimento reduzido ou 1º toque)
	local function settle()
		stopIntro()
		stage.Finish()
		paint(colorAfter)
		image.Image = imageAfter
		title.Text = "NEW TORNADO UNLOCKED!"
		holder.Position = leftSide
		raysPop.Scale, haloPop.Scale, actorPop.Scale, titlePop.Scale, namePop.Scale = 1, 1.25, 1, 1, 1
		for _, c in cards do
			c.Pop.Scale = 1
		end
		for i, stat in stats do
			counters[i].Value = stat.To
			statText(i, stat.To)
		end
		skip.Visible = true
		ready = true
	end

	local function playIntro()
		local back = Enum.EasingStyle.Back
		local charge = look.Stage.Charge
		-- 1) carga
		title.Text = "EVOLVING..."
		image.Image = imageBefore
		paint(colorBefore)
		holder.Position = middle
		raysPop.Scale, haloPop.Scale, actorPop.Scale = 0, 0.5, 0.7
		titlePop.Scale, namePop.Scale = 0.6, 0
		skip.Visible = false
		for _, c in cards do
			c.Pop.Scale = 0
		end
		tween(actorPop, 0.3, 0, { Scale = 1 }, back)
		tween(titlePop, charge, 0, { Scale = 0.8 })
		tween(haloPop, charge, 0, { Scale = 1.1 })
		for i, item in gather do
			local at = 0.15 + (i - 1) * charge / (#gather + 1)
			item.Line.Color = if i % 2 == 0 then WHITE else colorAfter
			item.Line.Transparency = 1
			item.Frame.Size = UDim2.fromScale(1.5, 1.5)
			item.Frame.Visible = true
			tween(item.Frame, charge - at, at, { Size = UDim2.fromScale(0.05, 0.05) })
			tween(item.Line, (charge - at) * 0.6, at, { Transparency = 0.1 })
		end
		Feedback.play("EvolveCharge", { NoNumber = true })
		-- 2) clarão: tudo que depende da forma nova troca aqui
		later(charge, function()
			paint(colorAfter)
			image.Image = imageAfter
			title.Text = "NEW TORNADO UNLOCKED!"
			flash.BackgroundTransparency = look.Flash
			titlePop.Scale = 2.2
			actorPop.Scale = 1.18
			for _, item in gather do
				item.Frame.Visible = false
			end
			tween(flash, 0.45, 0, { BackgroundTransparency = 1 })
			tween(titlePop, 0.24, intro.Title, { Scale = 1 })
			tween(actorPop, 0.5, 0, { Scale = 1 })
			tween(raysPop, 0.5, 0, { Scale = 1 }, back)
			tween(haloPop, 0.4, 0, { Scale = 1.25 }, back)
			for i, item in waves do
				local at = (i - 1) * 0.16
				item.Line.Color = if i == 1 then WHITE else colorAfter
				item.Line.Transparency = 0
				item.Frame.Size = UDim2.fromScale(0.2, 0.2)
				item.Frame.Visible = true
				tween(item.Frame, 0.7, at, { Size = UDim2.fromScale(1.7 + i * 0.3, 1.7 + i * 0.3) })
				tween(item.Line, 0.7, at, { Transparency = 1 })
			end
			for i, spark in sparks do
				local angle = (i / #sparks + math.random() * 0.05) * 2 * math.pi
				local reach = side * (0.45 + math.random() * 0.35)
				local size = 12 + math.random() * 14
				spark.BackgroundColor3 = if i % 3 == 0 then WHITE elseif i % 3 == 1 then colorAfter else YELLOW
				spark.BackgroundTransparency = 0
				spark.Position = UDim2.fromScale(0.5, 0.5)
				spark.Size = UDim2.fromOffset(size, size)
				spark.Visible = true
				tween(spark, 0.6 + math.random() * 0.4, 0, {
					Position = UDim2.new(0.5, math.cos(angle) * reach, 0.5, math.sin(angle) * reach),
					Size = UDim2.new(),
					BackgroundTransparency = 1,
				})
			end
			Feedback.play("LevelUpSlam", { Gui = title, NoNumber = true })
			-- 3) o palco abre espaço; nome e cartões entram um a um
			tween(holder, 0.45, intro.Slide, { Position = leftSide })
			tween(namePop, 0.3, intro.Slide + 0.15, { Scale = 1 }, back)
			for i, c in cards do
				local at = intro.Cards + (i - 1) * intro.Step
				tween(c.Pop, 0.3, at, { Scale = 1 }, back)
				later(at, function()
					Feedback.play("LevelUpRow", { Gui = c.Frame, NoNumber = true, Pitch = 1 + (i - 1) * 0.1 })
				end)
			end
			for i, stat in stats do
				counters[i].Value = stat.From
				statText(i, stat.From)
				tween(counters[i], look.Count, intro.Cards + (i - 1) * intro.Step + 0.25, { Value = stat.To })
			end
			later(intro.Skip, function()
				skip.Visible = true
				ready = true
			end)
		end)
	end

	-- some (encolhendo rápido) e invalida o que estava agendado; `id` velho não fecha uma tela mais nova
	local function close(id: number)
		if id ~= serial or not root.Visible then
			return
		end
		restoreHud() -- o HUD volta já (também quando o jogador pula a tela)
		serial += 1
		local mine = serial
		stopIntro()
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
				stage.Clear()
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
	UserInputService.InputBegan:Connect(function(input) -- em qualquer parte da tela
		local kind = input.UserInputType
		if
			root.Visible
			and os.clock() - shownAt > 0.4 -- ignora o clique que já vinha sendo repetido
			and (
				kind == Enum.UserInputType.MouseButton1
				or kind == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.ButtonA
			)
		then
			if ready then
				close(serial)
			else
				settle()
				shownAt = os.clock()
			end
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

	local function fit()
		local area = gui.AbsoluteSize
		scale.Scale = math.min(area.X * look.FitW / W, area.Y * look.FitH / look.H, look.MaxScale)
	end

	-- maior forma já vista na vida (salva no servidor): o 1º valor que o save trouxer. O HUD monta antes de o save chegar;
	-- ler 0 aqui fazia toda forma parecer nova depois de um rebirth (30/12)
	local seen = player:GetAttribute("FormBest") :: number?
	if seen == nil then
		player:GetAttributeChangedSignal("FormBest"):Once(function()
			seen = player:GetAttribute("FormBest") :: number?
		end)
	end
	return function(from: number, to: number, rebirths: number)
		close(serial) -- a carta anterior sai para não ficar por cima do novo "LEVEL UP!"
		local formBefore, formAfter = Tornado.form(cfg, from), Tornado.form(cfg, to)
		if formBefore == formAfter then
			return -- só aparece ao trocar de forma (ex.: Breeze -> Dust Devil), não a cada nível
		end
		if seen == nil or not LevelUp.isNew(seen, formAfter) then
			return -- já viu esta forma (antes de um rebirth ou em outra sessão): nunca de novo
		end
		seen = formAfter
		shownAt = os.clock()
		serial += 1
		local mine = serial
		hold()
		task.delay(HOLD_MAX, function()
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
			local old, new = cfg.Forms[formBefore], cfg.Forms[formAfter]
			colorBefore, colorAfter = vividOf(old), vividOf(new)
			imageBefore, imageAfter = UiConfig.FormIcons[old.Name] or "", UiConfig.FormIcons[new.Name] or ""
			formName.Text, formName.TextColor3 = string.upper(new.Name), colorAfter:Lerp(WHITE, 0.25)
			stats = LevelUp.rows(cfg, function(level)
				return Pvp.maxHp(PvpConfig :: any, level)
			end, from, to, rebirths)
			local _, skillBefore = Skills.forForm(SkillConfig, formBefore)
			local _, skillAfter = Skills.forForm(SkillConfig, formAfter)
			oldSkill.Text = `{string.upper(skillBefore.Name)} →`
			newSkill.Text, newSkill.TextColor3 = string.upper(skillAfter.Name), formName.TextColor3
			skillInfo.Text = skillAfter.Info
			skillGain.Text = gainText(LevelUp.skillGains(cfg, SkillConfig :: any, from, to, rebirths))
			pullGain.Text = gainText(LevelUp.pullGains(cfg, PvpConfig.Burst, from, to, rebirths))
			for _, c in cards do
				c.Edge.Color = colorAfter
			end
			local function use3d(on: boolean)
				stage.Frame.Visible, image.Visible = on, not on
			end
			use3d(stage.Load(old.Name, new.Name, colorAfter, function()
				use3d(false)
			end))

			hideHud()
			fit()
			root.Visible = true
			ready = false
			dim.Visible, blur.Enabled = true, true
			local still = GuiService.ReducedMotionEnabled
			if still then
				dim.BackgroundTransparency, blur.Size = look.Dim, look.Blur / 2
			else
				local fade = TweenInfo.new(look.DimIn, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				TweenService:Create(dim, fade, { BackgroundTransparency = look.Dim }):Play()
				TweenService:Create(blur, fade, { Size = look.Blur }):Play()
				spin:Play()
			end
			stage.Play(still)
			if still then
				settle()
			else
				playIntro()
			end
			task.delay((if still then 0 else look.Stage.Charge + intro.Skip) * pace() + look.Hold, close, mine)
		end)
	end
end

return LevelUpScreen
