--!strict
-- Matemática do tornado (pura): XP por nível, evoluir, tamanho, dano, velocidade, forma e rebirth.
-- Números em Config/TornadoConfig.
-- Subir de nível é na mão (EVOLVE): o XP junta além da barra e um EVOLVE sobe todos os níveis pagos.
-- Nível máximo = MaxLevels[rebirths + 1]; no último teto vale Infinite.MaxLevel. No máximo, com a barra cheia, libera o rebirth.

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
	Shape: string?,
	Density: number,
	Spin: number,
	Twist: number,
	Bands: number,
}

export type Config = {
	MaxLevels: { number },
	Xp: { number },
	OrbBar: { number }?, -- barra de referência das orbs (sem ela, vale Xp)
	Evolve: { Seconds: number, FormSeconds: number, Fast: { Scale: number } },
	Radius: { Base: number, Growth: number },
	Dps: { Base: number, Growth: number },
	WalkSpeed: { Base: number, Growth: number },
	Friend: { XpPerFriend: number, MaxFriends: number },
	Rebirth: {
		XpFactor: number,
		DamageBonus: number,
		WalkSpeedStep: number,
		WalkSpeedMax: number,
		ReturnLevels: { number },
	},
	Forms: { Form },
	Infinite: {
		MaxLevel: number,
		XpFactor: number,
		Radius: { Growth: number, Max: number },
		WalkSpeed: { Growth: number, Max: number },
	},
}

-- XP para sair do nível `level` (limiar da barra, não teto de XP).
function Tornado.xpToNext(cfg: Config, level: number): number
	local last = #cfg.Xp
	if level <= last then
		return cfg.Xp[level]
	end
	return cfg.Xp[last] * cfg.Infinite.XpFactor ^ (level - last)
end

-- Barra usada nos prêmios que valem "uma fração da barra": para no último nível da tabela, senão o prêmio dobraria junto.
function Tornado.rewardBar(cfg: Config, level: number): number
	return cfg.Xp[math.min(level, #cfg.Xp)]
end

-- Barra em que as orbs baseiam o XP (Share x barra): fixa, para subir a barra de XP não encher as orbs.
function Tornado.orbBar(cfg: Config, level: number): number
	local bars = cfg.OrbBar or cfg.Xp
	return bars[math.min(level, #bars)]
end

-- Teto "de rebirth" (o que a tela mostra e o que libera o rebirth).
function Tornado.tierLevel(cfg: Config, rebirths: number): number
	return cfg.MaxLevels[math.min(rebirths + 1, #cfg.MaxLevels)]
end

-- Nível máximo com estes rebirths: o teto do rebirth; no último deles, a trava de segurança dos níveis infinitos.
function Tornado.maxLevel(cfg: Config, rebirths: number): number
	if rebirths >= #cfg.MaxLevels - 1 then
		return cfg.Infinite.MaxLevel
	end
	return Tornado.tierLevel(cfg, rebirths)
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

-- Nível em que se recomeça ao CHEGAR a este nº de rebirths.
function Tornado.returnLevel(cfg: Config, rebirths: number): number
	local levels = cfg.Rebirth.ReturnLevels
	return levels[math.clamp(rebirths, 1, #levels)]
end

-- Quantos rebirths existem (depois disso o nível máximo não sobe mais).
function Tornado.maxRebirths(cfg: Config): number
	return #cfg.MaxLevels - 1
end

-- Multiplicador de XP com estes rebirths (1, 1,6, 2,56, 4,1...).
function Tornado.xpBonus(cfg: Config, rebirths: number): number
	return cfg.Rebirth.XpFactor ^ rebirths
end

-- Multiplicador para mostrar na tela: 1,6 / 2,6 / 4,1 ... 10 / 17 / 110 (sem 4.0960000000000005).
function Tornado.xpBonusText(cfg: Config, rebirths: number): string
	local bonus = Tornado.xpBonus(cfg, rebirths)
	if bonus >= 10 then
		return tostring(math.floor(bonus + 0.5))
	end
	return (string.gsub(string.format("%.1f", bonus), "%.0$", ""))
end

-- Soma o XP mesmo na forma final, sem subir de nível sozinho nem gravar um total inválido.
function Tornado.addXp(xp: number, gain: number): number
	local total = xp + gain
	return if total >= 0 and total < math.huge then total else xp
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

-- Multiplicador total do XP de destruição. O servidor aplica e o selo "XP Nx" mostra: a mesma conta nos dois.
function Tornado.xpMult(cfg: Config, rebirths: number, wind: number, ...: number): number
	local mult = Tornado.xpBonus(cfg, rebirths) * (1 + wind)
	for i = 1, select("#", ...) do
		mult *= (select(i, ...)) :: number
	end
	return mult
end

-- Bônus de amigo: cada amigo no mesmo servidor soma XpPerFriend de XP, até MaxFriends amigos (multiplicador).
function Tornado.friendXp(cfg: Config, friends: number): number
	return 1 + cfg.Friend.XpPerFriend * math.clamp(friends, 0, cfg.Friend.MaxFriends)
end

-- Cresce `growth` por nível até o último nível da tabela de XP; depois `post.Growth`, parando em `post.Max`.
local function grow(
	cfg: Config,
	base: number,
	growth: number,
	post: { Growth: number, Max: number },
	level: number
): number
	local last = #cfg.Xp
	if level <= last then
		return base * (1 + growth) ^ (level - 1)
	end
	return math.min(post.Max, base * (1 + growth) ^ (last - 1) * (1 + post.Growth) ^ (level - last))
end

function Tornado.radius(cfg: Config, level: number): number
	return grow(cfg, cfg.Radius.Base, cfg.Radius.Growth, cfg.Infinite.Radius, level)
end

-- Altura (studs acima da raiz do personagem) do título/vida: logo acima do que se vê do tornado. `up` e `away` = câmera
-- acima da raiz e longe dela na horizontal: vista de cima, a borda de trás do funil aparece mais alta que o centro.
function Tornado.tagHeight(top: number, halfWidth: number, up: number, away: number): number
	return top + halfWidth * math.clamp((up - top) / math.max(away, 1), 0, 1)
end

-- Tamanho das pessoas para este tornado: Min no nível 1, Max no raio máximo (em escala log: cada nível soma igual).
function Tornado.worldScale(cfg: any, radius: number): number
	local u = math.log(radius / cfg.Radius.Base) / math.log(cfg.Infinite.Radius.Max / cfg.Radius.Base)
	return cfg.WorldScale.Min + (cfg.WorldScale.Max - cfg.WorldScale.Min) * math.clamp(u, 0, 1)
end

-- anda de `current` até `target` sem passar de `maxStep`
function Tornado.approach(current: number, target: number, maxStep: number): number
	return current + math.clamp(target - current, -maxStep, maxStep)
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
	return grow(cfg, cfg.WalkSpeed.Base, cfg.WalkSpeed.Growth, cfg.Infinite.WalkSpeed, level) + perk
end

-- REVIVE & EVOLVE (Robux): nível em que começa a próxima forma, se os rebirths já deixam chegar lá. nil = não dá.
function Tornado.skipTarget(cfg: Config, level: number, rebirths: number): number?
	local upcoming = cfg.Forms[Tornado.form(cfg, level) + 1]
	if upcoming == nil or upcoming.From > Tornado.maxLevel(cfg, rebirths) then
		return nil
	end
	return upcoming.From
end

-- O que a compra faz: "Evolve" (vai para o nível `Target`), "Fill" (preso no rebirth: enche a barra até `Xp`) ou
-- "None" (barra já cheia e nada a pular: quem chama paga em Scrap, a compra nunca entrega zero).
-- SKIP LVL sobe 1 nível; `wholeForm` (REVIVE & EVOLVE) vai direto para a próxima forma.
function Tornado.skipPlan(
	cfg: Config,
	level: number,
	xp: number,
	rebirths: number,
	wholeForm: boolean?
): { Kind: string, Target: number?, Xp: number? }
	local target: number? = nil
	if wholeForm then
		target = Tornado.skipTarget(cfg, level, rebirths)
	elseif level < Tornado.maxLevel(cfg, rebirths) then
		target = level + 1
	end
	if target ~= nil then
		return { Kind = "Evolve", Target = target }
	end
	local need = Tornado.xpToNext(cfg, level)
	if xp < need then
		return { Kind = "Fill", Xp = need }
	end
	return { Kind = "None" }
end

-- SKIP REBIRTH (Robux): no último nível deste rebirth, e só se ainda existe outro.
function Tornado.canSkipRebirth(cfg: Config, level: number, rebirths: number): boolean
	return rebirths < Tornado.maxRebirths(cfg) and level >= Tornado.maxLevel(cfg, rebirths)
end

-- O SKIP LVL aparece? Em todo nível; no máximo do rebirth, só enquanto encher a barra libera o REBIRTH.
function Tornado.skipOffered(cfg: Config, level: number, xp: number, rebirths: number): boolean
	local plan = Tornado.skipPlan(cfg, level, xp, rebirths)
	return plan.Kind == "Evolve"
		or (plan.Kind == "Fill" and Tornado.canRebirth(cfg, level, plan.Xp :: number, rebirths))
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

-- Segundos da animação ao subir de um nível para outro. fast = passe FAST EVOLVE (atributo FastEvolve).
function Tornado.evolveSeconds(cfg: Config, from: number, to: number, fast: boolean?): number
	local seconds = if Tornado.form(cfg, from) == Tornado.form(cfg, to)
		then cfg.Evolve.Seconds
		else cfg.Evolve.FormSeconds
	return seconds * (if fast then cfg.Evolve.Fast.Scale else 1)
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
