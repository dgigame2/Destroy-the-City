local Resistance = require("../src/shared/Logic/Resistance")
local Tornado = require("../src/shared/Logic/Tornado")
local M = require("../src/shared/Config/MatchConfig")
local T = require("../src/shared/Config/TornadoConfig")
local models = {
	[6] = { "GlassTower", 44.7 },
	[7] = { "OfficeTower", 45.2 },
	[8] = { "Tower", 66.2 },
	[9] = { "Museum", 111.9 },
	[10] = { "TwinTowers", 59.3 },
	[11] = { "SpireTower", 115.5 },
	[12] = { "Skyscraper", 238.8 },
	[13] = { "Stadium", 559.9 },
}
for c = 6, 13 do
	local m = models[c]
	local class, hp, xp = Resistance.stats(M.Resistance, m[1], "Building", m[2])
	local lvl = T.Forms[c].From
	print(c, m[1], class, math.floor(hp), xp, lvl, string.format("%.2fs", hp / Tornado.dps(T, lvl, 0)))
end
