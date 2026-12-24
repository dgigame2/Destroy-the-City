--!strict
-- Buraco negro do Black Hole (skill do Void Storm; números em Config/BlackHoleFxConfig). Só aparência, sem física.
-- Camadas: núcleo preto (Neon preto, sem reflexo) · halo e anel do horizonte virados para a câmera · dois discos de
-- faixas que giram em velocidades diferentes, SEMPRE inclinados do mesmo jeito para quem olha (como na referência) ·
-- pedras e filamentos caindo em espiral (giram mais rápido perto do núcleo) · raios · poça de luz e onda no chão ·
-- luz do ambiente e cor da tela (BlackHoleGrade, efeitos próprios que sempre são apagados).
-- Fases (Logic/BlackHole): formação, sucção, sobrecarga (1 s), implosão (0,5 s, o clarão cai junto do Burst).
-- Imagens = SurfaceGui em Parts invisíveis (PNG com alfa, assets/blackhole/make_textures.py), sem malha nova.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.BlackHoleFxConfig)
local BlackHole = require(Shared.Logic.BlackHole)
local Options = require(script.Parent.Parent.Options)
local QualityTier = require(script.Parent.QualityTier)
local Grade = require(script.Parent.BlackHoleGrade)
local Feedback = require(script.Parent.Parent.Feedback)

local BlackHoleFx = {}

type Layer = { Part: Part, Images: { ImageLabel }, Cfg: any, Angle: number, Shown: number }
type Debris = {
	Part: Part,
	Born: number,
	Life: number,
	R0: number,
	A0: number,
	K: number,
	Y: number,
	Base: Vector3,
	Shape: Vector3, -- achatamento próprio (cada pedra tem sua forma e tamanho)
	Trail: Trail?,
}
type Bolt = { Part: Part, A0: Attachment, A1: Attachment, Beam: Beam, On: boolean }

export type State = {
	Folder: Folder,
	Core: Part,
	Layers: { [string]: Layer },
	Rocks: { Debris },
	Fils: { Debris },
	Bolts: { Bolt },
	Pool: Layer?,
	Shock: Layer?,
	Light: PointLight,
	Floor: PointLight?,
	Tier: string,
	NextBolt: number,
	Last: number,
}

local TILT = math.rad(18) -- plano de pedras e filamentos (fixo no mundo)
local TAU = math.pi * 2

local function rand(range: NumberRange): number
	return range.Min + math.random() * (range.Max - range.Min)
end

local function smooth(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

local function source(name: string): MeshPart?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = assets and assets:FindFirstChild(Config.Prefix .. name)
	if found and found:IsA("MeshPart") then
		return found
	end
	return nil
end

local function basePart(folder: Folder, name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	part.Size = Vector3.new(1, 0.05, 1)
	part.Parent = folder
	return part
end

-- imagem plana (Part invisível + SurfaceGui). both: aparece dos dois lados (discos inclinados)
local function layer(folder: Folder, name: string, image: string, cfg: any, both: boolean, canvas: number): Layer
	local part = basePart(folder, name)
	part.Transparency = 1
	local images: { ImageLabel } = {}
	for _, face in if both then { Enum.NormalId.Top, Enum.NormalId.Bottom } else { Enum.NormalId.Top } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(canvas, canvas)
		gui.LightInfluence = 0
		gui.Brightness = cfg.Brightness or 1
		gui.AlwaysOnTop = false
		gui.Adornee = part
		gui.Parent = part
		local label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Image = image
		label.ImageTransparency = 1
		label.Parent = gui
		table.insert(images, label)
	end
	return { Part = part, Images = images, Cfg = cfg, Angle = math.random() * TAU, Shown = 1 }
end

-- 0 = invisível .. 1 = opaco (só escreve se mudou o bastante: SurfaceGui redesenha a cada mudança)
local function show(l: Layer, amount: number)
	local transparency = 1 - math.clamp(amount, 0, 1) * (l.Cfg.Alpha or 1)
	if math.abs(transparency - l.Shown) > 0.02 or (transparency >= 0.999 and l.Shown < 0.999) then
		l.Shown = transparency
		for _, label in l.Images do
			label.ImageTransparency = transparency
		end
	end
end

local function tierCount(counts: any, name: string): number
	local base = counts[name] :: number
	return math.floor(base * math.clamp(Options.fxScale(), 0.5, 1) + 0.5)
end

local function newDebris(folder: Folder, color: Color3, mesh: MeshPart?, withTrail: boolean): Debris
	local part: Part
	local base: Vector3
	if mesh then
		local clone = mesh:Clone()
		clone.TextureID = Config.Texture
		part = clone :: any
		base = mesh.Size
	else
		part = Instance.new("Part")
		part.Material = Enum.Material.Neon
		part.Shape = Enum.PartType.Ball
		part.Color = color
		base = Vector3.one * 0.5
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	if mesh then
		part.Material = Enum.Material.SmoothPlastic
		part.Color = color
	end
	part.Parent = folder
	local trail: Trail? = nil
	if withTrail then
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.16, 0), Vector3.new(0, -0.16, 0)
		a0.Parent, a1.Parent = part, part
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = Config.Filaments.Trail
		tr.Color = Config.Filaments.Color
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		tr.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0),
		})
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.FaceCamera = true
		tr.Parent = part
		trail = tr
	end
	local shape = Vector3.one
	if mesh then
		local rc = Config.Rocks
		local k = rand(rc.Scale)
		shape = Vector3.new(rand(rc.Squash), rand(rc.Squash), rand(rc.Squash)) * k
	end
	return { Part = part, Born = -10, Life = 1, R0 = 1, A0 = 0, K = 1, Y = 0, Base = base, Shape = shape, Trail = trail }
end

local function respawn(d: Debris, t: number, cfg: any, outer: number)
	d.Born = t
	d.Life = rand(cfg.Life)
	d.R0 = rand(cfg.Radius or NumberRange.new(0.8, 1.15)) * outer
	d.A0 = math.random() * TAU
	d.K = rand(cfg.Twist or NumberRange.new(2.4, 3.8))
	d.Y = (math.random() - 0.5) * (cfg.Height or 1)
	if d.Trail then
		d.Trail:Clear()
	end
end

function BlackHoleFx.new(parent: Instance, _radius: number): State?
	local tier = QualityTier.current().Name
	local low = tier == "Low"
	local folder = Instance.new("Folder")
	folder.Name = "BlackHole"
	local canvas = if low then 256 else 512

	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon -- Neon preto = preto puro, sem brilho de plástico
	core.Color = Config.Core.Color
	core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch, core.CastShadow = true, false, false, false, false
	core.Size = Vector3.one * Config.CoreDiameter
	core.Parent = folder

	local layers: { [string]: Layer } = {}
	layers.Halo = layer(folder, "Halo", Config.Images.Halo, Config.Layers.Halo, false, canvas)
	layers.Photon = layer(folder, "Photon", Config.Images.Photon, Config.Layers.Photon, false, canvas)
	layers.DiscInner = layer(folder, "DiscInner", Config.Images.DiscInner, Config.Layers.DiscInner, not low, canvas)
	if not low then
		layers.DiscOuter = layer(folder, "DiscOuter", Config.Images.DiscOuter, Config.Layers.DiscOuter, true, canvas)
	end

	local pool =
		layer(folder, "Pool", Config.Images.Pool, { Alpha = Config.Ground.PoolAlpha, Brightness = 1.4 }, false, 256)
	local shock: Layer? = nil
	if not low then
		shock = layer(folder, "Shock", Config.Images.Shock, { Alpha = 1, Brightness = 2 }, false, 256)
	end

	local outer = Config.Layers.DiscOuter.Diameter / 2
	local rocks: { Debris } = {}
	local rc = Config.Rocks
	for i = 1, tierCount(rc.Counts, tier) do
		local mesh = source(string.format("Pedra_%02d", (i - 1) % 6 + 1))
		if mesh then
			table.insert(rocks, newDebris(folder, rc.Color, mesh, false))
		end
	end
	local fils: { Debris } = {}
	for _ = 1, tierCount(Config.Filaments.Counts, tier) do
		table.insert(fils, newDebris(folder, Color3.new(1, 1, 1), nil, Options.trails() or low))
	end
	-- pedras/filamentos já espalhados em idades diferentes (não nascem todos juntos)
	for _, d in rocks do
		respawn(d, -math.random() * 1.5, rc, outer)
	end
	for _, d in fils do
		respawn(d, -math.random() * 1.2, Config.Filaments, outer)
	end

	local bolts: { Bolt } = {}
	if not GuiService.ReducedMotionEnabled then
		for _ = 1, tierCount(Config.Lightning.Counts, tier) do
			local part = basePart(folder, "Bolt")
			part.Transparency = 1
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Parent, a1.Parent = part, part
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = a0, a1
			beam.Texture = Config.Images.Bolt
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.Color = Config.Lightning.Color
			beam.LightEmission = 1
			beam.LightInfluence = 0
			beam.FaceCamera = true
			beam.Segments = 10
			beam.Enabled = false
			beam.Parent = part
			table.insert(bolts, { Part = part, A0 = a0, A1 = a1, Beam = beam, On = false })
		end
	end

	local light = Instance.new("PointLight")
	light.Color = Config.Light.Color
	light.Brightness = 0
	light.Shadows = false
	light.Enabled = not low -- Low (celular): sem luz por pixel
	light.Parent = core
	local floor: PointLight? = nil
	if tier == "High" then
		local f = Instance.new("PointLight")
		f.Color = Config.Light.Color
		f.Brightness = 0
		f.Shadows = false
		f.Parent = pool.Part
		floor = f
	end

	folder.Parent = parent
	return {
		Folder = folder,
		Core = core,
		Layers = layers,
		Rocks = rocks,
		Fils = fils,
		Bolts = bolts,
		Pool = pool,
		Shock = shock,
		Light = light,
		Floor = floor,
		Tier = tier,
		NextBolt = 0,
		Last = os.clock(),
	}
end

-- plano do disco: contém o eixo "direita" da câmera e tem a abertura pedida (elipse igual para qualquer ângulo)
local function discFrame(pos: Vector3, toCam: Vector3, openness: number, fallbackRight: Vector3): CFrame
	local right = toCam:Cross(Vector3.yAxis)
	right = if right.Magnitude < 0.05 then fallbackRight else right.Unit
	local up = right:Cross(toCam).Unit
	local s = math.clamp(openness, 0.05, 0.95)
	local c = math.sqrt(1 - s * s)
	local normal = toCam * s + up * c
	return CFrame.fromMatrix(pos, right, normal, right:Cross(normal))
end

-- Centro 3D e raio da esfera agora (a conta de BlackHole.core, a mesma do desenho): é o destino das construções sugadas.
function BlackHoleFx.core(center: Vector3, radius: number, t: number, duration: number): (Vector3, number)
	local height, coreR = BlackHole.core(radius, t, duration, Config, GuiService.ReducedMotionEnabled)
	return center + Vector3.new(0, height, 0), coreR
end

-- center: chão no meio da zona; radius: raio atual da zona; t/duration: tempo da skill; inFlight: construções entrando
-- agora (menos pedras decorativas). Devolve o centro 3D e o raio da esfera.
function BlackHoleFx.update(
	state: State,
	center: Vector3,
	radius: number,
	t: number,
	duration: number,
	inFlight: number?
): (Vector3, number)
	local now = os.clock()
	local dt = math.min(now - state.Last, 0.1)
	state.Last = now
	local reduced = GuiService.ReducedMotionEnabled
	local c = Config
	local fraction = BlackHole.scale(t, duration, c.GrowSeconds, c.ImplodeSeconds, if reduced then 1 else c.StartScale)
	local s = math.max(BlackHole.fit(radius, c.SpanRadii, c.BaseWidth, fraction), 0.01)
	local phase, progress = BlackHole.phase(t, duration, c.GrowSeconds, c.ChargeSeconds, c.ImplodeSeconds)
	local energy = BlackHole.energy(t, duration, c.GrowSeconds, c.ChargeSeconds, c.ImplodeSeconds)
	local flash = if reduced then 0 else BlackHole.flash(t, duration, c.ImplodeSeconds, c.Light.FlashPeak)
	local charge = if phase == "Charge" then progress * progress elseif phase == "Implode" then 1 else 0
	local speed = if reduced
		then c.ReducedSpin
		else BlackHole.boost(t, duration, c.ImplodeSeconds, c.ImplodeSpin) * (1 + 1.2 * charge)
	local pulse = if reduced then 1 else 1 + 0.07 * math.sin(t * 6.3) + 0.04 * math.sin(t * 11.7 + 1.3)

	local camera = Workspace.CurrentCamera
	local pos, coreR = BlackHoleFx.core(center, radius, t, duration)
	local camPos = if camera then camera.CFrame.Position else pos + Vector3.new(0, 10, 30)
	local toCam = (camPos - pos).Unit
	local distance = (camPos - pos).Magnitude

	state.Core.Size = Vector3.one * c.CoreDiameter * s
	state.Core.CFrame = CFrame.new(pos)

	-- formação: o disco aparece aos poucos; implosão: tudo some junto com o tamanho
	local discIn = smooth((t - 0.12) / 0.5)
	local discOut = smooth((t - 0.3) / 0.5)
	local open = math.asin(c.Openness) + (if reduced then 0 else c.Wobble * math.sin(t * 1.7))
	local squeeze = 1 - 0.28 * charge -- sobrecarga: o disco se comprime

	local lookRot = camera and camera.CFrame.RightVector or Vector3.xAxis
	local plane = discFrame(pos, toCam, math.sin(open), lookRot)

	for name, l in state.Layers do
		local d = l.Cfg.Diameter * s
		local size = Vector3.new(d, 0.05, d)
		if name == "Halo" or name == "Photon" then
			local out = coreR + 0.25 * s
			local p = pos + toCam * out
			local grow = if name == "Halo" then (1 + 0.1 * charge) * pulse else 1
			l.Part.Size = size * Vector3.new(grow, 1, grow)
			l.Part.CFrame = CFrame.lookAt(p, p + toCam) * CFrame.Angles(-math.pi / 2, 0, 0)
			if name == "Halo" then
				show(l, math.min(1, energy ^ 1.1 * smooth(t / 0.3) + flash * 0.7))
			else
				show(l, math.min(1, smooth(t / 0.2) * (0.78 + 0.22 * pulse) + flash))
			end
		else
			l.Angle += l.Cfg.Spin * speed * c.SpinSpeed * dt
			local layerDiameter = d * squeeze
			l.Part.Size = Vector3.new(layerDiameter, 0.05, layerDiameter)
			local lift = if name == "DiscInner" then 0.06 * s else 0
			l.Part.CFrame = plane * CFrame.new(0, lift, 0) * CFrame.Angles(0, l.Angle, 0)
			show(l, (if name == "DiscInner" then discIn else discOut) * math.min(1, 0.7 + 0.3 * energy + flash * 0.4))
		end
	end

	-- chão: poça de luz violeta e onda de choque da implosão
	local ground = Vector3.new(center.X, center.Y + 0.14, center.Z)
	if state.Pool then
		local pd = c.Ground.PoolDiameter * radius
		state.Pool.Part.Size = Vector3.new(pd, 0.05, pd)
		state.Pool.Part.CFrame = CFrame.new(ground)
		show(state.Pool, energy * fraction)
	end
	if state.Shock then
		local sp = if phase == "Implode" then progress else 0
		local sd = (c.Ground.ShockFrom + (c.Ground.ShockTo - c.Ground.ShockFrom) * smooth(sp)) * radius * 2
		state.Shock.Part.Size = Vector3.new(sd, 0.05, sd)
		state.Shock.Part.CFrame = CFrame.new(ground.X, ground.Y + 0.02, ground.Z)
		show(state.Shock, if sp > 0 then c.Ground.PreBurstAlpha * (1 - smooth(sp)) * math.min(1, sp * 6) else 0)
	end

	-- pedras e filamentos: espiral de volta ao núcleo
	local tilt = CFrame.new(pos) * CFrame.Angles(TILT, 0, 0)
	local lastLaunch = duration - c.Rocks.StopBefore
	local busy = math.clamp((inFlight or 0) / c.Rocks.BusyAt, 0, 1)
	local rockShare = 1 - busy * (1 - c.Rocks.BusyShare) -- prédio entrando: poucas pedras
	local clear = c.Rocks.CameraClear
	local function drive(list: { Debris }, cfg: any, isRock: boolean)
		local shown = if isRock then math.ceil(#list * rockShare) else #list
		for index, d in list do
			if index > shown then
				d.Part.Size = Vector3.one * 0.01
				continue
			end
			local age = (t - d.Born) / d.Life * c.SpinSpeed -- pedras e filamentos giram em espiral SpinSpeed x mais rápido
			if age >= 0.97 then
				if t < lastLaunch and phase ~= "Implode" then
					respawn(d, t, cfg, c.Layers.DiscOuter.Diameter / 2)
					age = 0
				else
					d.Part.Size = Vector3.one * 0.01
					d.Part.CFrame = CFrame.new(pos)
					continue
				end
			end
			if age < 0 then
				d.Part.Size = Vector3.one * 0.01
				continue
			end
			local r, a = BlackHole.spiral(age, d.R0, d.A0, d.K)
			local rest = 1 - age
			local local3 = Vector3.new(math.cos(a) * r, d.Y * rest, math.sin(a) * r) * s
			local world = tilt * local3
			local fade = 0.15 + 0.85 * rest ^ 0.8
			if (world - camPos).Magnitude < clear then
				d.Part.Size = Vector3.one * 0.01 -- nada em primeiro plano
				continue
			end
			if isRock then
				local size = d.Base * d.Shape * s * fade
				local cap = c.Rocks.MaxStuds -- teto absoluto: não cresce com o raio do Burst
				d.Part.Size = Vector3.new(math.min(size.X, cap), math.min(size.Y, cap), math.min(size.Z, cap))
				d.Part.CFrame = CFrame.new(world) * CFrame.Angles(a * 1.7, a, a * 0.6)
			else
				local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
				d.Part.Size = Vector3.one * 0.35 * s * fade
				d.Part.CFrame = CFrame.lookAt(world, world + tilt:VectorToWorldSpace(tangent))
			end
		end
	end
	drive(state.Rocks, c.Rocks, true)
	drive(state.Fils, c.Filaments, false)

	-- raios: poucos na sucção, muitos na sobrecarga; nunca mudam mais rápido que Every
	if #state.Bolts > 0 and now >= state.NextBolt and phase ~= "Form" then
		state.NextBolt = now + c.Lightning.Every
		local chance = if phase == "Charge"
			then c.Lightning.ChargeChance
			elseif phase == "Suck" then c.Lightning.SuckChance * (0.5 + progress)
			else 0
		for _, bolt in state.Bolts do
			bolt.On = math.random() < chance
			bolt.Beam.Enabled = bolt.On
			if bolt.On then
				local ang = math.random() * TAU
				local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
				local from = pos
					+ (plane * CFrame.Angles(0, ang, 0)).RightVector * (coreR * (1.1 + math.random() * 0.8))
				local to = center + out * (radius * (0.45 + math.random() * 0.7)) + Vector3.new(0, 0.5, 0)
				bolt.A0.WorldPosition = from
				bolt.A1.WorldPosition = to
				bolt.Beam.CurveSize0 = (math.random() - 0.5) * radius * 0.9
				bolt.Beam.CurveSize1 = (math.random() - 0.5) * radius * 0.9
				local w = c.Lightning.Width * s * (1.2 + math.random())
				bolt.Beam.Width0, bolt.Beam.Width1 = w * 1.5, w * 0.6
			end
		end
	end

	-- luz do ambiente: segue a energia; o clarão da implosão sobe e volta suave
	local lightRange = math.min(c.Light.RangeRadii * radius * fraction, 60)
	local color = c.Light.Color:Lerp(c.Light.Flash, flash)
	state.Light.Color = color
	state.Light.Range = lightRange
	state.Light.Brightness = c.Light.Brightness * energy * pulse + c.Light.FlashBrightness * flash
	if state.Floor then
		state.Floor.Color = color
		state.Floor.Range = math.min(lightRange, 40)
		state.Floor.Brightness = (c.Light.Brightness * 0.6 * energy + c.Light.FlashBrightness * 0.5 * flash)
	end

	-- tela: escurece/tinge só perto; some com a distância
	local weight = BlackHole.cameraWeight(distance, radius, c.Grade.Near, c.Grade.Far) * energy * fraction
	Grade.set(state, if reduced then weight * 0.5 else weight, flash)
	return pos, coreR
end

-- Fim da skill: o núcleo já sumiu e a sucção acabou. Supernova roxa no último centro, em camadas (nada de esfera branca
-- sólida): núcleo branco pequeno + brilho violeta, raios irregulares, riscos em espiral, casca de fragmentos, onda de
-- choque no chão (anel com interior transparente), relâmpagos, detritos escuros com rastro neon, faíscas, escurecida
-- local, borrão curto e tremida. Tudo se desenha em um só laço (Heartbeat) e some sozinho.
-- radius: raio do tornado de quem usou (as medidas em studs do Explosion valem no RefRadius).
function BlackHoleFx.explode(parent: Instance, pos: Vector3, radius: number)
	local e = Config.Explosion
	local ratio = radius / e.RefRadius
	pos += Vector3.new(0, e.Lift * ratio, 0)
	local reduced = GuiService.ReducedMotionEnabled
	local tier = QualityTier.current().Name
	local low = tier == "Low"
	local rng = Random.new()
	local life = e.Seconds
	local big = e.SizeScale * ratio -- tudo que é tamanho/alcance da explosão (o buraco durante a skill já segue o raio)
	local sc = e.Scale * big
	local ringR = e.RingRadius * big
	local groundY = pos.Y - e.Lift * ratio + 0.3
	local folder = Instance.new("Folder")
	folder.Name = "BlackHoleBlast"
	folder.Parent = parent

	local function ease(x: number): number
		local k = math.clamp(x, 0, 1)
		return 1 - (1 - k) * (1 - k)
	end
	local function part(shape: Enum.PartType, material: Enum.Material, color: Color3, size: Vector3): Part
		local p = Instance.new("Part")
		p.Shape = shape
		p.Material = material
		p.Color = color
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = size
		p.CFrame = CFrame.new(pos)
		p.Parent = folder
		return p
	end
	local function randomDir(): Vector3
		local d = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.25, 1), rng:NextNumber(-1, 1))
		return if d.Magnitude < 0.1 then Vector3.yAxis else d.Unit
	end
	local function trailOn(p: Part, trailLife: number)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.3, 0), Vector3.new(0, -0.3, 0)
		a0.Parent, a1.Parent = p, p
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = trailLife
		tr.Color = ColorSequence.new(e.Lavender, e.Neon)
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.FaceCamera = true
		tr.Parent = p
	end
	local function spin(): Vector3
		return Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
	end

	-- Clarão curto de borda macia e halo texturizado, sem duas esferas de Neon.
	local core = layer(folder, "BurstCore", Config.Images.Pool, { Alpha = 0.88, Brightness = 3 }, false, 192)
	local glow = layer(folder, "BurstHalo", Config.Images.Halo, { Alpha = 0.68, Brightness = 2 }, false, 192)
	for _, image in glow.Images do
		image.ImageColor3 = e.Lavender
	end

	-- A silhueta continua radial, mas a descarga agora tem arco, textura e ponta fina.
	local beams = {}
	local beamColors = { e.Neon, e.Magenta, e.Lavender, e.Violet }
	local rays = (e.Beams :: any)[tier]
	for i = 1, if reduced then math.min(rays, 3) else rays do
		local dir = randomDir()
		local holder = basePart(folder, "BurstRay")
		holder.Transparency = 1
		holder.CFrame = CFrame.lookAt(pos, pos + dir)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = holder, holder
		local ray = Instance.new("Beam")
		ray.Attachment0, ray.Attachment1 = a0, a1
		ray.FaceCamera = true
		ray.Texture = Config.Images.Bolt
		ray.TextureMode = Enum.TextureMode.Stretch
		ray.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.24, 0.1),
			NumberSequenceKeypoint.new(0.68, 0.24),
			NumberSequenceKeypoint.new(1, 1),
		})
		ray.Color = ColorSequence.new(e.White, beamColors[i % 4 + 1])
		ray.LightEmission = 0.72
		ray.Segments = if low then 5 else 8
		ray.Enabled = false
		ray.Parent = holder
		table.insert(beams, {
			Beam = ray,
			A0 = a0,
			A1 = a1,
			Len = rng:NextNumber(e.BeamLen.Min, e.BeamLen.Max) * big,
			Thick = rng:NextNumber(0.4, 1.5) * sc,
			Bend = rng:NextNumber(-0.19, 0.19),
			Delay = rng:NextNumber(0, 0.06),
		})
	end

	-- riscos curvos: continuam o giro do buraco e saem em espiral
	local streaks = {}
	for _ = 1, (e.Streaks :: any)[tier] do
		local p = part(Enum.PartType.Ball, Enum.Material.Neon, e.Lavender, Vector3.one * 0.7 * sc)
		trailOn(p, 0.35)
		table.insert(streaks, {
			Part = p,
			A0 = rng:NextNumber(0, math.pi * 2),
			Speed = rng:NextNumber(0.8, 1.3),
			Rise = rng:NextNumber(0.1, 0.7),
		})
	end

	-- Vidro violeta e pedra fosca dão relevo sem aumentar o número de fragmentos.
	local shell = {}
	for i = 1, (e.Shell :: any)[tier] do
		local p = Instance.new("WedgePart")
		local glass = not low and i % 3 ~= 0
		p.Material = if glass then Enum.Material.Glass else Enum.Material.Slate
		p.Color = if glass then e.Violet else e.DarkPurple
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = Vector3.new(rng:NextNumber(2.5, 6), rng:NextNumber(0.45, 1.1), rng:NextNumber(2, 4.5)) * sc
		p.CFrame = CFrame.new(pos)
		p.Transparency = if glass then 0.44 else 0.22
		p.Parent = folder
		table.insert(shell, {
			Part = p,
			Dir = randomDir(),
			Speed = rng:NextNumber(e.ShellSpeed.Min, e.ShellSpeed.Max) * big,
			Spin = spin() / 3,
			Base = p.Size,
			Alpha = p.Transparency,
		})
	end

	-- detritos escuros (compridos/achatados, nunca cubo), com rastro neon
	local debris = {}
	for _ = 1, (e.Debris :: any)[tier] do
		local p = part(
			Enum.PartType.Block,
			Enum.Material.SmoothPlastic,
			if rng:NextNumber() < 0.5 then e.Void else e.DarkPurple,
			Vector3.new(rng:NextNumber(0.5, 1.4), rng:NextNumber(0.3, 0.8), rng:NextNumber(1.6, 3.4)) * sc
		)
		if not low then
			trailOn(p, 0.3)
		end
		table.insert(debris, {
			Part = p,
			Vel = (randomDir() + Vector3.yAxis * 0.5).Unit * rng:NextNumber(e.DebrisSpeed.Min, e.DebrisSpeed.Max) * big,
			Spin = spin(),
			Base = p.Size,
		})
	end

	-- onda de choque no chão (anel de imagem, interior transparente) + poça de luz violeta
	local shock = layer(folder, "Shock", Config.Images.Shock, { Alpha = 1, Brightness = 2.65 }, false, 256)
	local pool = layer(folder, "Pool", Config.Images.Pool, { Alpha = 0.7, Brightness = 1.6 }, false, 256)

	-- relâmpagos ligando o centro ao chão e ao ar
	local bolts = {}
	for _ = 1, (e.Bolts :: any)[tier] do
		local holder = part(Enum.PartType.Block, Enum.Material.Neon, e.White, Vector3.one * 0.1)
		holder.Transparency = 1
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = holder, holder
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = Config.Images.Bolt
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.Color = ColorSequence.new(e.White, e.Neon)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Segments = 10
		beam.Width0, beam.Width1 = 1.6 * sc, 0.6 * sc
		beam.Parent = holder
		table.insert(bolts, { A0 = a0, A1 = a1, Beam = beam })
	end

	-- faíscas alongadas e flashes em estrela
	if not reduced and not low then
		local holder = part(Enum.PartType.Ball, Enum.Material.Neon, e.White, Vector3.one * 0.2)
		holder.Transparency = 1
		holder.CFrame = CFrame.new(pos)
		local sparks = Instance.new("ParticleEmitter")
		sparks.Color = ColorSequence.new(e.White, e.Neon)
		sparks.LightEmission = 1
		sparks.LightInfluence = 0
		sparks.Lifetime = NumberRange.new(0.3, 0.7)
		sparks.Speed = NumberRange.new(e.SparkSpeed.Min * big, e.SparkSpeed.Max * big)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Drag = 3
		sparks.Rate = 0
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 * sc), NumberSequenceKeypoint.new(1, 0) })
		sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		sparks.Parent = holder
		sparks:Emit((e.Sparks :: any)[tier])
		local stars = Instance.new("ParticleEmitter")
		stars.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		stars.Color = ColorSequence.new(e.White, e.Magenta)
		stars.LightEmission = 1
		stars.LightInfluence = 0
		stars.Lifetime = NumberRange.new(0.25, 0.5)
		stars.Speed = NumberRange.new(8 * big, 22 * big)
		stars.SpreadAngle = Vector2.new(180, 180)
		stars.Rate = 0
		stars.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3 * sc), NumberSequenceKeypoint.new(1, 0) })
		stars.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		stars.Parent = holder
		stars:Emit(20)
	end

	local light = Instance.new("PointLight")
	light.Color = e.Neon
	light.Brightness = e.Light
	light.Range = math.min(e.LightRange * big, 60)
	light.Shadows = false
	light.Enabled = not low
	light.Parent = core.Part

	-- escurecida local e borrão: só perto da câmera e só com efeitos próprios (nunca toca nos de Lighting)
	local camera = Workspace.CurrentCamera
	local distance = if camera then (camera.CFrame.Position - pos).Magnitude else math.huge
	local near = 1 - math.clamp(distance / e.ShakeRange, 0, 1)
	local blur: BlurEffect? = nil
	local dark: ColorCorrectionEffect? = nil
	if near > 0.05 and not reduced then
		local b = Instance.new("BlurEffect")
		b.Name = "BlackHoleBlast"
		b.Size = e.Blur * near
		b.Parent = Lighting
		blur = b
		local c = Instance.new("ColorCorrectionEffect")
		c.Name = "BlackHoleBlast"
		c.Brightness = -e.Darken * near
		c.Saturation = 0.15 * near
		c.Parent = Lighting
		dark = c
	end
	if near > 0.05 then
		Feedback.play("BlackHoleBlast", { NoNumber = true, Strength = if reduced then 0 else near })
	end

	local t0 = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - t0) * e.Speed -- tempo da animação: tudo toca Speed x mais rápido
		local k = t / life
		if k >= 1 then
			connection:Disconnect()
			folder:Destroy()
			if blur then
				blur:Destroy()
			end
			if dark then
				dark:Destroy()
			end
			return
		end
		local coreK = math.clamp(k / 0.18, 0, 1)
		local coreSize = e.CoreSize * big * (1 + 0.42 * ease(k / 0.05)) * (1 - coreK * coreK) + 0.05
		local glowSize = math.max(0.05, e.GlowSize * big * ease(k / 0.28))
		local view = Workspace.CurrentCamera
		local delta = if view then view.CFrame.Position - pos else Vector3.zAxis
		local toCam = if delta.Magnitude > 0.01 then delta.Unit else Vector3.zAxis
		local front = CFrame.lookAt(pos, pos + toCam) * CFrame.Angles(-math.pi / 2, 0, 0)
		core.Part.Size = Vector3.new(coreSize, 0.05, coreSize)
		core.Part.CFrame = front + toCam * 0.12
		show(core, 1 - coreK ^ 4)
		glow.Part.Size = Vector3.new(glowSize, 0.05, glowSize)
		glow.Part.CFrame = front
		show(glow, 1 - math.clamp(k / 0.55, 0, 1))
		light.Brightness = e.Light * (1 - k) * (1 - k)
		if blur then
			blur.Size = e.Blur * near * math.clamp(1 - t / e.BlurSeconds, 0, 1)
		end
		if dark then
			dark.Brightness = -e.Darken * near * math.clamp(1 - k * 1.2, 0, 1)
		end
		for _, bm in beams do
			local kk = math.clamp((t - bm.Delay) / (life * 0.7), 0, 1)
			local head = bm.Len * ease(kk / 0.4)
			local tail = bm.Len * ease((kk - 0.35) / 0.65)
			local seg = head - tail
			bm.Beam.Enabled = seg > 0.05
			if bm.Beam.Enabled then
				local w = bm.Thick * (1 - kk * 0.6)
				bm.A0.Position = Vector3.new(0, 0, -tail)
				bm.A1.Position = Vector3.new(0, 0, -head)
				bm.Beam.Width0, bm.Beam.Width1 = w * 1.25, w * 0.18
				bm.Beam.CurveSize0 = seg * bm.Bend
				bm.Beam.CurveSize1 = -seg * bm.Bend * 0.35
			end
		end
		for _, sk in streaks do
			local r = (3 + 25 * ease(k / 0.56)) * sc
			local a = sk.A0 + sk.Speed * (if reduced then 2 else 7) * (1 - (1 - k) ^ 2)
			sk.Part.Size = Vector3.one * math.max(0.07, (1 - k * 0.94) * 0.7 * sc)
			sk.Part.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, sk.Rise * r * 0.6, math.sin(a) * r))
			sk.Part.Transparency = math.clamp((k - 0.31) / 0.69, 0, 1)
		end
		for _, sh in shell do
			sh.Part.Size = sh.Base * (1 - 0.5 * k)
			sh.Part.CFrame = CFrame.new(pos + sh.Dir * (2 + sh.Speed * ease(k / 0.6) * 0.9))
				* CFrame.Angles(sh.Spin.X * t, sh.Spin.Y * t, sh.Spin.Z * t)
			sh.Part.Transparency = sh.Alpha + (1 - sh.Alpha) * math.clamp((k - 0.3) / 0.7, 0, 1)
		end
		for _, db in debris do
			local p = pos + db.Vel * t + Vector3.new(0, -0.5 * e.Gravity * t * t, 0)
			db.Part.Size = db.Base * (1 - 0.7 * math.clamp((k - 0.5) / 0.5, 0, 1))
			db.Part.CFrame = CFrame.new(p) * CFrame.Angles(db.Spin.X * t, db.Spin.Y * t, db.Spin.Z * t)
		end
		local ring = math.max(0.05, ringR * 2 * ease(k / 0.55))
		shock.Part.Size = Vector3.new(ring, 0.05, ring)
		shock.Part.CFrame = CFrame.new(pos.X, groundY, pos.Z)
		show(shock, math.clamp(1 - (k - 0.12) / 0.46, 0, 1) * math.min(1, k * 14))
		local pd = ringR * 1.1
		pool.Part.Size = Vector3.new(pd, 0.05, pd)
		pool.Part.CFrame = CFrame.new(pos.X, groundY - 0.1, pos.Z)
		show(pool, math.clamp(1 - k * 1.3, 0, 1))
		for _, bolt in bolts do
			local on = k < 0.55
			bolt.Beam.Enabled = on
			if on then
				local ang = rng:NextNumber(0, math.pi * 2)
				local reach = rng:NextNumber(10 * sc, ringR * 0.7)
				bolt.A0.WorldPosition = pos
				bolt.A1.WorldPosition = if rng:NextNumber() < 0.6
					then Vector3.new(pos.X + math.cos(ang) * reach, groundY, pos.Z + math.sin(ang) * reach)
					else pos + randomDir() * reach
				bolt.Beam.CurveSize0 = rng:NextNumber(-4, 4) * sc
				bolt.Beam.CurveSize1 = rng:NextNumber(-4, 4) * sc
			end
		end
	end)
end

function BlackHoleFx.destroy(state: State)
	Grade.release(state)
	state.Folder:Destroy()
end

return BlackHoleFx
