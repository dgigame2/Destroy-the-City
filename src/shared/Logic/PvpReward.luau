--!strict
-- Recompensa de derrubar outro tornado (pura): intervalo por dupla, id por derrota e bônus de XP de destruição.
-- Os registros ficam na memória de UM servidor (não há compartilhamento entre servidores).

local Tornado = if script then require(script.Parent.Tornado) else require("./Tornado")

local PvpReward = {}

export type Config = {
	DestroyBoost: { Share: number, Seconds: number },
	PairCooldown: number,
}

-- pairs: chave da dupla -> hora em que a recompensa volta. defeats: ids de derrota já pagos -> hora de expirar.
export type Ledger = { Pairs: { [string]: number }, Defeats: { [string]: number } }

function PvpReward.newLedger(): Ledger
	return { Pairs = {}, Defeats = {} }
end

-- Mesma chave nos dois sentidos (A vence B == B vence A).
function PvpReward.pairKey(a: number, b: number): string
	return `{math.min(a, b)}:{math.max(a, b)}`
end

-- Id único de uma derrota: vítima + contador de derrotas dela nesta sessão do servidor.
function PvpReward.defeatId(victimId: number, count: number): string
	return `{victimId}#{count}`
end

-- Esta derrota rende recompensa? Sim se o id ainda não foi pago e a dupla já passou do intervalo. Se sim, registra.
-- Ninguém ganha de si mesmo.
function PvpReward.claim(
	ledger: Ledger,
	cfg: Config,
	attackerId: number,
	victimId: number,
	defeatId: string,
	now: number
): boolean
	if attackerId == victimId or ledger.Defeats[defeatId] ~= nil then
		return false
	end
	local key = PvpReward.pairKey(attackerId, victimId)
	if (ledger.Pairs[key] or -math.huge) > now then
		return false
	end
	ledger.Pairs[key] = now + cfg.PairCooldown
	ledger.Defeats[defeatId] = now + cfg.PairCooldown
	return true
end

-- Apaga registros expirados (chamar de tempos em tempos).
function PvpReward.prune(ledger: Ledger, now: number)
	for key, expires in ledger.Pairs do
		if expires <= now then
			ledger.Pairs[key] = nil
		end
	end
	for key, expires in ledger.Defeats do
		if expires <= now then
			ledger.Defeats[key] = nil
		end
	end
end

-- No teto absoluto (último nível, último rebirth, barra cheia) o XP não cresce mais: bônus não serve.
function PvpReward.capped(cfg: Tornado.Config, level: number, xp: number, rebirths: number): boolean
	return level >= Tornado.maxLevel(cfg, rebirths)
		and rebirths >= Tornado.maxRebirths(cfg)
		and xp >= Tornado.xpToNext(cfg, level)
end

-- Fim do novo bônus, ou nil se não dá: já ativo (sem acumular/renovar) ou no teto.
function PvpReward.boostUntil(cfg: Config, activeUntil: number, now: number, atCap: boolean): number?
	if atCap or activeUntil > now then
		return nil
	end
	return now + cfg.DestroyBoost.Seconds
end

-- Multiplicador do XP de destruição (1 fora do bônus). Só a destruição usa isto.
function PvpReward.multiplier(cfg: Config, activeUntil: number, now: number): number
	return if activeUntil > now then 1 + cfg.DestroyBoost.Share else 1
end

return PvpReward
