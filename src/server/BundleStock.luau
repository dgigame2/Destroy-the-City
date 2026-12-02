--!strict
-- Estoque limitado dos bundles: quantas cópias já foram vendidas em todos os servidores (DataStore).
-- shortcut: o limite não é travado na compra (o Robux já saiu quando o servidor conta); o Shop avisa SOLD OUT antes do prompt.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(Shared.Remotes)

local CACHE_SECONDS = 20

local BundleStock = {}

local store = DataStoreService:GetDataStore("BundleSold")
local cached: { [string]: number } = {}
local cachedAt = 0

-- Quantas cópias restam de cada bundle. Se o DataStore falhar, usa o último valor (ou o limite inteiro).
function BundleStock.remaining(): { [string]: number }
	if os.clock() - cachedAt > CACHE_SECONDS then
		cachedAt = os.clock()
		for _, bundle in MonetizationConfig.Bundles do
			local ok, value = pcall(function()
				return store:GetAsync(bundle.Key)
			end)
			if ok then
				cached[bundle.Key] = tonumber(value) or 0
			end
		end
	end
	local result = {}
	for _, bundle in MonetizationConfig.Bundles do
		result[bundle.Key] = math.max(bundle.Limit - (cached[bundle.Key] or 0), 0)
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

function BundleStock.init()
	Remotes.func(Remotes.Names.Functions.BundleStock).OnServerInvoke = BundleStock.remaining
end

return BundleStock
