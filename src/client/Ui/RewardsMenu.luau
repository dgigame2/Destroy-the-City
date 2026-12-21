--!strict
-- Janela REWARDS com faixa de abas no topo: FREE GIFTS (presentes por tempo de jogo, aba padrão) e DAILY (login de 7 dias).
-- Metas do dia ficam no HUD (BuffHud) e o Starter Pack no botão da StarterHud.
-- Números vêm de RewardsData (retenção, servidor). Medidas em px do mockup da janela (mesma escala do INDEX).
-- Texto: Menu.label já tem piso de 14 px na tela; por isso linhas curtas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Rewards = require(Shared.Logic.Rewards)

local Menu = require(script.Parent.Menu)
local RewardsData = require(script.Parent.RewardsData)
local QualityTier = require(script.Parent.Parent.City.QualityTier)

local icons = MonetizationConfig.Icons
local look = UiConfig.RewardsMenu
local LIGHT = Color3.fromRGB(228, 244, 255)
local YELLOW = Color3.fromRGB(255, 228, 90)
local GREEN = Color3.fromRGB(150, 255, 120)

local W, H = 680, 392 -- janela menor = escala maior na tela do celular (texto de 12+ px)
local PANE_X, PANE_Y = 32, 164
local PW = W - 64 - 16 -- largura útil do painel (menos a barra de rolagem)
local TAB_W, TAB_H = 210, 58

local RewardsMenu = {}

export type Built = { Window: Menu.Window, Tick: () -> () }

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
		local streak = if login.Claimable then login.Day - 1 else login.Day
		local cw, gap = 76, 11
		for d = 1, login.Days do
			local x = (d - 1) * (cw + gap)
			local done = d < login.Day or (d == login.Day and not login.Claimable)
			local today = d == login.Day
			local theme = if done then "green" elseif today then "purple" else "navy"
			local card = Menu.block(pane, theme, x, 2, cw, 142, 14, today)
			local head = Menu.block(card, if today then "dark" else "navy", 5, 6, cw - 10, 26, 9)
			local dayText =
				Menu.label(head, (cw - 10) / 2, Menu.mid(26), `DAY {d}`, 12, "c", if today then YELLOW else LIGHT)
			Menu.fitText(dayText, cw - 10)
			dayText.Size = UDim2.fromOffset(dayText.Size.X.Offset, 19)
			dayText.TextScaled = true
			local prize = login.Cards[d]
			Menu.icon(card, prize.Icon, cw / 2, 66, if d == login.Days then 66 else 61)
			local prizeText = Menu.label(card, cw / 2, 111, prize.Short, 13)
			Menu.fitText(prizeText, cw)
			prizeText.TextScaled = true
			if done then
				Menu.label(card, cw / 2, 130, "DONE", 12, "c", GREEN)
			elseif today then
				Menu.label(card, cw / 2, 130, "TODAY", 12, "c", YELLOW)
			end
		end
		-- sequência
		local trackW = PW - 12
		local track = Menu.block(pane, "dark", 6, 149, trackW, 28, 8)
		if streak > 0 then
			Menu.block(track, "purple", 0, 0, math.max(16, math.floor(trackW * streak / login.Days)), 28, 8)
		end
		local streakText = Menu.label(track, trackW / 2, Menu.mid(28), `STREAK {streak} / {login.Days}`, 12)
		Menu.fitText(streakText, trackW)
		streakText.Size = UDim2.fromOffset(streakText.Size.X.Offset, 19)
		streakText.TextScaled = true
		-- o servidor paga o login ao entrar; o clique cobre quem ainda não recebeu (servidor ignora se já pego)
		local button = Menu.button(
			pane,
			if login.Claimable then "purple" else "gray",
			PW / 2 - 140,
			185,
			280,
			40,
			14,
			if login.Claimable
				then function()
					RewardsData.claim("Login")
				end
				else nil
		)
		local text = if login.Claimable then `CLAIM  {login.TodayText}` else `TOMORROW  {login.TomorrowText}`
		Menu.fitText(Menu.label(button, 140, 20, text, 14), 280)
		pane.CanvasSize = UDim2.fromOffset(0, 233)
	end

	local function drawGifts(s: RewardsData.Snapshot)
		Menu.label(pane, PW / 2, 11, "Get FREE rewards for playing!", 14, "c", YELLOW)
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
			-- A arte do presente tem prioridade; o icone do premio (caixa ou buff) so entra se o presente nao tiver arte.
			local size = g.Icon
			local art = (icons :: any)[`Gift{i}`] or s.GiftIcon[i] or icons.Gift
			local icon = Menu.icon(tile, art, th / 2, Menu.mid(th), size)
			icon.ZIndex = 4
			icon:SetAttribute("Base", size)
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
				Menu.label(tile, textX, Menu.mid(th), "CLAIM", 16, "c", YELLOW)
			elseif gift.State == "claimed" then
				Menu.label(tile, textX, Menu.mid(th), "OPENED", 14, "c", LIGHT)
			else
				giftTimes[i] = Menu.label(tile, textX, Menu.mid(th), Rewards.clock(gift.Left), 16)
			end
		end
		pane.CanvasSize = UDim2.fromOffset(0, 48 + 2 * (th + gy) - gy)
	end

	local function updateTabs(s: RewardsData.Snapshot)
		for i, button in tabButtons do
			Menu.repaint(button, if i == current then "purple" else "navy", 13)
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
		local button = Menu.button(root, "navy", x, 98, TAB_W, TAB_H, 13, function()
			current = i
			render()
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

	window.OnOpen = function()
		current = 1 -- sempre abre em FREE GIFTS
		render()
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
		if states(s.Gifts) ~= shown then
			render()
			return
		end
		updateTabs(s)
		for i, label in giftTimes do
			label.Text = Rewards.clock(s.Gifts[i].Left)
		end
	end
	return { Window = window, Tick = tick }
end

return RewardsMenu
