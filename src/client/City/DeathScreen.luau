--!strict
-- Tela de morte que motiva (estudo GMTK/Cuphead: mostrar o quão perto você estava) e comemoração de quem matou.
--   Died (servidor -> vítima): "DESTROYED BY X (LV N)" + "você estava a 82% do LV 9" (ou "já dava para EVOLVE!").
--   Killed (servidor -> quem matou): som forte + tremida + segundos de bônus de XP.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OrbConfig = require(Shared.Config.OrbConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Pvp = require(Shared.Logic.Pvp)
local PvpConfig = require(Shared.Config.PvpConfig)
local Tornado = require(Shared.Logic.Tornado)
local Prices = require(Shared.Logic.Prices)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local Remotes = require(Shared.Remotes)

local Feedback = require(script.Parent.Parent.Feedback)
local UiConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)
local Tornadoes = require(Shared.Tornadoes)
local BigNotice = require(script.Parent.BigNotice)
local Style = require(script.Parent.Parent.Ui.Style)
local Menu = require(script.Parent.Parent.Ui.Menu)
local OfferFx = require(script.Parent.Parent.Ui.OfferFx)
local ShopFx = require(script.Parent.Parent.Ui.ShopFx)
local ProgressBar = require(script.Parent.Parent.Ui.ProgressBar)
local InterfaceController = require(script.Parent.Parent.Controllers.InterfaceController)

local DeathScreen = {}

local SECONDS = 5 -- tempo na tela (o renascimento leva mais ou menos isso)
local tcfg = TornadoConfig :: Tornado.Config
local pcfg = PvpConfig :: Pvp.Config
local localPlayer = Players.LocalPlayer

local holder: Frame
local fitScale: UIScale
local skullArt: GuiObject
local leaving: Tween? = nil
local title: TextLabel
local line: TextLabel
local progress: ProgressBar.Bar? = nil
local evolvePrice: TextLabel? = nil
local evolvePriceText = ""
local tip: TextLabel? = nil
local tipIndex = 0
local token = 0
local SIZE = Vector2.new(500, 380)
local SHORT_H = 330 -- tela baixa (UiConfig.CompactHeight): sem a linha da dica, o painel acaba logo abaixo do REVIVE
local subtitles: { TextLabel } = {} -- linhas de preço dos botões (UiConfig.DeathOffer)

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "DeathScreen"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- botões pintados (Menu.button) ficam por cima do painel
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	Style.flat(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	holder = Style.block("Death", "navy", UDim2.fromOffset(SIZE.X, SIZE.Y), 2, 22)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.56) -- abaixo do HUD do topo (EVOLVE e SKIP LVL)
	holder.Visible = false
	holder.Parent = gui
	-- celular curto: encolhe para caber (10/12). Abaixo do HUD (topo ~70 px) e acima da borda, sem passar de 1x
	local fit = Instance.new("UIScale")
	fit.Parent = holder
	fitScale = fit
	local function refit()
		local area = gui.AbsoluteSize
		-- celular curto (decisão do usuário 11/12): esconde a dica e sobe as linhas pequenas para 14 pt; não encolhe
		-- tanto o painel e o texto fica legível
		local short = area.Y < UiConfig.CompactHeight
		local h = if short then SHORT_H else SIZE.Y
		holder.Size = UDim2.fromOffset(SIZE.X, h)
		-- faixa livre: abaixo do HUD do topo (25% da altura) e acima da barra de vida e da coroa (15%)
		local top, bottom = area.Y * 0.25, area.Y * 0.15
		local full = math.clamp(math.min((area.X - 16) / SIZE.X, (area.Y - top - bottom) / h), 0.3, 1)
		-- piso 0.67: a linha do texto (18) continua com 12 px
		local free = area.Y - top - bottom + 16
		fit.Scale = UiLayout.span(
			Style.compact(full, UiConfig.WindowFloor),
			SIZE.X,
			h,
			area.X,
			free,
			UiConfig.WindowSpan.Death,
			0.67
		)
		holder.Position = UDim2.fromOffset(area.X / 2, (top + area.Y - bottom) / 2)
		if tip then
			tip.Visible = not short
		end
		for _, label in subtitles do
			label.TextSize =
				math.floor((if short then UiConfig.DeathOffer.Short else UiConfig.DeathOffer.Price) * 1.3 + 0.5) -- mesma conta do Menu.label
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	refit()
	local banner = Style.block("Banner", "red", UDim2.new(1, -32, 0, 52), 3, 14)
	banner.Position = UDim2.fromOffset(16, 14)
	banner.Parent = holder
	title = Style.label("Title", "", 21)
	title.Position = UDim2.fromOffset(34, 2)
	title.Size = UDim2.new(1, -44, 1, -10)
	title.TextScaled = true
	title.TextWrapped = false -- 1 linha: o texto encolhe para caber
	title.AutomaticSize = Enum.AutomaticSize.None -- senão o nome longo alarga o texto e corta
	title.ZIndex = 5
	local titleSize = Instance.new("UITextSizeConstraint")
	titleSize.MaxTextSize = 21
	titleSize.Parent = title
	title.Parent = banner
	progress = ProgressBar.new(holder, 45, 104, SIZE.X - 90, 26, ProgressBar.color("Death"), 4)
	local skull = Style.art("Skull", UiConfig.Icons.Skull, UDim2.fromOffset(72, 72), 8)
	skull.AnchorPoint = Vector2.new(0.5, 0.5)
	skull.Position = UDim2.fromOffset(12, 6)
	skull.Parent = holder
	skullArt = skull
	OfferFx.shine(banner, UDim.new(0, 14))
	line = Style.label("Line", "", 18)
	line.Position = UDim2.fromOffset(10, 70)
	line.Size = UDim2.new(1, -20, 0, 32)
	line.ZIndex = 5
	line.TextWrapped = true
	line.AutomaticSize = Enum.AutomaticSize.None
	line.Parent = holder
	-- Compras da tela de morte (o servidor entrega em Grants): REVIVE & EVOLVE em cima do REVIVE HERE
	local function find(key: string): ProductConfig.Product?
		for _, candidate in ProductConfig do
			if candidate.Key == key then
				return candidate
			end
		end
		return nil
	end
	local function buy(product: ProductConfig.Product?)
		if product and product.ProductId ~= 0 then
			MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
		else
			InterfaceController.toast("COMING SOON")
		end
	end
	local evolveProduct = find("ReviveEvolve")
	local evolveAvailable = evolveProduct ~= nil and evolveProduct.ProductId ~= 0
	local evolve = Menu.button(
		holder,
		if evolveAvailable then "shopBuy" else "shopBlocked",
		30,
		146,
		440,
		80,
		16,
		function()
			buy(evolveProduct)
		end
	)
	local evolveText = Menu.label(evolve, 220, 26, "REVIVE & EVOLVE", 20)
	local evolveCost = Menu.label(evolve, 220, 55, "", UiConfig.DeathOffer.Price)
	Style.shopCaption(evolveText, evolveAvailable)
	Style.shopCaption(evolveCost, evolveAvailable)
	evolvePrice = evolveCost
	table.insert(subtitles, evolveCost)
	local product = find("Revive")
	local reviveAvailable = product ~= nil and product.ProductId ~= 0
	local revive = Menu.button(
		holder,
		if reviveAvailable then "shopBuy" else "shopBlocked",
		30,
		238,
		440,
		70,
		14,
		function()
			buy(product)
		end
	)
	local reviveText = Menu.label(revive, 220, 22, "REVIVE HERE", 16)
	local reviveCost = Menu.label(revive, 220, 47, "SOON · GET YOUR LEVEL BACK", UiConfig.DeathOffer.Price)
	Style.shopCaption(reviveText, reviveAvailable)
	Style.shopCaption(reviveCost, reviveAvailable)
	if evolveAvailable then
		OfferFx.rainbow(evolve)
	end
	for button, available in { [evolve] = evolveAvailable, [revive] = reviveAvailable } do
		ShopFx.button(button)
		if available then
			OfferFx.shine(button, UDim.new(0, 14))
		end
	end
	table.insert(subtitles, reviveCost)
	tip = Style.label("Tip", "", 14)
	tip.Position = UDim2.fromOffset(20, 322)
	tip.Size = UDim2.new(1, -40, 0, 40)
	tip.TextColor3 = Color3.fromRGB(255, 226, 140)
	tip.TextWrapped = true
	tip.AutomaticSize = Enum.AutomaticSize.None
	tip.ZIndex = 5
	tip.Parent = holder
	refit()
	-- o preço da região chega depois de a tela existir: os dois textos se atualizam
	local function showPrices()
		if evolveProduct and evolveAvailable then
			local price = ReplicatedStorage:GetAttribute(Prices.attr(evolveProduct.Key))
			evolvePriceText = `{Style.Robux} {Prices.label(price, evolveProduct.PriceLabel)}`
		else
			evolvePriceText = "SOON"
		end
		if product and reviveAvailable then
			local price = ReplicatedStorage:GetAttribute(Prices.attr(product.Key))
			reviveCost.Text = `{Style.Robux} {Prices.label(price, product.PriceLabel)} · GET YOUR LEVEL BACK`
		end
	end
	showPrices()
	for _, offer in { evolveProduct, product } do
		ReplicatedStorage:GetAttributeChangedSignal(Prices.attr(offer.Key)):Connect(showPrices)
	end
end

-- Caveira + REVENGE em cima de quem te matou, até você acertar de volta, ele morrer/sair ou passar REVENGE_SECONDS.
local REVENGE_SECONDS = 60
local revenge: BillboardGui? = nil

local function clearRevenge()
	if revenge then
		revenge:Destroy()
		revenge = nil
	end
end

local function markRevenge(userId: number)
	clearRevenge()
	local target = Tornadoes.fromId(userId)
	local root = target and Tornadoes.root(target)
	if target == nil or root == nil then
		return
	end
	local mark = Instance.new("BillboardGui")
	mark.Name = "Revenge"
	mark.Adornee = root
	mark.AlwaysOnTop = true
	mark.Size = UDim2.fromOffset(120, 90)
	mark.StudsOffsetWorldSpace = Vector3.new(0, 14, 0)
	mark.MaxDistance = 1000
	local skull = Style.art("Skull", UiConfig.Icons.Skull, UDim2.fromOffset(60, 60), 2)
	skull.AnchorPoint = Vector2.new(0.5, 0)
	skull.Position = UDim2.fromScale(0.5, 0)
	skull.Parent = mark
	OfferFx.enter(skull)
	local text = Style.label("Text", "REVENGE", 22)
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.new(0.5, 0, 0, 62)
	text.Size = UDim2.new(1, 0, 0, 26)
	text.TextColor3 = Color3.fromRGB(255, 90, 90)
	text.Parent = mark
	mark.Parent = localPlayer:WaitForChild("PlayerGui")
	revenge = mark
	local mine = mark
	task.delay(REVENGE_SECONDS, function()
		if revenge == mine then
			clearRevenge()
		end
	end)
	root.AncestryChanged:Connect(function() -- vale para jogador e bot
		if revenge == mine and not root:IsDescendantOf(game) then
			clearRevenge()
		end
	end)
end

local function onDied(killer: any, level: any, lost: any, killerLevel: any, killerId: any)
	if type(killer) ~= "string" or type(level) ~= "number" or type(lost) ~= "number" then
		return
	end
	local pct = Pvp.deathProgress(tcfg, level, lost)
	local _, loss = Pvp.xpAfterDeath(pcfg, lost)
	title.Text = if type(killerLevel) == "number"
		then `DESTROYED BY {string.upper(killer)} (LV {killerLevel})`
		else `DESTROYED BY {string.upper(killer)}`
	line.Text = `You lost {math.floor(loss)} XP`
	if progress then
		progress.Set(pct / 100, `{pct}%`)
	end
	if type(killerId) == "number" then
		markRevenge(killerId)
	end
	-- REVIVE & EVOLVE: diz em que forma volta (sem forma liberada pelos rebirths, enche a barra, igual ao servidor)
	local rebirths = localPlayer:GetAttribute("Rebirths")
	local target = Tornado.skipTarget(tcfg, level, if type(rebirths) == "number" then rebirths else 0)
	if evolvePrice then
		evolvePrice.Text = if target
			then `{evolvePriceText} · {string.upper(tcfg.Forms[Tornado.form(tcfg, target)].Name)}`
			else `{evolvePriceText} · FULL XP BAR`
	end
	local tips = UiConfig.DeathTips
	tipIndex = tipIndex % #tips + 1
	if tip then
		tip.Text = tips[tipIndex]
	end
	token += 1
	local mine = token
	holder.Visible = true
	if leaving then
		leaving:Cancel()
		leaving = nil
	end
	OfferFx.enter(holder, fitScale.Scale)
	OfferFx.enter(skullArt)
	OfferFx.burst(holder, UDim2.fromOffset(12, 6))
	Feedback.shake(0.8, 0.4)
	task.delay(SECONDS, function()
		if token == mine then
			local scale = fitScale.Scale
			leaving = OfferFx.exit(holder, function()
				holder.Visible = false
				fitScale.Scale = scale
			end, scale)
		end
	end)
end

local function onKilled(victim: any, boostSeconds: any)
	if type(victim) ~= "string" or type(boostSeconds) ~= "number" then
		return
	end
	clearRevenge() -- vingança feita (ou morreu outro): some a caveira
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	Feedback.play("Kill", { World = if root then root.Position else nil, NoNumber = true })
	task.delay(0.25, Feedback.play, "KillReward", { NoNumber = true }) -- depois do estrondo
	-- bônus já ativo não renova (boostSeconds 0): mostra o tempo que ainda falta
	local untilAt = (localPlayer:GetAttribute("DestroyBoostUntil") :: number?) or 0
	local left = math.max(boostSeconds, untilAt - Workspace:GetServerTimeNow())
	if left >= 1 then
		local share = math.floor(pcfg.DestroyBoost.Share * 100 + 0.5)
		BigNotice.show(
			UiConfig.Icons.Skull,
			`KILL BONUS: +{share}% XP`,
			`YOU DESTROYED {string.upper(victim)} · {math.floor(left)}s`,
			OrbConfig.Notice.XpColor
		)
	end
end

function DeathScreen.init()
	build()
	Remotes.event(Remotes.Names.Events.Died).OnClientEvent:Connect(onDied)
	Remotes.event(Remotes.Names.Events.Killed).OnClientEvent:Connect(onKilled)
end

return DeathScreen
