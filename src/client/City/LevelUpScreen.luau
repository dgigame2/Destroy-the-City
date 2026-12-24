--!strict
-- "NEW LEVEL!" ao subir de nível: só texto (com contorno) e a imagem da forma, sem fundo, no centro da tela.
-- De cima para baixo: NEW LEVEL!, nome da forma, imagem da forma, DAMAGE e HP (antes → depois).
-- Vem depois da animação de evolução (TornadoClient + LevelUpFx, com o "LEVEL UP!"), para não cobri-la, e some sozinha.
-- Entrada em etapas (UiConfig.LevelUp.Intro): brilho, título bate com som, tornado salta girando, onda e faíscas,
-- nome sobe, linhas estouram uma a uma com som. Tudo por Tween com DelayTime: pular cancela tudo de uma vez.
-- Movimento reduzido (GuiService.ReducedMotionEnabled): aparece pronta, sem pulos.
-- Clique/toque no bloco pula (só o bloco recebe clique). Encolhe até não encostar no HUD, nos botões e, no toque, no anel do
-- analógico e no pulo (Logic/LevelUp.place).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PvpConfig = require(Shared.Config.PvpConfig)
local LevelUpFxConfig = require(Shared.Config.LevelUpFxConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local LevelUp = require(Shared.Logic.LevelUp)
local Pvp = require(Shared.Logic.Pvp)
local Tornado = require(Shared.Logic.Tornado)
local UiLayout = require(Shared.Logic.UiLayout)

local Feedback = require(script.Parent.Parent.Feedback)
local Style = require(script.Parent.Parent.Ui.Style)

local cfg = TornadoConfig :: Tornado.Config
local look = UiConfig.LevelUp
local intro = look.Intro
local YELLOW = Color3.fromRGB(255, 228, 90)
local GREEN = Color3.fromRGB(150, 255, 120)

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
local function blockedRects(skip: Instance): { UiLayout.Rect }
	local rects = {}
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, name in look.Avoid do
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
	rays.Size = UDim2.fromScale(1, 1)
	rays.ZIndex = 30
	rays.Parent = holder
	for i = 1, look.Rays do
		local bar = Instance.new("Frame")
		bar.Name = "Ray"
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.new(0, look.RayWidth, 1, 0)
		bar.Rotation = (i - 1) * 180 / look.Rays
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
		table.insert(tinted, bar)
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
	title.Text = "NEW LEVEL!"
	y += look.Title + look.Gap
	local formName = text(root, y, look.Name, Color3.new(1, 1, 1))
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
	local nameY = look.Title + look.Gap
	local rowsTop = y
	local rowLabels = {
		text(root, rowsTop, look.Row, GREEN),
		text(root, rowsTop + look.Row + look.Gap, look.Row, GREEN),
	}
	local rowPops = { popScale(rowLabels[1]), popScale(rowLabels[2]) }
	local titlePop = popScale(title)
	local skip = text(root, 0, look.Skip, Color3.new(1, 1, 1))
	skip.Text = if UserInputService.TouchEnabled then "TAP TO SKIP" else "CLICK TO SKIP"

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
	local function tween(
		object: Instance,
		seconds: number,
		style: Enum.EasingStyle,
		at: number,
		goal: { [string]: any }
	)
		local info = TweenInfo.new(seconds, style, Enum.EasingDirection.Out, 0, false, at)
		local item = TweenService:Create(object, info, goal)
		item:Play()
		table.insert(playing, item)
	end
	local function stopIntro()
		for _, item in playing do
			item:Cancel()
		end
		table.clear(playing)
	end

	-- estado final (sem animação): usado no movimento reduzido
	local function settle()
		glowPop.Scale, titlePop.Scale, imagePop.Scale = 1, 1, 1
		image.Rotation = 0
		formName.Position = UDim2.fromOffset(W / 2, nameY)
		fadeText(title, 0)
		fadeText(formName, 0)
		skip.TextTransparency = 0.25
		for _, pop in rowPops do
			pop.Scale = 1
		end
		ring.Visible = false
		for _, spark in sparks do
			spark.Visible = false
		end
	end

	-- toca a entrada em etapas; os sons só tocam se a tela ainda for esta (`mine`)
	local function playIntro(mine: number, rowCount: number)
		local back, quad = Enum.EasingStyle.Back, Enum.EasingStyle.Quad
		local g, t, f, n, r, k = intro.Glow, intro.Title, intro.Form, intro.Name, intro.Rows, intro.Skip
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
		task.delay(t.At + t.Time, function()
			if mine == serial then
				Feedback.play("LevelUpSlam", { Gui = title, NoNumber = true })
			end
		end)
		-- tornado salta (overshoot) girando
		imagePop.Scale = 0
		image.Rotation = f.Spin
		tween(imagePop, f.Time, back, f.At, { Scale = 1 })
		tween(image, f.Time, back, f.At, { Rotation = 0 })
		-- onda abre e some; faíscas voam para fora e somem
		ring.Visible = true
		ring.Size = UDim2.fromScale(0.35, 0.35)
		ringLine.Transparency = 0
		tween(ring, burst.Time, quad, burst.At, { Size = UDim2.fromScale(burst.Grow, burst.Grow) })
		tween(ringLine, burst.Time, quad, burst.At, { Transparency = 1 })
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
				task.delay(at + r.Time * 0.5, function()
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
			end
		end)
		out:Play()
	end
	root.Activated:Connect(function()
		close(serial)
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
		serial += 1
		local mine = serial
		-- espera a forma nova surgir (TornadoConfig.Evolve) e o "LEVEL UP!" sair
		local wait = Tornado.evolveSeconds(cfg, from, to) * cfg.Evolve.ChangeAt + LevelUpFxConfig.Text.Seconds
		task.delay(wait, function()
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
			local rows = LevelUp.rows(cfg, function(level)
				return Pvp.maxHp(PvpConfig :: any, level)
			end, from, to, rebirths)
			for i, label in rowLabels do
				local row = rows[i]
				label.Visible = row ~= nil
				label.Text = if row then `{row.Name}  {row.Text}` else ""
			end
			local skipTop = rowsTop + #rows * (look.Row + look.Gap)
			skip.Position = UDim2.fromOffset(W / 2, skipTop)
			local H = skipTop + look.Skip
			root.Size = UDim2.fromOffset(W, H)

			root.Visible = false -- fora das contas do lugar livre
			local area = gui.AbsoluteSize
			local origin = gui.AbsolutePosition
			local x, top, k = LevelUp.place(
				UiLayout.rect(origin.X, origin.Y, area.X, area.Y),
				blockedRects(root),
				W,
				H,
				Style.compact(Style.hudScale(gui) * look.Scale, UiConfig.MinText / look.Skip),
				look.MinScale,
				UiConfig.Gap
			)
			root.Position = UDim2.fromOffset(x - origin.X + W * k / 2, top - origin.Y + H * k / 2)
			scale.Scale = k -- tamanho da tela fixo; quem pula são os filhos (UIScale "Pop")
			root.Visible = true
			spin:Play()
			if GuiService.ReducedMotionEnabled then
				settle()
			else
				playIntro(mine, #rows)
			end
			task.delay(intro.Skip.At + intro.Skip.Time + look.Hold, close, mine)
		end)
	end
end

return LevelUpScreen
