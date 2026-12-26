--!strict
-- Janela REWARDS numa tela só (exemplo aprovado: docs/exemplos/rewards-e-grupo.html): login de 7 dias em cima, presentes
-- por tempo de jogo embaixo. Fala por imagem: ícone, número curto e tempo; cor forte só no que dá para pegar agora.
-- O prêmio completo (minutos do buff, Gears junto da caixa) sai no aviso YOU GOT do RewardsData ao pegar.
-- Medidas em px do mockup da janela.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Rewards = require(Shared.Logic.Rewards)

local Menu = require(script.Parent.Menu)
local ProgressBar = require(script.Parent.ProgressBar)
local RewardsData = require(script.Parent.RewardsData)
local WindowFx = require(script.Parent.WindowFx)

local look = UiConfig.RewardsMenu
local LIGHT = Color3.fromHex("#F5F8FF")
local YELLOW = Color3.fromHex("#FFD36E")
local CHECK = Color3.fromHex("#5BE03A")

local W, H = 780, 444
local LEFT, GAP = 32, 8
local DAY_W, DAY_H, DAY_Y = 95, 104, 94
local GIFT_W, GIFT_H, GIFT_Y = 173, 98, 206
local COLS = 4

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
	local body = Menu.frame(root, 0, 0, W, H)
	body.Name = "Body"
	body.ZIndex = 2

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
			local info = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			TweenService:Create(scaled(icon, 1), info, { Scale = look.Beat }):Play()
		end
	end

	local function tileAt(x: number, y: number, w: number, h: number, onClaim: (() -> ())?, theme: string?): GuiObject
		return if onClaim
			then Menu.button(body, "orange", x, y, w, h, 14, onClaim)
			else Menu.block(body, theme or "windowRewardsTile", x, y, w, h, 14)
	end

	local function drawDays(login: any)
		for d = 1, login.Days do
			local x, key, prize = LEFT + (d - 1) * (DAY_W + GAP), `Day{d}`, login.Cards[d]
			local today = d == login.Day and login.CanClaim
			local tile = tileAt(
				x,
				DAY_Y,
				DAY_W,
				DAY_H,
				if today
					then function()
						RewardsData.claim("Login", nil, function()
							celebrate(key, x, DAY_Y, DAY_W, DAY_H, prize.Icon, prize.Short)
						end)
					end
					else nil,
				if d == login.Days then "windowRewardsBig" else "windowRewardsDay"
			)
			local mid = DAY_W / 2
			text(tile, mid, 18, DAY_W - 22, if today then "CLAIM" else `DAY {d}`, 14, if today then YELLOW else LIGHT)
			local art: ImageLabel? = nil
			if d < login.Day or (d == login.Day and not login.Claimable) then
				claimed(tile, key, prize.Icon, mid, 60, 48, 40)
			elseif prize.Short ~= "" then
				art = Menu.icon(tile, prize.Icon, mid, 49, 42)
				text(tile, mid, 82, DAY_W - 26, prize.Short, 15)
			else
				art = Menu.icon(tile, prize.Icon, mid, 61, 58)
			end
			WindowFx.card(tile, d, if today then art else nil)
			if today and art then
				beat(art)
			end
		end
	end

	local function drawGifts(s: RewardsData.Snapshot)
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
					else nil
			)
			local art: ImageLabel? = nil
			if gift.State == "claimed" then
				claimed(tile, key, icon, GIFT_W / 2, Menu.mid(GIFT_H), 58, 46)
			elseif short ~= "" then
				art = Menu.icon(tile, icon, 54, 35, 46)
				text(tile, 121, 35, 70, short, 20)
			else
				art = Menu.icon(tile, icon, GIFT_W / 2, 35, 50)
			end
			if ready then
				text(tile, GIFT_W / 2, 75, GIFT_W - 30, "CLAIM", 18, YELLOW)
			elseif gift.State == "locked" then
				local bar = ProgressBar.new(tile, 11, 62, GIFT_W - 22, 25, ProgressBar.color("Reward"))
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

	window.OnOpen = render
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
