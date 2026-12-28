--!strict
-- Vantagens compradas (puro, testável no Lune). O save guarda só o que veio de Developer Products
-- (bundles, starter, degrau do Forever XP, boost); game passes vêm do Roblox a cada entrada.

local FreeRewards = if script
	then require(script.Parent.Parent.Config.FreeSkinRewardConfig)
	else require("../Config/FreeSkinRewardConfig")

export type Data = {
	FreeSkins: { [string]: boolean },
	FreeSkinSeconds: number,
	Bundles: { [string]: boolean }, -- chave do bundle (Developer Product legado)
	PassBundleGrants: { [string]: boolean }, -- deduplica extras permanentes; não é prova de posse ativa
	EquippedSkin: string?, -- nil = original; uma compra por si só nunca equipa
	Starter: boolean,
	PaidScrap: boolean, -- já recebeu Scrap vindo de Robux: conta restrita com isto não abre caixa (server/PaidRandom)
	Forever: number, -- degrau comprado (0 = nenhum)
	BoostLeft: number, -- segundos de TEMPO DE JOGO que ainda faltam do 2x XP do starter (só desce com o jogador no servidor)
	TripleLeft: number, -- idem, do 3x XP do starter sem Scrap; enquanto dura, vale no lugar do 2x, que fica parado
	SprintTrial: boolean, -- já pegou o SPRINT grátis (uma vez por conta)
	SprintLeft: number, -- segundos de tempo de jogo que faltam do SPRINT grátis
	XpBoostLeft: number, -- idem, do dev product Boost x2 XP (soma com o do starter: multiplica por cima)
}

export type Result = {
	Xp: number, -- multiplicador
	Damage: number, -- multiplicador
	Scrap: number, -- multiplicador
	Gears: number, -- multiplicador
	Drop: number, -- multiplicador da chance
	Speed: number, -- +fração
	Cooldown: number, -- multiplicador da recarga da skill
	Vip: boolean,
	Tag: string, -- "" = sem name tag
	OrbReach: number, -- +studs para pegar orbs (ímã do VIP)
	BuffTime: number, -- multiplica a duração dos buffs de orb
	Goals: number, -- metas do dia a mais
	Login: number, -- multiplica a recompensa do login diário
}

local Perks = {}

function Perks.new(): Data
	return {
		Bundles = {},
		PassBundleGrants = {},
		FreeSkins = {},
		FreeSkinSeconds = 0,
		Starter = false,
		PaidScrap = false,
		Forever = 0,
		BoostLeft = 0,
		TripleLeft = 0,
		SprintTrial = false,
		SprintLeft = 0,
		XpBoostLeft = 0,
	}
end

function Perks.sanitize(cfg: any, saved: any): Data
	local data = Perks.new()
	if type(saved) ~= "table" then
		return data
	end
	if type(saved.Bundles) == "table" then
		for _, bundle in cfg.Bundles do
			if saved.Bundles[bundle.Key] == true then
				data.Bundles[bundle.Key] = true
				if type(bundle.Skin) == "string" and saved.EquippedSkin == bundle.Skin then
					data.EquippedSkin = bundle.Skin
				end
			end
		end
	end
	if type(saved.PassBundleGrants) == "table" then
		for _, bundle in cfg.Bundles do
			if saved.PassBundleGrants[bundle.Key] == true then
				data.PassBundleGrants[bundle.Key] = true
				if type(bundle.Skin) == "string" and saved.EquippedSkin == bundle.Skin then
					data.EquippedSkin = bundle.Skin
				end
			end
		end
	end
	if type(saved.FreeSkinSeconds) == "number" and math.abs(saved.FreeSkinSeconds) < math.huge then
		data.FreeSkinSeconds = math.clamp(saved.FreeSkinSeconds, 0, FreeRewards.Paintball.Seconds)
	end
	if type(saved.FreeSkins) == "table" and saved.FreeSkins.Paintball == true then
		data.FreeSkins.Paintball = true
		data.FreeSkinSeconds = FreeRewards.Paintball.Seconds
		if saved.EquippedSkin == "Paintball" then
			data.EquippedSkin = "Paintball"
		end
	end
	data.Starter = saved.Starter == true
	-- save de antes deste campo: o Starter Pack sempre deu Scrap
	data.PaidScrap = saved.PaidScrap == true or (saved.PaidScrap == nil and data.Starter)
	local forever = tonumber(saved.Forever) or 0
	if forever == forever then
		data.Forever = math.clamp(math.floor(forever), 0, #cfg.Forever)
	end
	local left = tonumber(saved.BoostLeft)
	if left == nil then
		-- save antigo (relógio real): o que restava vira tempo de jogo
		left = (tonumber(saved.BoostUntil) or 0) - os.time()
	end
	if left == left and left < math.huge then
		data.BoostLeft = math.clamp(math.floor(left), 0, cfg.Starter.BoostSeconds * 10)
	end
	local triple = tonumber(saved.TripleLeft) or 0
	if triple == triple and triple < math.huge then
		data.TripleLeft = math.clamp(math.floor(triple), 0, cfg.Starter.NoScrapBoost.Seconds)
	end
	data.SprintTrial = saved.SprintTrial == true
	local sprint = tonumber(saved.SprintLeft) or 0
	if data.SprintTrial and sprint == sprint and sprint < math.huge then
		data.SprintLeft = math.clamp(math.floor(sprint), 0, cfg.SprintTrial.Seconds)
	end
	local xpLeft = tonumber(saved.XpBoostLeft) or 0
	if xpLeft == xpLeft and xpLeft < math.huge then
		data.XpBoostLeft = math.clamp(math.floor(xpLeft), 0, cfg.XpBoost.MaxSeconds)
	end
	return data
end

-- Conta com item aleatório pago restrito: o Scrap de uma compra vira segundos de 2x XP, pelo mesmo valor em Robux.
function Perks.scrapAsBoost(cfg: any, scrap: number): number
	return math.ceil(scrap * cfg.XpBoost.Seconds / cfg.XpBoost.Scrap)
end

-- SPRINT grátis: `played` = segundos de jogo nesta sessão; `owned` = já tem o passe.
function Perks.sprintOffered(cfg: any, data: Data, played: number, owned: boolean, grace: number?): boolean
	local trial = cfg.SprintTrial
	return not owned and not data.SprintTrial and played >= trial.MinPlayed and played <= trial.MaxPlayed + (grace or 0)
end

function Perks.claimSprint(cfg: any, data: Data, played: number, owned: boolean): boolean
	if not Perks.sprintOffered(cfg, data, played, owned, cfg.SprintTrial.Grace) then
		return false
	end
	data.SprintTrial = true
	data.SprintLeft = cfg.SprintTrial.Seconds
	return true
end

function Perks.tickFreeSkin(data: Data, dt: number)
	if dt > 0 and dt < math.huge and not data.FreeSkins.Paintball then
		data.FreeSkinSeconds = math.min(FreeRewards.Paintball.Seconds, data.FreeSkinSeconds + dt)
	end
end

function Perks.claimFreeSkin(data: Data, key: unknown): (boolean, string)
	if key ~= "Paintball" then
		return false, "invalid_skin"
	end
	if data.FreeSkins.Paintball then
		return true, "already_claimed"
	end
	if data.FreeSkinSeconds < FreeRewards.Paintball.Seconds then
		return false, "not_ready"
	end
	data.FreeSkins.Paintball = true
	return true, "claimed"
end

-- Rebirths depois de entregar o Starter Pack: quem tem 0 vai para 1 (abre OBJECTS, que o slot extra do pack precisa);
-- quem já tem 1+ fica como está. Nunca reduz, então comprar de novo não muda nada.
function Perks.starterRebirth(rebirths: number): number
	return math.max(rebirths, 1)
end

-- Gasta `dt` segundos de tempo de jogo do boost (dt limitado: um engasgo do servidor não come o boost todo).
function Perks.tickBoost(left: number, dt: number): number
	return math.max(0, left - math.clamp(dt, 0, 60))
end

-- Soma uma compra do Boost x2 XP. Devolve (segundos novos, segundos que não couberam no teto).
function Perks.addXpBoost(cfg: any, left: number, seconds: number): (number, number)
	local total = left + seconds
	local new = math.min(total, cfg.XpBoost.MaxSeconds)
	return new, total - new
end

-- Multiplicador final de XP = degrau do Forever x boost do starter x Boost x2 XP x (1 + soma dos +% fixos).
function Perks.compute(cfg: any, data: Data, passes: { [string]: boolean }, _now: number?): Result
	local xp, damage, scrap = 0, 0, 0
	local tag, priority = "", 0
	for _, bundle in cfg.Bundles do
		if data.Bundles[bundle.Key] then
			xp += bundle.Xp
			damage += bundle.Damage
			scrap += bundle.Scrap
			if bundle.Priority > priority then
				tag, priority = bundle.Label, bundle.Priority
			end
		end
	end
	if data.Starter and priority < 1 then
		tag, priority = cfg.Starter.Label, 1
	end
	if passes.VIP then
		xp += cfg.VipXp
		if priority == 0 then
			tag = "VIP"
		end
	end
	local step = cfg.Forever[data.Forever]
	local ladder = if step then step.Mult else 1
	local boost = if data.TripleLeft > 0
		then cfg.Starter.NoScrapBoost.Mult
		elseif data.BoostLeft > 0 then cfg.Starter.BoostMult
		else 1
	local paidBoost = if data.XpBoostLeft > 0 then cfg.XpBoost.Mult else 1
	local vip = passes.VIP == true
	return {
		Xp = ladder * boost * paidBoost * (1 + xp),
		Damage = 1 + damage,
		Scrap = (1 + scrap) * (if passes.DoubleScrap then 2 else 1),
		Gears = if passes.DoubleGears then 2 else 1,
		Drop = if passes.LuckyDrops then cfg.LuckyDrops else 1,
		Speed = if passes.TurboWind or data.SprintLeft > 0 then cfg.TurboWind else 0,
		Cooldown = if passes.QuickSkill then cfg.QuickSkill else 1,
		Vip = vip,
		Tag = if data.Bundles.BundleCandy and data.Bundles.BundleDragon then cfg.CombinedBundleTag else tag,
		OrbReach = if vip then cfg.Vip.OrbReach else 0,
		BuffTime = if vip then cfg.Vip.BuffTime else 1,
		Goals = if vip then cfg.Vip.ExtraGoals else 0,
		Login = if vip then cfg.Vip.LoginMult else 1,
	}
end

return Perks
