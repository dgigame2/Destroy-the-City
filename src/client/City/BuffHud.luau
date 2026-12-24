--!strict
-- HUD dos buffs-orbs: uma ficha por buff ativo (ícone + tempo) e, na direita embaixo do painel QUESTS (City/QuestHud),
-- a oferta de compra discreta quando o servidor manda OrbOffer (amostra grátis já usada).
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
local Motion = require(script.Parent.Parent.Ui.Motion)
local Style = require(script.Parent.Parent.Ui.Style)
local HudFx = require(script.Parent.Parent.Ui.HudFx)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local look = UiConfig.BuffHud
local KINDS = { "Xp", "Build" }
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

	-- coluna na direita; a oferta
	local column = Instance.new("Frame")
	column.Name = "Column"
	column.BackgroundTransparency = 1
	column.AnchorPoint = Vector2.new(1, 0)
	column.Size = UDim2.fromOffset(look.W, 0)
	column.Parent = gui
	local fit = Instance.new("UIScale")
	fit.Parent = column

	-- buffs: fila de ícones grandes com o tempo embaixo ("0:43"), no canto de baixo à esquerda (no toque: logo acima
	-- da barra de HP, porque o canto é do analógico). Ícones provisórios em UiConfig.BuffHud.Icons.
	local icon = look.Icon
	-- celular: canto de baixo à esquerda, translúcido e sem pegar toque (não são clicáveis; o dedo do analógico passa)
	local touch = UserInputService.TouchEnabled
	local buffs: GuiObject = Instance.new(if touch then "CanvasGroup" else "Frame") :: any
	buffs.Name = "Buffs"
	buffs.BackgroundTransparency = 1
	buffs.AnchorPoint = Vector2.new(0, 1)
	buffs.Size = UDim2.fromOffset(0, icon + look.Time + 4)
	buffs.Parent = gui
	if touch then
		(buffs :: any).GroupTransparency = look.TouchFade
	end
	local buffsFit = Instance.new("UIScale")
	buffsFit.Parent = buffs
	local chips: { [string]: { Frame: Frame, Text: TextLabel, Mult: TextLabel, Icon: ImageLabel, Tip: TextLabel } } = {}
	for _, kind in KINDS do
		local chip = Menu.frame(buffs, 0, 0, icon, icon + look.Time + 4)
		chip.Name = "Buff" .. kind
		chip.Visible = false
		local box = Menu.block(chip, "dark", 0, 0, icon, icon, 12)
		local art = Menu.icon(box, look.Icons[kind], icon / 2, icon / 2, icon - 8)
		art.ZIndex = 3
		local mult = Menu.label(box, icon - 4, icon - 8, "", 11, "c", YELLOW)
		mult.AnchorPoint = Vector2.new(1, 0.5)
		mult.ZIndex = 4
		local time = Menu.label(chip, icon / 2, icon + 2 + look.Time / 2, "", look.Time / 1.3)
		-- dica do que o buff dá: PC = mouse em cima; celular = enquanto o dedo segura a ficha (solta, some). Fica na
		-- ScreenGui (não no CanvasGroup do celular, que cortaria o texto) e sobe a partir da ficha.
		local tip = Menu.label(gui, 0, 0, "", 13, "c", YELLOW)
		tip.AnchorPoint = Vector2.new(0, 1)
		tip.ZIndex = 10
		tip.Visible = false
		local function showTip(on: boolean)
			if on then
				local at = chip.AbsolutePosition - gui.AbsolutePosition
				tip.Position = UDim2.fromOffset(at.X, at.Y - 6)
			end
			tip.Visible = on
		end
		box.MouseEnter:Connect(function()
			showTip(not touch)
		end)
		box.MouseLeave:Connect(function()
			showTip(false)
		end)
		box.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch then
				showTip(true)
			end
		end)
		box.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch then
				showTip(false)
			end
		end)
		HudFx.idle(art)
		chips[kind] = { Frame = chip, Text = time, Mult = mult, Icon = art, Tip = tip }
	end

	for _, d in buffs:GetDescendants() do
		if d:IsA("GuiButton") then
			d.Active = false
			d.Interactable = false
		end
	end

	-- oferta: um botão só, "2x XP 30s" + "BUY" dentro (desliza da direita)
	local offer = Menu.frame(column, 0, 0, look.W, look.Offer)
	offer.Name = "Offer"
	offer.Visible = false
	local offerId = 0
	local offerAvailable = false
	local buy = Menu.button(offer, "shopBlocked", 0, 0, look.W, look.Offer, 16, function()
		if offerId > 0 then
			MarketplaceService:PromptProductPurchase(localPlayer, offerId)
		else
			InterfaceController.toast("COMING SOON")
		end
	end)
	local offerText = Menu.label(buy, look.W / 2, 22, "", 14)
	local buyText = Menu.label(buy, look.W / 2, 52, "BUY", 17)

	-- lugar: embaixo do painel de XP / QUESTS, encostado na direita
	local function place()
		fit.Scale = Style.compact(math.max(Style.hudScale(gui), look.MinScale), UiConfig.MinText / 14)
		local origin = gui.AbsolutePosition
		local top = look.Gap
		for _, path in { { "TornadoHud", "XpBar" }, { "QuestHud", "Panel" } } do
			local screen = playerGui:FindFirstChild(path[1])
			local item = screen and screen:FindFirstChild(path[2])
			if item and item:IsA("GuiObject") and screen:IsA("ScreenGui") and screen.Enabled and item.Visible then
				local right = item.AbsolutePosition.X + item.AbsoluteSize.X - origin.X
				-- só conta o que está na mesma faixa da direita (a coluna tem look.W de largura)
				if right > gui.AbsoluteSize.X - look.W * fit.Scale - look.Gap then
					top = math.max(top, item.AbsolutePosition.Y + item.AbsoluteSize.Y - origin.Y + look.Gap)
				end
			end
		end
		Motion.glide(
			column,
			UDim2.new(1, if UserInputService.TouchEnabled then -4 else -look.Gap, 0, top),
			`{gui.AbsoluteSize.X}x{gui.AbsoluteSize.Y}`
		)
	end
	Style.onResize(gui, place)

	-- enfileira os buffs ativos
	local function stack()
		local x = 0
		for _, kind in KINDS do
			local chip = chips[kind].Frame
			if chip.Visible then
				chip.Position = UDim2.fromOffset(x, 0)
				x += look.Icon + look.Gap
			end
		end
		buffs.Size = UDim2.fromOffset(math.max(x - look.Gap, 0), buffs.Size.Y.Offset)
		-- lugar dos buffs: canto de baixo à esquerda, rente à borda (no toque também: são só avisos, sem toque)
		local icons = math.max(Style.hudScale(gui), look.IconMinScale) -- ícone >= ~33 px no celular
		buffsFit.Scale = Style.compact(icons, look.IconMinScale)
		buffs.Position = UDim2.new(0, if touch then 4 else look.Gap, 1, if touch then -4 else -look.Gap)
	end

	local function refresh()
		local now = Workspace:GetServerTimeNow()
		local hidden = localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
		column.Visible = not hidden -- Visible, não Enabled: o Menu.focus liga/desliga as ScreenGuis
		for _, kind in KINDS do
			local mult = localPlayer:GetAttribute("Buff" .. kind)
			local untilAt = localPlayer:GetAttribute("Buff" .. kind .. "Until")
			local left = if type(untilAt) == "number" then untilAt - now else 0
			local active = type(mult) == "number" and mult > 1 and left > 0
			local chip = chips[kind]
			local appeared = active and not chip.Frame.Visible
			chip.Frame.Visible = active -- no tutorial também: só a oferta some
			if appeared then
				HudFx.react(chip.Frame)
			end
			if not active then
				chip.Tip.Visible = false -- o buff acabou com o dedo ainda na ficha
			end
			if active then
				chip.Mult.Text = multText(mult :: number)
				chip.Tip.Text = string.gsub(look.Tips[kind], "{m}", multText(mult :: number))
				if kind == "Xp" then
					chip.Icon.Image = if (mult :: number) < 2 then look.Icons.XpLow else look.Icons.Xp
				end
				chip.Text.Text = Rewards.clock(left)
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
		local available = offerId > 0
		if available ~= offerAvailable then
			offerAvailable = available
			Menu.repaint(buy, if available then "shopBuy" else "shopBlocked", 16)
		end
		Style.shopCaption(offerText, available)
		Style.shopCaption(buyText, available)
		buyText.Text = if available then "BUY" else "SOON"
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
	task.spawn(function()
		while true do
			place()
			refresh()
			task.wait(1)
		end
	end)
end

return BuffHud
