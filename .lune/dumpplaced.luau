-- Lista as construções destrutíveis (Placements = alvos com HP/XP no servidor) e diz quais caem dentro ou na
-- borda da SAFE ZONE. Mesmo código do jogo (CityWorld.layout sem Studio: gerador + MapEditsData).
-- Uso: lune run dumpplaced [GardenVillage] [1.414] [tudo]  -> resumo; "tudo" imprime cada construção.
-- Dentro = centro na elipse; Borda = só a caixa do footprint (MatchCity.Box) encosta/cruza a elipse.
local process = require("@lune/process")

local Templates = require("../src/shared/Buildings/Templates")
local MapConfig = require("../src/shared/Config/MapConfig")
local CityPlans = require("../src/shared/Config/CityPlans")
local CityConfig = require("../src/shared/Config/CityConfig")
local DistrictConfig = require("../src/shared/Config/DistrictConfig")
local ModelCatalog = require("../src/shared/Config/ModelCatalog")
local MatchConfig = require("../src/shared/Config/MatchConfig")
local MapEditsData = require("../src/shared/Config/MapEditsData")
local CityGen = require("../src/shared/Logic/CityGen")
local MapEdits = require("../src/shared/Logic/MapEdits")
local MatchCity = require("../src/shared/Logic/MatchCity")
local Rng = require("../src/shared/Logic/Rng")

local mapId = process.args[1] or "GardenVillage"
local scale = tonumber(process.args[2]) or 1.414
local all = process.args[3] == "tudo"
local map
for _, m in MapConfig do
	if m.Id == mapId then
		map = m
	end
end
assert(map, `mapa desconhecido: {mapId}`)

local layout =
	CityGen.generate(CityPlans[map.Id], DistrictConfig[map.Style], Templates, Rng.new(map.Seed), CityConfig, scale)
MapEdits.apply(layout.Placements, MapEditsData)
local infos = MatchCity.infos(layout.Placements, Templates :: any, ModelCatalog :: any, MatchConfig)
local b = layout.SafeZone
assert(b, "mapa sem SafeZone")
local cx, cz = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
local rx, rz = (b[3] - b[1]) / 2, (b[4] - b[2]) / 2
print(string.format("SafeZone centro (%.1f, %.1f) raios (%.1f, %.1f); %d construções", cx, cz, rx, rz, #infos))

-- distância normalizada (1 = borda) do ponto da caixa mais perto do centro (exato para elipse alinhada aos eixos)
local function boxDist(box: { number }): number
	local dx = (math.clamp(cx, box[1], box[3]) - cx) / rx
	local dz = (math.clamp(cz, box[2], box[4]) - cz) / rz
	return math.sqrt(dx * dx + dz * dz)
end

local inside, border, near = 0, 0, 0
for id, p in layout.Placements do
	local info = infos[id]
	local center = CityGen.inSafeZone(b, p.X, p.Z)
	local d = boxDist(info.Box)
	local tag = if center then "DENTRO" elseif d <= 1 then "BORDA" elseif d <= 1.1 then "perto" else nil
	if center then
		inside += 1
	elseif d <= 1 then
		border += 1
	elseif d <= 1.1 then
		near += 1
	end
	if tag and (all or tag ~= "perto") or all then
		print(
			string.format(
				"%5d %-6s %-28s X=%8.1f Z=%8.1f box=[%.1f %.1f %.1f %.1f] dist=%.3f HP=%d XP=%d",
				id,
				tag or "",
				p.Template,
				p.X,
				p.Z,
				info.Box[1],
				info.Box[2],
				info.Box[3],
				info.Box[4],
				d,
				info.MaxHp,
				info.Xp
			)
		)
	end
end
print(
	string.format(
		"dentro (centro) = %d | borda (footprint cruza) = %d | perto (até 10%% fora) = %d",
		inside,
		border,
		near
	)
)
