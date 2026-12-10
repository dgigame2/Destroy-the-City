--!strict
-- Janela REWARDS (aba única): login diário, presentes por tempo de jogo, metas do dia e vitrine do Starter Pack.
-- Números vêm de RewardsData (retenção, servidor). Medidas em px do mockup da janela (mesma escala do INDEX).
-- Texto: Menu.label já tem piso de 14 px na tela; por isso linhas curtas (cabem em ~24 letras).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Rewards = require(Shared.Logic.Rewards)

local Menu = require(script.Parent.Menu)
local RewardsData = require(script.Parent.RewardsData)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local icons = MonetizationConfig.Icons
local PW = 536
local LIGHT = Color3.fromRGB(228, 244, 255)
local YELLOW = Color3.fromRGB(255, 228, 90)
local GREEN = Color3.fromRGB(150, 255, 120)

local RewardsMenu = {}

export type Built = { Window: Menu.Window, Tick: () -> () }

local function soon()
	InterfaceController.toast("COMING SOON")
end

-- Botão com um texto no meio. theme "gray" = desligado (sem clique).
local function textButton(
	parent: Instance,
	theme: string,
	x: number,
	y: number,
	w: number,
	h: number,
	text: string,
	size: number,
	onClick: (() -> ())?
): TextButton
	local button = Menu.button(parent, theme, x, y, w, h, 12, onClick)
	Menu.label(button, w / 2, h / 2, text, size)
	return button
end

function RewardsMenu.build(onOpenShop: () -> ()): Built
	local window =
		Menu.window("REWARDS", icons.Chest, { { Name = "FREE", Icon = icons.Chest, Height = 940 } }, 760, 584)
	local pane = window.Panes[1]
	local giftTimes: { [number]: TextLabel } = {}
	local nextText: TextLabel? = nil
	local shown = "" -- estados dos presentes desenhados (se mudar com o tempo, desenha de novo)

	local function states(gifts: { Rewards.Gift }): string
		local list = {}
		for _, gift in gifts do
			table.insert(list, gift.State)
		end
		return table.concat(list, ",")
	end

	local function render()
		Menu.clear(pane)
		giftTimes = {}
		local s = RewardsData.snapshot()
		shown = states(s.Gifts)
		if not s.Ready then
			Menu.label(pane, PW / 2 + 6, 60, "LOADING...", 18)
			pane.CanvasSize = UDim2.fromOffset(0, 120)
			return
		end

		-- login diário
		local y = 6
		local login = Menu.block(pane, "navy", 6, y, PW, 170, 18, true)
		Menu.label(login, 16, 26, "DAILY LOGIN", 16, "l", YELLOW)
		Menu.label(login, 16, 64, `DAY {s.Login.Day} OF {s.Login.Days}   {s.Login.TodayText}`, 20, "l")
		for d = 1, s.Login.Days do
			local theme = if d < s.Login.Day then "green" elseif d == s.Login.Day then "orange" else "gray"
			Menu.block(login, theme, 16 + (d - 1) * 68, 96, 60, 18, 8)
		end
		Menu.label(login, 16, 140, `TOMORROW: {s.Login.TomorrowText}`, 14, "l", LIGHT)
		-- o servidor paga o login sozinho ao entrar: aqui só confirma (sem botão)
		textButton(login, "gray", PW - 176, 112, 160, 46, if s.Login.Claimable then "TODAY" else "COLLECTED", 16, nil)

		-- presentes por tempo de jogo (6, 3 por linha)
		y += 170 + 14
		local gifts = Menu.block(pane, "navy", 6, y, PW, 230, 18, true)
		Menu.label(gifts, 16, 26, "PLAY GIFTS", 16, "l", YELLOW)
		nextText = Menu.label(gifts, PW - 130, 26, "", 14, "c", LIGHT)
		for i, gift in s.Gifts do
			local col, row = (i - 1) % 3, (i - 1) // 3
			local x, ty = 10 + col * 176, 56 + row * 84
			local tile
			if gift.State == "ready" then
				tile = Menu.button(gifts, "green", x, ty, 164, 76, 12, function()
					RewardsData.claim("Gift", gift.Index)
				end)
				Menu.label(tile, 82, 22, s.GiftPrize[i] or `GIFT {i}`, 11)
				Menu.label(tile, 82, 54, "CLAIM", 16)
			else
				tile = Menu.block(gifts, if gift.State == "claimed" then "gray" else "dark", x, ty, 164, 76, 12)
				Menu.label(tile, 82, 22, s.GiftPrize[i] or `GIFT {i}`, 11)
				if gift.State == "claimed" then
					Menu.label(tile, 82, 54, "DONE", 16, "c", LIGHT)
				else
					giftTimes[i] = Menu.label(tile, 82, 54, Rewards.clock(gift.Left), 16)
				end
			end
		end

		-- metas do dia
		y += 230 + 14
		local goalsH = if s.Bonus then 364 else 290
		local goals = Menu.block(pane, "navy", 6, y, PW, goalsH, 18, true)
		Menu.label(goals, 16, 26, "DAILY GOALS", 16, "l", YELLOW)
		for i, goal in s.Goals do
			local row = Menu.block(goals, "dark", 10, 48 + (i - 1) * 76, 516, 68, 12)
			Menu.label(row, 14, 18, goal.Text, 13, "l")
			-- barra curta + prêmio ao lado (cabe antes do botão em x=376)
			local track = Menu.block(row, "navy", 14, 40, 170, 14, 7)
			local part = math.clamp(goal.Progress / goal.Target, 0, 1)
			if part > 0 then
				Menu.block(track, "orange", 0, 0, math.max(14, math.floor(170 * part)), 14, 7)
			end
			Menu.label(row, 194, 47, goal.Prize, 11, "l", GREEN)
			if goal.Claimed then
				textButton(row, "gray", 376, 11, 130, 46, "DONE", 15, nil)
			elseif Rewards.goalDone(goal) then
				textButton(row, "green", 376, 11, 130, 46, "CLAIM", 15, function()
					RewardsData.claim("Goal", goal.Index)
				end)
			else
				textButton(row, "gray", 376, 11, 130, 46, `{goal.Progress}/{goal.Target}`, 15, nil)
			end
		end

		-- bônus por pegar todas as metas do dia
		local bonus = s.Bonus
		if bonus then
			local row = Menu.block(goals, "dark", 10, 48 + 3 * 76, 516, 68, 12)
			Menu.label(row, 14, 18, "ALL GOALS BONUS", 13, "l", YELLOW)
			Menu.label(row, 14, 46, bonus.Prize, 12, "l", GREEN)
			if bonus.Claimed then
				textButton(row, "gray", 376, 11, 130, 46, "DONE", 15, nil)
			elseif bonus.Ready then
				textButton(row, "green", 376, 11, 130, 46, "CLAIM", 15, function()
					RewardsData.claim("Bonus")
				end)
			else
				textButton(row, "gray", 376, 11, 130, 46, "LOCKED", 15, nil)
			end
		end

		-- ganchos pagos (sem produto ainda): pegar tudo agora e trocar uma meta
		y += goalsH + 14
		textButton(pane, "purple", 6, y, 256, 50, "CLAIM ALL NOW", 13, soon)
		textButton(pane, "purple", 286, y, 256, 50, "SWAP A GOAL", 13, soon)
		y += 50 + 14

		-- vitrine do Starter Pack: só depois do 1º EVOLVE e enquanto não foi comprado
		if s.FirstEvolved and not s.StarterOwned then
			local pack = MonetizationConfig.Starter
			local card = Menu.block(pane, "orange", 6, y, PW, 110, 18, true)
			Menu.label(card, 16, 28, "STARTER PACK", 18, "l")
			Menu.label(card, 16, 70, `{pack.Scrap} SCRAP + {pack.Gears} GEARS`, 13, "l")
			textButton(card, "green", PW - 186, 30, 170, 50, `OPEN SHOP  {pack.Price}`, 13, onOpenShop)
			y += 110 + 14
		end
		pane.CanvasSize = UDim2.fromOffset(0, y)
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
		if states(s.Gifts) ~= shown then
			render()
			return
		end
		if nextText then
			nextText.Text = if s.Next then `NEXT GIFT {Rewards.clock(s.Next.Left)}` else "ALL GIFTS OPENED"
		end
		for i, label in giftTimes do
			label.Text = Rewards.clock(s.Gifts[i].Left)
		end
	end
	return { Window = window, Tick = tick }
end

return RewardsMenu
