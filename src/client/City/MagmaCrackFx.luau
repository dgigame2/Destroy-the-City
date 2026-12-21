--!strict
-- Rachaduras de lava do Volcanic Cataclysm (skill 14, Magma Titan; números em Config/MagmaCrackFxConfig).
-- new/update: as peças de malha abrem do centro para fora, anel por anel, rente ao chão e acompanhando o centro da
-- zona a cada frame (parada no ponto mirado ou seguindo o tornado). release: ficam um instante e somem com fade.
-- erupt: jato de lava, pedras, fumaça e brasas no centro + jatos menores nos pontos dos veios (no lugar da bola
-- laranja e da poeira gigantes do burst antigo; nada cobre a tela). Só aparência, sem física.
-- Faltando qualquer malha da qualidade usada, new devolve nil / available é false e o SkillFx usa o visual antigo.

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.MagmaCrackFxConfig)
local MagmaCracks = require(Shared.Logic.MagmaCracks)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local DebrisFx = require(script.Parent.SkillDebrisFx)

local MagmaCrackFx = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

type Piece = {
	Part: MeshPart,
	Base: Vector3,
	Offset: Vector3,
	Start: number,
	Glow: Color3?, -- cor do Neon (Lava/Brasa); nil = rocha fosca
	Last: number, -- último fator de abertura aplicado (evita mexer no Size à toa)
}

export type State = {
	Folder: Folder,
	Pieces: { Piece },
	Holder: Part,
	Emitters: { ParticleEmitter },
	Light: PointLight,
	Fit: number,
}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function source(name: string): MeshPart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = assets and assets:FindFirstChild(Config.Prefix .. name)
	if found and found:IsA("MeshPart") then
		return found
	end
	return nil
end

-- qualidade baixa: gráfico Low ou slider EFFECTS baixo => peças Low e menos partículas
function MagmaCrackFx.lowQuality(): boolean
	return QualityTier.current().Name == "Low" or Options.fxScale() < Config.LowFx
end

local function names(low: boolean): { string }
	return MagmaCracks.pieces(Config.Offsets, if low then Config.Low else Config.High)
end

-- todas as malhas da qualidade estão no place?
function MagmaCrackFx.available(low: boolean): boolean
	for _, name in names(low) do
		if source(name) == nil then
			return false
		end
	end
	return true
end

local function invisible(parent: Instance, size: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Massless = true
	p.Transparency = 1
	p.Size = size
	p.Parent = parent
	return p
end

local function numbers(a: number, b: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function lavaColors(): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 235, 120)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 120, 20)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 25, 10)),
	})
end

local function smoke(parent: Instance, size0: number, size1: number, life: number, speed: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Color = ColorSequence.new(Color3.fromRGB(70, 62, 58), Color3.fromRGB(40, 36, 34))
	e.Size = numbers(size0, size1)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.6, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(life * 0.7, life)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(25, 25)
	e.Acceleration = Vector3.new(0, speed * 0.3, 0)
	e.Drag = 1.5
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.LightInfluence = 1
	e.Rate = 0
	e.Parent = parent
	return e
end

local function sparks(parent: Instance, size: number, life: number, speed: number, spread: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.Color = lavaColors()
	e.Size = numbers(size, size * 0.2)
	e.Transparency = numbers(0, 1)
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(spread, spread)
	e.Acceleration = Vector3.new(0, -speed * 0.4, 0)
	e.Drag = 1
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rate = 0
	e.Parent = parent
	return e
end

local function lava(
	parent: Instance,
	size: number,
	speedMin: number,
	speedMax: number,
	gravity: number
): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Color = lavaColors()
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(0.7, size * 0.8),
		NumberSequenceKeypoint.new(1, size * 0.3),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.8, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(1.2, 1.9)
	e.Speed = NumberRange.new(speedMin, speedMax)
	e.SpreadAngle = Vector2.new(18, 18)
	e.Acceleration = Vector3.new(0, -gravity, 0)
	e.LightEmission = 0.8
	e.LightInfluence = 0
	e.Rate = 0
	e.Parent = parent
	return e
end

function MagmaCrackFx.new(parent: Instance, low: boolean): State?
	local list = names(low)
	if #list == 0 then
		return nil
	end
	for _, name in list do
		if source(name) == nil then
			return nil
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "MagmaCracks"
	local open = Config.Open
	local pieces: { Piece } = {}
	for _, name in list do
		local src = source(name) :: MeshPart
		local kind = Config.Kinds[MagmaCracks.kind(name)] or Config.Kinds.Rocha
		local part = src:Clone()
		-- o import do GLB traz SurfaceAppearance, que passa por cima de Color/TextureID/Neon (tudo fica cinza)
		for _, child in part:GetChildren() do
			if child:IsA("SurfaceAppearance") then
				child:Destroy()
			end
		end
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = false
		part.Material = (Enum.Material :: any)[kind.Material]
		part.TextureID = ""
		part.Color = rgb(kind.Color)
		part.Transparency = 1
		part.Parent = folder
		local off = Config.Offsets[name]
		table.insert(pieces, {
			Part = part,
			Base = src.Size,
			Offset = Vector3.new(off[1], off[2], off[3]),
			Start = MagmaCracks.ringStart(
				Config.Rings,
				MagmaCracks.ring(name),
				Config.ModelRadius,
				open.Delay,
				open.Seconds
			),
			Glow = if kind.Material == "Neon" then rgb(kind.Color) else nil,
			Last = -1,
		})
	end
	-- brilho durante a skill: brasas e fumaça fina subindo das rachaduras + luz laranja
	local holder = invisible(folder, Vector3.new(4, 0.2, 4))
	holder.Name = "MagmaGlow"
	local glow = Config.Glow
	local fx = Options.fxScale()
	local embers = sparks(holder, 0.6, 1.6, 12, 30)
	embers.Acceleration = Vector3.new(0, 6, 0)
	embers.Rate = glow.Embers * fx
	local fume = smoke(holder, 3, 7, 2.2, 6)
	fume.Rate = glow.Smoke * fx
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 120, 30)
	light.Brightness = glow.LightBrightness
	light.Range = glow.LightRange
	light.Shadows = false
	light.Enabled = not MagmaCrackFx.lowQuality() -- Low (celular): sem luz por pixel
	light.Parent = holder
	folder.Parent = parent
	return { Folder = folder, Pieces = pieces, Holder = holder, Emitters = { embers, fume }, Light = light, Fit = 1 }
end

-- center: chão no meio da zona; radius: raio atual da zona; t: segundos desde o Q; yaw: giro (MagmaCracks.yaw)
function MagmaCrackFx.update(state: State, center: Vector3, radius: number, t: number, yaw: number)
	local fit = MagmaCracks.fit(radius, Config.ModelRadius, Config.Span)
	state.Fit = fit
	local frame = CFrame.new(center + Vector3.new(0, Config.Lift, 0)) * CFrame.Angles(0, yaw, 0)
	local reduced = GuiService.ReducedMotionEnabled
	local open = Config.Open
	local pulse = if reduced then 0 else (0.5 + 0.5 * math.sin(t * Config.Pulse.Speed)) * Config.Pulse.Amount
	for _, piece in state.Pieces do
		local e = if reduced then 1 else MagmaCracks.reveal(t, piece.Start, open.RingTime)
		local part = piece.Part
		if e <= 0 then
			part.Transparency = 1
			continue
		end
		local g = open.StartScale + (1 - open.StartScale) * e
		local key = fit * g * e
		if key ~= piece.Last then
			piece.Last = key
			part.Size =
				Vector3.new(piece.Base.X * fit * g, math.max(piece.Base.Y * fit * e, 0.001), piece.Base.Z * fit * g)
			part.Transparency = 1 - e
		end
		part.CFrame = frame * CFrame.new(piece.Offset.X * fit * g, piece.Offset.Y * fit * e, piece.Offset.Z * fit * g)
		if piece.Glow then
			part.Color = (piece.Glow :: Color3):Lerp(Color3.new(0.35, 0.05, 0), pulse)
		end
	end
	local area = radius * Config.Glow.Area * 2
	state.Holder.Size = Vector3.new(area, 0.2, area)
	state.Holder.CFrame = CFrame.new(center + Vector3.new(0, 0.5, 0))
	state.Light.Range = math.min(Config.Glow.LightRange, radius)
end

-- fim da skill: para as partículas, segura um instante e some com fade; depois apaga tudo
function MagmaCrackFx.release(state: State)
	for _, e in state.Emitters do
		e.Enabled = false
	end
	local info = TweenInfo.new(Config.Fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, Config.Hold)
	for _, piece in state.Pieces do
		TweenService:Create(piece.Part, info, { Transparency = 1 }):Play()
	end
	TweenService:Create(state.Light, info, { Brightness = 0 }):Play()
	task.delay(Config.Hold + Config.Fade + 0.1, function()
		state.Folder:Destroy()
	end)
end

-- apaga na hora (sem fade)
function MagmaCrackFx.destroy(state: State)
	state.Folder:Destroy()
end

-- O primeiro rasgo e as placas desalinhadas só existem no cliente.
local function rupture(parent: Instance, center: Vector3, radius: number, yaw: number, low: boolean)
	local cfg = Config.Erupt.Crust
	local reduced = GuiService.ReducedMotionEnabled
	local folder = Instance.new("Folder")
	folder.Name = "MagmaRupture"
	folder.Parent = parent
	local root = CFrame.new(center) * CFrame.Angles(0, yaw, 0)
	local span = radius * cfg.Span
	local count = if low then 2 else 4
	for i = 1, count do
		local side = if i % 2 == 0 then 1 else -1
		local line = root * CFrame.Angles(0, (i - 1) * 2 * math.pi / count + side * 0.16, 0)
		local along = span * (0.62 + (i % 3) * 0.12)
		local crack = invisible(folder, Vector3.new(span * 0.11, 0.13, along))
		crack.Name = "HotFault"
		crack.CFrame = line * CFrame.new(side * span * 0.041, 0.13, -along * 0.44)
		crack.Material = Enum.Material.Neon
		crack.Color = rgb(Config.Kinds.Lava.Color)
		crack.Transparency = 0.11
		TweenService:Create(crack, TweenInfo.new(cfg.GlowTime), {
			Color = rgb(Config.Kinds.Brasa.Color),
			Transparency = 1,
		}):Play()

		local slab = Instance.new("WedgePart")
		slab.Name = "RaisedCrust"
		slab.Anchored, slab.CanCollide, slab.CanQuery, slab.CanTouch, slab.CastShadow = true, false, false, false, false
		slab.Material = Enum.Material.Slate
		slab.Color = rgb(Config.Kinds.Rocha.Color)
		slab.Size = Vector3.new(span * 0.33, math.max(0.19, span * 0.1), along * 0.82)
		local ground = line * CFrame.new(side * span * 0.24, slab.Size.Y * 0.39, -along * 0.50)
		slab.CFrame = ground * CFrame.Angles(0, side * 0.32, 0)
		slab.Parent = folder
		local lift = if reduced then 0 else span * cfg.Lift
		local raised = slab.CFrame
			* CFrame.new(side * span * 0.09, lift, 0)
			* CFrame.Angles(if reduced then 0 else -0.22, 0, if reduced then 0 else side * 0.29)
		TweenService:Create(slab, TweenInfo.new(cfg.LiftTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = raised,
		}):Play()
		task.delay(cfg.LiftTime, function()
			if slab.Parent == nil then
				return
			end
			TweenService:Create(slab, TweenInfo.new(cfg.FallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = ground - Vector3.yAxis * slab.Size.Y * 0.38,
				Transparency = 1,
			}):Play()
		end)
	end
	Debris:AddItem(folder, math.max(cfg.GlowTime, cfg.LiftTime + cfg.FallTime))
end

-- jato de lava + fumaça num ponto (scale: 1 = central)
local function jet(parent: Instance, at: Vector3, fit: number, scale: number, lavaCount: number, smokeCount: number)
	local e = Config.Erupt
	local holder = invisible(parent, Vector3.one)
	holder.Name = "MagmaJet"
	holder.CFrame = CFrame.new(at + Vector3.new(0, 0.5, 0))
	local speed = math.sqrt(fit) * scale
	lava(holder, e.LavaSize * fit * scale, e.LavaSpeed[1] * speed, e.LavaSpeed[2] * speed, e.Gravity):Emit(lavaCount)
	local s0 = math.min(e.SmokeSize * fit * scale, e.SmokeMax / e.SmokeGrow)
	local fume = smoke(holder, s0, math.min(s0 * e.SmokeGrow, e.SmokeMax), 2.6, 18 * speed)
	task.delay(e.SmokeDelay, function()
		if holder.Parent then
			fume:Emit(smokeCount)
		end
	end)
	task.delay(3.2, function()
		holder:Destroy()
	end)
	return holder
end

-- erupção no fim: center = chão no meio da zona; zoneRadius = raio da zona; yaw = giro das rachaduras
function MagmaCrackFx.erupt(parent: Instance, center: Vector3, zoneRadius: number, yaw: number, low: boolean)
	local e = Config.Erupt
	local fit = MagmaCracks.fit(zoneRadius, Config.ModelRadius, Config.Span)
	local fx = Options.fxScale()
	rupture(parent, center, zoneRadius, yaw, low)
	-- centro: jato grande, faíscas e clarão (luz, não peça Neon na frente da câmera)
	local main = jet(parent, center, fit, 1, MagmaCracks.count(e.Lava, fx, 6), MagmaCracks.count(e.Smoke, fx, 2))
	sparks(main, 0.5 * fit, 1.4, 60 * math.sqrt(fit), 50):Emit(MagmaCracks.count(e.Embers, fx, 4))
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 130, 40)
	light.Brightness = e.Light
	light.Range = e.LightRange
	light.Shadows = false
	light.Enabled = not MagmaCrackFx.lowQuality()
	light.Parent = main
	TweenService:Create(light, TweenInfo.new(e.LightSeconds), { Brightness = 0 }):Play()
	-- pedras voando (poucas e pequenas)
	DebrisFx.burst(parent, center, zoneRadius * e.Crust.ChipSpread, "Magma", MagmaCracks.count(e.Crust.Chips, fx, 3))
	-- jatos nos veios, do centro para fora
	local every = if low then e.LowJetEvery else 1
	local lavaCount = MagmaCracks.count(e.JetLava, fx, 3)
	local smokeCount = MagmaCracks.count(e.JetSmoke, fx, 1)
	for i, p in Config.Jets do
		if (i - 1) % every ~= 0 then
			continue
		end
		local x, z = MagmaCracks.rotate(p[1], p[3], yaw, fit)
		task.delay(MagmaCracks.jetDelay(p[1], p[3], Config.ModelRadius, e.JetStagger), function()
			if parent.Parent then
				jet(parent, center + Vector3.new(x, 0, z), fit, e.JetScale, lavaCount, smokeCount)
			end
		end)
	end
end

return MagmaCrackFx
