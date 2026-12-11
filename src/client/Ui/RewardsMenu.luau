--!strict
-- Janela REWARDS com faixa de abas no topo: DAILY (login de 7 dias) e FREE GIFTS (presentes por tempo de jogo).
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

local function rarity(index: number, count: number): { Theme: string, Icon: number }
	local list = look.Rarity
	return list[math.clamp(math.ceil(index * #list / math.max(count, 1)), 1, #list)]
end

function RewardsMenu.build(_onOpenShop: () -> ()): Built
	local window = Menu.window("REWARDS", icons.Chest, { { Name = "FREE", Icon = icons.Chest, Height = 400 } }, W, H)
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
		{ Name = "DAILY", Icon = icons.Star },
		{ Name = "FREE GIFTS", Icon = icons.Chest },
	}
	local current = 1
	local tabButtons: { TextButton } = {}
	local tabDots: { Frame } = {}
	local giftTimes: { [number]: TextLabel } = {}
	local counter: TextLabel? = nil
	local pulsing: { ImageLabel } = {}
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
			local theme = if done then "green" elseif today then "orange" else "navy"
			local card = Menu.block(pane, theme, x, 2, cw, 104, 14, today)
			local head = Menu.block(card, if today then "dark" else "navy", 5, 5, cw - 10, 24, 9)
			Menu.label(head, (cw - 10) / 2, 12, `DAY {d}`, 13, "c", if today then YELLOW else LIGHT)
			Menu.icon(card, icons.Xp, cw / 2, 46, 28)
			local pct = if login.Day > 0 then math.floor(login.Pct * d / login.Day + 0.5) else 0
			Menu.label(card, cw / 2, 68, `+{pct}%`, 13)
			if done then
				Menu.label(card, cw / 2, 90, "DONE", 13, "c", GREEN)
			elseif today then
				Menu.label(card, cw / 2, 90, "TODAY", 13, "c", YELLOW)
			end
		end
		-- sequência
		local trackW = PW - 12
		local track = Menu.block(pane, "dark", 6, 114, trackW, 22, 11)
		if streak > 0 then
			Menu.block(track, "orange", 0, 0, math.max(22, math.floor(trackW * streak / login.Days)), 22, 11)
		end
		Menu.label(track, trackW / 2, 11, `STREAK {streak} / {login.Days}`, 13)
		-- o servidor paga o login sozinho ao entrar: o botão só confirma o estado (sem clique)
		local button =
			Menu.button(pane, if login.Claimable then "orange" else "gray", PW / 2 - 140, 144, 280, 44, 14, nil)
		Menu.label(
			button,
			140,
			21,
			if login.Claimable then `CLAIM  {login.TodayText}` else `TOMORROW  {login.TomorrowText}`,
			14
		)
		pane.CanvasSize = UDim2.fromOffset(0, 192)
	end

	local function drawGifts(s: RewardsData.Snapshot)
		Menu.label(pane, PW / 2, 11, "Get FREE rewards for playing!", 14, "c", YELLOW)
		counter = Menu.label(pane, PW / 2, 32, "", 13, "c", GREEN)
		local total = #s.Gifts
		local tw, th, gx, gy = 188, 66, 12, 8
		local left = (PW - (3 * tw + 2 * gx)) / 2
		for i, gift in s.Gifts do
			local col, row = (i - 1) % 3, (i - 1) // 3
			local x, y = left + col * (tw + gx), 48 + row * (th + gy)
			local r = rarity(i, total)
			local tile
			if gift.State == "ready" then
				tile = Menu.button(pane, r.Theme, x, y, tw, th, 14, function()
					RewardsData.claim("Gift", gift.Index)
				end)
			else
				tile = Menu.block(pane, if gift.State == "claimed" then "gray" else r.Theme, x, y, tw, th, 14)
			end
			local icon = Menu.icon(tile, icons.Chest, 34, th / 2, r.Icon)
			icon.ZIndex = 4
			icon:SetAttribute("Base", r.Icon)
			if gift.State == "claimed" then
				icon.ImageTransparency = 0.5
			elseif gift.State == "ready" then
				table.insert(pulsing, icon) -- pronto para pegar: o ícone pulsa (laço em build)
			end
			-- prêmio em até 2 linhas na zona à direita do ícone (a frase inteira é mais larga que o cartão)
			local prize = Menu.label(tile, 122, 19, s.GiftPrize[i] or `GIFT {i}`, 13, "c", LIGHT)
			prize.AutomaticSize = Enum.AutomaticSize.None
			prize.Size = UDim2.fromOffset(112, 36)
			prize.TextWrapped = true
			if gift.State == "ready" then
				Menu.label(tile, 120, 46, "CLAIM", 15, "c", YELLOW)
			elseif gift.State == "claimed" then
				Menu.label(tile, 120, 46, "DONE", 15, "c", LIGHT)
			else
				giftTimes[i] = Menu.label(tile, 120, 46, Rewards.clock(gift.Left), 15)
			end
		end
		pane.CanvasSize = UDim2.fromOffset(0, 48 + 2 * (th + gy))
	end

	local function updateTabs(s: RewardsData.Snapshot)
		for i, button in tabButtons do
			Menu.repaint(button, if i == current then "orange" else "navy", 13)
		end
		tabDots[1].Visible = s.Ready and s.Login.Claimable
		tabDots[2].Visible = s.Ready and count(s.Gifts, "ready") > 0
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
			drawDaily(s)
		else
			drawGifts(s)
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
		Menu.icon(button, tab.Icon, 30, TAB_H / 2, 36)
		Menu.label(button, 58, TAB_H / 2, tab.Name, 15, "l")
		local dot = Menu.block(button, "red", TAB_W - 20, -8, 26, 26, 13)
		dot.ZIndex = 8
		Menu.label(dot, 13, 13, "!", 14).ZIndex = 9
		dot.Visible = false
		tabButtons[i] = button
		tabDots[i] = dot
	end

	window.OnOpen = render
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
				local beat = math.sin(t * 6)
				for _, icon in pulsing do
					if icon.Parent then
						local size = (icon:GetAttribute("Base") :: number) * (1 + 0.1 * (beat + 1) / 2)
						icon.Size = UDim2.fromOffset(size, size)
						icon.Rotation = if low then 0 else beat * 8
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
