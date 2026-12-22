--!strict
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local OfferPalette = require(Shared.Config.OfferPalette)
local Menu = require(script.Parent.Menu)
local OfferFx = require(script.Parent.OfferFx)
local ShopFx = require(script.Parent.ShopFx)

local OfferMedallion = {}

-- Relevo compartilhado dos medalhões do HUD, abaixo dos ícones e rótulos de cada oferta.
function OfferMedallion.mount(
	button: GuiButton,
	holder: GuiObject,
	gui: ScreenGui,
	diameter: number,
	identity: OfferPalette.Medal?
)
	local palette = identity or OfferPalette.Legacy
	local function disk(name: string, margin: number, color: Color3, layer: number): Frame
		local d = Menu.frame(button, margin, margin, diameter - 2 * margin, diameter - 2 * margin)
		d.Name = name
		d.BackgroundTransparency = 0
		d.BackgroundColor3 = color
		d.ZIndex = layer
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = d
		return d
	end
	disk("PreviewShadow", 4, Color3.fromHex(palette.Shadow), 2)
	local rim = disk("PreviewBrass", 6, Color3.new(1, 1, 1), 3)
	local brass = Instance.new("UIGradient")
	brass.Rotation = 70
	brass.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex(palette.Rim[1])),
		ColorSequenceKeypoint.new(0.45, Color3.fromHex(palette.Rim[2])),
		ColorSequenceKeypoint.new(1, Color3.fromHex(palette.Rim[3])),
	})
	brass.Parent = rim
	local field = disk("PreviewWell", 11, Color3.new(1, 1, 1), 4)
	local light = Instance.new("UIGradient")
	light.Rotation = 105
	light.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex(palette.Field[1])),
		ColorSequenceKeypoint.new(0.46, Color3.fromHex(palette.Field[2])),
		ColorSequenceKeypoint.new(1, Color3.fromHex(palette.Field[3])),
	})
	light.Parent = field

	for i = 0, 11 do -- relevo fino: pontos so no miolo, dentro do aro
		local a = i * math.pi / 6
		local stud = Menu.frame(field, 0, 0, 3, 3)
		stud.AnchorPoint = Vector2.new(0.5, 0.5)
		stud.Position = UDim2.fromScale(0.5 + math.cos(a) * 0.44, 0.5 + math.sin(a) * 0.44)
		stud.Rotation = 45
		stud.BackgroundTransparency = 0.35
		stud.BackgroundColor3 = Color3.fromHex(palette.Stud)
		stud.ZIndex = 6
	end

	local beams = Menu.frame(field, 0, 0, 0, 0)
	beams.Name = "PreviewSunburst"
	beams.AnchorPoint = Vector2.new(0.5, 0.5)
	beams.Position = UDim2.fromScale(0.5, 0.5)
	beams.ZIndex = 5
	for i = 0, 5 do
		local ray = Menu.frame(beams, 0, 0, 0, 0)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(if i % 2 == 0 then 0.15 else 0.075, 1.0)
		ray.Rotation = i * 30
		ray.BackgroundTransparency = 0
		ray.BackgroundColor3 = Color3.fromHex(palette.Rays[i % 2 + 1])
		ray.ZIndex = 5
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.12, 0.24),
			NumberSequenceKeypoint.new(0.5, 0.13),
			NumberSequenceKeypoint.new(0.88, 0.24),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
	end
	local motion: Tween? = nil
	local function stop()
		if motion then
			motion:Cancel()
			motion:Destroy()
			motion = nil
		end
	end
	local function refresh()
		stop()
		beams.Size = UDim2.fromScale(0.96, 0.96)
		beams.Rotation = -8
		if
			not gui.Parent
			or not gui.Enabled
			or not holder.Visible
			or not button.Visible
			or GuiService.ReducedMotionEnabled
		then
			return
		end
		motion = TweenService:Create(
			beams,
			TweenInfo.new(4.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{
				Rotation = 12,
				Size = UDim2.fromScale(1.03, 1.03),
			}
		)
		motion:Play()
	end
	local watchers = {
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(refresh),
		gui.AncestryChanged:Connect(refresh),
		gui:GetPropertyChangedSignal("Enabled"):Connect(refresh),
		holder:GetPropertyChangedSignal("Visible"):Connect(refresh),
		button:GetPropertyChangedSignal("Visible"):Connect(refresh),
	}
	-- jeito da SHOP: hover/aperto, brilho diagonal, faíscas no aro, mola ao aparecer e rajada no toque
	ShopFx.button(button)
	local gloss = OfferFx.shine(button, UDim.new(0.5, 0), 11)
	gloss.ZIndex = 6
	OfferFx.twinkle(button, { Vector2.new(0.16, 0.3), Vector2.new(0.86, 0.42), Vector2.new(0.3, 0.9) }, 7)
	if button:FindFirstChildOfClass("UIScale") then -- Hud.button já tem; sem ela, a escala é de quem chama
		OfferFx.live(gloss, function()
			OfferFx.enter(button)
		end, function() end)
	end
	button.Activated:Connect(function()
		OfferFx.burst(button, UDim2.fromScale(0.5, 0.5))
	end)
	button.Destroying:Once(function()
		for _, watcher in watchers do
			watcher:Disconnect()
		end
		stop()
	end)
	refresh()
end

return OfferMedallion
