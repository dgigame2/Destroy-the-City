--!strict
-- Pure geometry for a RainFx-style recycled fall field. No view gating, assets or engine state.
local Fall = {}

function Fall.boundRadial(relativeRadius: number, halfDiagonal: number, radius: number): number
	return math.clamp(relativeRadius * radius, 0, math.max(0, radius - halfDiagonal - 0.01))
end

function Fall.phase(seed: number, t: number, period: number): number
	return (seed + math.max(0, t) / period) % 1
end

function Fall.edge(phase: number): number
	return math.min(phase / 0.11, (1 - phase) / 0.15, 1)
end

function Fall.opacity(t: number, progress: number, fadeSeconds: number): number
	local attack = 0.76 + 0.24 * math.clamp(t / 0.20, 0, 1)
	local endFraction = fadeSeconds / 5.9 -- = Duration do Ashfall no SkillConfig
	return attack * math.clamp((1 - progress) / endFraction, 0, 1)
end

-- Keep the cylinder hollow at the middle. Annular lanes have equal area where possible.
function Fall.lane(seed: number, rim: boolean): number
	if rim then
		return 0.83 + 0.125 * seed
	end
	return math.sqrt(0.14 + 0.62 * seed)
end

return table.freeze(Fall)
