--!strict
-- Funil do Crosswind Collapse (Twin Vortex): UM dos dois tornados do modelo Twin_Vortex, isolado (só as peças dele),
-- com giro e vento (TornadoVfx) como no tornado do jogador. Um por zona (SkillLooks.builders.Crosswind).
-- Só aparência, sem colisão. Sem o modelo no place, new devolve nil e o SkillLooks usa o funil antigo de discos.

local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.CrosswindFxConfig)
local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local Options = require(script.Parent.Parent.Options)
local DebrisFx = require(script.Parent.SkillDebrisFx)
local QualityTier = require(script.Parent.QualityTier)
local TornadoVfx = require(script.Parent.TornadoVfx)
local VisualModels = require(script.Parent.VisualModels)

local CrosswindFx = {}

local function tint(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local MOUTH = tint(Config.MouthColor)
local DUST = tint(Config.CompressionTint)
local CONTACT = tint(Config.ImpactTint)

local function make(class: "WedgePart" | "Part", name: string, color: Color3): BasePart
	local p: BasePart = if class == "WedgePart" then Instance.new("WedgePart") else Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Color = color
	p.Transparency = 1
	return p
end

export type Funnel = {
	Root: BasePart,
	Model: Model,
	Vfx: TornadoVfx.Vfx,
	Mouth: { BasePart },
	MouthSize: Vector3,
	Compression: { BasePart },
	DustRoot: BasePart,
	Dust: ParticleEmitter,
	Axis: Vector2, -- eixo do funil no modelo (unidades do modelo, x e z)
	Angle: number,
	Last: number,
	Seen: number, -- visibilidade aplicada por último (0..1)
	Unit: number, -- escala aplicada ao vento por último
	Base: { [BasePart]: number }, -- transparência original de cada peça
}

-- Def do modelo só com as peças deste funil e o Profile de UM funil (o do modelo soma os dois: raio - distância do eixo)
local function funnelDef(whole: SpinModelConfig.Model, pieces: { string }): (SpinModelConfig.Model, Vector2)
	local mine: { [string]: SpinModelConfig.Piece } = {}
	for _, name in pieces do
		mine[name] = whole.Pieces[name]
	end
	local origin = mine[pieces[1]].Origin
	local axis = math.abs(origin[1])
	local profile = {}
	for _, p in whole.Profile do
		table.insert(profile, { p[1], math.max(p[2] - axis, Config.MinRadius) })
	end
	return {
		Light = whole.Light,
		Tint = whole.Tint,
		DustColor = whole.DustColor,
		Height = whole.Height,
		Profile = profile,
		Pieces = mine,
	},
		Vector2.new(origin[1], origin[3])
end

local function quality(): number
	return Options.fxScale() * Config.Particles
end

-- index: zona (1 = funil A, 2 = funil B)
function CrosswindFx.new(parent: Instance, index: number): Funnel?
	local whole = SpinModelConfig.Models[Config.Model]
	local pick = Config.Funnels[(index - 1) % #Config.Funnels + 1]
	local model = VisualModels.clone(Config.Model)
	if whole == nil or model == nil then
		if model then
			model:Destroy()
		end
		return nil
	end
	local def, axis = funnelDef(whole, pick.Pieces)
	local root = make("Part", "CrosswindFunnel", MOUTH)
	root.Size = Vector3.one
	root.Parent = parent
	local base: { [BasePart]: number } = {}
	for _, child in model:GetChildren() do
		if def.Pieces[child.Name] == nil then
			child:Destroy() -- peças do outro funil (e Debris)
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			base[d] = d.Transparency
		end
	end
	if next(base) == nil then
		model:Destroy()
		root:Destroy()
		return nil
	end
	model.Parent = root
	local mouthSize = model:GetExtentsSize() / model:GetScale()
	local mouth: { BasePart } = {}
	for _ = 1, 3 do
		local p = make("Part", "CrosswindMouth", MOUTH)
		p.Material = Enum.Material.Neon
		p.Parent = root
		table.insert(mouth, p)
	end
	local compression: { BasePart } = {}
	for i = 1, Config.CompressionLanes do
		local tip = make("WedgePart", "CrosswindPinchCurrent", if i % 2 == 1 then MOUTH else DUST)
		tip.Material = Enum.Material.SmoothPlastic
		tip.Parent = root
		table.insert(compression, tip)
	end
	local dustRoot = make("Part", "CrosswindPinchDust", DUST)
	dustRoot.Size = Vector3.one * 0.12
	dustRoot.Parent = root
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = Config.DustTexture
	dust.Enabled = false
	dust.EmissionDirection = Enum.NormalId.Front
	dust.Rate = Config.DustRate
	dust.Color = ColorSequence.new(DUST, MOUTH)
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.8),
		NumberSequenceKeypoint.new(0.2, 0.58),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(0.12, 0.19)
	dust.SpreadAngle = Vector2.new(9, 5)
	dust.Drag = 3
	dust.Parent = dustRoot
	return {
		Mouth = mouth,
		Compression = compression,
		DustRoot = dustRoot,
		Dust = dust,
		MouthSize = mouthSize,
		Root = root,
		Model = model,
		Vfx = TornadoVfx.new(root, def, false),
		Axis = axis,
		Angle = math.random() * math.pi * 2,
		Last = os.clock(),
		Seen = -1,
		Unit = 0,
		Base = base,
	}
end

-- 0 = invisível, 1 = cheio, conforme a fração (0..1) da duração da skill
function CrosswindFx.visible(progress: number): number
	local inn = math.clamp(progress / Config.FadeIn, 0, 1)
	local out = math.clamp((1 - progress) / Config.FadeOut, 0, 1)
	return math.min(inn, out)
end

-- chamado todo frame. at: chão no centro da zona. radius: raio da zona. progress: fração da duração
function CrosswindFx.update(f: Funnel, at: Vector3, radius: number, progress: number, pinch: Vector3?)
	local now = os.clock()
	local dt = math.min(now - f.Last, 0.1)
	f.Last = now
	local reduced = GuiService.ReducedMotionEnabled
	local seen = if reduced then 1 else CrosswindFx.visible(progress)
	local spin = if reduced then Config.ReducedSpin else 1
	f.Angle = (f.Angle + dt * Config.Spin * spin * math.pi * 2) % (math.pi * 4)
	local enter = math.clamp(progress / Config.FadeIn, 0, 1)
	local grow = if reduced then 1 else Config.GrowFrom + (1 - Config.GrowFrom) * enter
	-- unidade = studs por unidade do modelo (altura do funil = raio x Height)
	local unit = math.max(radius * Config.Height * grow / f.Vfx.Def.Height, 0.01)
	if math.abs(unit - f.Unit) > f.Unit * 0.02 then
		f.Unit = unit
		f.Model:ScaleTo(unit)
		TornadoVfx.resize(f.Vfx, unit, quality())
	end
	if math.abs(seen - f.Seen) > 0.01 then
		f.Seen = seen
		for part, orig in f.Base do
			part.Transparency = 1 - (1 - orig) * seen
		end
	end
	f.Root.CFrame = CFrame.new(at) -- as fitas de vento ficam presas na raiz
	-- as peças ficam deslocadas do eixo do funil (Origin): recua a base para o eixo cair em `at`
	local base = CFrame.new(at) * CFrame.new(-f.Axis.X * f.Unit, 0, -f.Axis.Y * f.Unit)
	local low = QualityTier.current().Name == "Low" or Options.fxScale() < Config.WindMinScale
	local closing = math.clamp((progress - Config.ClosingStart) / (1 - Config.ClosingStart), 0, 1)
	TornadoVfx.update(f.Vfx, f.Model, base, f.Angle, dt, 0, 0, low or seen <= 0 or closing > 0.7)

	-- Mesma marca recortada nas duas bocas. As pontas voltadas ao centro sobrevivem à última contração.
	local gap = if pinch then pinch - at else Vector3.zero
	local angle = if gap.Magnitude > 0.001 then math.atan2(gap.Z, gap.X) else 0
	local span = math.max(f.MouthSize.X, f.MouthSize.Z) * Config.MouthSpan * 0.5 * f.Unit
	local height = f.MouthSize.Y * Config.MouthHeight * f.Unit
	local step = Config.MouthArc * (1 - 0.45 * closing)
	local thick = math.max(0.06, span * Config.MouthThickness)
	local alpha = enter * (1 - (1 - Config.MouthMinAlpha) * (1 - seen))
	for i, p in f.Mouth do
		local a = angle + (i - 2) * step * 1.35
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local mark = at + Vector3.new(0, height, 0) + out * span
		p.CFrame = CFrame.lookAt(mark, mark + Vector3.new(-out.Z, 0, out.X))
		p.Size = Vector3.new(thick, thick, math.max(0.08, span * step))
		p.Transparency = if low and i ~= 2 then 1 else 1 - alpha * 0.83
	end

	-- A poeira viaja para o eixo da pinça. Quanto menor o vão, mais curto e estreito o fluxo.
	local flat = Vector3.new(gap.X, 0, gap.Z)
	local distance = flat.Magnitude
	local active = closing > 0 and distance > 0.1
	f.Dust.Enabled = active and not reduced and not low and closing < 0.94
	if active then
		local inward = flat.Unit
		local side = Vector3.new(inward.Z, 0, -inward.X)
		local dustAt = at + inward * distance * 0.26 + Vector3.yAxis * math.max(0.11, radius * 0.04)
		f.DustRoot.CFrame = CFrame.lookAt(dustAt, dustAt + inward)
		f.Dust.Speed = NumberRange.new(distance * 1.7, distance * 2.9)
		f.Dust.Size = NumberSequence.new(math.max(0.1, math.min(2.5, radius * (0.24 - closing * 0.13))))
		local count = if low or reduced then Config.LowCompressionLanes else Config.CompressionLanes
		for i, part in f.Compression do
			local cycle = if reduced then 0.32 else ((progress * Config.CompressionSpeed + i * 0.31) % 1)
			local stepIn = 0.12 + cycle * 0.68
			local lane = (i - 1) / math.max(count - 1, 1) * 2 - 1
			local spread = math.min(radius * 0.27, distance * 0.2) * (1 - stepIn)
			local pos = at
				+ inward * distance * stepIn
				+ side * lane * spread
				+ Vector3.yAxis * math.max(0.11, radius * (0.13 - 0.09 * stepIn) * (1 - closing * 0.35))
			part.CFrame = CFrame.lookAt(pos, pos + inward)
			part.Size = Vector3.new(
				math.max(0.045, spread * 0.36),
				math.max(0.035, spread * 0.19),
				math.max(0.05, distance * 0.17)
			)
			part.Transparency = if i <= count
				then 1 - math.sin(cycle * math.pi) * math.min(closing * 3, distance / radius, 0.85)
				else 1
		end
	else
		for _, part in f.Compression do
			part.Transparency = 1
		end
	end
end

-- Uma frente contínua em forma de arco quebrado, com ápice baixo e leitura mais forte na direção da pinça.
function CrosswindFx.impact(parent: Instance, center: Vector3, radius: number, axis: Vector3?)
	local low = QualityTier.current().Name == "Low"
	local reduced = GuiService.ReducedMotionEnabled
	local count = if low then Config.LowImpactSegments else Config.ImpactSegments
	local secs = Config.ImpactSeconds
	local fx = if axis and axis.Magnitude > 0.001 then axis.Unit else Vector3.xAxis
	local phase = math.atan2(fx.Z, fx.X)
	for i = 1, count do
		local a = phase + (i - 1) / count * math.pi * 2
		local strength = 0.62 + 0.38 * math.abs(math.cos(a - phase))
		local irregular = 0.9 + 0.1 * math.sin(i * 7.13)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local tangent = Vector3.new(-out.Z, 0, out.X)
		local start = center + Vector3.yAxis * (radius * 0.06) + out * radius * (if reduced then 0.72 else 0.16)
		local finish = center + Vector3.yAxis * (radius * 0.036) + out * radius * strength * irregular
		local piece = make("WedgePart", "CrosswindContactFront", if i % 3 == 0 then MOUTH else CONTACT)
		piece.Material = Enum.Material.SmoothPlastic
		piece.Transparency = 0.19
		piece.CFrame = CFrame.lookAt(start, start + tangent)
		local span = radius * 2 * math.pi / count * strength
		piece.Size = Vector3.new(radius * 0.1, radius * 0.1, span * (if reduced then 0.67 else 0.24))
		piece.Parent = parent
		local goal: { [string]: any } = { Transparency = 1 }
		if not reduced then
			goal.CFrame = CFrame.lookAt(finish, finish + tangent)
			goal.Size = Vector3.new(radius * 0.08, radius * 0.038, span * irregular * 0.92)
		end
		TweenService:Create(piece, TweenInfo.new(secs, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
		Debris:AddItem(piece, secs)
	end

	local core = make("WedgePart", "CrosswindContactCore", CONTACT)
	core.Material = Enum.Material.Neon
	core.Size = Vector3.new(radius * 0.43, radius * 0.09, radius * 0.19)
	local at = center + Vector3.yAxis * (radius * 0.075)
	core.CFrame = CFrame.lookAt(at, at + fx)
	core.Transparency = 0.18
	core.Parent = parent
	TweenService:Create(core, TweenInfo.new(secs * 0.45), { Transparency = 1 }):Play()
	Debris:AddItem(core, secs * 0.46)
	DebrisFx.burst(
		parent,
		center,
		radius,
		"Wind",
		if low then Config.LowImpactDebrisCount else Config.ImpactDebrisCount,
		fx
	)
end

function CrosswindFx.destroy(f: Funnel)
	TornadoVfx.destroy(f.Vfx)
	f.Root:Destroy()
end

return CrosswindFx
