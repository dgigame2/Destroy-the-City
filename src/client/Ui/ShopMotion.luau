--!strict
-- Vitrine da loja. Cada cartao controla suas camadas sem mexer nas areas clicaveis.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UiConfig = require(Shared.Config.UiConfig)
local Logic = require(Shared.Logic.UiMotion)
local QualityTier = require(script.Parent.Parent.City.QualityTier)
local c = UiConfig.ShopMotion
local ShopMotion = {}

type Showcase = {
	Title: TextLabel?,
	Hero: ImageLabel?,
	Ambient: Frame?,
	LobbyPortrait: ImageLabel?,
	Icons: { ImageLabel },
	Forms: { ImageLabel }?,
	Price: GuiButton?,
	Starter: boolean?,
	Live: { Start: () -> (), Stop: () -> () }?, -- camadas do ShopFx: ligam e param junto com o cartão
}

local function layer(parent: GuiObject, name: string, at: UDim2, size: UDim2): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = at
	f.Size = size
	f.ZIndex = 2
	f.Parent = parent
	return f
end

local function sun(card: GuiObject, icon: ImageLabel, small: boolean): Frame
	local size = icon.Size.X.Offset * (if small then c.TileSpan else c.RaySpan)
	local alpha = if small then c.TileFade else c.RayFade
	local rays = layer(card, "Sunburst", icon.Position, UDim2.fromOffset(size, size))
	icon.ZIndex = rays.ZIndex + 1
	local count = if small or QualityTier.current().Name == "Low" then c.LowRays else c.Rays
	for i = 1, count do
		local bar = layer(rays, "Beam", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(c.RayWidth, 1))
		bar.BackgroundColor3 = Color3.new(1, 1, 1)
		bar.BackgroundTransparency = 0
		bar.Rotation = (i - 1) * 180 / count
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, alpha),
			NumberSequenceKeypoint.new(0.75, alpha),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = bar
	end
	return rays
end

local function sparkle(card: Frame, at: UDim2, diameter: number): UIScale
	local star = layer(card, "Twinkle", at, UDim2.fromOffset(diameter, diameter))
	star.ZIndex = 3
	for _, turn in { 0, 90 } do
		local beam = layer(star, "Light", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(c.SparkWidth, 1))
		beam.BackgroundTransparency = 0
		beam.BackgroundColor3 = Color3.new(1, 1, 1)
		beam.Rotation = turn
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = beam
	end
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = star
	return scale
end

-- Faixa estreita, atras dos textos e com as pontas fora do painel no repouso.
function ShopMotion.bind(pane: ScrollingFrame, card: Frame, spec: Showcase)
	local root = pane.Parent :: GuiObject
	local running = false
	local disposed = false
	local connections: { RBXScriptConnection } = {}
	local tracks: { Tween } = {}
	local starts: { () -> () } = {}
	local resets: { () -> () } = {}

	local function track(tween: Tween, reset: () -> (), prepare: (() -> ())?)
		table.insert(tracks, tween)
		table.insert(resets, reset)
		if prepare then
			table.insert(starts, prepare)
		end
	end
	local function reveal(icon: ImageLabel, delay: number, bob: boolean)
		local scale = Instance.new("UIScale")
		scale.Parent = icon
		local enter = TweenInfo.new(c.Enter, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay)
		track(TweenService:Create(scale, enter, { Scale = 1 }), function()
			scale.Scale = 1
		end, function()
			scale.Scale = c.StartScale
		end)
		if bob then
			local home = icon.Position
			local idle = TweenInfo.new(c.Float, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay)
			track(TweenService:Create(icon, idle, { Position = home - UDim2.fromOffset(0, c.IconLift) }), function()
				icon.Position = home
			end)
		end
	end

	local function spin(rays: Frame, direction: number)
		track(
			TweenService:Create(
				rays,
				TweenInfo.new(c.Spin, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
				{ Rotation = 360 * direction }
			),
			function()
				rays.Rotation = 0
			end
		)
	end

	for i, icon in spec.Icons do
		local delay = Logic.delay(i, #spec.Icons, c.Stagger, c.Cascade)
		reveal(icon, delay, spec.Starter == true)
		local tilt = if i % 2 == 0 then c.Turn else -c.Turn
		local enter = TweenInfo.new(c.Enter, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay)
		track(TweenService:Create(icon, enter, { Rotation = 0 }), function()
			icon.Rotation = 0
		end, function()
			icon.Rotation = tilt
		end)
		-- Reagir no proprio item, inclusive ao toque, sem consumir a rolagem.
		local nudge = TweenService:Create(
			icon,
			TweenInfo.new(UiConfig.Motion.HoverTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true),
			{ Rotation = tilt }
		)
		local tile = icon.Parent :: GuiObject
		if spec.Starter and spec.Title then
			spin(sun(tile, icon, true), if i % 2 == 0 then -1 else 1)
		end
		table.insert(
			connections,
			tile.InputBegan:Connect(function(input)
				if
					running
					and (
						input.UserInputType == Enum.UserInputType.MouseMovement
						or input.UserInputType == Enum.UserInputType.Touch
					)
				then
					if nudge.PlaybackState ~= Enum.PlaybackState.Playing then
						icon.Rotation = 0
						nudge:Play()
					end
				end
			end)
		)
		table.insert(resets, function()
			nudge:Cancel()
			icon.Rotation = 0
		end)
	end
	local forms = spec.Forms
	if forms then
		for i, icon in forms do
			reveal(icon, Logic.delay(i, #forms, c.Stagger, c.Cascade), false)
		end
	end
	local ambient = spec.Ambient
	if ambient then
		local scale = Instance.new("UIScale")
		scale.Parent = ambient
		track(
			TweenService:Create(
				ambient,
				TweenInfo.new(22, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
				{ Rotation = 360 }
			),
			function()
				ambient.Rotation = 0
			end
		)
		track(
			TweenService:Create(
				scale,
				TweenInfo.new(3.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Scale = 1.035 }
			),
			function()
				scale.Scale = 1
			end
		)
	end
	-- A arte do preview flutua so enquanto a janela do lobby esta visivel. Sua sombra, preco e textos ficam fixos.
	local portrait = spec.LobbyPortrait
	if portrait then
		local home = portrait.Position
		track(
			TweenService:Create(
				portrait,
				TweenInfo.new(2.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Position = home - UDim2.fromOffset(0, 5), Rotation = 2 }
			),
			function()
				portrait.Position = home
				portrait.Rotation = 0
			end
		)
	end
	local hero = spec.Hero
	if hero then
		spin(sun(card, hero, false), 1)
		reveal(hero, 0, false)
		local home = hero.Position
		local lift = UDim2.fromOffset(0, c.Lift)
		local idle = TweenInfo.new(c.Float, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		track(TweenService:Create(hero, idle, { Position = home - lift, Rotation = c.Lean }), function()
			hero.Position = home
			hero.Rotation = 0
		end, function()
			hero.Position = home + lift
			hero.Rotation = -c.Lean
		end)
	end
	-- Movimento decorativo pertence ao modelo, nunca ao preço ou ao texto informativo.
	if hero then
		for _, side in { -1, 1 } do
			local size = hero.Size.X.Offset
			local pos = hero.Position + UDim2.fromOffset(side * size * c.SparkX, -side * size * c.SparkY)
			local star = sparkle(card, pos, size * c.SparkSize)
			local twinkle = TweenInfo.new(
				c.SparkTime,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut,
				-1,
				true,
				if side < 0 then c.Stagger else c.Cascade
			)
			track(TweenService:Create(star, twinkle, { Scale = 1 }), function()
				star.Scale = 0
			end)
		end
	end

	local function stop()
		running = false
		for _, tween in tracks do
			tween:Cancel()
		end
		for _, reset in resets do
			reset()
		end
		if spec.Live then
			spec.Live.Stop()
		end
	end
	local function sync()
		if disposed or not card.Parent then
			return
		end
		local active = root.Visible
			and pane.Visible
			and not GuiService.ReducedMotionEnabled
			and Logic.inView(
				card.AbsolutePosition.Y - pane.AbsolutePosition.Y,
				card.AbsoluteSize.Y,
				pane.AbsoluteSize.Y,
				if running then c.OutOfView else c.InView
			)
		if running == active then
			return
		end
		if not active then
			stop()
			return
		end
		running = true
		for _, start in starts do
			start()
		end
		for _, tween in tracks do
			tween:Play()
		end
		if spec.Live then
			spec.Live.Start()
		end
	end
	local function listen(target: Instance, property: string)
		table.insert(connections, target:GetPropertyChangedSignal(property):Connect(sync))
	end
	listen(root, "Visible")
	listen(pane, "Visible")
	listen(pane, "CanvasPosition")
	listen(pane, "AbsoluteSize")
	listen(GuiService, "ReducedMotionEnabled")
	card.Destroying:Connect(function()
		disposed = true
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, tween in tracks do
			tween:Cancel()
		end
		if spec.Live then
			spec.Live.Stop()
		end
	end)
	stop()
	sync()
end

return ShopMotion
