--!strict
-- Regras dos bots (puras): quantos, de que nível, quem pode ser atacado e o que cada papel faz.

local Bots = {}

export type Role = "Weak" | "Equal" | "Strong"
export type Mode = "Wander" | "Flee" | "Chase"
export type Mind = { Mode: Mode, Since: number, RestUntil: number }

function Bots.count(cfg: any, players: number): number
	return if players <= 0 then 0 else math.clamp(cfg.Rivals - (players - 1), 0, #cfg.Roles)
end

-- roll 0..1: metade das vezes um nível a mais de diferença.
function Bots.level(cfg: any, role: Role, playerLevel: number, roll: number): number
	return math.max(1, playerLevel + cfg.Offset[role] + (if roll >= 0.5 then cfg.Spread[role] else 0))
end

-- Até que nível o bot sobe farmando: nunca além do que o papel dele permite perto deste jogador.
function Bots.cap(cfg: any, role: Role, playerLevel: number): number
	return math.max(1, playerLevel + cfg.Offset[role] + math.max(0, cfg.Spread[role]))
end

-- XP do farm: sobe os níveis que ele paga até `cap`. No teto a barra não acumula. need(nível) = XP do próximo.
function Bots.grow(level: number, xp: number, cap: number, need: (number) -> number): (number, number)
	while level < cap and xp >= need(level) do
		xp -= need(level)
		level += 1
	end
	return level, if level >= cap then 0 else xp
end

-- Pode ser atacado por bot? stillFor = segundos sem andar nem usar o PULL.
function Bots.canTarget(cfg: any, level: number, shielded: boolean, stillFor: number): boolean
	return level >= cfg.MinTargetLevel and not shielded and stillFor < cfg.IdleSeconds
end

function Bots.sight(cfg: any, radius: number): number
	return cfg.Sight.Base + radius * cfg.Sight.PerRadius
end

-- Muda `mind` e devolve o modo. distance = até o alvo (Weak: o jogador vivo mais perto; os outros: o mais perto que
-- pode ser atacado); nil = ninguém.
function Bots.think(cfg: any, role: Role, mind: Mind, now: number, distance: number?, sight: number): Mode
	local far = sight * cfg.Lose
	local function set(mode: Mode)
		if mind.Mode ~= mode then
			mind.Mode, mind.Since = mode, now
		end
	end
	if role == "Weak" then
		set(if distance and distance <= (if mind.Mode == "Flee" then far else sight) then "Flee" else "Wander")
	elseif mind.Mode == "Chase" then
		if distance == nil or distance > far or now - mind.Since >= cfg.Chase[role] then
			mind.RestUntil = now + cfg.Rest[role]
			set("Wander")
		end
	elseif distance and distance <= sight and now >= mind.RestUntil then
		set("Chase")
	end
	return mind.Mode
end

return Bots
