--!strict
-- "Você engole ele": o corpo do tornado derrotado se solta e gira para dentro de quem derrubou (números em KillFxConfig).
-- Quem chama (TornadoClient) dá o modelo já clonado e faz quem derrubou inchar e brilhar no fim.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config.KillFxConfig)
local Swallow = require(Shared.Logic.Swallow)
local Kit = require(script.Parent.ObjectFxKit)
local QualityTier = require(script.Parent.QualityTier)

local KillFx = {}

type Piece = {
	Part: BasePart,
	Size: Vector3,
	Turn: CFrame,
	Y: number,
	Dist: number,
	Angle: number,
	Delay: number,
	Scale: number,
}

-- model = clone do derrotado, parado onde ele morreu. center = pé de quem derrubou (ele anda). radius = raio dele.
function KillFx.swallow(
	folder: Instance,
	model: Model,
	center: () -> Vector3,
	radius: number,
	color: Color3,
	done: () -> ()
)
	local all: { BasePart } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			table.insert(all, part)
		end
	end
	local count = math.min(#all, Config.Pieces[QualityTier.current().Name] or Config.Pieces.High)
	if count == 0 then
		model:Destroy()
		done()
		return
	end
	local start = center()
	local pieces: { Piece } = {}
	local low, high = math.huge, -math.huge
	for i = 1, count do
		local part = all[math.floor((i - 1) * #all / count) + 1]
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		local away = part.Position - start
		low, high = math.min(low, part.Position.Y), math.max(high, part.Position.Y)
		pieces[i] = {
			Part = part,
			Size = part.Size,
			Turn = part.CFrame.Rotation,
			Y = part.Position.Y,
			Dist = math.sqrt(away.X ^ 2 + away.Z ^ 2),
			Angle = math.atan2(away.Z, away.X),
			Delay = 0,
			Scale = 1,
		}
	end
	local holder = Instance.new("Folder")
	holder.Name = "Swallowed"
	for i, piece in pieces do
		-- o topo solta primeiro, a base por último
		piece.Delay = (1 - (piece.Y - low) / math.max(high - low, 1)) * Config.Spread * 0.7
			+ i % 4 / 4 * Config.Spread * 0.3
		for _, extra in piece.Part:GetDescendants() do
			if extra:IsA("ParticleEmitter") or extra:IsA("Beam") or extra:IsA("Trail") then
				extra:Destroy()
			end
		end
		piece.Part.Parent = holder
	end
	holder.Parent = folder
	model:Destroy()
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for i, piece in pieces do
		parts[i] = piece.Part
	end
	local swarm = CFrame.new(start)
	Kit.run(Config.Seconds, function(age)
		local at = center()
		local t = age / Config.Seconds
		local sum = Vector3.zero
		for i, piece in pieces do
			local u = Swallow.progress(t, piece.Delay)
			local dist, angle, rise, _, spin = Swallow.at(u, piece.Dist, piece.Angle, radius, Config.Swallow)
			local y = piece.Y + (at.Y - piece.Y) * u * u + rise
			local position = Vector3.new(at.X + math.cos(angle) * dist, y, at.Z + math.sin(angle) * dist)
			frames[i] = CFrame.new(position) * CFrame.Angles(0, spin, 0) * piece.Turn
			local scale = Swallow.shardScale(u, Config.Sizes)
			if scale ~= piece.Scale then
				piece.Scale = scale
				piece.Part.Size = piece.Size * scale
			end
			sum += position
		end
		swarm = CFrame.new(sum / #pieces)
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end, function()
		holder:Destroy()
		done()
	end)
	Kit.stream(folder, "Dust", Config.Seconds * 0.9, Config.Puffs, function()
		return swarm
	end, {
		Size = math.clamp(radius * 0.6, 2, 14),
		Color = color,
		Life = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(radius * 0.4, radius),
	})
end

return KillFx
