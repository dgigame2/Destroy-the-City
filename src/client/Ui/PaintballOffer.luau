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
local Motion = require(script.Parent.Motion)
local OfferFx = require(script.Parent.OfferFx)
local ShopFx = require(script.Parent.ShopFx)
local ProgressBar = require(script.Parent.ProgressBar)
local Hud = require(script.Parent.HudStyle)
local OfferMedallion = require(script.Parent.OfferMedallion)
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
local Diameter = 140
Offer.Diameter = Diameter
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
	local badgeScale = math.clamp(room / (Diameter * 3), 0.35, 0.78) * (cfg.MenuShrink or 1)
	local reserved = Diameter * badgeScale + 8
	local scale = math.max(0.1, math.min(dock.Scale, (screenH - 10 - first - reserved) / height))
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
		stroke.BackgroundColor3 = Color3.fromHex(UiPalette.Action)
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

function Offer.build(onOwned: () -> ()): (Menu.Window, (string?) -> ())
	local window = Menu.window(
		"FREE REWARDS",
		Offer.Icon,
		{ { Name = "SKIN", Icon = Offer.Icon, Height = 450 } },
		760,
		584,
		"purple"
	)
	local pane = window.Panes[1]
	local card = Menu.block(pane, "rewardPanel", 6, 6, Width, 432, 18)
	card.Name = "PaintballReward"
	label(card, Width / 2, 24, "PAINTBALL", 25, 342, Gold)
	label(card, Width / 2, 50, "PLAY 10 MINUTES TO UNLOCK THIS SKIN", 12, Width - 34, Text)
	local preview = Preview.new(card, 14, 67, 508, 224)
	local current = label(card, Width / 2, 318, "", 17, 304, Text)
	local modelStatus = label(card, 268, 179, "3D PREVIEW UNAVAILABLE", 13, 390, Text)
	local selected = 1
	local function showForm()
		local form = Forms[selected]
		current.Text = string.upper(form.Name) .. string.format("  %d/%d", selected, #Forms)
		if window.IsOpen() or window.Root.Visible then
			modelStatus.Visible = not preview.Show(form.Name)
		end
	end
	for _, dir in { -1, 1 } do
		local pager = Menu.button(card, "rewardData", if dir < 0 then 20 else 434, 294, 82, 50, 10, function()
			selected = ((selected + dir - 1) % #Forms) + 1
			showForm()
		end)
		ShopFx.button(pager)
		drawArrow(pager, dir < 0)
	end
	local meter = ProgressBar.new(card, 34, 345, 468, 15, ProgressBar.color("FreeSkin"))
	local status = label(card, Width / 2, 369, "", 11, 486, Text)
	local waiting = false
	local reply = ""
	local theme = ""
	local caption: TextLabel
	local refresh: () -> ()
	local action = Menu.button(card, "shopBlocked", 142, 383, 252, 44, 11, function()
		local owned, seconds = Offer.state()
		if owned then
			onOwned()
			return
		end
		if waiting or seconds ~= 0 then
			return
		end
		waiting = true
		reply = ""
		refresh()
		task.spawn(function()
			local ok, allowed, reason = pcall(function()
				return Remotes.func(Remotes.Names.Functions.ClaimTornadoSkinReward):InvokeServer("Paintball")
			end)
			waiting = false
			if ok and allowed then
				OfferFx.burst(card, UDim2.fromScale(0.5, 0.8))
			end
			reply = if ok and allowed
				then "SKIN UNLOCKED"
				else errors[tostring(reason)] or "COULD NOT CLAIM. TRY AGAIN."
			refresh()
		end)
	end)
	caption = label(action, 126, Menu.mid(44), "", 14, 242)
	ShopFx.button(action)
	local ready = OfferFx.shine(action, UDim.new(0, 11))
	local digits = label(action, 126, 14, "", 22, 148, Ink)
	local timeLabel = label(action, 126, 33, "TIME LEFT", 9, 128, Ink)
	captionInk(digits, false)
	captionInk(timeLabel, false)
	refresh = function()
		local owned, seconds = Offer.state()
		local duration = RewardConfig.Seconds
		local progress = if owned then 1 else if seconds then math.clamp(1 - seconds / duration, 0, 1) else 0
		meter.Set(progress)
		local counting = not owned and seconds ~= nil and seconds > 0
		local nextTheme = if owned then "purple" elseif seconds ~= nil then "freeReward" else "shopBlocked"
		if nextTheme ~= theme then
			theme = nextTheme
			Menu.repaint(action, theme, 11)
		end
		captionInk(caption, false)
		caption.Visible = not counting
		digits.Visible = counting
		timeLabel.Visible = counting
		digits.Text = if counting and seconds then Offer.timer(seconds) else ""
		caption.Text = if owned
			then "VIEW IN INDEX"
			elseif waiting then "CLAIMING..."
			elseif seconds == 0 then "CLAIM FREE SKIN"
			else "LOADING..."
		action.Selectable = not waiting and (owned or seconds == 0)
		ready.Visible = action.Selectable
		status.Text = if reply ~= ""
			then reply
			elseif owned then "INDEX > FORMS > COSMETICS"
			elseif seconds == 0 then "REWARD READY. NO ROBUX REQUIRED."
			else "PLAYTIME COUNTS WHILE IN A MATCH"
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

function Offer.shortcut(gui: ScreenGui, open: () -> ()): (TextButton, (boolean) -> ())
	local button = Instance.new("TextButton")
	button.Text = ""
	button.BackgroundTransparency = 1
	button.AutoButtonColor = false
	button.Size = UDim2.fromOffset(Diameter, Diameter)
	button.Name = "FreeSkin"
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.ZIndex = 6
	button.Visible = false
	Hud.paint(button, "offer", -1, 1)
	button.Parent = gui
	button.Activated:Connect(open)
	OfferMedallion.mount(button, button, gui, Diameter)

	local modelHost = Menu.frame(button, 0, 0, Diameter, Diameter)
	modelHost.ZIndex = 7
	modelHost.AnchorPoint = Vector2.new(0.5, 0.5)
	modelHost.Position = UDim2.fromScale(0.5, 0.5)
	-- a escala do botão é do MenuController: hover/aperto e mola ficam no modelo e nas placas
	ShopFx.button(button)
	Motion.button(button, modelHost)
	local preview = Preview.new(modelHost, 4, 4, 132, 132, true)
	preview.Root.BackgroundTransparency = 1
	-- textos brancos direto sobre a medalha: título em cima, tempo embaixo
	local function caption(name: string, y: number, h: number, w: number, text: string): (Frame, TextLabel, UIScale)
		local holder = Menu.frame(button, (Diameter - w) / 2, y, w, h)
		holder.Name = name
		holder.ZIndex = 10
		local value = Menu.label(holder, w / 2, h / 2, text, 34, nil, Text)
		value.AutomaticSize = Enum.AutomaticSize.None
		value.Size = UDim2.fromOffset(w, h)
		value.TextScaled = true
		value.ZIndex = 11
		local outline = value:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Thickness = 4
		end
		local beat = Instance.new("UIScale")
		beat.Parent = value
		return holder, value, beat
	end
	local headline, header, headBeat = caption("OfferHeadline", -10, 42, 160, "FREE SKIN")
	local timePill, state, timeBeat = caption("RewardTimer", 98, 46, 132, "")
	OfferFx.twinkle(button, { Vector2.new(0.2, 0.2), Vector2.new(0.84, 0.25), Vector2.new(0.84, 0.62) }, 12)
	local gleam = Motion.gleam(header)
	-- contagem numa placa cheia, para ler de longe; liberada: placa verde "CLAIM!" e aro dourado pulsando
	local back = Menu.frame(timePill, 8, 5, 116, 36)
	back.BackgroundTransparency = 0.1
	back.ZIndex = 10
	local backRound = Instance.new("UICorner")
	backRound.CornerRadius = UDim.new(0.5, 0)
	backRound.Parent = back
	local ring = Menu.frame(button, -3, -3, Diameter + 6, Diameter + 6)
	ring.Name = "ReadyRing"
	ring.ZIndex = 6
	local ringRound = backRound:Clone()
	ringRound.Parent = ring
	local ringLine = Instance.new("UIStroke")
	ringLine.Color = Color3.fromRGB(255, 226, 60)
	ringLine.Thickness = 7
	ringLine.Parent = ring
	TweenService:Create(
		ringLine,
		TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = if GuiService.ReducedMotionEnabled then 0 else 0.7 }
	):Play()
	local announced: { [boolean]: boolean } = {} -- avisos grandes: um ao entrar e um quando libera
	OfferMedallion.move(modelHost, nil, timePill) -- o título já pulsa (headBeat)
	local beatInfo = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local beats = {
		TweenService:Create(headBeat, beatInfo, { Scale = 1.1 }),
		TweenService:Create(timeBeat, beatInfo, { Scale = 1.1 }),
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
		end
	end
	local function refresh()
		local owned, seconds = Offer.state()
		button.Visible = hasRoom and not owned and seconds ~= nil and not GuiService.MenuIsOpen -- já pegou: o botão some (a skin fica no INDEX)
		state.Text = if owned
			then ""
			elseif seconds == 0 then "CLAIM!"
			elseif seconds then `IN {Offer.timer(seconds)}`
			else ""
		local ready = seconds == 0
		ring.Visible = ready
		back.BackgroundColor3 = if ready then Color3.fromRGB(46, 190, 72) else Color3.fromRGB(20, 22, 38)
		state.TextColor3 = if ready then Color3.new(1, 1, 1) else Color3.fromRGB(255, 232, 90)
		if button.Visible and seconds and not announced[ready] then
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
