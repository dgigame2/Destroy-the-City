--!strict
-- Entrega prêmios (compras com Robux e comandos de teste). Um lugar só para todas as fontes de prêmio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WindConfig = require(Shared.Config.WindConfig)
local Wind = require(Shared.Logic.Wind)
local Perks = require(Shared.Logic.Perks)
local Prices = require(Shared.Logic.Prices)
local SocialOffer = require(Shared.Logic.SocialOffer)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local ReviveState = require(script.Parent.ReviveState)
local AdminEvents = require(script.Parent.AdminEvents)
local PaidRandom = require(script.Parent.PaidRandom)

export type Reward = { Kind: string, Amount: number?, Id: string? }

local Grants = {}

local SLOT_SCRAP = 1000 -- Scrap por slot que não coube (já no máximo)
-- Robux gasto na compra sendo entregue agora (Grants.give não espera no meio, então vale só durante a entrega).
local spent: number? = nil

-- Prêmios entregues por serviços que já dependem do Grants (evita require circular): Kind -> entrega.
local handlers: { [string]: (Player, Reward) -> string } = {}

function Grants.register(kind: string, handler: (Player, Reward) -> string)
	handlers[kind] = handler
end

-- Tipos entregues aqui mesmo (Grants.give). Os outros vêm de Grants.register.
local BUILTIN = {
	WindSlot = true,
	WindObject = true,
	Bundle = true,
	Admin = true,
	Crate = true,
	OpCrate = true,
	Revive = true,
	Starter = true,
	Forever = true,
	XpBoost = true,
	Scrap = true,
	Gears = true,
}

-- Existe entrega para este tipo? (StoreService confere todos os produtos ao iniciar)
function Grants.handles(kind: string): boolean
	return BUILTIN[kind] == true or handlers[kind] ~= nil
end

local function notify(player: Player, text: string, icon: string, bought: boolean, key: string?, how: string?)
	Remotes.event(Remotes.Names.Events.RewardGranted):FireClient(player, text, icon, bought, key, how)
end

-- Banner para os OUTROS jogadores: "fulano just bought X" (Logic/SocialOffer filtra o que não aparece).
function Grants.social(buyer: Player, key: string)
	if not SocialOffer.shareable(key) then
		return
	end
	for _, other in Players:GetPlayers() do
		if other ~= buyer then
			Remotes.event(Remotes.Names.Events.SocialBuy):FireClient(other, buyer.UserId, buyer.DisplayName, key)
		end
	end
end

-- Scrap que veio de Robux. Conta restrita recebe em tempo de 2x XP (a caixa de Scrap dela só abre com Scrap de jogar); as
-- outras recebem Scrap e ficam marcadas. Devolve o texto do prêmio; quem chama publica o save (publishWind).
function Grants.paidScrap(player: Player, w: Wind.Data, amount: number): string
	local entry = PlayerData.get(player)
	if entry and PaidRandom.confirmed(player) then
		local seconds = Perks.scrapAsBoost(MonetizationConfig, amount)
		entry.Perks.BoostLeft += seconds
		PlayerData.publishPerks(player)
		return `{MonetizationConfig.Starter.BoostMult}x XP for {math.ceil(seconds / 60)} min`
	end
	w.Scrap += amount
	if entry then
		entry.Perks.PaidScrap = true
		PaidRandom.publish(player)
	end
	return `{amount} Scrap`
end

-- Compra repetida (o botão some; isto é só garantia) vira Scrap.
local function repeated(player: Player, w: Wind.Data): string
	local text = Grants.paidScrap(player, w, MonetizationConfig.RepeatScrap)
	PlayerData.publishWind(player)
	return text
end

-- Compra que não tem o que entregar (Revive sem morte, Skip com a barra já cheia, slot já no máximo) paga em Scrap:
-- o Robux nunca é cobrado sem entregar nada. "" = save não carregou (o Roblox tenta de novo).
function Grants.compensate(player: Player, scrap: number?): string
	local w = PlayerData.wind(player)
	if w == nil then
		return ""
	end
	local amount = scrap
		or Prices.compensation(spent, MonetizationConfig.ScrapPerRobux, MonetizationConfig.FallbackScrap)
	local text = Grants.paidScrap(player, w, amount)
	PlayerData.publishWind(player)
	return text
end

local function giveBundle(player: Player, id: string): string
	local entry = PlayerData.get(player)
	local w = PlayerData.wind(player)
	if entry == nil or w == nil then
		return ""
	end
	for _, bundle in MonetizationConfig.Bundles do
		if bundle.Key ~= id then
			continue
		end
		if entry.Perks.Bundles[id] then
			return repeated(player, w)
		end
		entry.Perks.Bundles[id] = true
		if bundle.Object and not entry.Perks.PassBundleGrants[id] then
			Wind.addCopy(WindConfig :: any, w, bundle.Object)
		end
		PlayerData.publishWind(player)
		PlayerData.publishPerks(player)
		return bundle.Name
	end
	return ""
end

-- Só LimitedBundlePassService chama após comprovar posse permanente no Roblox.
function Grants.confirmBundlePass(player: Player, bundle: MonetizationConfig.Bundle): boolean
	local entry = PlayerData.get(player)
	local w = PlayerData.wind(player)
	if not entry or not w then
		return false
	end
	local first = entry.Perks.PassBundleGrants[bundle.Key] ~= true
	if first then
		entry.Perks.PassBundleGrants[bundle.Key] = true
		if bundle.Object and not entry.Perks.Bundles[bundle.Key] then
			Wind.addCopy(WindConfig :: any, w, bundle.Object)
			PlayerData.publishWind(player)
		end
	end
	PlayerData.setBundlePass(player, bundle.Key, true)
	if first then
		task.spawn(PlayerData.save, player)
	end
	return true
end

local function giveStarter(player: Player): string
	local entry = PlayerData.get(player)
	local w = PlayerData.wind(player)
	if entry == nil or w == nil then
		return ""
	end
	if entry.Perks.Starter then
		return repeated(player, w)
	end
	local pack = MonetizationConfig.Starter
	-- tempo de jogo (PerkService desconta)
	if PaidRandom.confirmed(player) then
		entry.Perks.TripleLeft += pack.NoScrapBoost.Seconds
	else
		entry.Perks.BoostLeft += pack.BoostSeconds
		Grants.paidScrap(player, w, pack.Scrap)
	end
	w.Gears += pack.Gears
	w.Slots = math.min(WindConfig.MaxSlots, w.Slots + pack.Slots)
	if w.Owned[pack.Object] == nil then
		Wind.addCopy(WindConfig :: any, w, pack.Object)
	end
	w.Owned[pack.Object].Stars = math.max(w.Owned[pack.Object].Stars, pack.Stars)
	-- Rebirth 0 -> 1 abre OBJECTS (o slot extra do pack). Só sobe Rebirths: nível/XP ficam (não pune quem pagou) e
	-- não dá Gears/Crate de rebirth. setTornado republica os atributos; o WindService reage a "Rebirths".
	local newRebirths = Perks.starterRebirth(entry.Rebirths)
	if newRebirths ~= entry.Rebirths then
		PlayerData.setTornado(player, entry.Level, entry.Xp, newRebirths)
		task.spawn(PlayerData.save, player) -- mudança de Rebirths é marco: salva já
	end
	entry.Perks.Starter = true -- por último: se algo acima falhar, o Roblox tenta de novo
	PlayerData.publishWind(player)
	PlayerData.publishPerks(player)
	return "Starter Pack"
end

-- Degrau do Forever XP: fica o maior (quem pagou um degrau mais alto fora de ordem leva ele).
local function giveForever(player: Player, step: number): string
	local entry = PlayerData.get(player)
	local w = PlayerData.wind(player)
	local def = MonetizationConfig.Forever[step]
	if entry == nil or w == nil or def == nil then
		return ""
	end
	if entry.Perks.Forever >= step then
		return repeated(player, w)
	end
	entry.Perks.Forever = step
	PlayerData.publishPerks(player)
	return `{def.Mult}x XP forever`
end

-- Boost x2 XP (tempo de jogo, soma). O que passar do teto vira Scrap (proporcional): nunca cobra sem entregar.
local function giveXpBoost(player: Player, count: number): string
	local entry = PlayerData.get(player)
	if entry == nil or PlayerData.wind(player) == nil then
		return ""
	end
	local def = MonetizationConfig.XpBoost
	local left, extra = Perks.addXpBoost(MonetizationConfig, entry.Perks.XpBoostLeft, def.Seconds * count)
	local added = left - entry.Perks.XpBoostLeft
	entry.Perks.XpBoostLeft = left
	PlayerData.publishPerks(player)
	local text = if added > 0 then `{def.Mult}x XP for {math.ceil(added / 60)} min` else ""
	if extra > 0 then
		local scrap = Grants.compensate(player, math.ceil(MonetizationConfig.FallbackScrap * extra / def.Seconds))
		text = if text == "" then scrap else `{text} + {scrap}`
	end
	return text
end

-- Entrega um prêmio genérico e avisa o jogador. Retorna o texto mostrado.
-- `robux` = Robux gasto (recibo): a compensação em Scrap fica proporcional a ele.
-- `key` = produto da animação de compra; `how` = "buy" (recibo) ou "gift" (chegou de presente), ver Ui/PurchaseFx.
function Grants.give(player: Player, reward: Reward, icon: string?, robux: number?, key: string?, how: string?): string
	spent = robux
	local ok, result = pcall(Grants.deliver, player, reward)
	spent = nil
	if not ok then
		error(result, 0) -- o StoreService trata (não confirma a compra)
	end
	local text = result :: string
	if text ~= "" and (key or reward.Kind ~= "OpCrate") then -- a OP mostra os prêmios na própria abertura
		-- à parte: o aviso nunca dá erro nem espera no meio de uma entrega (compra com Robux marca o recibo logo depois)
		task.spawn(notify, player, "+ " .. text, icon or "🎁", icon ~= nil, key, how) -- com ícone = veio da loja
	end
	return text
end

function Grants.deliver(player: Player, reward: Reward): string
	local text = ""
	if reward.Kind == "WindSlot" then
		-- slots extras dos Objetos no Vento (Amount = quantos); o que passar do máximo vira Scrap
		local w = PlayerData.wind(player)
		if w then
			local amount = math.max(1, reward.Amount or 1)
			local slots, extra = Wind.slotGrant(w.Slots, WindConfig.MaxSlots, amount)
			local added = slots - w.Slots
			w.Slots = slots
			if added > 0 and reward.Id == "Third" then
				w.Third = true
			end
			if added > 0 then
				text = if added == 1 then "Object Slot" else `{added} Object Slots`
			end
			if extra > 0 then
				local paid = Grants.paidScrap(player, w, extra * SLOT_SCRAP)
				text = if text == "" then paid else `{text} + {paid}`
			end
			PlayerData.publishWind(player)
		end
	elseif reward.Kind == "WindObject" then
		local w = PlayerData.wind(player)
		if w and reward.Id and Wind.find(WindConfig :: any, reward.Id) then
			local kind = Wind.addCopy(WindConfig :: any, w, reward.Id)
			PlayerData.publishWind(player)
			text = if kind == "max" then Grants.compensate(player) else reward.Id -- 5★ comprado com Robux: paga em Scrap
		end
	elseif reward.Kind == "Bundle" then
		text = giveBundle(player, reward.Id or "")
	elseif reward.Kind == "Admin" then
		text = AdminEvents.start(player, reward.Id or "")
	elseif reward.Kind == "Crate" then
		local w = PlayerData.wind(player)
		local id = Wind.rollCrate(WindConfig :: any, MonetizationConfig.Crate.Odds :: any, math.random(), math.random())
		if w and id then
			local kind = Wind.addCopy(WindConfig :: any, w, id)
			if kind == "max" then
				text = Grants.compensate(player) -- 5★ comprado com Robux: paga em Scrap em vez de entregar nada
			else
				text = id
			end
			PlayerData.publishWind(player)
		end
	elseif reward.Kind == "OpCrate" then -- paga com Robux; as chances aparecem no cartão (mesmos pesos)
		local w = PlayerData.wind(player)
		if w then -- sem save: "" = o Roblox tenta de novo
			local got, shown = {}, {}
			local counts: { [string]: number } = {}
			local scrap = 0
			for _ = 1, reward.Amount or 1 do
				local id = Wind.pickItem(WindConfig.OpCrate :: any, math.random())
				local kind = Wind.addCopy(WindConfig :: any, w, id)
				local back = if kind == "max" then WindConfig.OpCrateMaxCopyScrap else 0
				table.insert(shown, { Id = id, Result = if back > 0 then "scrap" else kind, Scrap = back })
				if kind == "max" then
					Grants.paidScrap(player, w, back)
					scrap += back
				else
					counts[id] = (counts[id] or 0) + 1
				end
			end
			for id, count in counts do -- BUY 10 cabe no aviso: "8x MiniBlackHole, 1x Cow"
				table.insert(got, if count > 1 then `{count}x {id}` else id)
			end
			if scrap > 0 then
				table.insert(got, `{scrap} Scrap`)
			end
			PlayerData.publishWind(player)
			text = table.concat(got, ", ")
			-- à parte, como o aviso: a animação nunca atrapalha a entrega
			task.spawn(function()
				Remotes.event(Remotes.Names.Events.AutoCrateOpened):FireClient(player, WindConfig.OpCrate.Id, shown)
			end)
		end
	elseif reward.Kind == "Revive" then
		text = ReviveState.revive(player)
		if text == ReviveState.NOTHING then
			text = Grants.compensate(player) -- morte já expirou/sem registro: paga em Scrap em vez de cobrar sem entregar
		end
	elseif reward.Kind == "Starter" then
		text = giveStarter(player)
	elseif reward.Kind == "Forever" then
		text = giveForever(player, reward.Amount or 0)
	elseif reward.Kind == "XpBoost" then
		text = giveXpBoost(player, math.max(1, reward.Amount or 1))
	elseif reward.Kind == "Scrap" or reward.Kind == "Gears" then
		local w = PlayerData.wind(player)
		local amount = reward.Amount or 0
		if w and amount > 0 then -- "" = não entregue: o Roblox tenta de novo
			if reward.Kind == "Scrap" then
				text = Grants.paidScrap(player, w, amount)
			else
				w.Gears += amount
				text = `{amount} Gears`
			end
			PlayerData.publishWind(player)
		end
	elseif handlers[reward.Kind] then
		text = handlers[reward.Kind](player, reward)
	end
	return text
end

return Grants
