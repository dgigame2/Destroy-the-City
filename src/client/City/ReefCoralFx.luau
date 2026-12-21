--!strict
-- Coral do Coral Crush (skill do Reefbreaker): recife low-poly que brota do chão à frente do tornado.
-- Rochas roxas emergem primeiro, o tronco brota e os galhos em "Y" crescem do tronco para as pontas (cada pedaço
-- com um "back" leve), depois aparecem estrela-do-mar, cracas, tubos e corais de disco. No fim afunda e some.
-- Só Parts (sem malha), só aparência: dano e zona vêm de Logic/Skills. Números em Config/ReefCoralFxConfig.
-- SkillFx usa quando a skill tem Fx = "ReefCoral"; sem isso fica o visual antigo (Look "Reef" em SkillLooks).

local GuiService = game:GetService("GuiService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.ReefCoralFxConfig)
local ReefCoral = require(Shared.Logic.ReefCoral)
local Options = require(script.Parent.Parent.Options)
local DebrisFx = require(script.Parent.SkillDebrisFx)

local ReefCoralFx = {}

type Branch = { Part: Part, Node: number, Coral: number }
type Rock = { Part: Part, Turn: Part, Cap: Part?, Index: number }
type Detail = { Part: BasePart, Kind: string, Index: number, Arm: number?, Order: number }

type Fault = { Crack: Part, Slab: Part, Angle: number, Turn: number }
export type Floor = { Folder: Folder, Faults: { Fault } }

export type State = {
	Folder: Folder,
	Branches: { Branch },
	Floor: Floor,
	Rocks: { Rock },
	Details: { Detail },
	Corals: { any },
	Radius: number,
}

local TREE = Config.Tree
local STARTS, DEPTHS = ReefCoral.schedule(TREE, Config.Trunk0, Config.SegmentTime, Config.ChildAt)
local HAS_CHILD: { [number]: boolean } = {}
for _, node in TREE do
	if node.Parent > 0 then
		HAS_CHILD[node.Parent] = true
	end
end

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function vec(c: { number }): Vector3
	return Vector3.new(c[1], c[2], c[3])
end

local C = Config.Colors
local BASE, MID, TIP = rgb(C.Base), rgb(C.Mid), rgb(C.Tip)

-- cor do galho: escuro no tronco, claro nas pontas
local function branchColor(node: number): Color3
	if not HAS_CHILD[node] then
		return TIP
	end
	local d = DEPTHS[node]
	if d == 0 then
		return BASE
	elseif d == 1 then
		return BASE:Lerp(MID, 0.6)
	end
	return MID:Lerp(TIP, 0.35)
end

local function part(folder: Folder, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Size = Vector3.one * 0.05
	p.Transparency = 1
	if shape then
		p.Shape = shape
	end
	p.Parent = folder
	return p
end

function ReefCoralFx.newFloor(parent: Instance, low: boolean): Floor
	local folder = Instance.new("Folder")
	folder.Name = "CoralBrokenFloor"
	folder.Parent = parent
	local cfg = Config.Floor
	local count = if low then cfg.LowCount else cfg.Count
	local faults: { Fault } = {}
	for i = 1, count do
		local turn = if i % 2 == 0 then -1 else 1
		table.insert(faults, {
			Crack = part(folder, Color3.fromRGB(53, 37, 65)),
			Slab = part(folder, if turn < 0 then Color3.fromRGB(87, 91, 105) else Color3.fromRGB(113, 107, 117)),
			Angle = ((i - 1) * 2 * math.pi / count) + turn * 0.14,
			Turn = turn,
		})
	end
	return { Folder = folder, Faults = faults }
end

-- Superfície cosmética: pedaços se inclinam ao redor da origem real, sem colisão nem alteração de Terrain.
function ReefCoralFx.updateFloor(floor: Floor, frame: CFrame, radius: number, t: number, duration: number)
	local cfg = Config.Floor
	local reduced = GuiService.ReducedMotionEnabled
	local close = math.clamp((t - (duration - cfg.EndTime)) / cfg.EndTime, 0, 1)
	for i, fault in floor.Faults do
		local rise = math.clamp((t - (i - 1) * 0.011) / cfg.LiftTime, 0, 1)
		local lift = (1 - (1 - rise) ^ 2) * (1 - close * close)
		local reach = radius * (0.47 + (i % 3) * 0.07)
		local cf = frame * CFrame.Angles(0, fault.Angle, 0)
		local crackLength = reach * math.max(0.07, rise)
		fault.Crack.Size = Vector3.new(radius * 0.021, 0.08, crackLength)
		fault.Crack.CFrame = cf * CFrame.new(0, 0.07, -crackLength * 0.59) * CFrame.Angles(0, 0.1 * fault.Turn, 0)
		fault.Crack.Transparency = if rise > 0 then 0.12 + 0.68 * close else 1
		local sz = Vector3.new(radius * (0.16 + (i % 3) * 0.07), math.max(0.08, radius * 0.036), radius * 0.18)
		fault.Slab.Size = sz
		fault.Slab.CFrame = cf
			* CFrame.new(sz.X * 0.55, if reduced then 0.1 else sz.Y * 0.5 + radius * 0.04 * lift, -reach * 0.72)
			* CFrame.Angles(
				if reduced then 0 else 0.32 * lift,
				fault.Turn * 0.46,
				if reduced then 0 else fault.Turn * 0.2 * lift
			)
		fault.Slab.Transparency = if rise > 0 then 0.18 + 0.72 * close else 1
	end
end

function ReefCoralFx.releaseFloor(floor: Floor)
	local time = Config.Impact.Lifetime
	for _, fault in floor.Faults do
		for _, p in { fault.Slab, fault.Crack } do
			TweenService:Create(p, TweenInfo.new(time), { Transparency = 1 }):Play()
		end
	end
	Debris:AddItem(floor.Folder, time)
end

function ReefCoralFx.new(parent: Instance): State
	local folder = Instance.new("Folder")
	folder.Name = "ReefCoral"
	local low = Options.fxScale() < Config.LowFx
	local state: State = {
		Folder = folder,
		Floor = ReefCoralFx.newFloor(folder, low),
		Branches = {},
		Rocks = {},
		Details = {},
		Corals = {},
		Radius = 1,
	}

	for _, coral in Config.Corals do
		if low and coral.Optional then
			continue
		end
		table.insert(state.Corals, coral)
		for ni, node in TREE do
			if node.Side and not coral.Full then
				continue
			end
			table.insert(state.Branches, { Part = part(folder, branchColor(ni)), Node = ni, Coral = #state.Corals })
		end
	end

	local rockColor, rockDark = rgb(C.Rock), rgb(C.RockDark)
	for i, rock in Config.Rocks do
		local color = if i % 2 == 0 then rockDark else rockColor
		local main = part(folder, color)
		local turn = part(folder, color:Lerp(Color3.new(0, 0, 0), 0.08))
		local cap = if rock.Cap then part(folder, rockColor:Lerp(Color3.new(1, 1, 1), 0.1)) else nil
		table.insert(state.Rocks, { Part = main, Turn = turn, Cap = cap, Index = i })
	end

	if not low then
		local order = 0
		local function add(p: BasePart, kind: string, index: number, arm: number?)
			table.insert(state.Details, { Part = p, Kind = kind, Index = index, Arm = arm, Order = order })
		end
		for arm = 0, 4 do
			add(part(folder, rgb(C.Star)), "Star", 1, arm)
		end
		add(part(folder, rgb(C.Star)), "StarCore", 1)
		order += 1
		for i in Config.Barnacles do
			add(part(folder, rgb(C.Barnacle), Enum.PartType.Cylinder), "Barnacle", i)
			order += 1
		end
		for i in Config.Tubes do
			add(part(folder, rgb(C.Tube), Enum.PartType.Cylinder), "Tube", i)
			add(part(folder, rgb(C.TubeInside), Enum.PartType.Cylinder), "TubeHole", i)
			order += 1
		end
		for i in Config.Discs do
			add(part(folder, rgb(C.Disc)), "Stem", i)
			add(part(folder, rgb(C.Disc), Enum.PartType.Cylinder), "Disc", i)
			order += 1
		end
	end

	folder.Parent = parent
	return state
end

local HIDDEN = CFrame.new(0, -1e4, 0)

local function show(p: BasePart, g: number): boolean
	if g <= 0 then
		p.Transparency = 1
		p.CFrame = HIDDEN
		return false
	end
	p.Transparency = 0
	return true
end

-- Y do pedaço ao longo de `dir`, com uma aresta virada para a câmera (cara de facetado)
local function along(mid: Vector3, dir: Vector3, up: Vector3): CFrame
	return CFrame.lookAt(mid, mid + dir, up) * CFrame.Angles(-math.pi / 2, math.pi / 4, 0)
end

-- `center` = chão no meio da zona, `radius` = raio da zona, `t` = segundos desde o início, (dx, dz) = direção do Q.
function ReefCoralFx.update(
	state: State,
	center: Vector3,
	radius: number,
	t: number,
	dx: number,
	dz: number,
	duration: number
)
	local aim = Vector3.new(dx, 0, dz)
	-- -Z local = direção do Q, então a frente (+Z) olha para quem soltou
	local frame = if aim.Magnitude > 0.01 then CFrame.lookAt(center, center + aim) else CFrame.new(center)
	ReefCoralFx.updateFloor(state.Floor, frame, radius, t, duration)
	t -= Config.Floor.Delay
	local R = radius
	state.Radius = radius
	local over = Config.Overshoot

	-- corais: cada galho nasce na ponta (ou no meio, At) do pai, com o tamanho atual dele
	local tips: { [number]: { [number]: { Vector3 } } } = {}
	for _, b in state.Branches do
		local coral = state.Corals[b.Coral]
		local node = TREE[b.Node]
		local base = frame * CFrame.new(vec(coral.At) * R) * CFrame.Angles(0, coral.Yaw, 0)
		local H = coral.Scale * R
		local g = ReefCoral.grow(t, coral.Delay + STARTS[b.Node], Config.SegmentTime, over)
		local d = node.Dir
		local dir = base:VectorToWorldSpace(Vector3.new(if coral.Mirror then -d[1] else d[1], d[2], d[3]).Unit)
		local p0 = base.Position
		local mine = tips[b.Coral] or {}
		tips[b.Coral] = mine
		if node.Parent > 0 then
			local parent = mine[node.Parent]
			if parent then
				p0 = parent[1] + parent[2] * (parent[3].X * (node.At or 1))
			end
		end
		local len = node.Len * H * g
		mine[b.Node] = { p0, dir, Vector3.new(len, 0, 0) }
		if show(b.Part, g) then
			local th = node.Thick * H * (0.35 + 0.65 * math.min(g, 1))
			b.Part.Size = Vector3.new(th, len + th, th) -- passa meia espessura de cada lado: sem buraco na junta
			b.Part.CFrame = along(p0 + dir * (len / 2), dir, base.LookVector)
		end
	end

	-- rochas: sobem de dentro do chão
	for _, r in state.Rocks do
		local def = Config.Rocks[r.Index]
		local g = ReefCoral.grow(t, Config.Rocks0 + (r.Index - 1) * Config.RockStagger, Config.RockTime, over)
		local size = vec(def.Size) * R * (0.6 + 0.4 * g)
		local rot = vec(def.Rot)
		local at = vec(def.At) * R
		local y = size.Y * 0.4 - (1 - math.min(g, 1)) * size.Y * 1.1
		local cf = frame * CFrame.new(at.X, y, at.Z) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
		if show(r.Part, g) then
			r.Part.Size = size
			r.Part.CFrame = cf
		end
		-- mesmo bloco girado 45° e mais baixo: as quinas somem e a pedra fica facetada (planta de octógono)
		if show(r.Turn, g) then
			r.Turn.Size = Vector3.new(size.X * 0.86, size.Y * 0.82, size.Z * 0.86)
			r.Turn.CFrame = cf * CFrame.new(0, -size.Y * 0.06, 0) * CFrame.Angles(0, math.pi / 4, 0)
		end
		local cap = r.Cap
		if cap and show(cap, g) then
			cap.Size = Vector3.new(size.X * 0.6, size.Y * 0.4, size.Z * 0.6)
			cap.CFrame = cf
				* CFrame.new(size.X * 0.08, size.Y * 0.42, 0)
				* CFrame.Angles(math.rad(10), math.pi / 4, math.rad(-8))
		end
	end

	-- detalhes: estouram no lugar depois do coral
	for _, dt in state.Details do
		local g = ReefCoral.grow(t, Config.Details0 + dt.Order * Config.DetailStagger, Config.DetailTime, over)
		local p = dt.Part
		if not show(p, g) then
			continue
		end
		local kind = dt.Kind
		if kind == "Star" or kind == "StarCore" then
			local s = Config.Star
			local sz = s.Size * R * g
			local cf = frame * CFrame.new(vec(s.At) * R) * CFrame.Angles(math.rad(s.Tilt), 0, 0)
			if kind == "StarCore" then
				p.Size = Vector3.new(sz * 0.5, sz * 0.18, sz * 0.5)
				p.CFrame = cf * CFrame.Angles(0, math.pi / 4, 0)
			else
				local arm = dt.Arm or 0
				p.Size = Vector3.new(sz * 0.28, sz * 0.14, sz)
				p.CFrame = cf * CFrame.Angles(0, arm * math.pi * 2 / 5, 0) * CFrame.new(0, 0, -sz * 0.5)
			end
		elseif kind == "Barnacle" then
			local s = Config.BarnacleSize * R * g
			p.Size = Vector3.new(s * 0.8, s * 2, s * 2)
			p.CFrame = frame * CFrame.new(vec(Config.Barnacles[dt.Index]) * R) * CFrame.Angles(0, math.pi / 2, 0)
		elseif kind == "Tube" or kind == "TubeHole" then
			local tube = Config.Tubes[dt.Index]
			local h = tube.H * R * g
			local w = Config.TubeWidth * R * 2 * math.min(g, 1)
			local base = frame * CFrame.new(vec(tube.At) * R)
			if kind == "Tube" then
				p.Size = Vector3.new(h, w, w)
				p.CFrame = base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
			else
				p.Size = Vector3.new(w * 0.1, w * 0.62, w * 0.62)
				p.CFrame = base * CFrame.new(0, h + w * 0.02, 0) * CFrame.Angles(0, 0, math.pi / 2)
			end
		else
			local disc = Config.Discs[dt.Index]
			local top = vec(disc.At) * R
			local h = top.Y * g
			local foot = frame * CFrame.new(top.X, 0, top.Z)
			if kind == "Stem" then
				local w = disc.R * R * 0.35
				p.Size = Vector3.new(w, math.max(h, 0.05), w)
				p.CFrame = foot * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, math.pi / 4, 0)
			else
				local d = disc.R * R * 2 * g
				p.Size = Vector3.new(disc.R * R * 0.22, d, d)
				p.CFrame = foot * CFrame.new(0, h, 0) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
	end
end

-- afunda um pouco e some; a pasta sai com o Debris
function ReefCoralFx.destroy(state: State)
	local folder = state.Folder
	if folder.Parent == nil then
		return
	end
	ReefCoralFx.releaseFloor(state.Floor)
	local depth = state.Radius * Config.SinkDepth
	local info = TweenInfo.new(Config.SinkTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, p in folder:GetChildren() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			TweenService:Create(p, info, {
				CFrame = p.CFrame - Vector3.new(0, depth, 0),
				Transparency = 1,
			}):Play()
		end
	end
	Debris:AddItem(folder, Config.SinkTime + 0.1)
end

-- A ruptura reaproveita a cor e o perfil do galho, antes da poeira do solo.
function ReefCoralFx.impact(parent: Instance, center: Vector3, radius: number)
	local cfg = Config.Impact
	local low = Options.fxScale() < Config.LowFx
	local reduced = GuiService.ReducedMotionEnabled
	local front = Instance.new("Folder")
	front.Name = "CoralBreakFront"
	front.Parent = parent
	local count = if low then cfg.LowSegments else cfg.RippleSegments
	local arc = 2 * math.pi / count
	for i = 1, count do
		local frame = CFrame.new(center) * CFrame.Angles(0, (i - 1) * arc + math.sin(i * 2.3) * arc * 0.11, 0)
		local reach = radius * (0.86 + (i % 4) * 0.045)
		local width = (0.62 + (i % 3) * 0.11) * arc * reach
		local lip = part(front, Color3.fromRGB(213, 249, 240))
		lip.Size = Vector3.new(width * 0.34, 0.21, radius * 0.022)
		lip.CFrame = frame * CFrame.new(0, math.min(1.5, radius * 0.022), -reach * (if reduced then 0.84 else 0.29))
		lip.Transparency = 0.17
		local water = part(front, Color3.fromRGB(45, 163, 181))
		water.Size = Vector3.new(width * 0.34, 0.13, radius * 0.083)
		water.CFrame = lip.CFrame * CFrame.new(0, -lip.Position.Y + center.Y + 0.1, radius * 0.05)
		water.Transparency = 0.49
		local seconds = cfg.RippleTime * (0.88 + (i % 3) * 0.07)
		for _, segment in { lip, water } do
			local endAt = frame
				* CFrame.new(
					0,
					if segment == lip then 0.23 else 0.10,
					-(if segment == lip then reach else reach - radius * 0.07)
				)
			TweenService:Create(segment, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = endAt,
				Size = Vector3.new(width, segment.Size.Y, segment.Size.Z),
				Transparency = 1,
			}):Play()
		end
	end
	Debris:AddItem(front, cfg.RippleTime)
	DebrisFx.burst(parent, center, radius * 0.68, "Coral", if low then cfg.LowKitCount else cfg.KitCount)
	for i = 1, if low then 2 else 3 do
		local a = i * math.pi * 2 / 3
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local shard = Instance.new("WedgePart")
		shard.Anchored, shard.CanCollide, shard.CanQuery, shard.CanTouch, shard.CastShadow =
			true, false, false, false, false
		shard.Material = Enum.Material.SmoothPlastic
		shard.Color = if i == 1 then TIP else MID
		local size = math.max(0.1, radius * cfg.Size)
		shard.Size = Vector3.new(size * 0.52, size, size * 0.58)
		local start = center + Vector3.new(0, radius * cfg.Height, 0) + dir * (size * 0.4)
		shard.CFrame = CFrame.lookAt(start, start + dir) * CFrame.Angles(0, 0, a)
		shard.Parent = parent
		TweenService
			:Create(shard, TweenInfo.new(cfg.Lifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = if reduced
					then shard.CFrame
					else shard.CFrame + (dir * cfg.Spread + Vector3.yAxis * 0.2) * radius,
				Transparency = 1,
			})
			:Play()
		Debris:AddItem(shard, cfg.Lifetime)
	end
end

return ReefCoralFx
