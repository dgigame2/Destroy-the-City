--!strict
-- Aviso de morte no TOPO CENTRO, embaixo do painel de XP: "FULANO destroyed CICLANO". Até UiConfig.KillFeed.Max
-- linhas, cada uma some depois de Hold s. O servidor manda o evento KillFeed (PvpService.kill) a todos.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)
local Remotes = require(Shared.Remotes)

local OfferFx = require(script.Parent.Parent.Ui.OfferFx)
local Style = require(script.Parent.Parent.Ui.Style)

local look = UiConfig.KillFeed

local KillFeed = {}

local localPlayer = Players.LocalPlayer

local function escape(text: string): string
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function KillFeed.init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "KillFeed"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local column = Instance.new("Frame")
	column.Name = "Column"
	column.BackgroundTransparency = 1
	column.AnchorPoint = Vector2.new(0.5, 0)
	column.AutomaticSize = Enum.AutomaticSize.XY
	column.Size = UDim2.fromOffset(0, 0)
	column.Parent = gui
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, look.Gap)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = column

	local maxWidth = look.MaxW
	-- embaixo do painel de XP (se ele existir), no centro da tela
	local function place()
		local top = 8
		local hud = playerGui:FindFirstChild("TornadoHud")
		local bar = hud and hud:FindFirstChild("XpBar")
		if bar and bar:IsA("GuiObject") then
			top = math.max(top, bar.AbsolutePosition.Y + bar.AbsoluteSize.Y - gui.AbsolutePosition.Y + 6)
		end
		local guide = playerGui:FindFirstChild("OrbStrip")
		local strip = guide and guide:FindFirstChild("Strip")
		if strip and strip:IsA("GuiObject") and strip.Visible then
			top = math.max(top, strip.AbsolutePosition.Y + strip.AbsoluteSize.Y - gui.AbsolutePosition.Y + 6)
		end
		column.Position = UDim2.new(0.5, 0, 0, top)
		-- largura máxima: nunca chega nos botões INVITE e TOP (nem no resto da direita); o texto passa de "..." quando não cabe
		local arrow = playerGui:FindFirstChild("QuestHud")
		local toggle = arrow and arrow:FindFirstChild("Panel")
		local limit = gui.AbsoluteSize.X
		if toggle and toggle:IsA("GuiObject") and toggle.Visible then
			limit = toggle.AbsolutePosition.X - gui.AbsolutePosition.X
		end
		local auto = hud and hud:FindFirstChild("EvolveSwitch") -- celular: à esquerda do TOP
		if auto and auto:IsA("GuiObject") and auto.Visible then
			local x = auto.AbsolutePosition.X - gui.AbsolutePosition.X
			limit = if x > gui.AbsoluteSize.X / 2 then math.min(limit, x) else limit
		end
		maxWidth = math.max(math.min(2 * (limit - gui.AbsoluteSize.X / 2) - look.Margin * 2, look.MaxW), look.MinW)
		for _, constraint in column:GetDescendants() do
			if constraint:IsA("UISizeConstraint") then
				constraint.MaxSize = Vector2.new(maxWidth - 24, math.huge)
			end
		end
	end
	Style.onResize(gui, place)

	local order = 0
	local lines: { Frame } = {}
	Remotes.event(Remotes.Names.Events.KillFeed).OnClientEvent:Connect(function(killer: any, victim: any)
		if type(killer) ~= "string" or type(victim) ~= "string" then
			return
		end
		if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
			return
		end
		place()
		order += 1
		local line = Instance.new("Frame")
		line.BackgroundColor3 = Color3.fromRGB(6, 16, 46)
		line.BackgroundTransparency = 0.15
		line.AutomaticSize = Enum.AutomaticSize.X
		line.Size = UDim2.fromOffset(0, look.Text + 10)
		line.LayoutOrder = order
		line.Parent = column
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = line
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.Parent = line
		local text = Style.heavy("Text", "", look.Text)
		text.RichText = true
		text.AutomaticSize = Enum.AutomaticSize.X
		text.Size = UDim2.fromOffset(0, look.Text + 10)
		text.Text =
			`<font color="#FFD84A">{escape(killer)}</font> destroyed <font color="#FF6A6A">{escape(victim)}</font>`
		text.TextTruncate = Enum.TextTruncate.AtEnd
		local cap = Instance.new("UISizeConstraint")
		cap.MaxSize = Vector2.new(maxWidth - 24, math.huge)
		cap.Parent = text
		text.Parent = line
		local stroke = text:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = 1.5
		end
		OfferFx.enter(line)
		table.insert(lines, line)
		if #lines > look.Max then
			table.remove(lines, 1):Destroy()
		end
		task.delay(look.Hold, function()
			if not line.Parent then
				return
			end
			local index = table.find(lines, line)
			if index then
				table.remove(lines, index)
			end
			if GuiService.ReducedMotionEnabled then
				line:Destroy()
				return
			end
			local fade = TweenService:Create(line, TweenInfo.new(look.Fade), { BackgroundTransparency = 1 })
			TweenService:Create(text, TweenInfo.new(look.Fade), { TextTransparency = 1 }):Play()
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(look.Fade), { Transparency = 1 }):Play()
			end
			fade.Completed:Connect(function()
				line:Destroy()
			end)
			fade:Play()
			OfferFx.exit(line, function() end)
		end)
	end)
	place()
end

return KillFeed
