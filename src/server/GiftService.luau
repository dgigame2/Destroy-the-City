--!strict
-- Presente: confere o pedido, abre a compra do produto "Gift_<chave>" e entrega quando o recibo chega
-- (StoreService chama deliver). Vale para tudo da loja, menos ADMIN (lista em ProductConfig).
-- Passe: a posse vai direto para o GiftStore. Resto: vai para a caixa de correio de quem recebe e é entregue no save dele,
-- na hora se ele está neste servidor, ou quando ele entrar de novo.
-- Preço regional LIGADO nos produtos Gift_* (pedido do usuário 30/12): dá para comprar barato num país e presentear em outro.
-- Se virar abuso: MarketplaceService:GetUsersPriceLevelsAsync compara quem dá com quem recebe.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gifts = require(Shared.Logic.Gifts)
local RateLimit = require(Shared.Logic.RateLimit)
local Wind = require(Shared.Logic.Wind)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local ProductConfig = require(Shared.Config.ProductConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Remotes = require(Shared.Remotes)

local GiftStore = require(script.Parent.GiftStore)
local Grants = require(script.Parent.Grants)
local LimitedBundlePass = require(script.Parent.LimitedBundlePassService)
local PaidRandom = require(script.Parent.PaidRandom)
local PerkService = require(script.Parent.PerkService)
local PlayerData = require(script.Parent.PlayerData)

local GiftService = {}

local MAIL_TRIES = 6 -- ao entrar: ler a caixa falha às vezes; espera 3, 6, 9... s entre as tentativas

local buckets: { [Player]: RateLimit.Bucket } = {}

local function passOf(key: unknown): MonetizationConfig.Pass?
	for _, pass in MonetizationConfig.Passes do
		if pass.Key == key then
			return pass
		end
	end
	return nil
end

local function productOf(key: string): ProductConfig.Product?
	for _, product in ProductConfig do
		if product.Key == key then
			return product
		end
	end
	return nil
end

local function notice(player: Player, text: string)
	Remotes.event(Remotes.Names.Events.Notice):FireClient(player, text)
end

local function rebirths(player: Player): number
	return (player:GetAttribute("Rebirths") :: number?) or 0
end

-- Quem recebe já tem / não pode receber? Mesmas travas da loja, conferidas na conta DELE.
local function check(player: Player, target: Player, key: string, pass: any, item: any): (boolean, boolean)
	if pass then
		-- AUTO OPEN mexe com caixa sorteada: quem não pode abrir caixa não recebe
		return PerkService.hasPass(target, key), key == "AutoCrate" and PaidRandom.cratesBlocked(target)
	elseif item == nil then
		return false, false
	end
	local perks = PlayerData.effectivePerks(target)
	local kind = item.Grant.Kind
	local owned = perks ~= nil and Gifts.owned(perks, kind, item.Grant.Id, item.Grant.Amount)
	if kind == "Scrap" then -- Scrap compra caixa sorteada: vale a regra de quem paga e de quem recebe
		return owned,
			not Wind.unlocked(WindConfig :: any, (target:GetAttribute("ObjectRank") :: number?) or 0)
				or PaidRandom.restricted(target)
				or PaidRandom.restricted(player)
	end
	return owned, kind == "Gears" and rebirths(target) < WindConfig.GearsUnlock
end

local function onGift(player: Player, key: unknown, userId: unknown): (boolean, string?)
	local now = os.clock()
	local bucket = buckets[player] or RateLimit.new(0.5, 3, now)
	buckets[player] = bucket
	if not RateLimit.take(bucket, now) then
		return false, "TRY AGAIN IN A MOMENT"
	end
	if type(key) ~= "string" or type(userId) ~= "number" then
		return false, "NOT AVAILABLE"
	end
	local entry = PlayerData.get(player)
	if entry == nil then
		return false, "TRY AGAIN IN A MOMENT"
	end
	local gift = productOf(Gifts.productKey(key)) -- só existe para o que dá para presentear
	local pass = passOf(key)
	local item = productOf(key)
	local target = Players:GetPlayerByUserId(userId)
	local owned, restricted = false, false
	if target then
		owned, restricted = check(player, target, key, pass, item)
	end
	local reason = Gifts.refuse({
		Known = gift ~= nil and (pass ~= nil or item ~= nil),
		ProductId = if gift then gift.ProductId else 0,
		Self = userId == player.UserId,
		Here = target ~= nil,
		Ready = target ~= nil and target:GetAttribute("PassesReady") == true and PlayerData.get(target) ~= nil,
		Owned = owned,
		Restricted = restricted,
	})
	if reason or gift == nil then
		return false, reason or "NOT AVAILABLE"
	end
	local bundle = item ~= nil and item.Grant.Kind == "Bundle"
	if bundle then
		local full = LimitedBundlePass.holdGift(key, player.UserId, userId)
		if full then
			return false, full
		end
	end
	-- grava para quem vai ANTES de abrir a compra: o recibo pode chegar em outro servidor
	-- shortcut: um destino por item; trocar de amigo com um recibo ainda pendente muda o destino dele. Se acontecer,
	-- guardar uma lista por compra.
	entry.GiftTo[key] = userId
	if not PlayerData.save(player) or player.Parent == nil then
		if bundle then
			task.spawn(LimitedBundlePass.releaseGift, key, player.UserId, userId)
		end
		return false, "TRY AGAIN IN A MOMENT"
	end
	MarketplaceService:PromptProductPurchase(player, gift.ProductId)
	return true, nil
end

-- Entrega o que está na caixa de correio deste jogador. false = não conseguiu ler (tentar de novo).
-- O recibo "gift:<id>" fica no save de quem recebe: a carta que não saiu da caixa nunca entrega duas vezes.
local function collect(player: Player): boolean
	local mail = GiftStore.mail(player.UserId)
	if mail == nil then
		return false
	end
	local done = {}
	for _, letter in mail do
		local receipt = "gift:" .. letter.Id
		if PlayerData.get(player) == nil then
			return true -- saiu: fica na caixa para a próxima entrada
		end
		if not PlayerData.hasReceipt(player, receipt) then
			local item = productOf(letter.Key)
			local ok, text = false, "unknown item"
			if item then
				ok, text = pcall(Grants.give, player, item.Grant, item.Icon, letter.Robux, letter.Key, "gift")
			end
			if not ok or text == "" or item == nil then
				warn("[GiftService] gift not delivered", letter.Key, player.UserId, text)
				continue
			end
			PlayerData.markReceipt(player, receipt)
			local from = Players:GetPlayerByUserId(letter.From)
			if letter.From ~= player.UserId then
				notice(player, `{if from then from.DisplayName else "A friend"} gifted you {item.Name}!`)
			end
		end
		table.insert(done, letter.Id)
	end
	if #done > 0 and PlayerData.save(player) then -- só tira da caixa depois que o save dele gravou
		GiftStore.clear(player.UserId, done)
	end
	return true
end

local function giveNow(target: Player)
	for attempt = 1, MAIL_TRIES do
		if collect(target) then
			return
		end
		task.wait(attempt * 3)
		if target.Parent == nil then
			return
		end
	end
	warn("[GiftService] could not read gifts after retries", target.UserId)
end

-- Entrega o presente do recibo (espera o DataStore). nil = não deu, o Roblox tenta de novo.
-- "taken" = quem ia receber já ganhou este passe: quem pagou recebe a compensação (StoreService). Nos outros itens, se ele
-- comprou no meio tempo, a compensação em Scrap vai para quem recebe (Grants).
function GiftService.deliver(buyer: Player, key: string, purchaseId: string, robux: number?): Gifts.Status?
	local pass = passOf(key)
	local item = productOf(key)
	local entry = PlayerData.get(buyer)
	if entry == nil or (pass == nil and item == nil) then
		return nil
	end
	local userId = entry.GiftTo[key] or buyer.UserId -- sem destino salvo (não deve acontecer): fica com quem pagou
	local target = Players:GetPlayerByUserId(userId)
	local name = if pass then pass.Name else (item :: any).Name
	if pass then
		local status = GiftStore.add(userId, key, { From = buyer.UserId, Id = purchaseId, At = os.time() })
		if status ~= "given" then
			return status
		end
		if target and target.Parent then
			PerkService.grantPass(target, key, true)
			Remotes.event(Remotes.Names.Events.RewardGranted):FireClient(target, name, "★", true, key, "gift")
			if target ~= buyer then
				notice(target, `{buyer.DisplayName} gifted you {name}!`)
			end
		end
	else
		local letter = { Id = purchaseId, Key = key, From = buyer.UserId, At = os.time(), Robux = robux }
		if not GiftStore.post(userId, letter) then
			return nil
		end
		if (item :: any).Grant.Kind == "Bundle" then
			task.spawn(LimitedBundlePass.countGift, key, userId)
		end
		if target and target.Parent then
			task.spawn(giveNow, target)
		end
	end
	if userId ~= buyer.UserId then
		Remotes.event(Remotes.Names.Events.RewardGranted):FireClient(buyer, name, "★", true, key, "sent")
		notice(buyer, if target then `{name} sent to {target.DisplayName}!` else `{name} gift sent!`)
	end
	return "given"
end

-- Fechou a janela do Roblox sem comprar: a cópia reservada do bundle volta para o estoque.
local function onPromptFinished(userId: number, productId: number, purchased: boolean)
	local player = Players:GetPlayerByUserId(userId)
	local entry = if player then PlayerData.get(player) else nil
	if purchased or entry == nil then
		return
	end
	for _, product in ProductConfig do
		local key = product.Grant.Id
		if product.ProductId ~= 0 and product.ProductId == productId and product.Grant.Kind == "Gift" and key then
			local item = productOf(key)
			local target = entry.GiftTo[key]
			if item and item.Grant.Kind == "Bundle" and target then
				LimitedBundlePass.releaseGift(key, userId, target)
			end
		end
	end
end

local function onPlayer(player: Player)
	while player.Parent == Players and PlayerData.get(player) == nil do
		task.wait(1)
	end
	if player.Parent == Players then
		giveNow(player)
	end
end

function GiftService.start()
	Remotes.func(Remotes.Names.Functions.GiftPass).OnServerInvoke = onGift
	MarketplaceService.PromptProductPurchaseFinished:Connect(onPromptFinished)
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return GiftService
