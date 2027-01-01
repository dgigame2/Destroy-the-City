--!strict
-- Oferta redonda do 2x XP por 15 min: a cada Every s de jogo aparece por Show s, com o contorno esvaziando; clicou, compra.
-- Mora na ScreenGui do StarterHud: some com janela aberta e só existe depois que as ofertas do canto são liberadas.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local RewardsConfig = require(Shared.Config.RewardsConfig)
local UiConfig = require(Shared.Config.UiConfig)

local Ui = script.Parent.Parent.Ui
local HudFx = require(Ui.HudFx)
local Menu = require(Ui.Menu)
local Motion = require(Ui.Motion)
local Style = require(Ui.Style)

local look = UiConfig.BoostPopup
local D = look.Size
local localPlayer = Players.LocalPlayer

local BoostPopup = {}

local function disc(parent: Instance, size: number, color: string, z: number): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size, size)
	frame.BackgroundColor3 = Color3.fromHex(color)
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame
	return frame
end

-- Metade do anel: disco inteiro cortado ao meio, com um gradiente que esconde metade dele. Girar o gradiente enche/esvazia.
local function half(parent: Instance, right: boolean): UIGradient
	local clip = Instance.new("Frame")
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Position = UDim2.fromScale(if right then 0.5 else 0, 0)
	clip.Size = UDim2.fromScale(0.5, 1)
	clip.ZIndex = 3
	clip.Parent = parent
	local ring = disc(clip, D, look.Ring, 3)
	ring.Position = UDim2.fromScale(if right then 0 else 1, 0.5)
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.501, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = ring
	return gradient
end

function BoostPopup.init()
	local boost = MonetizationConfig.XpBoost
	local productId = 0
	for _, item in ProductConfig do
		if item.Key == boost.Key then
			productId = item.ProductId
		end
	end
	if productId == 0 then
		return
	end
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = playerGui:WaitForChild("StarterHud") :: ScreenGui
	local offers = gui:WaitForChild("StarterButton") :: Frame
	local panel = playerGui:WaitForChild("QuestHud"):WaitForChild("Panel") :: Frame

	local holder = Menu.frame(gui, 0, 0, D, D)
	holder.Name = "BoostPopup"
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local button = Instance.new("TextButton")
	button.Name = "Buy"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(0.5, 0.5)
	button.Size = UDim2.fromScale(1, 1)
	button.ZIndex = 2
	button.Parent = holder
	Motion.button(button)

	disc(button, D + look.Border * 2, "000000", 1)
	disc(button, D, look.Track, 2)
	local rightHalf, leftHalf = half(button, true), half(button, false)
	disc(button, D - (look.Width - look.Border) * 2, "000000", 4)
	local face = disc(button, D - look.Width * 2, "FFFFFF", 5)
	local sky = Instance.new("UIGradient")
	sky.Rotation = 90
	sky.Color = ColorSequence.new(Color3.fromHex(look.Face[1]), Color3.fromHex(look.Face[2]))
	sky.Parent = face
	local icon = Menu.icon(button, UiConfig.Icons.XpBoost, D / 2, D * 0.44, D * 0.66)
	icon.ZIndex = 6

	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.Position = UDim2.new(0.5, 0, 1, look.Border)
	pill.Size = UDim2.fromOffset(D * 0.86, look.PillH)
	pill.BackgroundColor3 = Color3.fromHex(look.Pill)
	pill.ZIndex = 7
	pill.Parent = button
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = pill
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = look.Border
	stroke.Parent = pill
	local text = Style.heavy("Title", `{boost.Mult}x XP`, look.Text)
	text.Size = UDim2.fromScale(1, 1)
	text.ZIndex = 8
	text.Parent = pill

	-- fração do tempo que falta: esvazia no sentido do relógio
	local function setRing(left: number)
		local angle = math.clamp(left, 0, 1) * 360
		rightHalf.Rotation = math.min(angle, 180)
		leftHalf.Rotation = math.max(angle, 180)
	end

	local touch = UserInputService.TouchEnabled
	local function place()
		local origin = gui.AbsolutePosition
		local at, area = panel.AbsolutePosition - origin, panel.AbsoluteSize
		local k = area.X / panel.Size.X.Offset -- escala do botão TOP
		if k <= 0 then
			return
		end
		if touch then -- embaixo do AUTO ON, à esquerda dos dois quadrados de oferta
			scale.Scale = k * look.TouchScale
			local x = at.X + area.X - 2 * UiConfig.LowPoly.GridStep * k
			holder.Position = UDim2.fromOffset(x, at.Y + area.Y + UiConfig.StarterHud.TouchGap)
			return
		end
		scale.Scale = k * look.PcScale
		local bottom = at.Y + area.Y
		if offers.Visible then
			bottom = math.max(bottom, offers.AbsolutePosition.Y - origin.Y + offers.AbsoluteSize.Y)
		end
		holder.Position = UDim2.fromOffset(at.X + area.X, bottom + look.Gap)
	end

	local played, left = 0, 0
	local function close()
		holder.Visible = false
		played, left = 0, 0
	end
	button.Activated:Connect(function()
		if holder.Visible then
			close()
			MarketplaceService:PromptProductPurchase(localPlayer, productId)
		end
	end)
	HudFx.idle(icon, nil, look.Wiggle)

	RunService.Heartbeat:Connect(function(dt)
		if localPlayer:GetAttribute(RewardsConfig.TutorialFlag) == true then
			if holder.Visible then
				close()
			end
			return
		end
		if holder.Visible then
			if gui.Enabled then -- janela aberta: o tempo da oferta espera
				left -= dt
				if left <= 0 then
					close()
					return
				end
				place()
				setRing(left / look.Show)
			end
			return
		end
		played += dt
		if played >= look.Every and gui.Enabled and localPlayer:GetAttribute("Hp") ~= 0 then
			left = look.Show
			setRing(1)
			place()
			holder.Visible = true
			HudFx.react(button)
		end
	end)
end

return BoostPopup
