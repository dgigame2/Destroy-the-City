--!strict
-- Regras dos bots (puras): quantos, de que nível, quando mudam de nível, quem pode ser caçado e o que cada papel faz.

local Bots = {}

export type Role = "Weak" | "Equal" | "Strong"
export type Mode = "Wander" | "Flee" | "Chase"
export type Mind = { Mode: Mode, Since: number, RestUntil: number }

function Bots.count(cfg: any, players: number): number
	return if players <= 0 then 0 else math.clamp(cfg.Rivals - (players - 1), 0, #cfg.Roles)
end

-- top = trava de segurança dos níveis infinitos (TornadoConfig.Infinite.MaxLevel).
function Bots.level(cfg: any, role: Role, playerLevel: number, top: number): number
	local level = if role == "Strong"
		then math.max(cfg.StrongFrom, playerLevel + cfg.StrongAhead)
		else playerLevel + cfg.Offset[role]
	return math.clamp(level, 1, top)
end

-- Nível para o qual o bot vai agora, sem sair do lugar: sobe um por vez; se o jogador voltou (rebirth), desce de uma vez.
function Bots.follow(level: number, wanted: number): number
	return if wanted > level then level + 1 else wanted
end

-- Segundos até o próximo bot mudar de nível. behind = níveis de atraso do mais atrasado: quanto mais, menos espera. roll 0..1.
function Bots.growWait(cfg: any, behind: number, roll: number): number
	return (cfg.Grow.Min + (cfg.Grow.Max - cfg.Grow.Min) * roll) / math.max(behind, 1)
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
