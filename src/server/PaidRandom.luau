--!strict
-- Política do Roblox para item aleatório pago (caixas de Scrap: o Starter Pack vende Scrap, então a caixa é paga por
-- via indireta). Regiões/idades com ArePaidRandomItemsRestricted não podem abrir caixa.
-- Falha ao perguntar = BLOQUEIA (nunca libera sem ter certeza). Atributo PaidRandomRestricted para a UI esconder a compra.

local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PaidRandom = {}

local TRIES = 5
local known: { [Player]: boolean } = {} -- só entra aqui com resposta do Roblox

function PaidRandom.restricted(player: Player): boolean
	return known[player] ~= false -- sem resposta ainda (nil) = restrito
end

local function load(player: Player)
	if RunService:IsStudio() then
		-- no Studio o PolicyService responde restrito/falha: libera só para testar; jogo publicado segue a política
		known[player] = false
		player:SetAttribute("PaidRandomRestricted", false)
		return
	end
	player:SetAttribute("PaidRandomRestricted", true)
	for attempt = 1, TRIES do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and type(info) == "table" then
			local restricted = info.ArePaidRandomItemsRestricted ~= false
			known[player] = restricted
			player:SetAttribute("PaidRandomRestricted", restricted)
			return
		end
		task.wait(attempt * 2)
		if player.Parent == nil then
			return
		end
	end
	warn("[PaidRandom] policy unknown, crates blocked for", player.UserId)
end

function PaidRandom.start()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(load, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		known[player] = nil
	end)
end

return PaidRandom
