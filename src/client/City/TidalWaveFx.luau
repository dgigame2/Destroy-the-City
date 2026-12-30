--!strict
-- Onda do Tidal Surge: perfis animados de água avançam com a zona de dano, com colapso lateral e espuma de retorno.
-- Só aparência, sem física (Anchored, sem colisão/query/toque). Chamado por SkillFx.

local AssetService = game:GetService("AssetService")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.TidalWaveFxConfig)
local Frames24 = require(Shared.Config.TidalWave24Frames)
local TidalWave = require(Shared.Logic.TidalWave)
local TidalSurf = require(script.Parent.TidalSurf)
local DebrisFx = require(script.Parent.SkillDebrisFx)
local QualityTier = require(script.Parent.QualityTier)

local TidalWaveFx = {}
local timeline24 = TidalWave.timeline24(Config.Timeline, Config.ImpactFrame)
local breakStart = TidalWave.frameStart(Config.Timeline, Config.ImpactFrame)
type Geometry = { Size: { number }, Center: { number } }

export type Wave = {
	Trough: Part, -- água que recua à frente antes da onda subir
	Crest: Part, -- faixa invisível na crista que solta a névoa
	Spray: ParticleEmitter,
	FaceFoam: ParticleEmitter,
	Surf: TidalSurf.Surf,
	Part: BasePart,
	Holder: Model, -- tudo desta onda
	Bodies: { MeshPart }, -- um corpo por quadro, já no mundo: só o da vez aparece
	Frame: number,
	Geometry: { Geometry },
	Timeline: { { number } },
	BreakStep: number,
	BreakAt: number?,
	Parent: Instance,
	LastWake: Vector3?,
	NextWake: number,
}

local function palette(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local STILL = 10 -- quadro usado sozinho enquanto as malhas não estão prontas
local WATER = palette(Config.ShallowColor)
local CREST = palette(Config.FoamColor)

local function wedge(name: string, color: Color3, alpha: number): WedgePart
	local part = Instance.new("WedgePart")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Transparency = alpha
	return part
end

local MIST = "rbxasset://textures/particles/smoke_main.dds"

-- névoa de spray: o mesmo emissor serve à crista (Rate) e ao impacto (Emit)
local function mist(parent: Instance, speed: number, lifetime: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = "TidalMist"
	e.Texture = MIST
	e.Color = ColorSequence.new(CREST, Color3.new(1, 1, 1))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.3, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.LightEmission = 0.15
	e.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(35, 35)
	e.Acceleration = Vector3.new(0, -22, 0)
	e.Drag = 1.5
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 0
	e.Parent = parent
	return e
end

local function faceFoam(crest: Part): ParticleEmitter
	local foam = mist(crest, 10, Config.FaceSeconds)
	foam.Name = "TidalFaceFoam"
	foam.EmissionDirection = Enum.NormalId.Bottom
	foam.Orientation = Enum.ParticleOrientation.VelocityParallel
	foam.Rotation = NumberRange.new(0)
	foam.RotSpeed = NumberRange.new(0)
	foam.SpreadAngle = Vector2.new(6, 10)
	foam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.24),
		NumberSequenceKeypoint.new(0.35, 0.42),
		NumberSequenceKeypoint.new(1, 1),
	})
	foam.Squash = NumberSequence.new(-0.72)
	return foam
end

-- Os puffs ficam onde nasceram (rastro), com limite de tamanho + curso até expirarem.
local function fitSpray(emitter: ParticleEmitter, room: number, startSize: number, endSize: number, maxSpeed: number)
	local sizeCap = room * 0.35
	local speedCap = math.min(maxSpeed, room * 0.5 / emitter.Lifetime.Max)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, math.min(startSize, sizeCap)),
		NumberSequenceKeypoint.new(1, math.min(endSize, sizeCap)),
	})
	emitter.Speed = NumberRange.new(speedCap * 0.45, speedCap)
end

local function flatDirection(dir: Vector3?): Vector3
	local f = if dir then Vector3.new(dir.X, 0, dir.Z) else Vector3.zero
	return if f.Magnitude > 0.001 then f.Unit else Vector3.zAxis
end

-- Deposição no mundo, sem mover nenhum rastro já emitido.
local function deposit(
	wave: Wave,
	center: Vector3,
	at: Vector3,
	facing: Vector3,
	radius: number,
	t: number,
	reduced: boolean
)
	if t < wave.NextWake or (wave.LastWake and (at - wave.LastWake).Magnitude < radius * 0.2) then
		return
	end
	local low = QualityTier.current().Name == "Low"
	wave.NextWake = t + (if low then Config.LowWakeCadence else Config.WakeCadence)
	wave.LastWake = at
	local side = Vector3.new(facing.Z, 0, -facing.X)
	for i = 1, (if low or reduced then 1 else 2) do
		local breath = math.sin(t * 17 + i * 2.2)
		local pos = at + side * radius * (breath * 0.48) + Vector3.yAxis * (0.08 + i * 0.025)
		local patch = TidalSurf.flatFoam("TidalWake", if i == 1 then WATER else CREST, if i == 1 then 0.40 else 0.24)
		local size = Vector3.new(radius * (if i == 1 then 0.62 else 0.24), 0.065, radius * (0.62 + breath * 0.22))
		local pose = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, breath * 0.48, 0)
		patch.CFrame, patch.Size = TidalSurf.fitGround(center, pose, size, radius)
		patch.Parent = wave.Parent
		TweenService:Create(patch, TweenInfo.new(Config.WakeSeconds), { Transparency = 1 }):Play()
		Debris:AddItem(patch, Config.WakeSeconds)
	end
end

local function meshURI(part: MeshPart): string?
	return if part.MeshId ~= "" then part.MeshId else part.MeshContent.Uri
end

local function textureURI(part: MeshPart): string?
	return if part.TextureID ~= "" then part.TextureID else part.TextureContent.Uri
end

-- Callback URLs may be canonical Roblox CDN URLs instead of the original rbxassetid URI.
local function contentKey(uri: string): string
	return uri:match("^rbxassetid://(%d+)$") or uri:match("[?&]id=(%d+)") or uri
end

local function loadFrames(
	folder: Instance?,
	pattern: string,
	count: number,
	enhanced: boolean
): ({ MeshPart }?, { string }?)
	if not folder then
		return nil, nil
	end
	local frames: { MeshPart } = table.create(count)
	local uris: { string } = {}
	local meshIds: { [string]: boolean } = {}
	local seen: { [string]: boolean } = {}
	local function record(uri: string)
		if not seen[uri] then
			seen[uri] = true
			table.insert(uris, uri)
		end
	end
	for i = 1, count do
		local source = folder:FindFirstChild(string.format(pattern, i))
		if not source or not source:IsA("MeshPart") then
			return nil, nil
		end
		local mesh = meshURI(source)
		local texture = textureURI(source)
		if not mesh or mesh == "" then
			return nil, nil
		end
		if enhanced then
			local id = contentKey(mesh)
			if meshIds[id] or not texture or texture == "" then
				return nil, nil
			end
			meshIds[id] = true
			record(texture)
		end
		record(mesh)
		frames[i] = source
	end
	return frames, uris
end

local preloads: { [string]: "pending" | "ready" | number } = {}

-- Os 24 quadros e se todos já baixaram (senão a onda usa um quadro só).
local function waveFrames(): ({ MeshPart }?, boolean)
	local assets = ReplicatedStorage:FindFirstChild("SkillAssets")
	local folder = assets and assets:FindFirstChild("TyphoonWaveBreak24")
	local frames, uris = loadFrames(folder, "Wave24_B%02d", #Frames24, true)
	if not frames or not uris then
		return nil, false
	end
	local key = table.concat(uris, "|")
	local status = preloads[key]
	if status == "ready" then
		return frames, true
	end
	if status == nil or (type(status) == "number" and status <= os.clock()) then
		preloads[key] = "pending"
		task.spawn(function()
			local ok, ready = pcall(function()
				-- Malha posta por script e salva no place volta com MeshSize 0 e desenha gigante: recria antes de usar.
				for _, frame in frames do
					if frame.MeshSize == Vector3.zero then
						local texture = frame.TextureID
						frame:ApplyMesh(AssetService:CreateMeshPartAsync(Content.fromUri(frame.MeshId), {
							CollisionFidelity = Enum.CollisionFidelity.Box,
						}))
						frame.TextureID = texture
					end
				end
				local confirmed: { [string]: boolean } = {}
				ContentProvider:PreloadAsync(frames, function(contentId, result)
					if result == Enum.AssetFetchStatus.Success then
						confirmed[contentKey(contentId)] = true
					end
				end)
				for _, uri in uris do
					if
						not confirmed[contentKey(uri)]
						and ContentProvider:GetAssetFetchStatus(uri) ~= Enum.AssetFetchStatus.Success
					then
						return false
					end
				end
				return true
			end)
			preloads[key] = if ok and ready then "ready" else os.clock() + 20
		end)
	end
	return frames, false
end

-- Prepara em segundo plano assim que os quadros chegam do servidor, muito antes de alguém ser Typhoon; falhou = tenta de novo.
task.spawn(function()
	repeat
		local _, ready = waveFrames()
		task.wait(2)
	until ready
end)

-- perf: MeshPart:ApplyMesh trava o jogo 0,2 a 0,9 s por malha (medido em 29/12) e a onda troca 24 vezes: em vez disso, um
-- corpo por quadro, clonado uma vez e guardado para a próxima onda; trocar de quadro é só mostrar outro.
local spare: { { MeshPart } } = {}

local function dress(part: BasePart, name: string)
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
end

local function takeBodies(frames: { MeshPart }): { MeshPart }
	local bodies = table.remove(spare)
	if bodies then
		return bodies
	end
	local made: { MeshPart } = table.create(#frames)
	for i, frame in frames do
		local body = frame:Clone()
		dress(body, "TidalBody")
		body.Color = Color3.new(1, 1, 1)
		made[i] = body
	end
	return made
end

local function giveBodies(wave: Wave)
	if #wave.Bodies > 0 then
		for _, body in wave.Bodies do
			body.Parent = nil
			body.Transparency = 0
		end
		table.insert(spare, wave.Bodies)
		wave.Bodies = {}
	end
	wave.Holder:Destroy()
end

function TidalWaveFx.new(parent: Instance): Wave
	local frames, ready = waveFrames()
	-- Mesmo a reserva sem assets respeita o raio; não volta à onda genérica maior.
	local holder = Instance.new("Model")
	holder.Name = "TidalWave"
	local bodies: { MeshPart } = if frames and ready then takeBodies(frames) else {}
	for i, body in bodies do
		body.LocalTransparencyModifier = if i == 1 then 0 else 1
		body.Parent = holder
	end
	local part: BasePart = bodies[1]
	if not part then
		part = if frames then frames[STILL]:Clone() else TidalSurf.flatFoam("TidalFallbackBody", WATER, 0.22)
		dress(part, "TidalBody")
		part.Parent = holder
	end
	holder.Parent = parent
	local trough = Instance.new("Part")
	trough.Name = "TidalTrough"
	trough.Anchored, trough.CanCollide, trough.CanTouch, trough.CanQuery, trough.CastShadow =
		true, false, false, false, false
	trough.Material = Enum.Material.SmoothPlastic
	trough.Color = palette(Config.TroughColor)
	trough.Transparency = 1
	trough.Parent = holder
	local crest = Instance.new("Part")
	crest.Name = "TidalCrest"
	crest.Anchored, crest.CanCollide, crest.CanTouch, crest.CanQuery, crest.CastShadow =
		true, false, false, false, false
	crest.Transparency = 1
	crest.Size = Vector3.one
	crest.Parent = holder
	local spray = mist(crest, 16, 0.9)
	return {
		Trough = trough,
		Crest = crest,
		Spray = spray,
		FaceFoam = faceFoam(crest),
		Surf = TidalSurf.new(holder, QualityTier.current().Name == "Low"),
		Part = part,
		Holder = holder,
		Bodies = bodies,
		Geometry = Frames24,
		Timeline = timeline24,
		Frame = 1,
		BreakStep = 0,
		Parent = parent,
		LastWake = nil,
		NextWake = 0,
	}
end

-- A malha mantém o pivô no chão e cabe no raio da área de dano, incluindo a espuma final.
-- position tem fração: a malha é a do quadro mais perto; tamanho e centro são interpolados (sem trancos na troca).
local function show(wave: Wave, position: number, center: Vector3, yaw: number, radius: number, growth: number)
	local i = math.floor(position + 0.5)
	if wave.Frame ~= i then
		wave.Frame = i
		local body = wave.Bodies[i]
		if body then
			wave.Part.LocalTransparencyModifier = 1
			body.LocalTransparencyModifier = 0
			wave.Part = body
		end
	end
	local boxSize, boxCenter = TidalWave.box(wave.Geometry, position)
	local sx, sy, sz = TidalWave.frameScale(radius, growth, Config.RefSize, Config.BodySpan)
	local size = Vector3.new(boxSize[1] * sx, boxSize[2] * sy, boxSize[3] * sz)
	local pose = CFrame.new(center)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.new(boxCenter[1] * sx, boxCenter[2] * sy, boxCenter[3] * sz)
	wave.Part.CFrame, wave.Part.Size = TidalSurf.fitGround(center, pose, size, radius)
end

-- center é o chão no meio da zona; +Z da malha (o lábio) aponta para (dx, dz).
function TidalWaveFx.update(
	wave: Wave,
	center: Vector3,
	dx: number,
	dz: number,
	radius: number,
	t: number,
	duration: number
)
	local reduced = GuiService.ReducedMotionEnabled
	local grow = TidalWave.scale(
		t,
		duration,
		Config.RiseSeconds,
		Config.SinkSeconds,
		if reduced then 1 else Config.StartScale,
		1
	)
	local fold = TidalWave.fold(t, duration, Config.SinkSeconds)
	local position = TidalWave.position(t, duration, wave.Timeline)
	local impactFrame = TidalWave.frame(t, duration, Config.Timeline)
	local bob = if reduced then 0 else math.sin(t * 5) * Config.Bob * radius * grow * (1 - fold)
	local yaw = TidalWave.yaw(dx, dz)
	show(wave, position, center + Vector3.yAxis * bob, yaw, radius, grow)
	local size = wave.Part.Size
	TidalSurf.update(wave.Surf, wave.Part.CFrame, size, t, duration, breakStart, reduced, center, radius)
	local facing = flatDirection(Vector3.new(dx, 0, dz))

	-- a água à frente afunda e recua um instante antes da onda subir
	local draw = if reduced then 0 else math.clamp(1 - t / Config.DrawSeconds, 0, 1)
	local trough = wave.Trough
	trough.Transparency = 1 - Config.TroughAlpha * draw
	if draw > 0 then
		local width = radius * 1.42
		local depth = radius * (0.34 + 0.28 * draw)
		local pos = center + facing * radius * (0.30 + 0.16 * draw) + Vector3.yAxis * 0.1
		local pose = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
		trough.CFrame, trough.Size = TidalSurf.fitGround(center, pose, Vector3.new(width, 0.12, depth), radius)
	end

	-- névoa solta pela crista; mais forte quando ela cai
	local crest = wave.Crest
	local emitterRadius = radius * 0.76
	local particleRoom = radius - emitterRadius
	local crestPose, crestSize = TidalSurf.fitGround(
		center,
		wave.Part.CFrame * CFrame.new(0, size.Y * 0.5, size.Z * 0.1),
		Vector3.new(math.max(size.X * 0.8, 0.5), 0.5, 0.5),
		emitterRadius
	)
	crest.CFrame, crest.Size = crestPose, crestSize
	local low = QualityTier.current().Name == "Low"
	local rate = if low then Config.LowSprayRate else Config.SprayRate
	wave.Spray.Rate = if reduced or t >= duration then 0 else rate * grow * (1 + fold * Config.SprayFold)
	local puff = math.max(size.Y * 0.07, 0.3)
	fitSpray(wave.Spray, particleRoom, puff, puff * 2.6, size.Y * 0.8)

	local face = wave.FaceFoam
	local faceActive = not reduced and t >= Config.DrawSeconds and impactFrame < Config.ImpactFrame
	face.Rate = if faceActive then (if low then Config.LowFaceRate else Config.FaceRate) * grow else 0
	fitSpray(face, particleRoom, math.max(size.Y * 0.09, 0.25), math.max(size.Y * 0.15, 0.35), size.Y * 0.85)

	-- O contato começa em uma ponta e corre pela crista, com cada puff preso ao seu ponto no mundo.
	local offsets = if low then Config.LowBreakOffsets else Config.BreakOffsets
	if not reduced and t < duration and impactFrame >= Config.ImpactFrame and wave.BreakStep < #offsets then
		local first = wave.BreakAt or t
		wave.BreakAt = first
		local step = math.min(#offsets, 1 + math.floor((t - first) / Config.BreakStepSeconds))
		if step > wave.BreakStep then
			wave.BreakStep = step
			local side = Vector3.new(facing.Z, 0, -facing.X)
			local pose = crestPose
				+ side * size.X * offsets[step]
				+ facing * size.Z * 0.26
				- Vector3.yAxis * size.Y * 0.44
			crest.CFrame, crest.Size =
				TidalSurf.fitGround(center, pose, Vector3.new(math.max(size.X * 0.17, 0.5), 0.5, 0.5), emitterRadius)
			wave.Spray:Emit(if low then Config.LowImpactPuff else Config.ImpactPuff)
			crest.CFrame, crest.Size = crestPose, crestSize
		end
	end

	if t < duration and t >= Config.RiseSeconds * 0.3 then
		deposit(wave, center, center - facing * size.Z * 0.30, facing, radius, t, reduced)
	end
end

-- A espuma fica no destino por alguns quadros enquanto o pacote de fim chega; não dispara o impacto.
function TidalWaveFx.finish(wave: Wave, center: Vector3, dx: number, dz: number, radius: number, duration: number)
	TidalWaveFx.update(wave, center, dx, dz, radius, duration, duration)
	wave.Spray.Rate = 0
	wave.FaceFoam.Rate = 0
	wave.Trough:Destroy()
	-- A espuma final ocupa o mesmo intervalo com 2 ou 4 quadros.
	local yaw = TidalWave.yaw(dx, dz)
	local last = #wave.Geometry
	local from = wave.Timeline[#wave.Timeline][2]
	local steps = (last - from) * 4 -- quartos de quadro: achata sem degraus
	local cadence = Config.ArrivalHold * 2 / math.max(1, steps)
	for i = 1, steps do
		task.delay(cadence * i, function()
			if wave.Holder.Parent then
				show(wave, from + i / 4, center, yaw, radius, 1)
			end
		end)
	end
	local info =
		TweenInfo.new(Config.ArrivalDrain, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, Config.ArrivalHold)
	for _, body in if #wave.Bodies > 0 then wave.Bodies else { wave.Part } :: { any } do
		TweenService:Create(body, info, { Transparency = 1 }):Play()
	end
	task.delay(Config.ArrivalHold + Config.ArrivalDrain + 0.05, giveBodies, wave)
end

-- Arrebentação curta, em leque na direção real, com passadas assimétricas que não formam um disco.
function TidalWaveFx.splash(parent: Instance, center: Vector3, radius: number, direction: Vector3?)
	local reduced = GuiService.ReducedMotionEnabled
	local low = QualityTier.current().Name == "Low"
	local forward = flatDirection(direction)
	local side = Vector3.new(forward.Z, 0, -forward.X)
	local count = if low then Config.LowSplashLobes else Config.SplashLobes
	local secs = Config.FoamSeconds
	for i = 1, count do
		local lateral = (i - 1) / (count - 1) * 2 - 1
		local jitter = math.sin(i * 4.4)
		local out = (forward + side * (lateral * 1.27 + jitter * 0.14)).Unit
		local tongue = TidalSurf.flatFoam("TidalBreakTongue", WATER, 0.27)
		local lip = TidalSurf.flatFoam("TidalBreakFoam", CREST, 0.12)
		local length = radius * (0.43 + 0.19 * (1 - math.abs(lateral)) + 0.09 * jitter)
		local width = radius * (0.14 + 0.06 * (1 + jitter))
		local pose = CFrame.lookAt(center, center + out)
		for j, part in { tongue, lip } do
			local y = radius * (0.031 + j * 0.028)
			local x = side * radius * lateral * (0.15 + j * 0.03)
			local size = Vector3.new(width / j, radius * (0.1 / j), length * (if reduced then 0.96 else 0.58) / j)
			local start = pose + x + out * length * (0.22 + j * 0.14) + Vector3.yAxis * y
			part.CFrame, part.Size = TidalSurf.fitGround(center, start, size, radius)
			part.Parent = parent
			local goal: { [string]: any } = { Transparency = 1 }
			if not reduced then
				local endSize = Vector3.new(width * 1.22 / j, radius * 0.028, length * 1.4 / j)
				local finish = start + out * radius * (0.26 + j * 0.17) - Vector3.yAxis * (y * 0.48)
				goal.CFrame, goal.Size = TidalSurf.fitGround(center, finish, endSize, radius)
			end
			if reduced then
				TweenService:Create(part, TweenInfo.new(secs), goal):Play()
				Debris:AddItem(part, secs)
			else
				goal.Transparency = if j == 2 then 0.44 else 0.58
				local surge = TweenService:Create(
					part,
					TweenInfo.new(secs, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					goal
				)
				surge.Completed:Once(function(state)
					if state ~= Enum.PlaybackState.Completed or not part.Parent then
						return
					end
					local backwashPose, backwashSize = TidalSurf.fitGround(
						center,
						part.CFrame - forward * radius * Config.BackwashDistance,
						Vector3.new(part.Size.X * 0.72, 0.025, part.Size.Z * 0.68),
						radius
					)
					TweenService:Create(
						part,
						TweenInfo.new(Config.BackwashSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
						{
							CFrame = backwashPose,
							Size = backwashSize,
							Transparency = 1,
						}
					):Play()
				end)
				surge:Play()
				Debris:AddItem(part, secs + Config.BackwashSeconds + 0.04)
			end
		end
	end
	if not reduced then
		local drops = if low then Config.LowSplashDroplets else Config.SplashDroplets
		for i = 1, drops do
			local lateral = i / (drops + 1) * 2 - 1
			local out = (forward + side * lateral * 1.15).Unit
			local drop = wedge("TidalBreakSpray", if i % 3 == 0 then WATER else CREST, 0.22)
			local unit = radius * (0.036 + 0.035 * math.abs(math.cos(i * 4.1)))
			local start = center + out * radius * 0.25 + Vector3.yAxis * radius * 0.09
			local apex = start
				+ out * radius * 0.26
				+ Vector3.yAxis * (radius * (0.10 + 0.15 * math.abs(math.sin(i * 2.7))))
			local down = center + out * radius * (0.60 + 0.20 * math.abs(lateral)) + Vector3.yAxis * 0.1
			drop.Size = Vector3.new(unit, unit * 1.1, unit * 2.1)
			drop.CFrame = CFrame.lookAt(start, apex)
			drop.Parent = parent
			local up =
				TweenService:Create(drop, TweenInfo.new(secs * 0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.lookAt(apex, apex + out),
				})
			up.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and drop.Parent then
					TweenService
						:Create(drop, TweenInfo.new(secs * 0.66, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
							CFrame = CFrame.lookAt(down, down + out),
							Transparency = 1,
						})
						:Play()
				end
			end)
			up:Play()
			Debris:AddItem(drop, secs)
		end
	end
	-- nuvem de spray do impacto: sobe e se abre à frente, como a explosão da crista nas ondas gigantes
	local cloud = Instance.new("Part")
	cloud.Name = "TidalSprayCloud"
	cloud.Anchored, cloud.CanCollide, cloud.CanTouch, cloud.CanQuery, cloud.CastShadow =
		true, false, false, false, false
	cloud.Transparency = 1
	local cloudPos = center + forward * radius * 0.22 + Vector3.yAxis * radius * 0.1
	local cloudPose, cloudSize, space = TidalSurf.fitGround(
		center,
		CFrame.lookAt(cloudPos, cloudPos + forward),
		Vector3.new(radius * 1.08, 0.5, radius * 0.42),
		radius * 0.76
	)
	cloud.CFrame, cloud.Size = cloudPose, cloudSize
	cloud.Parent = parent
	local burst = mist(cloud, radius * 0.9, 1.1)
	fitSpray(burst, space + radius * 0.24, radius * 0.12, radius * 0.34, radius * 0.9)
	burst:Emit(if reduced then 8 elseif low then Config.LowSplashPuff else Config.SplashPuff)
	Debris:AddItem(cloud, 1.8)
	if not reduced and radius >= 5 then
		DebrisFx.burst(
			parent,
			center,
			radius * 0.62, -- dá folga para o voo e a rotação dos fragmentos genéricos
			"Water",
			if low then Config.LowDebrisCount else Config.DebrisCount,
			forward
		)
	end
end

function TidalWaveFx.destroy(wave: Wave)
	giveBodies(wave)
end

return TidalWaveFx
