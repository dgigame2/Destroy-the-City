--!strict
-- Presentes ganhos (passes e a caixa de correio do resto): um registro por jogador, fora do save dele. Assim o presente chega mesmo se ele saiu ou
-- está em outro servidor (o save fica travado pela sessão). Regras em Logic/Gifts.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gifts = require(Shared.Logic.Gifts)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)

local GiftStore = {}

-- pcall: em place não publicado GetDataStore dá erro. Studio grava em outro store.
local _, store = pcall(function()
	return DataStoreService:GetDataStore(if RunService:IsStudio() then "PassGifts_Studio" else "PassGifts_v1")
end)

local function keyOf(userId: number): string
	return `User_{userId}`
end

-- nil = falhou (quem chama tenta de novo; nunca trata como "não tem").
function GiftStore.read(userId: number): Gifts.Record?
	local ok, saved = pcall(function()
		return (store :: DataStore):GetAsync(keyOf(userId))
	end)
	return if ok then Gifts.sanitize(MonetizationConfig.Passes, saved) else nil
end

-- nil = não gravou.
function GiftStore.add(userId: number, pass: string, entry: Gifts.Entry): Gifts.Status?
	local status: Gifts.Status? = nil
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(keyOf(userId), function(old: any)
			local record
			record, status = Gifts.add(old, pass, entry)
			return record, { userId }
		end)
	end)
	if not ok then
		warn("[GiftStore] gift not saved", pass, userId, err)
		return nil
	end
	return status
end

-- Caixa de correio. nil = falhou.
function GiftStore.mail(userId: number): { Gifts.Letter }?
	local ok, saved = pcall(function()
		return (store :: DataStore):GetAsync(keyOf(userId))
	end)
	return if ok then Gifts.mail(saved) else nil
end

local function change(userId: number, write: (any) -> any): boolean
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(keyOf(userId), function(old: any)
			return write(old), { userId }
		end)
	end)
	if not ok then
		warn("[GiftStore] mail not saved", userId, err)
	end
	return ok
end

function GiftStore.post(userId: number, letter: Gifts.Letter): boolean
	return change(userId, function(old)
		return Gifts.post(old, letter)
	end)
end

function GiftStore.clear(userId: number, ids: { string }): boolean
	return change(userId, function(old)
		return Gifts.clear(old, ids)
	end)
end

return GiftStore
