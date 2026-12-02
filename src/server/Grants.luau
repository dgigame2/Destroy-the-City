--!strict
-- Entrega prêmios (recompensas diárias/semanais, Robux) e itens. Um lugar só para todas as fontes de prêmio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopConfig = require(Shared.Config.ShopConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local WindConfig = require(Shared.Config.WindConfig)
local Wind = require(Shared.Logic.Wind)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(Shared.Remotes)

local PlayerData = require(script.Parent.PlayerData)
local ReviveState = require(script.Parent.ReviveState)
local AdminEvents = require(script.Parent.AdminEvents)

export type Reward = { Kind: string, Amount: number?, Id: string? }

local Grants = {}

function Grants.findItem(id: string): ShopConfig.Item?
	for _, item in ShopConfig do
		if item.Id == id then
			return item
		end
	end
	return nil
end

local function notify(player: Player, text: string, icon: string)
	Remotes.event(Remotes.Names.Events.RewardGranted):FireClient(player, text, icon)
end

-- Dá um item. Repetido (cosmético) vira gemas conforme a raridade.
function Grants.giveItem(player: Player, item: ShopConfig.Item): string
	local entry = PlayerData.get(player)
	if entry == nil then
		return ""
	end
	if entry.Owned[item.Id] then
		local gems = EconomyConfig.DuplicateGems[item.Rarity] or 25
		PlayerData.addGems(player, gems)
		return item.Name .. " (owned) → " .. gems .. " Gems"
	end
	entry.Owned[item.Id] = true
	-- equipa automaticamente se o espaço estiver vazio
	if entry.Equipped[item.Kind] == nil then
		entry.Equipped[item.Kind] = item.Id
	end
	PlayerData.publish(player)
	return item.Name
end

-- Compra repetida (o botão some; isto é só garantia) vira Scrap.
local function repeated(player: Player, w: Wind.Data): string
	w.Scrap += MonetizationConfig.RepeatScrap
	PlayerData.publishWind(player)
	return `{MonetizationConfig.RepeatScrap} Scrap`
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
		if bundle.Object then
			Wind.addCopy(WindConfig :: any, w, bundle.Object)
		end
		PlayerData.publishWind(player)
		PlayerData.publishPerks(player)
		return bundle.Name
	end
	return ""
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
	entry.Perks.BoostUntil = math.max(entry.Perks.BoostUntil, os.time()) + pack.BoostSeconds
	w.Scrap += pack.Scrap
	w.Gears += pack.Gears
	w.Slots = math.min(WindConfig.MaxSlots, w.Slots + pack.Slots)
	if w.Owned[pack.Object] == nil then
		Wind.addCopy(WindConfig :: any, w, pack.Object)
	end
	w.Owned[pack.Object].Stars = math.max(w.Owned[pack.Object].Stars, pack.Stars)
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

-- Entrega um prêmio genérico e avisa o jogador. Retorna o texto mostrado.
function Grants.give(player: Player, reward: Reward, icon: string?): string
	local text = ""
	if reward.Kind == "Gems" then
		PlayerData.addGems(player, reward.Amount or 0)
		text = (reward.Amount or 0) .. " Gems"
	elseif reward.Kind == "WindSlot" then
		-- slot extra dos Objetos no Vento; já no máximo vira Scrap (o botão some no máximo, isto é só garantia)
		local w = PlayerData.wind(player)
		if w then
			if w.Slots < WindConfig.MaxSlots then
				w.Slots += 1
				text = "Object Slot"
			else
				w.Scrap += 1000
				text = "1000 Scrap"
			end
			PlayerData.publishWind(player)
		end
	elseif reward.Kind == "WindObject" then
		local w = PlayerData.wind(player)
		if w and reward.Id and Wind.find(WindConfig :: any, reward.Id) then
			Wind.addCopy(WindConfig :: any, w, reward.Id)
			PlayerData.publishWind(player)
			text = reward.Id
		end
	elseif reward.Kind == "Bundle" then
		text = giveBundle(player, reward.Id or "")
	elseif reward.Kind == "Admin" then
		text = AdminEvents.start(player, reward.Id or "")
	elseif reward.Kind == "Crate" then
		local w = PlayerData.wind(player)
		local id = Wind.rollCrate(WindConfig :: any, MonetizationConfig.Crate.Odds :: any, math.random(), math.random())
		if w and id then
			Wind.addCopy(WindConfig :: any, w, id)
			PlayerData.publishWind(player)
			text = id
		end
	elseif reward.Kind == "Revive" then
		text = ReviveState.revive(player)
	elseif reward.Kind == "Starter" then
		text = giveStarter(player)
	elseif reward.Kind == "Forever" then
		text = giveForever(player, reward.Amount or 0)
	elseif reward.Kind == "Item" then
		local item = Grants.findItem(reward.Id or "")
		if item then
			text = Grants.giveItem(player, item)
		end
	end
	if text ~= "" then
		-- à parte: o aviso nunca dá erro nem espera no meio de uma entrega (compra com Robux marca o recibo logo depois)
		task.spawn(notify, player, "+ " .. text, icon or "🎁")
	end
	return text
end

return Grants
