--!strict
-- Local recomendado para o nível (puro, testável no Lune): a região com mais construções do TAMANHO do jogador (classe da
-- forma atual ou da anterior) que ele já quebra com dano cheio. Contar todas daria sempre SUBURBS, em qualquer nível.
-- O servidor (nascimento, MatchService) e o cliente (brilho e seta, CityClient.farm) usam esta mesma conta, então
-- concordam sempre. Empate: a primeira na ordem das construções (fixo, senão os dois lados poderiam discordar).

local Resistance = if script then require(script.Parent.Resistance) else require("./Resistance")
local StarterCluster = if script then require(script.Parent.StarterCluster) else require("./StarterCluster")

local FarmSpot = {}

export type Config = { Cell: number, Exclude: { [string]: boolean } }
type Placement = { Template: string, X: number, Z: number, Removed: boolean? }
type Region = { Ids: { number } }

-- Dá XP e o nível já quebra com dano cheio? Vale para tudo: cerca, placa, carro, construção.
function FarmSpot.breaks(rcfg: Resistance.Config, info: any, level: number, form: number): boolean
	return info.Xp > 0 and Resistance.factor(rcfg, info.Class, form, level, info.MinLevel) == 1
end

-- O mesmo, só para construção (não poste, planta ou veículo): alvo de seta, região e nascimento.
function FarmSpot.breakable(
	rcfg: Resistance.Config,
	spawnCfg: any, -- TutorialConfig.Spawn (Structures)
	info: any,
	template: string,
	level: number,
	form: number
): boolean
	return StarterCluster.structure(info, template, spawnCfg) and FarmSpot.breaks(rcfg, info, level, form)
end

-- Construção para onde a seta aponta: a 1ª viva do quadrado com mais construções vivas; nil = caíram todas.
function FarmSpot.goal(cfg: Config, ids: { number }, placements: { Placement }, dead: { [number]: any }): number?
	local cells: { [string]: number } = {}
	local function cellOf(id: number): string
		local p = placements[id]
		return `{p.X // cfg.Cell}:{p.Z // cfg.Cell}`
	end
	for _, id in ids do
		if not dead[id] then
			local cell = cellOf(id)
			cells[cell] = (cells[cell] or 0) + 1
		end
	end
	local target, most = nil, 0
	for _, id in ids do
		local count = if dead[id] then 0 else cells[cellOf(id)]
		if count > most then
			target, most = id, count
		end
	end
	return target
end

-- Devolve (região, construção para onde a seta aponta, todas as construções recomendadas nela); nil = nada para quebrar.
function FarmSpot.recommend(
	rcfg: Resistance.Config,
	spawnCfg: any,
	cfg: Config,
	infos: { any },
	placements: { Placement },
	regionAt: (number, number) -> string?,
	level: number,
	form: number
): (string?, number?, { number })
	local regions: { [string]: Region } = {}
	local best: Region? = nil
	local bestName: string? = nil
	local order: { string } = {}
	for id, info in infos do
		local p = placements[id]
		if
			p.Removed
			or info.Class < form - 1
			or not FarmSpot.breakable(rcfg, spawnCfg, info, p.Template, level, form)
		then
			continue
		end
		local name = regionAt(p.X, p.Z)
		if name == nil or cfg.Exclude[name] then
			continue
		end
		local region = regions[name]
		if region == nil then
			region = { Ids = {} }
			regions[name] = region
			table.insert(order, name)
		end
		table.insert(region.Ids, id)
	end
	for _, name in order do
		if best == nil or #regions[name].Ids > #best.Ids then
			best, bestName = regions[name], name
		end
	end
	if best == nil then
		return nil, nil, {}
	end
	return bestName, FarmSpot.goal(cfg, best.Ids, placements, {}), best.Ids
end

return FarmSpot
