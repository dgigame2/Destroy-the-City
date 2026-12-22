local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local DifficultyConfig = require("../src/shared/Config/DifficultyConfig")
local ModelCatalog = require("../src/shared/Config/ModelCatalog")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local RunConfig = require("../src/shared/Config/RunConfig")
local CityGen = require("../src/shared/Logic/CityGen")
local MatchCity = require("../src/shared/Logic/MatchCity")
local Rng = require("../src/shared/Logic/Rng")

local map, difficulty
for _, m in MapConfig do
	if m.Id == RunConfig.City.Map then
		map = m
	end
end
for _, d in DifficultyConfig do
	if d.Id == RunConfig.City.Difficulty then
		difficulty = d
	end
end
local layout = CityGen.generate(
	CityPlans[map.Id],
	DistrictConfig[map.Style],
	Templates,
	Rng.new(map.Seed),
	CityConfig,
	difficulty.MapScale
)

local Edits = require("../src/shared/Logic/MapEdits")
local SafePlaza = require("../src/shared/Logic/SafePlaza")
Edits.apply(layout.Placements, require("../src/shared/Config/MapEditsData"))
local kept = {}
for _, p in layout.Placements do
	if not SafePlaza.overlaps(layout.SafeZone, p.X, p.Z, p.Rotation, Templates[p.Template].Footprint) then
		table.insert(kept, p)
	end
end
layout.Placements = kept
local infos = MatchCity.infos(kept, Templates, ModelCatalog, MatchConfig)
local Resistance = require("../src/shared/Logic/Resistance")
local Tornado = require("../src/shared/Logic/Tornado")
local form = Tornado.form(require("../src/shared/Config/TornadoConfig"), 1)
local Spatial = require("../src/shared/Logic/SpatialGrid")
local grid = Spatial.new(MatchConfig.GridCell)
local eligible = {}
local function safe(x, z)
	return CityGen.inSafeZone(layout.SafeZone, x, z)
end
for id, info in infos do
	local b, p = info.Box, kept[id]
	Spatial.insert(grid, id, b[1], b[2], b[3], b[4])
	eligible[id] = not p.Removed
		and info.Xp > 0
		and info.MinLevel <= 1
		and not safe(p.X, p.Z)
		and Resistance.factor(MatchConfig.Resistance, info.Class, form, 1, info.MinLevel) == 1
end
local function query(x, z, r, n)
	return Spatial.queryCircle(grid, x, z, r, n)
end
local function ground(x, z)
	return MatchCity.groundAt(layout.Grid, CityConfig.CellSize, x, z)
end
local cfg = require("../src/shared/Config/TutorialConfig").Spawn
local Tutorial = require("../src/shared/Logic/Tutorial")
local Cluster = require("../src/shared/Logic/StarterCluster")
local function legacy(base)
	local found = {}
	for id, p in kept do
		local info = infos[id]
		if not p.Removed and info.Xp > 0 and info.MinLevel <= 1 and not safe(p.X, p.Z) then
			table.insert(found, { id, (p.X - base[1]) ^ 2 + (p.Z - base[3]) ^ 2, if info.Class > 0 then 1 else 0 })
		end
	end
	table.sort(found, function(a, b)
		return if a[3] ~= b[3] then a[3] > b[3] else a[2] < b[2]
	end)
	for i = 1, math.min(40, #found) do
		for _, s in Tutorial.spawnSpots(infos[found[i][1]].Box, cfg.Clear + cfg.Gap, base[1], base[3]) do
			if ground(s[1], s[2]) and not safe(s[1], s[2]) and #query(s[1], s[2], cfg.Clear, 1) == 0 then
				return s
			end
		end
	end
end
return function(t)
	t.test("Garden Village: Breeze spawns near a reachable cluster of full-damage targets", function()
		local base = layout.Spawns[1][1]
		local old = legacy(base)
		local oldTotal, oldBuildings = 0, 0
		for _, id in query(old[1], old[2], cfg.ClusterRadius, math.huge) do
			if eligible[id] then
				oldTotal += 1
				if Cluster.structure(infos[id], kept[id].Template, cfg) then
					oldBuildings += 1
				end
			end
		end
		local w = {
			placements = kept,
			eligible = function(id)
				return eligible[id]
			end,
			info = function(id)
				return infos[id]
			end,
			query = query,
			ground = ground,
			safe = safe,
		}
		local function describe(x, z)
			local types = {}
			local first = math.huge
			for _, id in query(x, z, cfg.ClusterRadius, math.huge) do
				if eligible[id] and Cluster.structure(infos[id], kept[id].Template, cfg) then
					local b = infos[id].Box
					local d = math.sqrt((math.clamp(x, b[1], b[3]) - x) ^ 2 + (math.clamp(z, b[2], b[4]) - z) ^ 2)
					first = math.min(first, d)
					local name = kept[id].Template
					types[name] = (types[name] or 0) + 1
				end
			end
			local names = {}
			for k, v in types do
				table.insert(names, k .. " x" .. v)
			end
			table.sort(names)
			return table.concat(names, ", "), first
		end
		local start = os.clock()
		local best = Cluster.pick(w, cfg, base[1], base[3])
		print("Legacy structures", describe(old[1], old[2]))
		print("New structures", describe(best.x, best.z))
		print(
			string.format(
				"Garden Village: previous %d buildings/%d targets; now %d/%d, nearest %.1f studs, facing %s, chosen in %.3fs",
				oldBuildings,
				oldTotal,
				best.buildings,
				best.count,
				best.first,
				kept[best.target].Template,
				os.clock() - start
			)
		)
		t.truthy(best.count >= 2 and best.buildings >= 2)
		t.truthy(best.buildings > oldBuildings)
		t.truthy(eligible[best.target] and not safe(best.x, best.z) and ground(best.x, best.z))
		t.equal(#query(best.x, best.z, cfg.Clear, 1), 0)
	end)
	t.test("Garden Village: 3 pontos de nascimento por região, em chão livre e fora da SAFE ZONE", function()
		local Regions = require("../src/shared/Logic/Regions")
		local def = require("../src/shared/Config/RegionConfig").Maps.GardenVillage
		local plan = CityPlans.GardenVillage
		local w, d, sx, sz = plan.Width, plan.Depth, layout.Size[1], layout.Size[2]
		local set = Regions.compile(def.Default.Id, def.Regions, w, d, sx, sz)
		local function check(region)
			if region.Id == "Plaza" then
				t.equal(region.Spawns, nil)
				return
			end
			t.equal(#region.Spawns, 3)
			for _, spot in region.Spawns do
				local x, z = Regions.toStuds(spot, w, d, sx, sz)
				t.equal(Regions.find(set, x, z), region.Id)
				t.truthy(ground(x, z) ~= nil and not safe(x, z))
				t.equal(#query(x, z, cfg.Clear, 1), 0)
			end
		end
		check(def.Default)
		for _, region in def.Regions do
			check(region)
		end
	end)
	t.test("starter cluster: ignores dead targets, respects safe ground, fallback when empty", function()
		local cfg2 = { Clear = 1, Gap = 1, FallbackAnchors = 8, ClusterRadius = 14, RouteStep = 1, Structures = {} }
		local boxes = { { Box = { -1, -1, 1, 1 }, Class = 1 }, { Box = { 7, -1, 9, 1 }, Class = 1 } }
		local placements = { { Template = "A" }, { Template = "B" } }
		local g = Spatial.new(8)
		for id, b in boxes do
			Spatial.insert(g, id, table.unpack(b.Box))
		end
		local gone = {}
		local w = {
			placements = placements,
			eligible = function(id)
				return not gone[id]
			end,
			info = function(id)
				return boxes[id]
			end,
			query = function(x, z, r, n)
				return Spatial.queryCircle(g, x, z, r, n)
			end,
			ground = function(x, z)
				return if z < 0 then nil else 0
			end,
			safe = function(x, z)
				return x < 0
			end,
		}
		local first = Cluster.pick(w, cfg2, 0, 0)
		t.equal(first.buildings, 2)
		local repeatPick = Cluster.pick(w, cfg2, 0, 0)
		t.equal(first.x, repeatPick.x)
		t.equal(first.z, repeatPick.z)
		gone[first.target] = true
		Spatial.remove(g, first.target)
		local second = Cluster.pick(w, cfg2, 0, 0)
		t.equal(second.buildings, 1)
		t.truthy(second.target ~= first.target)
		gone[second.target] = true
		t.equal(Cluster.pick(w, cfg2, 0, 0), nil)
	end)
end
