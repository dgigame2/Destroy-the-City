--!strict
-- Raio do Supertornado (números em Config/LightningFxConfig). warn: nuvem escura e marca de mira no ponto; strike: a nuvem acende, relâmpago grosso em zigue-zague com halo e galhos, bola de clarão
-- e faíscas. Nada de placa no chão nem clarão de tela. A tremida e o som são do Feedback (SkillFx).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.LightningFxConfig)
local Lightning = require(Shared.Logic.Lightning)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)

local LightningFx = {}

type Cloud = { Center: Vector3, Parts: { BasePart }, Bolts: { BasePart }, Light: PointLight, Mesh: boolean }

-- nuvens ativas, para o raio acender a mesma que o aviso criou
local clouds: { Cloud } = {}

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
	if length < 0.01 then
		return
	end
	local frame = CFrame.lookAt((a + b) / 2, b)
	fade(neon(parent, Vector3.new(width, width, length), frame, color, transparency), Config.Seconds)
end

local function boltHeight(radius: number): number
	return math.max(Config.Height, radius * 6)
end

-- nuvem 3D (malha M_CloudV4 + raios M_CloudV4Bolts); nil se a malha não está no place (aí vale a de bolas)
local function makeMeshCloud(parent: Instance, base: Vector3, width: number, seconds: number): Cloud?
	local c = Config.Cloud
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local cloudSrc = assets and assets:FindFirstChild(c.Mesh)
	if cloudSrc == nil or not cloudSrc:IsA("MeshPart") then
		return nil
	end
	local boltsSrc = assets and assets:FindFirstChild(c.BoltsMesh)
	local k = width / c.MeshWidth
	local drift = if GuiService.ReducedMotionEnabled then Vector3.zero else Vector3.new(c.Drift, 0, 0)
	-- a origem do Blender (centro da base) vira o ponto `base`; a MeshPart fica no centro da própria caixa (offset medido)
	local function place(src: MeshPart, offset: { number }, transparency: number, glow: boolean): MeshPart
		local p = src:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless =
			true, false, false, false, false, true
		p.Size = src.Size * k
		if glow then
			p.Material = Enum.Material.Neon
			p.Color = rgb(c.BoltsColor)
			p.TextureID = ""
		else
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.new(1, 1, 1)
			p.TextureID = c.Texture
		end
		p.Transparency = 1
		p.CFrame = CFrame.new(base + Vector3.new(offset[1], offset[2], offset[3]) * k)
		p.Parent = parent
		if transparency < 1 then
			TweenService:Create(p, TweenInfo.new(c.FadeIn), { Transparency = transparency }):Play()
		end
		if drift ~= Vector3.zero then
			TweenService:Create(p, TweenInfo.new(seconds + c.FadeOut, Enum.EasingStyle.Sine), {
				CFrame = p.CFrame + drift,
			}):Play()
		end
		return p
	end
	local body = place(cloudSrc, c.CloudOffset, c.Transparency, false)
	local bolts: { BasePart } = {}
	if boltsSrc and boltsSrc:IsA("MeshPart") and not low() then
		table.insert(bolts, place(boltsSrc, c.BoltsOffset, 1, true)) -- só aparecem nas piscadas do golpe
	end
	-- luz roxa embaixo da nuvem
	local att = Instance.new("Attachment")
	att.WorldPosition = base - Vector3.new(0, 2, 0)
	att.Parent = body
	local light = Instance.new("PointLight")
	light.Color = rgb(Config.Violet)
	light.Brightness = 0
	light.Range = c.GlowRange
	light.Shadows = false
	light.Enabled = not low() -- Low (celular): sem luz por pixel
	light.Parent = att
	return { Center = base, Parts = { body }, Bolts = bolts, Light = light, Mesh = true }
end

local function registerCloud(entry: Cloud, center: Vector3, seconds: number): Cloud
	entry.Center = center
	table.insert(clouds, entry)
	task.delay(seconds + Config.Cloud.FadeOut + 1.5, function()
		local i = table.find(clouds, entry)
		if i then
			table.remove(clouds, i)
		end
	end)
	return entry
end

local function makeCloud(parent: Instance, center: Vector3, radius: number, seconds: number): Cloud
	local c = Config.Cloud
	local width = math.max(radius * c.Size, c.MinWidth)
	local n = if low() then 4 else c.Blobs
	local top = center + Vector3.new(0, boltHeight(radius) * c.Height + width * 0.15, 0)
	local reduced = GuiService.ReducedMotionEnabled
	local mesh = makeMeshCloud(parent, top - Vector3.new(0, width * 0.15, 0), width, seconds)
	if mesh then
		return registerCloud(mesh, center, seconds)
	end
	local parts: { BasePart } = {}
	for i = 1, n do
		local a = i * math.pi * 2 / n
		local d = width * (0.15 + 0.2 * (i % 3))
		local s = width * (0.35 + 0.1 * (i % 2))
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = rgb(c.Dark)
		p.Transparency = 1
		p.Size = Vector3.new(s, s * 0.55, s)
		p.Position = top + Vector3.new(math.cos(a) * d, (i % 2) * s * 0.1, math.sin(a) * d)
		p.Parent = parent
		TweenService:Create(p, TweenInfo.new(c.FadeIn), { Transparency = c.Transparency }):Play()
		if not reduced then
			TweenService:Create(p, TweenInfo.new(seconds + c.FadeOut, Enum.EasingStyle.Sine), {
				Position = p.Position + Vector3.new(c.Drift, 0, 0),
			}):Play()
		end
		table.insert(parts, p)
	end
	local light = Instance.new("PointLight")
	light.Color = rgb(Config.Violet)
	light.Brightness = 0
	light.Range = math.min(width, 60)
	light.Shadows = false
	light.Enabled = not low()
	light.Parent = parts[1]
	return registerCloud({ Center = center, Parts = parts, Bolts = {}, Light = light, Mesh = false }, center, seconds)
end

local function fadeCloud(entry: Cloud)
	for _, p in entry.Bolts do
		p:Destroy()
	end
	for _, p in entry.Parts do
		TweenService:Create(p, TweenInfo.new(Config.Cloud.FadeOut), { Transparency = 1 }):Play()
		task.delay(Config.Cloud.FadeOut + 0.05, function()
			p:Destroy() -- Destroy em peça já destruída não faz nada
		end)
	end
end

local function markTarget(parent: Instance, center: Vector3, radius: number, seconds: number)
	local cfg = Config.Warning
	local warning = Instance.new("Folder")
	warning.Name = "ThunderStrikeTarget"
	warning.Parent = parent
	local at = center + Vector3.yAxis * cfg.Lift
	local width = math.max(cfg.MinWidth, radius * cfg.Width)
	local span = radius * math.cos(math.pi / cfg.Sides) - width * 0.5
	for i = 1, cfg.Sides do
		local a = i * math.pi * 2 / cfg.Sides
		local radial = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = at + radial * span
		local length = radius * cfg.DashLength
		local frame = CFrame.lookAt(p, p + Vector3.new(radial.Z, 0, -radial.X))
		local edge = neon(warning, Vector3.new(width, cfg.Height, length), frame, rgb(cfg.Dark), 0.08)
		edge.Material = Enum.Material.SmoothPlastic
		neon(
			warning,
			Vector3.new(width * 0.46, cfg.Height, length * 0.82),
			frame + Vector3.yAxis * cfg.Height,
			rgb(Config.Blue),
			0.14
		)
	end
	for _, angle in { 0, math.pi / 2 } do
		local frame = CFrame.new(at + Vector3.yAxis * cfg.Height) * CFrame.Angles(0, angle, 0)
		local glint = neon(warning, Vector3.new(width * 0.6, cfg.Height, width * 4), frame, rgb(Config.White), 0.32)
		if not GuiService.ReducedMotionEnabled then
			TweenService:Create(glint, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Transparency = 0,
			}):Play()
		end
	end
	task.delay(seconds, function()
		warning:Destroy()
	end)
end

function LightningFx.warn(parent: Instance, center: Vector3, radius: number, seconds: number)
	markTarget(parent, center, radius, seconds)
	local entry = makeCloud(parent, center, radius, seconds)
	task.delay(seconds + 1, function()
		fadeCloud(entry) -- segurança: se o golpe não vier, a nuvem some mesmo assim
	end)
end

-- a nuvem acende no clarão e escurece de novo, depois some
local function lightCloud(parent: Instance, center: Vector3, radius: number)
	local entry: Cloud? = nil
	for _, e in clouds do
		if (e.Center - center).Magnitude < 4 then
			entry = e
			break
		end
	end
	local cloud = entry or makeCloud(parent, center, radius, Config.Seconds)
	local c = Config.Cloud
	for _, p in cloud.Bolts do
		-- raios finos piscando junto com o golpe
		task.spawn(function()
			for i = 1, c.BoltsFlashes do
				if not p.Parent then
					return
				end
				p.Transparency = c.BoltsTransparency
				task.wait(c.BoltsFlashSeconds)
				if p.Parent then
					p.Transparency = if i == c.BoltsFlashes then 1 else 0.8
				end
				task.wait(c.BoltsFlashSeconds)
			end
		end)
	end
	for _, p in cloud.Parts do
		if p.Parent and not cloud.Mesh then -- na nuvem 3D o clarão vem dos raios e da luz
			p.Color = rgb(c.Lit)
			TweenService:Create(p, TweenInfo.new(Config.Seconds, Enum.EasingStyle.Quad), { Color = rgb(c.Dark) }):Play()
		end
	end
	cloud.Light.Brightness = Config.Light
	TweenService:Create(cloud.Light, TweenInfo.new(Config.Seconds), { Brightness = 0 }):Play()
	task.delay(Config.Seconds + 0.2, function()
		fadeCloud(cloud)
	end)
end

local function bolt(parent: Instance, from: Vector3, height: number, segments: number, jitter: number, scale: number)
	local points = Lightning.bolt(height, segments, jitter, math.random)
	local halo = not low()
	for i = 2, #points do
		local a = from + Vector3.new(points[i - 1].X, points[i - 1].Y, points[i - 1].Z)
		local b = from + Vector3.new(points[i].X, points[i].Y, points[i].Z)
		line(parent, a, b, Config.Core * scale, rgb(Config.White), 0)
		line(parent, a, b, Config.Glow * scale, rgb(Config.Blue), 0.55)
		if halo then
			line(parent, a, b, Config.Halo * scale, rgb(Config.Violet), 0.8)
		end
	end
	return points
end

-- galho curto em zigue-zague
local function branch(parent: Instance, from: Vector3, to: Vector3, width: number)
	local last = from
	local n = Config.BranchSegments
	for i = 1, n do
		local t = i / n
		local p = from:Lerp(to, t)
		if i < n then
			p += Vector3.new(math.random() - 0.5, (math.random() - 0.5) * 0.5, math.random() - 0.5) * 8
		end
		line(parent, last, p, width * (1 - t * 0.6), rgb(Config.White), 0.05)
		line(parent, last, p, width * 3, rgb(Config.Blue), 0.6)
		last = p
	end
end

function LightningFx.strike(parent: Instance, center: Vector3, radius: number)
	local quality = low()
	local height = boltHeight(radius)
	local segments = if quality then Config.Segments // 2 else Config.Segments
	local points = bolt(parent, center, height, segments, Config.Jitter, 1)
	for i = 1, if quality then 2 else Config.Branches do
		local p = points[math.random(2, #points - 1)]
		local from = center + Vector3.new(p.X, p.Y, p.Z)
		local angle = i * math.pi * 2 / Config.Branches + math.random()
		local to = from + Vector3.new(math.cos(angle) * radius * 0.8, -height * 0.12, math.sin(angle) * radius * 0.8)
		branch(parent, from, to, Config.Core * 0.45)
	end
	if not quality and not GuiService.ReducedMotionEnabled then
		task.delay(Config.Flicker, function()
			if parent.Parent then
				bolt(parent, center, height, segments, Config.Jitter * 0.6, 0.6)
			end
		end)
	end
	lightCloud(parent, center, radius)

	-- bola de clarão no impacto: cresce e some (não é círculo no chão)
	local flash = neon(parent, Vector3.one * 2, CFrame.new(center + Vector3.new(0, 2, 0)), rgb(Config.White), 0.1)
	flash.Shape = Enum.PartType.Ball
	TweenService:Create(flash, TweenInfo.new(Config.FlashSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * radius * Config.FlashSize,
		Transparency = 1,
	}):Play()
	task.delay(Config.FlashSeconds + 0.05, function()
		flash:Destroy()
	end)

	local holder = neon(parent, Vector3.one, CFrame.new(center + Vector3.new(0, 2, 0)), rgb(Config.Blue), 1)
	local light = Instance.new("PointLight")
	light.Color = rgb(Config.Blue)
	light.Brightness = Config.Light
	light.Range = Config.LightRange
	light.Shadows = false
	light.Enabled = not low()
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(Config.Seconds), { Brightness = 0 }):Play()
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(rgb(Config.White), rgb(Config.Blue))
	sparks.Size = NumberSequence.new(1.6, 0.1)
	sparks.Lifetime = NumberRange.new(0.3, 0.6)
	sparks.Speed = NumberRange.new(radius * 1.5, radius * 3)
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
