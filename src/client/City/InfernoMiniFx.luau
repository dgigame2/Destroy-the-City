--!strict
-- Visual da Inferno Spiral (skill do Firenado; números em Config/InfernoMiniFxConfig): um mini Firenado adaptado
-- ao do jogador (mesmo modelo, giro e vento) em 85% do tamanho, seguindo a zona de dano. Sem o GroundFx no pé
-- (as placas dele ficavam no chão). Rastro: só riscos de cinza e brasas com as cores do chão do Firenado
-- (Config/GroundFxConfig), que somem sozinhos.
-- Só aparência, sem física. Sem o modelo no place, new devolve nil e SkillFx usa o visual antigo.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.InfernoMiniFxConfig)
local GroundFxConfig = require(Shared.Config.GroundFxConfig)
local SpinModelConfig = require(Shared.Config.SpinModelConfig)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local GroundMath = require(Shared.Logic.GroundFx)
local Options = require(script.Parent.Parent.Options)
local SkillDebrisFx = require(script.Parent.SkillDebrisFx)
local QualityTier = require(script.Parent.QualityTier)
local TornadoVfx = require(script.Parent.TornadoVfx)
local VisualModels = require(script.Parent.VisualModels)

local InfernoMiniFx = {}

export type State = {
	Folder: Folder,
	Root: BasePart,
	Model: Model,
	Vfx: TornadoVfx.Vfx,
	Contact: number, -- raio de contato do chão (studs), mesma conta do GroundFx
	Final: number,
	Spin: number,
	Angle: number,
	Last: number,
	NextDrop: number,
	LastAt: Vector3?,
	Lean: Vector3,
	Mouth: { [BasePart]: Vector3 },
}

local function quality(): number
	return Options.fxScale() * Config.Mini.Particles
end

-- radius: raio do tornado do jogador (o mesmo que o servidor manda no SkillFx)
function InfernoMiniFx.new(parent: Instance, radius: number): State?
	local name = Config.Mini.Model
	local model = VisualModels.clone(name)
	local spin = SpinModelConfig.Models[name]
	local form = nil
	for _, f in TornadoConfig.Forms do
		if f.Name == name then
			form = f
		end
	end
	if model == nil or spin == nil or form == nil then
		if model then
			model:Destroy()
		end
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "InfernoMini"
	folder.Parent = parent
	local root = Instance.new("Part")
	root.Name = "MiniFirenado"
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.CastShadow = false
	root.Transparency = 1
	root.Size = Vector3.one
	root.Parent = folder
	model.Parent = root
	-- mesma conta do tornado do jogador (altura = raio x Height da forma), em Mini.Size
	model:ScaleTo(model:GetScale() * (Config.Mini.Size * radius * form.Height) / model:GetExtentsSize().Y)
	local final = model:GetScale()
	local vfx = TornadoVfx.new(root, spin, false)
	local look = GroundFxConfig.Forms[name]
	local contact =
		GroundMath.contactRadius(spin.Profile, final, GroundFxConfig.Common.ProfileAt, if look then look.Scale else 1)
	local mouth: { [BasePart]: Vector3 } = {}
	for _, pieceName in { "Outer", "Inner", "Smoke" } do
		local part = model:FindFirstChild(pieceName)
		if part and part:IsA("BasePart") then
			local k = Config.Mini.Mouth
			mouth[part] = part.Size * Vector3.new(k, 1, k)
			if pieceName == "Smoke" then
				part.Transparency = math.max(part.Transparency, Config.Mini.SmokeTransparency)
			end
		end
	end
	model:ScaleTo(final * Config.Mini.StartScale)
	for part, size in mouth do
		part.Size = size * Config.Mini.StartScale
	end
	TornadoVfx.resize(vfx, model:GetScale(), quality())
	return {
		Folder = folder,
		Root = root,
		Model = model,
		Vfx = vfx,
		Contact = contact,
		Final = final,
		Spin = form.Spin,
		Angle = 0,
		Last = os.clock(),
		NextDrop = 0,
		LastAt = nil,
		Lean = Vector3.zero,
		Mouth = mouth,
	}
end

local function fadeAway(p: BasePart, seconds: number, goal: { [string]: any })
	goal.Transparency = 1
	TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), goal):Play()
	Debris:AddItem(p, seconds + 0.1)
end

local function piece(parent: Instance, size: Vector3, color: Color3, material: Enum.Material, transparency: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency
	p.Parent = parent
	return p
end

local TEX = Config.Impact.Textures

local function seq(...: number): NumberSequence
	local v = { ... }
	local keys = {}
	for i, value in v do
		table.insert(keys, NumberSequenceKeypoint.new((i - 1) / (#v - 1), value))
	end
	return NumberSequence.new(keys)
end

local function colors(...: Color3): ColorSequence
	local v = { ... }
	local keys = {}
	for i, value in v do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#v - 1), value))
	end
	return ColorSequence.new(keys)
end

-- uma camada do estouro: emissor parado que solta `count` partículas de uma vez
local function layer(host: BasePart, count: number, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Rotation = NumberRange.new(0, 360)
	e.SpreadAngle = Vector2.new(180, 180)
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Parent = host
	e:Emit(count)
end

local function host(parent: Instance, at: Vector3, size: Vector3, seconds: number): Part
	local h = piece(parent, size, Color3.new(), Enum.Material.SmoothPlastic, 1)
	h.Position = at
	Debris:AddItem(h, seconds)
	return h
end

-- rastro: um punhado de riscos de cinza deitados e brasas subindo, no chão onde o mini está
local function seam(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	width: number,
	color: Color3,
	material: Enum.Material,
	seconds: number
)
	local mid = (a + b) * 0.5
	local part = piece(parent, Vector3.new(width, 0.032, (a - b).Magnitude), color, material, 0.15)
	part.CFrame = CFrame.lookAt(mid, b)
	fadeAway(part, seconds, {})
end

local function drop(state: State, parent: Instance, at: CFrame, contact: number)
	local cfg = Config.Trail
	local look = GroundFxConfig.Forms[Config.Mini.Model]
	local q = quality()
	local thick = GroundFxConfig.Common.Thickness
	for _ = 1, math.max(1, math.floor(cfg.Ash * q + 0.5)) do
		local a, d = math.random() * math.pi * 2, math.random() * contact * cfg.Spread
		local len = contact * cfg.AshLength * (0.6 + math.random() * 0.6)
		local floor = at * CFrame.new(math.cos(a) * d, thick / 2 + 0.02, math.sin(a) * d)
		local from = floor.Position
		local width = contact * look.Streak.Width * 1.45
		-- risco queimado em zigue-zague, com miolo ainda em brasa
		for step = 1, 3 do
			local side = (math.random() - 0.5) * len * 0.45
			local to = floor.Position + floor.ZVector * len * step / 3 + floor.RightVector * side
			local w = width * (1.15 - step * 0.27)
			local above = Vector3.yAxis * 0.03
			seam(parent, from, to, w * 1.3, Config.Impact.Char, Enum.Material.Slate, cfg.Seconds)
			seam(parent, from + above, to + above, w * 0.4, Config.Impact.Heat, Enum.Material.Neon, cfg.EmberSeconds)
			from = to
		end
	end
	-- fogo que continua queimando onde o mini passou: chama, fumaça e brasas
	local spot = contact * cfg.Spread
	local h = host(
		parent,
		at.Position + Vector3.yAxis * contact * 0.15,
		Vector3.new(spot * 1.6, 0.2, spot * 1.6),
		cfg.SmokeLife + 0.2
	)
	layer(h, math.max(1, math.floor(cfg.Flames * q + 0.5)), {
		Texture = TEX.Fire,
		Color = colors(Config.Impact.HotTip, Config.Impact.Heat, Config.Impact.Smoke),
		LightEmission = 0.8,
		Size = seq(contact * 0.3, contact * 0.55, contact * 0.1),
		Transparency = seq(0.15, 0.25, 1),
		Lifetime = NumberRange.new(cfg.FlameLife * 0.5, cfg.FlameLife),
		Speed = NumberRange.new(contact * 0.2, contact * 0.8),
		SpreadAngle = Vector2.new(20, 20),
		Acceleration = Vector3.new(0, contact * 1.2, 0),
		Shape = Enum.ParticleEmitterShape.Box,
	})
	layer(h, math.floor(cfg.Smoke * q + math.random()), {
		Texture = TEX.Smoke,
		Color = colors(Config.Impact.Smoke, Config.Impact.Char),
		ZOffset = -1,
		Size = seq(contact * 0.3, contact * 0.85),
		Transparency = seq(0.55, 0.65, 1),
		Lifetime = NumberRange.new(cfg.SmokeLife * 0.6, cfg.SmokeLife),
		Speed = NumberRange.new(contact * 0.4, contact),
		SpreadAngle = Vector2.new(25, 25),
		Shape = Enum.ParticleEmitterShape.Box,
	})
	layer(h, math.floor(cfg.Embers * q + math.random()), {
		Texture = TEX.Spark,
		Color = colors(Config.Impact.HotTip, Config.Impact.Heat),
		LightEmission = 1,
		Size = seq(contact * 0.14, contact * 0.07, 0),
		Lifetime = NumberRange.new(cfg.EmberSeconds * 0.6, cfg.EmberSeconds),
		Speed = NumberRange.new(contact * 0.6, contact * 2),
		SpreadAngle = Vector2.new(45, 45),
		Acceleration = Vector3.new(0, contact * cfg.EmberRise, 0),
		Drag = 1.5,
	})
	state.NextDrop = os.clock() + cfg.Every
end

-- duas fitas atrás do mini: fogo embaixo, fumaça mais alta e mais longa
local function ribbons(root: BasePart, contact: number)
	local function ribbon(low: number, high: number, props: { [string]: any })
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = Vector3.new(0, contact * low, 0)
		a1.Position = Vector3.new(0, contact * high, 0)
		a0.Parent, a1.Parent = root, root
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.FaceCamera = false
		trail.TextureMode = Enum.TextureMode.Wrap
		trail.TextureLength = contact * 2.2
		trail.WidthScale = seq(1, 0.25)
		for key, value in props do
			(trail :: any)[key] = value
		end
		trail.Parent = root
	end
	local cfg = Config.Trail
	ribbon(0.05, 1.3, {
		Texture = TEX.Fire,
		Color = colors(Config.Impact.HotTip, Config.Impact.Heat, Config.Impact.Smoke),
		LightEmission = 0.85,
		Transparency = seq(0.15, 0.35, 1),
		Lifetime = cfg.RibbonSeconds,
	})
	ribbon(1.0, 2.6, {
		Texture = TEX.Smoke,
		Color = colors(Config.Impact.Smoke, Config.Impact.Char),
		LightEmission = 0,
		Transparency = seq(0.45, 0.65, 1),
		Lifetime = cfg.RibbonSeconds * 1.7,
	})
end

-- chamado todo frame. at: chão no centro da zona. trailParent: onde fica o rastro (sobrevive ao fim da skill)
function InfernoMiniFx.update(state: State, at: Vector3, t: number, trailParent: Instance)
	local now = os.clock()
	local dt = math.min(now - state.Last, 0.1)
	state.Last = now
	state.Angle = (state.Angle + dt * state.Spin * math.pi * 2) % (math.pi * 4)
	local mini = Config.Mini
	if t < mini.Grow + 0.1 then
		local grow = math.clamp(t / mini.Grow, 0, 1)
		local size = state.Final * (mini.StartScale + (1 - mini.StartScale) * grow * (2 - grow))
		state.Model:ScaleTo(size)
		for part, baseSize in state.Mouth do
			part.Size = baseSize * (size / state.Final)
		end
		TornadoVfx.resize(state.Vfx, size, quality())
	end
	local lastAt = state.LastAt
	local target, travel = Vector3.zero, Vector3.zero
	if lastAt then
		local delta = Vector3.new(at.X - lastAt.X, 0, at.Z - lastAt.Z)
		if delta.Magnitude > 0.01 and delta.Magnitude < state.Contact * 2 then
			travel = delta.Unit
			if not GuiService.ReducedMotionEnabled then
				target = travel * math.rad(mini.Lean)
			end
		end
	end
	state.Lean = state.Lean:Lerp(target, 1 - math.exp(-12 * dt))
	state.LastAt = at
	if lastAt == nil then
		ribbons(state.Root, state.Contact)
	end
	local base = CFrame.new(at)
	local leaned = base * CFrame.Angles(state.Lean.Z, 0, -state.Lean.X)
	state.Root.CFrame = leaned -- as fitas de vento ficam presas na raiz
	TornadoVfx.update(state.Vfx, state.Model, leaned, state.Angle, dt, 0, 0, false)
	if now >= state.NextDrop then
		drop(state, trailParent, if travel.Magnitude > 0 then CFrame.lookAt(at, at + travel) else base, state.Contact)
	end
end

function InfernoMiniFx.destroy(state: State)
	TornadoVfx.destroy(state.Vfx)
	state.Folder:Destroy()
end

-- faíscas sugadas para o centro um instante antes do estouro
local function gather(parent: Instance, center: Vector3, r: number, seconds: number)
	local h = host(parent, center + Vector3.yAxis * r * 0.2, Vector3.one * r * 1.3, seconds + 0.1)
	layer(h, 22, {
		Texture = TEX.Spark,
		Color = ColorSequence.new(Config.Impact.HotTip),
		LightEmission = 1,
		Size = seq(r * 0.03, r * 0.09),
		Transparency = seq(0.4, 0),
		Lifetime = NumberRange.new(seconds),
		Speed = NumberRange.new(r * 0.55 / seconds),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(1.5),
	})
end

local function fireball(parent: Instance, center: Vector3, r: number, low: boolean, reduced: boolean)
	local cfg = Config.Impact
	local n = if low then cfg.LowShare else 1
	local function count(x: number): number
		return math.max(1, math.floor(x * n + 0.5))
	end
	local h = host(parent, center + Vector3.yAxis * r * 0.18, Vector3.one * r * 0.3, 2.2)

	local light = Instance.new("PointLight") -- a luz no chão e nos prédios dá a profundidade
	light.Color = cfg.HotTip
	light.Range = math.min(60, r * 2.2)
	light.Brightness = 6
	light.Parent = h
	TweenService:Create(light, TweenInfo.new(0.5), { Brightness = 0 }):Play()

	-- 1. flash
	layer(h, 3, {
		Texture = TEX.Flash,
		Color = ColorSequence.new(cfg.Core),
		LightEmission = 1,
		ZOffset = 2,
		Size = seq(r * 0.5, r * 1.5),
		Transparency = seq(0, 1),
		Lifetime = NumberRange.new(0.1, 0.16),
		Speed = NumberRange.new(0),
	})
	-- 2. bola de fogo: miolo quente que esfria para vermelho
	layer(h, count(cfg.FireCount), {
		Texture = TEX.Fire,
		Color = colors(cfg.Core, cfg.HotTip, cfg.Heat, cfg.Smoke),
		LightEmission = 0.75,
		ZOffset = 1,
		Size = seq(r * 0.18, r * 0.5, r * 0.38),
		Transparency = seq(0.05, 0.15, 1),
		Lifetime = NumberRange.new(0.3, 0.55),
		Speed = NumberRange.new(r * 0.5, r * 2),
		Drag = 6,
		RotSpeed = NumberRange.new(-160, 160),
		Acceleration = Vector3.new(0, r * 0.6, 0),
	})
	-- 3. fumaça escura por trás, sobe devagar e fica
	layer(h, count(cfg.SmokeCount), {
		Texture = TEX.Smoke,
		Color = colors(cfg.Heat, cfg.Smoke, cfg.Char),
		LightEmission = 0,
		ZOffset = -1,
		Size = seq(r * 0.2, r * 0.55, r * 0.75),
		Transparency = seq(0.35, 0.2, 0.55, 1),
		Lifetime = NumberRange.new(0.8, 1.5),
		Speed = NumberRange.new(r * 0.3, r * 1.3),
		Drag = 4,
		RotSpeed = NumberRange.new(-50, 50),
		Acceleration = Vector3.new(0, r * 0.45, 0),
	})
	-- 4. brasas que flutuam
	layer(h, count(cfg.EmberCount), {
		Texture = TEX.Spark,
		Color = colors(cfg.HotTip, cfg.Heat),
		LightEmission = 1,
		ZOffset = 1,
		Size = seq(r * 0.07, r * 0.04, 0),
		Transparency = seq(0, 0.2, 1),
		Lifetime = NumberRange.new(0.6, 1.4),
		Speed = NumberRange.new(r * 0.8, r * 2.2),
		Drag = 2.5,
		Acceleration = Vector3.new(0, -r * 0.7, 0),
	})
	if reduced then
		return
	end
	-- 5. faíscas esticadas na direção do voo, caindo em arco
	layer(h, count(cfg.Streaks), {
		Texture = TEX.Spark,
		Color = colors(cfg.Core, cfg.HotTip, cfg.Heat),
		LightEmission = 1,
		ZOffset = 2,
		Size = seq(r * 0.14, r * 0.09, 0),
		Transparency = seq(0, 0, 1),
		Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(r * 2, r * 3.6),
		Drag = 2,
		Acceleration = Vector3.new(0, -r * 5, 0),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(2.2),
		Rotation = NumberRange.new(0),
	})
	-- 6. onda de poeira rente ao chão (leque só no plano horizontal)
	local ground = host(parent, center + Vector3.yAxis * r * 0.06, Vector3.one, 1.2)
	layer(ground, count(cfg.DustRing), {
		Texture = TEX.Smoke,
		Color = colors(cfg.HotTip, cfg.Smoke, cfg.Char),
		LightEmission = 0.15,
		Size = seq(r * 0.12, r * 0.36),
		Transparency = seq(0.3, 0.5, 1),
		Lifetime = NumberRange.new(0.35, 0.65),
		Speed = NumberRange.new(r * 2.4, r * 2.9),
		Drag = 6,
		SpreadAngle = Vector2.new(0, 180),
		EmissionDirection = Enum.NormalId.Front,
	})
end

-- Use the existing server end point; no client-predicted center and no new hit.
function InfernoMiniFx.impact(parent: Instance, at: Vector3, radius: number)
	local cfg = Config.Impact
	local low = QualityTier.current().Name == "Low" or GuiService.ReducedMotionEnabled
	local r = math.clamp(radius, 2, 58)
	local center = at + Vector3.yAxis * 0.08
	local reduced = GuiService.ReducedMotionEnabled
	local wait = if reduced then 0 else cfg.Anticipation
	if wait > 0 then
		gather(parent, center, r, wait)
	end
	task.delay(wait, function()
		if parent.Parent then
			fireball(parent, center, r, low, reduced)
		end
	end)
	local rotation = math.random() * math.pi * 2
	local crackCount = if low then math.ceil(cfg.Cracks * 0.67) else cfg.Cracks
	for i = 1, crackCount do
		local a = rotation + math.pi * 2 * i / crackCount + (math.random() - 0.5) * 0.4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local tangent = Vector3.new(-out.Z, 0, out.X)
		local from = center + out * r * 0.06
		local reach = r * (0.55 + math.random() * 0.45)
		local width = math.max(0.18, r * 0.07)
		for step = 1, 4 do
			local side = if step % 2 == 0 then 1 else -1
			local to = center + out * reach * step / 4 + tangent * r * side * (0.03 + 0.08 * math.random())
			local w = width * (1.15 - step * 0.23)
			local above = Vector3.yAxis * 0.035
			seam(parent, from, to, w * 1.5, cfg.Char, Enum.Material.Slate, cfg.CrackSeconds)
			seam(parent, from + above, to + above, w * 0.55, cfg.Heat, Enum.Material.Neon, cfg.EmberSeconds * 1.25)
			from = to
		end
	end
	task.delay(wait + cfg.DebrisDelay, function()
		if parent.Parent then
			SkillDebrisFx.burst(parent, at, r * 0.9, "Magma", if low then cfg.LowDebris else cfg.Debris)
		end
	end)
end

return InfernoMiniFx
