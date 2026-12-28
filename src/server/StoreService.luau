--!strict
-- Compras com Robux (Developer Products): entrega pelo Grants e confirma só depois do save.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProductConfig = require(Shared.Config.ProductConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Prices = require(Shared.Logic.Prices)

local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local Grants = require(script.Parent.Grants)
local GiftService = require(script.Parent.GiftService)
local BundleStock = require(script.Parent.BundleStock)
local RetentionService = require(script.Parent.RetentionService)

local StoreService = {}

-- Presente: a entrega espera o DataStore, então fica fora do Grants (que não pode esperar no meio).
local function giftReceipt(player: Player, pass: string, receipt): boolean
	local ok, status = pcall(GiftService.deliver, player, pass, receipt.PurchaseId, receipt.CurrencySpent)
	if not ok or status == nil then
		warn("[StoreService] gift not delivered", receipt.ProductId, status)
		return false
	end
	-- esperou: o jogador pode ter saído, ou o mesmo recibo terminou em outra chamada
	local entry = PlayerData.get(player)
	if entry == nil then
		return false
	end
	if PlayerData.markReceipt(player, receipt.PurchaseId) then
		entry.GiftTo[pass] = nil
		if status == "taken" then
			local scrap = Prices.compensation(
				receipt.CurrencySpent,
				MonetizationConfig.ScrapPerRobux,
				MonetizationConfig.FallbackScrap
			)
			Remotes.event(Remotes.Names.Events.Notice)
				:FireClient(player, `Already owned: you got {Grants.compensate(player, scrap)}`)
		end
	end
	return true
end

local LOAD_WAIT = 30 -- segundos esperando o save carregar

-- Compras com Robux (Developer Products).
local function processReceipt(receipt): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	-- recibo pendente chega assim que a pessoa volta, com o save ainda carregando: espera em vez de deixar para outro dia
	local deadline = os.clock() + LOAD_WAIT
	while player and player.Parent and PlayerData.get(player) == nil and os.clock() < deadline do
		task.wait(0.5)
	end
	if player == nil or player.Parent == nil or PlayerData.get(player) == nil then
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
	if product.Grant.Kind == "GiftPass" or product.Grant.Kind == "Gift" then
		if
			not PlayerData.hasReceipt(player, receipt.PurchaseId)
			and not giftReceipt(player, product.Grant.Id :: string, receipt)
		then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	elseif not PlayerData.hasReceipt(player, receipt.PurchaseId) then
		-- entrega ANTES de marcar (sem espera entre os dois). Se a entrega der erro, nada é marcado e o Roblox tenta
		-- de novo.
		local ok, text =
			pcall(Grants.give, player, product.Grant, product.Icon, receipt.CurrencySpent, product.Key, "buy")
		if not ok or text == "" then
			-- erro ou prêmio que não existe (config errada): não confirma uma compra sem entregar
			warn("[StoreService] purchase not delivered", receipt.ProductId, text)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		PlayerData.markReceipt(player, receipt.PurchaseId)
		task.spawn(Grants.social, player, product.Key)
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

-- ---- Ganchos dos consumíveis de outras sessões (retencao, orbs). Contratos:
--   RetentionService.claimAllGifts(player): number?  -> quantos presentes pegou agora (0 = nenhum faltando); nil = save
--     não carregou. Ainda NÃO existe (pedido à sessão retencao): sem ele a compra fica pendente e o Roblox tenta depois.
--   RetentionService.rerollGoal(player, index): boolean  (já existe)
--   "OrbBuff" (buffs-orbs e Storm Orb): a sessão orbs registra no Grants (OrbService.start -> OrbService.grantBuff).
-- Sem nada a entregar (todos os presentes já pegos, nenhuma meta trocável) paga em Scrap: nunca cobra sem entregar.

local function allGifts(player: Player): string
	local hook = (RetentionService :: any).claimAllGifts
	if hook == nil or PlayerData.get(player) == nil then
		return ""
	end
	local count = hook(player)
	if count == nil then
		return ""
	elseif count <= 0 then
		return Grants.compensate(player)
	end
	return if count == 1 then "1 Gift" else `{count} Gifts`
end

-- Meta escolhida: atributo "RerollPick" (o SERVIDOR põe quando o cliente pede a troca; o cliente não muda atributo
-- no servidor). Sem escolha válida, troca a 1ª meta ainda não pega.
local function goalReroll(player: Player): string
	local entry = PlayerData.get(player)
	if entry == nil then
		return ""
	end
	local order = {}
	local pick = player:GetAttribute("RerollPick")
	if type(pick) == "number" then
		table.insert(order, pick)
	end
	for i = 1, #entry.Goals.Ids do
		table.insert(order, i)
	end
	for _, index in order do
		if entry.Goals.Claimed[index] ~= true and RetentionService.rerollGoal(player, index) then
			player:SetAttribute("RerollPick", nil)
			return "New Daily Goal"
		end
	end
	return Grants.compensate(player)
end

function StoreService.init()
	Grants.register("AllGifts", allGifts)
	Grants.register("GoalReroll", goalReroll)
	MarketplaceService.ProcessReceipt = processReceipt
	task.delay(5, function() -- depois que todos os serviços registraram (TornadoService: SkipEvolve, ReviveEvolve)
		for _, product in ProductConfig do
			local kind = product.Grant.Kind
			if kind ~= "GiftPass" and kind ~= "Gift" and not Grants.handles(kind) then
				warn("[StoreService] product without delivery:", product.Key, product.Grant.Kind)
			end
		end
	end)
end

return StoreService
