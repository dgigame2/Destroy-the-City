--!strict
-- Estoque limitado dos bundles: quantas cópias já foram vendidas em todos os servidores (DataStore).
-- shortcut: o limite não é travado na compra (o Robux já saiu quando o servidor conta); o Shop avisa SOLD OUT antes do prompt.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local BundleInventory = require(Shared.Logic.BundleInventory)
local Remotes = require(Shared.Remotes)

local CACHE_SECONDS = 20
local REPLY_SECONDS = 10

local BundleStock = {}
local LimitedBundlePass = require(script.Parent.LimitedBundlePassService)

-- pcall: em place não publicado GetDataStore dá erro e derrubaria o servidor inteiro (os usos já são pcall)
local _, store = pcall(function()
	return DataStoreService:GetDataStore("BundleSold")
end)
local cached: { [string]: number } = {}
local cachedAt = -math.huge

-- Não anuncia o limite inteiro se nunca conseguiu ler o saldo. Em erro, mantém a última leitura válida.
function BundleStock.remaining(): { [string]: number }
	if os.clock() - cachedAt > CACHE_SECONDS then
		cachedAt = os.clock()
		for _, bundle in MonetizationConfig.Bundles do
			if bundle.PassMode or bundle.Limit <= 0 then
				continue
			end
			local ok, value = pcall(function()
				return store:GetAsync(bundle.Key)
			end)
			if ok then
				local count = if value == nil then 0 else BundleInventory.count(value)
				if count ~= nil then
					cached[bundle.Key] = math.max(count, cached[bundle.Key] or 0)
				end
			end
		end
	end
	local result = {}
	for _, bundle in MonetizationConfig.Bundles do
		if bundle.PassMode then
			result[bundle.Key] = LimitedBundlePass.remaining(bundle)
		else
			result[bundle.Key] = BundleInventory.remaining(bundle.Limit, cached[bundle.Key])
		end
	end
	return result
end

-- Chamado a cada compra entregue.
function BundleStock.sold(key: string)
	local ok, value = pcall(function()
		return store:IncrementAsync(key, 1)
	end)
	if ok then
		cached[key] = value
	else
		warn("[BundleStock] sale not counted", key, value)
	end
end

-- Uma leitura para o servidor todo a cada REPLY_SECONDS (mesmo se falhar): spam do cliente não gasta a cota do DataStore.
local reply: { [string]: number } = {}
local replyAt = -math.huge
local reading = false
local function answer(): { [string]: number }
	while reading do
		task.wait(0.1)
	end
	if os.clock() - replyAt > REPLY_SECONDS then
		reading = true
		local ok, result = pcall(BundleStock.remaining)
		if ok then
			reply = result
		end
		replyAt = os.clock()
		reading = false
	end
	return reply
end

function BundleStock.init()
	Remotes.func(Remotes.Names.Functions.BundleStock).OnServerInvoke = answer
end

return BundleStock
