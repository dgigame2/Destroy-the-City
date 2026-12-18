--!strict
local OrbitVisual = {}

function OrbitVisual.warped(distance: number, radius: number, minimum: number, radii: number): boolean
	return distance > math.max(minimum, radius * radii)
end

-- Keep the entire tumbling model beyond the funnel envelope, including the trim at the wider top.
function OrbitVisual.clearRadius(
	minimum: number,
	funnelRadius: number,
	bandScale: number,
	bend: number,
	modelSize: number,
	clearance: number
): number
	return math.max(minimum, funnelRadius * bandScale + bend + modelSize * math.sqrt(3) / 2 + clearance)
end

return OrbitVisual
