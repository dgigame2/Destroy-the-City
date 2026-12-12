--!strict
-- Raio do Supertornado (números em Config/LightningFxConfig). warn: anel no tamanho exato da área enquanto o golpe
-- não cai; strike: relâmpago em zigue-zague, clarão, anel e faíscas. Só linhas finas de Neon: nada de placa no chão
-- nem clarão de tela. A tremida e o som são do Feedback (SkillFx).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.LightningFxConfig)
local Lightning = require(Shared.Logic.Lightning)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local LightningFx = {}

local function low(): boolean
	return QualityTier.current().Name == "Low"
end

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function neon(parent: Instance, size: Vector3, frame: CFrame, color: Color3, transparency: number): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency
	p.Size = size
	p.CFrame = frame
	p.Parent = parent
	return p
end

local function fade(p: Part, seconds: number)
	TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
	}):Play()
	task.delay(seconds, function()
		p:Destroy()
	end)
end

local function line(parent: Instance, a: Vector3, b: Vector3, width: number, color: Color3, transparency: number)
	local length = (b - a).Magnitude
	local frame = CFrame.lookAt((a + b) / 2, b)
	fade(neon(parent, Vector3.new(width, width, length), frame, color, transparency), Config.Seconds)
end

-- anel fino com a borda de fora exatamente no raio
local function ring(parent: Instance, center: Vector3, radius: number, color: Color3, seconds: number)
	local n = if low() then Config.RingSegments // 2 else Config.RingSegments
	local r = radius - Config.RingWidth / 2
	local length = 2 * radius * math.tan(math.pi / n)
	for i = 1, n do
		local a = i * math.pi * 2 / n
		local frame = CFrame.new(center + Vector3.new(math.cos(a) * r, 0.3, math.sin(a) * r)) * CFrame.Angles(0, -a, 0)
		fade(neon(parent, Vector3.new(Config.RingWidth, 0.2, length), frame, color, 0), seconds)
	end
end

-- aviso no chão enquanto o raio não cai
function LightningFx.warn(parent: Instance, center: Vector3, radius: number, seconds: number)
	ring(parent, center, radius, rgb(Config.Blue), seconds + 0.15)
end

local function bolt(parent: Instance, from: Vector3, height: number, segments: number, jitter: number, scale: number)
	local points = Lightning.bolt(height, segments, jitter, math.random)
	for i = 2, #points do
		local a = from + Vector3.new(points[i - 1].X, points[i - 1].Y, points[i - 1].Z)
		local b = from + Vector3.new(points[i].X, points[i].Y, points[i].Z)
		line(parent, a, b, Config.Core * scale, rgb(Config.White), 0)
		line(parent, a, b, Config.Glow * scale, rgb(Config.Blue), 0.65)
	end
	return points
end

function LightningFx.strike(parent: Instance, center: Vector3, radius: number)
	local quality = low()
	local height = math.max(Config.Height, radius * 6)
	local segments = if quality then Config.Segments // 2 else Config.Segments
	local points = bolt(parent, center, height, segments, Config.Jitter, 1)
	if not quality then
		for i = 1, Config.Branches do
			local p = points[math.random(2, #points - 1)]
			local from = center + Vector3.new(p.X, p.Y, p.Z)
			local angle = i * math.pi * 2 / Config.Branches + math.random()
			local to = from + Vector3.new(math.cos(angle) * radius, -height * 0.12, math.sin(angle) * radius)
			local middle = from:Lerp(to, 0.5) + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 6
			line(parent, from, middle, Config.Core * 0.5, rgb(Config.White), 0.1)
			line(parent, middle, to, Config.Core * 0.3, rgb(Config.Blue), 0.2)
		end
	end
	if not quality and not GuiService.ReducedMotionEnabled then
		task.delay(Config.Flicker, function()
			if parent.Parent then
				bolt(parent, center, height, segments, Config.Jitter * 0.6, 0.6)
			end
		end)
	end
	ring(parent, center, radius, rgb(Config.White), Config.RingSeconds)

	local holder = neon(parent, Vector3.one, CFrame.new(center + Vector3.new(0, 2, 0)), rgb(Config.Blue), 1)
	local light = Instance.new("PointLight")
	light.Color = rgb(Config.Blue)
	light.Brightness = Config.Light
	light.Range = Config.LightRange
	light.Shadows = false
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(Config.Seconds), { Brightness = 0 }):Play()
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(rgb(Config.White), rgb(Config.Blue))
	sparks.Size = NumberSequence.new(1.2, 0.1)
	sparks.Lifetime = NumberRange.new(0.3, 0.6)
	sparks.Speed = NumberRange.new(radius * 1.2, radius * 2.4)
	sparks.SpreadAngle = Vector2.new(75, 75)
	sparks.Acceleration = Vector3.new(0, -40, 0)
	sparks.LightEmission = 1
	sparks.Rate = 0
	sparks.Parent = holder
	sparks:Emit(math.ceil(Config.Sparks * Options.fxScale()))
	task.delay(1, function()
		holder:Destroy()
	end)
end

return LightningFx
