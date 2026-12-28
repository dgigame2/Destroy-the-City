--!strict
-- Matemática do PvP entre tornados (pura). Números em Config/PvpConfig.

local Tornado = if script then require(script.Parent.Tornado) else require("./Tornado")
local Pvp = {}

export type Config = {
	Hp: { Base: number, Growth: number },
	Burst: {
		Cooldown: number,
		Reach: number,
		ReachExtra: number,
		HpShare: number,
		CitySeconds: number,
	},
	Pull: {
		TapSeconds: number,
		MaxHold: number,
		HoldReach: number,
		HoldSpeed: number,
		SlowAfter: number,
		PullSeconds: number,
		PlayerStuds: number,
		ImmuneSeconds: number,
		WideReach: number,
		Orbs: number,
		Hold: { Seconds: number, HpShare: number, City: number, ImmuneSeconds: number, Orbs: number, Debris: number },
		MaxCharging: number,
	},
	TouchTap: { SlopPx: number, TapSeconds: number },
	Shield: { Spawn: number },
	Regen: { Delay: number, Share: number },
	DestroyBoost: { Share: number, Seconds: number },
	PairCooldown: number,
	RebirthGap: number,
	DeathXpLoss: number,
	LevelGap: number,
	FreeFightLevel: number,
	FightSeconds: number,
	NoticeEvery: number,
}

-- Os dois podem lutar? Diferença máxima de LevelGap níveis e RebirthGap rebirths (inclusive, nos dois sentidos).
-- Com os dois em FreeFightLevel ou acima, a diferença de nível não importa.
-- fightLeft = segundos que ainda restam da briga em andamento (<= 0: nenhuma). Servidor e tag na tela usam esta regra.
function Pvp.canFight(
	cfg: Config,
	a: number,
	b: number,
	fightLeft: number,
	rebirthsA: number?,
	rebirthsB: number?
): boolean
	local levels = math.abs(a - b) <= cfg.LevelGap or math.min(a, b) >= cfg.FreeFightLevel
	return (levels and math.abs((rebirthsA or 0) - (rebirthsB or 0)) <= cfg.RebirthGap) or fightLeft > 0
end

-- Tutorial não terminado (done == false; nil = ainda sem save, não protege): não apanha nem ataca jogadores.
-- Retorna "attacker" (quem ataca está aprendendo: bloqueia sem aviso), "victim" (a vítima: avisa) ou nil (livre).
function Pvp.learning(attackerDone: boolean?, victimDone: boolean?): ("attacker" | "victim")?
	if attackerDone == false then
		return "attacker"
	elseif victimDone == false then
		return "victim"
	end
	return nil
end

-- Atributo (nos dois jogadores) com a hora do servidor em que a briga com o outro acaba.
function Pvp.fightKey(userId: number): string
	return `Fight_{userId}`
end

function Pvp.maxHp(cfg: Config, level: number): number
	return cfg.Hp.Base * cfg.Hp.Growth ^ (level - 1)
end

-- Derrota por jogador: XP da barra depois da perda e quanto foi perdido (arredonda a perda, nunca passa do XP,
-- nunca negativo). O nível não muda.
function Pvp.xpAfterDeath(cfg: Config, xp: number): (number, number)
	local have = math.max(0, xp)
	local lost = math.min(have, math.floor(have * cfg.DeathXpLoss + 0.5))
	return have - lost, lost
end

-- SÓ para morte sem jogador (/kill, reset). Derrota em PvP usa xpAfterDeath (nunca cai de nível).
function Pvp.levelAfterDeath(level: number, xp: number): number
	return if xp <= 0 then math.max(1, level - 1) else level
end

function Pvp.regen(cfg: Config, hp: number, maxHp: number, sinceHit: number, dt: number): number
	if sinceHit < cfg.Regen.Delay or hp <= 0 then
		return hp
	end
	return math.min(maxHp, hp + maxHp * cfg.Regen.Share * dt)
end

-- Mantém a mesma porcentagem de vida quando a vida máxima muda (subir de nível / rebirth).
function Pvp.rescale(hp: number, oldMax: number, newMax: number): number
	if oldMax <= 0 then
		return newMax
	end
	return math.clamp(hp / oldMax * newMax, 0, newMax)
end

-- Direção (x, z) vinda do cliente: números finitos e não nulos, normalizada. nil = inválida.
function Pvp.direction(x: any, z: any): (number?, number?)
	if type(x) ~= "number" or type(z) ~= "number" then
		return nil, nil
	end
	local length = math.sqrt(x * x + z * z)
	if length ~= length or length < 1e-6 or length == math.huge then
		return nil, nil
	end
	return x / length, z / length
end

-- O alvo (tx, tz) está no cone à frente de (ox, oz) na direção unitária (dx, dz)?
function Pvp.inFront(
	ox: number,
	oz: number,
	dx: number,
	dz: number,
	tx: number,
	tz: number,
	reach: number,
	minDot: number
): boolean
	local vx, vz = tx - ox, tz - oz
	local distance = math.sqrt(vx * vx + vz * vz)
	if distance > reach then
		return false
	end
	if distance < 1e-3 then
		return true
	end
	return (vx * dx + vz * dz) / distance >= minDot
end

-- PULL acerta a vítima (de qualquer lado)? Alcance até o CENTRO dela = raio do atacante x Reach + ReachExtra + raio da
-- vítima (antes era centro a centro sem o raio da vítima: tornados que se encostavam não se acertavam a partir do ~L5).
function Pvp.burstHits(
	cfg: Config,
	ox: number,
	oz: number,
	tx: number,
	tz: number,
	attackerRadius: number,
	victimRadius: number,
	charge: number
): boolean
	local reach = Pvp.pullReach(cfg, attackerRadius, charge, false) + victimRadius
	return (tx - ox) ^ 2 + (tz - oz) ^ 2 <= reach * reach
end

-- PULL: carga 0..1 pelo tempo segurado (segundos do servidor). Até TapSeconds = toque (0); MaxHold = cheia (1).
-- Valor inválido (não número, NaN, negativo) vira 0.
function Pvp.pullCharge(cfg: Config, held: any): number
	if type(held) ~= "number" or held ~= held then
		return 0
	end
	local p = cfg.Pull
	return math.clamp((held - p.TapSeconds) / (p.MaxHold - p.TapSeconds), 0, 1)
end

-- Toque na tela é um tap (e não arrasto de câmera / segurar)? Moveu pouco e soltou rápido.
function Pvp.isTap(cfg: Config, movedPx: number, seconds: number): boolean
	return movedPx <= cfg.TouchTap.SlopPx and seconds <= cfg.TouchTap.TapSeconds
end

-- Multiplicador de velocidade ao segurar: 1 até SlowAfter segundos (toque rápido não desacelera), HoldSpeed depois.
function Pvp.pullSpeed(cfg: Config, held: any): number
	if type(held) ~= "number" or held ~= held or held <= cfg.Pull.SlowAfter then
		return 1
	end
	return cfg.Pull.HoldSpeed
end

-- Zera a recarga das skills? Só quando o tornado muda para uma forma MAIOR que a maior já usada desde o último
-- rebirth (best), ou ao dar REBIRTH (a forma volta à primeira). Subir de nível dentro da mesma forma não zera;
-- cair de forma (morte) e voltar também não (trava contra "ir e voltar" para zerar a recarga).
-- Devolve (zera?, nova maior forma).
function Pvp.formReset(best: number, form: number, rebirthed: boolean): (boolean, number)
	if rebirthed then
		return true, form
	end
	if form > best then
		return true, form
	end
	return false, best
end

-- Segurando há `held` segundos: já está puxando? (até TapSeconds pode ser só um toque)
function Pvp.pullHolding(cfg: Config, held: number): boolean
	return held > cfg.Pull.TapSeconds and held <= cfg.Pull.MaxCharging
end

-- Alcance do PULL em studs a partir do centro, com a carga 0..1. wide = cidade, pessoas, destroços e orbs; senão, jogadores.
function Pvp.pullReach(cfg: Config, radius: number, charge: number, wide: boolean): number
	return (radius * cfg.Burst.Reach + cfg.Burst.ReachExtra)
		* (1 + (cfg.Pull.HoldReach - 1) * charge)
		* (if wide then cfg.Pull.WideReach else 1)
end

-- O retângulo {minX, minZ, maxX, maxZ} toca o cone? Confere o ponto da caixa mais perto da origem, do eixo e dos lados.
function Pvp.coneBox(
	ox: number,
	oz: number,
	dx: number,
	dz: number,
	reach: number,
	minDot: number,
	box: { number }
): boolean
	local side = math.sqrt(1 - minDot * minDot)
	for _, turn in { 0, side, -side } do
		local c = if turn == 0 then 1 else minDot
		local rx, rz = dx * c - dz * turn, dz * c + dx * turn
		for _, t in { 0, 0.5, 1 } do
			local x = math.clamp(ox + rx * reach * t, box[1], box[3])
			local z = math.clamp(oz + rz * reach * t, box[2], box[4])
			if Pvp.inFront(ox, oz, dx, dz, x, z, reach + 1e-6, minDot - 1e-6) then
				return true
			end
		end
	end
	return false
end

-- Puxa este tornado? Só do mesmo nível ou menor, e se a imunidade de puxão (immuneLeft segundos) acabou.
function Pvp.canPullPlayer(attackerLevel: number, victimLevel: number, immuneLeft: number): boolean
	return victimLevel <= attackerLevel and immuneLeft <= 0
end

-- Quantos studs puxar a vítima: até PlayerStuds, sem passar da borda do funil de quem puxa.
function Pvp.pullStuds(cfg: Config, distance: number, attackerRadius: number): number
	return math.clamp(distance - attackerRadius, 0, cfg.Pull.PlayerStuds)
end

-- Tela de morte: quanto da barra já tinha (0..100, inteiro) e se já dava para EVOLVE (XP junta além da barra).
function Pvp.deathProgress(tornado: Tornado.Config, level: number, xp: number): (number, boolean)
	local need = Tornado.xpToNext(tornado, level)
	return math.floor(math.clamp(xp / need, 0, 1) * 100), xp >= need
end

return Pvp
