--!strict
-- Compras com Robux (Developer Products): entrega pelo Grants e confirma só depois do save.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProductConfig = require(Shared.Config.ProductConfig)

local PlayerData = require(script.Parent.PlayerData)
local Grants = require(script.Parent.Grants)
local BundleStock = require(script.Parent.BundleStock)

local StoreService = {}

-- Compras com Robux (Developer Products).
local function processReceipt(receipt): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player == nil or PlayerData.get(player) == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local product = nil
	for _, candidate in ProductConfig do
		if candidate.ProductId ~= 0 and candidate.ProductId == receipt.ProductId then
			product = candidate
		end
	end
	if product == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not PlayerData.hasReceipt(player, receipt.PurchaseId) then
		-- entrega ANTES de marcar (sem espera entre os dois). Se a entrega der erro, nada é marcado e o Roblox tenta
		-- de novo.
		local ok, text = pcall(Grants.give, player, product.Grant, product.Icon)
		if not ok or text == "" then
			-- erro ou prêmio que não existe (config errada): não confirma uma compra sem entregar
			warn("[StoreService] purchase not delivered", receipt.ProductId, text)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		PlayerData.markReceipt(player, receipt.PurchaseId)
		if product.Grant.Kind == "Bundle" then
			task.spawn(BundleStock.sold, product.Key) -- conta a cópia vendida (uma vez por compra)
		end
	end
	-- entregue agora ou numa tentativa anterior: só confirma depois que o save com o recibo gravou de verdade
	-- (antes, na 2ª tentativa o recibo já marcado confirmava sem salvar e a compra podia sumir se o servidor caísse)
	if not PlayerData.save(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- o Roblox tenta de novo; o recibo marcado não entrega 2x
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function StoreService.init()
	MarketplaceService.ProcessReceipt = processReceipt
end

return StoreService
