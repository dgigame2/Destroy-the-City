--!strict
-- Atributo do jogador em JSON ("Wind", "Retention", "Perks"...): decodifica só quando o texto muda e divide a mesma
-- tabela entre quem lê. Só leitura: nunca mudar o que volta daqui. nil = ausente ou inválido.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local localPlayer = Players.LocalPlayer
local cache: { [string]: { Raw: string, Data: any } } = {}

return function(name: string): any
	local raw = localPlayer:GetAttribute(name)
	if type(raw) ~= "string" then
		return nil
	end
	local last = cache[name]
	if last and last.Raw == raw then
		return last.Data
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	local value = if ok and type(data) == "table" then data else nil
	cache[name] = { Raw = raw, Data = value }
	return value
end
