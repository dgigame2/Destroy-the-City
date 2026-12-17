--!strict
-- Matemática do tornado (pura): XP por nível, evoluir, tamanho, dano, velocidade, forma e rebirth.
-- Números em Config/TornadoConfig.
-- Subir de nível é na mão (EVOLVE): o XP junta além da barra e um EVOLVE sobe todos os níveis pagos.
-- Nível máximo = MaxLevels[rebirths + 1]. No máximo, com a barra cheia, libera o rebirth.

local Tornado = {}

export type Form = {
	From: number,
	Name: string,
	Color: { number },
	Height: number,
	Base: number,
	Top: number,
	Bend: number,
	Crown: number,
	Density: number,
	Spin: number,
	Twist: number,
	Bands: number,
}

export type Config = {
	MaxLevels: { number },
	Xp: { number },
	Evolve: { Seconds: number, FormSeconds: number },
	Radius: { Base: number, Step: number },
	Dps: { Base: number, Growth: number },
	WalkSpeed: { Base: number, Step: number },
	Friend: { XpPerFriend: number, MaxFriends: number },
	Rebirth: {
		XpFactor: number,
		XpBonus: { [number]: number }?,
		DamageBonus: number,
		WalkSpeedStep: number,
		WalkSpeedMax: number,
	},
	Forms: { Form },
}

-- XP para sair do nível `level` (no nível máximo a barra não enche mais).
function Tornado.xpToNext(cfg: Config, level: number): number
	return cfg.Xp[level]
end

-- Nível máximo com estes rebirths.
function Tornado.maxLevel(cfg: Config, rebirths: number): number
	return cfg.MaxLevels[math.min(rebirths + 1, #cfg.MaxLevels)]
end

-- Menor quantidade de rebirths que deixa chegar neste nível.
function Tornado.rebirthsFor(cfg: Config, level: number): number
	for i, max in cfg.MaxLevels do
		if max >= level then
			return i - 1
		end
	end
	return Tornado.maxRebirths(cfg)
end

-- Quantos rebirths existem (depois disso o nível máximo não sobe mais).
function Tornado.maxRebirths(cfg: Config): number
	return #cfg.MaxLevels - 1
end

-- Multiplicador de XP com estes rebirths (1, 1,6, 2,56, 4,1...).
function Tornado.xpBonus(cfg: Config, rebirths: number): number
	local fixed = if cfg.Rebirth.XpBonus then cfg.Rebirth.XpBonus[rebirths] else nil
	return fixed or cfg.Rebirth.XpFactor ^ rebirths
end

-- Multiplicador para mostrar na tela: 1,6 / 2,6 / 4,1 ... 8,2 / 11,2 / 49,7 (sem 4.0960000000000005).
function Tornado.xpBonusText(cfg: Config, rebirths: number): string
	local bonus = Tornado.xpBonus(cfg, rebirths)
	return (string.gsub(string.format("%.1f", bonus), "%.0$", ""))
end

-- Soma o XP (o nível não muda sozinho). Só no fim de tudo (teto e sem rebirth) a barra para cheia.
function Tornado.addXp(cfg: Config, level: number, xp: number, gain: number, rebirths: number): number
	xp += gain
	if level >= Tornado.maxLevel(cfg, rebirths) and rebirths >= Tornado.maxRebirths(cfg) then
		xp = math.min(xp, Tornado.xpToNext(cfg, level))
	end
	return xp
end

-- Barra cheia e ainda abaixo do máximo: pode evoluir (subir 1 nível).
function Tornado.canEvolve(cfg: Config, level: number, xp: number, rebirths: number): boolean
	return level < Tornado.maxLevel(cfg, rebirths) and xp >= Tornado.xpToNext(cfg, level)
end

-- Sobe todos os níveis que o XP paga, até o máximo (o que sobra continua). nil = não dá.
function Tornado.evolve(cfg: Config, level: number, xp: number, rebirths: number): (number?, number?)
	if not Tornado.canEvolve(cfg, level, xp, rebirths) then
		return nil, nil
	end
	repeat
		xp -= Tornado.xpToNext(cfg, level)
		level += 1
	until not Tornado.canEvolve(cfg, level, xp, rebirths)
	return level, xp
end

-- XP de um objeto destruído (Logic/Resistance), com o bônus dos rebirths.
function Tornado.xpFor(cfg: Config, xp: number, rebirths: number): number
	return xp * Tornado.xpBonus(cfg, rebirths)
end

-- Bônus de amigo: cada amigo no mesmo servidor soma XpPerFriend de XP, até MaxFriends amigos (multiplicador).
function Tornado.friendXp(cfg: Config, friends: number): number
	return 1 + cfg.Friend.XpPerFriend * math.clamp(friends, 0, cfg.Friend.MaxFriends)
end

function Tornado.radius(cfg: Config, level: number): number
	return cfg.Radius.Base + cfg.Radius.Step * (level - 1)
end

-- A esfera cobre o funil mesmo quando a câmera gira ou inclina.
function Tornado.cameraDistance(halfHeight: number, outerRadius: number, verticalFov: number, aspect: number): number
	local verticalSlope = math.tan(math.rad(verticalFov) / 2)
	local narrowHalfAngle = math.atan(verticalSlope * math.min(1, aspect))
	local sphereRadius = math.sqrt(halfHeight ^ 2 + outerRadius ^ 2)
	return sphereRadius / math.sin(narrowHalfAngle)
end

function Tornado.dps(cfg: Config, level: number, rebirths: number): number
	return cfg.Dps.Base * cfg.Dps.Growth ^ (level - 1) * (1 + cfg.Rebirth.DamageBonus * rebirths)
end

-- Velocidade do nível + o perk permanente dos rebirths (+0,5 cada, teto +2).
function Tornado.walkSpeed(cfg: Config, level: number, rebirths: number?): number
	local perk = math.min(cfg.Rebirth.WalkSpeedStep * (rebirths or 0), cfg.Rebirth.WalkSpeedMax)
	return cfg.WalkSpeed.Base + cfg.WalkSpeed.Step * (level - 1) + perk
end

-- SKIP EVOLVE (Robux): nível em que começa a próxima forma, se os rebirths já deixam chegar lá. nil = não dá.
function Tornado.skipTarget(cfg: Config, level: number, rebirths: number): number?
	local upcoming = cfg.Forms[Tornado.form(cfg, level) + 1]
	if upcoming == nil or upcoming.From > Tornado.maxLevel(cfg, rebirths) then
		return nil
	end
	return upcoming.From
end

-- O que o SKIP EVOLVE (compra) faz: "Evolve" (vai para o nível `Target`), "Fill" (forma bloqueada por rebirth: enche a
-- barra até `Xp`) ou "None" (barra já cheia e nada a pular: quem chama paga em Scrap, a compra nunca entrega zero).
function Tornado.skipPlan(
	cfg: Config,
	level: number,
	xp: number,
	rebirths: number
): { Kind: string, Target: number?, Xp: number? }
	local target = Tornado.skipTarget(cfg, level, rebirths)
	if target ~= nil then
		return { Kind = "Evolve", Target = target }
	end
	local need = Tornado.xpToNext(cfg, level)
	if xp < need then
		return { Kind = "Fill", Xp = need }
	end
	return { Kind = "None" }
end

-- Índice da forma do nível (1 = a primeira).
function Tornado.form(cfg: Config, level: number): number
	local index = 1
	for i, form in cfg.Forms do
		if level >= form.From then
			index = i
		end
	end
	return index
end

function Tornado.visualRadius(form: Form, heightFraction: number): number
	return form.Base + (form.Top - form.Base) * heightFraction
end

function Tornado.rebirthColor(colors: { { From: number, Color: { number } } }, rebirths: number): { number }?
	local color = nil
	for _, tier in colors do
		if rebirths < tier.From then
			break
		end
		color = tier.Color
	end
	return color
end

-- Quem é o maior tornado do servidor (coroa): maior nível, desempate por rebirths.
-- nil com menos de 2 jogadores ou empate no topo (no começo todos são nível 1: ninguém tem coroa).
function Tornado.biggest(entries: { { Id: number, Level: number, Rebirths: number } }): number?
	if #entries < 2 then
		return nil
	end
	local best, tied = nil, false
	for _, e in entries do
		if best == nil or e.Level > best.Level or (e.Level == best.Level and e.Rebirths > best.Rebirths) then
			best, tied = e, false
		elseif e.Level == best.Level and e.Rebirths == best.Rebirths then
			tied = true
		end
	end
	return if best and not tied then best.Id else nil
end

-- Segundos da animação e da proteção ao subir de um nível para outro.
function Tornado.evolveSeconds(cfg: Config, from: number, to: number): number
	return if Tornado.form(cfg, from) == Tornado.form(cfg, to) then cfg.Evolve.Seconds else cfg.Evolve.FormSeconds
end

-- No nível máximo, com a barra cheia e ainda com rebirth sobrando.
function Tornado.canRebirth(cfg: Config, level: number, xp: number, rebirths: number): boolean
	return rebirths < Tornado.maxRebirths(cfg)
		and level >= Tornado.maxLevel(cfg, rebirths)
		and xp >= Tornado.xpToNext(cfg, level)
end

-- Número finito ou o padrão (save corrompido/antigo nunca vira NaN ou infinito no jogo).
local function finite(value: any, default: number): number
	local n = tonumber(value)
	if n == nil or n ~= n or n == math.huge or n == -math.huge then
		return default
	end
	return n
end

-- Limpa nível, XP e rebirths vindos do save: inteiros dentro dos limites, XP nunca negativo.
function Tornado.sanitize(cfg: Config, level: any, xp: any, rebirths: any): (number, number, number)
	local r = math.clamp(math.floor(finite(rebirths, 0)), 0, Tornado.maxRebirths(cfg))
	local l = math.clamp(math.floor(finite(level, 1)), 1, Tornado.maxLevel(cfg, r))
	local x = math.max(0, finite(xp, 0))
	return l, x, r
end

return Tornado
