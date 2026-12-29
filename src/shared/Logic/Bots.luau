--!strict
-- Regras dos bots (puras): quantos, de que nível, quando mudam de nível, quem pode ser caçado e o que cada papel faz.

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

-- Nível para o qual o bot vai agora, sem sair do lugar: sobe um por vez; se o jogador voltou (rebirth), desce de uma vez.
function Bots.follow(level: number, wanted: number): number
	if math.abs(level - wanted) <= 1 then
		return level
	end
	return if wanted > level then level + 1 else wanted
end

-- Pode ser caçado sem ter batido no bot? stillFor = segundos sem andar nem usar o PULL.
function Bots.canHunt(cfg: any, level: number, stillFor: number): boolean
	return level >= cfg.Hunt.MinLevel and stillFor < cfg.Hunt.IdleSeconds
end

-- Nota de um lugar para onde ir: primeiro longe dos outros tornados (até Apart), depois perto de quem vai (travel).
function Bots.spread(cfg: any, nearestOther: number, travel: number): number
	return math.min(nearestOther, cfg.Apart) * 10 - travel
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
