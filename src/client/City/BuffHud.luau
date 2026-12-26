--!strict
-- HUD dos buffs-orbs: uma ficha por buff ativo (ícone + tempo) e a janela de compra quando o servidor manda OrbOffer
-- (orb rara, ou amostra grátis já usada).
-- Dados: atributos Buff<Kind> (multiplicador) e Buff<Kind>Until (fim, em workspace:GetServerTimeNow()) do jogador,
-- gravados pelo Match/OrbService. A compra é dev product (Id 0 = vendas desligadas: mostra "SOON").

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Rewards = require(Shared.Logic.Rewards)
local Remotes = require(Shared.Remotes)

local Menu = require(script.Parent.Parent.Ui.Menu)
local PassModal = require(script.Parent.Parent.Ui.PassModal)
local Style = require(script.Parent.Parent.Ui.Style)
local HudFx = require(script.Parent.Parent.Ui.HudFx)

local look = UiConfig.BuffHud
local KINDS = { "Xp", "Build", "AdminXp", "AdminScrap" }
local EVENTS: { [string]: any } = {} -- eventos ADMIN do servidor (fim em ReplicatedStorage "<Key>Until")
for _, def in MonetizationConfig.Admin do
	EVENTS[def.Key] = def
end
local YELLOW = Color3.fromRGB(255, 228, 90)

local BuffHud = {}

local localPlayer = Players.LocalPlayer
local openOffer: ((name: string, id: number) -> ())? = nil

-- Abre a janela de compra do buff `name` (OrbConfig.Tiers) sem encostar na orb: clique na faixa (OrbStrip).
function BuffHud.offer(name: string)
	for _, product in ProductConfig do
		if product.Key == name and openOffer then
			openOffer(name, product.ProductId)
		end
	end
end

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

	local fit = Instance.new("UIScale") -- só a medida da tela (as fichas copiam)
	local function place()
		fit.Scale = Style.compact(math.max(Style.hudScale(gui), look.MinScale), UiConfig.MinText / 14)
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
		for _, kind in KINDS do
			local event = EVENTS[kind]
			local mult = if event then event.Mult else localPlayer:GetAttribute("Buff" .. kind)
			local untilAt = if event
				then ReplicatedStorage:GetAttribute(kind .. "Until")
				else localPlayer:GetAttribute("Buff" .. kind .. "Until")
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

	-- janela de compra no estilo do SPRINT, no meio da tela (nada no canto); fecha sozinha quando o buff chega
	local closeOffer: (() -> ())? = nil
	local offerKind, offerMult = "", 0
	for _, kind in KINDS do
		localPlayer:GetAttributeChangedSignal("Buff" .. kind):Connect(function()
			local mult = localPlayer:GetAttribute("Buff" .. kind)
			if closeOffer and kind == offerKind and type(mult) == "number" and mult >= offerMult then
				closeOffer()
				closeOffer = nil
			end
		end)
	end
	local function offer(name: string, id: number)
		local tier = tierByName(name)
		local function decline() -- orb rara sem compra: o servidor devolve ao chão (ignora se não era ela)
			Remotes.event(Remotes.Names.Events.OrbDecline):FireServer()
		end
		if
			localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true
			or not tier
			or type(id) ~= "number"
			or id <= 0
		then
			decline()
			return
		end
		offerKind, offerMult = tier.Kind, tier.Mult
		task.spawn(function()
			local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, Enum.InfoType.Product)
			local price = if ok and info and info.PriceInRobux then tostring(info.PriceInRobux) else ""
			local build = tier.Kind == "Build"
			closeOffer = PassModal.product(
				tier.Label,
				if build then look.Icons.Build else look.Icons.Xp,
				if build
					then `{tier.Mult}x damage to buildings for {tier.Seconds} seconds!`
					else `{tier.Label} for {tier.Seconds} seconds!`,
				price,
				function()
					MarketplaceService:PromptProductPurchase(localPlayer, id)
				end,
				decline
			)
		end)
	end
	openOffer = offer
	Remotes.event(Remotes.Names.Events.OrbOffer).OnClientEvent
		:Connect(function(name: string, _label: string, id: number)
			offer(name, id)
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
