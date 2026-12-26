--!strict
-- Política do Roblox para item aleatório pago (ArePaidRandomItemsRestricted: região/idade). Quem é restrito:
-- - não abre a OP CRATE (Robux) nem compra pack de Scrap ou evento ADMIN com sorteio (Objects), e o Scrap das outras compras vira 2x XP (Grants.paidScrap);
-- - abre a caixa de Scrap, porque o Scrap dele só vem de jogar. Se a conta já recebeu Scrap de Robux
--   (Perks.PaidScrap), a caixa de Scrap também fica fechada: atributo CratesBlocked.
-- Falha ao perguntar = BLOQUEIA (nunca libera sem ter certeza). Atributo PaidRandomRestricted para a UI esconder a compra.

local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PlayerData = require(script.Parent.PlayerData)

local PaidRandom = {}

local TRIES = 5
local known: { [Player]: boolean } = {} -- só entra aqui com resposta do Roblox

function PaidRandom.restricted(player: Player): boolean
	return known[player] ~= false -- sem resposta ainda (nil) = restrito
end

-- true só com a resposta do Roblox na mão (sem resposta não troca o prêmio de ninguém).
function PaidRandom.confirmed(player: Player): boolean
	return known[player] == true
end

function PaidRandom.cratesBlocked(player: Player): boolean
	local entry = PlayerData.get(player)
	return entry == nil or (entry.Perks.PaidScrap and PaidRandom.restricted(player))
end

-- Só no Studio (/restricted): faz de conta que o Roblox respondeu isto.
function PaidRandom.simulate(player: Player, restricted: boolean)
	if RunService:IsStudio() then
		known[player] = restricted
		player:SetAttribute("PaidRandomRestricted", restricted)
		PaidRandom.publish(player)
	end
end

function PaidRandom.publish(player: Player)
	player:SetAttribute("CratesBlocked", PaidRandom.cratesBlocked(player))
end

local function publishWhenLoaded(player: Player)
	while player.Parent and PlayerData.get(player) == nil do
		task.wait(0.5)
	end
	PaidRandom.publish(player)
end

local function load(player: Player)
	task.spawn(publishWhenLoaded, player)
	if RunService:IsStudio() then
		-- no Studio o PolicyService responde restrito/falha: libera só para testar; jogo publicado segue a política
		known[player] = false
		player:SetAttribute("PaidRandomRestricted", false)
		PaidRandom.publish(player)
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
			PaidRandom.publish(player)
			return
		end
		task.wait(attempt * 2)
		if player.Parent == nil then
			return
		end
	end
	warn("[PaidRandom] policy unknown, paid random items blocked for", player.UserId)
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
