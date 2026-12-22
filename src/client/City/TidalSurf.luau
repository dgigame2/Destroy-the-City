--!strict
-- Client-only rounded shoulders and whitecaps; no new Roblox assets are needed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Shape = require(Shared.Logic.TidalSurfShape)
local WaveShape = require(Shared.Logic.TidalWave)

local TidalSurf = {}
type Lobe = { Part: Part, Mesh: SpecialMesh }
export type Surf = { Shoulders: { Lobe }, Foam: { Lobe }, Count: number }

local LOW_COUNT = 3
local FULL_COUNT = 5
local FOAM_WHITE = Color3.fromRGB(225, 255, 251)
local FOAM_CYAN = Color3.fromRGB(125, 232, 229)
local SHOULDER_WATER = Color3.fromRGB(29, 143, 172)

local function ellipsoid(name: string, color: Color3, parent: Instance): Lobe
	local part = Instance.new("Part")
	part.Name = name
	part.Size = Vector3.one
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Transparency = 1
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = parent
	return { Part = part, Mesh = mesh }
end

function TidalSurf.new(parent: Instance, low: boolean): Surf
	local count = if low then LOW_COUNT else FULL_COUNT
	local foam = table.create(count) :: { Lobe }
	for i = 1, count do
		foam[i] = ellipsoid("TidalRollingWhitecap", if i % 3 == 0 then FOAM_CYAN else FOAM_WHITE, parent)
	end
	return {
		Shoulders = {
			ellipsoid("TidalRoundLeftShoulder", SHOULDER_WATER, parent),
			ellipsoid("TidalRoundRightShoulder", SHOULDER_WATER, parent),
		},
		Foam = foam,
		Count = count,
	}
end

-- Para poses niveladas: os eixos locais preservam o mesmo alcance em qualquer direção de mira.
function TidalSurf.fitGround(center: Vector3, frame: CFrame, size: Vector3, radius: number): (CFrame, Vector3, number)
	local offset = frame.Position - center
	local x = offset:Dot(frame.RightVector)
	local z = offset:Dot(frame.LookVector)
	local scale, spare = WaveShape.fitRadius(radius, x, z, size.X, size.Z)
	local horizontal = Vector3.new(offset.X, 0, offset.Z)
	return frame - horizontal * (1 - scale), Vector3.new(size.X * scale, size.Y, size.Z * scale), spare
end

function TidalSurf.update(
	state: Surf,
	frame: CFrame,
	size: Vector3,
	t: number,
	duration: number,
	breakStart: number,
	reduced: boolean,
	zoneCenter: Vector3,
	zoneRadius: number
)
	local progress = math.clamp(t / duration, 0, 1)
	local roll = Shape.smooth((progress - breakStart + 0.13) / (1.13 - breakStart))
	local fade = Shape.smooth(progress / 0.17) * (1 - Shape.smooth((progress - 0.86) / 0.14))
	local motion = if reduced then 0 else 1
	for i, lobe in state.Shoulders do
		local side = if i == 1 then -1 else 1
		local phase = math.sin(t * 12 + i * 1.9) * motion
		local x, y, z, w, h, d = Shape.shoulder(side, roll, phase)
		local pose = frame
			* CFrame.new(x * size.X, y * size.Y, z * size.Z)
			* CFrame.Angles(0, side * (0.26 + roll * 0.15), 0)
		local meshSize = Vector3.new(size.X * w, size.Y * h, size.Z * d)
		pose, meshSize = TidalSurf.fitGround(zoneCenter, pose, meshSize, zoneRadius)
		lobe.Part.CFrame, lobe.Mesh.Scale = pose, meshSize
		lobe.Part.Transparency = 1 - fade * (0.76 - roll * 0.13)
	end
	for i, lobe in state.Foam do
		local side = (i - 1) / (state.Count - 1) * 2 - 1
		local phase = math.sin(t * 14 - i * 0.86) * motion
		local x, y, z, scale = Shape.whitecap(side, roll, phase)
		local width = if state.Count == LOW_COUNT then 0.18 else 0.15
		local pose = frame
			* CFrame.new(x * size.X, y * size.Y, z * size.Z)
			* CFrame.Angles(0, side * (0.24 + roll * 0.21), 0)
		local meshSize = Vector3.new(size.X * width * scale, size.Y * (0.105 + roll * 0.06), size.Z * 0.195 * scale)
		pose, meshSize = TidalSurf.fitGround(zoneCenter, pose, meshSize, zoneRadius)
		lobe.Part.CFrame, lobe.Mesh.Scale = pose, meshSize
		lobe.Part.Transparency = 1 - fade * (0.67 + phase * 0.09)
	end
end

-- An elongated ellipse reads as flowing whitewater from the overhead gameplay camera.
function TidalSurf.flatFoam(name: string, color: Color3, alpha: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Transparency = alpha
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

return TidalSurf
