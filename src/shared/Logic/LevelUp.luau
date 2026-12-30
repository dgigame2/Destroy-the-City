--!strict
-- Tela NEW TORNADO (pura): o que subiu (antes → depois) no corpo, na skill e no PULL, e o tempo da animação de evolução.

local Tornado = if script then require(script.Parent.Tornado) else require("./Tornado")
local Skills = if script then require(script.Parent.Skills) else require("./Skills")

local LevelUp = {}

export type Row = { Name: string, From: number, To: number, Text: string }

-- 7.6 / 30 / 1.2K / 3.4M (sem ".0" sobrando).
function LevelUp.format(n: number): string
	if n >= 1e21 then
		return string.format("%.1e", n)
	end
	for _, unit in { { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" } } do
		if n >= unit[1] then
			return (string.gsub(string.format("%.1f", n / unit[1]), "%.0$", "")) .. unit[2]
		end
	end
	if n >= 1e3 then
		return (string.gsub(string.format("%.1fK", n / 1e3), "%.0K$", "K"))
	elseif n >= 100 then
		return tostring(math.floor(n + 0.5))
	end
	return (string.gsub(string.format("%.1f", n), "%.0$", ""))
end

-- Só o que sobe e importa na luta: DAMAGE (dano/s) e HP, "antes → depois". hp(level) vem de Pvp.maxHp.
-- O que não mudou na tela fica de fora.
function LevelUp.rows(cfg: Tornado.Config, hp: (number) -> number, from: number, to: number, rebirths: number): { Row }
	local stats = {
		{ "DAMAGE", Tornado.dps(cfg, from, rebirths), Tornado.dps(cfg, to, rebirths) },
		{ "HP", hp(from), hp(to) },
	}
	local rows = {}
	for _, stat in stats do
		local before, after = LevelUp.format(stat[2] :: number), LevelUp.format(stat[3] :: number)
		if before ~= after then
			table.insert(rows, {
				Name = stat[1] :: string,
				From = stat[2] :: number,
				To = stat[3] :: number,
				Text = `{before} → {after}`,
			})
		end
	end
	return rows
end

-- Ganhos de uma skill ou do PULL ao trocar de forma: só o que melhorou (a skill muda; o que ficou menor não aparece).
export type Gain = { Name: string, Text: string }

local function gain(list: { Gain }, name: string, before: number, after: number, unit: string, lower: boolean?)
	local a, b = LevelUp.format(before), LevelUp.format(after)
	local better = if lower then after < before else after > before
	if better and a ~= b then
		table.insert(list, { Name = name, Text = `{a}{unit} → {b}{unit}` })
	end
end

function LevelUp.skillGains(cfg: Tornado.Config, skills: { any }, from: number, to: number, rebirths: number): { Gain }
	local _, old = Skills.forForm(skills, Tornado.form(cfg, from))
	local _, new = Skills.forForm(skills, Tornado.form(cfg, to))
	local function area(def: any, level: number): number
		return (if def.Hit then def.Hit.Size else def.Size) * (1 + (def.Grow or 0)) * Tornado.radius(cfg, level)
	end
	local list: { Gain } = {}
	local damageBefore = Skills.damage(old, Tornado.dps(cfg, from, rebirths))
	gain(list, "DAMAGE", damageBefore, Skills.damage(new, Tornado.dps(cfg, to, rebirths)), "")
	gain(list, "SIZE", area(old, from), area(new, to), "")
	gain(list, "COOLDOWN", old.Cooldown, new.Cooldown, "s", true)
	return list
end

function LevelUp.pullGains(
	cfg: Tornado.Config,
	burst: { CitySeconds: number, Reach: number, ReachExtra: number },
	from: number,
	to: number,
	rebirths: number
): { Gain }
	local list: { Gain } = {}
	local function damage(level: number): number
		return Tornado.dps(cfg, level, rebirths) * burst.CitySeconds
	end
	local function reach(level: number): number
		return Tornado.radius(cfg, level) * burst.Reach + burst.ReachExtra
	end
	gain(list, "DAMAGE", damage(from), damage(to), "")
	gain(list, "REACH", reach(from), reach(to), "")
	return list
end

export type Evolve = { Old: number, New: number, Spin: number, Debris: number }

-- Palco da tela NEW TORNADO no segundo t: tamanho da forma antiga e da nova (0 = fora do palco), giro (rad/s) e raio
-- dos destroços. Charge = a antiga gira, puxa tudo e some; Grow = a nova nasce passando um pouco do tamanho; Settle = o
-- giro desacelera.
function LevelUp.evolve(
	t: number,
	c: {
		Charge: number,
		Collapse: number,
		Grow: number,
		Settle: number,
		Idle: number,
		Fast: number,
	}
): Evolve
	if t < c.Charge then
		local u = math.clamp(t / c.Charge, 0, 1)
		local size = 0.72 + 0.14 * u
		local left = c.Charge - t
		if left < c.Collapse then
			size *= math.max((left / c.Collapse) ^ 0.7, 0.05)
		end
		return { Old = size, New = 0, Spin = c.Idle + (c.Fast - c.Idle) * u * u, Debris = 1.9 - 1.75 * u * u }
	end
	local since = t - c.Charge
	local u = math.clamp(since / c.Grow, 0, 1) - 1
	local slow = math.clamp(since / c.Settle, 0, 1)
	return {
		Old = 0,
		New = math.max(1 + 2.7 * u ^ 3 + 1.7 * u ^ 2, 0.05),
		Spin = c.Fast + (c.Idle - c.Fast) * (1 - (1 - slow) ^ 2),
		Debris = 0.15 + 0.95 * (1 - (1 - slow) ^ 3),
	}
end

-- Maior forma já alcançada (índice em cfg.Forms), SALVA e só sobe. Save antigo (sem o campo) = forma atual do nível:
-- nada vira "novo" para quem já jogou. Valor lixo = forma atual; nunca abaixo da forma atual nem acima da última.
-- Quem já fez rebirth chegou ao nível máximo do rebirth anterior: essas formas também já foram vistas.
function LevelUp.bestForm(cfg: Tornado.Config, saved: any, level: number, rebirths: number): number
	local reached = if rebirths > 0 then math.max(level, Tornado.tierLevel(cfg, rebirths - 1)) else level
	local current = Tornado.form(cfg, reached)
	local n = tonumber(saved)
	if n == nil or n ~= n then
		return current
	end
	return math.max(current, math.clamp(math.floor(n), 1, #cfg.Forms))
end

-- Nível mudou: a maior forma sobe junto (nunca desce).
function LevelUp.raise(cfg: Tornado.Config, best: number, level: number): number
	return math.max(best, Tornado.form(cfg, level))
end

-- A tela NEW LEVEL vale só se `formTo` é maior que qualquer forma já vista (`seen`): 1ª vez na conta, para sempre.
function LevelUp.isNew(seen: number, formTo: number): boolean
	return formTo > seen
end

-- Escala do tornado durante a subida de nível. Até `change` contrai de 1 a `squeeze` (medida no tamanho antigo); depois, em
-- `grow` segundos, vai do mesmo tamanho visto (`ratio` = altura antiga / nova) até 1, passando um pouco (`overshoot`).
function LevelUp.pulse(
	age: number,
	change: number,
	grow: number,
	squeeze: number,
	ratio: number,
	overshoot: number
): number
	if age < change then
		local t = math.clamp(age / change, 0, 1)
		return 1 + (squeeze - 1) * (1 - (1 - t) ^ 2)
	end
	local t = math.min((age - change) / grow, 1) - 1
	local from = squeeze * ratio
	return from + (1 - from) * (1 + (overshoot + 1) * t ^ 3 + overshoot * t ^ 2)
end

-- Zoom da câmera no estouro: 0 -> 1 até `attack` (fração de t), volta suave a 0 em t = 1.
function LevelUp.punch(t: number, attack: number): number
	if t <= 0 or t >= 1 then
		return 0
	elseif t < attack then
		return t / attack
	end
	return (1 - (t - attack) / (1 - attack)) ^ 2
end

return LevelUp
