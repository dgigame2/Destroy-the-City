--!strict
-- Crescimento do coral do Coral Crush (desenho em client/City/ReefCoralFx, números em Config/ReefCoralFxConfig).
-- Lógica pura: quanto cada pedaço já cresceu e quando cada galho começa (do tronco para as pontas).

local ReefCoral = {}

-- 0 antes de `start`, 1 depois de `start + time`; no meio sobe com "back" (passa um pouco de 1 e volta).
function ReefCoral.grow(t: number, start: number, time: number, overshoot: number): number
	if time <= 0 then
		return if t >= start then 1 else 0
	end
	local x = math.clamp((t - start) / time, 0, 1)
	if x <= 0 then
		return 0
	elseif x >= 1 then
		return 1
	end
	local s = overshoot
	local u = x - 1
	return 1 + (s + 1) * u * u * u + s * u * u
end

-- Início (s) de cada galho: tronco em `trunk0`; filho quando o pai chega a `childAt` (fração) do próprio tempo.
-- `nodes[i].Parent` deve apontar para um índice menor (0 = chão). Devolve também a profundidade (0 = tronco).
function ReefCoral.schedule(
	nodes: { { Parent: number } },
	trunk0: number,
	segmentTime: number,
	childAt: number
): ({ number }, { number })
	local starts: { number } = {}
	local depths: { number } = {}
	for i, node in nodes do
		local p = node.Parent
		if p <= 0 or starts[p] == nil then
			starts[i] = trunk0
			depths[i] = 0
		else
			starts[i] = starts[p] + segmentTime * childAt
			depths[i] = depths[p] + 1
		end
	end
	return starts, depths
end

-- Momento (s) em que tudo terminou de crescer.
function ReefCoral.finish(starts: { number }, segmentTime: number): number
	local last = 0
	for _, s in starts do
		last = math.max(last, s + segmentTime)
	end
	return last
end

return ReefCoral
