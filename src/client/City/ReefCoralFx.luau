--!strict
-- Coral do Coral Crush (skill do Reefbreaker): recife low-poly que brota do chão à frente do tornado.
-- Rochas roxas emergem primeiro, o tronco brota e os galhos em "Y" crescem do tronco para as pontas (cada pedaço
-- com um "back" leve), depois aparecem estrela-do-mar, cracas, tubos e corais de disco. No fim afunda e some.
-- Só Parts (sem malha), só aparência: dano e zona vêm de Logic/Skills. Números em Config/ReefCoralFxConfig.
-- SkillFx usa quando a skill tem Fx = "ReefCoral"; sem isso fica o visual antigo (Look "Reef" em SkillLooks).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.ReefCoralFxConfig)
local ReefCoral = require(Shared.Logic.ReefCoral)
local Options = require(script.Parent.Parent.Options)

local ReefCoralFx = {}

type Branch = { Part: Part, Node: number, Coral: number }
type Rock = { Part: Part, Turn: Part, Cap: Part?, Index: number }
type Detail = { Part: BasePart, Kind: string, Index: number, Arm: number?, Order: number }

export type State = {
	Folder: Folder,
	Branches: { Branch },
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

function ReefCoralFx.new(parent: Instance): State
	local folder = Instance.new("Folder")
	folder.Name = "ReefCoral"
	local low = Options.fxScale() < Config.LowFx
	local state: State = { Folder = folder, Branches = {}, Rocks = {}, Details = {}, Corals = {}, Radius = 1 }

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
function ReefCoralFx.update(state: State, center: Vector3, radius: number, t: number, dx: number, dz: number)
	local aim = Vector3.new(dx, 0, dz)
	-- -Z local = direção do Q, então a frente (+Z) olha para quem soltou
	local frame = if aim.Magnitude > 0.01 then CFrame.lookAt(center, center + aim) else CFrame.new(center)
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

return ReefCoralFx
