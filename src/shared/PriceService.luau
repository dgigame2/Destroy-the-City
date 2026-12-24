--!strict
-- Preço real do site: lê com GetProductInfoAsync cada game pass e developer product já criado (Id ~= 0) e põe no
-- atributo `Price_<Key>` do ReplicatedStorage (nome em Logic/Prices). Roda no servidor (preço base) e em cada cliente:
-- no cliente o Roblox devolve o preço DA REGIÃO do jogador (managed pricing), que vale só naquele aparelho. Sem número
-- (carregando, falhou ou Id = 0) fica o texto da Config.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Prices = require(Shared.Logic.Prices)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local Ledger = require(Shared.Logic.LimitedPassLedger)

local PriceService = {}

local TRIES = 4

local function fetch(key: string, id: number, kind: Enum.InfoType)
	for attempt = 1, TRIES do
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(id, kind)
		end)
		if ok and type(info) == "table" then
			local price = info.PriceInRobux
			if type(price) == "number" and price > 0 and info.IsForSale ~= false then
				local attribute = Prices.attr(key)
				ReplicatedStorage:SetAttribute(attribute, price)
				if RunService:IsClient() then -- o preço base do servidor pode chegar depois: o da região vence
					ReplicatedStorage:GetAttributeChangedSignal(attribute):Connect(function()
						ReplicatedStorage:SetAttribute(attribute, price)
					end)
				end
			end
			return
		end
		task.wait(attempt * 3)
	end
	warn("[PriceService] could not read price of", key)
end

function PriceService.start()
	for _, pass in MonetizationConfig.Passes do
		if pass.PassId ~= 0 then
			task.spawn(fetch, pass.Key, pass.PassId, Enum.InfoType.GamePass)
		end
	end
	local passKeys = {}
	for _, bundle in MonetizationConfig.Bundles do
		if bundle.PassMode then
			passKeys[bundle.Key] = true
			if Ledger.enabled(bundle.PassMode, bundle.PassLaunchEnabled, bundle.GamePassId) then
				task.spawn(fetch, bundle.Key, bundle.GamePassId :: number, Enum.InfoType.GamePass)
			end
		end
	end
	for _, product in ProductConfig do
		if product.ProductId ~= 0 and not passKeys[product.Key] then
			task.spawn(fetch, product.Key, product.ProductId, Enum.InfoType.Product)
		end
	end
end

return PriceService
