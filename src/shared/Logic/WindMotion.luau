--!strict
local WindMotion = {}

local triggers: { [string]: "Auto" | "Skill" | "Burst" } = table.freeze({
	BabyDragon = "Auto",
	Barrel = "Burst",
	CargoShip = "Skill",
	Cow = "Burst",
	Crane = "Auto",
	Helicopter = "Auto",
	Hydrant = "Auto",
	Jet = "Skill",
	Meteor = "Burst",
	MiniBlackHole = "Skill",
	Plane = "Skill",
	Rocket = "Skill",
	Satellite = "Auto",
	Shark = "Auto",
	Skyscraper = "Skill",
	Train = "Burst",
})
WindMotion.Triggers = triggers

function WindMotion.supported(id: string): boolean
	return triggers[id] ~= nil
end

function WindMotion.partName(i: number): string
	return string.format("Part%03d", i)
end

-- Intersect the ray from the box centre toward the caster with its nearest face.
function WindMotion.face(box: { number }, x: number, z: number): (number, number)
	local cx, cz = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2
	local dx, dz = x - cx, z - cz
	if dx == 0 and dz == 0 then
		return cx, box[2]
	end
	local sx = if dx == 0 then math.huge else (box[3] - cx) / math.abs(dx)
	local sz = if dz == 0 then math.huge else (box[4] - cz) / math.abs(dz)
	local scale = math.min(sx, sz)
	return cx + dx * scale, cz + dz * scale
end

function WindMotion.frame(seconds: number, impact: number, lead: number): number
	return if seconds < lead then seconds * impact / lead * 60 else (impact + seconds - lead) * 60
end

return WindMotion
