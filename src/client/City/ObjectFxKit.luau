--!strict
-- Peças dos efeitos grandes dos Objetos (client/City/ObjectFx usa): movimentos (ObjectFxTakes) e a explosão em quadros vêm do Blender (assets/blender/ObjectFx).
-- Só aparência: o servidor dá o dano nos tempos de ObjectFxConfig.Strikes.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.ObjectFxConfig)
local Rigs = require(Shared.Config.ObjectFxRigs)
local Takes = require(Shared.Config.ObjectFxTakes)
local Feedback = require(script.Parent.Parent.Feedback)
local QualityTier = require(script.Parent.QualityTier)

local Kit = {}

export type Context = {
	Folder: Instance,
	From: Vector3, -- centro do tornado
	Tornado: number, -- raio do tornado
	At: Vector3, -- centro do golpe
	Radius: number, -- raio máximo do golpe
	Skill: () -> boolean, -- skill do tornado rodando: nada do efeito voa para ele
	Build: (string) -> PVInstance, -- modelo do objeto, de frente para +X
	Home: (() -> CFrame)?, -- onde o objeto está orbitando agora
	Away: ((number) -> ())?, -- some da órbita por tantos segundos (é ele que está atacando)
	Owner: number?, -- UserId de quem disparou
	Stamp: number?, -- hora do servidor do disparo (Mini Black Hole)
}

type Job = { Start: number, Seconds: number, Step: (number) -> (), Done: () -> () }
local jobs: { [Job]: true } = {}
local connection: RBXScriptConnection? = nil

-- chama step(segundos) por quadro; uma conexão só para todos os efeitos
function Kit.run(seconds: number, step: (number) -> (), done: () -> ())
	jobs[{ Start = os.clock(), Seconds = seconds, Step = step, Done = done }] = true
	if connection then
		return
	end
	connection = RunService.RenderStepped:Connect(function()
		for job in table.clone(jobs) do -- um passo pode criar outro trabalho
			local age = os.clock() - job.Start
			job.Step(math.min(age, job.Seconds))
			if age >= job.Seconds then
				jobs[job] = nil
				job.Done()
			end
		end
		if next(jobs) == nil and connection then
			connection:Disconnect()
			connection = nil
		end
	end)
end

function Kit.sample(keys: { { number } }, position: number): ({ number }, { number }, number)
	local at = math.clamp(position, 0, #keys - 1)
	local i = math.min(math.floor(at), #keys - 2)
	return keys[i + 1], keys[i + 2], at - i
end

function Kit.quiet(part: BasePart)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
end

-- pedaços guardados para a próxima explosão: criar e destruir 14 malhas por alvo custa mais do que movê-las
local spare: { [string]: { MeshPart } } = {}
local flying = 0

function Kit.takePiece(name: string): MeshPart?
	local kept = spare[name] and table.remove(spare[name])
	if kept then
		return kept
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local source = assets and assets:FindFirstChild(name)
	if not source or not source:IsA("MeshPart") then
		return nil
	end
	local part = source:Clone()
	Kit.quiet(part)
	part.Material = Enum.Material.SmoothPlastic
	part:SetAttribute("Unit", source.Size)
	return part
end

function Kit.givePiece(name: string, part: MeshPart)
	part.Parent = nil
	spare[name] = spare[name] or {}
	table.insert(spare[name], part)
end

-- modelos montados peça por peça (Plane, Oil Tank): montar de novo a cada uso dava um tranco
local stored: { [string]: { PVInstance } } = {}

function Kit.takeModel(id: string, build: (string) -> PVInstance): PVInstance
	return (stored[id] and table.remove(stored[id])) or build(id)
end

function Kit.giveModel(id: string, model: PVInstance)
	model.Parent = nil
	stored[id] = stored[id] or {}
	table.insert(stored[id], model)
end

-- perf: mudar Size refaz a peça; diferença pequena não se vê
local function resize(part: BasePart, size: Vector3)
	if (part.Size - size).Magnitude > size.Magnitude * 0.025 then
		part.Size = size
	end
end

local function scatter(folder: Instance, at: Vector3, radius: number, colors: { Color3 })
	local cfg, take = Config.Debris, Takes.Debris
	local yaw = CFrame.new(at) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local names: { string }, keys, sizes = {}, {}, {}
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local count = math.min(
		cfg.Count[QualityTier.current().Name] or #take.Tracks,
		(cfg.MaxFlying[QualityTier.current().Name] or cfg.MaxFlying.High) - flying
	)
	for i = 1, math.min(count, #take.Tracks) do
		local track = take.Tracks[i]
		local part = Kit.takePiece(track.Mesh)
		if part then
			local size = (part:GetAttribute("Unit") :: Vector3) * track.Size * radius * cfg.Scale
			part.Size = size
			part.Color = colors[(i - 1) % #colors + 1]
			part.CFrame = CFrame.new(at)
			part.Parent = folder
			table.insert(names, track.Mesh)
			table.insert(keys, track.Keys)
			table.insert(sizes, size)
			table.insert(parts, part)
		end
	end
	if #parts == 0 then
		return
	end
	flying += #parts
	local seconds = (#take.Tracks[1].Keys - 1) / take.Fps
	local spread, height = radius * cfg.Spread, radius * cfg.Height
	Kit.run(seconds, function(age)
		local shrink = (seconds - age) / cfg.Fade
		for i, part in parts do
			local a, b, t = Kit.sample(keys[i], age * take.Fps)
			local from = CFrame.new(a[1] * spread, a[2] * height, a[3] * spread, a[4], a[5], a[6], a[7])
			local to = CFrame.new(b[1] * spread, b[2] * height, b[3] * spread, b[4], b[5], b[6], b[7])
			frames[i] = yaw * from:Lerp(to, t)
			-- perf: mudar Size custa caro, então só no fim
			if shrink < 1 then
				resize(part, sizes[i] * math.max(shrink, 0.1))
			end
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end, function()
		flying -= #parts
		for i, part in parts do
			Kit.givePiece(names[i], part :: MeshPart)
		end
	end)
end

function Kit.explosionEmitter(size: number, seconds: number, front: number, purple: boolean?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = if purple then Config.Explosion.Purple else Config.Explosion.Texture
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Custom
	e.FlipbookSizeX, e.FlipbookSizeY = Config.Explosion.Grid, Config.Explosion.Grid
	e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	e.Lifetime = NumberRange.new(seconds)
	e.Size = NumberSequence.new(size)
	e.Speed = NumberRange.new(0)
	e.Rotation = NumberRange.new(-10, 10)
	e.LightInfluence = 0
	e.LightEmission = 0
	e.Brightness = 1
	e.ZOffset = front -- na frente da construção que está caindo
	e.Rate = 0
	return e
end

-- Só a bola de fogo em `at` (sem pedaços, luz nem tremida): para muitas de uma vez.
function Kit.pop(folder: Instance, at: Vector3, radius: number, purple: boolean?): Part
	local cfg = Config.Explosion
	local anchor = Instance.new("Part")
	Kit.quiet(anchor)
	anchor.Name = "ObjectBlast"
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.05
	anchor.Position = at + Vector3.new(0, radius * cfg.Lift, 0)
	local main = Kit.explosionEmitter(radius * cfg.Size, cfg.Seconds, radius, purple)
	main.Parent = anchor
	anchor.Parent = folder
	main:Emit(1)
	Debris:AddItem(anchor, cfg.Seconds + 0.4)
	return anchor
end

-- Explosão em `at` (chão ou telhado). `radius` = raio da bola de fogo.
function Kit.explode(folder: Instance, at: Vector3, radius: number, colors: { Color3 }, purple: boolean?)
	local cfg = Config.Explosion
	local anchor = Kit.pop(folder, at, radius, purple)
	if QualityTier.current().Name ~= "Low" then
		local light = Instance.new("PointLight")
		light.Color = if purple then Color3.fromRGB(190, 90, 255) else Color3.fromRGB(255, 170, 60)
		light.Range = math.min(radius * 3, 60)
		light.Brightness = cfg.Light
		light.Shadows = false
		light.Parent = anchor
		Kit.run(0.4, function(age)
			light.Brightness = cfg.Light * (1 - age / 0.4)
		end, function()
			light:Destroy()
		end)
	end
	scatter(folder, at, radius, colors)
	Kit.shake(at, 1)
end

function Kit.shake(at: Vector3, power: number)
	local cfg = Config.Explosion
	local camera = Workspace.CurrentCamera
	local away = if camera then (camera.CFrame.Position - at).Magnitude else math.huge
	if away < cfg.ShakeDistance then
		Feedback.shake(cfg.Shake * power * (1 - away / cfg.ShakeDistance), 0.35)
	end
end

function Kit.sized(model: PVInstance, size: number)
	if model:IsA("Model") then
		model:ScaleTo(((model:GetAttribute("UnitScale") :: number?) or 1) * size)
	elseif model:IsA("BasePart") then
		model.Size = Vector3.one * size
	end
end

function Kit.flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.1 then f.Unit else Vector3.xAxis
end

-- ===== bonecos (ObjectFxRigs) =====

local FLIP = CFrame.Angles(0, math.pi, 0) -- o importador do Roblox gira as malhas do Blender meia volta

export type Actor = {
	Place: (CFrame, Vector3?) -> (), -- tamanho em studs por unidade do Blender, por eixo
	Pose: { [string]: CFrame }, -- giro de cada junta, valendo no próximo Place
	Parts: { MeshPart },
	Bones: { [string]: Bone },
	Frame: CFrame, -- onde está
	Scale: Vector3,
	Destroy: () -> (),
}

-- Boneco guardado e reaproveitado. nil = malha ainda não chegou.
function Kit.actor(name: string, folder: Instance, k: number, color: Color3?): Actor?
	local rig = Rigs[name]
	local parts: { MeshPart } = {}
	for _, info in rig.Parts do
		local part = Kit.takePiece(info.Mesh)
		if not part then
			for i, taken in parts do
				Kit.givePiece(rig.Parts[i].Mesh, taken)
			end
			return nil
		end
		part.Transparency = 0
		part.Color = color or Color3.new(1, 1, 1)
		part.Material = Enum.Material.SmoothPlastic
		table.insert(parts, part)
	end
	local actor: Actor
	local frames: { [string]: CFrame } = {}
	local bones: { [string]: Bone } = {}
	-- mudar MeshPart.Size não muda os ossos (e a malha entorta): o repouso vem da original, porque a peça pode ser reaproveitada
	local rests: { [string]: CFrame } = {}
	for _, bone in parts[1]:GetDescendants() do
		if bone:IsA("Bone") then
			bones[bone.Name] = bone
		end
	end
	if next(bones) then
		for _, bone in ReplicatedStorage.Assets[rig.Parts[1].Mesh]:GetDescendants() do
			if bone:IsA("Bone") then
				rests[bone.Name] = bone.CFrame
			end
		end
	end
	-- malha com ossos (Shark): cada mudança de tamanho custa ~12 ms no PC, então cresce em poucos degraus
	local step = if next(bones) then 0.3 else 0.01
	actor = {
		Pose = {},
		Parts = parts,
		Bones = bones,
		Frame = CFrame.identity,
		Scale = Vector3.zero,
		Place = function(frame: CFrame, scale: Vector3?)
			local size = scale or Vector3.one * k
			local resized = (size - actor.Scale).Magnitude > k * step -- perf: mudar Size custa caro
			actor.Frame = frame
			if resized then
				actor.Scale = size
				for joint, rest in rests do
					bones[joint].CFrame = rest.Rotation + rest.Position * size.X
				end
			end
			for i, info in rig.Parts do
				local joint = if info.Parent
					then frames[info.Parent]
						* CFrame.new(info.Pivot * actor.Scale)
						* (actor.Pose[info.Name] or CFrame.identity)
					else frame
				frames[info.Name] = joint
				if resized then
					parts[i].Size = info.Size * actor.Scale
				end
				parts[i].CFrame = joint * CFrame.new(info.Offset * actor.Scale) * FLIP
				if parts[i].Parent == nil then
					parts[i].Parent = folder
				end
			end
		end,
		Destroy = function()
			for i, info in rig.Parts do
				Kit.givePiece(info.Mesh, parts[i])
			end
		end,
	}
	return actor
end

-- giro como no Blender (graus): x = rola, y = nariz para baixo, z = guinada
function Kit.turn(r: Vector3): CFrame
	return CFrame.Angles(0, math.rad(r.Z), 0) * CFrame.Angles(0, 0, -math.rad(r.Y)) * CFrame.Angles(math.rad(r.X), 0, 0)
end

export type Key = { any } -- { tempo, posição, giro em graus?, escala (número ou Vector3)? }

local function slope(a: number, b: number, c: number, before: number, after: number): number
	local d0, d1 = (b - a) / before, (c - b) / after
	if d0 * d1 <= 0 then
		return 0 -- ponta da curva: para ali, sem passar do ponto (como as alças automáticas do Blender)
	end
	local m = (c - a) / (before + after)
	return math.sign(m) * math.min(math.abs(m), 3 * math.min(math.abs(d0), math.abs(d1)))
end

-- Curva suave pelos pontos: devolve posição, giro e escala em cada tempo.
function Kit.curve(keys: { Key }): (number) -> (Vector3, Vector3, Vector3)
	local values: { { Vector3 } } = {}
	for i, key in keys do
		local last = values[i - 1]
		local scale = key[4]
		values[i] = {
			key[2],
			key[3] or (last and last[2]) or Vector3.zero,
			if type(scale) == "number" then Vector3.one * scale else (scale or (last and last[3]) or Vector3.one),
		}
	end
	local slopes: { { Vector3 } } = {}
	for i in keys do
		slopes[i] = { Vector3.zero, Vector3.zero, Vector3.zero }
		if i > 1 and i < #keys then
			local before, after = keys[i][1] - keys[i - 1][1], keys[i + 1][1] - keys[i][1]
			for c = 1, 3 do
				local a, b, d = values[i - 1][c], values[i][c], values[i + 1][c]
				slopes[i][c] = Vector3.new(
					slope(a.X, b.X, d.X, before, after),
					slope(a.Y, b.Y, d.Y, before, after),
					slope(a.Z, b.Z, d.Z, before, after)
				)
			end
		end
	end
	return function(t: number): (Vector3, Vector3, Vector3)
		local i = 1
		while i < #keys - 1 and t > keys[i + 1][1] do
			i += 1
		end
		local span = keys[i + 1][1] - keys[i][1]
		local u = math.clamp((t - keys[i][1]) / span, 0, 1)
		local u2, u3 = u * u, u * u * u
		local h0, h1, h2, h3 = 2 * u3 - 3 * u2 + 1, (u3 - 2 * u2 + u) * span, 3 * u2 - 2 * u3, (u3 - u2) * span
		local function mix(c: number): Vector3
			return values[i][c] * h0 + slopes[i][c] * h1 + values[i + 1][c] * h2 + slopes[i + 1][c] * h3
		end
		return mix(1), mix(2), mix(3)
	end
end

-- ===== partículas (desenhos feitos no Blender: assets/blender/ObjectFx/jogo) =====

export type Puff = {
	Size: number,
	Grow: number?, -- tamanho no fim / no começo
	Speed: NumberRange?,
	Life: NumberRange?,
	Color: Color3?,
	Drag: number?,
	Rise: number?, -- aceleração para cima
	Spread: number?, -- abertura do cone, graus
	Out: boolean?, -- sai da borda de um disco, para fora (poeira no chão)
	Front: number?,
}

local idle: { [string]: { Part } } = {}

local function takeEmitter(kind: string, o: Puff, folder: Instance): (Part, ParticleEmitter)
	local anchor = idle[kind] and table.remove(idle[kind])
	if not anchor then
		anchor = Instance.new("Part")
		Kit.quiet(anchor :: Part)
		local made = anchor :: Part
		made.Name, made.Transparency = "ObjectPuff", 1
		local e = Instance.new("ParticleEmitter")
		e.Texture = Config.Puffs[kind]
		e.LightInfluence = 0
		e.Brightness = 1
		e.Rate = 0
		e.EmissionDirection = Enum.NormalId.Top
		if kind == "Dust" then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
			e.FlipbookMode = Enum.ParticleFlipbookMode.Random
			e.FlipbookFramerate = NumberRange.new(0)
			e.FlipbookStartRandom = true
		elseif kind == "Fire" then
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		elseif kind == "Spark" then
			e.Orientation = Enum.ParticleOrientation.VelocityParallel
			e.LightEmission = 1
		else
			e.LightEmission = 1
		end
		e.Parent = made
	end
	local part = anchor :: Part
	local e = part:FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter
	local grow = o.Grow or 1
	if kind == "Dust" then
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, o.Size * 0.35),
			NumberSequenceKeypoint.new(0.2, o.Size),
			NumberSequenceKeypoint.new(0.6, o.Size * grow),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-50, 50)
	elseif kind == "Spark" or kind == "Flash" then
		e.Size = NumberSequence.new(o.Size, 0)
	else
		e.Size = NumberSequence.new(o.Size, o.Size * grow)
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
	end
	e.Color = ColorSequence.new(o.Color or Color3.new(1, 1, 1))
	e.Speed = o.Speed or NumberRange.new(0)
	e.Lifetime = o.Life or NumberRange.new(0.8, 1.1)
	e.Drag = o.Drag or 0
	e.Acceleration = Vector3.new(0, o.Rise or 0, 0)
	e.ZOffset = o.Front or 0
	if o.Out then
		e.Shape = Enum.ParticleEmitterShape.Cylinder
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		e.ShapePartial = 1
		e.SpreadAngle = Vector2.zero
	else
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		local spread = o.Spread or 180
		e.SpreadAngle = Vector2.new(spread, spread)
	end
	part.Parent = folder
	return part, e
end

local function dropEmitter(kind: string, part: Part, wait: number)
	task.delay(wait, function()
		part.Parent = nil
		idle[kind] = idle[kind] or {}
		table.insert(idle[kind], part)
	end)
end

local function share(n: number): number
	return math.max(1, math.round(n * math.min(QualityTier.current().Particles, 1)))
end

-- Um punhado de uma vez. `area` = tamanho do lugar de onde saem.
function Kit.puff(folder: Instance, kind: string, frame: CFrame, area: Vector3, count: number, o: Puff)
	local part, e = takeEmitter(kind, o, folder)
	part.Size = area:Max(Vector3.one * 0.05)
	part.CFrame = frame
	e:Emit(share(count))
	dropEmitter(kind, part, e.Lifetime.Max + 0.1)
end

-- Sai sem parar por `seconds`, seguindo `follow` (nil = parado naquele quadro).
function Kit.stream(folder: Instance, kind: string, seconds: number, rate: number, follow: (number) -> CFrame, o: Puff)
	local part, e = takeEmitter(kind, o, folder)
	part.Size = Vector3.one * 0.05
	part.CFrame = follow(0)
	e.Rate = share(rate)
	e.Enabled = true
	Kit.run(seconds, function(age)
		part.CFrame = follow(age)
	end, function()
		e.Enabled = false
		e.Rate = 0
		dropEmitter(kind, part, e.Lifetime.Max + 0.1)
	end)
end

-- ===== formas =====

-- Peça plana ou brilhante que muda de tamanho e transparência: step devolve (CFrame, tamanho, transparência).
function Kit.shape(
	folder: Instance,
	mesh: string,
	seconds: number,
	color: Color3,
	neon: boolean,
	step: (number, number) -> (CFrame, Vector3, number)
)
	local part = Kit.takePiece(mesh)
	if not part then
		return
	end
	local unit = part:GetAttribute("Unit") :: Vector3
	part.Color = color
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	local function set(age: number)
		local frame, size, clear = step(age / seconds, age)
		resize(part, (unit * size):Max(Vector3.one * 0.05))
		part.CFrame = frame
		part.Transparency = clear
	end
	set(0)
	part.Parent = folder
	Kit.run(seconds, set, function()
		part.Transparency = 0
		part.Material = Enum.Material.SmoothPlastic
		Kit.givePiece(mesh, part)
	end)
end

-- Onda no chão que abre e some.
function Kit.ring(folder: Instance, at: Vector3, radius: number, seconds: number, color: Color3, high: number?)
	local base = CFrame.new(at)
	Kit.shape(folder, "M_DX_Onda", seconds, color, true, function(u)
		local r = radius * (0.12 + 0.88 * (1 - (1 - u) ^ 2.6))
		return base, Vector3.new(r, radius * 0.9 * (high or 1) * (1 - u * 0.6), r), 0.1 + 0.9 * u ^ 1.3
	end)
end

local rods: { Part } = {}

-- Barra redonda e brilhante de `a` até `b` (tiro, laser). step devolve (a, b, grossura, transparência).
function Kit.rod(
	folder: Instance,
	seconds: number,
	color: Color3,
	step: (number, number) -> (Vector3, Vector3, number, number)
)
	local part = table.remove(rods)
	if not part then
		local made = Instance.new("Part")
		Kit.quiet(made)
		made.Shape = Enum.PartType.Cylinder
		made.Material = Enum.Material.Neon
		part = made
	end
	local rod = part :: Part
	rod.Color = color
	local function set(age: number)
		local a, b, thick, clear = step(age / seconds, age)
		local length = (b - a).Magnitude
		rod.Size = Vector3.new(math.max(length, 0.05), thick, thick)
		if length > 0.01 then
			rod.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
		end
		rod.Transparency = clear
	end
	set(0)
	rod.Parent = folder
	Kit.run(seconds, set, function()
		rod.Parent = nil
		table.insert(rods, rod)
	end)
end

-- quantos de `n` cabem na qualidade deste aparelho (High = todos)
function Kit.amount(n: number): number
	return math.max(1, math.ceil(n * (Config.Amount[QualityTier.current().Name] or 1)))
end

function Kit.quality(): string
	return QualityTier.current().Name
end

return Kit
