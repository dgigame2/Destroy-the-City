--!strict
-- In-game promotional stock for limited passes. Roblox purchases outside this entry are still honored.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.MonetizationConfig)
local Ledger = require(Shared.Logic.LimitedPassLedger)
local Inventory = require(Shared.Logic.BundleInventory)
local RateLimit = require(Shared.Logic.RateLimit)
local Remotes = require(Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Grants = require(script.Parent.Grants)

type Bundle = Monetization.Bundle
type Pending = { Bundle: Bundle, Token: string }
local Service = {}
local LEASE_SECONDS = 600
local RECHECK_SECONDS = 90
local CACHE_SECONDS = 20
local CONFIRM_TRIES = 5
local pending: { [Player]: Pending } = {}
local busy: { [Player]: boolean } = {}
local rate: { [Player]: RateLimit.Bucket } = {}
local tallied: { [Player]: { [string]: boolean } } = {}
local snapshots: { [string]: { At: number, State: Ledger.State } } = {}

local function openStore(name: string): DataStore?
	local ok, found = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	return if ok then found else nil
end

local studio = RunService:IsStudio()
local stock = openStore(if studio then "LimitedBundlePassStock_Studio2" else "LimitedBundlePassStock_v2") -- v2 (24/12): zera as compras de teste
local legacy = openStore(if studio then "BundleSold_Studio2" else "BundleSold_v2")
local function key(bundle: Bundle): string
	return bundle.Key .. ":" .. tostring(bundle.GamePassId)
end
local function byKey(requested: unknown): Bundle?
	if type(requested) ~= "string" then
		return nil
	end
	for _, bundle in Monetization.Bundles do
		if bundle.PassMode and bundle.Key == requested then
			return bundle
		end
	end
	return nil
end
local function configured(bundle: Bundle): boolean
	return Ledger.availableId(bundle.GamePassId, bundle.Key, Monetization.Bundles, Monetization.Passes)
end

local function previousSales(bundle: Bundle): number?
	local store = legacy
	if not store then
		return nil
	end
	local ok, value = pcall(function()
		return store:GetAsync(bundle.Key)
	end)
	if not ok then
		return nil
	end
	return if value == nil then 0 else Inventory.count(value)
end
local function ownership(player: Player, id: number): boolean?
	local ok, value = pcall(function()
		-- The current Creator guide distinguishes Owned from Active (free trial).
		-- No fallback to UserOwnsGamePassAsync: it is not proof of permanent purchase.
		return (MarketplaceService :: any):GetPassOwnershipAsync(player, id)
	end)
	return Ledger.confirmedOwnership(ok, value)
end

function Service.remaining(bundle: Bundle): number?
	local store = stock
	if not store or not configured(bundle) then
		return nil
	end
	local k = key(bundle)
	local now = os.time()
	local cached = snapshots[k]
	if cached and now - cached.At < CACHE_SECONDS then
		local state = Ledger.state(cached.State, nil, now)
		return if state then Ledger.available(state, bundle.Limit) else nil
	end
	local baseline = previousSales(bundle)
	if baseline == nil then
		return nil
	end
	local ok, raw = pcall(function()
		return store:GetAsync(k)
	end)
	local state = if ok then Ledger.state(raw, baseline, now) else nil
	if not state then
		return nil
	end
	snapshots[k] = { At = now, State = state }
	return Ledger.available(state, bundle.Limit)
end

local function mutate(bundle: Bundle, baseline: number?, write: (Ledger.State, number) -> boolean): Ledger.State?
	local store = stock
	if not store then
		return nil
	end
	local k = key(bundle)
	local now = os.time()
	local ok, result = pcall(function()
		return store:UpdateAsync(k, function(raw)
			local state = Ledger.state(raw, baseline, now)
			if state and write(state, now) then
				return state
			end
			return nil
		end)
	end)
	local state = if ok and result then Ledger.state(result, nil, now) else nil
	snapshots[k] = if state then { At = now, State = state } else nil
	return state
end

local function record(player: Player, bundle: Bundle)
	if player:GetAttribute("DevCommands") then -- vale também com o jogo no grupo
		return -- o dono testando não gasta o estoque
	end
	local known = tallied[player]
	if known and known[bundle.Key] then
		return
	end
	local user = tostring(player.UserId)
	local wasNew = false
	local state = mutate(bundle, previousSales(bundle), function(s)
		wasNew = Ledger.confirm(s, user)
		return true
	end)
	if state and state.Purchasers[user] then
		if player.Parent == Players then
			known = tallied[player] or {}
			tallied[player] = known
			known[bundle.Key] = true
		end
		if wasNew and Ledger.sold(state) > bundle.Limit then
			warn("[LimitedBundlePass] confirmed legitimate owner exceeds promotional cap:", bundle.Key, player.UserId)
		end
	end
end

local function confirm(player: Player, bundle: Bundle, owned: boolean)
	if not owned then
		PlayerData.setBundlePass(player, bundle.Key, false)
		return
	end
	-- Never depend on the stock ledger, TTL, or cached count to deliver a real entitlement.
	Grants.confirmBundlePass(player, bundle)
	task.spawn(record, player, bundle)
end

local function release(player: Player, hold: Pending)
	mutate(hold.Bundle, nil, function(state)
		return Ledger.release(state, tostring(player.UserId), hold.Token)
	end)
end

local function startPurchase(player: Player, bundle: Bundle): (boolean, string?)
	if not configured(bundle) or not Ledger.enabled(bundle.PassMode, bundle.PassLaunchEnabled, bundle.GamePassId) then
		return false, "unconfigured"
	end
	local entry = PlayerData.get(player)
	if not entry then
		return false, "profile_unavailable"
	end
	if entry.Perks.Bundles[bundle.Key] then
		return false, "owned"
	end
	local owned = ownership(player, bundle.GamePassId or 0)
	if owned == nil then
		return false, "ownership_unavailable"
	end
	if owned then
		confirm(player, bundle, true)
		return false, "owned"
	end
	local previous = previousSales(bundle)
	if previous == nil then
		return false, "stock_unavailable"
	end
	local token = HttpService:GenerateGUID(false)
	local reason = "stock_unavailable"
	local id = tostring(player.UserId)
	local reserved = mutate(bundle, previous, function(state, now)
		reason = Ledger.reserve(state, id, token, now, LEASE_SECONDS, bundle.Limit)
		return reason == "reserved"
	end)
	if not reserved or not reserved.Holds[id] or reserved.Holds[id].Token ~= token then
		return false, if reason == "reserved" then "stock_unavailable" else reason
	end
	local hold = { Bundle = bundle, Token = token }
	if player.Parent ~= Players or not PlayerData.get(player) then
		release(player, hold)
		return false, "profile_unavailable"
	end
	pending[player] = hold
	local ok = pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, bundle.GamePassId or 0)
	end)
	if not ok then
		if pending[player] == hold then
			pending[player] = nil
		end
		release(player, hold)
		return false, "prompt_failed"
	end
	return true
end

-- ---- Presente (GiftService): a cópia sai do mesmo estoque limitado, no nome de quem recebe.
local function giftToken(buyer: number): string
	return `gift:{buyer}`
end

-- Reserva a cópia antes de abrir a compra. nil = reservou; senão, o motivo.
function Service.holdGift(bundleKey: string, buyer: number, userId: number): string?
	local bundle = byKey(bundleKey)
	if
		bundle == nil
		or not configured(bundle)
		or not Ledger.enabled(bundle.PassMode, bundle.PassLaunchEnabled, bundle.GamePassId)
	then
		return "COMING SOON"
	end
	local previous = previousSales(bundle)
	local reason = "stock_unavailable"
	local id, token = tostring(userId), giftToken(buyer)
	local state = if previous
		then mutate(bundle, previous, function(s, now)
			reason = Ledger.reserve(s, id, token, now, LEASE_SECONDS, bundle.Limit)
			return reason == "reserved"
		end)
		else nil
	if reason == "sold_out" then
		return "SOLD OUT"
	elseif reason == "owned" then
		return "ALREADY OWNED"
	end
	local hold = if state then state.Holds[id] else nil
	return if hold and hold.Token == token then nil else "TRY AGAIN IN A MOMENT"
end

-- Desistiu da compra: devolve a cópia.
function Service.releaseGift(bundleKey: string, buyer: number, userId: number)
	local bundle = byKey(bundleKey)
	if bundle then
		mutate(bundle, nil, function(state)
			return Ledger.release(state, tostring(userId), giftToken(buyer))
		end)
	end
end

-- Compra paga: conta a cópia (uma por pessoa, repetir não soma).
function Service.countGift(bundleKey: string, userId: number)
	local bundle = byKey(bundleKey)
	if bundle then
		mutate(bundle, previousSales(bundle), function(state)
			Ledger.confirm(state, tostring(userId))
			return true
		end)
	end
end

local function request(player: Player, requested: unknown): (boolean, string?)
	local bundle = byKey(requested)
	if not bundle then
		return false, "invalid_bundle"
	end
	local now = os.clock()
	local bucket = rate[player] or RateLimit.new(1, 2, now)
	rate[player] = bucket
	if not RateLimit.take(bucket, now) then
		return false, "rate_limited"
	end
	if busy[player] or pending[player] then
		return false, "prompt_pending"
	end
	busy[player] = true
	local success, ok, reason = pcall(startPurchase, player, bundle)
	busy[player] = nil
	if not success then
		warn("[LimitedBundlePass] could not start prompt:", tostring(ok))
		return false, "stock_unavailable"
	end
	return ok, reason
end

local function checkPlayer(player: Player)
	local entry = PlayerData.get(player)
	if not entry or entry.NoPasses then -- /resetdata: os bundles da conta também são ignorados
		return
	end
	for _, bundle in Monetization.Bundles do
		if bundle.PassMode and configured(bundle) then
			local owned = ownership(player, bundle.GamePassId or 0)
			if owned ~= nil then
				confirm(player, bundle, owned)
			end
		end
	end
end

function Service.start()
	Remotes.func(Remotes.Names.Functions.BeginBundlePassPurchase).OnServerInvoke = request
	local anyConfigured = false
	for _, bundle in Monetization.Bundles do
		anyConfigured = anyConfigured or (bundle.PassMode == true and configured(bundle))
	end
	if not anyConfigured then
		return
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		for _, bundle in Monetization.Bundles do
			if not bundle.PassMode or not configured(bundle) or bundle.GamePassId ~= passId then
				continue
			end
			local hold = pending[player]
			local owns = ownership(player, passId)
			for attempt = 1, CONFIRM_TRIES do -- pagou: o Roblox pode levar uns segundos para confirmar
				if not purchased or owns or player.Parent == nil then
					break
				end
				task.wait(attempt)
				owns = ownership(player, passId)
			end
			local entry = PlayerData.get(player)
			if purchased and owns and entry then
				entry.NoPasses = false -- comprou de verdade: os passes voltam a valer
			end
			if owns ~= nil then
				confirm(player, bundle, owns)
			end
			if hold and hold.Bundle == bundle then
				if pending[player] == hold then
					pending[player] = nil
				end
				-- Explicit cancellation + confirmed nonownership can release promptly; ambiguity expires in the ledger.
				if not purchased and owns == false then
					release(player, hold)
				end
			end
			return
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		-- Disconnect can happen between charge and close. Keep the durable hold until reconciliation/expiry.
		pending[player] = nil
		busy[player] = nil
		rate[player] = nil
		tallied[player] = nil
	end)
	local function watch(player: Player)
		task.spawn(function()
			for _ = 1, 24 do
				if player.Parent ~= Players or PlayerData.get(player) then
					break
				end
				task.wait(1)
			end
			while player.Parent == Players do
				checkPlayer(player)
				task.wait(RECHECK_SECONDS)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Service
