--!strict
-- Avisos grandes no meio da tela, um cartão por vez (fila): buff que entrou, Gears liberadas, caixa que já dá para
-- comprar (BigNotice.show). O buff vem dos atributos Buff<Tipo>(Until). Medidas em OrbConfig.Notice.
-- O "+N XP" de cada construção não é daqui: client/City/GainNumbers.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local C = require(Shared.Config.OrbConfig).Notice
local Icons = require(Shared.Config.UiConfig).BuffHud.Icons

local HudFx = require(script.Parent.Parent.Ui.HudFx)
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
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
	label.Parent = parent
	return label
end

-- desenho grande em cima e texto embaixo (26/12); `sub` = segunda linha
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
	icon.Size = UDim2.fromScale(1, 0.56)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Parent = holder
	local title = text(holder, UDim2.fromScale(1, if sub then 0.26 else 0.42), UDim2.fromScale(0, 0.54), color)
	title.ZIndex = 2
	local second = if sub
		then text(holder, UDim2.fromScale(1, 0.18), UDim2.fromScale(0, 0.82), Color3.new(1, 1, 1))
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

-- Altura do cartão grande: C.CardY, ou abaixo do EVOLVE e do FREE SKIN quando estão no caminho (celular).
local function newsY(): number
	local menu = localPlayer.PlayerGui:FindFirstChild("MenuButtons")
	local badge = menu and menu:FindFirstChild("FreeSkin", true)
	local origin = newsCard and newsCard.Root.Parent
	local y = C.CardY
	if origin and origin:IsA("ScreenGui") then
		y = math.max(y, (HudFx.belowXp(origin) + C.NewsH * scaleNow() / 2) / origin.AbsoluteSize.Y)
	end
	-- nome da região e faixa da orb ficam no mesmo lugar: o cartão desce para baixo deles enquanto estão na tela
	if origin and origin:IsA("ScreenGui") then
		for gui, child in { RegionBanner = "Banner", OrbStrip = "Strip" } do
			local holder = localPlayer.PlayerGui:FindFirstChild(gui)
			local piece = holder and holder:FindFirstChild(child)
			if piece and piece:IsA("GuiObject") and piece.Visible and (holder :: ScreenGui).Enabled then
				local bottom = piece.AbsolutePosition.Y + piece.AbsoluteSize.Y - origin.AbsolutePosition.Y
				y = math.max(y, (bottom + C.NewsH * scaleNow() / 2) / origin.AbsoluteSize.Y)
			end
		end
	end
	if badge and badge:IsA("GuiObject") and badge.Visible and origin and origin:IsA("ScreenGui") then
		local view, k = origin.AbsoluteSize, scaleNow()
		local at = badge.AbsolutePosition - origin.AbsolutePosition
		local half = C.NewsW * k / 2
		if at.X < view.X / 2 + half and at.X + badge.AbsoluteSize.X > view.X / 2 - half then
			return math.max(y, (at.Y + badge.AbsoluteSize.Y * 1.12 + C.NewsH * k / 2) / view.Y)
		end
	end
	return y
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

local early: { { Icon: string, Title: string, Sub: string, Color: { number } } } = {}

local function hideCard(c: Card)
	c.Serial += 1
	c.Flying = false
	c.Root.Visible = false
end

-- Cartão grande compartilha a fila com YOU GOT e os avisos comuns.
-- `seconds` (aviso de compra): espera a janela fechar (o Menu.focus desliga as outras telas) e fica esse tempo.
function BigNotice.show(icon: string, title: string, sub: string, color: { number }, seconds: number?)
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
		local screen = c.Root.Parent
		if seconds and screen and screen:IsA("ScreenGui") then
			local giveUp = os.clock() + 120
			while not screen.Enabled and os.clock() < giveUp do
				task.wait(0.2)
			end
		end
		present(c, newsY(), seconds or C.NewsSeconds, C.BarY, nil, nil, true)
	end, function()
		hideCard(c)
	end, "news:" .. title .. ":" .. sub)
end

function BigNotice.init()
	local screen = Instance.new("ScreenGui")
	screen.Name = "BigNotice"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 26 -- acima do escurecimento da seta (RebirthGuide 25); com janela aberta a tela toda some
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Parent = localPlayer:WaitForChild("PlayerGui")
	newsCard = card(screen, C.CardY, C.NewsW, C.NewsH, Color3.new(1, 1, 1), true)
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
			-- 3x XP e dano são os comprados: já sai "YOU BOUGHT ..." (InterfaceController), sem o cartão grande
			local bought = kind == "Build" or mult == 3
			if ready and not bought and untilAt > before and mult > 1 and left > 0 then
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
