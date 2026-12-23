--!strict
-- Janela REWARDS com faixa de abas no topo: FREE GIFTS (presentes por tempo de jogo, aba padrão) e DAILY (login de 7 dias).
-- Metas do dia ficam no HUD (BuffHud) e o Starter Pack no botão da StarterHud.
-- Números vêm de RewardsData (retenção, servidor). Medidas em px do mockup da janela (mesma escala do INDEX).
-- Texto: Menu.label já tem piso de 14 px na tela; por isso linhas curtas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local RetentionConfig = require(Shared.Config.RetentionConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Retention = require(Shared.Logic.Retention)
local Rewards = require(Shared.Logic.Rewards)

local Menu = require(script.Parent.Menu)
local ProgressBar = require(script.Parent.ProgressBar)
local RewardsData = require(script.Parent.RewardsData)
local WindowFx = require(script.Parent.WindowFx)
local QualityTier = require(script.Parent.Parent.City.QualityTier)

local icons = MonetizationConfig.Icons
local look = UiConfig.RewardsMenu
local LIGHT = Color3.fromHex("#F5F8FF")
local YELLOW = Color3.fromHex("#FFD36E")
local GREEN = Color3.fromHex("#82DFCC")

local W, H = 680, 392 -- janela menor = escala maior na tela do celular (texto de 12+ px)
local PANE_X, PANE_Y = 32, 164
local PW = W - 64 - 16 -- largura útil do painel (menos a barra de rolagem)
local TAB_W, TAB_H = 210, 58

local RewardsMenu = {}

export type Built = { Window: Menu.Window, Tick: () -> (), OpenDaily: () -> () }

function RewardsMenu.build(_onOpenShop: () -> ()): Built
	local window =
		Menu.window("REWARDS", icons.Rewards, { { Name = "FREE", Icon = icons.Rewards, Height = 400 } }, W, H, "purple")
	local root = window.Root
	local pane = window.Panes[1]
	-- o menu padrão põe as abas na lateral; aqui a faixa fica no topo e o painel ocupa a largura toda
	for _, child in root:GetChildren() do
		if child:IsA("TextButton") and child.Name ~= "Close" then
			child.Visible = false
		end
	end
	pane.Position = UDim2.fromOffset(PANE_X, PANE_Y)
	pane.Size = UDim2.fromOffset(W - 64, H - PANE_Y - 28)

	local tabs = {
		{ Name = "FREE GIFTS", Icon = icons.FreeGifts },
		{ Name = "DAILY", Icon = icons.DailyTab },
	}
	local current = 1
	local tabButtons: { TextButton } = {}
	local tabDots: { Frame } = {}
	local giftTimes: { [number]: TextLabel } = {}
	local counter: TextLabel? = nil
	local pulsing: { { Icon: ImageLabel, Halo: Frame, Phase: number } } = {}
	local shown = "" -- estados dos presentes desenhados (se mudar com o tempo, desenha de novo)
	local shownCanClaim = false

	local function states(gifts: { Rewards.Gift }): string
		local list = {}
		for _, gift in gifts do
			table.insert(list, gift.State)
		end
		return table.concat(list, ",")
	end

	local function count(gifts: { Rewards.Gift }, state: string): number
		local n = 0
		for _, gift in gifts do
			if gift.State == state then
				n += 1
			end
		end
		return n
	end

	local function drawDaily(s: RewardsData.Snapshot)
		local login = s.Login
		shownCanClaim = login.CanClaim
		local streak = if login.Claimable then login.Day - 1 else login.Day
		local cw, gap = 76, 11 -- tudo cabe nos 200 px do painel (H - PANE_Y - 28): a aba DAILY não rola
		for d = 1, login.Days do
			local x = (d - 1) * (cw + gap)
			local done = d < login.Day or (d == login.Day and not login.Claimable)
			local today = d == login.Day
			local theme = if done then "green" elseif today then "purple" else "windowRewardsTile"
			local card = Menu.block(pane, theme, x, 2, cw, 118, 14, today)
			local head = Menu.block(card, if today then "dark" else "windowRewardsTile", 5, 5, cw - 10, 24, 9)
			local dayText =
				Menu.label(head, (cw - 10) / 2, Menu.mid(24), `DAY {d}`, 12, "c", if today then YELLOW else LIGHT)
			Menu.fitText(dayText, cw - 10)
			dayText.Size = UDim2.fromOffset(dayText.Size.X.Offset, 19)
			dayText.TextScaled = true
			local prize = login.Cards[d]
			local art = Menu.icon(card, prize.Icon, cw / 2, 54, if d == login.Days then 48 else 44)
			WindowFx.card(card, d, if done then nil else art)
			local prizeText = Menu.label(card, cw / 2, 87, prize.Short, 13)
			Menu.fitText(prizeText, cw)
			prizeText.TextScaled = true
			if done then
				Menu.label(card, cw / 2, 104, "DONE", 12, "c", GREEN)
			elseif today then
				Menu.label(card, cw / 2, 104, "TODAY", 12, "c", YELLOW)
			end
		end
		-- sequência: centrada embaixo dos cartões
		local rowW = login.Days * (cw + gap) - gap
		local meter = ProgressBar.new(pane, 10, 123, rowW - 20, 27, ProgressBar.color("Streak"))
		meter.Set(streak / login.Days, `STREAK {streak} / {login.Days}`)
		-- A recompensa só é entregue no clique CLAIM; o servidor recusa se o dia já foi resgatado.
		local button = Menu.button(
			pane,
			if login.CanClaim then "purple" else "gray",
			PW / 2 - 140,
			153,
			280,
			44,
			14,
			if login.CanClaim
				then function()
					RewardsData.claim("Login")
				end
				else nil
		)
		local text = if login.CanClaim
			then `CLAIM  {login.TodayText}`
			elseif login.Claimable then "ENTER MATCH TO CLAIM"
			else `TOMORROW  {login.TomorrowText}`
		Menu.fitText(Menu.label(button, 140, Menu.mid(44), text, 14), 280)
		if login.CanClaim then
			WindowFx.card(button, 0)
		end
		pane.CanvasSize = UDim2.fromOffset(0, 198)
	end

	local function drawGifts(s: RewardsData.Snapshot)
		-- antes de sair o jogador vê quanto ganha fora (rebirth 1+; antes disso o Scrap ainda não abriu)
		local rate = Retention.offlineRate(
			RetentionConfig :: any,
			(Players.LocalPlayer:GetAttribute("Rebirths") :: number?) or 0
		)
		local headline = if rate > 0
			then `OFFLINE: +{rate} SCRAP/h (MAX {RetentionConfig.Offline.MaxSeconds // 3600}h)`
			else "Get FREE rewards for playing!"
		Menu.fitText(Menu.label(pane, PW / 2, 11, headline, 14, "c", YELLOW), PW)
		counter = Menu.label(pane, PW / 2, 32, "", 13, "c", GREEN)
		local g = look.Gift
		local cols = 4 -- 8 presentes em 2 linhas, sem rolagem
		local tw, th, gx, gy = 144, 72, 8, 6
		local left = (PW - (cols * tw + (cols - 1) * gx)) / 2
		local textX = th + (tw - th) / 2 -- centro do resto do cartão, depois do quadrado da imagem
		for i, gift in s.Gifts do
			local col, row = (i - 1) % cols, (i - 1) // cols
			local x, y = left + col * (tw + gx), 48 + row * (th + gy)
			local band = (look.Band :: any)[s.GiftBand[i] or "Base"]
			local tile
			if gift.State == "ready" then
				tile = Menu.button(pane, band, x, y, tw, th, 14, function()
					RewardsData.claim("Gift", gift.Index)
				end)
			else
				tile = Menu.block(pane, if gift.State == "claimed" then "gray" else band, x, y, tw, th, 14)
			end
			-- Todo cartao mostra so o presente (sem revelar o premio); o premio aparece no aviso ao pegar.
			local size = g.Icon
			local art = (icons :: any)[`Gift{i}`] or icons.Gift
			local icon = Menu.icon(tile, art, th / 2, Menu.mid(th), size)
			icon.ZIndex = 4
			icon:SetAttribute("Base", size)
			WindowFx.card(tile, i)
			if gift.State == "claimed" then
				icon.ImageTransparency = g.Opened
			elseif gift.State == "ready" then
				-- pronto: halo atrás + pulso/balanço defasado por presente (laço em build)
				local halo = Instance.new("Frame")
				halo.Name = "Halo"
				halo.AnchorPoint = Vector2.new(0.5, 0.5)
				halo.Position = icon.Position
				halo.Size = UDim2.fromOffset(size * g.HaloSize, size * g.HaloSize)
				halo.BackgroundColor3 = Color3.fromRGB(g.HaloColor[1], g.HaloColor[2], g.HaloColor[3])
				halo.BackgroundTransparency = g.HaloMax
				halo.ZIndex = 3
				halo.Parent = tile
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(1, 0)
				round.Parent = halo
				table.insert(pulsing, { Icon = icon, Halo = halo, Phase = i * g.Phase })
			else
				icon.ImageTransparency = g.Waiting -- ainda contando: parado e apagado
			end
			-- estado à direita da imagem: CLAIM / contagem / OPENED
			if gift.State == "ready" then
				Menu.fitText(Menu.label(tile, textX, Menu.mid(th), "CLAIM", 16, "c", YELLOW), tw - th - 8)
			elseif gift.State == "claimed" then
				Menu.fitText(Menu.label(tile, textX, Menu.mid(th), "OPENED", 14, "c", LIGHT), tw - th - 8)
			else
				giftTimes[i] = Menu.label(tile, textX, Menu.mid(th), Rewards.clock(gift.Left), 16)
			end
		end
		pane.CanvasSize = UDim2.fromOffset(0, 48 + 2 * (th + gy) - gy)
	end

	local function updateTabs(s: RewardsData.Snapshot)
		for i, button in tabButtons do
			Menu.repaint(button, if i == current then "purple" else "windowRewardsTile", 13)
		end
		tabDots[1].Visible = s.Ready and count(s.Gifts, "ready") > 0
		tabDots[2].Visible = s.Ready and s.Login.Claimable
	end

	local function render()
		Menu.clear(pane)
		giftTimes = {}
		pulsing = {}
		counter = nil
		local s = RewardsData.snapshot()
		shown = states(s.Gifts)
		updateTabs(s)
		if not s.Ready then
			Menu.label(pane, PW / 2, 60, "LOADING...", 18)
			pane.CanvasSize = UDim2.fromOffset(0, 120)
			return
		end
		if current == 1 then
			drawGifts(s)
		else
			drawDaily(s)
		end
		if counter then
			counter.Text = `{count(s.Gifts, "claimed")}/{#s.Gifts} Gifts Claimed`
		end
	end

	-- faixa de abas: ícone + nome, aba ativa em laranja; bolinha vermelha "!" quando há o que pegar
	for i, tab in tabs do
		local x = PANE_X + (i - 1) * (TAB_W + 12)
		local button = Menu.button(root, "windowRewardsTile", x, 98, TAB_W, TAB_H, 13, function()
			current = i
			render()
			WindowFx.enter(root)
		end)
		Menu.icon(button, tab.Icon, 30, Menu.mid(TAB_H), 36)
		Menu.label(button, 58, Menu.mid(TAB_H), tab.Name, 15, "l")
		local dot = Menu.block(button, "red", TAB_W - 20, -8, 26, 26, 13)
		dot.ZIndex = 8
		Menu.label(dot, 13, 13, "!", 14).ZIndex = 9
		dot.Visible = false
		tabButtons[i] = button
		tabDots[i] = dot
	end

	local nextTab = 1
	window.OnOpen = function()
		current = nextTab
		nextTab = 1 -- abertura manual continua sendo FREE GIFTS
		render()
	end
	local function openDaily()
		nextTab = 2
		window.Open()
	end
	RewardsData.onChanged(function()
		if window.IsOpen() then
			render()
		end
	end)

	-- pulso dos presentes prontos (laço leve; no tier Low roda a 15/s e sem balanço)
	task.spawn(function()
		local t = 0
		while root.Parent do
			local low = QualityTier.current().Name == "Low"
			t += task.wait(if low then 1 / 15 else 1 / 30)
			if root.Visible then
				local g = look.Gift
				for _, item in pulsing do
					local icon = item.Icon
					if icon.Parent then
						-- cada presente com a sua fase: não pulsam juntos
						local beat = math.sin(t * g.Speed + item.Phase)
						local up = (beat + 1) / 2
						local size = (icon:GetAttribute("Base") :: number) * (1 + g.Pulse * up)
						icon.Size = UDim2.fromOffset(size, size)
						icon.Rotation = if low then 0 else beat * g.Sway
						item.Halo.Visible = not low
						item.Halo.BackgroundTransparency = g.HaloMax - (g.HaloMax - g.HaloMin) * up
					end
				end
			end
		end
	end)

	-- a cada segundo com a janela aberta: contagem dos presentes; mudou de estado = desenha de novo
	local function tick()
		if not window.IsOpen() then
			return
		end
		local s = RewardsData.snapshot()
		if states(s.Gifts) ~= shown or (current == 2 and s.Login.CanClaim ~= shownCanClaim) then
			render()
			return
		end
		updateTabs(s)
		for i, label in giftTimes do
			label.Text = Rewards.clock(s.Gifts[i].Left)
		end
	end
	return { Window = window, Tick = tick, OpenDaily = openDaily }
end

return RewardsMenu
