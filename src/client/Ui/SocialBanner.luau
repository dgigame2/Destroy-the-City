--!strict
-- "fulano just bought X" para os OUTROS jogadores, com botão para comprar igual (preço de quem está vendo).

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local OrbConfig = require(Shared.Config.OrbConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Prices = require(Shared.Logic.Prices)
local Tornado = require(Shared.Logic.Tornado)
local Remotes = require(Shared.Remotes)

local HudFx = require(script.Parent.HudFx)
local Menu = require(script.Parent.Menu)
local OfferFx = require(script.Parent.OfferFx)
local NoticeQueue = require(script.Parent.NoticeQueue)
local Style = require(script.Parent.Style)

local W, H, SECONDS = 560, 96, 7
local localPlayer = Players.LocalPlayer
local SocialBanner = {}

local function decoded(attribute: string): { [string]: any }
	local ok, value = pcall(function()
		return HttpService:JSONDecode((localPlayer:GetAttribute(attribute) :: string?) or "{}")
	end)
	return if ok and type(value) == "table" then value else {}
end

local function number(attribute: string, default: number): number
	return (localPlayer:GetAttribute(attribute) :: number?) or default
end

-- o que EU compraria ao clicar; nil = já tenho ou não dá para comprar agora (sem botão, sem banner)
local function offerFor(key: string): (string?, string?, string?, (() -> ())?)
	local icons = MonetizationConfig.Icons :: any
	for _, pass in MonetizationConfig.Passes do
		if pass.Key == key then
			if decoded("Passes")[key] or pass.PassId == 0 then
				return nil
			end
			local price = Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(key)), pass.Price)
			return pass.Name,
				pass.Icon,
				price,
				function()
					MarketplaceService:PromptGamePassPurchase(localPlayer, pass.PassId)
				end
		end
	end
	local perks = decoded("Perks")
	local wanted = key
	if string.find(key, "^Scrap") and localPlayer:GetAttribute("PaidRandomRestricted") ~= false then
		return nil -- conta restrita (item aleatório pago) não compra Scrap com Robux
	elseif string.find(key, "^SkipEvolve") then
		local level = number("TornadoLevel", 1)
		if not Tornado.skipOffered(TornadoConfig :: any, level, number("TornadoXp", 0), number("Rebirths", 0)) then
			return nil
		end
		wanted = Prices.skipKey(MonetizationConfig.SkipTiers, level)
	elseif key == "SkipRebirth" then
		if not Tornado.canSkipRebirth(TornadoConfig :: any, number("TornadoLevel", 1), number("Rebirths", 0)) then
			return nil
		end
	elseif
		(key == "Starter" and perks.Starter)
		or (key == "Forever2" and (perks.Forever or 0) >= 1)
		or (perks.Bundles and perks.Bundles[key])
	then
		return nil
	end
	for _, product in ProductConfig do
		if product.Key == wanted and product.ProductId ~= 0 then
			local price = Prices.label(ReplicatedStorage:GetAttribute(Prices.attr(wanted)), product.PriceLabel)
			local icon = if key == "Starter"
				then icons.StarterPack
				elseif string.find(key, "^Scrap") then icons.Scrap
				elseif string.find(key, "^Gears") then icons.Gears
				elseif key == "SkipRebirth" then UiConfig.Icons.Rebirth
				elseif string.find(key, "^SkipEvolve") then UiConfig.FormIcons.Tornado
				elseif string.find(key, "Xp") or string.find(key, "^Forever") then UiConfig.BuffHud.Icons.Xp
				else icons.Gift
			return product.Name,
				icon,
				price,
				function()
					MarketplaceService:PromptProductPurchase(localPlayer, product.ProductId)
				end
		end
	end
	return nil
end

function SocialBanner.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SocialBanner"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	Style.flat(gui)
	gui.Parent = localPlayer:WaitForChild("PlayerGui")

	local current: Frame? = nil
	local function clear()
		if current then
			current:Destroy()
			current = nil
		end
	end

	Remotes.event(Remotes.Names.Events.SocialBuy).OnClientEvent
		:Connect(function(userId: number, who: string, key: string)
			if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
				return
			end
			NoticeQueue.push(function()
				local name, icon, price, buy = offerFor(key)
				if not (name and icon and price and buy) then
					return
				end
				clear()
				local root = Menu.block(gui, "purple", 0, 0, W, H, 18, false)
				root.AnchorPoint = Vector2.new(0.5, 0.5)
				local view = (Workspace.CurrentCamera :: Camera).ViewportSize
				local scale = Instance.new("UIScale")
				scale.Scale = math.max(0.62, math.min(Style.hudScale(gui), view.X * 0.7 / W))
				scale.Parent = root
				-- abaixo do EVOLVE
				local top =
					math.max(OrbConfig.Notice.NewsY * gui.AbsoluteSize.Y, HudFx.belowXp(gui) + H * scale.Scale / 2 + 8)
				root.Position = UDim2.new(0.5, 0, 0, top)
				current = root
				local avatar = Menu.icon(root, "", 50, H / 2, 72)
				local round = Instance.new("UICorner")
				round.CornerRadius = UDim.new(0.5, 0)
				round.Parent = avatar
				task.spawn(function()
					local ok, url = pcall(function()
						return Players:GetUserThumbnailAsync(
							userId,
							Enum.ThumbnailType.HeadShot,
							Enum.ThumbnailSize.Size100x100
						)
					end)
					if ok and avatar.Parent then
						avatar.Image = url
					end
				end)
				Menu.icon(root, icon, 130, H / 2, 70)
				local function line(y: number, text: string, size: number, color: Color3)
					local label = Menu.label(root, 174, y, text, size, "l", color)
					Menu.fitText(label, 204)
				end
				line(24, who, 20, Color3.new(1, 1, 1))
				line(49, "just bought", 14, Color3.new(1, 1, 1))
				line(73, string.upper(name), 16, Color3.fromRGB(255, 232, 90))
				local button = Menu.button(root, "shopBuy", 388, 12, 160, 72, 12, buy, true)
				local face = button:FindFirstChild("Face") or button
				local upper = Menu.label(face, 80, 20, "GET IT TOO", 17)
				upper.TextColor3 = Color3.new(1, 1, 1)
				local bottom = Menu.label(face, 80, 48, `{Style.Robux} {price}`, 20)
				bottom.TextColor3 = Color3.new(1, 1, 1)
				OfferFx.enter(root, scale.Scale)
				task.wait(SECONDS)
				clear()
			end, clear, "social:" .. who .. ":" .. key)
		end)
end

return SocialBanner
