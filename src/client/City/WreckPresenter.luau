--!strict
-- Desabamento e destroço de cada construção no CLIENTE (AUDITORIA §8.3). O servidor só diz "caiu" (id);
-- A semente do lote define os destroços. No Low a pilha usa uma grade menor.
--   * perto/médio e dentro do teto de desabamentos: o prédio afunda e inclina (CFrame, sem física), solta
--     pedaços que voam em arco (pool, teto do Tier, só perto) e poeira (pool, Tier Medium/High);
--   * perto do tornado: a construção racha e as próprias peças entram no funil (Torn); longe dele ou com a skill, eles caem ali mesmo (Crumble);
--   * longe, fora do teto ou na entrada (snapshot): troca direto pelo destroço.
-- O LodManager libera a pilha quando o jogador se afasta ou a construção volta.
-- Um único Heartbeat anima desabamentos e pedaços; nada é criado durante a animação além do que vem do pool.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Ruins = require(Shared.Logic.Ruins)
local Wreck = require(Shared.Logic.Wreck)
local Swallow = require(Shared.Logic.Swallow)
local WhirlpoolMotion = require(Shared.Logic.WhirlpoolMotion)
local HoleSwallow = require(Shared.Logic.HoleSwallow)
local BlackHoleFxConfig = require(Shared.Config.BlackHoleFxConfig)
local Tornado = require(Shared.Logic.Tornado)
local TornadoConfig = require(Shared.Config.TornadoConfig)
local WreckConfig = require(Shared.Config.WreckConfig)
local PvpConfig = require(Shared.Config.PvpConfig)
local QualityConfig = require(Shared.Config.QualityConfig)
local lightRuins = table.clone(WreckConfig.Ruins)
lightRuins.MaxCells = QualityConfig.LightRuins.MaxCells
lightRuins.MaxParts = QualityConfig.LightRuins.MaxParts
local WhirlpoolConfig = require(Shared.Config.WhirlpoolFxConfig)
local ElementFxConfig = require(Shared.Config.ElementFxConfig)
local Templates = require(Shared.Buildings.Templates)
local Builder = require(Shared.City.Builder)
local Tornadoes = require(Shared.Tornadoes)

local LodManager = require(script.Parent.LodManager)
local BlackHoleTargets = require(script.Parent.BlackHoleTargets)
local QualityTier = require(script.Parent.QualityTier)
local Options = require(script.Parent.Parent.Options)

local WreckPresenter = {}

type Placement = { Template: string, X: number, Y: number, Z: number, Rotation: number }

type Collapse = {
	Model: Model,
	Id: number,
	Start: CFrame, -- pivô do modelo no começo
	Base: CFrame, -- ponto no chão (centro do lote)
	Axis: Vector3,
	Height: number,
	Age: number,
	Seconds: number, -- duração, inclinação e afundamento (megaconstruções: WreckConfig.Landmarks)
	MaxTilt: number,
	Sink: number,
}

-- engolido: espiral até o eixo do tornado (segue o tornado enquanto ele anda)
type Swallowing = {
	Model: Model,
	Root: BasePart?, -- HumanoidRootPart do tornado que destruiu (nil = ponto fixo: centro do redemoinho do Maelstrom)
	Cfg: Swallow.Config, -- voltas/subida/sentido (o do redemoinho vem de WhirlpoolFxConfig.Suck)
	Center: Vector3, -- último centro conhecido (se o tornado sumir, termina nele)
	Radius: number,
	R0: number,
	A0: number,
	Y0: number,
	Depth: number, -- altura onde some, em relação à raiz do tornado
	WhirlpoolHeight: number?,
	Rotation: CFrame, -- rotação do pivô no começo
	Parts: number,
	Seconds: number,
	Age: number,
	Scale: number, -- escala aplicada (ScaleTo só a cada degrau S.ScaleStep)
}

-- Peça de uma construção destroçada (WreckConfig.Torn): espiral própria até o eixo do tornado.
type Shard = {
	Part: BasePart,
	From: Vector3, -- onde estava
	Opened: Vector3, -- onde fica depois de rachar (a espiral parte daqui)
	R0: number,
	A0: number,
	Delay: number,
	Rotation: CFrame,
	Spin: Vector3,
	Size: Vector3,
	Fit: number, -- escala em que cabe no funil
	Scale: number,
}
export type Tints = { Wall: Color3, Roof: Color3, Glass: Color3? }
export type Cut = (count: number) -> { Builder.Shard } -- o objeto em pedaços com a cor de cada parte (CityWorld.shards)
type Tearing = {
	Root: BasePart?, -- nil = redemoinho parado (Suck)
	Cfg: Swallow.Config,
	Start: Vector3, -- centro do tornado quando começou
	Center: Vector3,
	Radius: number,
	Depth: number,
	Age: number,
	Shards: { Shard },
}

type Flying = {
	Part: BasePart,
	Piece: Wreck.Piece,
	Origin: Vector3,
	StartY: number,
	Gravity: number,
	Age: number,
	Turned: number, -- segundos girando: para quando toca o chão
	Rotation: CFrame,
	Spin: Vector3,
}

-- PULL: pedaço solto de uma construção no cone, voando para o tornado que puxou.
type Drag = {
	Part: BasePart,
	Root: BasePart,
	From: Vector3,
	To: Vector3,
	Depth: number,
	Age: number,
	Delay: number,
	Size: number,
	Shape: Vector3,
	Bend: number,
}

export type Suck = { X: number, Z: number, Radius: number }

-- Construção sugada pelo Black Hole (BlackHoleTargets/Logic/HoleSwallow): do lote ao centro REAL do núcleo, em arco.
-- Antes de BreakAt vai inteira; depois parte em telhado e parede (cada um com a sua velocidade) e solta cacos novos.
type HoleSuck = {
	Id: number,
	Entry: BlackHoleTargets.Entry,
	Age: number,
	Delay: number,
	Seconds: number,
	P: number, -- progresso atual 0..1 (os cacos leem daqui)
	Anchor0: Vector3, -- centro do núcleo quando começou
	D0: number,
	A0: number,
	Rel0: number,
	Dir: number,
	Tilt0: number,
	Rotation: CFrame, -- rotação do pivô no começo
	Model: Model?, -- inteira
	Roof: Model?,
	Wall: Model?,
	RoofScale: number,
	WallScale: number,
	Scale: number,
	Panel: BasePart?, -- versão leve (fachada de 1 peça) quando passa dos tetos
	PanelSize: Vector3,
	Frame: CFrame, -- último quadro do corpo inteiro (a quebra parte dele)
	Parts: number,
	Footprint: number,
	Height: number,
	Wall1: Color3,
	Roof1: Color3,
	Broken: boolean,
	Loose: boolean,
	Done: boolean,
}
type HoleShard = {
	Part: BasePart,
	Hole: HoleSuck,
	Rel: CFrame, -- posição/rotação relativas ao quadro da construção
	BreakAt: number,
	Speed: number,
	Size: Vector3,
	Base: Color3,
}

local C = WreckConfig.Collapse
local S = WreckConfig.Swallow
-- sucção do redemoinho: a mesma animação (tempos, voltas, encolher), subida menor e sentido = o do giro do redemoinho
-- (xz-ângulo cresce com SpinSpeed positivo; o disco gira em Y com -t*SpinSpeed)
local SUCK_CFG: Swallow.Config = {
	Turns = S.Turns,
	SpinTurns = S.SpinTurns,
	Rise = WhirlpoolConfig.Suck.Rise,
	EndScale = S.EndScale,
	Direction = if WhirlpoolConfig.SpinSpeed < 0 then -1 else 1,
}
local T = WreckConfig.Torn
local TEAR_CFG: Swallow.Config = {
	Turns = S.Turns,
	SpinTurns = S.SpinTurns,
	EndScale = S.EndScale,
	Direction = S.Direction,
	Ease = T.Ease,
}
local D = PvpConfig.PullDebris

local CONCRETE = Color3.fromRGB(table.unpack(WreckConfig.Ruins.Concrete))
local DARK = Color3.fromRGB(table.unpack(WreckConfig.Ruins.DarkConcrete))

-- cores dos destroços do avião (casco branco, faixa/cauda azul)
local ROLE_COLOR: { [string]: Color3 } = {
	RubbleWhite = Color3.fromRGB(226, 228, 238),
	RubbleBlue = Color3.fromRGB(70, 140, 215),
}

local collapses: { Collapse } = {}
local flying: { Flying } = {}
local swallows: { Swallowing } = {}
local tears: { Tearing } = {}
-- construções tremendo no lugar; no fim, Tear troca o modelo pelos pedaços (Parts = vagas já guardadas em swallowParts)
local shakes: {
	{
		Model: Model,
		Root: BasePart,
		Start: CFrame,
		Height: number,
		Age: number,
		Parts: number,
		Id: number,
		Tear: () -> number,
		Crumble: () -> boolean,
	}
} =
	{}
local holes: { HoleSuck } = {}
local holeShards: { HoleShard } = {}
local swallowParts = 0
local drags: { Drag } = {}
local pulls: { [BasePart]: { Reach: number, Until: number } } = {} -- PULL recente: engole de mais longe
local piecePool: { BasePart } = {}
local fxFolder: Folder? = nil
local dust: ParticleEmitter? = nil
local dustAnchor: Attachment? = nil

local function folder(): Folder
	if fxFolder == nil or fxFolder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "WreckFx"
		f.Parent = Workspace
		fxFolder = f
	end
	return fxFolder :: Folder
end

local function takePiece(): BasePart
	local part = table.remove(piecePool)
	if part == nil then
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		part = p
	end
	return part :: BasePart
end

local function givePiece(part: BasePart)
	if (part :: Part).Shape ~= Enum.PartType.Block then
		(part :: Part).Shape = Enum.PartType.Block -- era roda de carro
	end
	part.Parent = nil
	table.insert(piecePool, part)
end

-- Poeira: um único emissor (Emit) que muda de lugar a cada desabamento.
local function emitDust(at: Vector3, size: number)
	if dust == nil then
		local holder = Instance.new("Part")
		holder.Name = "Dust"
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanQuery = false
		holder.CanTouch = false
		holder.Transparency = 1
		holder.Size = Vector3.one
		local a = Instance.new("Attachment")
		a.Parent = holder
		local e = Instance.new("ParticleEmitter")
		e.Texture = ElementFxConfig.Textures.Smoke
		e.Color = ColorSequence.new(Color3.fromRGB(196, 186, 168))
		e.LightInfluence = 1
		e.Enabled = false
		e.Lifetime = NumberRange.new(0.6, 0.9)
		e.SpreadAngle = Vector2.new(180, 10)
		e.Drag = 3
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-40, 40)
		e.Transparency = NumberSequence.new(0.35, 1)
		e.Parent = a
		holder.Parent = folder()
		dust, dustAnchor = e, a
	end
	local e = dust :: ParticleEmitter
	(dustAnchor :: Attachment).WorldPosition = at
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.3),
		NumberSequenceKeypoint.new(1, size * 0.8),
	})
	e.Speed = NumberRange.new(size * 0.8, size * 1.6)
	e:Emit(math.ceil(math.clamp(math.floor(size / 2), 4, 10) * Options.get().Effects / 100)) -- slider EFFECTS
end

local function wallColor(model: Model?): Color3
	local wall = model and model:FindFirstChild("Wall", true)
	return if wall and wall:IsA("BasePart") then wall.Color else CONCRETE
end

-- Veste uma peça da reserva como parte de um veículo (WreckConfig.Vehicles); a lataria tem a cor do modelo.
local function dressVehicle(part: BasePart, role: string, body: Color3)
	part.Color = if role == "Body" then body else Color3.fromRGB(table.unpack(WreckConfig.VehicleColors[role]));
	(part :: Part).Shape = if role == "Tire" then Enum.PartType.Cylinder else Enum.PartType.Block
end

local function bodyColor(model: Model?): Color3
	local body = model and model:FindFirstChild("Body", true)
	return if body and body:IsA("BasePart")
		then body.Color
		else Color3.fromRGB(table.unpack(WreckConfig.VehicleColors.Body))
end

-- Pilha de blocos (provisória) no lugar da construção, girada/espelhada pelo Wreck.pick.
local function buildWreck(id: number, placement: Placement, color: Color3): Model?
	local template = Templates[placement.Template]
	if template == nil or template.Footprint == nil then
		return nil
	end
	local w, d = template.Footprint[1], template.Footprint[2]
	local pick = Wreck.pick(id, placement.Template, w, d, WreckConfig)
	local boxes = if placement.Template == "Plane"
		then Ruins.plane(w, d, id)
		else Ruins.pile(
			w,
			d,
			template.Tier,
			id,
			if QualityTier.current().Name == "Low" then lightRuins else WreckConfig.Ruins
		)
	if #boxes == 0 then
		return nil
	end
	local cframe = CFrame.new(placement.X, placement.Y, placement.Z)
		* CFrame.Angles(0, math.rad(placement.Rotation + pick.Rotation), 0)
	local mirror = if pick.Mirror then -1 else 1
	local pile = Instance.new("Model")
	pile.Name = "Wreck" .. id
	for _, b in boxes do
		local part = Instance.new("Part")
		part.Size = Vector3.new(b.Size[1], b.Size[2], b.Size[3])
		part.CFrame = cframe
			* CFrame.new(b.Pos[1] * mirror, b.Pos[2], b.Pos[3])
			* (
				if b.Rot
					then CFrame.Angles(math.rad(b.Rot[1]), math.rad(b.Rot[2]), math.rad(b.Rot[3]))
					else CFrame.identity
			)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Color = ROLE_COLOR[b.Role]
			or (if b.Role == "RubbleWall" then color elseif b.Role == "RubbleDark" then DARK else CONCRETE)
		Builder.studify(part)
		part.Parent = pile
	end
	return pile
end

local function depthOf(level: number): number
	local form = TornadoConfig.Forms[Tornado.form(TornadoConfig :: Tornado.Config, level)]
	return Tornado.radius(TornadoConfig, level) * form.Height * S.Inside - TornadoConfig.RootToGround
end

-- Tornado vivo mais perto (no plano) de `at`, se estiver a até MaxDistance x raio dele (ou no alcance de um PULL recente).
-- 3º valor = altura do meio do funil em relação à raiz (S.Inside): onde tudo que ele engole some.
-- O 4º valor diz se esse tornado está com a skill rodando: aí nada voa para ele (contato, objeto, PULL ou bot).
local function nearestTornado(at: Vector3): (BasePart?, number, number, boolean)
	local best, bestRadius, bestRatio, bestLevel, skill = nil, 0, math.huge, 1, false
	for _, player in Tornadoes.list() do
		local root = Tornadoes.root(player)
		if root and ((player:GetAttribute("Hp") :: number?) or 1) > 0 then
			local level = (player:GetAttribute("TornadoLevel") :: number?) or 1
			local radius = Tornado.radius(TornadoConfig, level)
			local ratio = Vector2.new(root.Position.X - at.X, root.Position.Z - at.Z).Magnitude / radius
			local pull = pulls[root]
			local limit = if pull and os.clock() < pull.Until
				then math.max(S.MaxDistance, pull.Reach / radius)
				else S.MaxDistance
			if ratio <= limit and ratio <= bestRatio then
				best, bestRadius, bestRatio, bestLevel = root, radius, ratio, level
				skill = Tornadoes.skilling(player)
			end
		end
	end
	return best, bestRadius, depthOf(bestLevel), skill
end

local function countParts(model: Model): number
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

type Block = { Size: Vector3, CFrame: CFrame, Color: Color3, Role: string? }

-- O objeto em blocos com as cores dele. Construção com lista de cores (tints): telhado (duas águas nas casas), parede e
-- base; veículo: as peças dele; o resto (árvore, poste, prédio de visual pronto): `cut`. Devolve também meio e altura.
local function split(
	id: number,
	model: Model,
	placement: Placement,
	leavesWreck: boolean,
	tints: Tints?,
	cut: Cut?,
	room: number?, -- vagas e teto de pedaços soltos (startCrumble)
	total: number?
): ({ Block }, Vector3, number)
	local blocks: { Block } = {}
	local main: BasePart? = nil
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local size = part.Size
			if main == nil or size.X * size.Y * size.Z > main.Size.X * main.Size.Y * main.Size.Z then
				main = part
			end
		end
	end
	if main == nil then
		return blocks, Vector3.zero, 1
	end
	local size, middle = main.Size, main.Position
	local vehicle = WreckConfig.Vehicles[placement.Template]
	local pieces: any = if leavesWreck or vehicle then T.Pieces else T.SmallPieces
	local limit = pieces[QualityTier.current().Name]
	if WreckConfig.Landmarks.Templates[placement.Template] then
		limit *= WreckConfig.Landmarks.PieceMult
	end
	if room and total then
		limit = math.min(Wreck.share(limit, room, total, WreckConfig.Crumble.MinPieces), room)
	end
	local frame = if tints
			and not vehicle
			and limit >= 4
		then main.CFrame * CFrame.new(0, -size.Y / 2, 0) -- base da construção
		else model:GetPivot()
	local function block(blockSize: Vector3, offset: CFrame, color: Color3, role: string?)
		table.insert(blocks, { Size = blockSize, CFrame = frame * offset, Color = color, Role = role })
	end

	if vehicle then
		local paint = bodyColor(model)
		for i = 1, math.min(#vehicle, limit) do
			local info = vehicle[i]
			block(Vector3.new(table.unpack(info.Size)), CFrame.new(table.unpack(info.Pos)), paint, info.Role)
		end
		return blocks, middle, size.Y
	elseif tints == nil or limit < 4 then
		for _, s in if cut then cut(limit) else {} do
			block(s.Size, s.Offset, s.Color)
		end
		return blocks, middle, size.Y
	end

	local colors = tints :: Tints
	local slab = math.min(size.Y * T.BaseHeight, T.BaseMax)
	local count = limit - 1 -- a base
	local wallTop: number
	local ridge = (T.Gables :: any)[placement.Template]
	if ridge then -- casa: duas águas
		wallTop = size.Y * T.WallTop
		count -= 2
		local rise = size.Y - wallTop
		local half = (if ridge == "X" then size.Z else size.X) / 2
		local slope = math.atan2(rise, half)
		local turn = if ridge == "X" then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity
		for _, side in { -1, 1 } do
			block(
				Vector3.new(math.sqrt(half * half + rise * rise), slab, if ridge == "X" then size.X else size.Z),
				CFrame.new(0, wallTop + rise / 2, 0)
					* turn
					* CFrame.new(side * half / 2, 0, 0)
					* CFrame.Angles(0, 0, -side * slope),
				colors.Roof
			)
		end
	else
		wallTop = size.Y - slab
		count -= 1
		block(Vector3.new(size.X, slab, size.Z), CFrame.new(0, size.Y - slab / 2, 0), colors.Roof)
	end
	for _, c in Wreck.chunks(id, size.X * T.Wall, wallTop - slab, size.Z * T.Wall, count) do
		-- prédio: um andar sim, um não na cor do vidro
		local glass = colors.Glass ~= nil and c.Floor % 2 == 0
		block(
			Vector3.new(c.W, c.H, c.D),
			CFrame.new(c.X, slab + c.Y, c.Z),
			if glass then colors.Glass :: Color3 else colors.Wall
		)
	end
	block(Vector3.new(size.X, slab, size.Z), CFrame.new(0, slab / 2, 0), colors.Wall)
	return blocks, middle, size.Y
end

local function placeBlock(b: Block): BasePart
	local part = takePiece()
	part.Size = b.Size
	part.CFrame = b.CFrame
	part.Color = b.Color
	if b.Role then
		dressVehicle(part, b.Role, b.Color)
	end
	part.Transparency = 0
	part.Parent = folder()
	return part
end

-- A construção racha em blocos da reserva com as cores dela: parede, telhado (duas águas nas casas) e base. O modelo
-- some no mesmo instante, atrás da poeira. Devolve quantas peças entraram.
local function startTear(
	id: number,
	model: Model,
	placement: Placement,
	root: BasePart?,
	center: Vector3,
	radius: number,
	depth: number,
	cfg: Swallow.Config,
	leavesWreck: boolean,
	tints: Tints?,
	cut: Cut?
): number
	local blocks, middle, height = split(id, model, placement, leavesWreck, tints, cut)
	if #blocks == 0 then
		return 0
	end
	model:Destroy()

	emitDust(middle, math.clamp(height, 4, 18)) -- esconde a troca do modelo pelos blocos
	local shards: { Shard } = {}
	for _, b in blocks do
		local part = placeBlock(b)
		local from = part.Position
		local opened = from + (from - middle) * T.Open
		local dx, dz = opened.X - center.X, opened.Z - center.Z
		table.insert(shards, {
			Part = part,
			From = from,
			Opened = opened,
			R0 = math.sqrt(dx * dx + dz * dz),
			A0 = math.atan2(dz, dx),
			Delay = Swallow.delay((from.Y - placement.Y) / height, math.random(), T),
			Rotation = part.CFrame.Rotation,
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * T.Spin,
			Size = b.Size,
			Fit = math.min(1, T.Fit * radius / math.max(b.Size.X, b.Size.Y, b.Size.Z)),
			Scale = 1,
		})
	end
	table.insert(tears, {
		Root = root,
		Cfg = cfg,
		Start = center,
		Center = center,
		Radius = radius,
		Depth = depth,
		Age = 0,
		Shards = shards,
	})
	return #shards
end

-- Longe do tornado ou com a skill rodando: racha nos mesmos blocos e eles caem ali mesmo, sem ir para ninguém.
-- false = sem vaga no teto de pedaços (quem chamou usa o desabamento inteiro).
local function startCrumble(
	id: number,
	model: Model,
	placement: Placement,
	leavesWreck: boolean,
	tints: Tints?,
	cut: Cut?
): boolean
	if GuiService.ReducedMotionEnabled then
		return false
	end
	local cfg = WreckConfig.Crumble
	local limit = math.floor((cfg.Max :: any)[QualityTier.current().Name] * Options.get().Effects / 100)
	local room = limit - #flying
	if room < cfg.MinPieces then
		return false
	end
	local blocks, middle, height = split(id, model, placement, leavesWreck, tints, cut, room, limit)
	if #blocks == 0 then
		return false
	end
	model:Destroy()
	for i, b in blocks do
		local part = placeBlock(b)
		local from = part.Position
		local rest = math.min(b.Size.X, b.Size.Y, b.Size.Z) / 2 -- deitado no chão
		local away = (from - middle) * Vector3.new(1, 0, 1)
		local angle = Wreck.noise(id, 10 + i) * math.pi * 2
		local push = away * cfg.SpeedPerSize + Vector3.new(math.cos(angle), 0, math.sin(angle)) * cfg.Speed
		table.insert(flying, {
			Part = part,
			Piece = {
				Vx = push.X,
				Vy = cfg.Speed * Wreck.noise(id, 40 + i),
				Vz = push.Z,
				Ox = 0,
				Oz = 0,
			},
			Origin = Vector3.new(from.X, placement.Y + rest, from.Z),
			StartY = math.max(from.Y - placement.Y - rest, 0),
			Gravity = cfg.Gravity + cfg.GravityPerHeight * height,
			Age = 0,
			Turned = 0,
			Rotation = part.CFrame.Rotation,
			Spin = Vector3.new(Wreck.noise(id, 70 + i) - 0.5, 0, Wreck.noise(id, 100 + i) - 0.5) * 2 * math.rad(
				cfg.Tilt
			),
		})
	end
	return true
end

-- Todas as peças de todas as construções destroçadas andam num BulkMoveTo só.
local moveParts: { BasePart } = {}
local moveFrames: { CFrame } = {}
local function stepTears(dt: number)
	table.clear(moveParts)
	table.clear(moveFrames)
	for i = #tears, 1, -1 do
		local tear = tears[i]
		tear.Age += dt
		local t = tear.Age / T.Seconds
		if t >= 1 then
			for _, shard in tear.Shards do
				givePiece(shard.Part)
			end
			swallowParts -= #tear.Shards
			tears[i] = tears[#tears]
			tears[#tears] = nil
		else
			if tear.Root and tear.Root.Parent ~= nil then
				tear.Center = tear.Root.Position
			end
			local crack = 1 - math.min(t / T.OpenAt, 1)
			for _, shard in tear.Shards do
				local u = Swallow.progress(t, shard.Delay)
				local dist, angle = Swallow.at(u, shard.R0, shard.A0, tear.Radius, tear.Cfg)
				-- a peça só passa a seguir o tornado depois que larga a construção
				local center = tear.Start:Lerp(tear.Center, math.min(u * 3, 1))
				local at = Vector3.new(
					center.X + math.cos(angle) * dist,
					Swallow.inside(u, shard.Opened.Y, center.Y + tear.Depth, T.Ease),
					center.Z + math.sin(angle) * dist
				) + (shard.From - shard.Opened) * crack
				local spin = shard.Spin * u
				table.insert(moveParts, shard.Part)
				table.insert(moveFrames, CFrame.new(at) * CFrame.Angles(spin.X, spin.Y, spin.Z) * shard.Rotation)
				local scale = Swallow.shardScale(u, T, shard.Fit)
				if scale ~= shard.Scale then
					shard.Scale = scale
					shard.Part.Size = shard.Size * scale
				end
			end
		end
	end
	if #moveParts > 0 then
		Workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Tenta começar a engolir; false = sem tornado perto ou acima dos tetos (quem chamou usa o desabamento).
-- suck = centro e raio do redemoinho do Maelstrom: engole para esse ponto fixo (no sentido do giro dele) em vez de ir ao tornado.
local function startSwallow(
	model: Model,
	placement: Placement,
	height: number,
	limit: number,
	suck: Suck?,
	tear: number?, -- id do objeto que entra em pedaços
	leavesWreck: boolean,
	tints: Tints?,
	cut: Cut?
): boolean
	if #swallows + #shakes + #tears + #collapses >= limit then
		return false
	end
	local root: BasePart? = nil
	local radius, depth = 0, 0
	local cfg: Swallow.Config = S
	if suck then
		radius, cfg = suck.Radius, SUCK_CFG
	else
		root, radius, depth = nearestTornado(Vector3.new(placement.X, placement.Y, placement.Z))
		if root == nil then
			return false
		end
	end
	local parts = if tear then (T.Pieces :: any)[QualityTier.current().Name] else countParts(model)
	if swallowParts + parts > QualityTier.current().SwallowParts then
		return false
	end
	local pivot = model:GetPivot()
	local center = if root then root.Position else Vector3.new((suck :: Suck).X, placement.Y, (suck :: Suck).Z)
	local dx, dz = pivot.Position.X - center.X, pivot.Position.Z - center.Z
	if tear then
		if model:FindFirstChildWhichIsA("BasePart", true) == nil then
			return false
		end
		-- objeto pequeno e redemoinho: racha na hora, sem tremer antes
		if root == nil or not leavesWreck then
			local cfgTear = if root then TEAR_CFG else cfg
			swallowParts += startTear(
				tear,
				model,
				placement,
				root,
				center,
				radius,
				depth,
				cfgTear,
				leavesWreck,
				tints,
				cut
			)
			return true
		end
		swallowParts += parts
		table.insert(shakes, {
			Model = model,
			Root = root,
			Start = pivot,
			Height = height,
			Age = 0,
			Parts = parts,
			Id = tear,
			Tear = function()
				return startTear(
					tear,
					model,
					placement,
					root,
					root.Position,
					radius,
					depth,
					TEAR_CFG,
					leavesWreck,
					tints,
					cut
				)
			end,
			Crumble = function()
				return startCrumble(tear, model, placement, leavesWreck, tints, cut)
			end,
		})
		return true
	end
	swallowParts += parts
	table.insert(swallows, {
		Model = model,
		Root = root,
		Cfg = cfg,
		Center = center,
		Radius = radius,
		R0 = math.sqrt(dx * dx + dz * dz),
		A0 = math.atan2(dz, dx),
		Y0 = pivot.Position.Y,
		Depth = depth,
		WhirlpoolHeight = if suck then height else nil,
		Rotation = pivot.Rotation,
		Parts = parts,
		Seconds = Swallow.seconds(height, S),
		Age = 0,
		Scale = 1,
	})
	return true
end

-- ===== Black Hole: construção sugada até o núcleo =====
local H = BlackHoleFxConfig.Suck

local function smooth01(x: number): number
	local k = math.clamp(x, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Quadro (CFrame), escala e distância horizontal ao núcleo da construção no progresso gp.
local function holeFrame(h: HoleSuck, gp: number): (CFrame, number, number)
	local d, a, rel, tilt, scale = HoleSwallow.pose(gp, h.D0, h.A0, h.Rel0, h.Dir, h.Tilt0, H)
	local anchor = h.Anchor0:Lerp(h.Entry.Pos, smooth01(gp))
	local pos = anchor + Vector3.new(math.cos(a) * d, rel, math.sin(a) * d)
	-- inclina a copa para o núcleo e acompanha o giro do arco
	local axis = Vector3.new(-math.sin(a), 0, math.cos(a))
	local rot = CFrame.fromAxisAngle(axis, math.rad(tilt)) * CFrame.Angles(0, -(a - h.A0) * 0.5, 0)
	return CFrame.new(pos) * rot * h.Rotation, scale, d
end

local function roleColor(h: HoleSuck, role: string): Color3
	if role == "Roof" then
		return h.Roof1
	elseif role == "Wall" then
		return h.Wall1
	elseif role == "Glass" then
		return H.Glass
	end
	return H.Dark
end

local function holeBudget(): number
	local tier = QualityTier.current()
	return math.floor((H.MaxPieces :: any)[tier.Name] * Options.get().Effects / 100)
end

-- Solta cacos novos (telha, painel, viga, lasca, vidro). Nada de cubo; tamanho limitado pelo objeto e por um teto.
local function spawnShards(h: HoleSuck, count: number, breakAt: number, speed: number, origin: CFrame)
	local rng = Random.new(h.Id * 31 + count)
	local limit = holeBudget()
	local cap = HoleSwallow.pieceCap(h.Footprint, H.PieceFootprint, H.PieceMax)
	for _ = 1, count do
		if #holeShards >= limit then
			return
		end
		local kind = H.Kinds[rng:NextInteger(1, #H.Kinds)]
		local size = Vector3.new(kind.X, kind.Y, kind.Z)
		local biggest = math.max(size.X, size.Y, size.Z)
		if biggest > cap then
			size *= cap / biggest
		end
		local part = takePiece()
		local base = roleColor(h, kind.Role)
		part.Size = size
		part.Color = base
		part.Transparency = 0
		local reach = math.max(h.Footprint * 0.4, 0.5)
		local offset = Vector3.new(
			rng:NextNumber(-reach, reach),
			rng:NextNumber(0.2, 0.9) * h.Height,
			rng:NextNumber(-reach, reach)
		)
		local rel = CFrame.new(offset)
			* CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
		part.CFrame = origin * rel
		part.Parent = folder()
		table.insert(
			holeShards,
			{ Part = part, Hole = h, Rel = rel, BreakAt = breakAt, Speed = speed, Size = size, Base = base }
		)
	end
end

local function pieceCount(): number
	return (H.Pieces :: any)[QualityTier.current().Name] or 0
end

-- Parte o modelo em telhado e parede (partes acima de RoofSplit da altura = telhado), sem copiar nada.
local function breakUp(h: HoleSuck)
	local model = h.Model :: Model
	local frame = h.Frame
	local cf, size = model:GetBoundingBox()
	local limit = cf.Position.Y - size.Y / 2 + size.Y * H.RoofSplit
	local roof, wall = Instance.new("Model"), Instance.new("Model")
	roof.Name, wall.Name = "HoleRoof" .. h.Id, "HoleWall" .. h.Id
	local nRoof, nWall = 0, 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Position.Y > limit then
				d.Parent = roof
				nRoof += 1
			else
				d.Parent = wall
				nWall += 1
			end
		end
	end
	local parent = model.Parent
	model:Destroy()
	h.Model = nil
	for _, group in { roof, wall } do
		if #group:GetChildren() > 0 then
			group.WorldPivot = frame
			group.Parent = parent
		end
	end
	h.Roof = if nRoof > 0 then roof else nil
	h.Wall = if nWall > 0 then wall else nil
	if h.Roof == nil then
		roof:Destroy()
	end
	if h.Wall == nil then
		wall:Destroy()
	end
	h.Broken = true
	spawnShards(h, pieceCount(), H.BreakAt, H.ShardSpeed, frame)
end

local function setScale(model: Model, current: number, scale: number): number
	local stepped = math.max(math.round(scale / H.ScaleStep) * H.ScaleStep, H.EndScale)
	if stepped ~= current then
		model:ScaleTo(stepped)
		return stepped
	end
	return current
end

local function endHole(h: HoleSuck)
	h.Done = true
	h.P = 1
	if h.Model then
		h.Model:Destroy()
		h.Model = nil
	end
	if h.Roof then
		h.Roof:Destroy()
		h.Roof = nil
	end
	if h.Wall then
		h.Wall:Destroy()
		h.Wall = nil
	end
	if h.Panel then
		givePiece(h.Panel)
		h.Panel = nil
	end
	swallowParts -= h.Parts
	h.Entry.InFlight = math.max(h.Entry.InFlight - 1, 0)
end

-- Tenta começar a sugar até o núcleo; false = sem lugar (quem chamou faz a queda normal sem destroço).
local function startHole(
	id: number,
	model: Model,
	placement: Placement,
	height: number,
	entry: BlackHoleTargets.Entry,
	wall: Color3
): boolean
	local tier = QualityTier.current()
	if #holes >= tier.Collapses * 3 then
		return false
	end
	local template = Templates[placement.Template]
	local footprint = if template and template.Footprint
		then math.min(template.Footprint[1], template.Footprint[2])
		else 6
	local pivot = model:GetPivot()
	local dx, dz = pivot.Position.X - entry.Pos.X, pivot.Position.Z - entry.Pos.Z
	local d0 = math.sqrt(dx * dx + dz * dz)
	local parts = countParts(model)
	local light = swallowParts + parts > tier.SwallowParts -- passou do teto de partes: fachada de 1 peça em trajetória curta
	local roofPart = model:FindFirstChild("Roof", true)
	local noiseA, noiseB = Wreck.noise(id, 3), Wreck.noise(id, 5)
	local late = entry.Ended
	-- tudo entra antes de o núcleo sumir: o tempo da construção nunca passa do que resta do buraco
	local remaining = entry.EndsAt - Workspace:GetServerTimeNow()
	if remaining < H.MinLeft then
		return false -- sem tempo: cai normal, sem ser puxada para um ponto vazio
	end
	local h: HoleSuck = {
		Id = id,
		Entry = entry,
		Age = 0,
		Delay = if late then 0 else HoleSwallow.delay(noiseA, H.Stagger),
		Seconds = math.min(
			HoleSwallow.seconds(height, d0, entry.CoreR, late, H) * (if light then 0.8 else 1),
			remaining
		),
		P = 0,
		Anchor0 = entry.Pos,
		D0 = d0,
		A0 = math.atan2(dz, dx),
		Rel0 = pivot.Position.Y - entry.Pos.Y,
		Dir = 1, -- sentido do arco: o do disco (o disco do buraco gira sempre para o mesmo lado)
		Tilt0 = HoleSwallow.tilt(noiseB, H),
		Rotation = pivot.Rotation,
		Model = if light then nil else model,
		Roof = nil,
		Wall = nil,
		RoofScale = 1,
		WallScale = 1,
		Scale = 1,
		Panel = nil,
		PanelSize = Vector3.new(math.min(footprint, 12), math.min(height * 0.7, 14), 0.4),
		Frame = pivot,
		Parts = if light then 0 else parts,
		Footprint = footprint,
		Height = height,
		Wall1 = wall,
		Roof1 = if roofPart and roofPart:IsA("BasePart")
			then roofPart.Color
			else wall:Lerp(Color3.new(0.5, 0.1, 0.1), 0.5),
		Broken = false,
		Loose = false,
		Done = false,
	}
	if light then
		model:Destroy()
		local panel = takePiece()
		panel.Size = h.PanelSize
		panel.Color = wall
		panel.Transparency = 0
		panel.CFrame = pivot * CFrame.new(0, h.PanelSize.Y / 2, 0)
		panel.Parent = folder()
		h.Panel = panel
	end
	swallowParts += h.Parts
	entry.InFlight += 1
	table.insert(holes, h)
	return true
end

local function stepHoles(dt: number)
	local camera = Workspace.CurrentCamera
	local camPos = if camera then camera.CFrame.Position else nil
	for i = #holes, 1, -1 do
		local h = holes[i]
		h.Age += dt
		local p = math.clamp((h.Age - h.Delay) / h.Seconds, 0, 1)
		if h.Entry.Ended then
			p = 1 -- o núcleo sumiu: nada continua indo para um ponto vazio
		end
		h.P = p
		if h.Age >= h.Delay and not h.Done then
			if not h.Loose then
				h.Loose = true -- uma telha se solta primeiro e sobe na direção do núcleo
				if pieceCount() > 0 and not h.Panel then
					spawnShards(h, 1, 0, H.LooseLead, h.Frame)
				end
			end
			local frame, scale, _ = holeFrame(h, p)
			local near = camPos ~= nil and (frame.Position - camPos).Magnitude < H.CameraClear
			if near then
				p = 1 -- passou perto demais da câmera: acaba na hora (nada de peça grande contra a câmera)
			elseif h.Panel then
				h.Panel.Size = h.PanelSize * scale
				h.Panel.CFrame = frame * CFrame.new(0, h.PanelSize.Y * scale / 2, 0)
			elseif not h.Broken then
				if p >= H.BreakAt then
					breakUp(h)
				else
					h.Frame = frame;
					(h.Model :: Model):PivotTo(frame)
				end
			end
			if h.Broken and not near then
				local roofP = HoleSwallow.progress(p, H.BreakAt, H.RoofSpeed)
				local wallP = HoleSwallow.progress(p, H.BreakAt, H.WallSpeed)
				if h.Roof then
					if roofP >= 1 then
						h.Roof:Destroy() -- só some ao cruzar o horizonte (o centro já está dentro da esfera preta)
						h.Roof = nil
					else
						local f, sc = holeFrame(h, roofP)
						h.RoofScale = setScale(h.Roof, h.RoofScale, sc)
						h.Roof:PivotTo(f)
					end
				end
				if h.Wall then
					local f, sc = holeFrame(h, wallP)
					h.WallScale = setScale(h.Wall, h.WallScale, sc)
					h.Wall:PivotTo(f)
				end
			end
			if p >= 1 then
				endHole(h)
			end
		end
		if h.Done then
			holes[i] = holes[#holes]
			holes[#holes] = nil
		end
	end
	for i = #holeShards, 1, -1 do
		local s = holeShards[i]
		local h = s.Hole
		local gp = HoleSwallow.progress(h.P, s.BreakAt, s.Speed)
		local alive = not h.Done and gp < 1 and s.Part.Parent ~= nil
		if alive then
			local frame, scale = holeFrame(h, gp)
			local pos = (frame * s.Rel).Position
			if camPos and (pos - camPos).Magnitude < H.CameraClear then
				alive = false
			else
				s.Part.Size = s.Size * scale
				s.Part.CFrame = frame * s.Rel
				-- a luz violeta chega nas bordas ao chegar perto do núcleo
				s.Part.Color = s.Base:Lerp(H.Violet, smooth01((gp - H.VioletFrom) / (1 - H.VioletFrom)))
			end
		end
		if not alive then
			givePiece(s.Part)
			holeShards[i] = holeShards[#holeShards]
			holeShards[#holeShards] = nil
		end
	end
end

local function finishCollapse(c: Collapse)
	c.Model:Destroy()
	LodManager.reveal(c.Id)
end

-- A skill de `root` começou: o que já estava a caminho dele para. Construção tremendo desaba onde está; pedaço no ar some.
local function dropIncoming(root: BasePart)
	for i = #shakes, 1, -1 do
		local s = shakes[i]
		if s.Root == root then
			shakes[i] = shakes[#shakes]
			shakes[#shakes] = nil
			swallowParts -= s.Parts
			if s.Model.Parent ~= nil and not s.Crumble() then
				local pivot = s.Model:GetPivot()
				table.insert(collapses, {
					Model = s.Model,
					Id = s.Id,
					Start = pivot,
					Base = CFrame.new(pivot.Position),
					Axis = Vector3.xAxis,
					Height = s.Height,
					Age = 0,
					Seconds = C.Seconds,
					MaxTilt = C.MaxTilt,
					Sink = C.Sink,
				})
			end
		end
	end
	for i = #tears, 1, -1 do
		local tear = tears[i]
		if tear.Root == root then
			for _, shard in tear.Shards do
				givePiece(shard.Part)
			end
			swallowParts -= #tear.Shards
			tears[i] = tears[#tears]
			tears[#tears] = nil
		end
	end
	for i = #swallows, 1, -1 do
		local s = swallows[i]
		if s.Root == root then
			s.Model:Destroy()
			swallowParts -= s.Parts
			swallows[i] = swallows[#swallows]
			swallows[#swallows] = nil
		end
	end
	for i = #drags, 1, -1 do
		if drags[i].Root == root then
			givePiece(drags[i].Part)
			drags[i] = drags[#drags]
			drags[#drags] = nil
		end
	end
end

local function step(dt: number)
	if #shakes + #tears + #swallows + #drags > 0 then
		for _, player in Tornadoes.list() do
			local root = Tornadoes.root(player)
			if root and Tornadoes.skilling(player) then
				dropIncoming(root)
			end
		end
	end
	if #holes > 0 or #holeShards > 0 then
		stepHoles(dt)
	end
	for i = #shakes, 1, -1 do
		local s = shakes[i]
		s.Age += dt
		if s.Age < T.Shake.Seconds + T.Lift.Seconds and s.Model.Parent ~= nil then
			local x, z, tilt = Swallow.shake(math.min(s.Age, T.Shake.Seconds), s.Height, T.Shake)
			local rise, reach, lean = Swallow.lift(s.Age - T.Shake.Seconds, s.Height, T.Lift)
			local to = (s.Root.Position - s.Start.Position) * Vector3.new(1, 0, 1)
			local ux, uz = Wreck.fallAxis(to.X, to.Z)
			local fall = if ux and uz
				then CFrame.fromAxisAngle(Vector3.new(ux, 0, uz), math.rad(lean))
				else CFrame.identity
			s.Model:PivotTo(
				CFrame.new(s.Start.Position + to * reach + Vector3.new(x, rise, z))
					* fall
					* s.Start.Rotation
					* CFrame.Angles(0, 0, math.rad(tilt))
			)
		else
			shakes[i] = shakes[#shakes]
			shakes[#shakes] = nil
			swallowParts -= s.Parts
			if s.Model.Parent ~= nil then
				swallowParts += s.Tear()
			end
		end
	end
	if #tears > 0 then
		stepTears(dt)
	end
	for i = #swallows, 1, -1 do
		local s = swallows[i]
		s.Age += dt
		local t = s.Age / s.Seconds
		if t >= 1 or s.Model.Parent == nil then
			s.Model:Destroy()
			swallowParts -= s.Parts
			swallows[i] = swallows[#swallows]
			swallows[#swallows] = nil
		else
			if s.Root and s.Root.Parent ~= nil then
				s.Center = s.Root.Position
			end
			local dist, angle, rise, scale, spin = Swallow.at(t, s.R0, s.A0, s.Radius, s.Cfg)
			if s.Root then
				rise = Swallow.inside(t, s.Y0, s.Center.Y + s.Depth) - s.Y0
			end
			-- ScaleTo em todas as partes é a parte cara: só troca de tamanho a cada degrau
			local stepped = math.max(math.round(scale / S.ScaleStep) * S.ScaleStep, S.EndScale)
			if stepped ~= s.Scale then
				s.Scale = stepped
				s.Model:ScaleTo(stepped)
			end
			local tilt = CFrame.identity
			if s.WhirlpoolHeight then
				local dip, bank
				rise, dip, bank = WhirlpoolMotion.sinking(t, s.Radius, s.WhirlpoolHeight, WhirlpoolConfig.Suck)
				-- Inclina para dentro e acompanha a curva, sem alterar a trajetória das outras formas.
				tilt = CFrame.fromAxisAngle(Vector3.new(-math.sin(angle), 0, math.cos(angle)), dip)
					* CFrame.fromAxisAngle(Vector3.new(math.cos(angle), 0, math.sin(angle)), bank * s.Cfg.Direction)
			end
			s.Model:PivotTo(
				CFrame.new(s.Center.X + math.cos(angle) * dist, s.Y0 + rise, s.Center.Z + math.sin(angle) * dist)
					* tilt
					* CFrame.Angles(0, -spin, 0)
					* s.Rotation
			)
		end
	end
	for i = #collapses, 1, -1 do
		local c = collapses[i]
		c.Age += dt
		local t = c.Age / c.Seconds
		if t >= 1 then
			finishCollapse(c)
			collapses[i] = collapses[#collapses]
			collapses[#collapses] = nil
		else
			local sink, tilt = Wreck.collapse(t, c.Height, c.MaxTilt, c.Sink)
			local offset = CFrame.new(0, -sink, 0) * CFrame.fromAxisAngle(c.Axis, math.rad(tilt))
			c.Model:PivotTo(c.Base * offset * c.Base:Inverse() * c.Start)
		end
	end
	-- entulho puxado e pedaços caindo andam num BulkMoveTo só
	table.clear(moveParts)
	table.clear(moveFrames)
	for i = #drags, 1, -1 do
		local d = drags[i]
		d.Age += dt
		local t = math.clamp((d.Age - d.Delay) / D.Seconds, 0, 1)
		if t >= 1 then
			givePiece(d.Part)
			drags[i] = drags[#drags]
			drags[#drags] = nil
			continue
		end
		if d.Root.Parent then
			d.To = d.Root.Position
		end
		-- acelera até o meio do funil, com uma curva para o lado
		local way = d.To - d.From
		local side = Vector3.new(-way.Z, 0, way.X) * d.Bend * math.sin(math.pi * t) * (1 - t)
		local at = d.From
			+ Vector3.new(way.X, 0, way.Z) * t * t
			+ side
			+ Vector3.yAxis * (Swallow.inside(t, d.From.Y, d.To.Y + d.Depth) - d.From.Y)
		table.insert(moveParts, d.Part)
		table.insert(moveFrames, CFrame.new(at) * CFrame.Angles(t * 9, t * 7 * d.Bend, 0))
		d.Part.Size = d.Shape * d.Size * (1 - 0.7 * t * t)
	end
	local seconds = WreckConfig.Crumble.Seconds
	for i = #flying, 1, -1 do
		local f = flying[i]
		f.Age += dt
		local x, y, z, landed = Wreck.piece(f.Piece, f.Age, f.Gravity, f.StartY)
		if not landed then
			f.Turned = f.Age
		end
		local spin = f.Spin * f.Turned
		local fade = (f.Age - seconds * 0.6) / (seconds * 0.4)
		if fade > 0 then
			f.Part.Transparency = math.min(fade, 1)
		end
		if f.Age >= seconds then
			givePiece(f.Part)
			flying[i] = flying[#flying]
			flying[#flying] = nil
		else
			table.insert(moveParts, f.Part)
			table.insert(
				moveFrames,
				CFrame.new(f.Origin + Vector3.new(x, y, z)) * CFrame.Angles(spin.X, 0, spin.Z) * f.Rotation
			)
		end
	end
	if #moveParts > 0 then
		Workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- A construção `id` caiu. model = o modelo vivo (pode estar escondido pelo LOD); animate = veio de um golpe
-- agora (false na entrada/snapshot: troca direto). height = altura do modelo (Info.Height).
-- leavesWreck = false: objetos que não contam no progresso (carros, árvores, postes) só somem.
function WreckPresenter.destroy(
	id: number,
	model: Model,
	placement: Placement,
	height: number,
	animate: boolean,
	leavesWreck: boolean,
	suck: Suck?, -- caiu na zona do Maelstrom: sugado para o centro dela, sem pilha de blocos nem peças voando
	hole: BlackHoleTargets.Entry?, -- derrubada por um Black Hole (confirmado pelo servidor): vai até o núcleo dele
	tints: Tints?, -- cores dos pedaços (a malha leve é uma peça só, com textura)
	falls: boolean?, -- derrubada por skill (30/12): os pedaços caem no lugar, sem ir para o tornado
	cut: Cut? -- o objeto em pedaços com a cor de cada parte
)
	if animate and not falls then
		falls = select(4, nearestTornado(Vector3.new(placement.X, placement.Y, placement.Z)))
	end
	local noDebris = suck ~= nil or hole ~= nil
	local first = if animate and tints == nil and cut then cut(1)[1] else nil
	local color = if tints then tints.Wall elseif first then first.Color else wallColor(model)
	local pile = nil
	if leavesWreck and not noDebris then
		pile = buildWreck(id, placement, color)
	end
	local band = LodManager.band(id)
	local tier = QualityTier.current()
	local visible = model.Parent ~= nil and band ~= "Far"
	-- redemoinho: sem a sucção no movimento reduzido (cai simples, sem destroço); Low já tem tetos menores no Tier
	local simple = suck ~= nil and GuiService.ReducedMotionEnabled
	if hole and animate and visible and not GuiService.ReducedMotionEnabled then
		-- Black Hole: do lote até o núcleo, em arco; o lote fica limpo até o respawn (sem pilha, poeira nem peças padrão)
		if startHole(id, model, placement, height, hole, color) then
			LodManager.markDead(id, nil, true)
			return
		end
	end
	local landmark = WreckConfig.Landmarks.Templates[placement.Template] == true
	local swallowed = false
	if animate and visible and not simple and not hole and not landmark and (suck or not falls) then
		local tear = if GuiService.ReducedMotionEnabled then nil else id
		swallowed = startSwallow(model, placement, height, tier.Collapses, suck, tear, leavesWreck, tints, cut)
	end
	if swallowed or (animate and visible and startCrumble(id, model, placement, leavesWreck, tints, cut)) then
		-- o objeto já saiu do lote: o destroço aparece já
		LodManager.markDead(id, pile, true)
		if tier.Dust then
			emitDust(Vector3.new(placement.X, placement.Y + 1, placement.Z), math.clamp(height, 4, 30))
		end
	elseif animate and visible and #collapses < tier.Collapses then
		LodManager.markDead(id, pile, false)
		local base = CFrame.new(placement.X, placement.Y, placement.Z)
		local a = Wreck.noise(id, 7) * math.pi * 2
		local axis = Vector3.new(math.cos(a), 0, math.sin(a))
		local L = WreckConfig.Landmarks
		if landmark then
			-- tomba para longe do tornado mais perto; sem nenhum, o lado sorteado pelo id
			local root = nearestTornado(Vector3.new(placement.X, placement.Y, placement.Z))
			local dx, dz = math.cos(a), math.sin(a)
			if root then
				dx, dz = placement.X - root.Position.X, placement.Z - root.Position.Z
			end
			local ax, az = Wreck.fallAxis(dx, dz)
			if ax and az then
				axis = Vector3.new(ax, 0, az)
			end
		end
		table.insert(collapses, {
			Model = model,
			Id = id,
			Start = model:GetPivot(),
			Base = base,
			Axis = axis,
			Height = height,
			Age = 0,
			Seconds = if landmark then L.Seconds else C.Seconds,
			MaxTilt = if landmark then L.MaxTilt else C.MaxTilt,
			Sink = if landmark then L.Sink else C.Sink,
		})
		if tier.Dust then
			emitDust(Vector3.new(placement.X, placement.Y + 1, placement.Z), math.clamp(height, 4, 30))
		end
	else
		LodManager.markDead(id, pile, true)
		model:Destroy()
	end
end

-- PULL de `root`: solta pedaços das construções no círculo (from = ponto da parede mais perto, model = de onde sai a cor)
-- e, por D.Hold segundos, o que cair até `reach` studs é arrastado para dentro em vez de desabar no lugar.
function WreckPresenter.pull(
	root: BasePart,
	reach: number,
	sources: { { From: Vector3, Height: number, Model: Model?, Template: string } }
)
	for old, pull in pulls do
		if os.clock() >= pull.Until or old.Parent == nil then
			pulls[old] = nil
		end
	end
	-- o centro da construção fica mais longe que a parede que o círculo tocou: folga de 30%
	pulls[root] = { Reach = reach * 1.3, Until = os.clock() + D.Hold }
	if GuiService.ReducedMotionEnabled then
		return
	end
	local _, _, depth, skill = nearestTornado(root.Position) -- quem puxa está em cima do próprio centro
	if skill then
		return
	end
	local limit = math.floor(QualityTier.current().FlyingPieces * Options.get().Effects / 100)
	for _, source in sources do
		local vehicle = WreckConfig.Vehicles[source.Template]
		local color = if vehicle then bodyColor(source.Model) else wallColor(source.Model)
		for _ = 1, D.PerTarget do
			if #drags >= limit then
				return
			end
			local part = takePiece()
			part.Transparency = 0
			local size, shape =
				math.clamp(reach * D.Size * (0.5 + math.random() * 0.5) * 0.4, 0.8, 8), Vector3.new(1, 0.7, 1)
			if vehicle then
				local info = vehicle[math.random(3, #vehicle)] -- 1 e 2 são a carcaça: fica no lugar
				size, shape = 1, Vector3.new(table.unpack(info.Size))
				dressVehicle(part, info.Role, color)
			else
				part.Color = if math.random() < 0.6 then color else CONCRETE
			end
			local from = source.From + Vector3.new(0, math.random() * math.min(source.Height, reach * 0.4), 0)
			part.Size = shape * size
			part.CFrame = CFrame.new(from)
			part.Parent = folder()
			table.insert(drags, {
				Part = part,
				Root = root,
				From = from,
				To = root.Position,
				Depth = depth,
				Age = 0,
				Delay = math.random() * 0.12,
				Size = size,
				Shape = shape,
				Bend = math.random() - 0.5,
			})
		end
	end
end

-- Para medição: o que está animando agora.
function WreckPresenter.stats(): { [string]: number }
	return {
		Collapses = #collapses,
		Swallows = #swallows,
		Shakes = #shakes,
		Tears = #tears,
		Holes = #holes,
		HoleShards = #holeShards,
		SwallowParts = swallowParts,
		Flying = #flying,
		Drags = #drags,
		Pool = #piecePool,
	}
end

function WreckPresenter.init()
	RunService.Heartbeat:Connect(function(dt)
		if
			#collapses > 0
			or #flying > 0
			or #drags > 0
			or #swallows > 0
			or #shakes > 0
			or #tears > 0
			or #holes > 0
			or #holeShards > 0
		then
			step(dt)
		end
	end)
end

return WreckPresenter
