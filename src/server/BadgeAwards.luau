--!strict
-- Entrega as badges do Roblox (lista em BadgeConfig, regra em Logic/Badges) quando o atributo do jogador chega no mínimo.
-- Quem já passou do marco ganha ao entrar (FormBest e Rebirths vêm do save). No Studio o Roblox não entrega badge.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BadgeConfig = require(Shared.Config.BadgeConfig)
local Badges = require(Shared.Logic.Badges)

local BadgeAwards = {}

local TRIES = 4

local function award(player: Player, badge: BadgeConfig.Badge)
	for attempt = 1, TRIES do
		local ok, result = pcall(function()
			return BadgeService:AwardBadgeAsync(player.UserId, badge.BadgeId)
		end)
		if ok then
			if not result then
				warn("[BadgeAwards] Roblox refused badge", badge.Key, player.UserId) -- já tinha, ou desligada no site
			end
			return
		end
		task.wait(attempt * 5)
		if player.Parent == nil then
			return -- ganha na próxima entrada
		end
	end
	warn("[BadgeAwards] badge not awarded after retries", badge.Key, player.UserId)
end

local function onPlayer(player: Player)
	local done: { [number]: boolean } = {}
	local ids, attributes = {}, {}
	for _, badge in BadgeConfig do
		if badge.BadgeId ~= 0 then
			table.insert(ids, badge.BadgeId)
			attributes[badge.Attribute] = true
		end
	end
	if #ids == 0 then
		return
	end
	local ok, owned = pcall(function()
		return BadgeService:GetUserBadgesAsync(player.UserId, ids)
	end)
	if ok then -- falhou: tenta entregar assim mesmo, o Roblox não dá a mesma badge duas vezes
		for _, item in owned do
			done[item.BadgeId] = true
		end
	end
	if player.Parent == nil then
		return
	end
	local function check()
		local due = Badges.due(BadgeConfig :: any, function(name)
			return player:GetAttribute(name)
		end, done)
		for _, badge in due do
			done[badge.BadgeId] = true
			task.spawn(award, player, badge)
		end
	end
	for attribute in attributes do
		player:GetAttributeChangedSignal(attribute):Connect(check)
	end
	check()
end

function BadgeAwards.start()
	if RunService:IsStudio() then
		return
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
end

return BadgeAwards
