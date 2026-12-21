--!strict
-- Rank clear landing spots by reachable full-strength Breeze targets, not by distance to the plaza.
local Tutorial = if script then require(script.Parent.Tutorial) else require("./Tutorial")
local Cluster = {}

function Cluster.structure(info: any, name: string, cfg: any): boolean
	return info.Class > 0 or info.Category == "Building" or info.Category == "Stall" or cfg.Structures[name] == true
end

function Cluster.pick(world: any, cfg: any, ox: number, oz: number): any
	local best: any = nil
	local bestRank: { number }? = nil
	local near = cfg.ClusterRadius
	local anchors = {}
	for id, p in world.placements do
		if world.eligible(id) and Cluster.structure(world.info(id), p.Template, cfg) then
			table.insert(anchors, id)
		end
	end
	-- A map with no starter structures can still use a prop cluster.
	if #anchors == 0 then
		local props = {}
		for id in world.placements do
			if world.eligible(id) then
				table.insert(props, id)
			end
		end
		-- Sample across the whole layout only in the rare prop-only fallback.
		local n = math.min(#props, cfg.FallbackAnchors)
		for i = 1, n do
			table.insert(anchors, props[1 + math.floor((i - 1) * #props / n)])
		end
	end
	for _, id in anchors do
		if not world.eligible(id) then
			continue
		end
		local box = world.info(id).Box
		for _, spot in Tutorial.spawnSpots(box, cfg.Clear + cfg.Gap, ox, oz) do
			local x, z = spot[1], spot[2]
			local y = world.ground(x, z)
			if y == nil or world.safe(x, z) or #world.query(x, z, cfg.Clear, 1) > 0 then
				continue
			end
			local buildings, count, total, first, target = 0, 0, 0, math.huge, 0
			local structureDistance = 0
			local targetIsStructure = false
			local neighbors = world.query(x, z, near, math.huge)
			if best then
				local structures = 0
				for _, other in neighbors do
					if world.eligible(other) then
						if Cluster.structure(world.info(other), world.placements[other].Template, cfg) then
							structures += 1
						end
					end
				end
				if structures < best.buildings then
					continue
				end
			end
			for _, other in neighbors do
				if not world.eligible(other) then
					continue
				end
				local info = world.info(other)
				local b = info.Box
				local dx, dz = math.clamp(x, b[1], b[3]) - x, math.clamp(z, b[2], b[4]) - z
				local dist = math.sqrt(dx * dx + dz * dz)
				local steps = math.max(1, math.ceil(dist / cfg.RouteStep))
				local reachable = true
				for step = 1, steps do
					local xx, zz = x + dx * step / steps, z + dz * step / steps
					if world.safe(xx, zz) or world.ground(xx, zz) == nil then
						reachable = false
						break
					end
				end
				if not reachable then
					continue
				end
				local structure = Cluster.structure(info, world.placements[other].Template, cfg)
				if structure then
					buildings += 1
					structureDistance += dist
				end
				count += 1
				total += dist
				if
					(structure and not targetIsStructure)
					or (structure == targetIsStructure and (dist < first or (dist == first and other < target)))
				then
					targetIsStructure = structure
					first, target = dist, other
				end
			end
			local plaza = (x - ox) ^ 2 + (z - oz) ^ 2
			if count == 0 then
				continue
			end
			local rank = { -buildings, structureDistance, -count, first, total, plaza, x, z }
			local better = bestRank == nil
			if bestRank then
				for i, value in rank do
					if value ~= bestRank[i] then
						better = value < bestRank[i]
						break
					end
				end
			end
			if better then
				bestRank = rank
				best = {
					x = x,
					z = z,
					y = y,
					buildings = buildings,
					count = count,
					total = total,
					plaza = plaza,
					target = target,
					first = first,
				}
			end
		end
	end
	return best
end

return Cluster
