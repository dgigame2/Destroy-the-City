--!strict
-- Deterministic, dimensionless dust-wall motion. R is the skill zone radius.
local Flow = {}
local TAU = 2 * math.pi

function Flow.smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function Flow.envelope(t: number): number
	return Flow.smooth(0, 0.25, t) * (1 - Flow.smooth(3.1, 3.9, t))
end

-- dot is against the horizontal direction from the tornado to the camera.
-- Center +-60 degrees is always empty, with tapered shoulders to +-78.
function Flow.cameraWeight(dot: number, distanceR: number): number
	local close = 1 - Flow.smooth(1.45, 2.9, distanceR)
	local wedge = 1 - Flow.smooth(0.20, 0.50, dot)
	return 1 - close * (1 - wedge)
end

function Flow.profile(layer: number, t: number, seed: number, reduced: boolean): (number, number, number, number)
	local localTime = math.max(t, 0)
	local time = localTime * (if reduced then 0.62 else 1)
	local wave = (time * 0.93 + seed) % 1
	local roll = math.sin(wave * TAU)
	if layer == 1 then -- fast apron scraping ahead of the main lip
		local x = 0.78 + 0.18 * Flow.smooth(0, 0.55, localTime)
		return x + roll * 0.035, 0.075 + roll * 0.018, 0.38, 0.14
	elseif layer == 2 then -- return arc settles as its lobes move outward
		local arch = 0.5 + 0.5 * math.cos(wave * TAU)
		return 0.80 + 0.12 * roll, 0.25 + 0.22 * arch, 0.50, 0.35
	end
	-- Thin detached cap. Loses density before the next sheet of ash arrives.
	return 0.82 + roll * 0.08, 0.58 - roll * 0.08, 0.42, 0.20
end

-- A cylindrical eye volume, with eased roof and ground boundaries.
function Flow.inside(flatR: number, heightR: number, edge: number, deep: number, top: number, fadeH: number): number
	local radial = 1 - Flow.smooth(deep, edge, flatR)
	return radial * Flow.smooth(-fadeH, 0, heightR) * (1 - Flow.smooth(top - fadeH, top, heightR))
end

-- Default third person follows an avatar inside the storm from outside its world volume.
function Flow.viewWeight(
	eye: number,
	focus: number,
	cameraDistanceR: number,
	cap: number,
	nearR: number,
	farR: number
): number
	return math.max(eye, focus * cap * (1 - Flow.smooth(nearR, farR, cameraDistanceR)))
end

-- Ground apron leads; each raised bank is phase-shifted to form a helical shell.
function Flow.azimuth(slot: number, height: number, t: number, reduced: boolean): number
	local travel = t * (if reduced then 0.57 else 1.22)
	return slot * TAU + travel - height * 3.45
end

function Flow.concrete(seed: number, t: number, count: number, reduced: boolean): (number, number)
	local q = seed / count
	local phase = t * (if reduced then 0.53 else 1.27) + q * TAU
	local height = (q + t * (if reduced then 0.12 else 0.22)) % 1
	return phase, height
end

-- Stable camera-relative banks leave an opening even at ordinary orbit zoom.
function Flow.sideAngle(slot: number, t: number, reduced: boolean): number
	local side = if slot < 0.5 then -1 else 1
	local lane = if slot < 0.5 then slot * 2 else (slot - 0.5) * 2
	local pitch = 77 + 44 * lane
	local sway = math.sin(t * (if reduced then 0.8 else 1.55) + lane * 3.1)
	return side * math.rad(pitch + sway * (if reduced then 3 else 10))
end

function Flow.visibleWeight(x: number, y: number, projectedRadius: number, solid: boolean): number
	if x < -0.25 or x > 1.25 or y < -0.30 or y > 1.30 then
		return 0
	end
	local half = math.clamp(projectedRadius, 0, 0.13)
	local dx = math.abs(x - 0.5)
	local dy = math.abs(y - 0.51)
	local sides = Flow.smooth(0.065 + half * 0.28, 0.22 + half * 0.36, dx)
	if solid then
		return math.max(sides, 0.74 * Flow.smooth(0.025, 0.105, dx)) -- tiny particles may use the inner shoulders.
	end
	local edges = Flow.smooth(0.24, 0.40, dy)
	return math.max(sides, edges * 0.68)
end

return table.freeze(Flow)
