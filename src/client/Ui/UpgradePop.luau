--!strict
-- Melhorou um objeto com Gears: por cima do cartão dele, o ícone bate, as estrelas enchem até a nova, que estoura, e o
-- efeito aparece "antes" e "depois". Só desenho (o servidor já confirmou); não pega clique e some sozinho.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiConfig = require(ReplicatedStorage:WaitForChild("Shared").Config.UiConfig)
local Feedback = require(script.Parent.Parent.Feedback)
local OfferFx = require(script.Parent.OfferFx)
local Style = require(script.Parent.Style)

local UpgradePop = {}

local look = UiConfig.UpgradePop
local GREEN = Color3.fromRGB(150, 255, 120)
local GOLD = Color3.fromRGB(255, 210, 60)
local current: Frame? = nil

export type Upgrade = {
	Icon: string,
	Stars: number, -- depois da melhora
	MaxStars: number,
	Before: string,
	After: string,
}

function UpgradePop.show(card: GuiObject, up: Upgrade)
	if current then
		current:Destroy()
	end
	local z = card.ZIndex + 10
	local root = Instance.new("Frame")
	root.Name = "UpgradePop"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(14, 26, 48)
	root.BackgroundTransparency = 0.06
	root.ZIndex = z
	root.Active = false
	root.Interactable = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = root
	local edge = Instance.new("UIStroke")
	edge.Color = GOLD
	edge.Thickness = 4
	edge.Parent = root
	root.Parent = card
	current = root

	-- y e h em fração do cartão
	local function piece(object: GuiObject, y: number, h: number): GuiObject
		object.AnchorPoint = Vector2.new(0.5, 0.5)
		object.Position = UDim2.fromScale(0.5, y + h / 2)
		object.Size = UDim2.fromScale(0.92, h)
		object.ZIndex = z + 1
		object.Parent = root
		return object
	end
	local function words(content: string, y: number, h: number, color: Color3, max: number): TextLabel
		local label = Style.heavy("Text", content, max)
		label.TextColor3 = color
		label.TextWrapped = true
		label.TextScaled = true
		Style.capText(label, max, 12)
		piece(label, y, h)
		return label
	end
	local function picture(id: string): ImageLabel
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Image = id
		image.ScaleType = Enum.ScaleType.Fit
		return image
	end

	words("STRONGER!", 0.04, 0.13, GOLD, 34)
	local icon = piece(picture(up.Icon), 0.18, 0.32)
	local strip = Instance.new("Frame")
	strip.BackgroundTransparency = 1
	piece(strip, 0.52, 0.13)
	local newest: ImageLabel? = nil
	for i = 1, up.MaxStars do
		local star = picture(UiConfig.Icons.Star)
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale((i - 0.5) / up.MaxStars, 0.5)
		star.Size = UDim2.fromScale(1 / up.MaxStars, 1)
		star.ZIndex = z + 1
		local owned = i <= up.Stars
		star.ImageColor3 = if owned then GOLD else Color3.fromRGB(70, 84, 110)
		star.ImageTransparency = if owned then 0 else 0.35
		star.Parent = strip
		if i == up.Stars then
			newest = star
		end
	end
	local same = up.Before == up.After
	if not same then
		words(up.Before, 0.67, 0.12, Color3.fromRGB(170, 182, 205), 18)
	end
	local after = words(up.After, if same then 0.7 else 0.8, 0.16, GREEN, 24)

	if not GuiService.ReducedMotionEnabled then
		OfferFx.enter(root, 1, 0.9)
		OfferFx.enter(icon, 1, 0.4)
		local star = newest
		if star then
			star.ImageTransparency = 1
			task.delay(look.StarAt, function()
				if root.Parent then
					star.ImageTransparency = 0
					OfferFx.enter(star, 1, 2.6)
					OfferFx.burst(root, UDim2.fromScale(0.04 + 0.92 * star.Position.X.Scale, 0.585))
					OfferFx.enter(after, 1, 0.6)
					Feedback.play("LevelUpRow", { NoNumber = true, Pitch = 1 + up.Stars * 0.08 })
				end
			end)
		end
	end
	task.delay(look.Seconds, function()
		if current ~= root then
			return
		end
		current = nil
		local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local scale = root:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		scale.Parent = root
		local out = TweenService:Create(scale, info, { Scale = 0 })
		out.Completed:Once(function()
			root:Destroy()
		end)
		out:Play()
	end)
end

return UpgradePop
