--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RewardConfig = require(Shared.Config.FreeSkinRewardConfig).Paintball
local Forms = require(Shared.Config.TornadoConfig).Forms
local Ui = require(Shared.Config.UiConfig)
local UiPalette = require(Shared.Config.UiPalette)
local Remotes = require(Shared.Remotes)
local Menu = require(script.Parent.Menu)
local MenuFx = require(script.Parent.MenuFx)
local HudFx = require(script.Parent.HudFx)
local Motion = require(script.Parent.Motion)
local OfferFx = require(script.Parent.OfferFx)
local ShopFx = require(script.Parent.ShopFx)
local ProgressBar = require(script.Parent.ProgressBar)
local Hud = require(script.Parent.HudStyle)
local Preview = require(script.Parent.PaintballPreview)
local BigNotice = require(script.Parent.Parent.City.BigNotice)

local Offer = {}
local player = Players.LocalPlayer
local secondsAttribute = RewardConfig.SecondsAttribute
local ownedAttribute = RewardConfig.OwnedAttribute
local Gold = Color3.fromHex(UiPalette.Progress)
local Text = Color3.fromHex(UiPalette.Text)
local Ink = Color3.fromRGB(7, 26, 18)
local Width = 536
-- faixa deitada do canto: mesma largura do SHOP (2 células) e altura de uma célula, para alinhar com a coluna
local BannerW, BannerH = Ui.LowPoly.GridStep + Ui.LowPoly.Cell, Ui.LowPoly.Cell
Offer.Width, Offer.Height = BannerW, BannerH
local Grow = 1.3 -- faixa maior que a coluna de botões (chama mais atenção); borda esquerda continua alinhada
Offer.Icon = Ui.FormIcons.Breeze
Offer.SecondsAttribute = secondsAttribute
Offer.OwnedAttribute = ownedAttribute

function Offer.state(): (boolean, number?)
	local seconds = player:GetAttribute(secondsAttribute)
	return player:GetAttribute(ownedAttribute) == true,
		if type(seconds) == "number"
			then math.clamp(RewardConfig.Seconds - math.floor(seconds), 0, RewardConfig.Seconds)
			else nil
end

-- Faixa do menu: quem pega a skin ainda a vê (CLAIMED) até sair; na próxima entrada ela não aparece.
function Offer.banner(): boolean
	local owned, seconds = Offer.state()
	return player:GetAttribute(RewardConfig.SeenAttribute) ~= true and (owned or seconds ~= nil)
end

function Offer.timer(seconds: number): string
	return string.format("%02d:%02d", seconds // 60, seconds % 60)
end

-- Same offsets for the buttons drawn by MenuController and WindClient.
function Offer.desktopDock(screenH: number, dock: any, cfg: any, visible: boolean): (number, number, number, number)
	local walletBottom = dock.WalletY + cfg.WalletHeight * dock.Wallet
	local above = cfg.MenuTop + cfg.Cell / 2
	local height = cfg.MenuTop + cfg.GridStep * 2 + cfg.Cell
	local menuTop = dock.Y - above * dock.Scale
	if not visible then
		return dock.Y, menuTop, dock.Scale, 0
	end
	local first = walletBottom + 8
	local room = screenH - 18 - first
	local scale = math.max(0.1, math.min(dock.Scale, (room - 8) / (height + BannerH * Grow)))
	local badgeScale = scale * Grow
	local reserved = BannerH * badgeScale + 8
	local last = math.max(first, screenH - 10 - reserved - height * scale)
	local top = math.clamp(menuTop - reserved, first, last)
	return top + reserved + above * scale, top, scale, badgeScale
end

local function label(
	parent: Instance,
	x: number,
	y: number,
	text: string,
	size: number,
	w: number,
	color: Color3?
): TextLabel
	local value = Menu.label(parent, x, y, text, size, nil, color)
	Menu.fitText(value, w)
	return value
end

local function captionInk(text: TextLabel, dark: boolean)
	text.TextColor3 = if dark then Ink else Text
	local outline = text:FindFirstChildOfClass("UIStroke")
	if outline then
		outline.Transparency = if dark then 1 else 0
	end
end

local function drawArrow(button: TextButton, left: boolean)
	button.Name = if left then "PreviousForm" else "NextForm"
	button.Text = if left then "Previous form" else "Next form"
	button.TextTransparency = 1
	for _, points in { { 26, 24, 55, 24 }, { 43, 12, 55, 24 }, { 55, 24, 43, 36 } } do
		local ax, ay, bx, by = points[1], points[2], points[3], points[4]
		if left then
			ax, bx = 82 - ax, 82 - bx
		end
		local dx, dy = bx - ax, by - ay
		local width = math.sqrt(dx * dx + dy * dy) + 4
		local stroke = Menu.frame(button, (ax + bx) / 2 - width / 2, (ay + by) / 2 - 2.5, width, 5)
		stroke.Name = "ArrowStroke"
		stroke.BackgroundTransparency = 0
		stroke.BackgroundColor3 = Color3.new(1, 1, 1)
		stroke.BorderSizePixel = 0
		stroke.ZIndex = 4
		stroke.Rotation = math.deg(math.atan2(dy, dx))
		local cap = Instance.new("UICorner")
		cap.CornerRadius = UDim.new(0.5, 0)
		cap.Parent = stroke
	end
end

local errors: { [string]: string } = {
	not_ready = "MORE PLAYTIME NEEDED",
	profile_unavailable = "PROFILE LOADING. TRY AGAIN.",
	rate_limited = "PLEASE WAIT AND TRY AGAIN.",
}

-- resgate direto (botão do canto e janela); true = liberou
local claiming = false
local function claim(): (boolean, string?)
	local owned, seconds = Offer.state()
	if owned or claiming or seconds ~= 0 then
		return false, nil
	end
	claiming = true
	local ok, allowed, reason = pcall(function()
		return Remotes.func(Remotes.Names.Functions.ClaimTornadoSkinReward):InvokeServer("Paintball")
	end)
	claiming = false
	return ok and allowed == true, tostring(reason)
end

function Offer.build(onOwned: () -> ()): (Menu.Window, (string?) -> ())
	local window =
		Menu.window("FREE SKIN", Offer.Icon, { { Name = "SKIN", Icon = Offer.Icon, Height = 450 } }, 608, 584, "cyan")
	window.SetTabsVisible(false) -- uma aba só: o painel ocupa a janela toda
	local pane = window.Panes[1]
	pane.Position = UDim2.fromOffset(32, 96)
	pane.Size = UDim2.new(0, 544, 1, -124)
	local card = Menu.block(pane, "windowFreeSkinTile", 0, 6, Width, 432, 18)
	card.Name = "PaintballReward"
	local preview = Preview.new(card, 14, 14, 508, 278)
	preview.Root.BackgroundColor3 = Color3.fromRGB(214, 234, 255) -- claro: a skin colorida aparece inteira
	preview.Root.BackgroundTransparency = 0
	label(card, Width / 2, 314, "PAINTBALL", 25, 342, Gold)
	local current = label(card, Width / 2, 340, "", 13, 304, Text)
	local modelStatus = label(card, 268, 153, "3D PREVIEW UNAVAILABLE", 13, 390, Text)
	local selected = 1
	local function showForm()
		local form = Forms[selected]
		current.Text = string.upper(form.Name) .. string.format("  %d/%d", selected, #Forms)
		if window.IsOpen() or window.Root.Visible then
			modelStatus.Visible = not preview.Show(form.Name)
		end
	end
	for _, dir in { -1, 1 } do -- setas nas laterais do preview
		local pager = Menu.button(card, "cyan", if dir < 0 then 20 else 434, 128, 82, 50, 10, function()
			selected = ((selected + dir - 1) % #Forms) + 1
			showForm()
		end)
		pager.ZIndex = 5
		ShopFx.button(pager)
		drawArrow(pager, dir < 0)
	end
	-- contando: barra com o tempo no lugar do botão
	local meter = ProgressBar.new(card, 34, 362, 468, 54, ProgressBar.color("FreeSkin"))
	local reply = ""
	local theme = ""
	local caption: TextLabel
	local refresh: () -> ()
	local status = label(card, Width / 2, 424, "", 11, 486, Text)
	local action = Menu.button(card, "freeReward", 34, 362, 468, 54, 12, function()
		if Offer.state() then
			onOwned()
			return
		end
		task.spawn(function()
			reply = ""
			local ok, reason = claim()
			if ok then
				OfferFx.burst(card, UDim2.fromScale(0.5, 0.8))
			elseif reason then
				reply = errors[reason] or "COULD NOT CLAIM. TRY AGAIN."
			end
			refresh()
		end)
	end)
	caption = label(action, 234, Menu.mid(54), "", 26, 440)
	ShopFx.button(action)
	local ready = OfferFx.shine(action, UDim.new(0, 11))
	refresh = function()
		local owned, seconds = Offer.state()
		local duration = RewardConfig.Seconds
		local counting = not owned and seconds ~= nil and seconds > 0
		meter.Root.Visible = counting or (not owned and seconds == nil)
		action.Visible = owned or seconds == 0
		meter.Set(
			if seconds then math.clamp(1 - seconds / duration, 0, 1) else 0,
			if seconds then `PLAY {Offer.timer(seconds)}` else "LOADING..."
		)
		local nextTheme = if owned then "cyan" else "freeReward"
		if nextTheme ~= theme then
			theme = nextTheme
			Menu.repaint(action, theme, 11)
		end
		captionInk(caption, false)
		caption.Text = if owned then "SEE MY SKIN" else "CLAIM!"
		ready.Visible = action.Visible
		status.Text = reply
	end
	player:GetAttributeChangedSignal(secondsAttribute):Connect(refresh)
	player:GetAttributeChangedSignal(ownedAttribute):Connect(refresh)
	window.Root:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.Root.Visible then
			showForm()
		else
			preview.Clear()
		end
	end)
	local assets = ReplicatedStorage:FindFirstChild("SkillAssets")
	if assets then
		assets.ChildAdded:Connect(function(child)
			if child.Name:match("_Paintball$") and window.Root.Visible then
				task.defer(showForm)
			end
		end)
	end
	refresh()
	return window,
		function(formName: string?)
			if formName then
				for i, form in Forms do
					if form.Name == formName then
						selected = i
						break
					end
				end
			end
			reply = ""
			refresh()
			window.Open()
			showForm()
		end
end

function Offer.shortcut(gui: ScreenGui, open: () -> (), see: () -> ()): (TextButton, (boolean) -> ())
	local button = Instance.new("TextButton")
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Size = UDim2.fromOffset(BannerW, BannerH)
	button.Name = "FreeSkin"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.ZIndex = 6
	button.Visible = false
	Hud.paint(button, "green", Ui.LowPoly.Radius, 1) -- estilo dos botões do menu, em verde
	button.Parent = gui
	button.Activated:Connect(open)

	-- faixa deitada: skin à esquerda; à direita o título e, embaixo, barra do tempo / CLAIM! / SEE MY SKIN
	-- decorado como os botões do menu: marca d'água, brilho que passa e a skin grande saindo pela borda, balançando
	MenuFx.mark(button, Offer.Icon)
	HudFx.sheen(button, Ui.LowPoly.Radius, 5)
	local modelHost = Menu.frame(button, 24, 38, 180, 180)
	modelHost.ZIndex = 7
	modelHost.AnchorPoint = Vector2.new(0.5, 0.5)
	-- a escala do botão é do MenuController: hover/aperto e mola ficam no modelo e nas placas
	ShopFx.button(button)
	Motion.button(button, modelHost)
	local preview = Preview.new(modelHost, 0, 0, 180, 180, true)
	HudFx.idle(modelHost)
	preview.Root.BackgroundTransparency = 1
	local function caption(name: string, y: number, h: number): (Frame, TextLabel, UIScale)
		local holder = Menu.frame(button, 66, y, 126, h)
		holder.Name = name
		holder.ZIndex = 10
		local value = Menu.label(holder, 63, h / 2, "", 30, nil, Text)
		value.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
		value.AutomaticSize = Enum.AutomaticSize.None
		value.Size = UDim2.fromOffset(122, h)
		value.TextScaled = true
		value.ZIndex = 11
		local outline = value:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Thickness = 3
		end
		local beat = Instance.new("UIScale")
		beat.Parent = value
		return holder, value, beat
	end
	local headline, header, headBeat = caption("OfferHeadline", 6, 34)
	local timePill, state, timeBeat = caption("RewardTimer", 44, 40)
	local gleam = Motion.gleam(header)
	local function round(target: GuiObject)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = target
	end
	local back = Menu.frame(timePill, 0, 0, 126, 40)
	back.BackgroundTransparency = 0
	back.ZIndex = 9
	round(back)
	local fill = Menu.frame(back, 0, 0, 0, 40)
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = Color3.new(1, 1, 1) -- a cor vem do degradê dourado (destaca no verde)
	fill.ZIndex = 9
	round(fill)
	-- pontas em meia-lua na barra e no preenchimento
	for _, piece in { back, fill } do
		(piece:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(1, 0)
	end
	-- acabamento: contorno preto grosso, ouro em degradê e um filete de brilho no alto do preenchimento
	local rim = Instance.new("UIStroke")
	rim.Color = Color3.new(0, 0, 0)
	rim.Thickness = 3
	rim.Parent = back
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 150)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 190, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(226, 108, 0)),
	})
	shade.Parent = fill
	local glint = Menu.frame(fill, 0, 0, 0, 7)
	glint.Position = UDim2.fromOffset(12, 5)
	glint.Size = UDim2.new(1, -24, 0, 7)
	glint.BackgroundColor3 = Color3.new(1, 1, 1)
	glint.BackgroundTransparency = 0.45
	glint.ZIndex = 9
	round(glint);
	(glint:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(1, 0)
	-- CLAIM! / SEE MY SKIN direto na placa; o resto da faixa abre a janela
	local direct = Instance.new("TextButton")
	direct.Name = "Direct"
	direct.Text = ""
	direct.BackgroundTransparency = 1
	direct.Size = UDim2.fromScale(1, 1)
	direct.ZIndex = 12
	direct.Activated:Connect(function()
		if Offer.state() then
			see()
		elseif claim() then
			OfferFx.burst(button, UDim2.fromScale(0.5, 0.5))
		end
	end)
	direct.Parent = timePill
	local ring = Menu.frame(button, -3, -3, BannerW + 6, BannerH + 6)
	ring.Name = "ReadyRing"
	ring.ZIndex = 6
	round(ring)
	local ringLine = Instance.new("UIStroke")
	ringLine.Color = Color3.fromRGB(255, 226, 60)
	ringLine.Thickness = 6
	ringLine.Parent = ring
	TweenService:Create(
		ringLine,
		TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = if GuiService.ReducedMotionEnabled then 0 else 0.7 }
	):Play()
	local announced: { [boolean]: boolean } = {} -- avisos grandes: um ao entrar e um quando libera
	local beatInfo = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local beats = {
		TweenService:Create(headBeat, beatInfo, { Scale = 1.06 }),
		TweenService:Create(timeBeat, beatInfo, { Scale = 1.06 }),
	}
	local alive = 0

	OfferFx.live(button, function()
		OfferFx.enter(modelHost)
		OfferFx.enter(headline)
		OfferFx.enter(timePill)
		for _, beat in beats do
			beat:Play()
		end
		alive += 1
		local mine = alive
		task.spawn(function()
			while mine == alive and button.Parent do
				gleam()
				task.wait(2.4)
			end
		end)
	end, function()
		alive += 1
		for _, beat in beats do
			beat:Cancel()
		end
		headBeat.Scale, timeBeat.Scale = 1, 1
	end)

	local hasRoom = false
	local loaded = false
	local function loadModel()
		if button.Visible and not loaded then
			loaded = preview.Show("Breeze")
			local viewport = preview.Root:FindFirstChild("PaintballViewport")
			if loaded and viewport and viewport:IsA("ViewportFrame") then
				-- ViewportFrame não aceita UIStroke: contorno = cópias pretas do modelo, deslocadas, atrás dele
				for i = 0, 7 do
					local angle = i * math.pi / 4
					local copy = viewport:Clone()
					copy.Name = "Outline"
					copy.ImageColor3 = Color3.new(0, 0, 0)
					copy.ZIndex = viewport.ZIndex - 1
					copy.Position += UDim2.fromOffset(3 * math.cos(angle), 3 * math.sin(angle))
					copy.Parent = preview.Root
				end
			end
		end
	end
	local function refresh()
		local owned, seconds = Offer.state()
		button.Visible = hasRoom and Offer.banner() and not GuiService.MenuIsOpen
		local ready = not owned and seconds == 0
		header.Text = if owned then "✓ CLAIMED" elseif ready then "FREE SKIN!" else "FREE SKIN IN"
		header.TextColor3 = Color3.new(1, 1, 1)
		state.Text = if owned
			then "SEE MY SKIN"
			elseif ready then "CLAIM!"
			elseif seconds then Offer.timer(seconds)
			else ""
		ring.Visible = ready
		direct.Visible = ready or owned
		fill.Visible = not owned and not ready and seconds ~= nil
		-- nunca mais estreito que a altura, senão a ponta redonda vira um risco
		local done = if seconds then math.clamp(1 - seconds / RewardConfig.Seconds, 0, 1) else 0
		fill.Size = UDim2.fromOffset(math.max(40, done * 126), 40)
		back.BackgroundColor3 = if ready
			then Color3.fromRGB(46, 190, 72)
			elseif owned then Color3.fromRGB(24, 95, 165)
			else Color3.fromRGB(38, 33, 92)
		if button.Visible and not owned and seconds and not announced[ready] then
			announced[ready] = true
			BigNotice.show(
				MonetizationConfig.Icons.Gift,
				if ready then "FREE SKIN READY!" else "FREE SKIN!",
				if ready then "Open FREE SKIN and claim it!" else `Claim it in {math.ceil(seconds / 60)} min!`,
				{ 255, 226, 60 }
			)
		end
		loadModel()
	end
	player:GetAttributeChangedSignal(secondsAttribute):Connect(refresh)
	player:GetAttributeChangedSignal(ownedAttribute):Connect(refresh)
	GuiService:GetPropertyChangedSignal("MenuIsOpen"):Connect(refresh)
	local assets = ReplicatedStorage:FindFirstChild("SkillAssets")
	if assets then
		assets.ChildAdded:Connect(loadModel)
	end
	return button,
		function(available: boolean)
			if hasRoom ~= available then
				hasRoom = available
				refresh()
			end
		end
end

return Offer
