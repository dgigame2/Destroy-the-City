--!strict
local Surf = {}

function Surf.smooth(value: number): number
	local x = math.clamp(value, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Positions and sizes are fractions of the current animated mesh bounds. These
-- decorative volumes have no gameplay radius and are never used for hit testing.
function Surf.shoulder(side: number, roll: number, phase: number): (number, number, number, number, number, number)
	local edge = math.clamp(roll, 0, 1)
	return side * (0.434 + 0.022 * edge),
		-0.09 - 0.085 * edge,
		0.045 + 0.18 * edge + phase * 0.012,
		0.233,
		0.49 - 0.13 * edge,
		0.52
end

function Surf.whitecap(u: number, roll: number, phase: number): (number, number, number, number)
	local side = math.clamp(u, -1, 1)
	local edge = side * side
	return side * 0.47,
		0.44 - edge * 0.255 - roll * 0.24 + phase * 0.035,
		0.133 - edge * 0.18 + roll * 0.28 + phase * 0.035,
		1 - edge * 0.34
end

return Surf
