--!strict
-- Avisos grandes no meio da tela, um cartão por vez (fila): buff que entrou, Gears liberadas, caixa que já dá para
-- comprar (BigNotice.show). Abaixo dele, o "+N XP" amarelo de todo XP ganho (soma o que vem em sequência e voa para a
-- barra de XP; quem chama é o TornadoJuice). O buff vem dos atributos Buff<Tipo>(Until). Medidas em OrbConfig.Notice.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local C = require(Shared.Config.OrbConfig).Notice
local Icons = require(Shared.Config.UiConfig).BuffHud.Icons

local Options = require(script.Parent.Parent.Options)
local Motion = require(script.Parent.Parent.Ui.Motion)
local OfferFx = require(script.Parent.Parent.Ui.OfferFx)
local NoticeQueue = require(script.Parent.Parent.Ui.NoticeQueue)

local BigNotice = {}

local localPlayer = Players.LocalPlayer
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

type Card = {
	Root: CanvasGroup,
	Icon: ImageLabel,
	Title: TextLabel,
	Sub: TextLabel?,
	Scale: UIScale,
	Serial: number,
	Flying: boolean,
}

local newsCard: Card? = nil

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function text(parent: Instance, size: UDim2, position: UDim2, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size, label.Position = size, position
	label.FontFace = FONT
	label.TextScaled = true
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Parent = label
	label.Parent = parent
	return label
end

-- ícone à esquerda e texto à direita; `sub` = segunda linha
local function card(parent: Instance, y: number, w: number, h: number, color: Color3, sub: boolean): Card
	local root = Instance.new("CanvasGroup")
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, y)
	root.Size = UDim2.fromOffset(w, h)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Interactable = false
	local holder = Instance.new("Frame") -- o UIScale de entrada fica no filho; o do cartão é o da tela
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position, holder.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.86)
	holder.BackgroundTransparency = 1
	holder.Name = "Holder"
	holder.Parent = root
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(1, 1)
	icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
	icon.Parent = holder
	local left = h * 0.86 + 8
	local title = text(
		holder,
		UDim2.new(1, -left, if sub then 0.54 else 0.9, 0),
		UDim2.new(0, left, if sub then 0 else 0.05, 0),
		color
	)
	local second = if sub
		then text(holder, UDim2.new(1, -left, 0.44, 0), UDim2.new(0, left, 0.56, 0), Color3.new(1, 1, 1))
		else nil
	local scale = Instance.new("UIScale")
	scale.Parent = root
	root.Parent = parent
	return { Root = root, Icon = icon, Title = title, Sub = second, Scale = scale, Serial = 0, Flying = false }
end

local function scaleNow(): number
	local camera = Workspace.CurrentCamera
	return math.clamp((if camera then camera.ViewportSize.Y else 720) / 720, C.MinScale, C.MaxScale)
end

-- Altura do cartão grande: C.NewsY, ou logo abaixo do FREE SKIN quando ele está no caminho (celular).
local function newsY(): number
	local menu = localPlayer.PlayerGui:FindFirstChild("MenuButtons")
	local badge = menu and menu:FindFirstChild("FreeSkin", true)
	local origin = newsCard and newsCard.Root.Parent
	if badge and badge:IsA("GuiObject") and badge.Visible and origin and origin:IsA("ScreenGui") then
		local view, k = origin.AbsoluteSize, scaleNow()
		local at = badge.AbsolutePosition - origin.AbsolutePosition
		local half = C.NewsW * k / 2
		if at.X < view.X / 2 + half and at.X + badge.AbsoluteSize.X > view.X / 2 - half then
			return math.max(C.NewsY, (at.Y + badge.AbsoluteSize.Y * 1.12 + C.NewsH * k / 2) / view.Y)
		end
	end
	return C.NewsY
end

-- Mostra o cartão por `seconds`; no fim ele sobe para `goal` (Y na tela) encolhendo e some.
local function present(
	c: Card,
	y: number,
	seconds: number,
	goal: number,
	done: (() -> ())?,
	punch: boolean?,
	sync: boolean?
)
	c.Serial += 1
	local mine = c.Serial
	c.Scale.Scale = scaleNow()
	c.Root.Position = UDim2.fromScale(0.5, y)
	c.Root.GroupTransparency = 0
	c.Root.Visible = true
	if not punch then
		OfferFx.enter(c.Root:FindFirstChild("Holder") :: GuiObject)
	end
	local function finish()
		if mine ~= c.Serial then
			return -- chegou mais XP: o número continua
		end
		if not GuiService.ReducedMotionEnabled then
			local info = TweenInfo.new(C.Fly, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(c.Scale, info, { Scale = c.Scale.Scale * 0.45 }):Play()
			TweenService:Create(c.Root, info, { Position = UDim2.fromScale(0.5, goal), GroupTransparency = 0.6 }):Play()
			c.Flying = true -- o que chegar agora fica para o próximo número
			task.wait(C.Fly)
			if mine ~= c.Serial then
				return
			end
			c.Flying = false
		end
		c.Root.Visible = false
		if done then
			done()
		end
	end
	if sync then
		task.wait(seconds)
		finish()
	else
		task.delay(seconds, function()
			local ok, err = pcall(finish)
			if not ok then
				if c.Serial == mine then
					c.Flying = false
					c.Root.Visible = false
				end
				warn("[BigNotice]", err)
			end
		end)
	end
end

local xpCard: Card? = nil
local xpPunch: UIScale? = nil
local total, since, waiting = 0, 0, 0

local early: { { Icon: string, Title: string, Sub: string, Color: { number } } } = {}

local function hideCard(c: Card)
	c.Serial += 1
	c.Flying = false
	c.Root.Visible = false
end

-- Cartão grande compartilha a fila com YOU GOT e os avisos comuns.
function BigNotice.show(icon: string, title: string, sub: string, color: { number })
	local c = newsCard
	if not c then
		table.insert(early, { Icon = icon, Title = title, Sub = sub, Color = color })
		return
	end
	NoticeQueue.push(function()
		c.Icon.Image, c.Title.Text, c.Title.TextColor3 = icon, title, rgb(color)
		if c.Sub then
			c.Sub.Text = sub
		end
		present(c, newsY(), C.NewsSeconds, C.BarY, nil, nil, true)
	end, function()
		hideCard(c)
	end, "news:" .. title .. ":" .. sub)
end

-- XP que acabou de entrar na barra.
function BigNotice.xp(amount: number)
	local c = xpCard
	if c == nil or amount <= 0 or not Options.get().Numbers then
		return
	end
	if NoticeQueue.busy() then
		waiting += amount
		return
	end
	local now = os.clock()
	local running = c.Root.Visible
	if running and (c.Flying or now - since > C.XpMax) then
		waiting += amount
		return
	end
	if running then
		total += amount
	else
		total, since = amount, now
	end
	c.Title.Text = `+{math.max(1, math.floor(total + 0.5))} XP`
	present(c, newsY() + C.XpY - C.NewsY, C.XpSeconds, C.BarY, function()
		local hud = localPlayer.PlayerGui:FindFirstChild("TornadoHud")
		local meter = hud and hud:FindFirstChild("XpMeter", true)
		if meter and meter:IsA("GuiObject") then
			Motion.pop(meter)
		end
		local left = waiting
		waiting = 0
		BigNotice.xp(left)
	end, running)
	local punch = xpPunch
	if punch and running and not GuiService.ReducedMotionEnabled then
		punch.Scale = C.XpPunch
		TweenService:Create(punch, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
end

function BigNotice.init()
	local screen = Instance.new("ScreenGui")
	screen.Name = "BigNotice"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 26 -- acima do escurecimento da seta (RebirthGuide 25); com janela aberta a tela toda some
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Parent = localPlayer:WaitForChild("PlayerGui")
	local xp = card(screen, C.XpY, C.XpW, C.XpH, Color3.new(1, 1, 1), false)
	xp.Icon.Visible = false
	xp.Title.AnchorPoint = Vector2.new(0.5, 0.5)
	xp.Title.Position, xp.Title.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.86)
	xp.Title.TextXAlignment = Enum.TextXAlignment.Center
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(rgb(C.XpTop), rgb(C.XpBottom))
	shade.Rotation = 90
	shade.Parent = xp.Title
	local outline = xp.Title:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Thickness = C.XpOutline
	end
	local punch = Instance.new("UIScale")
	punch.Parent = xp.Title
	xpPunch = punch
	xpCard = xp
	newsCard = card(screen, C.NewsY, C.NewsW, C.NewsH, Color3.new(1, 1, 1), true)
	NoticeQueue.onChanged(function(busy)
		if busy then
			hideCard(xp)
		else
			local amount = waiting
			waiting = 0
			BigNotice.xp(amount)
		end
	end)
	for _, item in early do
		BigNotice.show(item.Icon, item.Title, item.Sub, item.Color)
	end
	table.clear(early)
	for _, kind in { "Xp", "Build" } do
		local before = (localPlayer:GetAttribute(`Buff{kind}Until`) :: number?) or 0
		localPlayer:GetAttributeChangedSignal(`Buff{kind}Until`):Connect(function()
			local untilAt = (localPlayer:GetAttribute(`Buff{kind}Until`) :: number?) or 0
			local mult = (localPlayer:GetAttribute(`Buff{kind}`) :: number?) or 1
			local left = untilAt - Workspace:GetServerTimeNow()
			-- quem acabou de nascer pela 1ª vez já entra com o buff do dia: não cobre a 1ª instrução do tutorial
			local ready = localPlayer:GetAttribute("TutorialDone") == true
				or localPlayer:GetAttribute("TutorialFirstDestroy") == true
			if ready and untilAt > before and mult > 1 and left > 0 then
				BigNotice.show(
					if kind == "Build" then Icons.Build elseif mult < 2 then Icons.XpLow else Icons.Xp,
					`{string.format("%g", mult)}x {if kind == "Xp" then "XP" else "DAMAGE"}!`,
					if left < 120 then `FOR {math.ceil(left)} SECONDS` else `FOR {math.floor(left / 60 + 0.5)} MINUTES`,
					if kind == "Xp" then C.XpColor else C.BuildColor
				)
			end
			before = untilAt
		end)
	end
end

return BigNotice
