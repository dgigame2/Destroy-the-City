--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local OfferPalette = require(Shared.Config.OfferPalette)
local OfferStage = require(script.Parent.OfferStage)
local ShopFx = require(script.Parent.ShopFx)
local ShopMotion = require(script.Parent.ShopMotion)
local ProgressBar = require(script.Parent.ProgressBar)
local Pulse = require(script.Parent.Pulse)
local Hud = require(script.Parent.HudStyle)
local Preview = require(script.Parent.PaintballPreview)
local BigNotice = require(script.Parent.Parent.City.BigNotice)

local Offer = {}
local player = Players.LocalPlayer
local secondsAttribute = RewardConfig.SecondsAttribute
local ownedAttribute = RewardConfig.OwnedAttribute
local Gold = Color3.fromHex(UiPalette.Progress)
local Text = Color3.fromHex(UiPalette.Text)
local CARD_W, CARD_H = 600, 246 -- mesmo cartão dos bundles da SHOP
local SIDE_X, SIDE_W = 230, 358
-- faixa deitada do canto: mesma largura do SHOP (2 células) e altura de uma célula, para alinhar com a coluna
local BannerW, BannerH = Ui.LowPoly.GridStep + Ui.LowPoly.Cell, Ui.LowPoly.Cell
Offer.Width, Offer.Height = BannerW, BannerH
local Grow = 1.3 -- faixa maior que a coluna de botões (chama mais atenção); borda esquerda continua alinhada
Offer.Icon = Ui.FormIcons.Breeze
Offer.SecondsAttribute = secondsAttribute
Offer.OwnedAttribute = ownedAttribute
Offer.SeenAttribute = RewardConfig.SeenAttribute
Offer.TouchHeight = 52 -- celular deitado: altura máxima desenhada, em cima do SHOP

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
	color: Color3?,
	align: ("l" | "c")?
): TextLabel
	local value = Menu.label(parent, x, y, text, size, align, color)
	if align == "l" then
		value.TextXAlignment = Enum.TextXAlignment.Left
	end
	Menu.fitText(value, w)
	return value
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

-- Janela na mesma estética dos bundles da SHOP: skin grande à esquerda; à direita o que ela dá e a barra do tempo OU o botão.
function Offer.build(onOwned: () -> ()): (Menu.Window, () -> ())
	local window = Menu.window(
		"FREE SKIN",
		Offer.Icon,
		{ { Name = "SKIN", Icon = Offer.Icon, Height = 0 } },
		652,
		CARD_H + Menu.ShopTop + 20,
		"shopHeader",
		true
	)
	window.ShowTab(1, false) -- uma tela só: sem abas
	local pane = window.Panes[1]
	pane.ScrollingEnabled = false
	pane.ScrollBarThickness = 0
	local card = Menu.block(pane, "windowFreeSkin", 10, 2, CARD_W, CARD_H, 18)
	card.Name = "PaintballReward"
	local preview: Preview.Preview
	local modelStatus: TextLabel
	local selected = 1
	local function showForm()
		if window.IsOpen() or window.Root.Visible then
			modelStatus.Visible = not preview.Show(Forms[selected].Name)
		end
	end
	local look = OfferPalette.FreeSkin
	local stage = OfferStage.skin(card, "windowFreeSkinTile", look, #Forms, function(index)
		selected = index
		showForm()
	end)
	preview = Preview.new(stage.Stage, -20, -30, 230, 230) -- passa da vitrine de propósito: skin maior, centro igual ao da arte dos bundles
	preview.Root.BackgroundTransparency = 1
	preview.Root.ZIndex = 4
	modelStatus = label(stage.Stage, OfferStage.SkinW / 2, 85, "3D PREVIEW UNAVAILABLE", 11, OfferStage.SkinW, Text)
	modelStatus.Visible = false

	local title = label(card, SIDE_X, 19, "PAINTBALL", 19, SIDE_W, Text, "l")
	local icons: { ImageLabel } = {}
	for i, item in
		{
			{ Ui.FormIcons["Void Storm"], tostring(#Forms), "SKIN FORMS" },
			{ MonetizationConfig.Icons.Gift, "FREE", `{RewardConfig.Seconds // 60} MIN OF PLAY` },
		}
	do
		local w = (SIDE_W - 5) / 2
		local tile = Menu.frame(card, SIDE_X + (i - 1) * (w + 5), 42, w, 54)
		tile.BackgroundTransparency = 0.5
		tile.BackgroundColor3 = Color3.fromHex(look.Shadow)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = tile
		table.insert(icons, Menu.icon(tile, item[1], 25, 27, 38))
		label(tile, 52, 18, item[2], 14, w - 44, Gold, "l")
		label(tile, 52, 36, item[3], 9.6, w - 44, Text, "l")
	end
	local message = label(card, SIDE_X + SIDE_W / 2, 123, "", 14, SIDE_W, Text)
	-- contando: barra com o tempo no lugar do botão
	local meter = ProgressBar.new(card, SIDE_X, 152, SIDE_W, 56, ProgressBar.color("FreeSkin"))
	local reply = ""
	local theme = ""
	local refresh: () -> ()
	local action = Menu.button(card, "freeReward", SIDE_X, 148, SIDE_W, 64, 13, function()
		if Offer.state() then
			onOwned()
			return
		end
		task.spawn(function()
			reply = ""
			local ok, reason = claim()
			if ok then
				OfferFx.burst(card, UDim2.fromScale(0.68, 0.72))
			elseif reason then
				reply = errors[reason] or "COULD NOT CLAIM. TRY AGAIN."
			end
			refresh()
		end)
	end)
	local caption = label(action, SIDE_W / 2, Menu.mid(64), "", 22, SIDE_W - 20)
	ShopFx.button(action)
	local ready = OfferFx.shine(action, UDim.new(0, 11))
	refresh = function()
		local owned, seconds = Offer.state()
		action.Visible = owned or seconds == 0
		meter.Root.Visible = not action.Visible
		meter.Set(
			if seconds then math.clamp(1 - seconds / RewardConfig.Seconds, 0, 1) else 0,
			if seconds then string.format("%d:%02d LEFT", seconds // 60, seconds % 60) else "LOADING..."
		)
		local nextTheme = if owned then "cyan" else "freeReward"
		if nextTheme ~= theme then
			theme = nextTheme
			Menu.repaint(action, theme, 13)
		end
		caption.Text = if owned then "SEE MY SKIN" else "CLAIM!"
		ready.Visible = action.Visible
		message.Text = if reply ~= ""
			then reply
			elseif owned then "YOURS FOREVER"
			elseif seconds == 0 then "YOUR SKIN IS READY!"
			else "KEEP PLAYING TO UNLOCK"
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
	ShopMotion.bind(pane, card, { Title = title, Ambient = stage.Burst, Icons = icons })
	stage.Select(1)
	refresh()
	return window,
		function()
			reply = ""
			refresh()
			window.Open()
			stage.Select(1) -- sempre abre na 1ª forma (Breeze)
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
	if not GuiService.ReducedMotionEnabled then
		Pulse.new(ringLine, 0.7, 0.45, "Transparency"):Play()
	end
	local announced: { [boolean]: boolean } = {} -- avisos grandes: um ao entrar e um quando libera
	local beats = {
		Pulse.new(headBeat, 1.06, 0.55),
		Pulse.new(timeBeat, 1.06, 0.55),
	}
	local alive = 0

	OfferFx.live(ring, function() -- só se mexe com a skin pronta para pegar
		OfferFx.enter(modelHost)
		OfferFx.enter(headline)
		OfferFx.enter(timePill)
		for _, beat in beats do
			beat:Play()
		end
		alive += 1
		local mine = alive
		task.spawn(function()
			while mine == alive and ring.Parent do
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
		button:SetAttribute("Still", if ready then nil else true)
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
