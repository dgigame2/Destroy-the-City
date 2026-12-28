--!strict
-- Menu da esquerda: SHOP largo em cima, grade 2x2 embaixo (OBJECTS | INDEX, SETTINGS | REWARDS; UiLayout.leftMenu).
-- OBJECTS vem do WindClient e REWARDS do RewardsController (casa RewardsSlot). Teclas de abrir e as janelas.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local TutorialConfig = require(Shared.Config.TutorialConfig)
local UiConfig = require(Shared.Config.UiConfig)
local UiLayout = require(Shared.Logic.UiLayout)

local Style = require(script.Parent.Parent.Ui.Style)
local Hud = require(script.Parent.Parent.Ui.HudStyle)
local MenuFx = require(script.Parent.Parent.Ui.MenuFx)
local Menu = require(script.Parent.Parent.Ui.Menu)
local ShopMenu = require(script.Parent.Parent.Ui.ShopMenu)
local IndexMenu = require(script.Parent.Parent.Ui.IndexMenu)
local SettingsMenu = require(script.Parent.Parent.Ui.SettingsMenu)
local Options = require(script.Parent.Parent.Options)
local PaintballOffer = require(script.Parent.Parent.Ui.PaintballOffer)
local RebirthGuide = require(script.Parent.Parent.City.RebirthGuide)

local icons = MonetizationConfig.Icons
local localPlayer = Players.LocalPlayer

local MenuController = {}

local built: { [string]: Menu.Window } = {}
local indexHit: GuiObject? = nil

-- Abre uma janela pelo nome ("Shop", "Index", "Settings"); usado por outras telas (vitrine do Starter na REWARDS).
function MenuController.open(name: string)
	local window = built[name]
	if window then
		window.Open()
	end
end

-- Selo do INDEX (bolinha sem texto). Ainda não há regra de "algo novo no INDEX": quem tiver o sinal chama isto.
function MenuController.indexNew(on: boolean)
	if indexHit then
		MenuFx.badge(indexHit, "dot", if on then 1 else 0)
	end
end

function MenuController.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuButtons"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	gui.Parent = playerGui

	-- grade: origem em x=6/10 e y = centro da 1ª fileira (UiLayout.hudDock); casas em UiLayout.leftMenu
	local grid = Instance.new("Frame")
	grid.Name = "Grid" -- RewardsController põe o REWARDS na casa RewardsSlot
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.fromOffset(0, 0)
	grid.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = grid

	local openBundle: (string) -> ()
	local openFree: (string?) -> ()
	local index: TextButton
	local indexWindow, manageSkin = IndexMenu.build(function(bundleKey)
		openBundle(bundleKey)
	end, function(formName)
		openFree(formName)
	end)
	local _, openReward = PaintballOffer.build(function()
		manageSkin("Paintball", not index.Visible)
	end)
	openFree = openReward
	local freeSkin, setFreeSkinRoom = PaintballOffer.shortcut(gui, function()
		openFree(nil)
	end, function()
		manageSkin("Paintball", not index.Visible)
	end)
	local freeScale = Instance.new("UIScale")
	freeScale.Parent = freeSkin
	local bannerW, bannerH = PaintballOffer.Width, PaintballOffer.Height
	local shopWindow, open = ShopMenu.build(manageSkin)
	openBundle = open
	local windows = {
		Shop = shopWindow,
		Index = indexWindow,
		Settings = SettingsMenu.build(),
	}
	built = windows
	local function toggle(window: Menu.Window)
		if window.IsOpen() then
			window.Close()
		else
			window.Open()
		end
	end
	-- clique no botão: abre com atraso (burst visível); atalho de teclado continua instantâneo
	local function clickToggle(window: Menu.Window)
		if window.IsOpen() then
			window.Close()
		else
			MenuFx.later(window.Open)
		end
	end

	local lp = UiConfig.LowPoly
	local function button(
		theme: string,
		icon: string,
		text: string,
		window: Menu.Window,
		order: number,
		activate: (() -> ())?
	): TextButton
		local hit = Hud.button(grid, theme, 0, 0, lp.Cell, lp.Radius, activate or function()
			clickToggle(window)
		end)
		hit.Name = text
		MenuFx.mark(hit, icon)
		MenuFx.wire(hit, Hud.shortcut(hit, icon, text), text, order)
		return hit
	end
	-- SHOP largo: cesta grande à esquerda (passa um pouco da borda) e "SHOP" levemente à direita do centro
	local sc = UiConfig.LeftMenu.Shop
	local shopRect = UiLayout.leftMenu(false, lp).Shop
	local shop = Hud.button(grid, "top", 0, 0, lp.Cell, lp.Radius, function()
		clickToggle(windows.Shop)
	end)
	shop.Name = "SHOP"
	shop.Size = UDim2.fromOffset(shopRect.W, shopRect.H)
	-- placa azul-clara pintada pelo Style; o texto "SHOP" vem pronto (shop_text.png, sc.Pad de folga em volta)
	local base = shop:FindFirstChild("Base") :: GuiObject?
	if base then
		base.Visible = false
	end
	local slab = Menu.frame(shop, -4, -4, 0, 0)
	slab.Name = "Slab"
	slab.Size = UDim2.new(1, 8, 1, 8)
	slab.ZIndex = 1
	Style.paint(slab, "cyan", 22)
	local basket = Menu.icon(shop, icons.Basket, sc.IconX, sc.IconY, sc.Icon)
	basket.Name = "Icon"
	basket.Rotation = sc.Tilt
	basket.ZIndex = 6
	local word = Instance.new("ImageLabel") -- por cima da cesta
	word.Name = "Word"
	word.BackgroundTransparency = 1
	word.Image = icons.ShopText
	word.Position = UDim2.fromOffset(-sc.Pad, -sc.Pad)
	word.Size = UDim2.new(1, 2 * sc.Pad, 1, 2 * sc.Pad)
	word.ZIndex = 7
	word.Parent = shop
	MenuFx.wire(shop, basket, "SHOP", 0)
	index = button("index", icons.Index, "INDEX", windows.Index, 2)
	local settings = button("settings", icons.Gear, "SETTINGS", windows.Settings, 3)
	indexHit = index
	-- último passo do nível 5: seta no INDEX até abrir a janela, por no máximo After.Timeout segundos
	local indexLeft, indexTick = TutorialConfig.After.Timeout, 0
	RebirthGuide.index = function(): (string?, GuiObject?)
		if
			localPlayer:GetAttribute("IndexOpen") ~= true
			or localPlayer:GetAttribute("IndexSeen") ~= false
			or ((localPlayer:GetAttribute("Rebirths") :: number?) or 0) > 0
			or not index.Visible
			or not gui.Enabled -- outra janela aberta: o tempo não conta
			or windows.Index.IsOpen()
		then
			return nil, nil
		end
		local now = os.clock()
		indexLeft -= math.min(now - indexTick, 0.5)
		indexTick = now
		if indexLeft <= 0 then
			return nil, nil
		end
		return "Index", index
	end
	local slot = Instance.new("Frame") -- casa do REWARDS (RewardsController)
	slot.Name = "RewardsSlot"
	slot.BackgroundTransparency = 1
	slot.Size = UDim2.fromOffset(lp.Cell, lp.Cell)
	slot.Parent = grid

	-- selo NEW no SHOP: tem oferta que o jogador não tem (ShopMenu.offers)
	local function badges()
		MenuFx.badge(shop, "new", ShopMenu.offers())
	end
	for _, name in { "Perks", "Passes" } do
		localPlayer:GetAttributeChangedSignal(name):Connect(badges)
	end
	task.spawn(function() -- cópias restantes dos pacotes chegam do servidor depois: reconfere de tempos em tempos
		while true do
			badges()
			task.wait(5)
		end
	end)

	local aboveShop = false
	local function fit()
		local area = gui.AbsoluteSize
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local touch = UserInputService.TouchEnabled
		local screen = GuiService:GetInsetArea(Enum.ScreenInsets.None)
		local banner = PaintballOffer.banner()
		local d = UiLayout.hudDock(
			area.X,
			area.Y,
			Style.hudScale(gui),
			touch,
			lp,
			-screen.Min.Y,
			screen.Height,
			if banner then lp.FreeReserve else nil
		)
		local dockY, freeY, dockScale, badgeScale = PaintballOffer.desktopDock(area.Y, d, lp, not touch and banner)
		scale.Scale = dockScale
		grid.Position = UDim2.fromOffset(if touch then 6 else 10, dockY)
		aboveShop = touch and area.X > area.Y
		if aboveShop then -- celular deitado: FREE SKIN em cima do SHOP
			local blockTop = d.Y - (lp.MenuTop + lp.Cell / 2) * d.Scale
			local place =
				UiLayout.leftTop(blockTop, lp.MobileCoinRow * d.Wallet, PaintballOffer.TouchHeight, lp.FreeMin)
			local k = place.H / bannerH
			freeScale.Scale = k
			freeSkin.Position = UDim2.fromOffset(6 + lp.MenuPad * d.Scale + bannerW * k / 2, place.Y + bannerH * k / 2)
			setFreeSkinRoom(true)
		end
		if not touch then
			freeScale.Scale = math.max(0.1, badgeScale)
			-- borda esquerda igual à do SHOP (grade em x = 10, SHOP em MenuPad)
			freeSkin.Position = UDim2.fromOffset(
				10 + lp.MenuPad * dockScale + bannerW * badgeScale / 2,
				freeY + bannerH * badgeScale / 2
			)
			setFreeSkinRoom(banner)
		end
		local m = UiLayout.leftMenu(d.Horizontal, lp, touch, d.Compact)
		-- antes do nível 5 não há OBJECTS nem INDEX: SETTINGS e REWARDS sobem para o lugar deles. Só com OBJECTS, REWARDS
		-- guarda o lugar do INDEX: o vazio fica no último canto da grade, nunca no meio
		local opened = ((localPlayer:GetAttribute("ObjectRank") :: number?) or 0) > 0
		local home = {
			Settings = if index.Visible or opened then m.Settings else m.Objects,
			Rewards = if index.Visible then m.Rewards else m.Index,
		}
		for target, r in { [shop] = m.Shop, [index] = m.Index, [settings] = home.Settings } :: { [GuiObject]: any } do
			target.Position = UDim2.fromOffset(r.X + r.W / 2, r.Y + r.H / 2) -- botões com âncora no centro
		end
		slot.Position = UDim2.fromOffset(home.Rewards.X, home.Rewards.Y)
		shop.Size = UDim2.fromOffset(m.Shop.W, m.Shop.H)
		basket.Position = UDim2.fromOffset(sc.IconX, sc.IconY + (m.Shop.H - shopRect.H) / 2)
	end
	local function placeMobileReward()
		if not UserInputService.TouchEnabled or not gui.Enabled or aboveShop then
			return
		end
		local area, origin = gui.AbsoluteSize, gui.AbsolutePosition
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local blocked: { UiLayout.Rect } = {}
		local function avoid(surfaceName: string, childName: string)
			local surface = playerGui:FindFirstChild(surfaceName)
			local box = surface and surface:FindFirstChild(childName, true)
			if
				surface
				and surface:IsA("ScreenGui")
				and surface.Enabled
				and box
				and box:IsA("GuiObject")
				and (box.Visible or childName == "Evolve") -- o lugar do EVOLVE fica livre mesmo antes de ele aparecer
			then
				local where, size = box.AbsolutePosition - origin, box.AbsoluteSize
				if size.X > 0 and size.Y > 0 then
					table.insert(blocked, UiLayout.rect(where.X, where.Y, size.X, size.Y))
				end
			end
		end
		avoid("StarterHud", "StarterButton")
		avoid("QuestHud", "Panel")
		avoid("TornadoHud", "SkipEvolveBox")
		avoid("TornadoHud", "XpBar")
		avoid("TornadoHud", "Evolve")
		avoid("PvpHud", "Keys")
		avoid("WindObjects", "Currencies")
		local limit = math.min(area.Y * 0.56, area.Y - 100)
		local leftEdge = math.max(4, area.X * 0.48)
		local preferred = math.clamp(math.min(area.X, area.Y) / 560, 0.62, 0.85)
		local floor = UiConfig.MinHudTouch / bannerH
		for _, full in { preferred * 1.25, preferred, math.min(preferred, 0.55), 0.40 } do
			local k = UiLayout.shrink(full, UiConfig.Shrink.Shop, floor)
			local w, h = bannerW * k, bannerH * k
			local right = area.X - w - 8
			for y = 7, limit - h, 6 do
				for left = right, leftEdge, -8 do
					local candidate = UiLayout.rect(left, y, w, h)
					local clear = true
					for _, other in blocked do
						if UiLayout.intersects(candidate, other, 6) then
							clear = false
							break
						end
					end
					if clear then
						freeScale.Scale = k
						freeSkin.Position = UDim2.fromOffset(left + w / 2, y + h / 2)
						setFreeSkinRoom(true)
						return
					end
				end
			end
		end
		-- Never replace a different HUD control on a completely blocked safe area.
		setFreeSkinRoom(false)
	end
	freeSkin:GetPropertyChangedSignal("Visible"):Connect(function()
		fit()
		placeMobileReward()
	end)
	gui:GetPropertyChangedSignal("Enabled"):Connect(placeMobileReward)
	Style.onResize(gui, placeMobileReward)
	task.spawn(function()
		while gui.Parent do
			placeMobileReward()
			task.wait(0.4)
		end
	end)
	Style.onResize(gui, fit)
	index:GetPropertyChangedSignal("Visible"):Connect(fit)
	localPlayer:GetAttributeChangedSignal("ObjectRank"):Connect(fit)
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	localPlayer:GetAttributeChangedSignal(PaintballOffer.OwnedAttribute):Connect(fit)
	localPlayer:GetAttributeChangedSignal(PaintballOffer.SeenAttribute):Connect(fit)
	fit()

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if Options.matches("Shop", input) and (shop.Visible or windows.Shop.IsOpen()) then -- escondido = tutorial
			toggle(windows.Shop)
		elseif Options.matches("Index", input) then
			if windows.Index.IsOpen() then
				windows.Index.Close()
			elseif index.Visible then
				windows.Index.Open()
			end
		end
	end)
end

return MenuController
