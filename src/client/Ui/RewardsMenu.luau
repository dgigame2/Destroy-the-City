--!strict
-- Janela REWARDS numa tela só (exemplo aprovado: docs/exemplos/daily-novo.html): login de 7 dias em cima, presentes
-- por tempo de jogo embaixo. Fala por imagem: ícone, número curto e tempo; cor forte só no que dá para pegar agora.
-- O prêmio completo (minutos do buff, Gears junto da caixa) sai no aviso YOU GOT do RewardsData ao pegar.
-- Medidas em px do mockup da janela.

local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Prices = require(Shared.Logic.Prices)
local Rewards = require(Shared.Logic.Rewards)

local GroupMenu = require(script.Parent.GroupMenu)
local Menu = require(script.Parent.Menu)
local ProgressBar = require(script.Parent.ProgressBar)
local Pulse = require(script.Parent.Pulse)
local RewardsData = require(script.Parent.RewardsData)
local Style = require(script.Parent.Style)
local WindowFx = require(script.Parent.WindowFx)

local look = UiConfig.RewardsMenu
local LIGHT = Color3.fromHex("#F5F8FF")
local YELLOW = Color3.fromHex("#FFD36E")
local CHECK = Color3.fromHex("#82DFCC")

local W, H = 780, 524
local LEFT, GAP = 32, 8
local DAY_W, DAY_H, DAY_Y = 90, 118, 118
local BIG_W = 128 -- último dia: prêmio inteiro no cartão
local GIFT_W, GIFT_H, GIFT_Y = 173, 92, 300
local ALL_W, ALL_H, ALL_Y = 250, 44, 246 -- CLAIM ALL: entre o DAILY e os presentes, encostado na direita
local COLS = 4
local TAB_GAP = 18 -- a aba cresce com o mouse em cima e não pode encostar na outra
local TAB_W = (W - 134 - TAB_GAP) / 2 -- as duas abas ocupam o lugar do cabeçalho
local GROUP_SCALE = 1.2 -- a tela do grupo foi desenhada para uma janela de 620 px

local allGifts: any = nil -- produto que pega todos os presentes da sessão de uma vez
for _, product in ProductConfig do
	if product.Key == "AllGifts" then
		allGifts = product
	end
end

local RewardsMenu = {}

export type Built = { Window: Menu.Window, Tick: () -> () }

local function text(parent: Instance, x: number, y: number, w: number, value: string, size: number, color: Color3?)
	local label = Menu.label(parent, x, y, value, size, "c", color)
	Menu.fitText(label, w + UiConfig.LabelInset * 2)
	return label
end

-- ✓ desenhado: dois traços arredondados, contorno preto embaixo
local function check(parent: Instance, x: number, y: number, size: number): Frame
	local k = size / 40
	local mark = Menu.frame(parent, x, y, size, size)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.ZIndex = 4
	for z, pass in { { 13, Color3.new(0, 0, 0) }, { 7, CHECK } } do
		for _, line in { { 12.5, 25.5, 12.7, 45 }, { 25, 20.5, 24.8, -49.9 } } do
			local thick = pass[1] :: number
			local bar = Menu.frame(mark, line[1] * k, line[2] * k, (line[3] + thick) * k, thick * k)
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Rotation = line[4]
			bar.BackgroundTransparency = 0
			bar.BackgroundColor3 = pass[2] :: Color3
			bar.ZIndex = z
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = bar
		end
	end
	return mark
end

local function scaled(target: GuiObject, from: number): UIScale
	local scale = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Scale = from
	scale.Parent = target
	return scale
end

function RewardsMenu.build(): Built
	local window = Menu.window("REWARDS", MonetizationConfig.Icons.Rewards, {}, W, H, "orange")
	local root = window.Root
	window.Header.Visible = false
	local body = Menu.frame(root, 0, 0, W, H)
	body.Name = "Body"
	body.ZIndex = 2
	local group = Menu.frame(root, (W - 620 * GROUP_SCALE) / 2, 28, 620, 404)
	group.Name = "Group"
	group.ZIndex = 2
	scaled(group, GROUP_SCALE)
	GroupMenu.draw(group)
	local tabs: { TextButton } = {}
	local function choose(index: number)
		body.Visible, group.Visible = index == 1, index == 2
		for i, tab in tabs do
			Menu.repaint(tab, if i == index then "orange" else "windowRewardsTile", 16)
		end
	end
	for i, info in { { "REWARDS", MonetizationConfig.Icons.Rewards }, { "GROUP REWARDS", UiConfig.HudArt.SkillIcon } } do
		local tab = Menu.button(
			root,
			"windowRewardsTile",
			LEFT + (i - 1) * (TAB_W + TAB_GAP),
			30,
			TAB_W,
			56,
			16,
			function()
				choose(i)
			end
		)
		tab.Name = `Tab{i}`
		Menu.icon(tab, info[2], 36, Menu.mid(56), 46)
		text(tab, TAB_W / 2 + 26, Menu.mid(56), TAB_W - 84, info[1], 22)
		tabs[i] = tab
	end
	choose(1)

	local bars: { [number]: ProgressBar.Bar } = {}
	local shown = "" -- estados desenhados (se mudar com o tempo, desenha de novo)
	-- cartão recém-pego: hora em que o ✓ carimba (a janela pode ser redesenhada no meio da animação)
	local stampAt: { [string]: number } = {}

	local function states(s: RewardsData.Snapshot): string
		local list = { tostring(s.Login.CanClaim) }
		for _, gift in s.Gifts do
			table.insert(list, gift.State)
		end
		return table.concat(list, ",")
	end

	-- O prêmio salta do cartão com raios e faíscas e desce; o ✓ carimba no fim. Só depois do OK do servidor.
	local function celebrate(key: string, x: number, y: number, w: number, h: number, icon: string, value: string)
		if GuiService.ReducedMotionEnabled then
			return
		end
		local c = look.Claim
		stampAt[key] = os.clock() + c.Pop + c.Hold + c.Leave
		local fx = Menu.frame(root, x, y, w, h)
		fx.Name = "ClaimFx"
		fx.ZIndex = 20
		task.delay(c.Pop + c.Hold + c.Leave + 0.1, function()
			fx:Destroy()
		end)

		local flash = Menu.frame(fx, w / 2, h / 2, w, h)
		flash.AnchorPoint = Vector2.new(0.5, 0.5)
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BackgroundTransparency = 0
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 14)
		round.Parent = flash
		TweenService:Create(flash, TweenInfo.new(c.Flash), {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(w * 1.18, h * 1.18),
		}):Play()

		local prize = Menu.frame(fx, w / 2, h / 2, 0, 0)
		prize.ZIndex = 2
		local rays = WindowFx.rays(prize, 0, 0, 150, YELLOW)
		TweenService:Create(rays, TweenInfo.new(c.Pop + c.Hold + c.Leave, Enum.EasingStyle.Linear), { Rotation = 90 })
			:Play()
		Menu.icon(prize, icon, 0, 0, 60)
		if value ~= "" then
			text(prize, 0, 34, 120, value, 17, YELLOW)
		end
		local scale = scaled(prize, 0.5)
		local rise = TweenInfo.new(c.Pop, Enum.EasingStyle.Back)
		TweenService:Create(scale, rise, { Scale = c.Scale }):Play()
		TweenService:Create(prize, rise, { Position = UDim2.fromOffset(w / 2, h / 2 - c.Rise) }):Play()
		task.delay(c.Pop + c.Hold, function()
			local fall = TweenInfo.new(c.Leave, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(scale, fall, { Scale = 0 }):Play()
			TweenService:Create(prize, fall, { Position = UDim2.fromOffset(w / 2, h / 2) }):Play()
		end)
		task.defer(WindowFx.burst, fx)
	end

	-- pego: prêmio apagado + ✓ (carimbando se acabou de pegar)
	local function claimed(tile: GuiObject, key: string, icon: string, x: number, y: number, size: number, mark: number)
		Menu.icon(tile, icon, x, y, size).ImageTransparency = look.Claimed
		local sign = check(tile, x, y, mark)
		local wait = (stampAt[key] or 0) - os.clock()
		if wait > 0 then
			local scale = scaled(sign, 2.2)
			sign.Visible = false
			task.delay(wait, function()
				sign.Visible = true
				TweenService:Create(scale, TweenInfo.new(look.Claim.Stamp, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end)
		end
	end

	local function beat(icon: ImageLabel)
		if not GuiService.ReducedMotionEnabled then
			Pulse.new(scaled(icon, 1), look.Beat, 0.5):Play()
		end
	end

	local function tileAt(x: number, y: number, w: number, h: number, onClaim: (() -> ())?, theme: string?): GuiObject
		return if onClaim
			then Menu.button(body, "orange", x, y, w, h, 14, onClaim)
			else Menu.block(body, theme or "windowRewardsTile", x, y, w, h, 14)
	end

	local function title(y: number, value: string, size: number?)
		Menu.label(body, LEFT + 4, y, value, size or 17, "l", YELLOW)
	end

	-- só enquanto há presente esperando o tempo: o que já dá para pegar é grátis
	local function drawClaimAll(s: RewardsData.Snapshot)
		local waiting = false
		for _, gift in s.Gifts do
			waiting = waiting or gift.State == "locked"
		end
		if not waiting or allGifts == nil or allGifts.ProductId == 0 then
			return
		end
		local x = LEFT + COLS * GIFT_W + (COLS - 1) * GAP - ALL_W
		local button = Menu.button(body, "shopBuy", x, ALL_Y, ALL_W, ALL_H, 12, function()
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, allGifts.ProductId)
		end)
		button.Name = "ClaimAll"
		local price = Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(allGifts.Key)), allGifts.PriceLabel)
		text(button, ALL_W / 2, Menu.mid(ALL_H), ALL_W - 24, `CLAIM ALL  {Style.Robux} {price}`, 20)
	end

	local function drawDays(login: any)
		title(103, "DAILY")
		for d = 1, login.Days do
			local x, key, prize = LEFT + (d - 1) * (DAY_W + GAP), `Day{d}`, login.Cards[d]
			local last = d == login.Days
			local w = if last then BIG_W else DAY_W
			local today = d == login.Day and login.CanClaim
			local done = d < login.Day or (d == login.Day and not login.Claimable)
			local tile = tileAt(
				x,
				DAY_Y,
				w,
				DAY_H,
				if today
					then function()
						RewardsData.claim("Login", nil, function()
							celebrate(key, x, DAY_Y, w, DAY_H, prize.Icon, prize.Short)
						end)
					end
					else nil,
				if done then "windowRewardsDone" elseif last then "windowRewardsBig" else "windowRewardsDay"
			)
			local mid = w / 2
			text(tile, mid, 18, w - 18, if today then "CLAIM" else `DAY {d}`, 15, LIGHT)
			local art: ImageLabel? = nil
			if done then
				claimed(tile, key, prize.Icon, mid, 66, 54, 44)
			elseif last and prize.Crate then
				art = Menu.icon(tile, prize.Crate, 42, 60, 62)
				text(tile, 94, 60, 46, `x{prize.Count}`, 21)
				Menu.icon(tile, MonetizationConfig.Icons.ScrapSmall, 34, 97, 26)
				text(tile, 82, 97, 64, tostring(prize.Scrap), 17)
			elseif string.sub(prize.Short, -1) == "x" then -- buff: "2x" e "XP" embaixo
				art = Menu.icon(tile, prize.Icon, mid, 50, 40)
				text(tile, mid, 79, w - 18, prize.Short, 17)
				text(tile, mid, 99, w - 18, "XP", 15)
			elseif prize.Short ~= "" then
				art = Menu.icon(tile, prize.Icon, mid, 56, 48)
				text(tile, mid, 95, w - 18, prize.Short, 17)
			else
				art = Menu.icon(tile, prize.Icon, mid, 68, 64)
			end
			WindowFx.card(tile, d, if today then art else nil)
			if today and art then
				beat(art)
			end
		end
	end

	local function drawGifts(s: RewardsData.Snapshot)
		title(ALL_Y + ALL_H / 2, "PLAY TIME", 24)
		drawClaimAll(s)
		for i, gift in s.Gifts do
			local x = LEFT + (i - 1) % COLS * (GIFT_W + GAP)
			local y = GIFT_Y + (i - 1) // COLS * (GIFT_H + GAP)
			local key, icon, short = `Gift{i}`, s.GiftIcon[i] or MonetizationConfig.Icons.Gift, s.GiftShort[i]
			local ready = gift.State == "ready"
			local tile = tileAt(
				x,
				y,
				GIFT_W,
				GIFT_H,
				if ready
					then function()
						RewardsData.claim("Gift", gift.Index, function()
							celebrate(key, x, y, GIFT_W, GIFT_H, icon, short)
						end)
					end
					else nil,
				if gift.State == "claimed" then "windowRewardsDone" else nil
			)
			local art: ImageLabel? = nil
			if gift.State == "claimed" then
				claimed(tile, key, icon, GIFT_W / 2, Menu.mid(GIFT_H), 54, 46)
			elseif s.GiftXp[i] then -- caixa e buff juntos
				art = Menu.icon(tile, icon, 34, 31, 46)
				Menu.icon(tile, UiConfig.BuffHud.Icons.Xp, 78, 31, 34)
				text(tile, 130, 31, 64, s.GiftXp[i], 15)
			elseif short ~= "" then
				art = Menu.icon(tile, icon, 36, 31, 42)
				text(tile, 110, 31, 100, if string.sub(short, -1) == "x" then `{short} XP` else short, 18)
			else
				art = Menu.icon(tile, icon, GIFT_W / 2, 31, 50)
			end
			if ready then
				text(tile, GIFT_W / 2, 69, GIFT_W - 30, "CLAIM", 18, LIGHT)
			elseif gift.State == "locked" then
				local bar = ProgressBar.new(tile, 11, 56, GIFT_W - 22, 25, ProgressBar.color("Reward"))
				bar.Set(1 - gift.Left / gift.Seconds, Rewards.clock(gift.Left))
				bars[i] = bar
			end
			WindowFx.card(tile, s.Login.Days + i, if ready then art else nil)
			if ready and art then
				beat(art)
			end
		end
	end

	local function render()
		body:ClearAllChildren()
		bars = {}
		local s = RewardsData.snapshot()
		shown = states(s)
		if not s.Ready then
			Menu.label(body, W / 2, H / 2, "LOADING...", 18)
			return
		end
		drawDays(s.Login)
		drawGifts(s)
	end

	window.OnOpen = function()
		choose(1)
		render()
	end
	RewardsData.onChanged(function()
		if window.IsOpen() then
			render()
		end
	end)

	-- a cada segundo com a janela aberta: contagem dos presentes; mudou de estado = desenha de novo
	local function tick()
		if not window.IsOpen() then
			return
		end
		local s = RewardsData.snapshot()
		if states(s) ~= shown then
			render()
			return
		end
		for i, bar in bars do
			local gift = s.Gifts[i]
			bar.Set(1 - gift.Left / gift.Seconds, Rewards.clock(gift.Left))
		end
	end
	return { Window = window, Tick = tick }
end

return RewardsMenu
