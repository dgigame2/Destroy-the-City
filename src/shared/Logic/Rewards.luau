--!strict
-- Recompensas grátis: estado dos presentes por tempo de jogo, bolinha vermelha e lugar do botão no HUD.
-- Puro (sem Instances), testado em tests/Rewards.spec.luau.

export type Gift = { Index: number, Seconds: number, State: string, Left: number } -- State: claimed | ready | locked
export type Goal = { Progress: number, Target: number, Claimed: boolean }
export type Snapshot = {
	LoginClaimable: boolean,
	Gifts: { Gift },
	Goals: { Goal },
	BonusReady: boolean?, -- prêmio por pegar as metas do dia
}

local Rewards = {}

export type DailyAutoState = {
	Returning: boolean,
	Loaded: boolean,
	LoadingGone: boolean,
	Tutorial: boolean,
	Claimable: boolean,
	WindowAllowed: boolean,
	AlreadyOpened: boolean,
}

-- O DAILY informativo abre apenas numa reentrada elegível, sem modificar o estado do prêmio.
function Rewards.dailyAutoOpen(s: DailyAutoState): boolean
	return s.Returning
		and s.Loaded
		and s.LoadingGone
		and not s.Tutorial
		and s.Claimable
		and s.WindowAllowed
		and not s.AlreadyOpened
end

-- Buff temporário começa somente quando a pessoa de fato pode jogar.
function Rewards.dailyCanClaim(claimed: boolean, hasBuff: boolean, aliveInMatch: boolean): boolean
	return not claimed and (not hasBuff or aliveInMatch)
end

-- Número do cartão da REWARDS: Scrap ou multiplicador do buff. Caixa fala pela imagem ("").
function Rewards.short(prize: { Scrap: number?, Crate: string?, Buff: any? }): string
	if prize.Crate then
		return ""
	elseif (prize.Scrap or 0) > 0 then
		return tostring(prize.Scrap)
	end
	return if prize.Buff then `{prize.Buff.Mult}x` else ""
end

-- "m:ss" (2:14). Negativo vira 0:00.
function Rewards.clock(seconds: number): string
	local total = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", total // 60, total % 60)
end

-- Estado de cada presente: já pego, pronto (tempo de jogo passou) ou travado (Left = segundos que faltam).
function Rewards.gifts(unlock: { number }, played: number, claimed: { boolean }): { Gift }
	local list = {}
	for i, seconds in unlock do
		local state = if claimed[i] then "claimed" elseif played >= seconds then "ready" else "locked"
		table.insert(list, {
			Index = i,
			Seconds = seconds,
			State = state,
			Left = if state == "locked" then seconds - played else 0,
		})
	end
	return list
end

-- O próximo presente a abrir: o travado com menos tempo faltando (nil = não resta nenhum travado).
function Rewards.nextGift(gifts: { Gift }): Gift?
	local best: Gift? = nil
	for _, gift in gifts do
		if gift.State == "locked" and (best == nil or gift.Left < best.Left) then
			best = gift
		end
	end
	return best
end

-- A barra usa a fracao real. O texto conta apenas os minutos completos.
function Rewards.goalProgress(kind: string?, progress: number, target: number): string
	local value = math.clamp(progress, 0, target)
	if kind == "Minutes" then
		return `{math.floor(value)} min`
	end
	if kind == "XpBar" then
		return `{math.floor(value / target * 100)}%`
	end
	return `{value} / {target}`
end

-- Linha curta do HUD: "ORBS 7/10", "PLAY 3/5 MIN", "XP BAR 40%".
function Rewards.goalShort(name: string, kind: string?, progress: number, target: number): string
	if kind == "XpBar" then
		return `{name} {Rewards.goalProgress(kind, progress, target)}`
	end
	local value = math.floor(math.clamp(progress, 0, target))
	return `{name} {value}/{target}{if kind == "Minutes" then " MIN" else ""}`
end

function Rewards.goalDone(goal: Goal): boolean
	return goal.Progress >= goal.Target
end

-- Segundos jogados agora: o servidor manda quanto valia no instante `at` e se segue contando (na partida).
function Rewards.played(played: number, at: number, counting: boolean, now: number): number
	return played + (if counting then math.max(now - at, 0) else 0)
end

-- "2x XP 10 MIN" (menos de 1 min em segundos).
function Rewards.buffText(buff: { Mult: number, Seconds: number }): string
	local time = if buff.Seconds < 60 then `{buff.Seconds} SEC` else `{math.floor(buff.Seconds / 60)} MIN`
	return `{buff.Mult}x XP {time}`
end

-- "+5% XP +50 SCRAP" / "1.5x XP 1 MIN" (xpBar = fração da barra; partes zeradas somem).
function Rewards.prizeText(
	xpBar: number,
	scrap: number,
	buff: { Mult: number, Seconds: number }?,
	crate: string?,
	gears: number?
): string
	local parts = {}
	if crate then
		table.insert(parts, "CRATE")
	end
	if xpBar > 0 then
		table.insert(parts, `+{math.floor(xpBar * 100 + 0.5)}% XP`)
	end
	if buff then
		table.insert(parts, Rewards.buffText(buff))
	end
	if scrap > 0 then
		table.insert(parts, `+{scrap} SCRAP`)
	end
	if gears and gears > 0 then
		table.insert(parts, `+{gears} GEARS`)
	end
	return table.concat(parts, " ")
end

-- Bolinha vermelha: login para pegar, presente pronto, meta cumprida ainda não coletada ou bônus das metas.
-- Quantos prêmios dá para pegar agora (número do selo do REWARDS).
function Rewards.prizeCount(snapshot: Snapshot): number
	local n = (if snapshot.LoginClaimable then 1 else 0) + (if snapshot.BonusReady then 1 else 0)
	for _, gift in snapshot.Gifts do
		if gift.State == "ready" then
			n += 1
		end
	end
	for _, goal in snapshot.Goals do
		if Rewards.goalDone(goal) and not goal.Claimed then
			n += 1
		end
	end
	return n
end

function Rewards.hasPrize(snapshot: Snapshot): boolean
	return Rewards.prizeCount(snapshot) > 0
end

-- Botão ao lado direito do painel de XP. Sem lugar ao lado (tela estreita): vai para baixo do painel, encostado
-- na direita da tela (o EVOLVE fica no centro e o SKIP à esquerda). Devolve o canto de cima à esquerda.
function Rewards.hudPlace(
	panelRight: number,
	panelTop: number,
	panelBottom: number,
	boxW: number,
	screenW: number,
	gap: number
): (number, number)
	if panelRight + gap + boxW + gap <= screenW then
		return panelRight + gap, panelTop
	end
	return math.max(screenW - boxW - gap, gap), panelBottom + gap
end

return Rewards
