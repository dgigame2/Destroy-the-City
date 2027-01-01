--!strict
-- Preenchimento do alcance de um ataque no chão (círculo ou cone), igual para todos: forte na borda, quase nada perto
-- do tornado. Um leque de Beams numa peça só, com as pontas em cima do arco: encosta na borda (SkillRangeOutline) sem
-- vão. Só desenho; o alcance vem de quem chama. Números em PvpConfig.AreaLook.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local C = require(Shared.Config.PvpConfig).AreaLook
local SpatialGrid = require(Shared.Logic.SpatialGrid)
local QualityTier = require(script.Parent.QualityTier)

local AreaFill = {}

export type State = {
	Part: Part,
	Beams: { Beam },
	Ends: { { Out: Vector3, At: Attachment } },
	Step: number, -- meia abertura de cada fatia
	Reach: number,
	Shown: number,
	Floor: number, -- chão mais alto dentro da área
	NextFloor: number,
}

local function transparency(shown: number): NumberSequence
	local keys = {}
	for i, key in C.Fill do
		keys[i] = NumberSequenceKeypoint.new(key[1], 1 - key[2] * shown)
	end
	return NumberSequence.new(keys)
end

-- Topo do chão mais alto dentro do círculo: terrenos em degraus (praças, aeroporto) não cortam o disco.
-- perf: o chão não muda depois de montado, então os topos ficam numa grade (perguntar ao motor custava 2,3 ms por vez).
local CELL = 64
local floors: { Ground: Instance, Grid: SpatialGrid.Grid, Tops: { number } }? = nil

local function floorGrid(ground: Instance): (SpatialGrid.Grid, { number })
	local known = floors
	if known and known.Ground == ground then
		return known.Grid, known.Tops
	end
	local grid, tops = SpatialGrid.new(CELL), {}
	for _, part in ground:GetDescendants() do
		if part:IsA("BasePart") and part.CanQuery and part.Transparency < 1 and part.CFrame.UpVector.Y > 0.99 then
			local at, size = part.Position, part.Size
			local right, look = part.CFrame.RightVector, part.CFrame.LookVector
			local x = (math.abs(right.X) * size.X + math.abs(look.X) * size.Z) / 2
			local z = (math.abs(right.Z) * size.X + math.abs(look.Z) * size.Z) / 2
			table.insert(tops, at.Y + size.Y / 2)
			SpatialGrid.insert(grid, #tops, at.X - x, at.Z - z, at.X + x, at.Z + z)
		end
	end
	floors = { Ground = ground, Grid = grid, Tops = tops }
	return grid, tops
end

local function highestFloor(at: Vector3, radius: number): number
	local city = Workspace:FindFirstChild("City")
	local ground = city and city:FindFirstChild("Ground")
	if ground == nil then
		return at.Y
	end
	local grid, tops = floorGrid(ground)
	local top = at.Y
	for _, id in SpatialGrid.queryCircle(grid, at.X, at.Z, radius) do
		local y = tops[id]
		if y < at.Y + 3 then
			top = math.max(top, y)
		end
	end
	return top
end

-- Monta a grade do chão já no carregamento, para o primeiro PULL não travar.
function AreaFill.warm(ground: Instance)
	floorGrid(ground)
end

-- half = meia abertura do cone em radianos (nil = círculo inteiro). O cone aponta para +X da peça. slices = fatias do
-- círculo inteiro (círculo pequeno precisa de menos).
function AreaFill.new(parent: Instance, color: Color3, half: number?, slices: number?): State
	local open = half or math.pi
	local round = slices or if QualityTier.current().Name == "Low" then C.LowSlices else C.Slices
	local count = math.max(math.ceil(round * open / math.pi), 2)
	local step = open / count
	local part = Instance.new("Part")
	part.Name = "AreaFill"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	local state: State =
		{ Part = part, Beams = {}, Ends = {}, Step = step, Reach = 0, Shown = 0, Floor = 0, NextFloor = 0 }
	local hidden = transparency(0)
	for i = 1, count do
		local angle = -open + (2 * i - 1) * step
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local function attachment(): Attachment
			local a = Instance.new("Attachment")
			a.Axis, a.SecondaryAxis = out, Vector3.new(-out.Z, 0, out.X)
			a.Parent = part
			return a
		end
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = attachment(), attachment()
		beam.FaceCamera = false
		beam.Segments = 8
		beam.CurveSize0, beam.CurveSize1 = 0, 0
		beam.Width0 = 0
		beam.LightEmission, beam.LightInfluence = 0, 0 -- a mesma cor de dia, de noite e na sombra
		beam.Color = ColorSequence.new(color)
		beam.Transparency = hidden
		beam.Parent = part
		state.Beams[i] = beam
		state.Ends[i] = { Out = out, At = beam.Attachment1 :: Attachment }
	end
	part.Parent = parent
	return state
end

-- at = centro no chão; shown de 0 a 1; dir = para onde o cone aponta (círculo: nil).
function AreaFill.update(state: State, at: Vector3, reach: number, shown: number, dir: Vector3?)
	local now = os.clock()
	if shown > 0 and now >= state.NextFloor then
		state.NextFloor = now + 0.15
		state.Floor = highestFloor(at, reach)
	end
	-- 0,7: acima da grama e das calçadas
	state.Part.CFrame = CFrame.new(at.X, state.Floor + 0.7, at.Z)
		* CFrame.Angles(0, if dir then -math.atan2(dir.Z, dir.X) else 0, 0)
	if math.abs(reach - state.Reach) > 0.05 then
		state.Reach = reach
		local far, wide = reach * math.cos(state.Step), 2 * reach * math.sin(state.Step)
		for i, tip in state.Ends do
			tip.At.Position = tip.Out * far
			state.Beams[i].Width1 = wide
		end
	end
	local level = math.round(math.clamp(shown, 0, 1) * 20) / 20 -- só reescreve as fatias quando muda à vista
	if level ~= state.Shown then
		state.Shown = level
		local look = transparency(level)
		for _, beam in state.Beams do
			beam.Transparency = look
		end
	end
end

function AreaFill.destroy(state: State)
	state.Part:Destroy()
end

return AreaFill
