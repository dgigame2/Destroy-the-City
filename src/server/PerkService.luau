--!strict
-- Compras permanentes no SERVIDOR (regras em Logic/Perks) e opções salvas do menu Settings.
-- Efeitos viram atributos do jogador, lidos por quem aplica:
--   PerkXp, PerkDamage (TornadoService/PvpService) · PerkScrap, PerkGears, PerkDrop (WindService)
--   PerkSpeed (TornadoService) · PerkCooldown (SkillService) · NameTag, Vip, Passes (cliente)
--   VIP ampliado: PerkOrbReach, PerkBuffTime (OrbService) · PerkQuestPay (RetentionService) · PerkLogin (WindService)
--   PassesReady = true quando a checagem dos game passes da entrada terminou (o login espera por ele).

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Perks = require(Shared.Logic.Perks)
local Titles = require(Shared.Logic.Titles)
local Settings = require(Shared.Logic.Settings)
local TornadoSkins = require(Shared.Logic.TornadoSkins)
local TornadoSkinConfig = require(Shared.Config.TornadoSkinConfig)
local RateLimit = require(Shared.Logic.RateLimit)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(Shared.Remotes)

local GiftStore = require(script.Parent.GiftStore)
local Grants = require(script.Parent.Grants)
local PlayerData = require(script.Parent.PlayerData)
local Loop = require(script.Parent.Loop)

local PerkService = {}

local BOOST_CHECK = 5 -- segundos entre as checagens do fim do boost
local CONFIRM_TRIES = 5
local LOAD_TRIES = 6 -- ao entrar: UserOwnsGamePassAsync falha de vez em quando; espera 3, 6, 9... s entre as tentativas

local passes: { [Player]: { [string]: boolean } } = {}
local buckets: { [Player]: RateLimit.Bucket } = {}
local skinBuckets: { [Player]: RateLimit.Bucket } = {}
local rewardBuckets: { [Player]: RateLimit.Bucket } = {}
local sprintBuckets: { [Player]: RateLimit.Bucket } = {}
local sprintOff: { [Player]: boolean } = {} -- desligou o SPRINT no HUD (só nesta sessão; quem tem o passe entra com ele ligado)

local sprintPlayed: { [Player]: number } = {} -- segundos em jogo nesta sessão (janela do SPRINT grátis)

local function refresh(player: Player)
	local entry = PlayerData.get(player)
	if entry == nil then
		return
	end
	local owned = passes[player] or {}
	local effective = PlayerData.effectivePerks(player) or entry.Perks
	local r = Perks.compute(MonetizationConfig, effective, owned)
	player:SetAttribute("PerkXp", r.Xp)
	player:SetAttribute("PerkDamage", r.Damage)
	player:SetAttribute("PerkScrap", r.Scrap)
	player:SetAttribute("PerkGears", r.Gears)
	player:SetAttribute("PerkDrop", r.Drop)
	player:SetAttribute("PerkSpeed", if sprintOff[player] then 0 else r.Speed)
	player:SetAttribute("PerkCooldown", r.Cooldown)
	player:SetAttribute("Vip", r.Vip)
	player:SetAttribute("PerkOrbReach", r.OrbReach)
	player:SetAttribute("PerkBuffTime", r.BuffTime)
	player:SetAttribute("PerkQuestPay", r.QuestPay)
	player:SetAttribute("PerkLogin", r.Login)
	player:SetAttribute("FastEvolve", if owned.FastEvolve and Settings.fast(entry.Settings) then true else nil)
	-- título escolhido no INDEX > COSMETICS (só vale se o jogador o tem); sem escolha, o de maior prioridade (= r.Tag)
	local chosen = if entry.Settings then (entry.Settings :: any).Title else nil
	player:SetAttribute("NameTag", Titles.resolve(Titles.list(MonetizationConfig, effective, owned), chosen))
	local equipped = entry.Perks.EquippedSkin
	player:SetAttribute(
		TornadoSkinConfig.Attribute,
		if TornadoSkins.canEquip(
				TornadoSkinConfig,
				MonetizationConfig.Bundles,
				effective.Bundles,
				equipped,
				effective.FreeSkins
			)
			then equipped
			else TornadoSkinConfig.Default
	)
	player:SetAttribute("Passes", HttpService:JSONEncode(owned))
end

-- A escolha salva é estritamente cosmética: não altera compras nem efeitos do bundle.
function PerkService.equipTornadoSkin(player: Player, requested: unknown): (boolean, string?)
	if type(requested) ~= "string" then
		return false, "invalid_skin"
	end
	if requested ~= TornadoSkinConfig.Default and TornadoSkinConfig.Models[requested] == nil then
		return false, "invalid_skin"
	end
	local entry = PlayerData.get(player)
	if not entry then
		return false, "profile_unavailable"
	end
	local effective = PlayerData.effectivePerks(player) or entry.Perks
	if
		not TornadoSkins.canEquip(
			TornadoSkinConfig,
			MonetizationConfig.Bundles,
			effective.Bundles,
			requested,
			effective.FreeSkins
		)
	then
		return false, "not_owned"
	end
	entry.Perks.EquippedSkin = if requested == TornadoSkinConfig.Default then nil else requested
	player:SetAttribute(TornadoSkinConfig.Attribute, requested)
	return true
end

local function onEquipTornadoSkin(player: Player, requested: unknown): (boolean, string?)
	local now = os.clock()
	local bucket = skinBuckets[player] or RateLimit.new(1, 3, now)
	skinBuckets[player] = bucket
	if not RateLimit.take(bucket, now) then
		return false, "rate_limited"
	end
	return PerkService.equipTornadoSkin(player, requested)
end

function PerkService.hasPass(player: Player, key: string): boolean
	return passes[player] ~= nil and passes[player][key] == true
end

-- Compra confirmada pelo Roblox (ou comando de teste).
function PerkService.grantPass(player: Player, key: string, on: boolean)
	local owned = passes[player]
	if owned then
		owned[key] = on or nil
		refresh(player)
	end
end

-- Confere um game pass na entrada (UserOwnsGamePassAsync falha às vezes: tenta de novo, nunca guarda "false" de erro).
local function checkPass(player: Player, pass: MonetizationConfig.Pass)
	for attempt = 1, LOAD_TRIES do
		local ok, has = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)
		end)
		if ok then
			if has then
				PerkService.grantPass(player, pass.Key, true)
			end
			return
		end
		task.wait(attempt * 3) -- falhou: espera mais a cada vez (quem comprou não pode ficar sem o pass)
		if player.Parent == nil then
			return
		end
	end
	warn("[PerkService] could not check game pass after retries", pass.Key, player.UserId)
end

-- Passes que ganhou de presente (GiftService). Falha de leitura tenta de novo, igual ao checkPass.
local function checkGifts(player: Player)
	for attempt = 1, LOAD_TRIES do
		local gifts = GiftStore.read(player.UserId)
		if gifts then
			for key in gifts do
				PerkService.grantPass(player, key, true)
				task.spawn(Grants.social, player, key)
			end
			return
		end
		if RunService:IsStudio() then
			break -- Studio sem acesso ao DataStore: não segura o PassesReady
		end
		task.wait(attempt * 3)
		if player.Parent == nil then
			return
		end
	end
	warn("[PerkService] could not read gifted passes after retries", player.UserId)
end

local function loadPasses(player: Player)
	-- espera o save: depois do /resetdata os passes da conta são ignorados
	local waited = 0
	while PlayerData.get(player) == nil and player.Parent and waited < 20 do
		waited += task.wait(0.2)
	end
	local saved = PlayerData.get(player)
	if saved and saved.NoPasses then
		player:SetAttribute("PassesReady", true)
		return
	end
	local pending = 1
	local function done()
		pending -= 1
		if pending == 0 then
			player:SetAttribute("PassesReady", true)
		end
	end
	for _, pass in MonetizationConfig.Passes do
		if pass.PassId ~= 0 then
			pending += 1
			task.spawn(function()
				checkPass(player, pass)
				done()
			end)
		end
	end
	task.spawn(function()
		checkGifts(player)
		done()
	end)
end

-- O aviso de compra do pass pode ser forjado pelo cliente: só vale o que o Roblox confirma.
local function confirmPass(player: Player, key: string, passId: number)
	for attempt = 1, CONFIRM_TRIES do
		local ok, has = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok and has then
			local entry = PlayerData.get(player)
			if entry then
				entry.NoPasses = false -- comprou de verdade: os passes voltam a valer
			end
			PerkService.grantPass(player, key, true)
			task.spawn(Grants.social, player, key) -- banner "just bought" para os outros
			-- cartão de prêmio + som (o cliente toca `Reward`), igual aos dev products
			for _, pass in MonetizationConfig.Passes do
				if pass.Key == key then
					Remotes.event(Remotes.Names.Events.RewardGranted)
						:FireClient(player, pass.Name, "★", true, key, "buy")
				end
			end
			return
		end
		task.wait(attempt * 2)
	end
	warn("[PerkService] purchase not confirmed yet, applies on next join:", key, player.UserId)
end

local function onPlayer(player: Player)
	passes[player] = {}
	player:GetAttributeChangedSignal("Perks"):Connect(function()
		refresh(player)
	end)
	refresh(player)
	task.spawn(loadPasses, player)
end

local function onSettings(player: Player, value: unknown)
	local bucket = buckets[player] or RateLimit.new(1, 5, os.clock())
	buckets[player] = bucket
	local entry = PlayerData.get(player)
	if entry and RateLimit.take(bucket, os.clock()) then
		entry.Settings = Settings.sanitize(value) -- salva junto com o resto do perfil
		refresh(player) -- o título escolhido muda o name tag na hora
	end
end

-- Botão SPRINT do HUD. O cliente lê o estado em PerkSpeed (> 0 = ligado).
local function onSprint(player: Player, on: unknown)
	local now = os.clock()
	local bucket = sprintBuckets[player] or RateLimit.new(4, 8, now)
	sprintBuckets[player] = bucket
	if type(on) ~= "boolean" or not RateLimit.take(bucket, now) then
		return
	end
	local entry = PlayerData.get(player)
	if not PerkService.hasPass(player, "TurboWind") and not (entry and entry.Perks.SprintLeft > 0) then
		return
	end
	sprintOff[player] = if on then nil else true
	refresh(player)
end

-- SPRINT grátis (26/12): SprintOffer = pode pegar agora; SprintTrialLeft = segundos que faltam (nil = sem teste).
local function publishSprint(player: Player)
	local entry = PlayerData.get(player)
	if entry == nil then
		return
	end
	local owned = PerkService.hasPass(player, "TurboWind")
	player:SetAttribute(
		"SprintOffer",
		player:GetAttribute("PassesReady") == true
			and Perks.sprintOffered(MonetizationConfig, entry.Perks, sprintPlayed[player] or 0, owned)
	)
	local left = entry.Perks.SprintLeft
	player:SetAttribute("SprintTrialLeft", if left > 0 and not owned then math.ceil(left) else nil)
end

local function onClaimSprint(player: Player): boolean
	local now = os.clock()
	local bucket = rewardBuckets[player] or RateLimit.new(1, 3, now)
	rewardBuckets[player] = bucket
	if not RateLimit.take(bucket, now) or player:GetAttribute("PassesReady") ~= true then
		return false
	end
	sprintOff[player] = nil -- entra ligado
	local ok = PlayerData.claimSprint(player, sprintPlayed[player] or 0, PerkService.hasPass(player, "TurboWind"))
	if ok then
		publishSprint(player)
	end
	return ok
end

-- Comando de teste: a conta volta a poder pegar o SPRINT grátis, já com o tempo mínimo de jogo.
function PerkService.resetSprintTrial(player: Player)
	local entry = PlayerData.get(player)
	if entry then
		entry.Perks.SprintTrial, entry.Perks.SprintLeft = false, 0
		sprintPlayed[player] = MonetizationConfig.SprintTrial.MinPlayed
		PlayerData.publishPerks(player)
		publishSprint(player)
	end
end

local function onClaimFreeSkin(player: Player, requested: unknown): (boolean, string)
	local now = os.clock()
	local bucket = rewardBuckets[player] or RateLimit.new(1, 3, now)
	rewardBuckets[player] = bucket
	if not RateLimit.take(bucket, now) then
		return false, "rate_limited"
	end
	if requested ~= "Paintball" then
		return false, "invalid_skin"
	end
	return PlayerData.claimFreeSkin(player, requested)
end

function PerkService.start()
	Remotes.event(Remotes.Names.Events.SaveSettings).OnServerEvent:Connect(onSettings)
	Remotes.event(Remotes.Names.Events.Sprint).OnServerEvent:Connect(onSprint)
	Remotes.func(Remotes.Names.Functions.EquipSkin).OnServerInvoke = onEquipTornadoSkin
	Remotes.func(Remotes.Names.Functions.ClaimTornadoSkinReward).OnServerInvoke = onClaimFreeSkin
	Remotes.func(Remotes.Names.Functions.ClaimSprintTrial).OnServerInvoke = onClaimSprint
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for _, pass in MonetizationConfig.Passes do
			if pass.PassId ~= 0 and pass.PassId == passId then
				task.spawn(confirmPass, player, pass.Key, pass.PassId)
			end
		end
	end)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		passes[player] = nil
		buckets[player] = nil
		skinBuckets[player] = nil
		rewardBuckets[player] = nil
		sprintBuckets[player] = nil
		sprintOff[player] = nil
		sprintPlayed[player] = nil
	end)
	local sprintClock = os.clock()
	Loop.every("PerkService.sprint", 1, function()
		local now = os.clock()
		local dt = now - sprintClock
		sprintClock = now
		for _, player in Players:GetPlayers() do
			local entry = PlayerData.get(player)
			if entry and player:GetAttribute("InMatch") == true then
				sprintPlayed[player] = (sprintPlayed[player] or 0) + dt
				if entry.Perks.SprintLeft > 0 then
					entry.Perks.SprintLeft = Perks.tickBoost(entry.Perks.SprintLeft, dt)
					if entry.Perks.SprintLeft == 0 then
						PlayerData.publishPerks(player) -- muda o atributo: refresh desliga o SPRINT
					end
				end
				publishSprint(player)
			end
		end
	end)
	-- 2x XP do Starter Pack e Boost x2 XP: gastam TEMPO DE JOGO (só desce com o jogador no servidor)
	local last = os.clock()
	Loop.every("PerkService", BOOST_CHECK, function()
		local now = os.clock()
		local dt = now - last
		last = now
		for _, player in Players:GetPlayers() do
			local entry = PlayerData.get(player)
			if entry and entry.Perks.TripleLeft > 0 then
				entry.Perks.TripleLeft = Perks.tickBoost(entry.Perks.TripleLeft, dt)
				if entry.Perks.TripleLeft == 0 then
					PlayerData.publishPerks(player)
				end
			elseif entry and entry.Perks.BoostLeft > 0 then
				entry.Perks.BoostLeft = Perks.tickBoost(entry.Perks.BoostLeft, dt)
				if entry.Perks.BoostLeft == 0 then
					PlayerData.publishPerks(player) -- muda o atributo: refresh recalcula
				end
			end
			-- Boost x2 XP pago: mesmo relógio de tempo de jogo
			if entry and entry.Perks.XpBoostLeft > 0 then
				entry.Perks.XpBoostLeft = Perks.tickBoost(entry.Perks.XpBoostLeft, dt)
				if entry.Perks.XpBoostLeft == 0 then
					PlayerData.publishPerks(player)
				end
			end
		end
	end)
end

return PerkService
