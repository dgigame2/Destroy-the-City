--!strict
-- Compras permanentes no SERVIDOR (regras em Logic/Perks) e opções salvas do menu Settings.
-- Efeitos viram atributos do jogador, lidos por quem aplica:
--   PerkXp, PerkDamage (TornadoService/PvpService) · PerkScrap, PerkGears, PerkDrop (WindService)
--   PerkSpeed, AutoRebirth (TornadoService) · PerkCooldown (SkillService) · NameTag, Vip, Passes (cliente)

local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Perks = require(Shared.Logic.Perks)
local Settings = require(Shared.Logic.Settings)
local RateLimit = require(Shared.Logic.RateLimit)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)

local PerkService = {}

local BOOST_CHECK = 5 -- segundos entre as checagens do fim do boost
local CONFIRM_TRIES = 5

local passes: { [Player]: { [string]: boolean } } = {}
local buckets: { [Player]: RateLimit.Bucket } = {}

local function refresh(player: Player)
	local entry = PlayerData.get(player)
	if entry == nil then
		return
	end
	local owned = passes[player] or {}
	local r = Perks.compute(MonetizationConfig, entry.Perks, owned, os.time())
	player:SetAttribute("PerkXp", r.Xp)
	player:SetAttribute("PerkDamage", r.Damage)
	player:SetAttribute("PerkScrap", r.Scrap)
	player:SetAttribute("PerkGears", r.Gears)
	player:SetAttribute("PerkDrop", r.Drop)
	player:SetAttribute("PerkSpeed", r.Speed)
	player:SetAttribute("PerkCooldown", r.Cooldown)
	player:SetAttribute("AutoRebirth", r.AutoRebirth)
	player:SetAttribute("Vip", r.Vip)
	player:SetAttribute("NameTag", r.Tag)
	player:SetAttribute("Passes", HttpService:JSONEncode(owned))
	local w = PlayerData.wind(player)
	-- os slots ficam no save (o pass é permanente; reembolso não tira)
	if r.AllSlots and w and w.Slots < WindConfig.MaxSlots then
		w.Slots = WindConfig.MaxSlots
		PlayerData.publishWind(player)
	end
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

local function loadPasses(player: Player)
	for _, pass in MonetizationConfig.Passes do
		if pass.PassId == 0 then
			continue
		end
		task.spawn(function()
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)
			end)
			if ok and has then
				PerkService.grantPass(player, pass.Key, true)
			elseif not ok then
				warn("[PerkService] could not check game pass", pass.Key, has)
			end
		end)
	end
end

-- O aviso de compra do pass pode ser forjado pelo cliente: só vale o que o Roblox confirma.
local function confirmPass(player: Player, key: string, passId: number)
	for attempt = 1, CONFIRM_TRIES do
		local ok, has = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
		end)
		if ok and has then
			PerkService.grantPass(player, key, true)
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
	loadPasses(player)
end

local function onSettings(player: Player, value: unknown)
	local bucket = buckets[player] or RateLimit.new(1, 5, os.clock())
	buckets[player] = bucket
	local entry = PlayerData.get(player)
	if entry and RateLimit.take(bucket, os.clock()) then
		entry.Settings = Settings.sanitize(value) -- salva junto com o resto do perfil
	end
end

function PerkService.start()
	Remotes.event(Remotes.Names.Events.SaveSettings).OnServerEvent:Connect(onSettings)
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
	end)
	task.spawn(function()
		while true do
			task.wait(BOOST_CHECK)
			for _, player in Players:GetPlayers() do
				local entry = PlayerData.get(player)
				if entry and entry.Perks.BoostUntil > 0 and os.time() >= entry.Perks.BoostUntil then
					entry.Perks.BoostUntil = 0
					PlayerData.publishPerks(player) -- muda o atributo: refresh recalcula
				end
			end
		end
	end)
end

return PerkService
