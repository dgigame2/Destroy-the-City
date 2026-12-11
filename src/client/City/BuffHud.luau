--!strict
-- HUD do canto de cima à direita: 1ª ficha = o SEU PODER (espada + dano/s, UiConfig.BuffHud.Power), depois os
-- buffs-orbs: uma ficha por buff ativo ("2x XP  0:42") na direita, embaixo do botão REWARDS (ou do painel
-- de XP), e a oferta de compra discreta quando o servidor manda OrbOffer (amostra grátis já usada).
-- Dados: atributos Buff<Kind> (multiplicador) e Buff<Kind>Until (fim, em workspace:GetServerTimeNow()) do jogador,
-- gravados pelo Match/OrbService. A compra é dev product (Id 0 = vendas desligadas: mostra "SOON").

local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OrbConfig = require(Shared.Config.OrbConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Rewards = require(Shared.Logic.Rewards)
local Remotes = require(Shared.Remotes)

local Menu = require(script.Parent.Parent.Ui.Menu)
local Style = require(script.Parent.Parent.Ui.Style)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)
local PowerTags = require(script.Parent.PowerTags)
local RewardsData = require(script.Parent.Parent.Ui.RewardsData)

local look = UiConfig.BuffHud
local KINDS = { "Xp", "Build" }
local KIND_TEXT = { Xp = "XP", Build = "BUILDING DMG" }
local YELLOW = Color3.fromRGB(255, 228, 90)

local BuffHud = {}

local localPlayer = Players.LocalPlayer

local function tierByName(name: string): any
	for _, tier in OrbConfig.Tiers do
		if tier.Name == name then
			return tier
		end
	end
	return nil
end

local function multText(mult: number): string
	return if mult == math.floor(mult) then `{mult}x` else string.format("%.1fx", mult)
end

function BuffHud.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "BuffHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1 -- abaixo da janela OBJECTS (WindClient, 2)
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- coluna na direita; a altura segue o que está visível (fichas + oferta)
	local column = Instance.new("Frame")
	column.Name = "Column"
	column.BackgroundTransparency = 1
	column.AnchorPoint = Vector2.new(1, 0)
	column.Size = UDim2.fromOffset(look.W, 0)
	column.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = column

	-- o seu PODER (ficha fixa, a primeira da coluna)
	local power = Menu.block(column, "dark", 0, 0, look.W, look.Chip, look.Chip / 2)
	power.Name = "Power"
	power.Visible = look.Power
	local powerRow = Instance.new("Frame")
	powerRow.BackgroundTransparency = 1
	powerRow.Size = UDim2.fromScale(1, 1)
	powerRow.ZIndex = 3
	powerRow.Parent = power
	local powerList = Instance.new("UIListLayout")
	powerList.FillDirection = Enum.FillDirection.Horizontal
	powerList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	powerList.VerticalAlignment = Enum.VerticalAlignment.Center
	powerList.Padding = UDim.new(0, 6)
	powerList.Parent = powerRow
	PowerTags.sword(powerRow, look.Chip - 12)
	local powerText = Style.heavy("Power", "", 26)
	powerText.AutomaticSize = Enum.AutomaticSize.X
	powerText.Size = UDim2.fromOffset(0, look.Chip - 10)
	powerText.TextColor3 = Color3.fromRGB(255, 200, 60)
	powerText.LayoutOrder = 2
	powerText.Parent = powerRow

	local chips: { [string]: { Frame: Frame, Text: TextLabel } } = {}
	for i, kind in KINDS do
		local chip = Menu.block(column, "dark", 0, (i - 1) * (look.Chip + look.Gap), look.W, look.Chip, look.Chip / 2)
		chip.Name = "Buff" .. kind
		chip.Visible = false
		chips[kind] = { Frame = chip, Text = Menu.label(chip, look.W / 2, look.Chip / 2, "", 16, "c", YELLOW) }
	end

	-- DAILY GOALS: uma linha compacta por meta, em px REAIS (fora do UIScale da coluna): texto + barra fina; meta pronta
	-- vira CLAIM verde, com área de toque invisível maior que a linha (Goal.Hit)
	local goalLook = look.Goal
	local goalsHolder = Instance.new("Frame")
	goalsHolder.Name = "Goals"
	goalsHolder.BackgroundTransparency = 1
	goalsHolder.AnchorPoint = Vector2.new(1, 0)
	goalsHolder.Size = UDim2.fromOffset(goalLook.W, 0)
	goalsHolder.Parent = gui
	local goalScale = Instance.new("UIScale") -- px reais no celular; cresce com a tela grande (PC fica como antes)
	goalScale.Parent = goalsHolder
	local rowGoal: { [number]: number } = {} -- linha da tela -> índice da meta no servidor
	local goalRows: { { Row: Frame, Text: TextLabel, Fill: Frame, Claim: TextButton } } = {}
	for i = 1, 3 do
		local row = Menu.block(goalsHolder, "dark", 0, 0, goalLook.W, goalLook.H, goalLook.H / 3)
		row.Name = "Goal" .. i
		row.Visible = false
		local text = Menu.label(row, 6, goalLook.H / 2 - 2, "", goalLook.Text / 1.3, "l")
		text.AutomaticSize = Enum.AutomaticSize.None
		text.Size = UDim2.fromOffset(goalLook.W - 12, goalLook.Text + 2)
		text.TextTruncate = Enum.TextTruncate.AtEnd
		local stroke = text:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = 1
		end
		local track =
			Menu.block(row, "navy", 6, goalLook.H - goalLook.Bar - 3, goalLook.W - 12, goalLook.Bar, goalLook.Bar / 2)
		local fill = Menu.block(track, "orange", 0, 0, goalLook.W - 12, goalLook.Bar, goalLook.Bar / 2)
		local claim = Menu.button(row, "green", 0, 0, goalLook.W, goalLook.H, goalLook.H / 3, function()
			RewardsData.claim("Goal", rowGoal[i] or i)
		end)
		claim.Visible = false
		local claimText = Menu.label(claim, goalLook.W / 2, goalLook.H / 2, "CLAIM", goalLook.Text / 1.3)
		local claimStroke = claimText:FindFirstChildOfClass("UIStroke")
		if claimStroke then
			claimStroke.Thickness = 1
		end
		-- área de toque maior que a linha (invisível); só existe com o CLAIM aparecendo
		local hit = Instance.new("TextButton")
		hit.Name = "Hit"
		hit.Text = ""
		hit.BackgroundTransparency = 1
		hit.AnchorPoint = Vector2.new(0.5, 0.5)
		hit.Position = UDim2.fromScale(0.5, 0.5)
		hit.Size = UDim2.new(1, 0, 0, goalLook.Hit)
		hit.ZIndex = 20
		hit.Parent = claim
		hit.Activated:Connect(function()
			RewardsData.claim("Goal", rowGoal[i] or i)
		end)
		goalRows[i] = { Row = row, Text = text, Fill = fill, Claim = claim }
	end

	-- oferta: um botão só, "2x XP 30s" + "BUY" dentro (desliza da direita)
	local offer = Menu.frame(column, 0, 0, look.W, look.Offer)
	offer.Name = "Offer"
	offer.Visible = false
	local offerId = 0
	local buy = Menu.button(offer, "green", 0, 0, look.W, look.Offer, 16, function()
		if offerId > 0 then
			MarketplaceService:PromptProductPurchase(localPlayer, offerId)
		else
			InterfaceController.toast("COMING SOON")
		end
	end)
	local offerText = Menu.label(buy, look.W / 2, 22, "", 14)
	local buyText = Menu.label(buy, look.W / 2, 52, "BUY", 15, "c", YELLOW)

	-- lugar: embaixo do botão REWARDS (ou do painel de XP), encostado na direita
	local function place()
		fit.Scale = math.max(Style.hudScale(gui), look.MinScale)
		local origin = gui.AbsolutePosition
		local top = look.Gap
		for _, path in { { "RewardsHud", "RewardsButton" }, { "TornadoHud", "XpBar" } } do
			local screen = playerGui:FindFirstChild(path[1])
			local item = screen and screen:FindFirstChild(path[2])
			if item and item:IsA("GuiObject") and screen:IsA("ScreenGui") and screen.Enabled then
				local right = item.AbsolutePosition.X + item.AbsoluteSize.X - origin.X
				-- só conta o que está na mesma faixa da direita (a coluna tem look.W de largura)
				if right > gui.AbsoluteSize.X - look.W * fit.Scale - look.Gap then
					top = math.max(top, item.AbsolutePosition.Y + item.AbsoluteSize.Y - origin.Y + look.Gap)
				end
			end
		end
		column.Position = UDim2.new(1, if UserInputService.TouchEnabled then -4 else -look.Gap, 0, top)
	end
	Style.onResize(gui, place)

	-- empilha as fichas visíveis e a oferta embaixo delas
	local function stack()
		local y = if power.Visible then look.Chip + look.Gap else 0
		for _, kind in KINDS do
			local chip = chips[kind].Frame
			chip.Visible = chip.Visible and not offer.Visible -- a oferta toma o lugar das fichas (cabe acima do SKILL)
			if chip.Visible then
				chip.Position = UDim2.fromOffset(0, y)
				y += look.Chip + look.Gap
			end
		end
		offer.Position = UDim2.fromOffset(offer.Position.X.Offset, y)
		if offer.Visible then
			y += look.Offer + look.Gap
		end
		-- metas do dia (px reais, embaixo das fichas): só aparecem se couberem acima dos botões de skill
		local keys = playerGui:FindFirstChild("PvpHud") and playerGui.PvpHud:FindFirstChild("Keys")
		local limit = if keys and keys:IsA("GuiObject") then keys.AbsolutePosition.Y else math.huge
		-- só as metas que importam agora: as prontas para pegar e a primeira em andamento (celular leve)
		local all = RewardsData.snapshot().Goals
		local goals, activeShown = {}, false
		for _, goal in all do
			if Rewards.goalDone(goal) and not goal.Claimed then
				table.insert(goals, goal)
			elseif not goal.Claimed and not activeShown then
				activeShown = true
				table.insert(goals, goal)
			end
		end
		goalScale.Scale = math.max(1, Style.hudScale(gui) / goalLook.Ref)
		local height = #goals * (goalLook.H + goalLook.Gap) * goalScale.Scale
		local top = column.AbsolutePosition.Y + y * fit.Scale
		local fits = top + height <= limit
		goalsHolder.Position = UDim2.fromOffset(
			column.AbsolutePosition.X + column.AbsoluteSize.X - gui.AbsolutePosition.X,
			top - gui.AbsolutePosition.Y
		)
		local gy = 0
		for i, view in goalRows do
			local goal = goals[i]
			view.Row.Visible = goal ~= nil and fits
			if goal and fits then
				view.Row.Position = UDim2.fromOffset(0, gy)
				rowGoal[i] = goal.Index
				gy += goalLook.H + goalLook.Gap
				local done = Rewards.goalDone(goal)
				view.Text.Text = goal.Text
				view.Text.TextColor3 = Color3.new(1, 1, 1)
				view.Fill.Size = UDim2.fromScale(math.clamp(goal.Progress / goal.Target, 0, 1), 1)
				view.Claim.Visible = done
				view.Text.Visible = not view.Claim.Visible
			end
		end
	end

	local function refresh()
		local now = Workspace:GetServerTimeNow()
		local hidden = localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
		gui.Enabled = not hidden
		powerText.Text = PowerTags.text(localPlayer)
		for _, kind in KINDS do
			local mult = localPlayer:GetAttribute("Buff" .. kind)
			local untilAt = localPlayer:GetAttribute("Buff" .. kind .. "Until")
			local left = if type(untilAt) == "number" then untilAt - now else 0
			local active = type(mult) == "number" and mult > 1 and left > 0
			local chip = chips[kind]
			chip.Frame.Visible = active
			if active then
				chip.Text.Text = `{multText(mult :: number)} {KIND_TEXT[kind]}  {Rewards.clock(left)}`
			end
		end
		stack()
	end

	local serial = 0
	local function hideOffer(id: number)
		if id ~= serial or not offer.Visible then
			return
		end
		serial += 1
		local mine = serial
		local out = TweenService:Create(
			offer,
			TweenInfo.new(look.Out, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromOffset(look.W + look.Gap * 2, offer.Position.Y.Offset) }
		)
		out.Completed:Connect(function()
			if mine == serial then
				offer.Visible = false
			end
		end)
		out:Play()
	end

	Remotes.event(Remotes.Names.Events.OrbOffer).OnClientEvent:Connect(function(name: string, label: string, id: number)
		if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
			return
		end
		local tier = tierByName(name)
		local seconds = tier and tier.Seconds
		offerText.Text = if seconds then `{label}  {seconds}s` else label
		offerId = if type(id) == "number" then id else 0
		buyText.Text = if offerId > 0 then "BUY" else "SOON"
		if offerId > 0 then
			task.spawn(function()
				local ok, info =
					pcall(MarketplaceService.GetProductInfo, MarketplaceService, offerId, Enum.InfoType.Product)
				if ok and info and info.PriceInRobux and offerId == id then
					buyText.Text = `BUY  {Style.Robux}{info.PriceInRobux}`
				end
			end)
		end
		serial += 1
		local mine = serial
		offer.Visible = true -- antes do refresh: as fichas de buff saem e a oferta pega o lugar delas
		place()
		refresh()
		local y = offer.Position.Y.Offset
		if GuiService.ReducedMotionEnabled then
			offer.Position = UDim2.fromOffset(0, y)
		else
			offer.Position = UDim2.fromOffset(look.W + look.Gap * 2, y)
			TweenService
				:Create(offer, TweenInfo.new(look.In, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(0, y) })
				:Play()
		end
		task.delay(look.OfferSeconds, hideOffer, mine)
	end)

	for _, kind in KINDS do
		localPlayer:GetAttributeChangedSignal("Buff" .. kind):Connect(refresh)
	end
	RewardsData.onChanged(refresh)
	task.spawn(function()
		while true do
			place()
			refresh()
			task.wait(1)
		end
	end)
end

return BuffHud
