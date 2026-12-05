--!strict
-- Vantagens compradas (puro, testável no Lune). O save guarda só o que veio de Developer Products
-- (bundles, starter, degrau do Forever XP, boost); game passes vêm do Roblox a cada entrada.

export type Data = {
	Bundles: { [string]: boolean }, -- chave do bundle
	Starter: boolean,
	Forever: number, -- degrau comprado (0 = nenhum)
	BoostUntil: number, -- os.time() em que o 2x XP do starter acaba
}

export type Result = {
	Xp: number, -- multiplicador
	Damage: number, -- multiplicador
	Scrap: number, -- multiplicador
	Gears: number, -- multiplicador
	Drop: number, -- multiplicador da chance
	Speed: number, -- +fração
	Cooldown: number, -- multiplicador da recarga da skill
	AllSlots: boolean,
	AutoRebirth: boolean,
	Vip: boolean,
	Tag: string, -- "" = sem name tag
}

local Perks = {}

function Perks.new(): Data
	return { Bundles = {}, Starter = false, Forever = 0, BoostUntil = 0 }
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
			end
		end
	end
	data.Starter = saved.Starter == true
	local forever = tonumber(saved.Forever) or 0
	if forever == forever then
		data.Forever = math.clamp(math.floor(forever), 0, #cfg.Forever)
	end
	local boost = tonumber(saved.BoostUntil) or 0
	if boost == boost and boost < math.huge then
		data.BoostUntil = math.max(0, math.floor(boost))
	end
	return data
end

-- Multiplicador final de XP = degrau do Forever x boost x (1 + soma dos +% fixos).
function Perks.compute(cfg: any, data: Data, passes: { [string]: boolean }, now: number): Result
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
	local boost = if now < data.BoostUntil then cfg.Starter.BoostMult else 1
	return {
		Xp = ladder * boost * (1 + xp),
		Damage = 1 + damage,
		Scrap = (1 + scrap) * (if passes.DoubleScrap then 2 else 1),
		Gears = if passes.DoubleGears then 2 else 1,
		Drop = if passes.LuckyDrops then cfg.LuckyDrops else 1,
		Speed = if passes.TurboWind then cfg.TurboWind else 0,
		Cooldown = if passes.QuickSkill then cfg.QuickSkill else 1,
		AllSlots = passes.AllSlots == true,
		AutoRebirth = passes.AutoRebirth == true,
		Vip = passes.VIP == true,
		Tag = tag,
	}
end

return Perks
